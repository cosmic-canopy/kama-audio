/* @kama/audio's far side seam, in the worklet's instance alone (decisions 73 and 74): what src/farentry.kama calls,
   compiled only for the package's target AUDIO_WORKLET_INSTANCE, as that file is. Each reaches the processor appended to the
   instance (js/kama_audio_page.js, `$kamaAudioProcessor`) through the package's JS, which alone touches the instance's
   memory, so the program exports nothing for it. One instance a processor, so `user` names nothing here. Every int64
   is converted to a double, since one reaches JS as a BigInt. */
#ifndef KAMA_AUDIO_FAR_H
#define KAMA_AUDIO_FAR_H
#include <stddef.h>
#include <stdint.h>

/* Copy message `message`'s first `bytes` bytes, its head, into `into`: the host's inbox, at its delivery. */
void kama_audio_far_head(void *user, int64_t message, uint8_t *into, int64_t bytes);

/* audio::graph::FarPort's four functions: copy `floats` floats of message `message`'s samples, from float `at` of
   them, into `into`; let a landed message go; post `count` bytes at `bytes` back to the page, in a buffer the processor
   holds; and 1 when it holds one, else 0 (decision 81). */
void kama_audio_far_copy(void *user, int64_t message, int64_t at, float *into, int64_t floats);
void kama_audio_far_release(void *user, int64_t message);
void kama_audio_far_post(void *user, const uint8_t *bytes, ptrdiff_t count);
int32_t kama_audio_far_ready(void *user);

/* A rendered quantum out to the processor's outputs: `channels` channels of `frames` frames at `block`, each channel's
   in a row. */
void kama_audio_far_out(const float *block, int32_t channels, int32_t frames);

#endif
