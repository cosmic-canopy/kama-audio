#define DR_WAV_IMPLEMENTATION
#define DR_WAV_NO_STDIO
#include "dr_wav.h"
#include "drwav_ref.h"

int32_t audiotests_drwav_info(const uint8_t* bytes, int64_t size, int64_t* out) {
    drwav w;
    if (!drwav_init_memory(&w, bytes, (size_t)size, NULL)) { return 0; }
    out[0] = w.channels;
    out[1] = w.sampleRate;
    out[2] = (int64_t)w.totalPCMFrameCount;
    drwav_uninit(&w);
    return 1;
}

int64_t audiotests_drwav_read(const uint8_t* bytes, int64_t size, float* out, int64_t frames) {
    drwav w;
    if (!drwav_init_memory(&w, bytes, (size_t)size, NULL)) { return -1; }
    drwav_uint64 got = drwav_read_pcm_frames_f32(&w, (drwav_uint64)frames, out);
    drwav_uninit(&w);
    return (int64_t)got;
}
