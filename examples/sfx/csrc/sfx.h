#pragma once
#include <stdint.h>
/* examples/sfx's page JS (js/sfx.js), which `sfx live` on the web reads its output through: a stopgap until the
   examples' harness is one library (src/golden.kama). */
/* A recorder on the newest worklet node the package registered, a processor of the page's own that posts each quantum
   it is fed with its own count of the frames fed before it: 1 once its first quantum has come, 0 before, -1 when the
   browser refused it. */
int32_t sfx_tap(void);
/* The oldest quantum that came: both channels copied to `left` and `right`, `capacity` frames each at the most, and
   the context's frame of its first written at `frame`. Its frames, 0 when none came. */
int32_t sfx_read(float *left, float *right, int32_t capacity, double *frame);
/* The recorder's labels that would have lagged had it labelled each quantum with the worklet's `currentFrame` (AUD-52),
   as of its newest post, as three doubles at `out`: the quanta whose `currentFrame` less its count fell below the
   greatest before them, the quanta fed, and the frames its first read fell below the greatest. */
void sfx_lagged(double *out);
/* A Blob URL of the packed file at `path`, made once: written to `out` when `capacity` holds it, and its length in bytes
   answered, -1 when no file is packed there. The page route's worklet instance is loaded from it. */
int32_t sfx_url(const char *path, uint8_t *out, int32_t capacity);
