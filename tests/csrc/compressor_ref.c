// The tests' reference for the package's DynamicsCompressorNode (AGENTS.audio.md decisions 130 and 131): WebKit's
// kernel as Chromium has it (third_party/blink/renderer/platform/audio/dynamics_compressor.cc and
// audio_utilities.cc, main, read 2026-12-25), ported line for line in float, as .scratch/aud30-step5d's probe holds
// Chrome 157's own samples to -146 dB of their power (RESEARCH.md §§ 24.7 and 24.8). What it changes from Chromium's:
// - any count of channels, the loudest detecting for all, where Chromium's holds two (decision 131);
// - a pre-delay of (unsigned)(0.006f * rate) frames at every rate, where Chromium's buffer caps it at 1,023;
// - every math call musl's (kama_libm.h, as `reproducible-float` builds the package's own kernel), where Chromium
//   calls fdlibm's powf, asinf and exp and the platform's powf, log10f, exp and sin;
// - an explicit makeup gain in dB beside the automatic one, Web Audio's editor's draft's `makeupGain`, which Chromium's
//   handler does not set;
// - its parameters clamped to their nominal ranges here, as Chromium's AudioParams clamp them before it reads them;
// - a key, a second input its detector hears in place of its own (decision 133), where Chromium's has one input, and
//   `audiotests_compressor_settle`, the state one with a key starts from, as silence without end leaves it;
// - `audiotests_compressor_clear_lines`, the package's rule for a channel its input no longer carries;
// - and `audiotests_compressor_attenuation`, the curve's attenuation alone, for the cases to find a level by.
//
// WebKit's notice, as Chromium's file carries it:
//
// Copyright (C) 2011 Google Inc. All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions
// are met:
//
// 1.  Redistributions of source code must retain the above copyright
//     notice, this list of conditions and the following disclaimer.
// 2.  Redistributions in binary form must reproduce the above copyright
//     notice, this list of conditions and the following disclaimer in the
//     documentation and/or other materials provided with the distribution.
// 3.  Neither the name of Apple Computer, Inc. ("Apple") nor the names of
//     its contributors may be used to endorse or promote products derived
//     from this software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY APPLE AND ITS CONTRIBUTORS "AS IS" AND ANY
// EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
// WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL APPLE OR ITS CONTRIBUTORS BE LIABLE FOR ANY
// DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
// (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
// LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
// ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
// (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
// THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include "kama_libm.h"
#include "compressor_ref.h"

// No multiply and add fused into one rounding, as kama's own C is compiled under `reproducible-float`
// (`-ffp-contract=off`), so the reference and the package's kernel round alike on every leg.
#pragma STDC FP_CONTRACT OFF

#define K_PI_OVER_TWO_FLOAT ((float)(3.14159265358979323846 / 2))
static const float kMeteringReleaseTimeConstant = 0.325f;
static const float kPreDelay = 0.006f;
static const float kSatReleaseTime = 0.0025f;
static const float kReleaseZone1 = 0.09f, kReleaseZone2 = 0.16f, kReleaseZone3 = 0.42f, kReleaseZone4 = 0.98f;
#define kABase (0.9999999999999998f * kReleaseZone1 + 1.8432219684323923e-16f * kReleaseZone2 - 1.9373394351676423e-16f * kReleaseZone3 + 8.824516011816245e-18f * kReleaseZone4)
#define kBBase (-1.5788320352845888f * kReleaseZone1 + 2.3305837032074286f * kReleaseZone2 - 0.9141194204840429f * kReleaseZone3 + 0.1623677525612032f * kReleaseZone4)
#define kCBase (0.5334142869106424f * kReleaseZone1 - 1.272736789213631f * kReleaseZone2 + 0.9258856042207512f * kReleaseZone3 - 0.18656310191776226f * kReleaseZone4)
#define kDBase (0.08783463138207234f * kReleaseZone1 - 0.1694162967925622f * kReleaseZone2 + 0.08588057951595272f * kReleaseZone3 - 0.00429891410546283f * kReleaseZone4)
#define kEBase (-0.042416883008123074f * kReleaseZone1 + 0.1115693827987602f * kReleaseZone2 - 0.09764676325265872f * kReleaseZone3 + 0.028494263462021576f * kReleaseZone4)

struct audiotests_compressor {
    float rate;
    int32_t capacity, ring;           // the channels it holds, and each one's delay ring, a power of two
    unsigned pre_delay_frames;
    float detector_average_, compressor_gain_, metering_release_k_, metering_gain_, reduction_;
    int pre_delay_read_index_, pre_delay_write_index_;
    float db_max_attack_compression_diff_;
    float ratio_, slope_, linear_threshold_, db_threshold_, db_knee_, knee_threshold_, db_knee_threshold_,
          db_yknee_threshold_, knee_;
    float* pre_delay_buffers_;        // `capacity` rings of `ring` frames
};

static float DecibelsToLinear(float decibels) { return kama__musl_powf(10, 0.05f * decibels); }
static float LinearToDecibels(float linear) { return 20 * kama__musl_log10f(linear); }
static float EnsureFinite(float x, float d) { return isfinite(x) ? x : d; }
static float FlushDenormalFloatToZero(float f) { return fabsf(f) < 1.175494350822287507969e-38f ? 0.0f : f; }
static float clampf(float x, float lo, float hi) { return x < lo ? lo : (x > hi ? hi : x); }

static float KneeCurve(const audiotests_compressor* w, float x, float k) {
    if (x < w->linear_threshold_) return x;
    return w->linear_threshold_ + (1 - (float)kama__musl_exp((double)(-k * (x - w->linear_threshold_)))) / k;
}
static float Saturate(const audiotests_compressor* w, float x, float k) {
    if (x < w->knee_threshold_) return KneeCurve(w, x, k);
    float db_x = LinearToDecibels(x);
    float db_y = w->db_yknee_threshold_ + w->slope_ * (db_x - w->db_knee_threshold_);
    return DecibelsToLinear(db_y);
}
static float KAtSlope(const audiotests_compressor* w, float desired_slope) {
    float db_x = w->db_threshold_ + w->db_knee_;
    float x = DecibelsToLinear(db_x);
    float x2 = 1, db_x2 = 0;
    if (!(x < w->linear_threshold_)) { x2 = (float)(x * 1.001); db_x2 = LinearToDecibels(x2); }
    float min_k = 0.1f, max_k = 10000, k = 5, slope = 1;
    for (int i = 0; i < 15; ++i) {
        if (!(x < w->linear_threshold_)) {
            float db_y = LinearToDecibels(KneeCurve(w, x, k));
            float db_y2 = LinearToDecibels(KneeCurve(w, x2, k));
            slope = (db_y2 - db_y) / (db_x2 - db_x);
        }
        if (slope < desired_slope) max_k = k; else min_k = k;
        k = sqrtf(min_k * max_k);
    }
    return k;
}
static float UpdateStaticCurveParameters(audiotests_compressor* w, float db_threshold, float db_knee, float ratio) {
    if (db_threshold != w->db_threshold_ || db_knee != w->db_knee_ || ratio != w->ratio_) {
        w->db_threshold_ = db_threshold;
        w->linear_threshold_ = DecibelsToLinear(db_threshold);
        w->db_knee_ = db_knee;
        w->ratio_ = ratio;
        w->slope_ = 1 / w->ratio_;
        float k = KAtSlope(w, 1 / w->ratio_);
        w->db_knee_threshold_ = db_threshold + db_knee;
        w->knee_threshold_ = DecibelsToLinear(w->db_knee_threshold_);
        w->db_yknee_threshold_ = LinearToDecibels(KneeCurve(w, w->knee_threshold_, k));
        w->knee_ = k;
    }
    return w->knee_;
}
static void initCurve(audiotests_compressor* w) {
    w->ratio_ = w->slope_ = w->linear_threshold_ = w->db_threshold_ = w->db_knee_ = w->knee_threshold_ = -1;
    w->db_knee_threshold_ = w->db_yknee_threshold_ = w->knee_ = -1;
}

audiotests_compressor* audiotests_compressor_new(float rate, int32_t channels) {
    audiotests_compressor* w = calloc(1, sizeof *w);
    if (!w) return NULL;
    w->rate = rate;
    w->capacity = channels;
    w->pre_delay_frames = (unsigned)(kPreDelay * rate);
    w->ring = 1024;
    while ((unsigned)w->ring <= w->pre_delay_frames) w->ring *= 2;
    w->pre_delay_buffers_ = calloc((size_t)channels * (size_t)w->ring, sizeof(float));
    if (!w->pre_delay_buffers_) { free(w); return NULL; }
    initCurve(w);
    w->detector_average_ = 0;
    w->compressor_gain_ = 1;
    w->metering_gain_ = 1;
    w->reduction_ = 0;
    w->pre_delay_read_index_ = 0;
    w->pre_delay_write_index_ = (int)w->pre_delay_frames;
    w->db_max_attack_compression_diff_ = -1;
    w->metering_release_k_ = (float)(1 - kama__musl_exp(-1 / ((double)rate * (double)kMeteringReleaseTimeConstant)));
    return w;
}

void audiotests_compressor_free(audiotests_compressor* w) {
    if (!w) return;
    free(w->pre_delay_buffers_);
    free(w);
}

float audiotests_compressor_reduction(const audiotests_compressor* w) { return w->reduction_; }

// Not Chromium's: silence's fixed point, an attenuation of 1, the gain at 1 and none metered.
void audiotests_compressor_settle(audiotests_compressor* w) {
    w->detector_average_ = 1;
    w->compressor_gain_ = 1;
    w->metering_gain_ = 0;
}

// Not Chromium's: channels `from` to `to`'s delay lines cleared, as the package clears a channel its input no longer
// carries (decision 131, as decision 128's filter does), so the tests can hold that rule too.
void audiotests_compressor_clear_lines(audiotests_compressor* w, int32_t from, int32_t to) {
    if (from >= to) return;
    memset(w->pre_delay_buffers_ + (size_t)from * (size_t)w->ring, 0, (size_t)(to - from) * (size_t)w->ring * sizeof(float));
}

float audiotests_compressor_makeup(float threshold, float knee, float ratio) {
    audiotests_compressor w;
    memset(&w, 0, sizeof w);
    initCurve(&w);
    float k = UpdateStaticCurveParameters(&w, clampf(threshold, -100, 0), clampf(knee, 0, 40), clampf(ratio, 1, 20));
    return LinearToDecibels(kama__musl_powf(1 / Saturate(&w, 1, k), 0.6f));
}

float audiotests_compressor_attenuation(float threshold, float knee, float ratio, float level) {
    audiotests_compressor w;
    memset(&w, 0, sizeof w);
    initCurve(&w);
    float k = UpdateStaticCurveParameters(&w, clampf(threshold, -100, 0), clampf(knee, 0, 40), clampf(ratio, 1, 20));
    return level <= 0.0001f ? 1 : Saturate(&w, level, k) / level;
}

void audiotests_compressor_process(audiotests_compressor* w, const float* in, const float* key, int32_t key_channels,
                                   float* out, int32_t channels, int32_t frames, float threshold, float knee,
                                   float ratio, float attack, float release, int32_t automatic, float makeup) {
    const float db_threshold = clampf(threshold, -100, 0), db_knee = clampf(knee, 0, 40), r = clampf(ratio, 1, 20);
    const float attack_time = clampf(attack, 0, 1), release_time = clampf(release, 0, 1);
    const float sample_rate = w->rate;
    const float k = UpdateStaticCurveParameters(w, db_threshold, db_knee, r);
    const float linear_post_gain = automatic ? kama__musl_powf(1 / Saturate(w, 1, k), 0.6f) : DecibelsToLinear(makeup);
    const float attack_frames = fmaxf(0.001f, attack_time) * sample_rate;
    const float release_frames = sample_rate * release_time;
    const float sat_release_frames = kSatReleaseTime * sample_rate;
    const float a = release_frames * kABase, b = release_frames * kBBase, c = release_frames * kCBase,
                d = release_frames * kDBase, e = release_frames * kEBase;
    const int mask = w->ring - 1;
    const unsigned kNumberOfDivisionFrames = 32;
    unsigned frame_index = 0;
    while (frame_index < (unsigned)frames) {
        w->detector_average_ = EnsureFinite(w->detector_average_, 1);
        const float desired_gain = w->detector_average_;
        const float scaled_desired_gain = kama__musl_asinf(desired_gain) / K_PI_OVER_TWO_FLOAT;
        float envelope_rate = 0;
        const int is_releasing = scaled_desired_gain > w->compressor_gain_;
        float db_compression_diff = 0;
        if (scaled_desired_gain == 0) db_compression_diff = is_releasing ? -1 : 1;
        else db_compression_diff = LinearToDecibels(w->compressor_gain_ / scaled_desired_gain);
        if (is_releasing) {
            w->db_max_attack_compression_diff_ = -1;
            db_compression_diff = EnsureFinite(db_compression_diff, -1);
            float x = db_compression_diff;
            x = clampf(x, -12, 0);
            x = 0.25f * (x + 12);
            const float x2 = x * x, x3 = x2 * x, x4 = x2 * x2;
            const float calc_release_frames = a + b * x + c * x2 + d * x3 + e * x4;
            const float kDbSpacing = 5;
            const float db_per_frame = kDbSpacing / calc_release_frames;
            envelope_rate = DecibelsToLinear(db_per_frame);
        } else {
            db_compression_diff = EnsureFinite(db_compression_diff, 1);
            if (w->db_max_attack_compression_diff_ == -1 || w->db_max_attack_compression_diff_ < db_compression_diff)
                w->db_max_attack_compression_diff_ = db_compression_diff;
            const float db_eff_atten_diff = fmaxf(0.5f, w->db_max_attack_compression_diff_);
            const float x = 0.25f / db_eff_atten_diff;
            envelope_rate = 1 - kama__musl_powf(x, 1 / attack_frames);
        }
        int read = w->pre_delay_read_index_, write = w->pre_delay_write_index_;
        float detector_average = w->detector_average_, compressor_gain = w->compressor_gain_;
        const unsigned left = (unsigned)frames - frame_index;
        const unsigned loop_frames = kNumberOfDivisionFrames < left ? kNumberOfDivisionFrames : left;
        for (unsigned f = 0; f < loop_frames; ++f) {
            float compressor_input = 0;
            for (int j = 0; j < channels; ++j) {
                const float undelayed_source = in[(size_t)j * (size_t)frames + frame_index];
                w->pre_delay_buffers_[(size_t)j * (size_t)w->ring + (size_t)write] = undelayed_source;
                const float abs_undelayed_source = undelayed_source > 0 ? undelayed_source : -undelayed_source;
                if (compressor_input < abs_undelayed_source) compressor_input = abs_undelayed_source;
            }
            if (key_channels >= 0) {
                compressor_input = 0;
                for (int j = 0; j < key_channels; ++j) {
                    const float heard = fabsf(key[(size_t)j * (size_t)frames + frame_index]);
                    if (compressor_input < heard) compressor_input = heard;
                }
            }
            const float scaled_input = compressor_input;
            const float abs_input = scaled_input > 0 ? scaled_input : -scaled_input;
            const float shaped_input = Saturate(w, abs_input, k);
            const float attenuation = abs_input <= 0.0001f ? 1 : shaped_input / abs_input;
            const float db_attenuation = fmaxf(2.0f, -LinearToDecibels(attenuation));
            const float db_per_frame = db_attenuation / sat_release_frames;
            const float sat_release_rate = DecibelsToLinear(db_per_frame) - 1;
            const int is_release = attenuation > detector_average;
            const float rate = is_release ? sat_release_rate : 1;
            detector_average += (attenuation - detector_average) * rate;
            detector_average = fminf(1.0f, detector_average);
            detector_average = EnsureFinite(detector_average, 1);
            if (envelope_rate < 1) {
                compressor_gain += (scaled_desired_gain - compressor_gain) * envelope_rate;
            } else {
                compressor_gain *= envelope_rate;
                compressor_gain = fminf(1.0f, compressor_gain);
            }
            const float post_warp_compressor_gain = (float)kama__musl_sin((double)(K_PI_OVER_TWO_FLOAT * compressor_gain));
            const float total_gain = linear_post_gain * post_warp_compressor_gain;
            const float db_real_gain = LinearToDecibels(post_warp_compressor_gain);
            if (db_real_gain < w->metering_gain_) w->metering_gain_ = db_real_gain;
            else w->metering_gain_ += (db_real_gain - w->metering_gain_) * w->metering_release_k_;
            for (int j = 0; j < channels; ++j)
                out[(size_t)j * (size_t)frames + frame_index] = w->pre_delay_buffers_[(size_t)j * (size_t)w->ring + (size_t)read] * total_gain;
            frame_index++;
            read = (read + 1) & mask;
            write = (write + 1) & mask;
        }
        w->pre_delay_read_index_ = read;
        w->pre_delay_write_index_ = write;
        w->detector_average_ = FlushDenormalFloatToZero(detector_average);
        w->compressor_gain_ = FlushDenormalFloatToZero(compressor_gain);
    }
    w->reduction_ = w->metering_gain_;
}
