#pragma once
#include <stdint.h>
/* The tests' own page JS (tests/js/page.js), which the page route's cases use. */
/* A Blob URL, as UTF-8 at `out` (at most `capacity` bytes, NUL included): of packed file `text` (kind 0) or of the JS
   `text` itself (kind 1). Its length, or -1 when there is none. */
int32_t audiotests_url(int32_t kind, const char *text, uint8_t *out, int32_t capacity);
/* The gesture cases' handler, stopping a pointerdown's propagation at the document's body, added on the page's thread. */
void audiotests_stop_gesture(void);
/* 1 when the page is cross-origin isolated, 0 when it is not. */
int32_t audiotests_isolated(void);
/* An analyser on the newest worklet node, its window 32,768 frames: 1 once tapped, 0 while there is none; its newest
   frame, NaN before; and which of four values any frame of its window holds, a bit each, v0 the lowest. */
int32_t audiotests_tap(void);
double audiotests_tapped(void);
int32_t audiotests_scan(double v0, double v1, double v2, double v3);
/* The browser's own clock for the newest worklet node, as 7 doubles at `out`: its context's state (0 suspended,
   1 running, 2 closed, 3 another; -1 with no node), currentTime, its output timestamp's contextTime and
   performanceTime, performance.now(), baseLatency and outputLatency. */
void audiotests_browser_clock(double *out);
/* The placement cases' scripted clock (decision 125): the next context's worklet reads a `currentFrame` of `placedAt` plus
   `quantum` frames a read, its first read a quantum behind and every read from the tenth on two quanta behind; and the
   browser's own put back when no context took it. */
void audiotests_shadow(double placedAt, double quantum);
void audiotests_unshadow(void);
/* What the page's AudioContext refuses from here on: every one (kind 1), as a page whose browser finds no output does; one
   asked for a sample rate alone (2); none, but each destination takes no channel (3), as Firefox's does with no audio
   backend; or none, the browser's own put back (0). */
void audiotests_refuse_contexts(int32_t kind);
