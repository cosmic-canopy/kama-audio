#pragma once
#include <stdint.h>
/* examples/sfx's page JS (js/sfx.js), which `sfx live` on the web reads its output through: examples/loop's, its names
   its own, a stopgap until the examples' harness is one library (src/golden.kama). */
/* An analyser on the newest worklet node the package registered, its window 32,768 frames: 1 once tapped, 0 while there
   is none to tap. */
int32_t sfx_tap(void);
/* The analyser's newest window, its last `capacity` frames copied to `samples`, and its context's currentTime written at
   `time`. The frames copied, 0 when not tapped. */
int32_t sfx_window(float *samples, int32_t capacity, double *time);
/* A Blob URL of the packed file at `path`, made once: written to `out` when `capacity` holds it, and its length in bytes
   answered, -1 when no file is packed there. The page route's worklet instance is loaded from it. */
int32_t sfx_url(const char *path, uint8_t *out, int32_t capacity);
