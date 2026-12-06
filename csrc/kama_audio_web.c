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
   it through emscripten's table. */
#include "kama_audio_web.h"
#include <emscripten/webaudio.h>
#include <emscripten/em_asm.h>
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
extern void kama_audio_webjs_suspend(int32_t context);
extern void kama_audio_webjs_close(int32_t context, void (*settle)(void *), void *block);
extern void kama_audio_webjs_release(int32_t context, int32_t node);
extern int32_t kama_audio_webjs_state(int32_t context);
extern void kama_audio_webjs_timestamp(int32_t context, double *out);
extern void kama_audio_webjs_stats(int32_t context, double *out);

#define PROCESSOR "kama-audio"

/* The control block, at the base of the worklet's block; its stack follows it. */
typedef struct control {
    int32_t closing;   /* raised by a close, the guard: no render after it */
    int32_t asked;     /* the program's close was made */
    int32_t inside;    /* a callback is between its mark and its render's end */
    int32_t pending;   /* the start's asynchronous steps not yet done */
    int32_t closed;    /* the page's close has resolved */
    int32_t failed;    /* a start's step failed: the device can never play */
    int32_t channels;
    int32_t context;
    int32_t node;
    int64_t first;     /* the worklet's currentFrame at its first callback, -1 before */
    kama_audio_web_render render;
    void *user;
} control;

#define ALIGN16(n) (((n) + 15) & ~(int64_t)15)

int32_t kama_audio_web_supported(void) { return kama_audio_webjs_supported(); }

int64_t kama_audio_web_control_bytes(void) { return ALIGN16((int64_t)sizeof(control)); }

int64_t kama_audio_web_block_bytes(int32_t channels, int64_t quantum, int64_t reserve) {
    if (channels < 1 || quantum < 1 || reserve < 0) return -1;
    /* emscripten's processor: one output's AudioSampleFrame, then its frames, 16-aligned (its audio_worklet.js). */
    int64_t frames = (int64_t)channels * quantum * (int64_t)sizeof(float);
    int64_t stack = ALIGN16((int64_t)sizeof(AudioSampleFrame) + frames + 15) + ALIGN16(reserve);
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

void kama_audio_web_start(int32_t context, void *block, int64_t bytes, int32_t channels, kama_audio_web_render render,
                          void *user) {
    control *c = (control *)block;
    c->closing = 0;
    c->asked = 0;
    c->inside = 0;
    c->pending = 1;
    c->closed = 0;
    c->failed = 0;
    c->channels = channels;
    c->context = context;
    c->node = 0;
    c->first = -1;
    c->render = render;
    c->user = user;
    int64_t head = kama_audio_web_control_bytes();
    kama_audio_webjs_begin(context, (char *)block + head, (int32_t)(bytes - head), started, block);
}

void kama_audio_web_resume(int32_t context) { kama_audio_webjs_resume(context); }

void kama_audio_web_suspend(int32_t context) { kama_audio_webjs_suspend(context); }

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
    int32_t s = kama_audio_webjs_state(context);
    return s == 2 ? 0 : s;
}

int32_t kama_audio_web_settled(const void *block) {
    const control *c = (const control *)block;
    return __atomic_load_n(&c->closed, __ATOMIC_SEQ_CST) && !__atomic_load_n(&c->pending, __ATOMIC_SEQ_CST);
}

void kama_audio_web_timestamp(int32_t context, const void *block, int64_t *out) {
    const control *c = (const control *)block;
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

void kama_audio_web_underruns(int32_t context, int64_t *out) {
    double stats[5] = { 0, 0, 0, 0, 0 };
    kama_audio_webjs_stats(context, stats);
    out[0] = stats[0] > 0 ? 1 : 0;
    out[1] = (int64_t)llround(stats[1]);
    out[2] = (int64_t)llround(stats[2] * stats[4]);
    out[3] = (int64_t)llround(stats[3] * stats[4]);
}

void kama_audio_web_hint(int32_t context, double *out) { kama_audio_webjs_hint(context, out); }
