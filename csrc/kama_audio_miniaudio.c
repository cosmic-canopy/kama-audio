/* The C seam of audio::MiniaudioDevice: miniaudio 0.11.26's device layer (decision 17), vendored pristine in
   third_party/miniaudio/ by tools/vendor-miniaudio.sh, and CoreAudio's own output clock read beside it (decision 60).

   - **The device layer only, and private to this unit.** The `MA_NO_*` names are set here, never in the manifest's
     `cflags`, which reach every translation unit of a consumer's build; and `MA_API static` keeps every miniaudio symbol
     out of the link, so a program that links its own miniaudio does not collide with this one.
   - **On Apple, linked directly** (`MA_NO_RUNTIME_LINKING`, the frameworks as the manifest's macOS `ldflags`), for
     notarization.
   - **The clock (decision 60):** on CoreAudio a render notify on miniaudio's `AudioUnit` reads the `AudioTimeStamp`
     miniaudio discards, before each render, on the device's thread, and the data callback hands it to the package's
     clock with the callback's frames. `kAudioDeviceProcessorOverload`'s listener counts the device's underruns. Every
     other backend, and a callback no stamp came before, is the callback's entry (the package's `OutputClock`).
   - **The open keeps the device's own rate** (`sampleRate = 0`), so miniaudio's converter never runs and the package's
     does (decision 54); asks no fixed callback size, since the package's feed serves any count; and leaves the
     floating-point state alone (`noDisableDenormals`), so a real-time render makes the samples the offline render makes
     (decision 14). */
#define MA_NO_DECODING
#define MA_NO_ENCODING
#define MA_NO_GENERATION
#define MA_NO_RESOURCE_MANAGER
#define MA_NO_ENGINE
#define MA_NO_NODE_GRAPH
#if defined(__APPLE__)
#define MA_NO_RUNTIME_LINKING
#endif
#define MA_API static
#define MINIAUDIO_IMPLEMENTATION
#if defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-function"
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#endif
#include "../third_party/miniaudio/miniaudio.h"
#if defined(__clang__)
#pragma clang diagnostic pop
#elif defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

#include "kama_audio_miniaudio.h"

#include <stdatomic.h>
#include <string.h>

#if defined(__APPLE__)
#include <AudioUnit/AudioUnit.h>
#include <CoreAudio/CoreAudio.h>
#include <CoreAudio/HostTime.h>
#endif

typedef struct {
    ma_context context;
    ma_device device;
    /* the program's thread */
    int32_t made;
    int32_t opened;
    int32_t closed;
    int64_t heardAfter;
    int64_t entryLatency;
    int32_t counts;
    kama_audio_ma_render render;
    void *user;
    kama_audio_ma_note note;
    void *noteUser;
    /* the device's thread: the stamp of the render under way, from the render notify, taken by the data callback */
    int32_t fresh;
    int64_t at;
    double position;
    /* set by a start, taken by the next callback; counted by the overload listener's thread */
    _Atomic int32_t restarted;
    _Atomic int64_t overloads;
#if defined(__APPLE__)
    AudioUnit unit;
    AudioObjectID object;
    int32_t notified;
    int32_t listening;
#endif
} kama_audio_ma;

int64_t kama_audio_ma_size(void) { return (int64_t)sizeof(kama_audio_ma); }
int64_t kama_audio_ma_align(void) { return (int64_t)_Alignof(kama_audio_ma); }

#if defined(__APPLE__)
static const AudioObjectPropertyAddress overloadAddress = {
    kAudioDeviceProcessorOverload, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain
};

/* Before each render of the output unit: when its first frame reaches the device, and where, on the OS's clock. */
static OSStatus onRenderNote(void *u, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *stamp, UInt32 bus,
                             UInt32 frames, AudioBufferList *data) {
    kama_audio_ma *m = (kama_audio_ma *)u;
    if ((*flags & kAudioUnitRenderAction_PreRender) != 0) {
        UInt32 both = kAudioTimeStampHostTimeValid | kAudioTimeStampSampleTimeValid;
        if ((stamp->mFlags & both) == both) {
            m->at = (int64_t)AudioConvertHostTimeToNanos(stamp->mHostTime);
            m->position = stamp->mSampleTime;
            m->fresh = 1;
        } else {
            m->fresh = 0;
        }
    }
    (void)bus;
    (void)frames;
    (void)data;
    return noErr;
}

static OSStatus onOverload(AudioObjectID object, UInt32 count, const AudioObjectPropertyAddress *addresses, void *u) {
    atomic_fetch_add_explicit(&((kama_audio_ma *)u)->overloads, 1, memory_order_relaxed);
    (void)object;
    (void)count;
    (void)addresses;
    return noErr;
}

static UInt32 propertyOf(AudioObjectID object, AudioObjectPropertySelector selector, AudioObjectPropertyScope scope) {
    AudioObjectPropertyAddress a = { selector, scope, kAudioObjectPropertyElementMain };
    UInt32 value = 0;
    UInt32 size = sizeof value;
    if (AudioObjectGetPropertyData(object, &a, 0, NULL, &size, &value) != noErr) { return 0; }
    return value;
}

/* The first output stream's latency, in frames. */
static UInt32 streamLatencyOf(AudioObjectID object) {
    AudioObjectPropertyAddress a = { kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput,
                                     kAudioObjectPropertyElementMain };
    AudioStreamID streams[8];
    UInt32 size = sizeof streams;
    if (AudioObjectGetPropertyData(object, &a, 0, NULL, &size, streams) != noErr || size < sizeof(AudioStreamID)) {
        return 0;
    }
    return propertyOf(streams[0], kAudioStreamPropertyLatency, kAudioObjectPropertyScopeGlobal);
}

/* CoreAudio's clock and latencies (RESEARCH.md § 17): the stamp's moment is when the buffer reaches the device, and it
   is heard after the device's and the stream's latency more; the callback's entry leads it by the buffer and the safety
   offset too. */
static void readCoreAudio(kama_audio_ma *m) {
    AudioObjectID object = (AudioObjectID)m->device.coreaudio.deviceObjectIDPlayback;
    UInt32 device = propertyOf(object, kAudioDevicePropertyLatency, kAudioObjectPropertyScopeOutput);
    UInt32 safety = propertyOf(object, kAudioDevicePropertySafetyOffset, kAudioObjectPropertyScopeOutput);
    UInt32 buffer = propertyOf(object, kAudioDevicePropertyBufferFrameSize, kAudioObjectPropertyScopeGlobal);
    UInt32 stream = streamLatencyOf(object);
    m->heardAfter = (int64_t)device + (int64_t)stream;
    m->entryLatency = (int64_t)buffer + (int64_t)safety + (int64_t)device + (int64_t)stream;
    m->object = object;
    m->unit = (AudioUnit)m->device.coreaudio.audioUnitPlayback;
    m->notified = AudioUnitAddRenderNotify(m->unit, onRenderNote, m) == noErr;
    m->listening = AudioObjectAddPropertyListener(object, &overloadAddress, onOverload, m) == noErr;
    m->counts = m->notified && m->listening;
}

static void letGoOfCoreAudio(kama_audio_ma *m) {
    if (m->listening) { AudioObjectRemovePropertyListener(m->object, &overloadAddress, onOverload, m); }
    if (m->notified) { AudioUnitRemoveRenderNotify(m->unit, onRenderNote, m); }
    m->listening = 0;
    m->notified = 0;
}
#endif

/* miniaudio's data callback, on the device's thread: the clock told first, then the package's render. */
static void onData(ma_device *device, void *output, const void *input, ma_uint32 frames) {
    kama_audio_ma *m = (kama_audio_ma *)device->pUserData;
    int32_t stamped = m->fresh;
    m->fresh = 0;
    int32_t restarted = atomic_exchange_explicit(&m->restarted, 0, memory_order_acquire);
    m->note(m->noteUser, (int64_t)frames, stamped, m->at, m->position, restarted);
    int64_t channels = (int64_t)device->playback.channels;
    m->render(m->user, (float *)output, (int32_t)channels, channels, 1, (int64_t)frames);
    (void)input;
}

int32_t kama_audio_ma_make(void *at, int32_t nullOutput) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    memset(m, 0, sizeof *m);
    atomic_init(&m->restarted, 0);
    atomic_init(&m->overloads, 0);
    ma_backend backends[MA_BACKEND_COUNT];
    size_t count = 0;
    if (nullOutput) {
        backends[count++] = ma_backend_null;
    } else {
        ma_backend enabled[MA_BACKEND_COUNT];
        size_t has = 0;
        if (ma_get_enabled_backends(enabled, MA_BACKEND_COUNT, &has) != MA_SUCCESS) { return 1; }
        for (size_t i = 0; i < has; i++) {
            if (enabled[i] != ma_backend_null && enabled[i] != ma_backend_custom) { backends[count++] = enabled[i]; }
        }
    }
    if (count == 0) { return 1; }
    ma_context_config config = ma_context_config_init();
    if (ma_context_init(backends, (ma_uint32)count, &config, &m->context) != MA_SUCCESS) { return 1; }
    m->made = 1;
    return 0;
}

int32_t kama_audio_ma_outputs(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    ma_device_info *playback = NULL;
    ma_uint32 count = 0;
    if (!m->made || ma_context_get_devices(&m->context, &playback, &count, NULL, NULL) != MA_SUCCESS) { return -1; }
    return (int32_t)count;
}

int32_t kama_audio_ma_open(void *at, int32_t channels, int64_t period, kama_audio_ma_render render, void *user,
                           kama_audio_ma_note note, void *noteUser) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (!m->made || m->opened || m->closed) { return 1; }
    ma_device_config config = ma_device_config_init(ma_device_type_playback);
    config.playback.format = ma_format_f32;
    config.playback.channels = (ma_uint32)channels;
    config.sampleRate = 0;
    config.periodSizeInFrames = (ma_uint32)(period > 1048576 ? 1048576 : period);
    config.performanceProfile = ma_performance_profile_low_latency;
    config.noFixedSizedCallback = MA_TRUE;
    config.noDisableDenormals = MA_TRUE;
    config.dataCallback = onData;
    config.pUserData = m;
    m->render = render;
    m->user = user;
    m->note = note;
    m->noteUser = noteUser;
    if (ma_device_init(&m->context, &config, &m->device) != MA_SUCCESS) { return 1; }
    m->opened = 1;
    m->heardAfter = 0;
    m->entryLatency = (int64_t)m->device.playback.internalPeriodSizeInFrames
                      * (int64_t)m->device.playback.internalPeriods;
    m->counts = 0;
#if defined(__APPLE__)
    if (m->context.backend == ma_backend_coreaudio) {
        readCoreAudio(m);
        if (!m->counts) { letGoOfCoreAudio(m); }
    }
#endif
    return 0;
}

int64_t kama_audio_ma_rate(const void *at) { return (int64_t)((const kama_audio_ma *)at)->device.sampleRate; }

int64_t kama_audio_ma_period(const void *at) {
    return (int64_t)((const kama_audio_ma *)at)->device.playback.internalPeriodSizeInFrames;
}

int64_t kama_audio_ma_heard_after(const void *at) { return ((const kama_audio_ma *)at)->heardAfter; }
int64_t kama_audio_ma_entry_latency(const void *at) { return ((const kama_audio_ma *)at)->entryLatency; }
int32_t kama_audio_ma_counts(const void *at) { return ((const kama_audio_ma *)at)->counts; }

int32_t kama_audio_ma_start(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (!m->opened || m->closed) { return 1; }
    if (ma_device_get_state(&m->device) == ma_device_state_started) { return 0; }
    atomic_store_explicit(&m->restarted, 1, memory_order_release);
    return ma_device_start(&m->device) == MA_SUCCESS ? 0 : 1;
}

int32_t kama_audio_ma_stop(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (!m->opened || m->closed) { return 1; }
    return ma_device_stop(&m->device) == MA_SUCCESS ? 0 : 1;
}

void kama_audio_ma_close(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (m->opened) {
#if defined(__APPLE__)
        letGoOfCoreAudio(m);
#endif
        ma_device_uninit(&m->device);
        m->opened = 0;
    }
    if (m->made) {
        ma_context_uninit(&m->context);
        m->made = 0;
    }
    m->closed = 1;
}

int32_t kama_audio_ma_state(const void *at) {
    const kama_audio_ma *m = (const kama_audio_ma *)at;
    if (m->closed) { return 3; }
    if (!m->opened) { return 0; }
    return ma_device_get_state(&m->device) == ma_device_state_started ? 2 : 1;
}

int64_t kama_audio_ma_overloads(const void *at) {
    return atomic_load_explicit(&((kama_audio_ma *)at)->overloads, memory_order_relaxed);
}

int64_t kama_audio_ma_host_now(void) {
#if defined(__APPLE__)
    return (int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime());
#else
    return -1;
#endif
}
