/* @kama/audio's far side seam (csrc/kama_audio_far.h says what each call does), in the worklet's instance alone: the
   manifest compiles it only for its own target AUDIO_WORKLET_INSTANCE, which a program adopts, as src/farentry.kama is. */
#include "kama_audio_far.h"

extern void kama_audio_farjs_head(double message, uint8_t *into, int32_t bytes);
extern void kama_audio_farjs_copy(double message, double at, float *into, int32_t floats);
extern void kama_audio_farjs_release(double message);
extern void kama_audio_farjs_post(const uint8_t *bytes, int32_t count);
extern int32_t kama_audio_farjs_ready(void);
extern void kama_audio_farjs_out(const float *block, int32_t channels, int32_t frames);

void kama_audio_far_head(void *user, int64_t message, uint8_t *into, int64_t bytes) {
    (void)user;
    kama_audio_farjs_head((double)message, into, (int32_t)bytes);
}

void kama_audio_far_copy(void *user, int64_t message, int64_t at, float *into, int64_t floats) {
    (void)user;
    kama_audio_farjs_copy((double)message, (double)at, into, (int32_t)floats);
}

void kama_audio_far_release(void *user, int64_t message) {
    (void)user;
    kama_audio_farjs_release((double)message);
}

void kama_audio_far_post(void *user, const uint8_t *bytes, ptrdiff_t count) {
    (void)user;
    kama_audio_farjs_post(bytes, (int32_t)count);
}

int32_t kama_audio_far_ready(void *user) {
    (void)user;
    return kama_audio_farjs_ready();
}

void kama_audio_far_out(const float *block, int32_t channels, int32_t frames) {
    kama_audio_farjs_out(block, channels, frames);
}
