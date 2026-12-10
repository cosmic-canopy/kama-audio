/* The C seam of audio::MiniaudioDevice (src/miniaudio.kama): miniaudio's device layer natively (decision 17), with the
   OS's own output clock read beside it where the platform gives one (decision 60). Glue only: kama spells none of
   miniaudio's types, and asks this seam for the size and alignment of the block that holds them.

   One block holds miniaudio's context and device, which miniaudio points into, so it never moves: drawn from the
   program's memory at the make (decision 36) and given back after `kama_audio_ma_close`. Every call but the two
   callbacks is made on the program's thread. */
#ifndef KAMA_AUDIO_MINIAUDIO_H
#define KAMA_AUDIO_MINIAUDIO_H

#include <stdint.h>

/* The package's `DeviceRender`: frames of channels to write at `output`, channel c's frame f at
   `output[f * frameStride + c * channelStride]`. */
typedef void (*kama_audio_ma_render)(void *user, float *output, int32_t channels, int64_t frameStride,
                                     int64_t channelStride, int64_t frames);

/* What each callback tells the device's clock before it renders: its frames; and whether the OS said when its first
   frame reaches the device (`stamped`), at `at` nanoseconds on the host clock, at `position` on its own count of frames. */
typedef void (*kama_audio_ma_note)(void *user, int64_t frames, int32_t stamped, int64_t at, double position);

int64_t kama_audio_ma_size(void);
int64_t kama_audio_ma_align(void);

/* Makes the context in the block at `at`: miniaudio's null backend alone when `nullOutput`, else every backend this
   platform has but the null one, so a machine with no output refuses the open instead of playing to nothing.
   0 when made, 1 when no backend could be. */
int32_t kama_audio_ma_make(void *at, int32_t nullOutput);

/* The playback devices the context lists, or -1 when it cannot list them. */
int32_t kama_audio_ma_outputs(void *at);

/* Opens the device: playback, float32, `channels` channels at the device's own rate, `period` frames a callback asked
   for. 0 when opened, 1 when refused. */
int32_t kama_audio_ma_open(void *at, int32_t channels, int64_t period, kama_audio_ma_render render, void *user,
                           kama_audio_ma_note note, void *noteUser);

int64_t kama_audio_ma_rate(const void *at);     /* the device's rate, in whole Hz */
int64_t kama_audio_ma_period(const void *at);   /* the frames a callback asks for */

/* Frames from the OS's moment for a callback's first frame to its being heard: the device's and the stream's latency
   (decision 60). 0 where the OS gives no moment. */
int64_t kama_audio_ma_heard_after(const void *at);

/* Frames from a callback's entry to its first frame heard, read at the open: the stopgap where the OS gives no moment. */
int64_t kama_audio_ma_entry_latency(const void *at);

/* 1 when the OS's own clock is read: on CoreAudio, the render notify and the overload listener both installed. */
int32_t kama_audio_ma_counts(const void *at);

/* 0 when running or stopped, 1 when miniaudio refuses: before the open, after the close, or on its own account. */
int32_t kama_audio_ma_start(void *at);
int32_t kama_audio_ma_stop(void *at);

/* Stops the device for good and lets go of the device and the context. A second call changes nothing. */
void kama_audio_ma_close(void *at);

/* 0 unopened, 1 stopped, 2 running, 3 closed: miniaudio's own state, which any thread may read, once opened. */
int32_t kama_audio_ma_state(const void *at);

/* The times the OS said the device ran dry: CoreAudio's overloads. */
int64_t kama_audio_ma_overloads(const void *at);

/* The host clock now, in nanoseconds, as the OS converts its own stamps: on Apple, `mach_absolute_time` through
   `AudioConvertHostTimeToNanos`. -1 where the seam reads no OS clock. */
int64_t kama_audio_ma_host_now(void);

/* The callbacks the OS's own clock stamped since the open. */
int64_t kama_audio_ma_stamped(const void *at);

/* The backend, of those whose OS gives an output clock the seam reads: 1 CoreAudio, 2 PulseAudio (PipeWire's too,
   through pipewire-pulse), 0 any other. */
int32_t kama_audio_ma_clocked_backend(const void *at);

/* When the first frame of a callback writing at byte `written` of a PulseAudio stream is heard, on kama's clock
   (decision 78): its timing info, stamped `arrived` when its reply came, has byte `read` at the sink's input then,
   `transportUs` and `sinkUs` microseconds from being heard, as `pa_stream_get_time` reckons a position; `bpf` bytes a
   frame at `rate` frames a second. */
int64_t kama_audio_ma_pulse_heard(int64_t arrived, int64_t read, int64_t written, int64_t transportUs, int64_t sinkUs,
                                  int64_t bpf, int64_t rate);

#endif
