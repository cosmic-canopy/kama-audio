#pragma once
#include <stdint.h>
/* examples/bench's page (js/bench.js, over web/shell.html's own script): what a hand does there comes to the program as
   acts, and what the bench reads goes back to be drawn. An act is four doubles, its kind, its index and its two values,
   as src/bench.kama numbers them. */
/* The page's controls made for a source named `name`, the sources in order. */
void bench_name(const char *name);
/* The oldest act a hand did that was not taken yet, written at `out`: 1, or 0 when there is none. */
int32_t bench_next(double *out);
/* The bench as it is now, `count` doubles at `state`, drawn: src/page.kama says their order. */
void bench_show(const double *state, int32_t count);
/* An act made as a hand makes it, by the page's own events on its own controls: 1, or 0 when the page has no such
   control. It comes back through `bench_next`. */
int32_t bench_act(double kind, double index, double a, double b);
/* What the page shows of source `index`, read back from its text: its distance in m, its height and its bearing in
   degrees, and its level in the left ear and the right in dB, -999 for silent, as five doubles at `out`. 1; 2 when its
   text was not written at the last `bench_show`, since it is written ten times a second; or 0 when it shows no such
   source. */
int32_t bench_shown(int32_t index, double *out);
/* `text` said on the page: why the bench stopped. */
void bench_say(const char *text);
/* A Blob URL of the packed file at `path`, made once: written to `out` when `capacity` holds it, and its length in bytes
   answered, -1 when no file is packed there. The page route's worklet instance is loaded from it. */
int32_t bench_url(const char *path, uint8_t *out, int32_t capacity);
