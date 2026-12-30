// Sends one microphone to the game-stream host while Moonlight is running.
//
// The mic is found by name, never "the default input": macOS switches the
// default to AirPods when they connect, and opening the AirPods mic drops
// their playback quality.
//
// All state below is touched only on `control`, except where noted. A timer
// calls check() every few seconds, and check() moves towards the wanted state:
// that one path handles start, stop, a lost device and a changed host address.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <CoreAudio/CoreAudio.h>
#include <arpa/inet.h>
#include <netdb.h>
#include <roc/context.h>
#include <roc/endpoint.h>
#include <roc/sender.h>
#include <stdatomic.h>

static NSString *const kMoonlight = @"com.moonlight-stream.Moonlight";

static NSString *micName, *host;
static dispatch_queue_t control, audio;

static roc_context *context;
static roc_sender *sender;
static AudioDeviceID device = kAudioObjectUnknown;
static AudioDeviceIOProcID ioProc;
static Float64 deviceRate;
static CFAbsoluteTime startedAt;
static char address[INET_ADDRSTRLEN];
static NSString *lastProblem;

static atomic_bool wanted;    // Moonlight is running
static atomic_ulong callbacks; // audio buffers sent, to notice a stalled device
static atomic_bool writeFailed;

static void say(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void say(NSString *format, ...) {
  va_list args;
  va_start(args, format);
  NSString *text = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);
  char stamp[32];
  time_t now = time(NULL);
  strftime(stamp, sizeof stamp, "%F %T", localtime(&now));
  fprintf(stderr, "%s %s\n", stamp, text.UTF8String);
}

// Logs a problem once, not on every retry.
static void problem(NSString *text) {
  if (![text isEqual:lastProblem]) say(@"%@", text);
  lastProblem = text;
}

static AudioObjectPropertyAddress property(AudioObjectPropertySelector selector,
                                           AudioObjectPropertyScope scope) {
  return (AudioObjectPropertyAddress){selector, scope, kAudioObjectPropertyElementMain};
}

static AudioDeviceID findMic(void) {
  AudioObjectPropertyAddress list =
      property(kAudioHardwarePropertyDevices, kAudioObjectPropertyScopeGlobal);
  UInt32 size = 0;
  if (AudioObjectGetPropertyDataSize(kAudioObjectSystemObject, &list, 0, NULL, &size) || !size)
    return kAudioObjectUnknown;
  NSMutableData *data = [NSMutableData dataWithLength:size];
  AudioDeviceID *ids = data.mutableBytes;
  if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &list, 0, NULL, &size, ids))
    return kAudioObjectUnknown;

  for (UInt32 i = 0; i < size / sizeof *ids; i++) {
    AudioObjectPropertyAddress nameOf =
        property(kAudioObjectPropertyName, kAudioObjectPropertyScopeGlobal);
    AudioObjectPropertyAddress inputs =
        property(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput);
    CFStringRef name = NULL;
    UInt32 nameSize = sizeof name, streams = 0;
    if (AudioObjectGetPropertyData(ids[i], &nameOf, 0, NULL, &nameSize, &name) || !name) continue;
    BOOL match = [(__bridge_transfer NSString *)name isEqual:micName];
    AudioObjectGetPropertyDataSize(ids[i], &inputs, 0, NULL, &streams);
    if (match && streams) return ids[i];
  }
  return kAudioObjectUnknown;
}

static Float64 rateOf(AudioDeviceID id) {
  AudioObjectPropertyAddress rate =
      property(kAudioDevicePropertyNominalSampleRate, kAudioObjectPropertyScopeGlobal);
  Float64 value = 0;
  UInt32 size = sizeof value;
  return AudioObjectGetPropertyData(id, &rate, 0, NULL, &size, &value) ? 0 : value;
}

// The receiver listens on IPv4 only, and .local names also resolve to IPv6.
static BOOL resolve(char out[INET_ADDRSTRLEN]) {
  struct addrinfo hints = {.ai_family = AF_INET, .ai_socktype = SOCK_DGRAM}, *found = NULL;
  if (getaddrinfo(host.UTF8String, NULL, &hints, &found) || !found) return NO;
  inet_ntop(AF_INET, &((struct sockaddr_in *)found->ai_addr)->sin_addr, out, INET_ADDRSTRLEN);
  freeaddrinfo(found);
  return YES;
}

static BOOL connectTo(roc_interface interface, NSString *uri) {
  roc_endpoint *endpoint = NULL;
  if (roc_endpoint_allocate(&endpoint)) return NO;
  BOOL ok = !roc_endpoint_set_uri(endpoint, uri.UTF8String) &&
            !roc_sender_connect(sender, ROC_SLOT_DEFAULT, interface, endpoint);
  roc_endpoint_deallocate(endpoint);
  return ok;
}

static void closeSender(void) {
  if (sender) roc_sender_close(sender);
  sender = NULL;
}

static BOOL openSender(Float64 rate) {
  roc_sender_config config = {0};
  config.frame_encoding.rate = (unsigned)rate;
  config.frame_encoding.format = ROC_FORMAT_PCM_FLOAT32;
  config.frame_encoding.channels = ROC_CHANNEL_LAYOUT_STEREO;
  config.packet_encoding = ROC_PACKET_ENCODING_AVP_L16_STEREO;
  config.fec_encoding = ROC_FEC_ENCODING_RS8M;
  config.clock_source = ROC_CLOCK_SOURCE_EXTERNAL; // the mic sets the pace
  if (roc_sender_open(context, &config, &sender)) return NO;

  // Ports and codecs match modules/nixos/mac-mic.nix on the receiving machine.
  NSString *to = @(address);
  if (connectTo(ROC_INTERFACE_AUDIO_SOURCE, [NSString stringWithFormat:@"rtp+rs8m://%@:10001", to]) &&
      connectTo(ROC_INTERFACE_AUDIO_REPAIR, [NSString stringWithFormat:@"rs8m://%@:10002", to]) &&
      connectTo(ROC_INTERFACE_AUDIO_CONTROL, [NSString stringWithFormat:@"rtcp://%@:10003", to]))
    return YES;
  closeSender();
  return NO;
}

// Runs on `audio`. Sends the first input channel on both stereo channels.
static void sendBuffers(const AudioBufferList *input) {
  if (!input->mNumberBuffers || !input->mBuffers[0].mData) return;
  const AudioBuffer *buffer = &input->mBuffers[0];
  UInt32 channels = MAX(buffer->mNumberChannels, 1);
  UInt32 frames = buffer->mDataByteSize / (sizeof(float) * channels);
  const float *in = buffer->mData;
  float out[2 * 512];
  while (frames) {
    UInt32 count = MIN(frames, 512);
    for (UInt32 i = 0; i < count; i++) out[2 * i] = out[2 * i + 1] = in[i * channels];
    roc_frame frame = {.samples = out, .samples_size = count * 2 * sizeof(float)};
    if (roc_sender_write(sender, &frame)) atomic_store(&writeFailed, true);
    in += count * channels;
    frames -= count;
  }
  atomic_fetch_add(&callbacks, 1);
}

static void stopSending(NSString *why) {
  if (ioProc) {
    AudioDeviceStop(device, ioProc);
    AudioDeviceDestroyIOProcID(device, ioProc);
    ioProc = NULL;
    dispatch_sync(audio, ^{}); // let a running callback finish with `sender`
    say(@"stopped: %@", why);
  }
  device = kAudioObjectUnknown;
  closeSender();
}

static void startSending(void) {
  AudioDeviceID mic = findMic();
  if (mic == kAudioObjectUnknown)
    return problem([NSString stringWithFormat:@"no input device named \"%@\"", micName]);
  if (!resolve(address))
    return problem([NSString stringWithFormat:@"cannot find %@ on the network", host]);
  deviceRate = rateOf(mic);
  if (deviceRate <= 0 || !openSender(deviceRate)) return problem(@"cannot open the Roc sender");

  device = mic;
  atomic_store(&callbacks, 0);
  atomic_store(&writeFailed, false);
  OSStatus status = AudioDeviceCreateIOProcIDWithBlock(
      &ioProc, device, audio,
      ^(const AudioTimeStamp *now, const AudioBufferList *input, const AudioTimeStamp *inputTime,
        AudioBufferList *output, const AudioTimeStamp *outputTime) { sendBuffers(input); });
  if (!status) status = AudioDeviceStart(device, ioProc);
  if (status) {
    stopSending(@"device did not start");
    return problem([NSString stringWithFormat:@"cannot open the microphone (error %d)", (int)status]);
  }
  startedAt = CFAbsoluteTimeGetCurrent();
  lastProblem = nil;
  say(@"sending \"%@\" to %@ (%s) at %.0f Hz", micName, host, address, deviceRate);
}

static void check(void) {
  if (!atomic_load(&wanted)) return stopSending(@"Moonlight quit");

  AVAuthorizationStatus permission =
      [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
  if (permission != AVAuthorizationStatusAuthorized) {
    stopSending(@"no microphone permission");
    problem(@"waiting for microphone permission (System Settings > Privacy & Security)");
    if (permission == AVAuthorizationStatusNotDetermined)
      [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio
                               completionHandler:^(BOOL granted) { dispatch_async(control, ^{ check(); }); }];
    return;
  }

  if (ioProc) {
    char now[INET_ADDRSTRLEN] = "";
    if (findMic() != device || rateOf(device) != deviceRate) stopSending(@"microphone changed");
    // check() can also run right after a start, before any audio arrives.
    else if (CFAbsoluteTimeGetCurrent() - startedAt > 3 && atomic_exchange(&callbacks, 0) == 0)
      stopSending(@"microphone stalled");
    else if (atomic_load(&writeFailed)) stopSending(@"sending failed");
    else if (resolve(now) && strcmp(now, address)) stopSending(@"host address changed");
  }
  if (!ioProc) startSending();
}

// Sends 10 s of a 1 kHz tone instead of the mic, to test the network path.
static int testTone(void) {
  if (!resolve(address) || !openSender(48000)) {
    say(@"cannot reach %@", host);
    return 1;
  }
  say(@"sending a test tone to %@ (%s)", host, address);
  uint64_t start = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
  float tone[480];
  AudioBufferList list = {1, {{1, sizeof tone, tone}}};
  for (int block = 0; block < 1000; block++) {
    for (int i = 0; i < 480; i++) tone[i] = 0.3f * sinf(2 * (float)M_PI * (i % 48) / 48);
    sendBuffers(&list);
    int64_t left = (int64_t)(start + (block + 1) * 10000000ull - clock_gettime_nsec_np(CLOCK_UPTIME_RAW));
    if (left > 0) usleep((useconds_t)(left / 1000));
  }
  closeSender();
  return atomic_load(&writeFailed) ? 1 : 0;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    if (argc < 3) {
      fprintf(stderr, "usage: mac-mic <input device name> <host> [--test-tone]\n");
      return 2;
    }
    micName = @(argv[1]);
    host = @(argv[2]);
    control = dispatch_queue_create("control", DISPATCH_QUEUE_SERIAL);
    audio = dispatch_queue_create(
        "audio", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,
                                                         QOS_CLASS_USER_INTERACTIVE, 0));
    roc_context_config config = {0};
    if (roc_context_open(&config, &context)) return 1;
    if (argc > 3 && !strcmp(argv[3], "--test-tone")) return testTone();

    NSApplication *app = NSApplication.sharedApplication;
    app.activationPolicy = NSApplicationActivationPolicyAccessory;

    void (^update)(NSNotification *) = ^(NSNotification *note) {
      NSRunningApplication *changed = note.userInfo[NSWorkspaceApplicationKey];
      if (note && ![changed.bundleIdentifier isEqual:kMoonlight]) return;
      BOOL running = NO;
      for (NSRunningApplication *each in
           [NSRunningApplication runningApplicationsWithBundleIdentifier:kMoonlight])
        running |= !each.terminated;
      atomic_store(&wanted, running);
      dispatch_async(control, ^{ check(); });
    };
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    for (NSNotificationName name in @[ NSWorkspaceDidLaunchApplicationNotification,
                                       NSWorkspaceDidTerminateApplicationNotification ])
      [center addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:update];
    update(nil);

    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, control);
    dispatch_source_set_timer(timer, DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC, NSEC_PER_SEC);
    dispatch_source_set_event_handler(timer, ^{ if (atomic_load(&wanted)) check(); });
    dispatch_resume(timer);

    say(@"ready, waiting for Moonlight");
    [app run];
  }
}
