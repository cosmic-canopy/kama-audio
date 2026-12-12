// The tests' reference for the package's WAV reader (AGENTS.audio.md decision 84): dr_wav, compiled into the tests
// program alone, never into the package. dr_wav.h is dr_libs' at f12e197 (2026-11-11), public domain or MIT-0.
#ifndef AUDIOTESTS_DRWAV_REF_H
#define AUDIOTESTS_DRWAV_REF_H
#include <stdint.h>
// dr_wav's view of the WAV in `bytes`: out[0] its channels, out[1] its rate, out[2] its frames. 0 when it refuses it.
int32_t audiotests_drwav_info(const uint8_t* bytes, int64_t size, int64_t* out);
// dr_wav's float32 samples of the WAV in `bytes`, interleaved, `frames` frames at most; answers the frames read.
int64_t audiotests_drwav_read(const uint8_t* bytes, int64_t size, float* out, int64_t frames);
#endif
