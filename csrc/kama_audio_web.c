/* @kama/audio's web device seam (csrc/kama_audio_web.h says what each call does), wasm only. Every page-side call goes
   through the package's page JS, which reaches emscripten's worklet functions only in a build with -sAUDIO_WORKLET, so
   a program built without it links, and its opens are refused. The guard is decision 66's: a callback marks itself
   inside before it reads the close's flag, and a close raises the flag before it reads the mark, each sequentially
   consistent, so either the close waits for that callback or the callback sees the flag and renders nothing.

   The start is three asynchronous steps, and only the last says the worklet has booted on the block: emscripten's
   `started` means it posted the boot, which the worklet runs later, writing to the stack. So the processor is always
   asked for once the thread started, a close or not, and the worklet's answer (`created`) ends the start: its messages
   come in order, so the boot is done. Firefox starts a thread for a context closed meanwhile, and Chrome refuses it.
   The context stays registered until its close has resolved and its start has ended, since the start's steps reach
   it through emscripten's table.

   Where `main` runs in a worker (decision 63), the page JS proxies every call that acts on the page, and the page
   publishes what only it can read: once each animation frame, and once a second while the page is hidden, `tick` reads
   the context's state into the control block and hands its timestamp and underruns to the device's `publish`, which
   crosses them to the program's thread as the latest value. */
#include "kama_audio_web.h"
#include <emscripten/webaudio.h>
#include <emscripten/em_asm.h>
#include <emscripten/stack.h>
#ifdef __EMSCRIPTEN_PTHREADS__
#include <emscripten/threading.h>
#endif
#include <math.h>
#include <stdbool.h>

/* The page JS (js/kama_audio_web.js). */
extern int32_t kama_audio_webjs_supported(void);
extern int32_t kama_audio_webjs_make(double rate, int32_t hint, double seconds, int32_t period, int32_t channels,
                                     double *out);
extern void kama_audio_webjs_hint(int32_t context, double *out);
extern void kama_audio_webjs_forget(int32_t context);
extern void kama_audio_webjs_begin(int32_t context, void *stack, int32_t bytes,
                                   void (*started)(EMSCRIPTEN_WEBAUDIO_T, bool, void *), void *block);
extern void kama_audio_webjs_processor(int32_t context, const WebAudioWorkletProcessorCreateOptions *options,
                                       void (*created)(EMSCRIPTEN_WEBAUDIO_T, bool, void *), void *block);
extern int32_t kama_audio_webjs_node(int32_t context, const char *name,
                                     const EmscriptenAudioWorkletNodeCreateOptions *options,
                                     EmscriptenWorkletNodeProcessCallback process, void *block);
extern void kama_audio_webjs_resume(int32_t context);
extern void kama_audio_webjs_unlock(int32_t context, const int32_t *wanted);
extern void kama_audio_webjs_suspend(int32_t context);
extern void kama_audio_webjs_close(int32_t context, void (*settle)(void *), void *block);
extern void kama_audio_webjs_release(int32_t context, int32_t node);
extern int32_t kama_audio_webjs_state(int32_t context);
extern void kama_audio_webjs_timestamp(int32_t context, double *out);
extern void kama_audio_webjs_stats(int32_t context, double *out);
extern void kama_audio_webjs_watch(int32_t (*tick)(void *), void *block);
extern void kama_audio_webjs_unwatch(void *block);
extern int32_t kama_audio_webjs_objects(void);
extern int32_t kama_audio_webjs_contexts(void);
extern double kama_audio_webjs_page_count(int32_t which);
extern void kama_audio_webjs_page_begin(int32_t context, const char *module, int32_t channels,
                                        void (*event)(void *, int32_t, double), void *block);
extern void kama_audio_webjs_page_post(int32_t context, const uint8_t *head, int32_t bytes, const void *segments,
                                       int32_t count);
extern int32_t kama_audio_webjs_page_receive(int32_t context, uint8_t *into, int32_t capacity);
extern void kama_audio_farjs_copy(double message, double at, float *into, double floats);
extern void kama_audio_farjs_release(double message);
extern void kama_audio_farjs_post(const uint8_t *bytes, int32_t count);

#define PROCESSOR "kama-audio"

/* The control block, at the base of the worklet's block; its stack follows it. */
typedef struct control {
    int32_t closing;   /* raised by a close, the guard: no render after it */
    int32_t asked;     /* the program's close was made */
    int32_t inside;    /* a callback is between its mark and its render's end */
    int32_t pending;   /* the start's asynchronous steps not yet done */
    int32_t closed;    /* the page's close has resolved */
    int32_t failed;    /* a start's step failed: the device can never play */
    int32_t wanted;    /* the program started the device and has not stopped it: the first gesture's listener reads it
                          (decision 70) */
    int32_t channels;
    int32_t context;
    int32_t node;
    int32_t worker;    /* opened off the page: the page publishes what only it can read (decision 63) */
    int32_t page;      /* where `worker`, the page's state as it last published it: 0 stopped, 1 running, 2 closed */
    int64_t first;     /* the worklet's currentFrame at its first callback, -1 before */
    int64_t room;      /* the stack left below the worklet's first callback, in bytes, -1 before */
    kama_audio_web_render render;
    void *user;
    kama_audio_web_publish publish;
    void *reading;
} control;

#define ALIGN16(n) (((n) + 15) & ~(int64_t)15)

/* What sits below the stack the render gets (decision 68, measured again in RESEARCH.md § 18.3): the worker's TLS, which
   _emscripten_wasm_worker_initialize puts at the stack's low end; in a build with pthreads, the worklet thread's record
   and its TSD slots, which _emscripten_init_pthread puts below that (656 bytes on emsdk 7.0.0); and the frame of the
   seam's own `process` (48 bytes in a release build, 144 in a debug one). A case holds the stack left below the first
   callback to the whole reserve, so a record that grows shows there. */
#ifdef __EMSCRIPTEN_PTHREADS__
#define THREAD_RECORD 1024
#else
#define THREAD_RECORD 0
#endif
#define CALLBACK_FRAME 256

#ifdef __EMSCRIPTEN_SHARED_MEMORY__
#define TLS_BYTES ((int64_t)__builtin_wasm_tls_size())
#else
#define TLS_BYTES 0   /* no shared memory, no worklet thread of the program's: the page route's build, and its instance */
#endif

static int64_t below(void) { return ALIGN16(TLS_BYTES) + THREAD_RECORD + CALLBACK_FRAME; }

int32_t kama_audio_web_supported(void) { return kama_audio_webjs_supported(); }

int32_t kama_audio_web_on_page(void) {
#ifdef __EMSCRIPTEN_PTHREADS__
    return emscripten_is_main_browser_thread() ? 1 : 0;
#else
    return 1;   /* with no pthreads, `main` runs on the page */
#endif
}

int64_t kama_audio_web_control_bytes(void) { return ALIGN16((int64_t)sizeof(control)); }

int64_t kama_audio_web_block_bytes(int32_t channels, int64_t quantum, int64_t reserve) {
    if (channels < 1 || quantum < 1 || reserve < 0) return -1;
    /* emscripten's processor: one output's AudioSampleFrame, then its frames, 16-aligned (its audio_worklet.js). */
    int64_t frames = (int64_t)channels * quantum * (int64_t)sizeof(float);
    int64_t stack = ALIGN16((int64_t)sizeof(AudioSampleFrame) + frames + 15) + ALIGN16(reserve) + below();
    int64_t total = kama_audio_web_control_bytes() + stack;
    return total > 0x7fffffff ? -1 : total;   /* emscripten takes the stack's size as 32 bits */
}

int32_t kama_audio_web_make(int64_t rate, int32_t hint, double seconds, int64_t period, int32_t channels,
                            int64_t *out) {
    double got[3] = { 0, 0, 0 };
    int32_t asked = period > 0x7fffffff ? 0x7fffffff : (int32_t)period;
    int32_t context = kama_audio_webjs_make((double)rate, hint, seconds, asked, channels, got);
    out[0] = (int64_t)llround(got[0]);
    out[1] = (int64_t)llround(got[1]);
    out[2] = (int64_t)llround(got[2]);
    return context;
}

void kama_audio_web_forget(int32_t context) { kama_audio_webjs_forget(context); }

static bool process(int numInputs, const AudioSampleFrame *inputs, int numOutputs, AudioSampleFrame *outputs,
                    int numParams, const AudioParamFrame *params, void *userData) {
    control *c = (control *)userData;
    __atomic_store_n(&c->inside, 1, __ATOMIC_SEQ_CST);
    if (__atomic_load_n(&c->closing, __ATOMIC_SEQ_CST)) {
        __atomic_store_n(&c->inside, 0, __ATOMIC_SEQ_CST);
        return false;   /* emscripten copies nothing back: the browser's own silence */
    }
    if (__atomic_load_n(&c->first, __ATOMIC_RELAXED) < 0) {
        int64_t room = (int64_t)emscripten_stack_get_current() - (int64_t)emscripten_stack_get_end();
        __atomic_store_n(&c->room, room, __ATOMIC_RELAXED);
        double frame = EM_ASM_DOUBLE({ return globalThis['currentFrame']; });
        __atomic_store_n(&c->first, (int64_t)frame, __ATOMIC_RELEASE);
    }
    AudioSampleFrame *out = &outputs[0];
    c->render(c->user, out->data, out->numberOfChannels, 1, out->samplesPerChannel, out->samplesPerChannel);
    __atomic_store_n(&c->inside, 0, __ATOMIC_SEQ_CST);
    return true;
}

static const WebAudioWorkletProcessorCreateOptions processor = { .name = PROCESSOR };

/* The start has ended: once the close has resolved too, the page lets the context and the node go. On the page's thread,
   as every step and the close's resolution are, so the two never race. */
static void ended(control *c) {
    __atomic_store_n(&c->pending, 0, __ATOMIC_SEQ_CST);
    if (__atomic_load_n(&c->closed, __ATOMIC_SEQ_CST)) kama_audio_webjs_release(c->context, c->node);
}

static void created(EMSCRIPTEN_WEBAUDIO_T context, bool ok, void *block) {
    control *c = (control *)block;
    if (ok && !__atomic_load_n(&c->closing, __ATOMIC_SEQ_CST)) {
        int counts[1] = { c->channels };
        EmscriptenAudioWorkletNodeCreateOptions options = {
            .numberOfInputs = 0, .numberOfOutputs = 1, .outputChannelCounts = counts };
        c->node = kama_audio_webjs_node(context, PROCESSOR, &options, process, block);
    } else if (!ok) {
        __atomic_store_n(&c->failed, 1, __ATOMIC_SEQ_CST);
    }
    ended(c);
}

static void started(EMSCRIPTEN_WEBAUDIO_T context, bool ok, void *block) {
    control *c = (control *)block;
    if (ok) {
        kama_audio_webjs_processor(context, &processor, created, block);
        return;
    }
    __atomic_store_n(&c->failed, 1, __ATOMIC_SEQ_CST);
    ended(c);
}

static int32_t tick(void *block);

/* A start's control block, as either route begins it. */
static void begun(control *c, int32_t context, int32_t channels) {
    c->closing = 0;
    c->asked = 0;
    c->inside = 0;
    c->pending = 1;
    c->closed = 0;
    c->failed = 0;
    c->wanted = 0;
    c->channels = channels;
    c->context = context;
    c->node = 0;
    c->worker = 0;
    c->page = 0;
    c->first = -1;
    c->room = -1;
    c->render = NULL;
    c->user = NULL;
    c->publish = NULL;
    c->reading = NULL;
}

void kama_audio_web_start(int32_t context, void *block, int64_t bytes, int32_t channels, kama_audio_web_render render,
                          void *user, kama_audio_web_publish publish, void *reading) {
    control *c = (control *)block;
    begun(c, context, channels);
    c->worker = reading ? 1 : 0;
    c->render = render;
    c->user = user;
    c->publish = publish;
    c->reading = reading;
    int64_t head = kama_audio_web_control_bytes();
    kama_audio_webjs_begin(context, (char *)block + head, (int32_t)(bytes - head), started, block);
    kama_audio_webjs_unlock(context, &c->wanted);
    if (reading) kama_audio_webjs_watch(tick, block);
}

/* The page route's start's events, on the page's thread (kama_audio_webjs_page_begin): 1 the start ended, `value` the
   node's handle or 0; 2 it failed; 3 the far side's first rendered frame; 4 the far side's open was lost. */
static void page_event(void *block, int32_t kind, double value) {
    control *c = (control *)block;
    if (kind == 1) {
        c->node = (int32_t)value;
        ended(c);
    } else if (kind == 2) {
        __atomic_store_n(&c->failed, 1, __ATOMIC_SEQ_CST);
        ended(c);
    } else if (kind == 3) {
        if (__atomic_load_n(&c->first, __ATOMIC_RELAXED) < 0) __atomic_store_n(&c->first, (int64_t)value, __ATOMIC_RELEASE);
    } else if (kind == 4) {
        __atomic_store_n(&c->failed, 1, __ATOMIC_SEQ_CST);
    }
}

void kama_audio_web_start_page(int32_t context, void *block, int32_t channels, const char *module) {
    control *c = (control *)block;
    begun(c, context, channels);
    kama_audio_webjs_page_begin(context, module, channels, page_event, block);
    kama_audio_webjs_unlock(context, &c->wanted);
}

void kama_audio_web_page_post(void *block, const uint8_t *head, ptrdiff_t bytes, const void *segments, ptrdiff_t count) {
    const control *c = (const control *)block;
    kama_audio_webjs_page_post(c->context, head, (int32_t)bytes, segments, (int32_t)count);
}

ptrdiff_t kama_audio_web_page_receive(void *block, uint8_t *into, ptrdiff_t capacity) {
    const control *c = (const control *)block;
    int32_t room = capacity > 0x7fffffff ? 0x7fffffff : (int32_t)capacity;
    return (ptrdiff_t)kama_audio_webjs_page_receive(c->context, into, room);
}

void kama_audio_web_resume(int32_t context, void *block) {
    __atomic_store_n(&((control *)block)->wanted, 1, __ATOMIC_SEQ_CST);
    kama_audio_webjs_resume(context);
}

void kama_audio_web_suspend(int32_t context, void *block) {
    __atomic_store_n(&((control *)block)->wanted, 0, __ATOMIC_SEQ_CST);
    kama_audio_webjs_suspend(context);
}

static void settle(void *block) {
    control *c = (control *)block;
    __atomic_store_n(&c->closed, 1, __ATOMIC_SEQ_CST);
    if (!__atomic_load_n(&c->pending, __ATOMIC_SEQ_CST)) kama_audio_webjs_release(c->context, c->node);
}

void kama_audio_web_guard(void *block) {
    control *c = (control *)block;
    __atomic_store_n(&c->closing, 1, __ATOMIC_SEQ_CST);
    while (__atomic_load_n(&c->inside, __ATOMIC_SEQ_CST)) { }
}

void kama_audio_web_close(int32_t context, void *block) {
    control *c = (control *)block;
    if (__atomic_exchange_n(&c->asked, 1, __ATOMIC_SEQ_CST)) return;
    kama_audio_web_guard(block);
    kama_audio_webjs_close(context, settle, block);
}

/* Closed once nothing of the worklet can touch the block: the page's close resolved and the start ended. Until then a
   closed context is still closing, so it is stopped. A start that failed can never play: closed too. */
int32_t kama_audio_web_state(int32_t context, const void *block) {
    const control *c = (const control *)block;
    if (__atomic_load_n(&c->closed, __ATOMIC_SEQ_CST)) return __atomic_load_n(&c->pending, __ATOMIC_SEQ_CST) ? 0 : 2;
    if (__atomic_load_n(&c->failed, __ATOMIC_SEQ_CST)) return 2;
    if (__atomic_load_n(&c->closing, __ATOMIC_SEQ_CST)) return 0;
    int32_t s = __atomic_load_n(&c->worker, __ATOMIC_RELAXED) ? __atomic_load_n(&c->page, __ATOMIC_ACQUIRE)
                                                               : kama_audio_webjs_state(context);
    return s == 2 ? 0 : s;
}

int32_t kama_audio_web_keeps(void) {
#ifdef __EMSCRIPTEN_PTHREADS__
    return 1;
#else
    return 0;
#endif
}

int32_t kama_audio_web_settled(const void *block) {
    const control *c = (const control *)block;
    return __atomic_load_n(&c->closed, __ATOMIC_SEQ_CST) && !__atomic_load_n(&c->pending, __ATOMIC_SEQ_CST);
}

/* What the page reads of when a frame is heard, on the page's thread: the direct read where `main` runs there, and the
   publisher's otherwise. */
static void heard(int32_t context, const control *c, int64_t *out) {
    out[0] = 0;
    out[1] = 0;
    out[2] = 0;
    out[3] = 0;
    int64_t first = __atomic_load_n(&c->first, __ATOMIC_ACQUIRE);
    if (first < 0 || __atomic_load_n(&c->closed, __ATOMIC_SEQ_CST)) return;
    double page[6] = { 0, 0, 0, 0, 0, -1 };
    kama_audio_webjs_timestamp(context, page);
    double rate = page[5];
    if (rate <= 0 || page[1] <= 0) return;
    int64_t frame = (int64_t)llround(page[0] * rate) - first;
    if (frame < 0) return;
    out[0] = 1;
    out[1] = frame;
    /* performanceTime on kama's clock: the page's emscripten_get_now() less the timestamp's age (RESEARCH.md § 18) */
    out[2] = (int64_t)llround((page[3] - (page[2] - page[1])) * 1e6);
    out[3] = (int64_t)llround(page[4] * 1e9);
}

void kama_audio_web_timestamp(int32_t context, const void *block, int64_t *out) {
    heard(context, (const control *)block, out);
}

void kama_audio_web_underruns(int32_t context, int64_t *out) {
    double stats[5] = { 0, 0, 0, 0, 0 };
    kama_audio_webjs_stats(context, stats);
    out[0] = stats[0] > 0 ? 1 : 0;
    out[1] = (int64_t)llround(stats[1]);
    out[2] = (int64_t)llround(stats[2] * stats[4]);
    out[3] = (int64_t)llround(stats[3] * stats[4]);
}

/* The publisher's tick, on the page's thread (decision 63): the page's state into the control block, then its timestamp
   and underruns to the device's `publish`. Once the page's close has resolved it publishes them, unknown, one last time
   and answers 0, which ends the watch; the state needs nothing then, since kama_audio_web_state answers from `closed`
   before it reads `page`. */
static int32_t tick(void *block) {
    control *c = (control *)block;
    int32_t closed = __atomic_load_n(&c->closed, __ATOMIC_SEQ_CST);
    __atomic_store_n(&c->page, kama_audio_webjs_state(c->context), __ATOMIC_RELEASE);
    int64_t t[4];
    int64_t u[4];
    heard(c->context, c, t);
    kama_audio_web_underruns(c->context, u);
    c->publish(c->reading, t[0], t[1], t[2], t[3], u[0], u[1], u[2], u[3]);
    return closed ? 0 : 1;
}

void kama_audio_web_unwatch(void *block) {
    const control *c = (const control *)block;
    if (__atomic_load_n(&c->worker, __ATOMIC_RELAXED)) kama_audio_webjs_unwatch(block);
}

int64_t kama_audio_web_room(const void *block) {
    const control *c = (const control *)block;
    return __atomic_load_n(&c->first, __ATOMIC_ACQUIRE) < 0 ? -1 : __atomic_load_n(&c->room, __ATOMIC_RELAXED);
}

void kama_audio_web_hint(int32_t context, double *out) { kama_audio_webjs_hint(context, out); }

int32_t kama_audio_web_objects(void) { return kama_audio_webjs_objects(); }

int32_t kama_audio_web_contexts(void) { return kama_audio_webjs_contexts(); }

int64_t kama_audio_web_page_count(int32_t which) { return (int64_t)llround(kama_audio_webjs_page_count(which)); }

/* The far side's port, in the worklet's instance: the processor's, by the instance's own `Module` (one instance a
   processor), so `user` names nothing here. */
void kama_audio_far_copy(void *user, int64_t message, int64_t at, float *into, int64_t floats) {
    (void)user;
    kama_audio_farjs_copy((double)message, (double)at, into, (double)floats);
}

void kama_audio_far_release(void *user, int64_t message) {
    (void)user;
    kama_audio_farjs_release((double)message);
}

void kama_audio_far_post(void *user, const uint8_t *bytes, ptrdiff_t count) {
    (void)user;
    kama_audio_farjs_post(bytes, (int32_t)count);
}
