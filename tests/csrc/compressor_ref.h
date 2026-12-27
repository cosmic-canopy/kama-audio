// The tests' reference for the package's DynamicsCompressorNode (AGENTS.audio.md decisions 130 and 131): WebKit's
// kernel as Chromium's dynamics_compressor.cc has it, compiled into the tests program alone, never into the package.
// compressor_ref.c says what it changed from Chromium's and carries WebKit's notice.
#ifndef AUDIOTESTS_COMPRESSOR_REF_H
#define AUDIOTESTS_COMPRESSOR_REF_H
#include <stdint.h>
typedef struct audiotests_compressor audiotests_compressor;
// A compressor at `rate` for at most `channels` channels, as its make leaves it; NULL with no room.
audiotests_compressor* audiotests_compressor_new(float rate, int32_t channels);
void audiotests_compressor_free(audiotests_compressor* c);
// Its state as endless silence leaves it, its detector and its gain at 1: how the package makes a compressor with a key.
void audiotests_compressor_settle(audiotests_compressor* c);
// One render quantum of `frames` frames of `channels` channels, `in` and `out` channel after channel `frames` apart,
// its parameters k-rate, each clamped to its nominal range; `automatic` nonzero for the automatic makeup gain, else
// `makeup` in dB. Always rendered, silence or not. Its detector hears `in`, or, `key_channels` at least 0, `key` alone,
// that many channels laid out as `in`'s, none of them silence.
void audiotests_compressor_process(audiotests_compressor* c, const float* in, const float* key, int32_t key_channels,
                                   float* out, int32_t channels, int32_t frames, float threshold, float knee,
                                   float ratio, float attack, float release, int32_t automatic, float makeup);
// Its meter, in dB: Chromium's `reduction` after the last quantum, 0 before the first.
float audiotests_compressor_reduction(const audiotests_compressor* c);
// Channels `from` to `to`'s delay lines cleared: the package's rule for a channel its input no longer carries.
void audiotests_compressor_clear_lines(audiotests_compressor* c, int32_t from, int32_t to);
// The automatic makeup gain in dB at `threshold`, `knee` and `ratio`: 20 log10((1 / curve(1))^0.6) on WebKit's curve.
float audiotests_compressor_makeup(float threshold, float knee, float ratio);
// The curve's attenuation of a frame whose loudest magnitude is `level`, as the detector takes it: shaped / level, or 1
// at or below 0.0001, at `threshold`, `knee` and `ratio`, each clamped to its nominal range.
float audiotests_compressor_attenuation(float threshold, float knee, float ratio, float level);
// Chrome 157's own output on the anchor's noise, its first frames (compressor_chrome.c), their count in `frames`.
const float* audiotests_chrome_noise(int32_t* frames);
#endif
