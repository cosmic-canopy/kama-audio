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

#if defined(__linux__) && defined(MA_HAS_PULSEAUDIO)
#define KAMA_AUDIO_PULSE 1
#include <sys/time.h>
#include <time.h>
/* PulseAudio's pa_timing_info, mirrored as miniaudio mirrors the PulseAudio types it uses, since no PulseAudio header is
   needed to build: its layout checked against libpulse 16.1's own (offsets and size, 104 bytes on 64-bit Linux). */
typedef struct {
    struct timeval timestamp;
    int synchronized_clocks;
    uint64_t sink_usec;
    uint64_t source_usec;
    uint64_t transport_usec;
    int playing;
    int write_index_corrupt;
    int64_t write_index;
    int read_index_corrupt;
    int64_t read_index;
    uint64_t configured_sink_usec;
    uint64_t configured_source_usec;
    int64_t since_underrun;
} kama_audio_pa_timing;
typedef ma_pa_operation *(*kama_audio_pa_update)(ma_pa_stream *, ma_pa_stream_success_cb_t, void *);
typedef const kama_audio_pa_timing *(*kama_audio_pa_info)(ma_pa_stream *);
/* An ask for the stream's timing in flight: whose, and which, since only the latest one's reply counts. */
typedef struct { void *m; int64_t seq; } kama_audio_pa_ask;
#endif

/* One of a device's events (decision 101): its kind and time, and its slot's count, which says whether it is published. */
typedef struct {
    _Atomic int64_t seq;
    int64_t kind;
    int64_t nanos;
} kama_audio_ma_event;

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
    ma_result nextOpen;   /* the tests' seam: what miniaudio is to have answered the next open; MA_SUCCESS, itself */
    kama_audio_ma_render render;
    void *user;
    kama_audio_ma_note note;
    void *noteUser;
    /* the device's thread: the stamp of the render under way, from the render notify, taken by the data callback */
    int32_t fresh;
    int64_t at;
    double position;
    /* counted by the overload listener's thread */
    _Atomic int64_t overloads;
    /* the callbacks the OS's own clock stamped, counted on the device's thread */
    _Atomic int64_t stampedCalls;
    /* the device's events (decision 101): the ring the program's side drew, its writers' index and its reader's */
    kama_audio_ma_event *events;
    int64_t eventCapacity;
    kama_audio_ma_now now;
    _Atomic int64_t eventHead;
    int64_t eventTail;
    _Atomic int64_t eventsDropped;
    /* whether the device is stopped by the program's asking (or not yet started), and lost since its last start */
    _Atomic int32_t stopAsked;
    _Atomic int32_t lost;
#if defined(__APPLE__)
    AudioUnit unit;
    AudioObjectID object;
    int32_t notified;
    int32_t listening;
#endif
#if defined(KAMA_AUDIO_PULSE)
    /* PulseAudio's clock (decision 78), on the device's thread but at a start, made on the program's thread while the
       device is stopped: the stream and its timing calls, the asks in flight, and the last reply's place. */
    ma_pa_stream *pulse;
    kama_audio_pa_update pulseUpdate;
    kama_audio_pa_info pulseInfo;
    int64_t pulseBpf;
    int64_t pulseRate;
    kama_audio_pa_ask pulseAsks[4];
    int64_t pulseSeq;
    int32_t pulseAsked;
    int64_t pulseAskedAt;
    int32_t pulseKnown;
    int64_t pulseArrived;
    int64_t pulseRead;
    int64_t pulseTransport;
    int64_t pulseSink;
#endif
} kama_audio_ma;

int64_t kama_audio_ma_size(void) { return (int64_t)sizeof(kama_audio_ma); }
int64_t kama_audio_ma_align(void) { return (int64_t)_Alignof(kama_audio_ma); }
int64_t kama_audio_ma_event_bytes(void) { return (int64_t)sizeof(kama_audio_ma_event); }

enum { KAMA_AUDIO_FAILED = 0, KAMA_AUDIO_LOST = 1, KAMA_AUDIO_REROUTED = 2 };

void kama_audio_ma_events(void *at, void *ring, int64_t capacity, kama_audio_ma_now now) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    m->events = (kama_audio_ma_event *)ring;
    m->eventCapacity = capacity;
    m->now = now;
    for (int64_t i = 0; i < capacity; i++) {
        atomic_init(&m->events[i].seq, i);
        m->events[i].kind = 0;
        m->events[i].nanos = 0;
    }
    atomic_init(&m->eventHead, 0);
    m->eventTail = 0;
}

/* Keeps an event of `kind`, stamped now, on whichever thread miniaudio tells of it: a slot whose count says it is free
   for this place is claimed by moving the index past it, written, then published by its count. A slot not yet taken
   from a lap before is a full ring, and the event is counted dropped. */
static void keepEvent(kama_audio_ma *m, int64_t kind) {
    if (m->events == NULL || m->eventCapacity < 1) { return; }
    int64_t nanos = m->now != NULL ? m->now() : 0;
    int64_t place = atomic_load_explicit(&m->eventHead, memory_order_relaxed);
    for (;;) {
        kama_audio_ma_event *e = &m->events[place % m->eventCapacity];
        int64_t seq = atomic_load_explicit(&e->seq, memory_order_acquire);
        if (seq == place) {
            if (atomic_compare_exchange_weak_explicit(&m->eventHead, &place, place + 1, memory_order_relaxed,
                                                      memory_order_relaxed)) {
                e->kind = kind;
                e->nanos = nanos;
                atomic_store_explicit(&e->seq, place + 1, memory_order_release);
                return;
            }
        } else if (seq < place) {
            atomic_fetch_add_explicit(&m->eventsDropped, 1, memory_order_relaxed);
            return;
        } else {
            place = atomic_load_explicit(&m->eventHead, memory_order_relaxed);
        }
    }
}

int32_t kama_audio_ma_take_event(void *at, int64_t *out) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (m->events == NULL || m->eventCapacity < 1) { return 0; }
    kama_audio_ma_event *e = &m->events[m->eventTail % m->eventCapacity];
    if (atomic_load_explicit(&e->seq, memory_order_acquire) != m->eventTail + 1) { return 0; }
    out[0] = e->kind;
    out[1] = e->nanos;
    atomic_store_explicit(&e->seq, m->eventTail + m->eventCapacity, memory_order_release);
    m->eventTail = m->eventTail + 1;
    return 1;
}

int64_t kama_audio_ma_events_dropped(const void *at) {
    return atomic_load_explicit(&((kama_audio_ma *)at)->eventsDropped, memory_order_relaxed);
}

/* miniaudio's notification, on whichever of its threads tells of it (decision 101). */
static void onNotification(const ma_device_notification *notification) {
    kama_audio_ma *m = (kama_audio_ma *)notification->pDevice->pUserData;
    if (notification->type == ma_device_notification_type_stopped) {
        /* A stop the program asked for is none; one nobody asked for is a loss, and the device reads stopped until the
           program starts it, since miniaudio leaves its own state started where CoreAudio loses a device that is not
           the default. */
        if (!atomic_load_explicit(&m->stopAsked, memory_order_acquire)) {
            atomic_store_explicit(&m->lost, 1, memory_order_release);
            keepEvent(m, KAMA_AUDIO_LOST);
        }
    } else if (notification->type == ma_device_notification_type_rerouted) {
        /* A reroute that leaves stopped a device that should run is a failure: miniaudio could not start it again. */
        int32_t running = ma_device_get_state(notification->pDevice) == ma_device_state_started;
        int32_t asked = atomic_load_explicit(&m->stopAsked, memory_order_acquire);
        keepEvent(m, running || asked ? KAMA_AUDIO_REROUTED : KAMA_AUDIO_FAILED);
    }
}

void kama_audio_ma_notify(void *at, int32_t type) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    ma_device_notification n = ma_device_notification_init(&m->device, (ma_device_notification_type)type);
    onNotification(&n);
}

int32_t kama_audio_ma_stop_behind(void *at) {
    return ma_device_stop(&((kama_audio_ma *)at)->device) == MA_SUCCESS ? 0 : 1;
}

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

#if defined(KAMA_AUDIO_PULSE)
/* kama's monotonic clock on Linux, CLOCK_MONOTONIC, declared as kama's own kama_time.h declares it where the build's
   feature macros hide it. */
#if !defined(CLOCK_MONOTONIC)
extern int clock_gettime(int clk_id, struct timespec *ts);
#define CLOCK_MONOTONIC 1
#endif
static int64_t pulseNow(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (int64_t)t.tv_sec * 1000000000 + (int64_t)t.tv_nsec;
}

/* How often the seam asks PulseAudio for the stream's timing, at most: miniaudio connects the stream without
   AUTO_TIMING_UPDATE, so nothing else keeps it fresh. PulseAudio's own automatic updates come every 100 ms. */
#define PULSE_ASK_EVERY 10000000

/* A reply, on the device's thread: only the latest ask's counts, one asked before a stop never does, and a reply from
   a stream not playing places nothing. Stamped as it arrives, since its own timestamp is the wall clock's. */
static void onPulseTiming(ma_pa_stream *stream, int success, void *user) {
    int64_t arrived = pulseNow();
    const kama_audio_pa_ask *ask = (const kama_audio_pa_ask *)user;
    kama_audio_ma *m = (kama_audio_ma *)ask->m;
    int64_t seq = ask->seq;
    if (seq != m->pulseSeq) { return; }
    m->pulseAsked = 0;
    const kama_audio_pa_timing *i = m->pulseInfo(stream);
    if (!success || i == NULL || !i->playing || i->read_index_corrupt || i->read_index < 0) {
        m->pulseKnown = 0;
        return;
    }
    m->pulseArrived = arrived;
    m->pulseRead = i->read_index;
    m->pulseTransport = (int64_t)i->transport_usec;
    m->pulseSink = (int64_t)i->sink_usec;
    m->pulseKnown = 1;
}

/* A callback's stamp from the last reply, the next ask made when none is in flight: its first frame is written at the
   stream's write index, PulseAudio's own, moved by each write. Left unstamped before a reply, or with no write index. */
static void pulseStamp(kama_audio_ma *m, int32_t *stamped, int64_t *at, double *position) {
    int64_t now = pulseNow();
    if (!m->pulseAsked && now - m->pulseAskedAt >= PULSE_ASK_EVERY) {
        int64_t seq = m->pulseSeq + 1;
        m->pulseAsks[seq % 4].m = m;
        m->pulseAsks[seq % 4].seq = seq;
        ma_pa_operation *op = m->pulseUpdate(m->pulse, onPulseTiming, &m->pulseAsks[seq % 4]);
        if (op != NULL) {
            m->pulseSeq = seq;
            m->pulseAsked = 1;
            m->pulseAskedAt = now;
            ((ma_pa_operation_unref_proc)m->context.pulse.pa_operation_unref)(op);
        }
    }
    const kama_audio_pa_timing *i = m->pulseInfo(m->pulse);
    if (!m->pulseKnown || i == NULL || i->write_index_corrupt || i->write_index < 0) { return; }
    *at = kama_audio_ma_pulse_heard(m->pulseArrived, m->pulseRead, i->write_index, m->pulseTransport, m->pulseSink,
                                    m->pulseBpf, m->pulseRate);
    *position = (double)(i->write_index / m->pulseBpf);
    *stamped = 1;
}

/* At the open: the stream miniaudio made, and the two timing calls from the libpulse it loaded. Without either, every
   callback stays unstamped (decision 65). */
static void readPulse(kama_audio_ma *m) {
    m->pulse = (ma_pa_stream *)m->device.pulse.pStreamPlayback;
    m->pulseUpdate = (kama_audio_pa_update)ma_dlsym(NULL, m->context.pulse.pulseSO, "pa_stream_update_timing_info");
    m->pulseInfo = (kama_audio_pa_info)ma_dlsym(NULL, m->context.pulse.pulseSO, "pa_stream_get_timing_info");
    m->pulseBpf = (int64_t)ma_get_bytes_per_frame(m->device.playback.internalFormat, m->device.playback.internalChannels);
    m->pulseRate = (int64_t)m->device.playback.internalSampleRate;
    if (m->pulse == NULL || m->pulseUpdate == NULL || m->pulseInfo == NULL || m->context.pulse.pa_operation_unref == NULL
        || m->pulseBpf < 1 || m->pulseRate < 1) {
        m->pulse = NULL;
    }
}
#endif

/* miniaudio's data callback, on the device's thread: the clock told first, then the package's render. */
static void onData(ma_device *device, void *output, const void *input, ma_uint32 frames) {
    kama_audio_ma *m = (kama_audio_ma *)device->pUserData;
    int32_t stamped = m->fresh;
    int64_t at = m->at;
    double position = m->position;
    m->fresh = 0;
#if defined(KAMA_AUDIO_PULSE)
    if (m->pulse != NULL) { pulseStamp(m, &stamped, &at, &position); }
#endif
    if (stamped) { atomic_fetch_add_explicit(&m->stampedCalls, 1, memory_order_relaxed); }
    m->note(m->noteUser, (int64_t)frames, stamped, at, position);
    int64_t channels = (int64_t)device->playback.channels;
    m->render(m->user, (float *)output, (int32_t)channels, channels, 1, (int64_t)frames);
    (void)input;
}

/* What the seam answers for a refusal of miniaudio's: 2 for no memory, else 1, no output. */
static int32_t refusal(ma_result result) { return result == MA_OUT_OF_MEMORY ? 2 : 1; }

int32_t kama_audio_ma_make(void *at, int32_t nullOutput) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    memset(m, 0, sizeof *m);
    atomic_init(&m->overloads, 0);
    atomic_init(&m->eventsDropped, 0);
    atomic_init(&m->eventHead, 0);
    atomic_init(&m->stopAsked, 1);
    atomic_init(&m->lost, 0);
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
    ma_result made = ma_context_init(backends, (ma_uint32)count, &config, &m->context);
    if (made != MA_SUCCESS) { return refusal(made); }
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

void kama_audio_ma_answer_next_open(void *at, int32_t result) { ((kama_audio_ma *)at)->nextOpen = (ma_result)result; }

int32_t kama_audio_ma_open(void *at, int32_t channels, int64_t period, kama_audio_ma_render render, void *user,
                           kama_audio_ma_note note, void *noteUser) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    if (!m->made || m->opened) { return 1; }
    ma_device_config config = ma_device_config_init(ma_device_type_playback);
    config.playback.format = ma_format_f32;
    config.playback.channels = (ma_uint32)channels;
    config.sampleRate = 0;
    config.periodSizeInFrames = (ma_uint32)(period > 1048576 ? 1048576 : period);
    config.performanceProfile = ma_performance_profile_low_latency;
    config.noFixedSizedCallback = MA_TRUE;
    config.noDisableDenormals = MA_TRUE;
    config.dataCallback = onData;
    config.notificationCallback = onNotification;
    config.pUserData = m;
    m->render = render;
    m->user = user;
    m->note = note;
    m->noteUser = noteUser;
    ma_result opened = m->nextOpen;
    m->nextOpen = MA_SUCCESS;
    if (opened == MA_SUCCESS) { opened = ma_device_init(&m->context, &config, &m->device); }
    if (opened != MA_SUCCESS) { return refusal(opened); }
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
#if defined(KAMA_AUDIO_PULSE)
    m->pulse = NULL;
    if (m->context.backend == ma_backend_pulseaudio) { readPulse(m); }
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

/* miniaudio refuses a device it has not initialized, or has let go of, so no state is checked here. */
int32_t kama_audio_ma_start(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
#if defined(KAMA_AUDIO_PULSE)
    /* The device is stopped, so its thread waits for this start: a reply to an ask made before the stop is stale. */
    m->pulseSeq = m->pulseSeq + 1;
    m->pulseAsked = 0;
    m->pulseAskedAt = 0;
    m->pulseKnown = 0;
#endif
    /* From here a stop is one nobody asked for, and a loss told before is over. A start miniaudio refuses leaves a device
       that should run: a reroute that finds it stopped is then a failure. */
    atomic_store_explicit(&m->stopAsked, 0, memory_order_release);
    atomic_store_explicit(&m->lost, 0, memory_order_release);
    return ma_device_start(&m->device) == MA_SUCCESS ? 0 : 1;
}

int32_t kama_audio_ma_stop(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    atomic_store_explicit(&m->stopAsked, 1, memory_order_release);
    return ma_device_stop(&m->device) == MA_SUCCESS ? 0 : 1;
}

void kama_audio_ma_close(void *at) {
    kama_audio_ma *m = (kama_audio_ma *)at;
    atomic_store_explicit(&m->stopAsked, 1, memory_order_release);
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
    if (atomic_load_explicit(&((kama_audio_ma *)at)->lost, memory_order_acquire)) { return 1; }
    return ma_device_get_state(&m->device) == ma_device_state_started ? 2 : 1;
}

int64_t kama_audio_ma_overloads(const void *at) {
    return atomic_load_explicit(&((kama_audio_ma *)at)->overloads, memory_order_relaxed);
}

int64_t kama_audio_ma_stamped(const void *at) {
    return atomic_load_explicit(&((kama_audio_ma *)at)->stampedCalls, memory_order_relaxed);
}

int32_t kama_audio_ma_clocked_backend(const void *at) {
    const kama_audio_ma *m = (const kama_audio_ma *)at;
    if (!m->made) { return 0; }
    if (m->context.backend == ma_backend_coreaudio) { return 1; }
    if (m->context.backend == ma_backend_pulseaudio) { return 2; }
    return 0;
}

int64_t kama_audio_ma_pulse_heard(int64_t arrived, int64_t read, int64_t written, int64_t transportUs, int64_t sinkUs,
                                  int64_t bpf, int64_t rate) {
    if (bpf < 1 || rate < 1) { return arrived; }
    /* The frames between, then nanoseconds in whole seconds and a remainder, so an index hours in overflows nothing. */
    int64_t frames = written / bpf - read / bpf;
    int64_t whole = frames / rate, part = frames % rate;
    int64_t between = whole * 1000000000 + part * 1000000000 / rate;
    return arrived + between - transportUs * 1000 + sinkUs * 1000;
}

int64_t kama_audio_ma_host_now(void) {
#if defined(__APPLE__)
    return (int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime());
#else
    return -1;
#endif
}
