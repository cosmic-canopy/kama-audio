/* @kama/audio's web device seam, audio::WebAudioDevice's C half (decisions 12, 15, 53, 63, 66 to 68), wasm only: the
   page's AudioContext and the Wasm Audio Worklet, through the package's page JS (js/kama_audio_web.js).

   The worklet's thread runs on one block of the program's memory, drawn by the device at its open: a control block at
   its base, then the thread's stack (decision 68). The control block holds the guard a close raises (decision 66), so
   the block goes back only once the page's close has resolved and the start's asynchronous steps are done
   (kama_audio_web_settled). Every int64 crossing to the page is converted here, since an int64 reaches JS as a BigInt. */
#ifndef KAMA_AUDIO_WEB_H
#define KAMA_AUDIO_WEB_H
#include <stdint.h>

/* The device's render callback, audio::DeviceRender. */
typedef void (*kama_audio_web_render)(void *user, float *output, int32_t channels, int64_t frameStride,
                                      int64_t channelStride, int64_t frames);

/* 1 when the program was built for the shared route (-sAUDIO_WORKLET); 0 and every open refused otherwise. */
int32_t kama_audio_web_supported(void);

/* The block a device draws for the worklet: the control block's bytes, a multiple of 16, then the stack's for
   `channels` channels of `quantum` frames and a render reserve of `reserve` bytes: emscripten's copy of the frames and
   their structs, each quantum, below the render's own (decision 68), a multiple of 16. -1 when it would not fit. */
int64_t kama_audio_web_block_bytes(int32_t channels, int64_t quantum, int64_t reserve);
int64_t kama_audio_web_control_bytes(void);

/* Makes the page's context, suspended: `rate` 0 for the page's own, `hint` 0 interactive, 1 balanced, 2 playback or 3
   for `seconds`, `period` as its renderSizeHint, `channels` on its destination. Writes its rate, its quantum and its
   destination's most channels at `out`. Answers its handle, 0 when the page refuses the rate or the hint, or -1 when
   the destination has fewer than `channels`. */
int32_t kama_audio_web_make(int64_t rate, int32_t hint, double seconds, int64_t period, int32_t channels, int64_t *out);

/* Closes and forgets a context made by kama_audio_web_make that never started. */
void kama_audio_web_forget(int32_t context);

/* Starts the worklet's thread on `block` (`bytes` long), then its processor and a node of `channels` channels to the
   destination, each asynchronously; once the node is up, each quantum calls `render` with `user`, unless closed. */
void kama_audio_web_start(int32_t context, void *block, int64_t bytes, int32_t channels, kama_audio_web_render render,
                          void *user);

void kama_audio_web_resume(int32_t context);
void kama_audio_web_suspend(int32_t context);

/* Raises the guard and waits for a callback already rendering: no render follows its return (decision 66). The close's
   first half, and the tests' seam that holds the guard alone, the page's context still running. */
void kama_audio_web_guard(void *block);

/* Raises the guard, waits for a callback already rendering, then closes the page's context: no render follows its
   return (decision 66). A second close changes nothing. */
void kama_audio_web_close(int32_t context, void *block);

/* 0 stopped (suspended or interrupted), 1 running, 2 closed: the page's, or closed once its close resolved or a start's
   step failed. */
int32_t kama_audio_web_state(int32_t context, const void *block);

/* 1 once the page's close has resolved and the start's steps are done: no call of the worklet can touch the block. */
int32_t kama_audio_web_settled(const void *block);

/* When a frame is heard (decision 63), at `out`: known (0 or 1), the frame of the callbacks' stream, when in nanoseconds
   on kama's monotonic clock, and the output latency in nanoseconds. */
void kama_audio_web_timestamp(int32_t context, const void *block, int64_t *out);

/* What the page counts of its underruns (decision 15), at `out`: known (0 or 1, Web Audio 1.1's playbackStats), the
   events, the frames missed and the frames played, the missed among them. */
void kama_audio_web_underruns(int32_t context, int64_t *out);

/* For the tests: the latencyHint the page's context was made with, at `out` as doubles: 0 to 2 for a category, or 3
   and the seconds; -1 for none. */
void kama_audio_web_hint(int32_t context, double *out);

#endif
