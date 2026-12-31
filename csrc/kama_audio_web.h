/* @kama/audio's web device seam, audio::WebAudioDevice's C half (decisions 12, 15, 53, 63, 66 to 68), wasm only: the
   page's AudioContext and the Wasm Audio Worklet, through the package's page JS (js/kama_audio_web.js).

   The worklet's thread runs on one block of the program's memory, drawn by the device at its open: a control block at
   its base, then the thread's stack (decision 68). The control block holds the guard a close raises (decision 66), so
   the block goes back only once the page's close has resolved and the start's asynchronous steps are done
   (kama_audio_web_settled). Every int64 crossing to the page is converted here, since an int64 reaches JS as a BigInt. */
#ifndef KAMA_AUDIO_WEB_H
#define KAMA_AUDIO_WEB_H
#include <stddef.h>
#include <stdint.h>

/* The device's render callback, audio::DeviceRender. */
typedef void (*kama_audio_web_render)(void *user, float *output, int32_t channels, int64_t frameStride,
                                      int64_t channelStride, int64_t frames);

/* What the page publishes where `main` runs in a worker (decision 63), handed `reading` on the page's thread: the
   timestamp as kama_audio_web_timestamp writes it (known, frame, nanos, latency), then the underruns as
   kama_audio_web_underruns writes them (known, events, frames, total). */
typedef void (*kama_audio_web_publish)(void *reading, int64_t known, int64_t frame, int64_t nanos, int64_t latency,
                                       int64_t statsKnown, int64_t events, int64_t frames, int64_t total);

/* The route the build and the page give (decision 71): 1 the shared route, a build with -sAUDIO_WORKLET; 2 the page
   route, a build without it on a page that has AudioWorklet; 0 neither, and every open is refused. */
int32_t kama_audio_web_supported(void);

/* 1 when called on the page's thread, as every call is in a build without pthreads; 0 in a worker, `main`'s where it
   runs there (decision 63). */
int32_t kama_audio_web_on_page(void);

/* The block a device draws for the worklet: its head, then the stack's bytes for `channels` channels of `quantum` frames
   and a render reserve of `reserve` bytes: emscripten's copy of the frames and their structs, each quantum, below the
   render's own (decision 68), and what emscripten and the seam keep below the render (RESEARCH.md § 18.3), a multiple
   of 16. The head is the control block and the ring of `events` events after it (decision 101), a multiple of 16, and
   the whole block on the page route. -1 when it would not fit, or for no event. */
int64_t kama_audio_web_block_bytes(int32_t channels, int64_t quantum, int64_t reserve, int64_t events);
int64_t kama_audio_web_head_bytes(int64_t events);

/* Makes the page's context, suspended: `rate` 0 for the page's own, `hint` 0 interactive, 1 balanced, 2 playback or 3
   for `seconds`, `period` as its renderSizeHint, `channels` on its destination. Writes its rate, its quantum and its
   destination's most channels at `out`. Answers its handle, 0 when the page refuses the rate or the hint, -1 when the
   destination has fewer than `channels`, or -2 when the page has no output: no context at all, or
   one whose destination takes no channel. */
int32_t kama_audio_web_make(int64_t rate, int32_t hint, double seconds, int64_t period, int32_t channels, int64_t *out);

/* Closes and forgets a context made by kama_audio_web_make that never started. */
void kama_audio_web_forget(int32_t context);

/* Starts the worklet's thread on `block` (`bytes` long), then its processor and a node of `channels` channels to the
   destination, each asynchronously; once the node is up, each quantum calls `render` with `user`, unless closed. It
   adds the page's one-shot listener for the first gesture, which resumes the context if the device was started then
   (decision 70), and its listener for the context's `error`, which keeps the device's events in the head's ring until
   the close (decision 101). Given `reading`, for a device opened off the page, the page calls `publish` with it once
   each animation frame (once a second while hidden) until its close has resolved, and the device's state is the page's
   as it last published; with `reading` NULL, on the page, nothing is published and every read is made at the call. */
void kama_audio_web_start(int32_t context, void *block, int64_t bytes, int32_t channels, int64_t events,
                          kama_audio_web_render render, void *user, kama_audio_web_publish publish, void *reading);

/* The page route's start (decisions 71 to 75), on a block that is the control block alone: the page fetches the
   program's worklet instance from `module`, appends the package's processor, loads it, and makes its node of
   `channels` channels to the destination, asynchronously. The device's audio side is the far side in that instance,
   reached by the page port below; nothing of the program's memory is rendered. It adds the first gesture's listener
   and the `error` listener, as the shared route's start does. The far side's first rendered frame places the
   timestamp, as the worklet's first callback does on the shared route; a module the page cannot load, or a far side
   whose open was lost, closes it. */
void kama_audio_web_start_page(int32_t context, void *block, int32_t channels, int64_t events, const char *module);

/* The page port's three calls (audio::PagePort), `block` the device's: a flush posted to the far side, its segments
   (audio::PageSegment) appended; the next post the far side made, copied in, its bytes or 0; and the count at byte `at`
   of the newest post not yet read, or -1 when none waits, which takes nothing. */
void kama_audio_web_page_post(void *block, const uint8_t *head, ptrdiff_t bytes, const void *segments, ptrdiff_t count);
ptrdiff_t kama_audio_web_page_receive(void *block, uint8_t *into, ptrdiff_t capacity);
int64_t kama_audio_web_page_newest(void *block, int64_t at);

/* The device's start and stop. Each records the program's wish in the control block (decision 70), which the page's
   one-shot listener reads at the first gesture, and asks the page's context to resume or suspend. A resume asked for
   before the page's first gesture stays pending after it (RESEARCH.md § 7.2), so that listener resumes a started
   device's context inside the gesture's handler. */
void kama_audio_web_resume(int32_t context, void *block);
void kama_audio_web_suspend(int32_t context, void *block);

/* Raises the guard and waits for a callback already rendering: no render follows its return (decision 66). The close's
   first half, and the tests' seam that holds the guard alone, the page's context still running. */
void kama_audio_web_guard(void *block);

/* Raises the guard, waits for a callback already rendering, then closes the page's context: no render follows its
   return (decision 66). A second close changes nothing. */
void kama_audio_web_close(int32_t context, void *block);

/* 0 stopped (suspended or interrupted), 1 running, 2 closed: the page's, or closed once its close resolved or a start's
   step failed. */
int32_t kama_audio_web_state(int32_t context, const void *block);

/* 1 once the page's close has resolved, made only once the start's steps were done (decision 80): no call of the worklet
   can touch the block. */
int32_t kama_audio_web_settled(const void *block);

/* Where a start stands, for a case's words: 1 begun, 2 its thread started and its processor asked, 3 its processor
   made, 4 ended. */
int32_t kama_audio_web_step(const void *block);

/* The start's step when the page's close was made, for a case's words: 0 before. */
int32_t kama_audio_web_closed_at(const void *block);

/* 1 in a build with pthreads, where a block whose worklet's start was asked for is the program's for good (decision 69):
   emscripten links the worklet thread's record from the block's stack into the program's thread list and never unlinks
   it, so the next worklet's start would write into the block given back. 0 elsewhere. */
int32_t kama_audio_web_keeps(void);

/* When a frame is heard (decision 63), at `out`: known (0 or 1), the frame of the callbacks' stream, when in nanoseconds
   on kama's monotonic clock, and the output latency in nanoseconds. */
void kama_audio_web_timestamp(int32_t context, const void *block, int64_t *out);

/* What the page counts of its underruns (decision 15), at `out`: known (0 or 1, Web Audio 1.1's playbackStats), the
   events, the frames missed and the frames played, the missed among them. */
void kama_audio_web_underruns(int32_t context, int64_t *out);

/* The device's events (decision 101), on the program's thread: the oldest not yet taken, its kind (0 Failed, 2
   Rerouted) and its nanoseconds on kama's clock at `out`, answering 1, or 0 for none; and those the page had no room to
   keep. The page keeps one when its context fires `error`, once the task that fired it has ended: Rerouted where the
   context still runs, or the program has it stopped, and Failed where it left stopped a device the program started. */
int32_t kama_audio_web_take_event(void *block, int64_t *out);
int64_t kama_audio_web_events_dropped(const void *block);

/* For the tests: an `error` fired at the page's context, as a browser fires one; and the page's context suspended
   behind the program's back, its wish left as it was. */
void kama_audio_web_tell_error(int32_t context);
void kama_audio_web_suspend_behind(int32_t context);

/* Ends the page's publishing for `block`: once it returns, `publish` is not called again. Nothing for a device opened on
   the page. */
void kama_audio_web_unwatch(void *block);
/* For the tests: the stack left below the worklet's first callback, in bytes, -1 before it (decision 68). */
int64_t kama_audio_web_room(const void *block);
/* For the tests: where the device places its frames on the context's clock, the context's frame less the device's
   (decisions 58 and 125), -1 before its first callback. */
int64_t kama_audio_web_offset(const void *block);
/* For the tests: the audio objects the page has registered, contexts and nodes; 0 in a build without -sAUDIO_WORKLET. */
int32_t kama_audio_web_objects(void);
/* For the tests: the page's contexts this package made whose close was never asked of the page; 0 in a build without
   -sAUDIO_WORKLET. */
int32_t kama_audio_web_contexts(void);
/* For the tests: the latencyHint the page's context was made with, at `out` as doubles: 0 to 2 for a category, or 3
   and the seconds; -1 for none. */
void kama_audio_web_hint(int32_t context, double *out);

/* For the tests: the page route's messages, every device's on the page alike: 0 the posts the page has had from the far
   sides, 1 the buffers the far sides made for their posts. */
int64_t kama_audio_web_page_count(int32_t which);

#endif
