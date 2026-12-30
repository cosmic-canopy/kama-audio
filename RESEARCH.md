# Audio: the owner's projects, Web Audio as browsers ship it, the native engines, kama's real-time model, and the state of the art

The design pass's evidence, gathered 2026-11-13 on the Mac (Apple M4, 16 GB, macOS 26.7.3) for the questions in
[AGENTS.audio.md](AGENTS.audio.md) § The design pass. Four research agents read the sources below; what each section
measured itself is marked *Measured*, and the probes are in `.scratch/aud-probe-*/` (git-ignored), each re-runnable
with its `run.sh`. *(unchecked)* marks a claim taken from one reading only. **Nothing here is a decision.** The
decisions are the owner's and go in AGENTS.audio.md with their reasons.

| Source | Version, as of 2026-11-13 |
|---|---|
| kama | 0.9.938+g94365be5, kyoten's pin, built from a clean clone on this Mac (§ 7 on 0.9.943+g590aa28a, § 9 on 0.9.945+gc474b5e9) |
| Chrome for Testing | 157.0.8103.50, pinned in `~/browsers`, headless and muted |
| Firefox | 160.0, pinned in `~/browsers`, headless, autoplay blocked |
| Safari | 27.2, the system's. Not measured yet: it has no headless mode, so a run waits for the owner |
| emscripten | emsdk 7.0.0 (`777e6e5d`), the latest; the Windows box verified 6.0.13 |
| node | 26.13.0 (§ 9's wasm legs) |
| Steam Audio | 4.8.1, its release's headers and its macOS and wasm libraries (§ 8, § 9) |

## 1. What the owner's projects already do

Read from friendly-fire-department (FFD), the-mallow-man (TMM) and cosmic-forge's `origin/main`, with paths.

- **Both games' audio is a miniaudio pull on its own thread, fed by an SPSC ring of flat value commands.**
  - miniaudio 0.11.25, f32, built with its decoding, encoding, resource manager and engine compiled out, and with
    `MA_NO_NULL`, so no device means silence rather than a fake device (FFD `audio/src/ffd_audio_native.c:14-25,89-102`).
  - The callback loads an atomic function pointer and calls kama's `RenderFn`, a `@foreignEntry`; a non-zero return
    latches the producer off and the device plays silence. Opening and starting are separate calls, so the synth is
    built at the device's real rate before the first callback (0 silent callbacks measured, FFD `docs/SPEC.md:1454`).
  - The ring: `InlineArray<AudioCmd>#(256)`, `Atomic<int32>` head and tail as monotonic counters masked only at the
    array, acquire and release. On overflow the producer drops the command and counts it; it never blocks. Levels go
    down the same ring as cues, so they stay ordered (FFD `engine/src/audio/core.kama:53-194,231-239`).
  - `renderInto` is `@noheap @onPanic(recover: 1)`: drain, synth, mix.
- **The mixers are pure kama, tested with no device.** FFD: 24 voices, Music, Sfx and Voice buses under a master,
  RBJ biquads, naive oscillators. TMM: 32 voices and 16 loop slots, quietest one-shot stolen, equal-power pan, gain
  ramps, linear-interpolated sample voices, a sealed sample bank of WAV PCM16/24 decoded whole before `start`, and 2D
  spatial only (earshot, −3 dB from behind, no height) (TMM `audio/src/synth.kama:31-59`, `space.kama:1-12`).
  - TMM's own open list: no limiter (output is clamped to ±1, "the seam a limiter replaces"), no PolyBLEP, a linear
    resampler, no streaming, sub-tick timing only to about one fill, no height (TMM `audio/README.md:211-217`). Steam
    Audio's HRTF is next on its roadmap (`ROADMAP.md:178`).
  - TMM renders offline byte-identically with `--capture-audio`, the device never opened (`game/src/audio.kama:603`).
- **Only FFD has a web leg, and it is pumped from the frame, not a worklet.** The frame calls the same `RenderFn` into an
  8192-frame scratch buffer, copies it into an `AudioBuffer`, and schedules an `AudioBufferSourceNode` at a cursor kept
  at most 40 ms ahead (FFD `audio/src/web.kama:92-112`, `ffd_audio_web.js:33,96-139`). No worklet, no shared memory, no
  thread. `resume()` only from a gesture. AGENTS.audio.md's "both games' … pumped from the frame on the web" overstated
  this: TMM has no web leg.
  - **Why no worklet:** FFD deferred it because cross-origin isolation "would break the relay's cross-origin
    WebSocket", never measured (FFD `docs/ROADMAP_DETAIL.md:1704-1707`). *Measured* below (§ 2.6): it does not.
- **Voice chat, two opposite choices.** Both use libopus 1.6.1 built fixed-point, so decoding is bit-identical on every
  leg, wasm included (16 kHz, 20 ms, 24 kbps; decode 6.8 µs and encode 375 µs in release, FFD `SPEC.md:1559-1585`).
  FFD jitter-buffers and decodes **on the audio thread**, through a `@noheap` function pointer; TMM decodes on the
  frame and hands the callback a sample ring, about 120–150 ms mouth to ear. Neither cancels echo.
- **cosmic-forge** generates its sounds offline (Python models, Csound, FluidSynth) with gates for loudness, true peak
  and loops exact to the sample, and plays them with an `<audio>` element on the web and nothing natively. CF-24: an
  `<audio>` element comes round a loop near its end, not on it; `AudioBufferSourceNode`'s `loopStart`/`loopEnd` would
  be exact, and natively that needs a mixer that wraps a buffer.
- **kama has no audio code of its own** (no std module, no example, 0.9.938).
- **Worth keeping:** the pull seam; the ring of flat commands with monotonic counters, dropped and counted, never
  blocking; levels on the ring with the cues; mixing in kama, tested offline; open and start apart; the latch; a sealed
  bank attached before start; timing the callback.
- **Problems they hit:** a module static is per isolate, so the first Opus adapter played nothing (FFD
  `mix.kama:128-133`); wasm's 64 KB stack forces state behind a pointer (FFD `core.kama:130-138`); `AudioDevice` is a
  `value`, not a `resource`. *(unchecked inference)* TMM's `int32` frame counters overflow after about 12.4 h at
  48 kHz, which a DAW would reach.

## 2. Measured: Web Audio as the browsers ship it

`.scratch/aud-probe-webaudio/`: a page served cross-origin isolated, run headless and muted in each pinned browser. It
reads the API's surface, never resumes a realtime context, and renders offline (`OfflineAudioContext`, 48 kHz) so
nothing is audible.

### 2.1 Web Audio 1.1 ships in Chrome only

| | Chrome 157 | Firefox 160 |
|---|---|---|
| `AudioContext.setSinkId`, `sinkId`, `onsinkchange` | yes | **no** (it has `mediaDevices.selectAudioOutput`, which Chrome lacks) |
| `renderSizeHint` → `renderQuantumSize` | yes: 256 is honoured realtime and offline; `"hardware"` gave 128 here | **no** |
| `AudioContext.playbackStats` (`AudioPlaybackStats`) | yes | no |
| `AudioContext.onerror` | yes | no |
| `getOutputTimestamp`, `baseLatency`, `outputLatency` | yes (`baseLatency` 5.33 ms, suspended) | yes (both 0 while suspended) |
| `renderCapacity` | no | no |
| `navigator.audioSession` | no | no |
| AudioWorklet, also in `OfflineAudioContext` | yes | yes |
| Web MIDI | yes | yes |
| `MediaStreamTrackProcessor`, `MediaStreamTrackAudioStats` | yes | no |
| cross-origin isolated, `SharedArrayBuffer` | yes | yes |

### 2.2 Decoding: WebCodecs decodes every common codec in both

`AudioDecoder.isConfigSupported`, 48 kHz stereo: Opus, FLAC, Vorbis, AAC-LC and MP3 are all supported in both
browsers. Encoding differs: Opus in both, AAC in Chrome only, Vorbis in Firefox only, FLAC in neither. WebCodecs takes
demuxed packets, so a container (Ogg, WebM, MP4, FLAC, WAV) is read by the program; `decodeAudioData` reads a whole
file in one call instead. `isConfigSupported` says what is claimed, not what decodes: **Safari fails FLAC and Vorbis
and half-passes MP3** in the web-platform tests (§ 3).

### 2.3 No built-in node makes the same samples in both browsers

Each case rendered 1 s of a deterministic noise buffer (or an oscillator) through one node; the samples were hashed and
compared. **Every hash differs.** By how much:

| Node | Chrome vs Firefox | So |
|---|---|---|
| `BiquadFilterNode` lowpass, `GainNode` with a linear ramp and `setTargetAtTime`, `StereoPannerNode`, `PannerNode` equal-power, `ConvolverNode` | RMS equal to 7 digits, samples within 2.4e-6 | the same algorithm, rounded differently |
| `OscillatorNode` sine | within 1.1e-5 | the same, a table of different precision |
| `OscillatorNode` sawtooth | RMS 0.4881 vs 0.4919 | different band-limiting |
| `AudioBufferSourceNode` at `playbackRate` 1.37 | RMS 0.4015 vs 0.3668, samples 0.22 apart | **different resamplers** |
| `AudioBufferSourceNode` started at a sub-sample time | samples 0.12 apart | **different sub-sample starts** |
| `PannerNode` HRTF | first samples of opposite sign | **different HRTF data** |
| `DynamicsCompressorNode`, defaults | RMS 0.43 vs 0.11 | **a different compressor** |
| `WaveShaperNode`, 4× oversampling | samples 1.85 apart | **different oversampling filters** |

**An `AudioWorkletNode` running the same code makes the same samples in both** (identical hash). So the web has no
single sound to match: a native implementation of Web Audio's nodes can match the spec, but not "the browser", since
the browsers disagree on exactly the nodes a game and a DAW lean on most (resampling, HRTF, compression). Only DSP the
program runs itself, in a worklet, sounds the same in every browser and can be held bit-exact to native.

### 2.4 The cost of voices: one wasm worklet is 2.7 to 4 times cheaper than built-in nodes

`.scratch/aud-probe-mixcost/`, on a quiet machine. N looping voices, each read at its own playback rate, given a gain
and panned equal-power to stereo, rendered offline for 10 s at 48 kHz. Three ways: as built-in nodes
(`AudioBufferSourceNode` → `GainNode` → `StereoPannerNode`, three nodes a voice); as one `AudioWorkletNode` whose
processor calls a 758-byte wasm mixer (`mix.c`, `emcc -O3 -msimd128`) each 128-frame quantum; and as the same C built
natively (`clang -O3`) and called the same way. Milliseconds of one M4 core per second of audio, the median of three:

| Voices | Chrome, built-in | Chrome, wasm worklet | Firefox, built-in | Firefox, wasm worklet | native C |
|---|---|---|---|---|---|
| 64 | 14.5 | 6.8 | 21.2 | 5.7 | 4.8 |
| 256 | 59.0 | 23.0 | 87.7 | 21.7 | 19.2 |
| 1024 | 241.0 | 90.6 | 352.5 | 87.5 | 77.0 |

- At 1024 voices the worklet is **2.7× cheaper** than built-in nodes in Chrome and **4.0×** in Firefox, and within
  **18%** (Chrome) and **14%** (Firefox) of native. At 64 voices the worklet's fixed cost a quantum shows (1.4× native
  in Chrome).
- **The comparison is close, not exact.** Each browser's `AudioBufferSourceNode` uses its own resampler (§ 2.3: they
  differ), where `mix.c` interpolates linearly, and Firefox's costs more; a better resampler costs the worklet too.
  `mix.c` stands in for the C kama would emit for the same loop, and kama's release wasm is `-Oz`, not `-O3` (§ 5).
  Offline rendering measures the work, not a realtime callback's deadline.

### 2.5 kama compiled to wasm runs in an AudioWorklet

Measured by the kama agent (§ 5), re-run here where marked. kama's own DSP, through emscripten's Wasm Audio Worklets
(`"emSettings": {"AUDIO_WORKLET": 1, "WASM_WORKERS": 1}` and a C seam on `emscripten/webaudio.h`), rendered on the
worklet thread in Chrome for Testing 157: "48384 frames rendered by the worklet after 59 ticks; context running=1, on
worklet thread=1". With a panic forced every quantum, `@onPanic` recovered all 376 and audio kept running. Two things
stand in the way, both in § 5: a C seam with `_Thread_local` or `_Atomic` does not link without a workaround (KAUD-1,
re-run here), and a program that spawns runs `main` in a worker, where `AudioContext` does not exist (re-run here:
`PROXY_TO_PTHREAD=1` in its link).

### 2.6 Cross-origin isolation keeps cross-origin WebSockets

`.scratch/aud-probe-isolation/`: a page served with `Cross-Origin-Opener-Policy: same-origin`, opening a WebSocket to
another origin and loading an image from it that sends no `Cross-Origin-Resource-Policy`.

| COEP | Chrome 157 | Firefox 160 |
|---|---|---|
| `require-corp` | isolated; WebSocket connects and receives; image **blocked** | the same |
| `credentialless` | isolated; WebSocket connects and receives; image **loads** | the same |

So isolation does not cost a multiplayer game its relay. Its real cost is a cross-origin subresource that sends no CORP
header, which `credentialless` admits (without cookies). Safari's support for `credentialless` is to be measured.

## 3. Web Audio's state of the art, from its sources

Read by the web agent from the specs, MDN's compatibility data (browser-compat-data 8.1.9, 2026-11-12), wpt.fyi,
chromestatus and release notes. Safari's rows are from those sources, not measured here.

- **There is no Web Audio 2.** The draft 2026 charter: "Rather than creating a v2.0, Web Audio API will be maintained
  by updating the Recommendation" (<https://w3c.github.io/charter-drafts/2026/audio-wg.html>). **Web Audio 1.1** is a
  Working Draft (2026-09-22, <https://www.w3.org/TR/2026/WD-webaudio-1.1-20260922/>), expected to close in Q4 2026. It
  adds `setSinkId`, `onerror`, `playbackStats`, `renderSizeHint` (1 frame to 6 s), an `"interrupted"` state, a
  worklet-wide `port`, and chunked offline rendering.
- **Who ships it** (Safari from the sources; Chrome and Firefox agree with § 2.1):

  | | Chrome/Edge | Firefox | Safari |
  |---|---|---|---|
  | `setSinkId` | 110 | no | no |
  | `onerror` | 128 | no | no |
  | `"interrupted"` | 136 | no | yes |
  | `playbackStats` | 146 | no | no |
  | `renderSizeHint` | 153 | no ("no signal") | no ("no signal") |
  | worklet-wide `port` | 160, planned | 138 | no |
  | `COEP: credentialless` | 96 | 119 | **no**, so isolation on Safari means `require-corp` |
  | WebCodecs `AudioDecoder` | 94 | 130, desktop only | 26 |
  | Web MIDI | 43, with a prompt since 124 | 108, desktop, behind a site-permission add-on | **no** |
  | `navigator.audioSession` | no | 155, behind a pref | 16.4 |

- **AudioWorklet** is everywhere (Chrome 66, Firefox 76, Safari 14.1). `process()`'s arguments allocate each block,
  feeding the collector; MessagePort is "suboptimal for real-time audio" (Chrome's own guidance); and a worklet agent
  cannot block (HTML: `canBlock` is false), so **`Atomics.wait` is refused there** and emscripten moved worklet locks to
  spinlocks (emscripten#22962). A worklet polls; only a worker waits.
- **emscripten's Wasm Audio Worklets** have existed since 3.1.32 (2023): one audio thread per context, a Wasm Worker,
  no `fetch` inside, no blocking. 4.0.23 (2026-01-10) added `-sENVIRONMENT=worklet`, **which runs without shared
  memory**: the route for a page that cannot be cross-origin isolated. 7.0.0 passes `renderSizeHint` through.
- **What production does on the web:**
  - **FMOD 2.03:** the whole mixer in wasm, out through an AudioWorklet (or `ScriptProcessorNode`); its threaded build
    needs isolation.
  - **openDAW:** a Rust engine in wasm as the worklet's processor, the default since mid 2026; it hosts **WebCLAP**
    plugins (CLAP compiled to wasm) since 2026-10-08.
  - **Godot 4:** its web export defaults to "Sample" playback, built-in `AudioBufferSourceNode`s and `GainNode`s,
    because its "Stream" mode fills the worklet's ring from the main thread and crackles without threads. In Sample
    mode "AudioEffects are not supported". Godot pans in 3D itself, as gains.
  - **Unity 6.3:** built-in Web Audio, not FMOD, on the web: volume only, no effects, no microphone.
  - So the engines that keep their features on the web run them in wasm in a worklet; the ones on built-in nodes give
    features up there.
- **Plugins for a DAW on the web:** WAM 2.0 has gone quiet (its API last published 2023-03-06); the momentum is
  **WebCLAP**, CLAP in wasm hosted in an `AudioWorkletNode`, its spec still a drafting sandbox
  (<https://github.com/free-audio/web-clap>).
- **Decoding:** `decodeAudioData` takes a whole file and makes main-thread `AudioBuffer`s. WebCodecs runs in workers.
  wpt.fyi, 2026-11-13: AAC and PCM pass everywhere; Opus 11/11 Chrome, 10/11 Firefox, 9/11 Safari; **Safari fails FLAC
  (0/10) and Vorbis (0/10) and half-passes MP3 (6/10)**, and Firefox passes Vorbis 6/10. So the web cannot lean on the
  browser for every codec.
- **Latency:** measured round trips (WAC 2025, loopback): MacBook Pro 2021, Firefox 38.9 ms, Chrome 52.3 ms, Safari
  100 ms; Windows 10, Chrome 62.8 ms, Firefox 104.7 ms. Chrome 153 on an M4 Mac with an RME interface: 25.7 ms at 64
  frames, 28.6 at 128, 31.5 at 256.
- **iOS:** contexts start suspended until a gesture; the default session is `ambient`, so the silent switch mutes Web
  Audio unless `navigator.audioSession.type = "playback"` (iOS 17+).
- **Spatial:** `PannerNode`'s HRTF is one generic IRCAM set in Chromium and Firefox (Firefox's code is Blink's), with no
  personal (SOFA) HRTFs and no room model; but the two still render differently (§ 2.3). Resonance Audio's web SDK is
  archived (2022). Steam Audio's wasm build is experimental with open link errors (steam-audio#496). WebXR has no audio
  API: spatial audio in XR is Web Audio driven by the head pose.

## 4. The native engines and devices

Read by the native agent from each project's repository, licence files and release pages, 2026-11-13.

- **Native implementations of Web Audio's graph:**
  - **web-audio-api-rs** 1.8.0 (2026-11-12), MIT: 21 node types, a Rust `AudioWorkletProcessor`, 5172 WPT subtests
    passing and 405 failing (2026-07-20, through IRCAM's Node binding). **No C API**, and none in its dependents; its
    device layer is cpal or cubeb with no documented custom-device hook; **Symphonia (MPL-2.0) is a required
    dependency**; and Rust has no PS5 or Xbox target and Switch only as Tier-3 `no_std`, which **blocks consoles**.
  - **LabSound**, BSD-2, C++: no release since 2023-02, spec coverage unstated, no AudioWorklet.
  - Nothing written in C.
- **Device layers:**

  | | Licence | Backends | What it exposes |
  |---|---|---|---|
  | **miniaudio** 0.11.26 (2026-10-31) | public domain or MIT-0 | WASAPI, CoreAudio, AAudio, OpenSL, ALSA, PulseAudio, JACK, Web Audio, a null device, and **a custom backend** (a vtable the program supplies); `dev-0.12` adds PipeWire | WASAPI exclusive and `IAudioClient3` low-latency shared, CoreAudio buffer size and sample rate change, AAudio exclusive, duplex, enumeration. No ASIO, no device added/removed events |
  | cubeb (Mozilla) | ISC | its macOS and Linux backends are Rust | AEC/NS/AGC, device-collection events |
  | SDL3 audio 3.4.20 | zlib | adds PipeWire, consoles' homebrew | shared WASAPI only, device events |
  | RtAudio 6.0.1, PortAudio 19.7 | MIT-like | **ASIO**; no mobile | |

- **The licences that bind a DAW:** **VST3's SDK is MIT since 3.8** (Steinberg, 2025-10-29). **The ASIO SDK is GPLv3
  or proprietary** (October 2025), so ASIO can only be a separate, optional package, never in this MIT OR Apache-2.0
  one. **CLAP** is MIT with a C ABI; LV2 is ISC.
- **Spatial:** **Steam Audio is Apache-2.0** (open-sourced 2024-02-19; 4.8.1, 2026-02-11), a C API, HRTF from SOFA
  files, Ambisonics, occlusion, transmission, reflections, convolution reverb; Windows, Linux, macOS, Android arm64,
  iOS (Quest not named). Meta's XR Audio SDK is frozen at v85 ("final version"). OpenAL Soft is LGPL, awkward to link
  statically on iOS and consoles. miniaudio's spatializer has no HRTF and no occlusion.
- **Decoders and resamplers, all permissive:** libopus 1.6.1 (BSD-3), dr_flac, dr_wav, dr_mp3 (public domain or
  MIT-0), stb_vorbis (public domain or MIT), libFLAC 1.5.0 (BSD); r8brain-free-src 7.7 (MIT), libsamplerate 0.2.2
  (BSD-2), speexdsp 1.2.1 (BSD-3). **Avoid fdk-aac** ("NO PATENT LICENSE"): AAC natively through the OS's decoder.
- **What the state of the art covers**, as Wwise, FMOD 2.03, Unreal 5.9 (MetaSounds, Quartz) and Unity 6.2 have it:
  voices with virtualization and concurrency rules, buses and VCAs, snapshots, ducking and sidechain, a DSP graph,
  spatial audio with occlusion, rooms and portals, streaming, and sample-accurate scheduling. A DAW adds parallel graph
  scheduling, plugin delay compensation, plugin isolation and offline bounce (Tracktion Engine, Ardour). **Web Audio's
  graph has none of the first list but sample-accurate automation, and none of the DAW's**: every one sits above the
  graph, in every architecture.

## 5. kama 0.9.938 for real-time audio

From the pin and its source (`.scratch/kama-pin-src` in kyoten), by the kama agent; *re-run here* where marked. Its
probes are in `.scratch/aud-probe-kama/`.

- **Callbacks from C:** an `fnptr` handed to C is `@foreignEntry` (it may run on a thread kama did not make). Module
  statics are `_Thread_local`, and reading one assigned outside the region is a compile error ("carry the state through
  the pointer the C API hands the callback instead"), which is the peers' "state only through `user`". A C pthread
  called a `@noheap @onPanic` kama render 4 × 256 frames, and a forced bounds panic was recovered every block.
- **`@noheap` proves no allocation, transitively, and nothing else.** *Re-run here:* it accepts a `Locked` window,
  `Atomic.wait`, `sleep` and `println` (KAUD-2). `@noparks` on the callback's type refuses waits on another task, but
  still admits a `Locked` window, `sleep` and output. A blocking check is planned upstream as KR-79.
- **Atomics:** `Atomic<T>` over integers, `bool`, floats and `UnsafePtr`, five memory orders, CAS with separate
  orders, wait and notify; no fence, no weak CAS. **No lock-free SPSC ring in std** (`Channel` is one mutex), so the
  rings are this package's, as they were the peers'.
- **SIMD:** `Simd<T>#(N)`, 128 bits, lowers to SSE2, NEON or wasm `v128`, and works inside `@noheap`; no FMA, nothing
  wider. `reproducible-float` turns off FMA contraction and compiles musl's 14 math functions into the program, so
  `sin` and `exp` give the same bits on every target, all or nothing per program. `debug.optimize` builds named
  packages at release level in a debug build, written for DSP ("1.36 ms a frame in debug against 14.8 µs").
- **The web leg:** a package ships JS with `jsLibraries` and sets emscripten's settings with `emSettings`, which reach
  the consumer. Every wasm build gets `-msimd128`; **release is `-Oz`**, not `-O3`. A program that spawns gets
  `-pthread` and `PROXY_TO_PTHREAD=1`, so its `main` runs in a worker (*re-run here*), where `AudioContext` is not
  defined: the web seam has to create and drive the context on the page's thread, as an emscripten JS library function
  can with `__proxy: 'sync'` (not yet probed). `kama run` sends COOP and COEP when the memory is shared.
- **`kama run --target WASM --headless` never starts a realtime context:** it cannot pass an autoplay flag or a
  gesture, so the worklet rendered 0 frames in Firefox 160 and Chrome for Testing 157 (unchecked; a test renders
  offline in any case).
- **Vendoring:** a C library is sources under `third_party/` gated per target (`"compileFor": ["!ARCH_WASM32"]`), as
  `@kama/window` vendors SDL 3; a package never ships binaries. miniaudio would be one header and one `.c` there.

## 6. Area 2, measured

Probes for area 2 ([AGENTS.audio.md](AGENTS.audio.md) § The design pass, 2), run 2026-11-13 on the Mac in the
pinned browsers, headless. Each worklet writes zeros, so nothing could be heard. Each probe re-runs with its `run.sh`
and writes `results/`. **A quantum is 128 frames, 2.67 ms at 48 kHz.** Chrome reports underruns through
`AudioContext.playbackStats`. Firefox has no such API, so its underruns are unknown, not zero.

- **A realtime context runs headless in both browsers** when Chrome is given `--autoplay-policy=no-user-gesture-required`
  and Firefox `media.autoplay.default=0`. This corrects § 5's "0 frames": what was missing was the autoplay switch.
- **Headless Chrome slows frames to 15 Hz** on a page that draws nothing. A page that changes the DOM each frame keeps
  60 Hz, so the probes do that.

### 6.1 The ring, in kama (`.scratch/aud-probe-ring/`)

The peers' single-producer ring, written in kama: `Atomic<int64>` head and tail as monotonic counters on separate
128-byte lines (the M4's line size), and an acquire load and a release store on each side. Each command is a typed
`type value` of 48 bytes, holding an enum whose variants carry payloads, stored in an `InlineArray`. FFD had left that
shape unprobed. The consumer is a C thread calling a `@noheap @onPanic` kama drain through the pointer C hands it, as
an audio callback will.

- **10⁷ commands with nothing lost or reordered, natively:**
  - every sequence number in order and every checksum intact, in each of 13 release runs, at 27 to 35 million
    commands a second (8.6 million in debug);
  - **on wasm**, between the main thread and a Wasm Worker under node: the same, at 16 million a second.
- **The test catches a missing release.** With the publish and its read made relaxed, 3 of 5 release runs on the M4
  delivered 1 to 8 torn or reordered commands. The M4's memory model is weak enough to show it.
- **ThreadSanitizer is not the evidence.** Apple clang 21's TSan reports a plain race and relaxed message passing on
  one scalar, but stays silent on the ring with its release and acquire removed. That holds for kama's ring and for
  the same ring written in plain C.
- **The atomics are real hardware atomics:**
  - the emitted C calls `__atomic_load_n` and `__atomic_store_n` with the stated orders, through std's width switch;
  - on wasm, `Atomic<int64>` is `i64.atomic.load` and `i64.atomic.store`, lock-free, with no lock in the C. Every
    wasm atomic is sequentially consistent, so acquire and release cost no less there.
- **A safe function can call `storeExplicit`:** kama's `unsafe` marks a body, not a call, so a ring's `push` need not
  be `unsafe`.
- **kama holds a program's DSP to the real-time rules through a contract** (`aud-probe-ring/contract/`):

  | The check | Result |
  |---|---|
  | an implementation of a `@noheap` contract member that is not itself `@noheap` | refused |
  | a `@noheap fn` calling through a contract value, a generic or not | the walk enters every implementation, and refuses one that allocates |
  | `@noparks` on a contract member | refused: kama allows it only on a `fnptr` type |
  | a render `fnptr` typed `@noheap @noparks`, calling a processor held as an `Owned<Processor>` | the walk finds a `wait` in any implementation and refuses it |

  So the render callback's type carries both checks for every processor a program could hand the engine. What still
  passes is KAUD-2's: a lock window, `sleep` and output.

### 6.2 Commands into the worklet, and the way back (`.scratch/aud-probe-cmd/`)

**The setup:**
- **The program.** kama on emscripten's Wasm Audio Worklets, built in release. The worklet counts finished quanta into
  an `Atomic<int64>`.
- **The stamp.** Each command carries the counter's value when the main thread sent it, so 0 means the command landed
  in the very next quantum.
- **The arms.** The ring, drained at the top of each quantum, against emscripten's `postMessage` route
  (`emscripten_audio_worklet_post_function_viii`).
- **The load.** Eight commands each frame at 60 Hz. "Busy" means the main thread spins for 12 ms of each frame and
  makes 20,000 JS objects.
- **The way back.** A sound's end every 37 quanta, and a meter every quantum. On the ring arm the main thread drains
  the events and reads the meter's snapshot once a frame; on the other arm they come back by `postMessage`.
- **The length.** 8 s a phase.

Quanta from the stamp to arrival, as median / 99th percentile / worst:

| | Chrome 157, idle | Chrome, busy | Firefox 160, idle | Firefox, busy |
|---|---|---|---|---|
| command in, ring | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| command in, `postMessage` | 0 / 0 / 2 | 0 / 0 / 2 | 0 / 2 / 6 | 0 / 4 / 4 |
| a sound's end back, ring polled each frame | 4 / 8 / 8 | 3 / 8 / 8 | 4 / 9 / 9 | 4 / 12 / 12 |
| a sound's end back, `postMessage` | 2 / 2 / 2 | 2 / 6 / 6 | 2 / 4 / 4 | 3 / 9 / 9 |
| meter, snapshot (staleness when read) | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 |
| meter, `postMessage` (staleness on arrival) | 1 / 2 / 2 | 2 / 6 / 6 | 2 / 4 / 8 | 3 / 9 / 18 |
| **64 meters a quantum** (24,000 messages a second), `postMessage`, busy | | 2 / 6 / 6 | | 3 / 9 / 12 |

- **Chrome counted no underrun in any phase,** including 24,000 messages a second posted from the audio thread. One
  12 ms underrun in the first phase of the first run did not recur.
- **Nothing was lost.** Every phase delivered exactly 8 commands per frame. Firefox ran fewer frames when busy (464
  of 480).
- **A ring polled once a frame answers no later than the frame that acts on it.** Posted events reach the main thread
  sooner, but a program reads them at its next frame either way.
- **A program whose `main` runs in a worker** (`spawn/`; a program that spawns gets `PROXY_TO_PTHREAD`):
  - a JS library function with `__proxy: 'sync'` ran the C seam on the page's thread and started the context;
  - the worker then pushed straight into the ring: 0 / 0 / 0 quanta in both browsers;
  - the way back was 4 / 8 / 8, polled by the worker;
  - Firefox's frames were steadier with the page's thread free.
- **emscripten's `postMessage` route cannot serve that program:**
  - it posts through `emAudio[context].audioWorklet.port`, a table only the page's thread has;
  - its replies arrive on the page's thread, not on the program's;
  - each message is a new `{_wsc, args}` object, made on the sending thread, the audio thread included.
  - emscripten's Web Audio library proxies nothing itself (`src/lib/libwebaudio.js` has no `__proxy`).

### 6.3 Allocation on the audio thread (`.scratch/aud-probe-alloc/`)

**The setup:**
- **The allocation.** Inside a Wasm Audio Worklet with shared memory, each quantum's `process()` makes 16
  `malloc`/`free` pairs of 64 B to 64 KB.
- **The clock.** A Wasm Worker publishes `performance.now()` into shared memory, since a worklet has no
  `performance.now()` (Web Audio issue 2527). It resolves 20 to 25 µs.
- **The phases, 8 s each:**
  - the worklet alone;
  - against the page's thread and a Wasm Worker churning the same heap;
  - the same, while the page's thread also grows the heap by 16 MB twice a second.
- **The reference.** The same pattern natively on macOS, on a thread woken every 2.67 ms.

The worst quantum's allocation time, in µs (99th percentile in brackets):

| | alone | contended | contended, heap growing |
|---|---|---|---|
| Chrome, dlmalloc (emscripten's default) | 80 | 825 (80) | 940 (80) |
| Chrome, mimalloc | 410 (30) | 70 (20) | 90 (20) |
| Firefox, dlmalloc, run 1 | 20 | **6,000** (480) | 2,320 (80) |
| Firefox, dlmalloc, run 2 | 20 | **63,500** (≥ 4,000) | **42,420** (≥ 4,000) |
| Firefox, mimalloc | 80 (20) | 300 (20) | 40 (20) |
| macOS natively, libmalloc | 75 (10) | 213 (20) | 523 (20) |

- **With shared memory, a `malloc` on the audio thread has no bound.** In Firefox, one call waited 63.5 ms for the
  allocator's lock: 24 quanta. In that run, more than 1 in 100 quanta lost a whole quantum to allocation.
- **mimalloc's per-thread heaps shorten the tail but do not bound it:** 410 µs in a quantum with nothing else running.
- **Natively the tail is shorter but still real:** half a millisecond while the heap grows.
- **kama's heap is this `malloc`.** `kama_runtime.h` sends the default `GlobalAllocator` to `malloc` and `free`, unless
  the program declares `@globalAllocator`.

### 6.4 A page that cannot be isolated (`.scratch/aud-probe-noiso/`)

**The setup:**
- **The page.** Served with no COOP or COEP, so `crossOriginIsolated` is false and `SharedArrayBuffer` is undefined,
  on the page and in the worklet.
- **The engine.** A second wasm instance, built with `-sENVIRONMENT=worklet -sSINGLE_FILE -sMODULARIZE -sEXPORT_ES6`
  and imported by the processor's module. A worklet loads scripts as ES modules, so a top-level `var` from one
  `addModule` is invisible to the next.
- **The arms.** A frame's 8 commands go as 8 messages, as one structured-clone batch, or as one transferred
  `ArrayBuffer`.
- **The measure.** With no shared clock, a command's landing quantum on the audio clock, minus its send time on the
  page's clock, is counted as its **excess over the best case in the run**.

| | Chrome, idle | Chrome, busy | Firefox, idle | Firefox, busy |
|---|---|---|---|---|
| excess quanta, median / 99th / worst (the worst of the three arms) | 1.0 / 2.1 / 4.7 | 1.6 / 2.4 / 2.4 | 1.3 / 2.4 / 4.5 | 1.3 / 2.4 / 2.4 |
| round trip, ms, median / 99th | 0.2 / 0.3 | 12.4 / 12.6 | 3 / 7 | 12 / 18 |

- **The three arms differ by less than one quantum.** One batch a frame is as prompt as one message per command.
- **A busy main thread does not delay the commands it has already sent.** It delays only the replies, by its own
  busy time.
- **Allocation is fast here.** In the worklet's own instance no other thread shares the heap: 10⁶ `malloc`/`free`
  pairs took 7 ms (7 ns each), and growing the memory took about 1 ms (by `Date.now`, whole milliseconds).
- **Firefox's `performance.now()` counts whole milliseconds on a page that is not isolated,** so its round trips are
  coarse.
- **kama can build the worklet's instance with no gap** (`kama/`). Set through `emSettings` alone (`ENVIRONMENT`,
  `SINGLE_FILE`, `MODULARIZE`, `EXPORT_ES6`, `EXIT_RUNTIME: 0`, `EXPORTED_FUNCTIONS`), a kama program loaded in both
  browsers' worklets:
  - its `main` ran, and its `println` reached the processor;
  - `expose fn`s answered;
  - a `DynamicArray` allocated.

  So the route for a page that cannot be isolated is two builds of one program: the page's, and the worklet's.

## 7. Area 3, measured

Probes for area 3 ([AGENTS.audio.md](AGENTS.audio.md) § The design pass, 3), run 2026-11-13 on the Mac (Apple M4,
4 performance and 6 efficiency cores) **on kama 0.9.943** (`590aa28a`, kyoten's pin from that day), emsdk 7.0.0 and the
pinned browsers, headless. Nothing was audible: every device and worklet got zeros, and no input device was opened
(the microphone rows use the browsers' fake devices). Each probe re-runs with its `run.sh` and writes `results/`.
**KAUD-1 is fixed on 0.9.943** (its repro, `aud-probe-kama/aw_tls_nofix/`, now builds); KAUD-3 still reproduces.

### 7.1 One program on both web routes (`.scratch/aud-probe-routes/`)

**The setup:**
- **The code.** A library (`lib/`, standing in for this package) holds the engine (stamped commands, slots, a render
  that splits each block at a command's frame), its web seam in C and JS, and the defaults `AUDIO_WORKLET` and
  `WASM_WORKERS` in its `emSettings`. A program (`app/`) holds its own processor (a sawtooth, a one-pole lowpass, a gain
  changed by a command mid-block, and a tremolo through libm's `sin`) and a factory that builds it from its options.
- **The builds.** One source tree, four `kama build`s, each one of the program's `select.TARGET`s:
  - natively;
  - `WEB_SHARED`: one build whose memory is shared. The processor is built on the program's side and handed over; the
    engine runs in emscripten's Wasm Audio Worklet; commands go through the ring;
  - `WEB_PAGE` and `WEB_WORKLET`: the pair for a page that cannot be isolated. The page's build only sends commands, as
    one transferred `ArrayBuffer` per flush. The worklet's build is the same program with `ENVIRONMENT=worklet`, and it
    builds the processor itself from the create command's options (Web Audio's `registerProcessor` and
    `processorOptions` model).
- **The loader.** One page picks a build at load by `crossOriginIsolated`; the server isolates the page or not.
- **The check.** Each route hashes its processor's first 96,000 samples (2 s), which start 40 quanta ahead of "now".

**Results** (`results/`):

| | the hash | late commands |
|---|---|---|
| `WEB_SHARED`, Chrome 157 and Firefox 160 | `3166511926/1473068030` | 0 |
| `WEB_PAGE` + `WEB_WORKLET`, Chrome and Firefox | `3166511926/1473068030` | 0 |
| native, `reproducible-float`, release and debug | `3166511926/1473068030` | 0 |
| native, release | `1521166993/2633355939` (3 `fmadd`s in its code) | 0 |
| native, debug | `4005530778/2242939657` | 0 |

- **Both routes make the same samples in both browsers,** and so does native, but **only with `reproducible-float`.**
  Without it, native release (fused multiply-adds, Apple's `sinf`) and native debug each differ from the web and from
  each other. A dependency may set `reproducible-float`, and it then holds for the whole program.
- **A processor built on the program's side and one built from its options in the worklet's instance are the same.**
- **A library's C seam can pick its route when it compiles.** 0.9.942's KR-386 hands `WASM_WORKERS` to every C source,
  so the shared build's seam saw `__EMSCRIPTEN_WASM_WORKERS__` and `__EMSCRIPTEN_SHARED_MEMORY__`, and the others saw
  neither. The library's `emSettings` set the shared route as the default; the program's targets set both to 0 for the
  pair (the project wins a scalar).
- **The sizes:**
  - the shared build: 56,192 B of wasm and 31,573 B of JS;
  - the page's build: 44,242 B and 19,713 B;
  - the worklet's instance: one 25,546 B file (`SINGLE_FILE`).
- **What the program had to write, because kama gives a library no way to:**
  - three targets: the worklet's with 8 emscripten settings, including an `EXPORTED_FUNCTIONS` list of mangled names
    (`_routesapp_rw_*`);
  - a `main` for each target, gated by the program's own target names;
  - the worklet's entry points as `expose fn`s;
  - the loader page, and the processor script that imports the worklet's build;
  - four `kama build` runs, each with its own `-o`. `kama run` serves one artifact, and a `SINGLE_FILE` build is served
    unisolated.
- **Why a library cannot carry it** (`flags/`):
  - no flag says "this build's memory is shared" (kama's KR-327 is open);
  - one `kama build` makes one artifact;
  - a flag or a `select` group a library declares cannot be set by its consumer
    (*"--define references undeclared flag"*, *"--select names no such group"*);
  - **a library that gates code on its own declared flag passes its own check, but every consumer's build fails**,
    with an error that names no file (`:3:0: error: … undeclared flag`). It builds only when the consumer declares the
    same flag.

### 7.2 What each browser gives a running context (`.scratch/aud-probe-context/`)

| | Chrome 157 | Firefox 160 |
|---|---|---|
| `latencyHint` → `baseLatency` / `outputLatency`, ms | `interactive` and 0.005: 5.3 / 17; `balanced`: 10 / 23; `playback` and 0.02: 21.3 / 33; 0.1: 170.7 / 182 | 0 / 11.4 for every hint: **ignored** |
| `sampleRate` asked (22,050 to 192,000) | honoured; the default is 48,000 | honoured; the default is 48,000 |
| `renderSizeHint` 64, 256, 512 | honoured: `renderQuantumSize` and the block a JS worklet's `process()` gets; `"hardware"` gave 128 | **ignored**: always 128, no `renderQuantumSize` |
| emscripten's Wasm Audio Worklet with a hint | `samplesPerChannel` 64, 256, 512 as asked | 128 |
| `getOutputTimestamp()` over 20 s | drift −6.1 ppm; the mapping's residual 1.4 µs median, 4.9 µs worst | drift −1.4 ppm; residual 1.4 ms median, 2.9 ms worst |
| `playbackStats` | `underrunEvents`, `underrunDuration`, `totalDuration`, `averageLatency` (18.0 ms), `minimumLatency`, `maximumLatency` | none |
| `onerror`, `setSinkId` | yes | no |
| `mediaDevices.selectAudioOutput` | no | yes |
| `navigator.audioSession` | no | no |

- **The microphone path** (the fake devices, `getUserMedia` → `MediaStreamAudioSourceNode` → an `AudioWorkletNode`'s
  input):
  - The input reached the worklet as planar channels of 128 frames in both browsers.
  - Chrome turns echo cancellation, noise suppression and gain control **on by default**. Each turns off by constraint,
    and its echo cancellation also offers `"remote-only"` and `"all"`.
  - Firefox's fake device offers none of them, so a real microphone's answer waits for the owner's hardware.
- **Starting with no autoplay switch** (Chrome, a trusted click through `@kama/window`'s driver; one case a page):
  - With no gesture, a context made at load is `suspended`, and `resume()` stays pending.
  - After one click, `resume()` starts it from the click's handler. It also starts it 1 s later from a timer, from a
    Worker's message 1 s later (a program whose `main` is in a worker), and 6.5 s later, after the transient
    activation has expired.
  - A context made after the click starts `running`.
  - So Chrome holds the gesture for the page (sticky activation). Safari's rule is not measured: it has no headless
    mode, so it waits for the owner.
- **Measured again on 2026-12-07, for AUD-10** (`.scratch/aud-probe-gesture/`): under `kama run --headless` with the
  gesture rule put back and one trusted click from the runner (KR-378), in Chrome for Testing 157 and Firefox 160. Five
  contexts were made as the web device makes one, suspended at once. The two browsers answered alike:
  - **Putting the rule back:**
    - Firefox: `--firefox-pref media.autoplay.default=1 --firefox-pref media.autoplay.block-webaudio=true`.
    - Chromium: `--chromium-arg --autoplay-policy=document-user-activation-required`, its default.
    - Each comes after kama's own switch and overrides it.
    - Chromium's `user-gesture-required` does not hold a top-level page's `AudioContext`. A context resumed with no
      gesture ran under it, and under it and kama's switch in either order. That was measured with Chrome for Testing
      started directly, kama aside.
  - **No gesture:** every context stays `suspended`, and its `resume()` pending.
  - **A `resume()` left pending before the click stays pending after it.** The context the program started before the
    click stays `suspended`.
  - **A `resume()` called inside the click's handler runs the context,** by a one-shot listener on the document, capture
    phase, `pointerdown`, `keydown` and `touchend`. It does so whether the program had started the context or never had.
  - **Sticky activation:** a context made 1 s after the click and resumed runs, and so does one first resumed 6.5 s
    after it. `navigator.userActivation` reads active after the click, then has-been-active.
  - **With `main` in a worker, the runner makes no input** (KAUD-16), so that placement waits.

### 7.3 miniaudio's device layer from kama, on CoreAudio (`.scratch/aud-probe-device/`)

**The setup:** miniaudio 0.11.25 (FFD's copy) with only its device layer, `MA_NO_RUNTIME_LINKING` and the four frameworks
linked through gated `ldflags`. A kama render (`@foreignEntry @noheap @noparks`, `@onPanic(recover: 1)`) writes zeros
and forces one bounds panic. The Mac's default output ran at 48 kHz, 15 s a case, while a second process read the
device's buffer size every 500 ms.

| asked | the callback's frames, every call | gap between calls, µs: median / 99.9th / worst |
|---|---|---|
| 128, miniaudio's fixed-size callback | 128 | 2,667 / 2,688 / 2,702 |
| 64 | 64 | 1,333 / 1,360 / 1,372 |
| 32 | 32 | 667 / 693 / 705 |
| 256 | 256 | 5,333 / 5,354 / 5,357 |
| 128, the raw callback | 128 | 2,667 / 2,688 / 2,689 |
| 128, the null device | 128 | 2 / 15,058 / 15,132 |

- **CoreAudio gave the period asked for, from 32 to 256 frames,** so on this Mac a 128-frame engine needs no FIFO.
- **The latency:** at 128 frames CoreAudio reports 60 frames of device latency, a safety offset of 48, a stream latency
  of 183 and the 128 buffer: 419 frames, 8.7 ms.
- **The callback's thread is real-time** (`SCHED_FIFO` 63, with a time constraint of one block) and **already a member
  of the device's workgroup**: `os_workgroup_join` from it returned `EALREADY`.
- **Another process kept seeing a 512-frame buffer** in every reading, so a program's period does not change other
  programs'.
- **The kama render's panic was recovered every time** and the stream kept running. But the recovered panic's message
  is written from the audio thread: output on the real-time path, on that rare path.
- **The null device runs in bursts,** a batch of callbacks every 15 ms on a normal-priority thread. It suits a smoke
  test of the seam, never timing; a test renders offline.
- **The cost:** the seam compiles in 1.2 s and adds 121 KB to a stripped program (155,392 B against 33,824 B).
- **What miniaudio does not do** (read in its source, § 4 and the session's survey): Audio Workgroups or MMCSS for
  threads of its own, and device added or removed events.

### 7.4 The render across cores (`.scratch/aud-probe-parallel/`)

**The work:** 1,024 voices, each a chain of 8 biquads over noise, about half of one core's 2.67 ms quantum. Each voice
writes its own row, and the rows are summed in voice order. The device gets zeros. 15 s a case. "Busy" means one
spinning thread per core (10 natively, 8 Wasm Workers on the web).

**Natively, in CoreAudio's callback** (compute per quantum in µs, and CoreAudio's overload notifications):

| threads | workers | wake | idle: median / worst / overloads | busy: median / worst / overloads |
|---|---|---|---|---|
| 1 | none | | 1,283 / 1,445 / 0 | 1,098 / 1,187 / 0 |
| 4 | plain threads | semaphore | 1,735 / 6,001 / 1 | 1,342 / 9,689 / 417 |
| 4 | real-time | semaphore | 1,732 / 1,903 / 0 | 337 / 356 / 0 |
| 4 | real-time, **joined to the device's workgroup** | semaphore | **438 / 501 / 0** | **336 / 351 / 0** |
| 4 | real-time, joined | spinning | 1,710 / 5,825 / 9 | collapsed: 339 quanta in 15 s |
| 2 | real-time, joined | semaphore | | 590 / 623 / 0 |
| 8 | real-time, joined | semaphore | | 466 / 508 / 0 |
| 8 | plain threads | semaphore | | 1,186 / 16,801 / 550 |

- **A parallel render works natively only with real-time workers joined to the device's workgroup and woken by a
  semaphore.** Then 4 workers ran a quantum 3 to 4 times faster than one thread, idle or loaded, with no overload.
- **Plain threads were slower than one thread** (the scheduler put them on efficiency cores at low clocks) and
  overloaded the device under load.
- **Real-time without the workgroup** was fast only when the machine was loaded.
- **Spinning workers failed.**
- **More workers than performance cores (8 on the M4's 4) were slower than 4.**
- **The sum's bits equalled the serial render's in every case that ran 2,000 quanta.**

**On the web, in the AudioWorklet with Wasm Workers on an isolated page** (compute per quantum in µs; underruns from
`playbackStats`, which Firefox lacks):

| | 1 thread, idle | 1 thread, busy | 4 threads, idle | 4 threads, busy |
|---|---|---|---|---|
| Chrome | 1,295 median, 0 underruns | 1,335, 0 underruns | 2,025, 0 underruns | **2,985 underruns, 15.9 s of 16 s** |
| Firefox | 1,360, 2 over the deadline | 1,380, 44 over | 2,020, 193 over | **2,013 over; 2,251 quanta rendered of 6,000** |

- **On the web, splitting a quantum across Wasm Workers is slower than one thread, and collapses under load.** A worker
  is not a real-time thread and cannot join one. A worker woke 20 µs after its notify at the median when idle, and
  360 to 465 µs at the median under load, up to 1 ms and more.
- **One worklet thread held up under the same load:** no underrun in Chrome.
- **The sums matched one thread's in both browsers.**

## 8. Area 4, staged

Staged 2026-11-13 on the Mac for area 4 ([AGENTS.audio.md](AGENTS.audio.md) § The design pass, 4), so its probes
start from parts known to build. **A smoke run, not a measurement:** one run per case, and its timings are noise.
Everything is in `.scratch/area4/` (git-ignored):
- `third_party/`: each candidate at a pinned tag or commit (its `README.md` lists them);
- `steamaudio/`: Steam Audio 4.8.1's release, its headers and its macOS and wasm libraries;
- `fixtures/`: the test audio, made by `make.sh` so no licence applies;
- `smoke/`: `build-libs.sh` and `run.sh`, each case natively and in wasm under node.

**The fixtures:** a log sweep (left) with pink noise (right), a chord, a 2 s loop whose last sample joins its first,
and a 10 min stream, at 48 kHz and 44.1 kHz. Each is encoded as WAV, FLAC (16 and 24 bit), MP3 (LAME), AAC-LC (Apple's
encoder, in M4A), Vorbis and Opus (in Ogg and WebM). The encodes come from ffmpeg 9.0.2, and `SHA256SUMS` records them.

**What the smoke run showed** (`smoke/results/`):
- **Every permissive C decoder makes the same samples natively and in wasm,** given what kama's `reproducible-float`
  already sends to C (`-ffp-contract=off`):
  - the decoders: dr_flac, dr_wav, dr_mp3 (with `DR_MP3_NO_SIMD`), stb_vorbis, and libopus 1.6.1 through opusfile
    0.12, the 10 min stream included;
  - the resamplers: libsamplerate's four qualities, and speexdsp's at 3, 5 and 10;
  - libmysofa's HRIR lookup, resampled to 48 kHz.

  With the platform's default contraction, MP3, Vorbis, Opus, speexdsp and the HRIR differ. Lossless decoding (FLAC,
  WAV) and libsamplerate are identical either way.
- **r8brain 7.7 differs.** On arm64 it always takes its NEON path, which has no switch to turn off.
- **`reproducible-float` covers a C seam only in part.** kama sends `-ffp-contract=off` to every C compile, the seam's
  included, but its musl math reaches only `std::math`: a C library calling `sin` still gets the platform's libm
  (`kama.driver.cpp`, at `KAMA_REPRODUCIBLE_FLOAT`). The decoders above matched anyway. Whether r8brain's difference
  is its NEON or its libm is unmeasured.
- **Gapless decoding held:** the 2 s loop decoded to exactly 96,000 frames from MP3 (the LAME tag), Vorbis and Opus
  (opusfile applies the pre-skip).
- **Steam Audio 4.8.1 ships a wasm library** (`lib/wasm/libphonon.a`, 7 MB). Its wasm build is still "experimental",
  and steam-audio#496 is still open: the archive leaves libmysofa's, pffft's and zlib's symbols undefined.
  - It links once libmysofa, pffft and emscripten's zlib are added: a 6.0 MB `.wasm` for one binaural effect.
  - Its binaural output differs between native and wasm, with the default HRTF and with a SOFA one.
  - The macOS library is universal (arm64 and x86_64) and ad hoc signed.
- **Sizes:** one wasm with every decoder, libsamplerate and libmysofa is 1.9 MB unstripped at `-O2`. r8brain with
  speexdsp is 128 KB. Steam Audio is 6.0 MB.
- **Ports:**
  - libmysofa 1.3.5 needs one define for emscripten (`portable_endian.h` has no emscripten case; `-D__linux__` takes
    musl's `<endian.h>`);
  - libsamplerate 0.2.2's CMake needs `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` on CMake 4;
  - kama's `csources` compile C++ too, with `cxxflags`, so r8brain and Steam Audio's sources are reachable from a seam.
- **SOFA files:** libmysofa's own test set carries the reference datasets, each with its licence file. Its
  `D1_48K_24bit_0.3s_FIR_SOFA.sofa` is a `MultiSpeakerBRIR`, not an HRIR set, and both libmysofa and Steam Audio
  refuse it.

**The HRTF data and its licences** (`.scratch/area4/hrtf/`). A research agent read each set's own page, its licence
file and the `License` attribute inside its SOFA file. The rows marked *loaded* were then loaded here with libmysofa
1.3.5, and the HRIR at 60° left came out identical natively and in wasm. Each set is offered as a candidate default,
or as a set a program loads itself.

| Set | Terms | Format | Here |
|---|---|---|---|
| **SADIE II** (University of York): KU100 dummy head (D1), KEMAR (D2), 18 people | **Apache-2.0**. The dataset must be referenced, in original or modified form | 44.1 and 48 kHz, 256 taps (512 at 96 kHz). D1 and D2 have 8,802 directions; the people 2,114 to 2,818 | **Loaded:** D1 and D2 at 48 kHz, 36.6 MB each. Steam Audio loads D1 too |
| HUTUBS (TU Berlin) | CC BY 4.0 | 44.1 kHz, 440 directions, 256 taps | **Loaded:** person 1, 279 taps at 48 kHz |
| 3D3A (Princeton) | CC BY 4.0 | 96 kHz, 648 directions, 2,048 taps | libmysofa refuses it (10005) |
| MIT KEMAR | "free with no restrictions on use, provided the authors are cited"; redistribution and modification not addressed | 44.1 kHz, 710 directions, 512 taps | **Loaded** (libmysofa's copy) |
| CIPIC (UC Regents) | use for any purpose; each reproduction keeps the copyright notice; written acknowledgement asked for commercial use | 44.1 kHz, 1,250 directions, 200 taps | in libmysofa's tests |
| IRCAM Listen | use for any purpose with the notice kept; modification not addressed | 44.1 kHz, 187 directions, 8,192 taps | one file opens, another does not (10001) |
| ARI (ÖAW); TH Köln KU100 | CC BY-SA 3.0 (TH Köln: CC BY 3.0 on Zenodo, BY-SA in the file) | 48 kHz | share-alike binds anything made from them |
| SADIE II's predecessor, Subject 002 | Apache-2.0, as Resonance Audio bundles it | 48 kHz WAVs, compiled in as spherical-harmonic HRIRs of orders 1 to 3 | not SOFA |
| The browsers' `PannerNode` set (IRCAM "Composite", averaged by Chris Rogers) | Firefox's copy says "granted to the Public Domain"; Chromium's README states no licence | 44.1 kHz, 240 directions, 256 taps | |

- **Steam Audio's built-in default HRTF is CIPIC subject 124,** under CIPIC's terms (its `THIRDPARTY.md`), and
  steam-audio#525 asks for a build without it.
- **What a default costs:** SADIE II's D1 is 8,802 directions × 2 ears × 256 taps, 18 MB as float32. So shipping one
  in every program means reducing it: fewer directions, shorter filters, or Resonance's spherical-harmonic form. That
  is area 4's question 2.
- **libmysofa** needs only zlib and libm: it has its own HDF5 reader. It bundles the Speex resampler, and Steam Audio
  builds it for wasm with the same `-D__linux__` define as here.

## 9. Area 4, measured

Probes for area 4 ([AGENTS.audio.md](AGENTS.audio.md) § The design pass, 4), run 2026-11-13 on the Mac (Apple M4)
**on kama 0.9.945** (`c474b5e9`, kyoten's pin from that day), emsdk 7.0.0, node 26.13.0 and the pinned browsers,
headless and muted. Nothing was audible: every case rendered offline or into memory. Each probe re-runs with its
`run.sh` and writes `results/`. **Costs are ms of one core per second of audio**, the median of 3 runs of 1 s, at
128-frame blocks and 48 kHz. Some ran with the kama project's own test matrix on the same machine (load average 5 to
8), so a row can vary by 10 to 20% between runs; each comparison below is made within a run.

### 9.1 Where a sound seems to come from (`.scratch/aud-probe-spatial/`, P5)

**What was built.** A binaural renderer and an Ambisonics rung in kama, the same source on every leg
(`app/src/`, on area 4's shared FFT and partitioned convolver in `.scratch/area4/dsp/`):
- **The data.** SADIE II's D1 (KU100, Apache-2.0) converted at build time by `.scratch/area4/hrtfconv/conv` (C,
  native): its regular 1° grid (22 rings of 360 azimuths and the two poles, 7,922 directions; the set's 880 other
  points are left out), each HRIR made minimum phase (by the real cepstrum) with its onset kept as a fractional delay,
  and spherical-harmonic HRIRs to order 3 by least squares. Where no file can be read (a browser page), a synthetic set
  of the same shape stands in: a render's cost depends on the shape only.
- **A binaural voice.**
  - The HRIR comes from the four grid directions around the source, blended bilinearly.
  - It is convolved directly (FIR) or by uniformly partitioned FFT (overlap-save, an FFT of 256, one forward
    transform a block shared by both ears).
  - Each ear is then delayed by its interpolated onset (the ITD) through a cubic Lagrange delay line, the delay
    ramped across the block.
  - When the source moves, the block is rendered through the old and the new filters and crossfaded, every block or
    every 4 blocks (10.7 ms, a usual update rate).
- **Ambisonics.** Every source is encoded into one field (ACN, SN3D, its gains ramped across the block), the field is
  rotated by a turning head (a block-diagonal matrix applied in full), and decoded binaurally once by convolving each
  channel with the SH HRIRs. A symmetric head needs one ear's filters: L = S + A and R = S - A.
- **The checks.** Hashes of each case's output over 200 blocks, a moving 1 kHz sine with and without the crossfade,
  and the FFT's output against the FIR's.
- **The references.** Steam Audio 4.8.1's binaural and Ambisonics effects on the same SOFA file (`steam/`), natively
  (its release's dylib) and in wasm (its `libphonon.a`, linked with libmysofa, pffft and zlib, under node); and N
  `PannerNode`s with HRTF in each browser, rendered offline (`panner/`).

**Correctness:**
- **Every leg makes the same samples.** With D1, native with `reproducible-float` equals wasm under node at `-Oz` and
  at `-O3`. With the synthetic set, native equals Chrome and Firefox at both levels. Native without the flag differs,
  as decision 14 found.
- **The FFT path equals the FIR path to 4.2e-7** on a peak of 0.45.
- **The crossfade removes the click.** A 1 kHz sine moving at 180°/s has a largest second difference of 0.0086 with
  the crossfade, the sine's own. Without it, it has 0.0171: a step at each filter switch, which the ITD's delay moves
  off the block's edge.

**The cost** (`results/`; `summarize.py` prints the whole table). 64 voices, ms of one core per second of audio.
"kama `-Oz`" is kama's release; "kama `-O3`" is the same emitted C at `-O3`, which kama 0.9.945 lets no program choose
(KAUD-6, filed from this probe; `.scratch/area4/tools/emcc` swaps the flag and nothing else):

| 64 voices | native | Chrome, kama `-Oz` | Chrome, `-O3` | Firefox, kama `-Oz` | Firefox, `-O3` | Steam Audio native | Steam Audio wasm (node) | `PannerNode` HRTF, Chrome | `PannerNode` HRTF, Firefox |
|---|---|---|---|---|---|---|---|---|---|
| static | 170 | 1,397 | 127 | 489 | 191 | 184 | 293 | 40 | 76 |
| moving, filters every 4 blocks | 223 | 2,084 | 187 | 657 | 266 | 206 | 304 | 275 | 108 |
| moving, filters every block | 413 | 4,032 | 355 | 1,325 | 551 | 206 | 309 | | |

- **256 voices:** static 618 natively, 522 in Chrome at `-O3`, 669 in Firefox at `-O3`; Steam Audio 830 natively and
  1,266 in wasm; `PannerNode` 211 (Chrome) and 306 (Firefox). Moving with filters every 4 blocks: 850 natively, 758
  and 982 in the browsers at `-O3`; Steam Audio 845 natively; `PannerNode` 1,322 and 633.
- **Shorter filters cost less:** 128 taps, 64 voices, static, 133 natively (256 taps: 170). The FIR is dearer than the
  FFT at 256 taps (16 voices: 282 against 29) and close to it at 64 taps (64 voices: 250).
- **Ambisonics** (sources moving, the head turning):

  | | native | Chrome `-O3` | Firefox `-O3` | Chrome, kama `-Oz` | Steam Audio native | Steam Audio wasm |
  |---|---|---|---|---|---|---|
  | order 1, 256 sources | 60 | 46 | 71 | 300 | 26 | 27 |
  | order 3, 64 sources | 61 | 45 | 59 | 388 | 29 | 41 |
  | order 3, 256 sources | 175 | 144 | 186 | 1,035 | 70 | 85 |

- **Sizes and loading:** the renderer's wasm is 76 KB (`-Oz`) or 101 KB (`-O3`). Steam Audio's is 6.03 MB, and it
  loads D1's SOFA in 714 ms natively and 1,004 ms in wasm.
- **Steam Audio's legs differ only by rounding:** 107 dB below the signal for binaural and 112 dB for order-3
  Ambisonics, at most 4.2e-6, but only 359 of 51,200 samples are equal. Its prebuilt libraries cannot be held to equal
  samples.

**Where the renderer's time goes: the FFT.** A forward and an inverse of 256 real points:

| | native | wasm `-O3` | wasm, kama `-Oz` | same bits on every leg |
|---|---|---|---|---|
| area 4's FFT, in kama (radix 2, checked indexing) | 2,701 ns | 2,221 ns | 26,357 ns | yes |
| pffft (r8brain 7.7's copy), SIMD | 180 ns | 193 ns | | **yes, with `-ffp-contract=off`**: NEON, wasm SIMD and wasm scalar all hash `7303612289528294521`; native with contraction on differs. At 2,048 points and above only once its twiddles are computed in double (§ 9.6) |
| pffft, wasm scalar | | 648 ns | | yes |

- A static voice does one forward and two inverse transforms a block: 1.52 ms a second, 85% of a voice's cost at 16
  voices and 57% at 64. **At pffft's speed a voice would cost a fifth to a half of what it does,** under Steam
  Audio's binaural.
- **pffft is permissive** (FFTPACK v5's terms: keep the notice, no endorsement) and adds 37 KB of wasm at `-Oz`.
  kama's `reproducible-float` already sends `-ffp-contract=off` to a C seam. The x86-64 SSE path is not yet compared
  (the Windows box).
- **The kernels on their own** (`.scratch/area4/dsp/kernels/`): natively, checked indexing costs nothing measurable
  (a 129-bin complex multiply-accumulate in 18 ns either way). In wasm at `-Oz` the same loop takes 4,446 ns over views
  and 326 ns over raw pointers; at `-O2`, 100 and 84 ns. That is KAUD-6's repro.

**So:**
- **One renderer in kama makes the same samples on every leg**, natively and in both browsers, with SADIE's data.
  Neither Steam Audio's libraries nor the browsers' `PannerNode` can (§ 2.3).
- **Natively it already costs what Steam Audio's binaural does,** with an FFT 15 times slower than the state of the
  art. **In the browser it costs the same as natively at `-O3`, and 5 to 10 times more at kama's `-Oz`.** So the web's
  voice count depends on KAUD-6.
- **The browser's own `PannerNode` is cheaper while static** (native C++, a different sound per browser), and
  Chrome's costs 6 times more while its position is automated.
- **Ambisonics' cost per source is a few gains**, so at 256 sources order 3 costs a third of binaural. Steam Audio's
  encode is 2.5 times cheaper than this first one, which ramps gains per sample through checked indexing.

### 9.2 Which HRTF data, and how small a default can be (`.scratch/aud-probe-hrtf/`, P10)

`reduce.c` (C, native, a build-time analysis) takes SADIE II's D1 on its 1° grid and measures each reduction against
the measured HRIR at the same direction and ear: the **log-spectral distortion** (LSD, dB RMS from 100 Hz to 20 kHz on
a 1,024-point spectrum; about 1 dB is the usual threshold of audibility), as a mean and a 95th percentile over every
direction and ear, and where it applies the ITD's error. `sofaload.c` times reading SOFA at run time.

| reduction (float32 unless said) | size | LSD mean / p95, dB |
|---|---|---|
| the full grid, minimum phase, 256 taps | 16.3 MB | 0.00 / 0.00 |
| minimum phase cut to 128 / 96 / 64 taps | 8.2 / 6.2 / 4.1 MB | 0.08 / 0.20; 0.17 / 0.34; 0.29 / 0.66 |
| cut to 48 / 32 / 16 taps | 3.1 / 2.1 / 1.1 MB | 0.41 / 0.96; 0.68 / 1.56; 1.65 / 3.11 |
| every 2nd / 3rd / 5th / 10th / 15th azimuth, the rest interpolated (minimum phase, onsets interpolated) | 8.2 / 5.4 / 3.3 / 1.6 / 1.1 MB | 0.19 / 0.91; 0.28 / 1.43; 0.45 / 2.35; 0.76 / 3.48; 0.99 / 4.09 |
| the same, the raw HRIRs blended as they are | | 0.37 / 0.98; 0.67 / 1.93; 1.57 / 5.25; 2.93 / 8.22; 3.30 / 8.14 |
| every 5th azimuth and every 2nd ring | 1.8 MB | 1.26 / 4.19 |
| 64 taps in float16 / int16, against float32 | half | adds 0.003 / 0.005 (p95 0.008 / 0.016) |
| **2°, 64 taps, float16** | **1.05 MB** | **0.38 / 1.09** |
| 2°, 128 taps, float16 | 2.06 MB | 0.22 / 0.92 |
| 3°, 64 taps, float16 | 0.70 MB | 0.44 / 1.49 |
| 5°, 64 taps, float16 | 0.42 MB | 0.59 / 2.39 |
| SH HRIRs, order 1 / 2 / 3, least squares | 4 / 9 / 16 KB | 19.2 / 26.0; 16.4 / 24.1; 14.9 / 21.9 |
| SH HRIRs, order 1 / 2 / 3, MagLS (magnitudes only above 2 kHz) | 4 / 9 / 16 KB | 6.0 / 10.9; 6.5 / 9.8; 6.1 / 8.9 |

- **The ITD's error** when directions are left out: 15 µs mean at 2° and 24 at 5°. The 95th percentile is already
  80 µs at 2°, which looks like the onset estimate's own noise at the far ear rather than the interpolation's.
- **Minimum phase with the onset as a delay interpolates far better than raw HRIRs:** at 5°, 0.45 dB against 1.57.
  So the converter's form is the one to interpolate.
- **SH HRIRs at order 3 or less are the Ambisonics rung's known price:** a sound field of 16 channels cannot hold a
  head's high frequencies. MagLS takes the error from 15 to 6 dB. This first MagLS has no diffuse-field covariance
  constraint, so 6 dB is an upper bound for the method.
- **Reading SOFA at run time** (D1, 36.6 MB, 8,802 directions): libmysofa takes 101 ms natively and 117 ms in wasm
  (node), and with zlib adds 48 KB of wasm (68,058 against 19,828 B for the same program without it). Reading the
  converter's table takes 2.5 ms.
- **So a default that ships in every program can be about 1 MB** (2°, 64 taps, float16: 0.38 dB mean, 1.1 dB p95),
  before the transfer's own compression. The full set stays available to a program that wants it. Steam Audio's
  default instead is CIPIC subject 124, under CIPIC's terms (§ 8).

### 9.3 Which code turns a file into samples (`.scratch/aud-probe-decode/`, P6)

**What ran.** Every fixture (§ 8: a sweep with noise, a chord, a 2 s loop and a 10 min stream, at 48 and 44.1 kHz, in
WAV, FLAC 16 and 24 bit, MP3, AAC in M4A, Vorbis, and Opus in Ogg and WebM) through:
- **our C decoders** (`cdec.c`): dr_wav, dr_flac, dr_mp3, stb_vorbis, opusfile with libopus, and nestegg with libopus
  for WebM. They are built natively and in wasm (under node) with the flags kama 0.9.945 gives a C seam under
  `reproducible-float` (`-O3` natively, `-Oz` in wasm, `-ffp-contract=off`). AAC goes through the OS, AudioToolbox's
  `ExtAudioFile`, because its patents keep a decoder out of the package;
- **each browser's `decodeAudioData`**, on an `OfflineAudioContext` at the file's own rate so nothing is resampled;
- **each browser's WebCodecs `AudioDecoder`**, in a worker, fed packets demuxed natively (`demux.c`) by the readers
  a web build would compile: libogg, nestegg (WebM, ISC-style), minimp4 (MP4, CC0, with the edit list read beside it),
  and small readers for MP3 frames and native FLAC frames.

Each browser decode is aligned with ours (the offset searched near 0 and near the container's priming, since the loop
repeats) and compared: the largest difference and the SNR over the whole overlap. The 10 min files are counted and
timed only.

**Our C decoders make the same samples natively and in wasm, for every fixture and codec,** at kama's release flags.

**How each browser's decode compares with ours** (Chrome 157, Firefox 160; "dAD" is `decodeAudioData`, "WC" is
WebCodecs):

| codec | dAD, Chrome | dAD, Firefox | WC, both | frames, against ours |
|---|---|---|---|---|
| FLAC 24 bit, WAV float | exact | exact | exact (FLAC) | equal |
| FLAC 16 bit, WAV 16 bit | **half an LSB apart** (93 dB, at most 1.5e-5) | exact | exact (FLAC) | equal |
| Opus (Ogg) | 136 to 143 dB | 134 to 137 dB | as each browser's dAD | dAD equal; WC drops the pre-skip itself (from OpusHead, its description) and keeps the end (+648) |
| Opus (WebM) | **24 frames short at the start** (479,976 of 480,000) | equal | as above | as above |
| Vorbis | 135 to 136 dB | 143 to 145 dB | as dAD | dAD equal; WC keeps the end (+256 or +320) |
| MP3 | 83 to 91 dB (at most 4.6e-5) | 79 to 85 dB (6.1e-5) | as dAD, but see below | dAD equal; WC keeps LAME's delay (+2,257 with the Info frame) |
| AAC (against AudioToolbox) | 136 dB | **exact** (Firefox decodes through AudioToolbox on macOS) | as dAD | dAD equal; WC keeps the priming (+2,112) |

- **The browsers make different samples from each other, and Chrome from itself.** Chrome's `decodeAudioData` turns
  16-bit PCM into floats differently from its own WebCodecs, from Firefox and from dr_flac. The lossy decoders differ
  at 79 to 145 dB. That is inaudible, but enough to break a bounce or a test that compares samples. Safari, from the
  sources (§ 3), fails FLAC and Vorbis.
- **Gapless:**
  - `decodeAudioData` trims the priming and the padding for every codec, in both browsers, except Chrome's WebM Opus
    (24 frames).
  - **WebCodecs trims no padding, and no priming but Opus's.** The end's padding is the program's to remove for
    every codec, and so is the priming of MP3 (LAME's delay, aligned at +2,257) and AAC (MP4's edit list, +2,112).
    Given OpusHead as its description, it drops Opus's 312-frame pre-skip itself: in both browsers its output aligns
    with ours at offset 0 for every Opus fixture, Ogg and WebM. P6's search tried 0 and the pre-skip, and 0 won at 134
    to 143 dB. The 648 frames it adds are all at the end.
  - Our decoders trim from the container: the 2 s loop decodes to exactly 96,000 frames from FLAC, MP3 (LAME's tag,
    even as ffmpeg writes it, with "Lavc" for "LAME"), Vorbis, Ogg Opus and WebM Opus.
  - Two fixtures carry their encoder's own counts:
    - the AAC files' edit list says 96,256 frames for the loop. ffmpeg wrote its priming, 2,112, which AudioToolbox
      and both browsers apply, but not the true end;
    - the 44.1 kHz Vorbis files' last granule is 441,024.
- **MP3 through WebCodecs needs the Xing/Info frame kept** as a packet: the next frame's bit reservoir reaches back
  into its bytes. One fixture is still unexplained: the loop's MP3 decodes 16 dB from ours in both browsers through
  WebCodecs, with no error reported. The other four MP3 fixtures align exactly.
- **Speed**, 10 min of stereo at 48 kHz (28.8 million frames):

  | | ours, native | ours, wasm (node) | dAD, Chrome | WC, Chrome | dAD, Firefox | WC, Firefox |
  |---|---|---|---|---|---|---|
  | Opus | 789 ms | 848 ms | 838 ms | 1,039 ms | 1,199 ms | 2,070 ms |
  | MP3 | 253 ms | 600 ms | 411 ms | 482 ms | 657 ms | 1,376 ms |

  In wasm, ours decode as fast as the browsers' own, and faster than Firefox's WebCodecs.
- **What each one adds to the wasm**, alone in a program at kama's `-Oz` (`sizes/`): dr_wav 20.6 KB, dr_mp3 29.5 KB,
  stb_vorbis 43.4 KB, dr_flac 51.8 KB, libopus 136.8 KB (opusfile, libopus and libogg together: 168.4 KB); the
  containers: libogg 14.6 KB, nestegg 13.2 KB, minimp4 11.0 KB.

### 9.4 Changing a sound's rate and pitch (`.scratch/aud-probe-resample/`, P7)

**What ran.** Every resampler read the same inputs (`gen.c`, written once natively, so no libm runs on a leg): 0.5
sines at 44.1 and 48 kHz, and a Doppler ratio curve. The resamplers:
- **ours, in kama** (`app/`): linear, cubic (Catmull-Rom), and band-limited interpolation (Julius Smith's) at 8, 16
  and 32 zero crossings a side. That is a Kaiser-windowed sinc from a table of 512 phases per crossing, stretched by
  the ratio when it reads faster than one input frame per output, so its cutoff follows the pitch. Its ratio may
  change every output frame. The inner loop is an `unsafe fn` over raw pointers;
- **libsamplerate 0.2.2** (BSD-2) at linear, fastest, medium and best;
- **speexdsp 1.2.1** (BSD-3) at qualities 3, 5 and 10. Both libraries take their ratio per call, so the Doppler case
  sets it every 128 output frames;
- **r8brain 7.7**, natively only and at fixed ratios: the quality reference.

There were three cases: 44.1 to 48 kHz ("load"), a playback rate of 1.37 ("pitch"), and a 15 kHz tone read at
1 + 0.1 sin(πt) ("Doppler"). `analyze.c` takes each output through a 7-term Blackman-Harris window and measures:
- the SINAD of a tone that should survive;
- its gain at 20 kHz;
- the level of a tone that a 1.37 pitch pushes past the new Nyquist (an alias that should be gone);
- for Doppler, the energy outside the band the tone can sweep.

**Results** (cost in ms of one core per second of output, for one voice, the median of 3; the machine ran the kama
project's test matrix at a load of about 10, so the costs are indicative):

| | load: worst SINAD, 100 Hz to 18 kHz | gain at 20 kHz | pitch: alias of 20 / 22 kHz | Doppler, out of band | native, load / pitch / Doppler | wasm (node), load |
|---|---|---|---|---|---|---|
| ours, linear | 6 dB | -6.3 dB | -4 / -5 dB | -15 dB | 0.04 / 0.04 / 0.04 | 0.11 (`-Oz`), 0.06 (`-O3`) |
| ours, cubic | 8 dB | -4.4 dB | -3 / -3 dB | -18 dB | 0.22 / 0.22 / 0.22 | 0.14, 0.11 |
| ours, sinc 8 | 73 dB | -10.8 dB | -67 / -80 dB | -81 dB | 3.3 / 1.7 / 3.8 | 2.1, 1.5 |
| ours, sinc 16 | 89 dB | -5.7 dB | -89 / -86 dB | -93 dB | 4.8 / 8.2 / 6.8 | 4.5, 2.7 |
| ours, sinc 32 | 108 dB | -0.8 dB | -108 / -109 dB | **-115 dB** | 6.0 / 7.5 / 5.9 | 7.9, 5.2 |
| libsamplerate, fastest | 94 dB | -22.8 dB | -103 / -110 dB | -100 dB | 1.9 / 2.3 / 2.0 | 5.0 |
| libsamplerate, medium | 119 dB | -3.3 dB | -129 / -129 dB | -101 dB | 3.4 / 4.3 / 3.6 | 4.6 |
| libsamplerate, best | **140 dB** | 0.0 dB | -153 / -155 dB | -101 dB | 10.4 / 13.9 / 11.1 | 10.5 |
| speexdsp 3 | 82 dB | -4.4 dB | -89 / -92 dB | **-48 dB** | 1.4 / 2.3 / 2.8 | 1.5 |
| speexdsp 5 | 106 dB | -0.9 dB | -111 / -121 dB | **-48 dB** | 2.5 / 3.5 / 6.0 | 2.4 |
| speexdsp 10 | 129 dB | 0.0 dB | -132 / -131 dB | **-48 dB** | 9.7 / 13.2 / 37.4 | 10.1 |
| r8brain (native, fixed ratios) | 152 dB | 0.0 dB | -161 / -163 dB | | 3.2 / 1.7 / | |

- **Every candidate made the same samples natively and in wasm,** ours at `-Oz` and `-O3` alike, and the C ones at
  kama's flags, except r8brain (§ 8). Identity does not separate them.
- **speexdsp cannot follow a moving ratio:** set per call, its rate steps every block, and a Doppler sweep leaks at
  -48 dB whatever the quality.
- **Linear and cubic alias heavily** (6 to 17 dB SINAD near the top of the band). They are the cheap rungs, for sounds
  where that is acceptable.
- **Ours reads the buffer at any fractional position,** which a voice needs: a sub-sample start, a loop point, a ratio
  per frame. libsamplerate and speexdsp are streams with their own input buffering and latency, made for converting
  a whole signal.
- **Ours is unoptimized:** per-tap table interpolation in float64 positions, no polyphase bank, no SIMD. At equal
  quality, libsamplerate is cheaper today (fastest: 94 dB at 1.9 ms/s, against our sinc 16's 89 dB at 4.8).
  libsamplerate's best (140 dB, 10.4 ms/s) is the best quality that makes the same samples on every leg.

### 9.5 Playing a long sound without loading it whole (`.scratch/aud-probe-stream/`, P8)

**What ran.** One `Stream` type in kama on every leg, on a real-time harness built for P8 and P9
(`.scratch/area4/rt/`: the device natively and the Wasm Audio Worklet on the web, each callback timed, the device's own
underruns, a load, workers, a ring of frames; the device always gets zeros):
- **the decoder:** opusfile over the compressed bytes held in memory: 12.3 MB for 10 min, not 230 MB of floats. It
  reads up to 1,920 frames a call, and seeks with `op_pcm_seek`;
- **a decode thread** fills each stream's ring a little ahead, polling every 2 ms. It is a pthread natively and a Wasm
  Worker on the shared route, each looping on kama's decode step;
- **the ring:** area 2's single-producer ring, of stereo frames. The audio thread reads it into the output, fills
  silence when it runs dry, and counts those quanta and frames;
- **starting and stopping** on a stamped frame, 40 quanta and 5 frames ahead, mid-block.

**The legs:**
- natively, CoreAudio at 128 frames;
- the shared route (an isolated page) in Chrome 157 and Firefox 160;
- the page route (a page that cannot be isolated): the worklet's own instance holds the ring. A decode Worker
  transfers buffers of frames to it through a `MessagePort` the page hands both, so the main thread is not in the
  path. The worklet tells the Worker its read count every 8 quanta, and the Worker keeps no more frames in flight than
  the ring holds. The Worker decodes with our opusfile build, or with WebCodecs.

**One run's timeline:**
1. stream A, the file from its start, opened and its ring filled, then stamped to start; 20 s are counted;
2. B, a cold seek to a mid-packet frame (7,200,123), asked and stamped at the same moment;
3. C, a prepared seek to an Ogg page's boundary (14,447,688);
4. D, a prepared seek 1.25 s before the end, played to the end.

A loop run streams `loop_48000.opus` for 10 turns, its decoder seeking back to 0 at the end. Every run went at ring
sizes of 4,096, 16,384 and 65,536 frames (85 ms, 341 ms, 1.37 s), idle and under the load. Natively the load was a
spinning thread on every core. On the web it was a main thread burning 50 ms each frame with garbage, and one spinning
Worker. The machine was shared with kama's own test matrix (load average 2 to 16).

**Results** (`results/`, kama 0.9.945; 26 streams a leg on the shared route, 12 runs a decoder on the page route):

| | dry quanta | late starts | asked to first frames (median / worst) | ring full, 341 ms | the decoder's heap | the device |
|---|---|---|---|---|---|---|
| native | 0 | 0 | 1.95 / 4.5 ms | 3.3 ms median | 138 KB (the loop's: 130) | no overload |
| shared route, Chrome | 0 | 0 | 1.6 / 4.9 ms | 3.1 ms | 122 KB (115) | no underrun (`playbackStats`) |
| shared route, Firefox | 0 | 0 | 1.7 / 4.1 ms | 4.4 ms | 122 KB (115) | the lag holds (no counter) |
| page route, ours, Chrome and Firefox | 0 | 0 | 0 to 3.6 ms | 1 to 11 ms | 122 KB | no underrun in Chrome |
| page route, WebCodecs, Chrome | 0 | 0 | 0.5 to 5.6 ms | 1.1 to 7.9 ms | | no underrun |
| page route, WebCodecs, Firefox | 0 | 0 | **147 to 206 ms** | 154 to 221 ms | | |

- **No stream ran dry, on any leg, at any ring size, idle or loaded,** down to 85 ms of ring. The audio thread's
  share was a few µs a quantum.
- **The same samples on every leg.** Stream A's first 10 s hash to P6's whole decode natively, on both routes and in
  both browsers. So does the loop's 10 turns: a seek to 0 restarts the decoder exactly, pre-skip included. D ends on
  the container's total, exactly 60,000 frames after its start.
- **A seek lands on its frame** (offset 0), **but opusfile's own pre-roll leaves it inexact for half a second.** After
  `op_pcm_seek` (80 ms of pre-roll) the output starts about 0.03 off the whole decode. The difference halves with each
  20 ms packet, and is gone after 24 to 26 packets (`seekcheck.c`). Over the first second that is 37 to 40 dB of SNR.
  Decoding more pre-roll before the target and discarding it makes the seek exact:

  | extra pre-roll | 80 ms | 250 ms | 500 ms | 600 ms | 800 ms | 1 s |
  |---|---|---|---|---|---|---|
  | of 200 targets, identical over the next 1 s | 0 | 0 | 134 | 190 | **200** | 200 |

  0.8 s of Opus decodes in about 1 ms. Every leg's sought samples were the same as every other's, exact or not.
- **The cold seek** (asked and stamped 107 ms ahead at once) **was never late:** its first frames were decoded 1 to
  5 ms after it was asked.
- **The page route holds up as well as the shared one.** Buffers of about 960 frames, 50 a second, travel from the
  Worker to the worklet with the main thread loaded. Our decoder costs that Worker 3.5 to 4.7 ms a second of audio.
- **WebCodecs drops Opus's pre-skip itself** (offset 0, re-proved on the long file) and needs its end trimmed. It
  decodes 138 to 143 dB from ours, so its samples are not native's. **Firefox's takes 150 to 200 ms to give its first
  frames,** against 1 to 6 ms for Chrome's and for ours.
- **Under the load, Firefox's audio callbacks come unevenly** (gaps up to 20 ms) while the lag holds. That is the
  browser's scheduling of its audio thread, the same for any worklet, not the stream.
- **Memory:** a stream is its decoder's state (115 to 138 KB) plus its ring (128 KB at 16,384 frames), plus the
  compressed bytes. That is 0.3 MB against 230 MB for 10 min decoded whole.
- Not measured here: bytes arriving progressively (a fetch's body, a file read in chunks, through opusfile's
  callbacks), since a localhost fetch is instant; and the other codecs' seeks, each for its own row (AUD-21).

### 9.6 A long convolution reverb (`.scratch/aud-probe-convolver/`, P9)

**What ran.** A 3 s hall (`ir_hall_48000.wav`, 144,000 taps a channel, 2.5 s RT60) as a partitioned overlap-save
convolution in kama, the same code on every leg. Each channel is convolved with the IR's same channel, as
`ConvolverNode` does for a stereo input and a stereo IR:
- **two transforms:**
  - area4dsp's kama `Fft`, with the multiply-add over raw pointers (KAUD-6);
  - pffft through a C seam (decision 21), its spectra left in its own order and multiplied by its own
    `pffft_zconvolve_accumulate`;
- **two partitionings:**
  - **uniform:** 128-frame partitions, 1,125 a channel, every one multiplied every quantum;
  - **non-uniform:** a 128-frame head of 16 partitions, then 14 of 1,024 frames, then 16 of 8,192. A stage of
    block n starts 2n into the response, so its work for a block can take the whole next block. Its forward
    transform, its multiply-adds (one or a few partitions a quantum) and its inverse are spread over the n/128 quanta
    before its output is due, staggered so no two stages' transforms fall in one quantum. Natively a run may instead
    give each tail block to a real-time worker joined to the device's workgroup (decision 19).
- **the input and the reference,** written once natively by `gen.c`: 2 s (an impulse, a noise burst, a log sweep)
  and its 3 s tail, and the direct convolution in float64.

**Whether they sound the same** (dB of RMS difference over the 5 s; the tail alone is within 1.5 dB of it):

| | against float64 | against Chrome's `ConvolverNode` |
|---|---|---|
| ours, uniform (kama FFT or pffft) | −126.4 / −126.6 dB | −125.7 / −125.8 dB |
| ours, non-uniform, kama FFT | −132.0 dB | −130.0 dB |
| ours, non-uniform, pffft | −132.9 dB | −130.3 dB |
| `ConvolverNode`, Chrome 157 / Firefox 160 | −132.7 / −132.7 dB | |

- **Every one is float32's convolution, and they sound the same:** none is more than about 130 dB from the float64
  reference or from another. None needed an offset, `ConvolverNode` included.
- **Ours makes the same samples natively and in wasm, at `-Oz` and `-O3`, in every configuration,** once pffft is
  fixed (next). `ConvolverNode`'s are its own.
- **pffft makes the same bits on every leg only up to 1,024 points as vendored.** At 2,048 and above, its forward,
  inverse and multiply-add all differ between NEON and wasm SIMD (`pfbits/`). Its arithmetic is not the cause; its
  twiddle tables are. Its setup computes them with `cosf` and `sinf` on float angles, and Apple's libm and musl's round
  some of them differently: one value of 2,048's table is `bf7f6ac7` natively and `bf7f6ac8` in wasm. Computed in
  double and rounded once to float, they match, and pffft then makes the same bits at every size from 256 to 16,384,
  natively and in wasm at `-O3` and `-Oz`. P9 runs that patch (`app/csrc/pffft/`).

**The cost offline** (ms of one core per second of audio for one stereo reverb, the median of 3 renders of 5 s;
load average 10):

| | native | wasm under node, `-Oz` | `-O3` |
|---|---|---|---|
| uniform, kama FFT | 104 | 379 | 93 |
| uniform, pffft | 79 | 100 | 60 |
| non-uniform, kama FFT | 29 | 180 | 23 |
| **non-uniform, pffft** | **6.8** | **10.9** | **4.3** |
| `ConvolverNode` in an `OfflineAudioContext`, one / eight a render | | Chrome 31 / 33 each; Firefox 19 / 39 each | |

Chromium runs a convolver's tail on a background thread only in a real-time context, so its offline time is its whole
CPU.

**In real time:** a bank of reverbs, each on the same noise, 1 to 32 of them, 6 s each, idle and under the load.
Natively they ran in the device's callback; on the web in the Wasm Audio Worklet, at kama's `-Oz`. Against them,
the same count of the browser's `ConvolverNode`s ran on the harness's context, its worklet doing nothing but timing.

| | Chrome: underruns (`playbackStats`) | Firefox: the lag | native |
|---|---|---|---|
| **ours, non-uniform, pffft** | **0 at every count to 32, idle and loaded;** 12 µs a quantum for one, 337 for 32 (worst 1.1 ms) | holds to 32, idle and loaded | 8 µs for one, 219 for 32 (worst 0.7 ms); with the tail on a worker, 64 on the audio thread, no late block |
| `ConvolverNode` | 0 to 24; **at 32, the whole phase underran** (1,126 events in 6 s), idle and loaded | holds to 32 | |
| ours, uniform, pffft (run to 8 on the web) | 0 to 8 (0.6 ms a quantum at 8) | holds to 8 | 1.8 ms a quantum for 32 |
| ours, non-uniform, kama FFT | **over the period from one reverb:** its 16,384-point transform alone takes 3.6 ms at `-Oz`; underruns from 8 | runs away from 16 | fails from 24 under load on one thread; holds to 32 with the tail on a worker |

- **Our non-uniform convolver with pffft runs 32 halls in the worklet at kama's `-Oz` with no underrun,** where
  Chrome's own `ConvolverNode` collapses between 24 and 32. One hall costs the worklet about 10 µs of its 2.67 ms.
- **Uniform partitions cost 10 to 30 times more** and cap at a few reverbs on the web.
- **The kama FFT cannot carry the long stages at `-Oz`** (KAUD-6): one 16,384-point transform exceeds a quantum. At
  `-O3` it costs a fifth as much (23 against 180 ms/s offline).
- **Natively, the tail on a real-time worker joined to the workgroup** takes 70% off the audio thread with no late
  block. On one thread it already holds 32.
- **The web's per-quantum clock is a caveat:** a spinning Wasm Worker at normal priority (§ 7.4). With the machine
  at a load average of 12 to 14 its readings stall, worst in Firefox (a median of 0 µs beside maxima of 35 ms). So the
  web's maxima and over-period counts are upper bounds, and the measures are Chrome's underruns and the lag.

## 10. Area 5, surveyed

**What ran** (2026-11-15). Three research agents read the primary sources: W3C's Web Audio 1.1 Working Draft
(2026-09-22), WPT's `webaudio.idl` and MDN's compatibility data; FMOD 2.03's own manuals; Audiokinetic's pages; the
DAW engines' docs, repositories and licence files; the speech specs, the vendors' docs and the models' licence files.
- audiokinetic.com refused automated fetches, so Wwise's rows rest on its own pages as a search index shows them, and
  anything seen in none of them is *(unchecked)*.
- fcc.gov refused too, so the FCC's guide is quoted from the search index.
- *Measured* marks what ran in the pinned browsers here.

**Nothing here is a decision.** It is the evidence for area 5's feature map ([FEATURES.md](FEATURES.md)), its order,
the DAW's question and speech's.

### 10.1 Web Audio 1.1 and the game middleware

**Web Audio 1.1 as the browsers ship it** (MDN's compatibility data). Every 1.0 node ships in Chrome and Firefox,
except:
- Firefox lacks `AudioParam.automationRate`, `cancelAndHoldAtTime`, `AudioListener`'s `AudioParam`s (it keeps
  `setPosition` and `setOrientation`), `OfflineAudioContext.suspend` and `latencyHint`;
- Chrome lacks `MediaStreamTrackAudioSourceNode`, which Firefox has had since 68.

What 1.1 adds over 1.0, and who ships it:

| 1.1's addition | Chrome | Firefox |
|---|---|---|
| `setSinkId`, `sinkId`, `onsinkchange`, `AudioSinkOptions { type: "none" }` | 110 | no |
| `onerror` | 128 | no |
| the `"interrupted"` state | 136 | no |
| `playbackStats` (`AudioPlaybackStats`) | 146 | no |
| `renderSizeHint` and `renderQuantumSize` | 153 | no |
| `OfflineAudioContext.close()` | 158 | no |
| `AudioWorkletGlobalScope.port` | no | 138 |

1.1 also has an offline render of open length, rendered in chunks (`length: null`, `startRendering(chunkSize)`), with
support not checked. The editor's draft adds a `makeupGain` parameter to `DynamicsCompressorNode`. 1.1 has no render
capacity API.

**What Web Audio has that the middleware has not:**
- `ConstantSourceNode`;
- `IIRFilterNode` with arbitrary coefficients;
- a parameter driven at audio rate by a node (`connect(param)`, `computedValue`).

**What the middleware has that Web Audio has not.** This is the upper tier's ground (decision 2):
- **The voice model:**
  - virtual voices with a behaviour when inaudible (FMOD's `VIRTUAL_PLAYFROMSTART`; Wwise's continue, kill, virtual,
    or kill if finite, and on return from the start or the elapsed time);
  - priority;
  - limits per event, per bus and per sound group, with stealing by oldest, furthest, quietest or none, and FMOD's
    cooldown;
  - Wwise's HDR window, which moves the volume threshold with the loudest sound.
- **Events and parameters:**
  - continuous, discrete and labelled parameters, local or global (Wwise's RTPCs, its switches per object and its
    states globally);
  - built-in parameters: distance, direction, elevation, speed, cone angle, and Wwise's obstruction, occlusion,
    diffraction and transmission;
  - FMOD's timeline with logic markers, and callbacks on markers and beats.
- **Variations:**
  - FMOD's multi instruments (shuffle, random, sequential) and scatterers (spawn rate, distance, random pitch and
    volume);
  - Wwise's random, sequence, switch and blend containers;
  - Godot's `AudioStreamRandomizer` (random without repeats, weights, random pitch and volume).
- **Interactive music:**
  - a tempo and bar grid (FMOD's tempo markers, Wwise's grid and cues, Unreal's Quartz clock);
  - quantized transitions (now, next beat, next bar, next cue, exit cue) with fades or a transition segment;
  - horizontal sequences (Wwise's playlists, Godot's `AudioStreamPlaylist`);
  - vertical layers (Godot's `AudioStreamSynchronized`, FMOD's tracks under parameters);
  - stingers.

  Unreal's Quartz is the clearest form: a clock with a tempo and meter, `PlayQuantized` on a boundary, and
  notifications on each.
- **Mixing:**
  - buses (FMOD's channel groups, Wwise's busses, Unreal's submixes);
  - sends and returns, before or after the fader;
  - sidechains (FMOD's sidechain connection and effect, Wwise's meter to a parameter, Godot's compressor);
  - VCAs, which scale volumes and are not in the signal path;
  - snapshots, overriding or blending by intensity (FMOD) or states on bus properties (Wwise);
  - Wwise's auto-ducking.
- **Dialogue and localization:**
  - a sound chosen by key at play (FMOD's programmer sounds and audio tables, Wwise's external sources);
  - Wwise's dialogue events over switch paths;
  - per-language sets and banks.
- **Spatial,** beyond decision 20's rungs:
  - FMOD's five rolloffs and custom curves, and Wwise's curves for volume, sends, filters, spread and focus;
  - Doppler, which Web Audio lacks;
  - spread and extent, a 2D-to-3D blend, head-relative sounds, several listeners, and emitter clustering;
  - rooms, portals and diffraction (Wwise Spatial Audio), and FMOD's geometry for occlusion.
- **Analysis:**
  - FMOD's FFT, spectral centroid and metering info;
  - loudness meters to BS.1770 and R 128 (FMOD's DSP and Studio meter, Wwise's view);
  - Wwise's loudness normalization per source (−23 LUFS by default).

  Published game targets are about −24 LUFS ±2 LU for a console and at most −1 dBTP (Audiokinetic's summary of
  PlayStation's guidance; ASWG-R001's own text was not found).
- **Output:**
  - audio objects and 7.1.4 beds (FMOD's object panner and Windows Sonic, Dolby Atmos and PHASE outputs, and Wwise's
    audio objects through its System Audio Device);
  - ports for a controller's speaker, a personal channel and vibration;
  - haptics (Wwise Motion, with Meta Quest through OpenXR since 2025.1.6; FMOD's haptics instrument and vibration
    ports).
- **Tools:**
  - banks of sound data, loaded whole or with samples on demand;
  - live update from the authoring tool;
  - profilers that capture CPU, memory, voices and levels;
  - FMOD's API capture with command replay, and Wwise's capture log and voice inspector.

**Built-in effects in at least two of FMOD, Wwise, Unreal and Godot:**
- gain and delay;
- parametric EQ and filters;
- distortion;
- compressor, expander, limiter and multiband dynamics;
- algorithmic reverb (FMOD's I3DL2 SFX reverb, Wwise's RoomVerb and Matrix Reverb) and convolution;
- chorus, flanger, phaser and tremolo;
- pitch shift and time stretch;
- channel routing, stereo panning, and recording;
- an analyser and meters.

### 10.2 The DAW engines

**What a DAW's engine does, and who does it.** Tracktion Engine (TE, GPLv3 or commercial, on JUCE), Ardour's libardour
(GPLv2+), REAPER, Bitwig Studio and Ableton Live (closed), and JUCE's `AudioProcessorGraph` (AGPLv3 or commercial):
- **The transport and the tempo map:** a piecewise function from beats to samples, with tempo curves and meter changes
  (TE's tempo sequence, Ardour's tempo and meter map, REAPER's envelope). Musical material is kept in beats and
  converted every block, and a plugin is handed the position (CLAP's transport event, VST3's `ProcessContext`). JUCE
  has no map, only a plugin's `AudioPlayHead`.
- **Clips on tracks:** audio and MIDI clips with loop points, fades, crossfades where they overlap, and gain (TE's
  clips, Ardour's regions in playlists, REAPER's items holding takes, Live's and Bitwig's arranger and launcher). A
  reader streams each clip from a disk thread and applies its fades as curves.
- **Sample-accurate automation:** curves with shapes (TE's Bezier curves and modulators such as an LFO or an envelope
  follower; REAPER's point shapes; Bitwig 6's loopable automation clips, March 2026). Done by timestamped events inside
  a block (CLAP's events, VST3's parameter queues) or by splitting the block at a breakpoint. JUCE 9's "AudioProcessor
  v2", in preview in May 2026, is its first step there.
- **Plugin delay compensation:** every engine relies on each node reporting its own latency. TE's nodes report
  `latencyNumSamples`, and the graph inserts delays at every sum point when it is built. Ardour 6 compensates along
  every path, sends, inserts and sidechains included, and aligns capture with the ports' latencies. Live delays every
  track to the longest. JUCE's graph inserts delays but does not report its total. CLAP lets a plugin change its
  latency only while it is deactivated (`request_restart`).
- **Sidechain:** a second input bus fed by a tap on another track (REAPER: any plugin; JUCE: an auxiliary bus in
  `BusesLayout`). The ordering and the compensation must both respect that edge.
- **Buses, sends, folders and VCAs:** weighted edges, tapped before or after the fader.
- **Recording:** the audio thread pushes into a FIFO and a disk thread writes it; a take is placed at its capture time
  minus the round trip. Punch and loop ranges, and take lanes with comping (REAPER 7, 2023; Bitwig 4, 2021; Live 11,
  2021; TE's `CompManager`).
- **Freeze, bounce and render:** the same graph without the device's clock, as fast as the CPU allows, each plugin told
  it is offline (JUCE's `setNonRealtime`, CLAP's `render` extension). Freeze is a bounce of a subgraph.
- **MIDI:** note expression and MPE (TE, Live 11, Bitwig's per-note expressions). CLAP's note dialects are its own,
  MIDI 1, MPE and MIDI 2. VST3 3.8 added MIDI 2.0 interfaces.
- **Sync:** Ableton Link (GPLv2+ or proprietary), MIDI clock, MTC and LTC.
- **Warping:** clips stretched and pitched through élastique (commercial), Rubber Band (GPL) or SoundTouch (LGPL), and
  in TE also Signalsmith Stretch (MIT).
- **Undo and the project:** TE's edit is a `ValueTree` with an `UndoManager`; Ardour keeps memento commands in a
  history file, so undo survives reopening. CLAP's undo extension is a draft.
- **Rendering on many cores:** TE's `tracktion_graph`, usable without the engine, has a lock-free multi-threaded player
  with a thread pool. Ardour runs its process graph on N DSP threads woken by a semaphore, with a separate disk
  thread. REAPER's anticipative FX renders plugin chains about 200 ms ahead on workers, synchronously for a track being
  monitored.
- **Plugin hosting and crashes:** Bitwig hosts plugins in separate processes in five modes, from all in Bitwig's own to
  each plugin alone, and reloads a crashed one. REAPER can run each plugin in its own process. Ardour hosts in its own
  process by policy: a sandbox costs two context switches of about 30 µs per call, at 256 to 768 calls a block. TE and
  JUCE host in their own process; JUCE hosts no CLAP.

**Which of these are properties of the graph, which a game also uses:**
- sample-accurate automation and timestamped events;
- each node's reported latency and tail, with compensation at the sum points. A game's lookahead limiter, its
  convolution and its HRTF all have latency;
- sidechain inputs, which is how the middleware ducks;
- buses and sends;
- an offline render faster than real time: a bounce, a deterministic test, a cinematic, or baking;
- a DAG rendered across cores, with a pool a processor may borrow (CLAP's `thread-pool`);
- the device's input and output latency, as the platform reports it;
- a beat clock for quantized transitions. FMOD's and Wwise's interactive music both have one (§ 10.1), so a tempo and
  a bar clock belong to the middleware, and only an editable tempo and meter map is a DAW's alone.

**What is a DAW's alone:** the editable tempo and meter map with positions in beats; clips on tracks with fades,
crossfades and warp markers; punch and loop recording, takes and comping; plugin hosting (CLAP, VST3, WebCLAP), plugin
state and process isolation; sync to other machines; stem export; the undo history and the project document.

**Precedent for the split:** TE ships `tracktion_graph` as a layer usable without the engine, and JUCE keeps
`AudioProcessorGraph` apart from any session model. libardour fuses the two.

**The plugin standards:**
- **CLAP** (MIT), 1.2.10. Its stable extensions include audio ports (with surround and Ambisonics), note ports,
  latency, tail, state, params (with modulation per note, key, channel and port), render, voice info, thread pool,
  remote controls and presets.
- **WebCLAP (WCLAP):** CLAP's ABI exported from a wasm module. The module exports `clap_entry` and a growable function
  table, and its threads are instances sharing one memory, which needs an isolated page. In a browser the plugin is
  wrapped as an `AudioWorkletNode`. It started with Signalsmith Audio (CLAP issue #416, 2024; a WAC 2025 talk), and
  openDAW has hosted WCLAPs since 8 October 2026. Its C++ host is MIT, and its bridge, which presents a WCLAP to a
  native DAW, is BSL-1.0.
- **VST3** has been MIT since 3.8.0 (October 2025). **LV2** is 0BSD, and Apple's AudioUnitSDK Apache-2.0.
- **Web Audio Modules 2.0** (MIT, still alpha) is a JavaScript plugin API whose processor runs in the AudioWorklet.
  WCLAP is a C ABI in wasm, so one binary serves a native host (through the bridge) and the web.

**Time-stretching, by licence:** Signalsmith Stretch (MIT, polyphonic, best between 0.75× and 1.5×, with a wasm build)
is the only permissive one fit for music. Rubber Band is GPL-2.0+ or commercial, Bungee MPL-2.0, SoundTouch LGPL-2.1,
and élastique commercial. Sonic (Apache-2.0) is for speech.

**Metering and finishing:** ITU-R BS.1770-5 (2023) and EBU R 128 (2023): K-weighting, momentary (400 ms), short-term
(3 s) and gated integrated loudness, loudness range, and true peak by 4× oversampling (target −23 LUFS, at most
−1 dBTP). libebur128 is MIT, in portable C. Dither is TPDF with optional noise shaping, applied last, after any rate
conversion.

**MIDI:**
- **On the web,** Web MIDI is in Chrome (behind a permission prompt since 124) and Firefox (since 108, behind a site
  permission). Safari has none (WebKit bug 107250).
- **MIDI 2.0** is in no browser and no spec. Natively it is in CoreMIDI (`MIDIEventList`), Windows MIDI Services
  (Windows 11, from February 2026), ALSA (kernel 6.5) and Android 13.

**Licences that fence the package** (MIT OR Apache-2.0): TE, JUCE, Ardour, Rubber Band and Ableton Link can be studied
but not linked.

### 10.3 Speech

The facts kyoten's `docs/design/accessibility.md` questions 4 and 5 marked *not checked*, checked against the
specs, the vendors' documentation and the projects' licence files. *Measured* rows ran in the pinned browsers
(`.scratch/aud-probe-speech/`, which reads the API's surface and speaks nothing).

**Text to speech:**
- **Web Speech's synthesis is in every browser and cannot reach Web Audio.**
  - *Measured:* in Chrome 157 and Firefox 160, `speechSynthesis` has only `speak`, `cancel`, `pause`, `resume`,
    `getVoices`, its three states and `onvoiceschanged`. There is no stream, node or sink.
  - The proposal to add a `MediaStreamTrack` output (WICG issue #69) has had no activity since 2019.
  - So the engine cannot place, mix or send the platform's voice. It can only duck its own mix on the utterance's
    `start` and `end` events.
  - Chrome's "Google" voices and Edge's "Online (Natural)" voices send the text to a server; the OS's voices are local.
- **Natively, three of four OSes hand back samples:**
  - Apple: `AVSpeechSynthesizer.write(_:toBufferCallback:)` gives `AVAudioPCMBuffer`s, on iOS 13 and macOS 10.15.
  - Windows: WinRT's `SynthesizeTextToStreamAsync` gives audio in memory, and SAPI's `SetOutput` writes to a stream.
  - Android: `synthesizeToFile`, with PCM chunks through `onAudioAvailable` (API 24).
  - Linux: Speech Dispatcher plays the audio itself, and its protocol returns none. An engine called directly does
    (espeak-ng's callback, GPL-3).
- **Local voice models, which give samples on every leg the web included:**
  - **Kokoro-82M:** code and weights Apache-2.0, 82 to 88 MB at 8 bits. It runs in a browser through ONNX in wasm or
    WebGPU. Its JS port's phonemizer wraps espeak-ng (GPL-3), which a build must avoid.
  - **Kitten TTS 2:** nano and pico, 17 MB and 8 MB a language, Apache-2.0.
  - **Piper:** the original is MIT and archived, and development moved to a GPL-3 fork. Each voice's licence follows
    its dataset's chain, which must be walked.
  - **sherpa-onnx** (Apache-2.0) runs Piper, Kokoro and Kitten natively and in wasm.
- **Xbox's guideline 119** has a player's typed chat "synthesized … and broadcast on the voice channel". That needs the
  voice as samples on every platform; on the web only a model gives them. XAG is guidance, not a certification gate.

**Speech to text:**
- **Web Speech's recognition now takes the page's own audio, and can stay on the device:**
  - *Measured:* Chrome 157 and Firefox 160 both have `SpeechRecognition` with `processLocally`, `available()` and
    `install()`. For en-US on the device, `available()` answered `downloading` in Chrome and `downloadable` in
    Firefox.
  - `start(track)` takes a `MediaStreamTrack` in Chrome 135+ and Firefox 160 (Mozilla's intent to ship). So the
    engine's output, through a media-stream destination, can feed it. The track argument could not be told from the
    surface; it is the vendors' word.
  - Firefox's recognition, new in 160 (10 November 2026), is on the device only, and desktop only.
  - Chrome sends audio to a server unless `processLocally` is set.
  - Safari has only `webkitSpeechRecognition`, with no track input, on the device only where the locale has a model.
- **Natively:**
  - Apple's `SFSpeechAudioBufferRecognitionRequest` (with `requiresOnDeviceRecognition`) and, on 26, `SpeechAnalyzer`
    take the app's own buffers.
  - Android 13's `EXTRA_AUDIO_SOURCE` feeds an on-device recognizer the app's audio, though a recognizer may ignore it.
  - Windows has no production API that takes the app's frames on the device: its dictation is a web service, and its
    on-device model is experimental. Linux has no service.
- **Local models, on every leg:**
  - **Moonshine:** MIT code and English models. It streams, Tiny is 26M parameters, and it runs in wasm.
  - **whisper.cpp:** MIT code and weights. tiny is 31 MB at 5 bits and runs 2 to 3 times real time in a browser,
    but it does not stream.
  - **sherpa-onnx's streaming Zipformer:** Apache-2.0, 41 MB.
  - **Vosk:** a 40 MB English model, Apache-2.0.
  - **Silero VAD** (MIT, about 2 MB) or libfvad (BSD-3, no model) find where speech starts.

**The law:** the US CVAA has applied to games' voice and text chat since 1 January 2019. It asks for a mode that needs
no hearing and one that needs no speech, and names no technology. The FCC's guide gives text to speech for chat and
captions of voice chat as ways to comply. This is a reading of the text, not legal advice.

**What both directions need from the audio engine:**
- frames tapped from any node, the microphone's or a remote voice's, carried to the program's thread for a recognizer
  or an encoder;
- a source the program feeds with samples, from a voice model, the OS's synthesis or a decoded remote voice;
- on the web, the engine's output as a `MediaStreamTrack`, for the browser's recognizer and for WebRTC.

## 11. The render, measured (AUD-29)

Gathered on 2026-11-19 on the Mac for the render's questions (AGENTS.audio.md decisions 38 and 39), on kyoten's pin
0.9.978, release builds, natively and on wasm under node, the load average about 4 (kama's own session shares the
machine).

### 11.1 Where the engines keep a node's samples, from their sources

Read by a research agent from each engine's source at its head on 2026-11-19 (Chromium 753a4957, Gecko ec287ddb,
WebKit a46cac82, web-audio-api-rs e64160d3):
- **Chromium and WebKit keep a block per node.** Each `AudioNodeOutput` owns an `AudioBus` of its channel count, and
  each `AudioNodeInput` a summing bus. A channel-count change reallocates both **on the audio thread**, under the graph's
  try-lock (`AudioNodeOutput::UpdateInternalBus`). WebKit annotates each such site and forbids allocation on the audio
  thread only in debug builds. A node renders straight into its consumer's bus when it has one consumer of its channels
  (in-place). Silence is a flag per channel: one write of zeros, then nothing, and a sum skips a silent input. About
  1 KiB × nodes × channels. The order is a recursive pull from the destination, with "automatic pull" nodes run after.
- **Gecko allocates a block on the graph thread when a node writes,** and a silent output is a null chunk of no bytes.
  A pass-through or a gain shares its input's buffer (`mVolume` carries the gain), and a DelayNode's lasting share makes
  the node before it allocate every block. **Its order is Pearce's variant of Tarjan's components**, found on the graph
  thread when the graph changes; a component with no DelayNode is muted (`IN_MUTED_CYCLE`).
- **web-audio-api-rs keeps a pool of `Rc<[f32; 128]>` channels,** 64 made on the control thread, and **allocates on the
  render thread when the pool is empty**. Silence is one shared zero buffer. A node's output is added into each
  consumer's input after it runs, the first shared rather than copied. Its order is a depth-first sort of every node,
  found again when an edge is added; a cycle's nodes are left out.
- **So none of them keeps the audio thread from allocating** for a node's samples, as decision 5 asks.

### 11.2 Two layouts, timed (`.scratch/aud29-blocks/`)

*Measured.* The graph is S sources (a saw each), each through its own gain, into one bus gain, into the destination, in
C channels, 128 frames a quantum. Every layout makes the same samples. The time is per quantum:
- **A, a block per node:** every node writes its own C × 128 samples, and the bus sums its inputs' blocks;
- **A2, A with a silent flag per node,** as Chromium's per channel: a silent node writes nothing, and a sum skips it;
- **B, a pool with pushed sums:** a node takes blocks from a fixed free list and adds its output into its consumer's
  sum at once, the first handed over whole; its blocks go back as soon as they are read, and silence holds none.

| S, C, silent | A natively | A2 natively | B natively | A on wasm | A2 on wasm | B on wasm | A's bytes | B's blocks used |
|---|---|---|---|---|---|---|---|---|
| 64, 2, none | 24.8 µs | 23.8 µs | 26.8 µs | 115 µs | 175 µs | 107 µs | 130 KiB | 3 |
| 256, 2, none | 92.5 µs | 92.5 µs | 105.6 µs | 165 µs | 152 µs | 176 µs | 514 KiB | 3 |
| 511, 2, none | 187.6 µs | 189.3 µs | 211.7 µs | 295 µs | 298 µs | 377 µs | 1 MiB | 3 |
| 511, 2, half | 183.9 µs | 93.3 µs | 105.3 µs | 297 µs | 148 µs | 187 µs | 1 MiB | 3 |
| 511, 2, all | 186.9 µs | 1.0 µs | 0.3 µs | 298 µs | 2.3 µs | 1.3 µs | 1 MiB | 0 |
| 511, 6, none | 614 µs | 606 µs | 630 µs | 877 µs | 894 µs | 1,177 µs | 3 MiB | 7 |

- **The arithmetic is the cost, not the layout:** a megabyte of blocks sits in the M4's L2, and with everything sounding
  a block per node is 10 to 28% faster than the pool, whose take, give-back and push cost more than the cache saves.
- **Silence is what tells them apart,** and a silent flag gives a block per node the pool's advantage: with half the
  sources silent, A2 takes 93 µs and B 105.
- **The pool holds 32 times less:** 3 blocks for 511 stereo sources, where a block per node holds a megabyte.
- The first wasm row is noisy (A2 slower than A with nothing silent); the rest agree with the native rows.

### 11.3 The order's search, timed (`.scratch/aud29-order/`)

*Measured* through the real engine and its public API: an offline context of N gains and E connections renders one
quantum an update, and an update whose flush carries one new connection runs the search, where one with nothing to
apply does not. The difference of their means:

| N, E | DAG natively | random natively | DAG on wasm | random on wasm |
|---|---|---|---|---|
| 1,024, 4,096 | 27 µs | 39 µs | 40 µs | 50 µs |
| 4,096, 16,384 | 172 µs | 203 µs | 199 µs | 244 µs |

Before `Slots`' indexer skipped its division for an index in range, the first row took 43 µs and 56 µs natively, and
without the division at all 28 µs and 25 µs: the division was over half of the search.

## 12. Parameters and their timelines (AUD-29, `AudioParam`)

Gathered on 2026-11-19 on the Mac for `AudioParam`'s questions (AGENTS.audio.md decisions 40 to 43), by two research
agents reading sources at the commits named, with short excerpts kept to what they could cite.

### 12.1 Web Audio's text

Read from the editor's draft, `WebAudio/web-audio-api` `index.bs` at `afa7542ea84e` (2026-11-17), § AudioParam,
§ Computation of Value and each method:
- **Types and range.** Values are `float` and times are `double`. A parameter meant to be unbounded has the "simple
  nominal range" ±3.4028235e38. `GainNode.gain` and `ConstantSourceNode.offset` are both a-rate, default 1, unbounded.
- **`.value`.** "Getting this attribute returns the contents of the [[current value]] slot." Setting it assigns the slot
  "and call[s] the setValueAtTime() method with the current AudioContext's currentTime and [[current value]]", throwing
  whatever `setValueAtTime` would. The render overwrites the slot with "the value of paramIntrinsicValue at the beginning
  of this render quantum", by a control message.
- **Insertion.** The timeline is "maintained in ascending order of automation event time". An event added at a time
  that already has events is "placed in the list after them, but before events whose times are after the event". There
  is no replacing rule, even for an event of the same type at the same time. Times "are not quantized with respect to
  the prevailing sample rate". Any time earlier than `currentTime` "is clamped to currentTime".
- **Refusals.** A negative or non-finite time is a `RangeError`, an exponential ramp to 0 is a `RangeError`, a negative
  `timeConstant` is a `RangeError`, and a curve of fewer than 2 values is `InvalidStateError`. Any automation call at a
  time inside a curve's `[T, T+D)` is `NotSupportedError`. WebIDL refuses a non-finite `float`/`double` as a `TypeError`
  before the method runs.
- **Values over time.**
  - A `setValue` holds V from T0 until the next event, or forever.
  - A linear ramp is `V0 + (V1 − V0)(t − T0)/(T1 − T0)`, where T0 and V0 are the previous event's time and value.
  - An exponential ramp is `V0 (V1/V0)^((t − T0)/(T1 − T0))`. If V0 is 0, or V0 and V1 have opposite signs, it holds V0
    until T1.
  - After either ramp's T1 the value is V1.
  - A ramp with no event before it "behaves as if setValueAtTime(value, currentTime) were called where value is the
    current value of the attribute".
  - A ramp after a `setTarget` starts from the `setTarget`: from its start time and the value before it if it has not
    started (the ramp "effectively replaces" it), else from "the current context time" and its value then. The spec
    does not say whether "current" is the call's time or the render's.
  - A `setTarget` is `V1 + (V0 − V1)·e^(−(t − T0)/τ)`, where V0 is the value at T0. A τ of 0 jumps to V1. It ends at the
    next event that is not a ramp.
  - A curve interpolates linearly between its values. After the curve the value stays at the last one, and an implicit
    `setValueAtTime` is added at T0 + TD. The spec does not give the interpolation's fraction.
- **Cancelling.** `cancelScheduledValues` cancels every event at or after `cancelTime`. An automation in progress is
  cancelled too, and the value "restored immediately". `cancelAndHoldAtTime` runs five steps:
  1. E1 is the latest event at or before t_c.
  2. E2 is the first event after t_c.
  3. If E2 is a ramp, it is rewritten to end at t_c with the value it would have had there.
  4. Else, if E1 is a `setTarget`, a `setValueAtTime` is inserted at t_c with the value the `setTarget` would have
     there; and if E1 is a curve still running at t_c, the curve is truncated there, its output unchanged before t_c.
  5. Every event after t_c is removed.

  The spec does not say which event is E1 when several share t1, and step 5's "after" differs from cancelling's
  "at or after".
- **Computation.** "the value of a k-rate parameter MUST be sampled at the time of the very first sample-frame, and that
  value MUST be used for the entire block. a-rate parameters MUST be sampled for each sample-frame of the block." The
  computed value is the intrinsic value plus the parameter's input, a NaN sum is replaced with `defaultValue`, and it is
  clamped to the nominal range. "The automation is run as if there were no clamping at all".
- **Nothing in the text says how an implementation removes past events.** It names no precision for the arithmetic
  beyond "32-bit floats for internal processing".

### 12.2 How the engines store a timeline

Read from source on 2026-11-19: Chromium `ba287713c3fe`, Firefox `6d6f414f5eda`, WebKit `50215eef42b5`, web-audio-api-rs
`e64160d332ef`, CLAP `a47f6badb49d`, VST3's `pluginterfaces` `4f547e8e102b` and `public.sdk` `586dc5e6c801`, and FMOD
2.03's documentation.
- **Chromium** (`audio_param_handler.{h,cc}`; the old `audio_param_timeline` files are gone):
  - **Storage and locking.** Events are one growable `Vector<std::unique_ptr<ParamEvent>>`, each event on the heap,
    with a curve owning its `Vector<float>`. The main thread inserts under a blocking lock. The audio thread takes a
    try-lock, and fills the default value when it cannot take it.
  - **Changes on the audio thread.** The audio thread clamps new events to the current time and stable-sorts them,
    then erases old events at the end of each render, so they are freed there ("Always leave at least one event in
    the event list!"). The main thread also prunes on insert, for nodes whose render has stopped.
  - **The playhead and the count.** The playhead is an atomic frame. The main thread sees the count under the lock.
  - **Rates and the fast path.** a-rate computes one value per frame, and k-rate one value per quantum.
    `HasSampleAccurateValues()` is false when no event changes the quantum, and `GainHandler` then applies one value.
    There is no smoothing.
- **Gecko** (`AudioEventTimeline`, `AudioParam`, `AudioParamTimeline`):
  - **Two copies.** Each copy is an `nsTArray` of events by value, a curve holding a `new float[]`. The main thread's
    `AudioParam` keeps one copy: it validates, inserts, sends the event to the graph thread by control message, then
    cleans up old events against the context's current time. The graph thread inserts into its own copy, which can
    grow there, and its read starts by cleaning up events older than the read's time, keeping one event prior.
  - **The count.** Nothing comes back from the graph thread. The main thread's count is its own copy's.
  - **The fast path.** A single set value takes a fast path.
- **WebKit** (`AudioParamTimeline`): one `Vector<ParamEvent>` under a lock, the main thread blocking and the audio
  thread trying. Old events are removed only on the audio thread, leaving at least one. Unlike Chromium, it smooths a
  value set directly (`SmoothingConstant = 0.05`).
- **web-audio-api-rs** (`src/param.rs`):
  - **Crossing.** Events cross by a `crossbeam_channel::bounded(256)`, boxed on the control thread, and the control
    thread blocks when it is full. Boxes are handed to a collector thread to be freed.
  - **Storage.** The render side's timeline is a `Vec` made with room for 32, which grows past it on the render thread.
    It sorts after each insert. Passed events are popped into a `last_event`, which is dropped there.
  - **The value.** The control side sees only the current value, as an atomic float.
- **No Web Audio engine caps a timeline, and all four allocate or free events on the audio or graph thread.**
- **Plugin APIs keep no timeline:**
  - CLAP hands a plugin a list of the block's events, sorted by sample offset, owned by the host for one `process()`
    call.
  - VST3's `IParameterChanges` holds the block's points per changed parameter, as piecewise-linear segments.
  - Neither interface names a maximum. The VST3 SDK's host helper reserves 5 points and can grow.
  - FMOD sends parameters as targets with a seek speed through its command buffer, and a full buffer stalls the
    caller.

| Engine | Where events live | Audio thread allocates or frees | Cap | How past events leave | Control side's count |
|---|---|---|---|---|---|
| Chromium | one vector, under a lock | frees, sorts | none | erased after each render, one kept | shared, under the lock |
| Gecko | two arrays, one per thread | copies, grows | none | each side against its own time, one kept | its own copy's |
| WebKit | one vector, under a lock | frees | none | erased on the audio thread, one kept | shared, under the lock |
| web-audio-api-rs | a render-side `Vec` | can grow, drops | none (a 256-message channel) | popped into the last event | none |
| CLAP, VST3 | per block, the host's | the host's | none in the interface | gone with the block | not applicable |

### 12.3 A change from now (AUD-47, decision 108)

Read on 2026-12-18 on the Mac for AUD-47: Tone.js's `Tone/core/context/Param.ts`, `Context.ts` and
`Tone/core/type/TimeBase.ts` at its `main` (the fetch gave no commit), and Unreal's and FMOD's manuals through search,
Unreal's documentation refusing automated reads (§ 13). Wwise's `SetRTPCValue`, whose duration a search did not find in
text, is not relied on.
- **Tone.js keeps its own copy of each timeline** (`_events`, a `Timeline` of 1,000) beside the browser's, and computes
  a value at a time from it (`getValueAtTime`). Its `now()` is `this._context.currentTime + this._lookAhead`, the
  lookAhead 0.1 s by default (`getDefaults`); `immediate()` is `currentTime` alone. A time is clamped to 0 and no
  further: one already past is the browser's to handle.
- **Its ramps from a time** (`linearRampTo`, `exponentialRampTo`, `targetRampTo`) each call `setRampPoint(startTime)`
  first: the value at that time from its own copy, `cancelAndHoldAtTime(time)`, which cuts every later event, and a
  `setValueAtTime` of that value, a 0 raised to 1e-7. Then `linearRampTo` and `exponentialRampTo` ramp to
  `startTime + rampTime`, and `targetRampTo` sets a target, holds at 90 % of the time and ramps linearly to its end.
  `rampTo(value, rampTime = 0.1)` is exponential for frequency, bpm and decibels, otherwise linear. Where a start time is
  not given, it is `TimeBase`'s `_now()`, whose subclass was not read.
- **Unreal's `UAudioComponent`** (4.26 and 4.27 API reference): `AdjustVolume(AdjustVolumeDuration, AdjustVolumeLevel,
  FadeCurve)` changes a sound's volume over "the length of time in which to interpolate between the initial volume and
  the new volume"; `FadeOut(FadeOutDuration, FadeVolumeLevel, FadeCurve)` fades, then stops, a time of 0 being `Stop()`.
- **FMOD Core's `ChannelControl::addFadePoint(dspclock, volume)`** (2.03 manual) adds a sample-exact point at an
  absolute time on the parent's DSP clock, read with `getDSPClock`, the volume ramped linearly between points; its
  example reads the clock and adds a point at it and one 4,096 samples later. Its volume ramp (§ 23.5) and Studio's seek
  speed (§ 12.2) are the changes that start where the mixer takes them.

## 13. Sample memory (AUD-29, the buffer player's question)

Gathered on 2026-11-20 on the Mac for how an `AudioBuffer`'s samples, and a `setValueCurveAtTime` curve's values, count
against decision 6's declared memory (decision 43), by a research agent reading sources. Wwise's and Unreal's
documentation refused automated reads, so their rows rest on public SDK-header mirrors and on search snippets, and say so.
- **Web Audio** (`index.bs`, `main`):
  - **An `AudioBuffer` belongs to no context:** "An AudioBuffer may be used by one or more AudioContexts, and can be
    shared between an OfflineAudioContext and an AudioContext". It is `[Exposed=Window]`, so the worklet side never
    makes one.
  - **Playing it acquires its content,** which is shared, not copied. A source's `start()` (and setting a buffer that
    is already playing) detaches the arrays `getChannelData()` returned and keeps the data, and later writes go to a
    copy the next `getChannelData()` makes ("SHOULD be performed lazily"). So many sources can play one buffer "with no
    allocations or copying".
  - **A curve is copied:** "an internal copy of the curve is created".
- **The engines share a buffer's samples by count, allocated and freed off the audio thread:**
  - Chromium shares the bytes with its handler but never detaches them, so a write is heard, against the text;
  - WebKit holds a counted pointer, and forces the last release onto the main thread, since "the final deref may
    happen on the audio thread";
  - Gecko follows the text, stealing the arrays' contents into a shared list;
  - web-audio-api-rs shares an `Arc<Vec<f32>>`, copy-on-write, and frees on a collector thread;
  - Godot shares by `Ref`, and frees removed playbacks later from a "graveyard".

  None budgets sample memory.
- **FMOD:** one memory for the whole library, a fixed pool or the program's callbacks (`Memory_Initialize`), each
  allocation tagged with its type, `FMOD_MEMORY_TYPE_SAMPLEDATA` among them. A full pool fails the load with
  `FMOD_ERR_MEMORY`. Studio counts sample data apart, as "a shared resource", and offers statistics, not budgets per
  type.
- **Wwise** (headers through public mirrors): the program's allocation hooks (`AkMemSettings`), one global
  `uMemAllocationSizeLimit`, and categories (`AkMemID_Media` among them) counted for statistics. A user's log seen only
  in a search snippet shows a bank load failing at the limit.
- **Unreal** (not read directly): a stream cache whose Max Cache Size is a hard cap on compressed audio, chunks evicted
  or trimmed past it.
- **So no engine declares sample memory per context.** Where there is a budget, it is the program's one allocator or
  pool, with sample data counted apart.

## 14. Reading a buffer between its frames (AUD-29, the buffer player's reader)

Gathered on 2026-11-22 on the Mac for how `AudioBufferSourceNode` reads its buffer where its playhead falls between two
frames, by a research agent reading sources at the commits named; the spec's two passages and Chromium's and Gecko's
choices were checked against the downloaded files. FMOD's, Wwise's and Unreal's pages refused or rendered nothing for
automated reads, so their rows rest on what could be read, and say so.

### 14.1 Web Audio's text

Read from `WebAudio/web-audio-api` `index.bs` at `afa7542ea84e` (2026-11-17), § AudioBufferSourceNode and its
"Playback of AudioBuffer Contents":
- **The reader is the browser's choice, but an exact frame is exact.** `playbackSignal(position)`: "If |position|
  corresponds to the location of an exact sample frame in the buffer, this function returns that frame. Otherwise, its
  return value is determined by a UA-supplied algorithm that interpolates sample frames in the neighborhood of
  |position|." Resampling "may be performed arbitrarily by the UA ... to increase the efficiency or quality", and the
  figures draw linear interpolation, "although a UA could employ other interpolation techniques."
- **The playhead lands between frames** for a start time between frames ("the exact value of when is always used
  without rounding"), an offset or loop point that is not a whole frame, a `playbackRate` or `detune` that moves it off
  one, and a buffer whose rate is not the context's: the pseudocode advances the buffer's time in seconds,
  `bufferTime += dt * computedPlaybackRate`, `dt` the context's frame.
- **`computedPlaybackRate = playbackRate * pow(2, detune / 1200)`,** both parameters k-rate and fixed ("MUST be
  "k-rate"", `InvalidStateError` otherwise), read once a quantum. A negative rate plays backwards, "looping ... from
  loopEnd to loopStart".
- **Across the loop's end** the normative comment says interpolation uses "the sequence of subsequent frames beginning
  at |loopStart|", but only "if ... there is no subsequent sample frame in buffer". The non-normative Looping section
  asks more: the loop "is interpolated to splice the beginning and end of the loop together just as if the looped
  audio occurred in sequential, non-looped regions".
- **The ranges:** a negative `when`, `offset` or `duration` is a `RangeError`; a `loopEnd` of 0 or below, or past the
  buffer's end, loops at the end; a `loopStart` below 0 is 0; and a `loopStart` at or after `loopEnd` loops the whole
  buffer. `duration` is "seconds of total buffer content to be output, including any whole or partial loop iterations".
  `start()`'s `offset` "is silently clamped to [0, duration], when startTime is reached".
- **Which passage rules** (read again on 2026-11-27, `index.bs` unchanged since `afa7542ea84e`): "Playback of
  AudioBuffer Contents" is "This normative section", its pseudocode with it, and the Looping section is "non-normative.
  Please see the playback algorithm for normative requirements". The attributes' definitions and `start()`'s text are
  normative too, so where they and the pseudocode differ, the text disagrees with itself.
- **The pseudocode at the loop's edges:**
  - **its loop points** are taken only when `loopStart >= 0 && loopEnd > 0 && loopStart < loopEnd`, else the whole
    buffer, so a negative `loopStart`, or a `loopEnd` of 0 with `loopStart` set, loops the whole buffer;
  - **its first frame** moves a forward start at or past `actualLoopEnd` to it, and a backward start below
    `actualLoopStart` up to it (`if (!started)`);
  - **the loop is entered** going forwards once the playhead reaches `loopStart`, and, for a start past `loopEnd`, once
    it is below `loopEnd`. So a backward start past `loopEnd` plays the tail down into the loop;
  - **once entered, it wraps by whole loops:** `while (bufferTime >= actualLoopEnd) bufferTime -= actualLoopEnd -
    actualLoopStart`, and `while (bufferTime < actualLoopStart)` adds it, so a step longer than the loop wraps as many
    times as it takes. An overshoot of a whole number of loops going backwards lands on `actualLoopStart`;
  - **a frame outside the buffer is silent,** `bufferTime >= 0 && bufferTime < buffer.duration` or else 0, while its
    time still advances and counts toward `bufferTimeElapsed`.
- **Where the text disagrees with itself,** each read from the pseudocode against its prose:
  - the pseudocode's first frame reads exactly `offset`, ignoring the start's fraction the prose keeps;
  - a forward start past `loopEnd` plays the buffer's tail without looping by the pseudocode, and "will begin at
    loopEnd" by the prose; every implementation below wraps to `loopStart`;
  - for a negative rate, `start()`'s prose reads "If offset is greater than loopStart, playbackRate is negative, and
    loop is true, playback will begin at loopStart", which taken as written moves every backward start inside the loop
    to `loopStart`. The pseudocode's test is `offset < actualLoopStart`, so the prose's "greater than" reads as a typo
    for "less than". Nothing in the text moves a backward start past `loopEnd`. (The build read this, until
    2026-11-27, as a backward playhead past `loopEnd` entering at `loopEnd`, which no passage says.);
  - a negative `loopStart` is 0 by its definition and loops the whole buffer by the pseudocode's condition; a `loopEnd`
    of 0 or below is the buffer's end by its definition and, with `loopStart` set, the whole buffer by the condition;
  - `bufferTimeElapsed` takes no absolute value, so a negative rate never reaches its `duration`; Chromium, WebKit and
    web-audio-api-rs take one;
  - the pseudocode counts a silent frame past the buffer toward `duration`, where the prose's `duration` is "buffer
    content to be output";
  - the pseudocode ends only at the stop time, the prose also when the whole buffer has played.

### 14.2 The browsers' readers, and web-audio-api-rs's

| | Between frames | Skips it when | A start between frames | The loop's seam |
|---|---|---|---|---|
| Chromium (`0cb32569a13c`, `audio_buffer_source_handler.cc`) | **linear** ("Linear interpolation.") | the rate is 1 and the read index, loop length and loop end are whole frames | its frame rounded up, the read index advanced by the fraction times the rate, so the first frame interpolates | splices at `loopEnd`: the second sample taken from the wrapped position |
| WebKit (`85c1e055a6a9`, `AudioBufferSourceNode.cpp`) | **linear** | the rate is ±1 and every position is a whole frame | as Chromium | forward, wraps only at the buffer's end, so with `loopEnd` inside the buffer it reads the frame after `loopEnd` |
| Gecko (`2c860cff1d25`, `AudioBufferSourceNode.cpp`) | **an 8-tap Kaiser-windowed sinc**, Speex at `SPEEX_RESAMPLER_QUALITY_MIN` | the output rate (the context's over the rate, truncated to a whole Hz) is the buffer's | nearest frame without the resampler, the resampler's sub-sample skip with it | loop points rounded to whole frames, the filter running on across the jump |
| web-audio-api-rs (`e64160d332ef`, `audio_buffer_source.rs`) | **linear** ("favoring performance vs quality") | a start on a quantum, offset 0, rate 1, the buffer at the context's rate, the default loop | the offset advanced by the fraction times the rate | as WebKit, only at the buffer's end |

Beside the table:
- **Gecko departs most:** a negative rate plays forwards at the buffer's own rate, the effective rate is quantized to a
  whole Hz, and offsets and loop points are whole frames.
- **Chromium rounds the offset to a whole frame at rate 1,** keeping sub-sample offsets only at other rates; WebKit
  keeps them to 1/1,024 of a frame.
- **Chromium and WebKit clamp the rate to ±1,024** and output silence when one quantum's step passes the loop's length;
  past a buffer that does not loop, they and web-audio-api-rs extrapolate linearly from the last two frames, which the
  text does not ask.

**The loop's edges, read on 2026-11-27** for the buffer player's open ends, in Chromium at `0c5fb7141025` (main; the
file's last change, 2026-10-12, and the same 37,370-byte file as `0cb32569a13c`'s by size), WebKit at `5f4d858d049a`
(main, 2026-11-20) and Firefox at `6e8266789b98` (`mozilla-firefox/firefox` main, 2026-11-11):

| | A negative `loopStart` | `loopEnd` of 0, `loopStart` set | A backward playhead past `loopEnd` | A backward playhead below `loopStart` | A step longer than the loop |
|---|---|---|---|---|---|
| Chromium (`UpdateEffectiveLoopPoints`, `RenderFromBuffer`) | 0: `std::clamp(loop_start_, 0.0, buffer_duration)` | the buffer's end (`loop_end_ == 0.0 ? buffer_duration`); a negative `loopEnd` clamps to 0, so the whole buffer | plays the tail down ("negative playback rates can start in the tail past the loop end"); its reader splices only where `read_index < virtual_end_frame` | clamped to `loopStart` at each quantum's top ("Reverse Loop Clamping") | silence: `if (std::abs(computed_playback_rate) > virtual_delta_frames) return false`, and `Process()` zeroes the whole bus, holding the playhead and never ending; looping or not, the length being the whole buffer's when not |
| WebKit (`renderFromBuffer`) | 0: `std::clamp(m_loopStart, 0.0, bufferDuration)` | the whole buffer: `m_loopEnd <= 0 ? 0`, then `loopStart < loopEnd` fails | "left alone so playback descends into the loop" | clamped to `loopStart` | silence, as Chromium's (`std::abs(pitchRate) > virtualDeltaFrames`) |
| Firefox (`AudioBufferSourceNode.cpp`) | the whole buffer: the pseudocode's condition, `mLoopStart >= 0.0 && mLoopEnd > 0.0 && mLoopStart < mLoopEnd` | the whole buffer, the same condition | (not read; § 14.2's row: a negative rate plays forwards) | (not read) | (not read) |

Each wrap within the loop is Chromium's `std::fmod` of the overshoot, `virtual_start_frame + virtual_delta_frames -
std::fmod(overflow, virtual_delta_frames)` going backwards, which an overshoot of whole loops lands on `loopEnd`, where
the pseudocode lands on `loopStart`. It is reached only under its silence check, so it never wraps more than once.
Chromium's backward catch-up at a quantum's top writes silence while its read index is at or past the buffer's length,
and counts none of it toward a duration.

### 14.3 The game engines' default

- **FMOD:** linear. Its 1.10.20 header, vendored in the `fmod1-sys` crate: `FMOD_DSP_RESAMPLER_DEFAULT`, "Currently equal
  to FMOD_DSP_RESAMPLER_LINEAR", with cubic ("better quality") and a 5-point spline ("best quality") chosen
  program-wide in `FMOD_ADVANCEDSETTINGS.resamplerMethod`. The 2.x bindings (`fmod-oxide`) say the same; FMOD's own
  2.03 page rendered nothing.
- **Godot 4** (`67421f36e506`, `scene/resources/audio/audio_stream.cpp`): cubic Hermite with Catmull-Rom tangents,
  "standard cubic interpolation (great quality/performance ratio)", over a 16-bit fixed-point phase, one step for the
  buffer's rate and the pitch. On the web its default plays through `AudioBufferSourceNode`, so the browser's reader.
- **Unreal** (the Audio Mixer overview, UE 5.9): one sample-rate conversion per source, taking the pitch into account;
  the algorithm is not named. **Wwise** refused automated reads; **Unity** documents none.

### 14.4 What this package already has

- **Decision 24's ladder** reads at any fractional position with a ratio per frame: linear, cubic (Catmull-Rom), and
  band-limited at 8, 16 and 32 zero crossings, each the same on every leg (§ 9.4, P7's `app/`, unoptimized). Linear
  costs 0.04 ms of a core per second of audio natively and 0.06 in wasm; band-limited at 32 crossings 6.0 and 5.2, and
  reaches 108 dB where linear reaches 6 dB near the top of the band.
- **At an exact frame,** linear, cubic and band-limited reading at or below one input frame per output frame each
  return that frame, as the text asks. **Band-limited reading faster** stretches its kernel so its cutoff follows the
  pitch, and then no longer returns an exact frame at an exact position.

## 15. Disconnecting a node (AUD-1, the rest of its commands)

Gathered on 2026-12-03 on the Mac for `disconnect()`, read from the files at the commits named: `WebAudio/web-audio-api`
`index.bs` at `42e974ad6a62` (the same file as `afa7542ea84e`), Chromium's `audio_node.cc` at `b917861537c9`,
Firefox's `dom/media/webaudio/AudioNode.cpp` at `accdc6afc6fa` (`mozilla-firefox/firefox`), and WebKit's
`Source/WebCore/Modules/webaudio/AudioNode.cpp` at `90f473254145`.

### 15.1 Web Audio's text

`AudioNode` has seven forms, each returning nothing:
- `disconnect()`: "Disconnects all outgoing connections from the AudioNode." It refuses nothing;
- `disconnect(output)`: every connection out of one output, `IndexSizeError` for an output out of bounds;
- `disconnect(destinationNode)`: "all outgoing connections to the given destinationNode", and "If there is no
  connection to the destinationNode, an InvalidAccessError exception MUST be thrown";
- `disconnect(destinationNode, output)` and `disconnect(destinationNode, output, input)`: the same, narrowed to an
  output and an input, each index out of bounds an `IndexSizeError`;
- `disconnect(destinationParam)` and `disconnect(destinationParam, output)`: the same for an `AudioParam`, whose
  computed value loses the node's contribution "when this operation takes effect"; its intrinsic value is untouched.

The text says nothing of when a disconnect takes effect beyond its control-message model, so it lands at the next
render quantum, as a connect does.

### 15.2 The engines

| Engine | `disconnect()` with nothing connected | a destination not connected | a destination of another context |
|---|---|---|---|
| Chromium | nothing, no exception | `InvalidAccessError`, "the given destination is not connected." | `InvalidAccessError`, checked first |
| Firefox | nothing, no exception | `InvalidAccessError`, "Trying to disconnect from a node we're not connected to" | no check of its own: never connected, so the same `InvalidAccessError` |
| WebKit | nothing, no exception | `InvalidAccessError`, "The given destination is not connected" | `InvalidAccessError` at connect; at disconnect, not connected |

- **Every engine cuts at once,** with no fade: a node still sounding clicks, so a fade before a disconnect is the
  program's, or the upper tier's.
- **Firefox keeps a disconnected destination alive one round trip to its graph thread** (`RunAfterPendingUpdates`), so
  a source starting on the audio thread can still reference it. This package needs no such wait: its commands land in
  order, and its lifetime walk runs on the audio side, after the disconnect is applied.
- **A source named as a destination** has no input. Chromium's and WebKit's loops over its inputs find none to
  disconnect, so it is `InvalidAccessError`, not `connect`'s `IndexSizeError`.

## 16. How the snapshot crosses (AUD-29, the real-time context)

Measured on 2026-12-03 on the Mac (Apple M4, macOS 26.7.3), kama 0.9.1045 (`9a5ac562`), release builds, natively and on
wasm under node 26.13.0 (a Wasm Worker as the writer), with the load average at 2.4 to 4.7 from kama's own session.
`.scratch/aud29-snapshot/` (`run.sh`; its rows in `results/`).

**The question.** Decision 9's snapshot is what the audio side overwrites every quantum and the program reads in
`update()`, once a frame: the playhead and its output timestamp, each parameter's value (two a node row, 8 KiB at the
default 1,024 rows) and, later, meters. A read must never see half of one quantum's snapshot and half of the next's, and
the audio thread must never wait for it.

**The arms**, a snapshot of N `int64`s, element i of publish s holding `s * 2^20 + i`, so a mixed copy is seen:
- **seq**, a sequence count around one shared copy. The writer makes the count odd with an acq_rel add, stores every
  element with a relaxed atomic store, and makes it even with a release store; the reader loads it with acquire, loads
  every element with a relaxed atomic load into its own copy, reads the count again with an acq_rel add of 0, and tries
  again while it was odd or moved. **kama has no fence**, so the reader's second read is a read-modify-write (Boehm's
  read-don't-modify-write), and **every element must be an atomic access,** since a plain read of data a writer may be
  writing is a data race in C: so the copy cannot be a `memcpy`.
- **triple**, three copies and one index. The writer writes its own copy with plain stores, swaps it into the middle
  marked fresh with an acq_rel swap, and keeps the copy it gets back. The reader, when the middle is fresh, swaps its own
  copy for it, and reads its copy in place with plain loads until the next swap. No copy is written while another
  thread reads it, so nothing races and no access is atomic but the swap.
- **double**, two copies and an index, run to show why it is not an option: the writer writes the copy not published
  and publishes it with a release store, and the reader copies the published one.

**Modes:** alone (each side flat out with the other idle, the reader's publish made on its own thread before each
take); contended (both flat out, the worst case); paced (a publish every 128 frames at 48 kHz, 2.667 ms, and a read
every 16.667 ms, each timed, the clock in each: 24 MHz natively); held (paced, every fourth read held up 6 ms in its
middle, as a program's thread can be).

The writer's cost a publish, ns, natively / on wasm:

| | seq 64 B | triple 64 B | seq 8 KiB | triple 8 KiB | seq 32 KiB | triple 32 KiB |
|---|---|---|---|---|---|---|
| alone | 5 / 7 | 2 / 6 | 278 / 350 | 117 / 255 | 1,073 / 1,749 | 449 / 1,071 |
| paced (the clock in it) | 145 / 215 | 175 / 167 | 441 / 734 | 405 / 599 | 1,258 / 1,765 | 679 / 1,633 |

The reader's take, ns, natively / on wasm (a seq take is its copy; a triple take is one load, and one swap when fresh):

| | seq 64 B | triple 64 B | seq 8 KiB | triple 8 KiB | seq 32 KiB | triple 32 KiB |
|---|---|---|---|---|---|---|
| alone (the clock in it) | 9 / 30 | 8 / 29 | 171 / 549 | 8 / 29 | 613 / 2,044 | 8 / 30 |
| paced | 177 / 340 | 80 / 552 | 710 / 1,721 | 93 / 163 | 1,490 / 2,581 | 74 / 202 |
| paced, the longest | 2,750 / 2,875 | 2,667 / 5,208 | 8,750 / 89,250 | 2,750 / 1,000 | 16,459 / 18,541 | 333 / 2,375 |
| paced, the take and a read of every element | 199 / 387 | 109 / 634 | 942 / 2,089 | 369 / 703 | 2,152 / 3,756 | 900 / 1,827 |

What the reads held (180 a paced run, 45 of them held; reads flat out when contended):

| | seq | triple | double |
|---|---|---|---|
| torn, paced | 0 | 0 | 0 |
| torn, held | 0 (each held read tried again, 45) | 0 | **45 of 45**, every size, both legs |
| torn, contended | 0 | 0 | 120,743 / 1,173 at 64 B; 8,879 / 43,203 at 8 KiB; 528,807 / 84,550 at 32 KiB |
| a contended read's cost | **4,770 / 746 ns at 64 B; 14.8 ms / 119 µs at 8 KiB; 23.4 ms / 511 µs at 32 KiB** | 22 / 55 ns; 174 / 320 ns; 869 / 1,090 ns | |

- **The triple buffer never tore, in any mode, on either leg,** and neither side ever waited: the writer's publish is
  its plain stores and one swap, and the reader's take one load and, when fresh, one swap.
- **The sequence count never tore either, but its reader can starve:** while the writer publishes back to back, a read
  of 8 KiB took 14.8 ms natively, because almost every copy overlapped a publish and was tried again (3.8 billion
  retries in 1 s). Paced, it retried once for each held read, and 899 times over 180 reads at 8 KiB natively, where a
  few reads met a publish in flight and spun on its odd count.
- **The triple buffer costs less on both sides:** the writer's plain stores vectorize where the sequence count's atomic
  stores do not, 117 against 278 ns at 8 KiB natively alone, and the reader copies nothing, 8 against 171 ns. Its
  memory is three snapshots where the sequence count's is two (the shared one and the program's copy): 8 KiB more at
  the default capacity.
- **The double buffer tears whenever a read spans two publishes:** every held read, at every size, on both legs. It is
  not a candidate.
- **A first run's wasm rows tore the triple buffer at 32 KiB,** which its protocol rules out: the probe's thread harness,
  copied from `aud-probe-ring/`, never reset its done flag, so from the second run on `thr_join` returned at once and a
  stale writer kept publishing beside the new one. The tests' own `csrc/thr.c` already resets it and ends the worker;
  with it, nothing tore. The first run's paced native rows were discarded too: macOS's `CLOCK_MONOTONIC` ticks in whole
  microseconds, so the harness now reads `CLOCK_UPTIME_RAW`.

## 17. A native device's output clock (AUD-29, `MiniaudioDevice`)

Measured on 2026-12-04 on the Mac (Apple M4, macOS 26.7.3), the default output at 48 kHz, with the load average at 2.5
to 4.6 from kama's own session. `.scratch/aud29-clock/` (`run.sh`; its rows in `*.out`), a C probe: miniaudio 0.11.25's
device layer on CoreAudio, the device's own rate, a period of 128 with `noFixedSizedCallback`, silence written.

**The question.** Decision 59's device says which frame of its callbacks' stream is heard, and when, on kama's
monotonic clock. miniaudio 0.11.25 discards CoreAudio's `AudioTimeStamp` (`(void)pTimeStamp` in
`ma_on_output__coreaudio`), and so does 0.11.26 (2026-10-31, the latest). A native device can learn the moment in two
ways:
- from its callback's entry: kama's clock read as the callback starts, beside the frames asked so far, plus the
  latency the OS reports;
- from the OS's own output clock. On CoreAudio that is the `AudioTimeStamp`, which a render notify
  (`AudioUnitAddRenderNotify`) on miniaudio's `AudioUnit` (`ma_device.coreaudio.audioUnitPlayback`) reads with no
  change to miniaudio. Its `mHostTime` is `mach_absolute_time`, the clock kama's monotonic clock reads on Apple
  (`CLOCK_UPTIME_RAW`), so it converts by the timebase alone.

**Each callback against one line** (frames on x, nanoseconds on y, least squares), three runs of 20 s, the first second
left out:

| | residual, µs: median | 99.9th | worst | slope against 48 kHz |
|---|---|---|---|---|
| the callback's entry against the frames asked | 3.0 to 3.9 | 30 to 61 | 195 to 541 | +2.2 to +4.0 ppm |
| `mHostTime` against `mSampleTime` | 0.3 to 0.9 | 1.2 to 2.8 | 1.2 to 2.8 | +1.1 to +4.0 ppm |

- **The OS's clock is far tighter at the worst:** 1.2 to 2.8 µs from its line where the callback's entry is 195 to
  541 µs, and 0.3 to 0.9 against 3.0 to 3.9 at the median. The pages differ the same way: Chrome's
  `getOutputTimestamp()` 1.4 µs at the median, Firefox's 1.4 ms (§ 7.2). Smoothing the entries (a delay-locked loop, as
  JACK does) would take most of their jitter out, but not a step (below).
- **`mHostTime` led the callback's entry by 3,676 µs at the median**, 176 frames: the buffer (128) and the safety offset
  (48). So it is the moment the buffer reaches the device. Apple's model hears it after the device's latency (60
  frames) and the stream's (183) more, 243 frames, 5.06 ms; the callback's entry plus all four, 419 frames, 8.73 ms,
  lands within 9 µs of it at the median. Neither moment is checked against what a microphone hears: that waits for the
  owner's hardware (decision 18).
- **The frames asked and the sample time agreed at every callback** with `noFixedSizedCallback`: one AudioUnit render,
  one callback, of the same frames.
- **One overload in the first run,** which its count of jumps did not cover (it began after the first second), and
  none in the next two.

**A stall of 6 ms in every thousandth callback** (2.25 periods spun in the callback, 10 s): CoreAudio's overload listener
(`kAudioDeviceProcessorOverload`) fired 3 times, and at the same 3 callbacks the sample time jumped past the frames
rendered, by 296, 300 and 292 frames (888 in all). `mHostTime` against `mSampleTime` stayed on its line within 0.15 µs.
So:
- **the OS's clock counts an underrun's frames,** the sample time's jump, where the overload listener gives only the
  event;
- **the callback's entry counts nothing:** after each stall the frames asked fall behind the device's timeline by the
  frames missed, a real step that a smoothing filter cannot tell from jitter.

**The other platforms, from their documentation** *(unchecked; the Windows box and a Linux machine measure them)*:
- **WASAPI:** `IAudioClock::GetPosition` answers the stream's position and the performance counter's time at it (the
  clock kama reads on Windows), from any thread, through `GetService` on miniaudio's `pAudioClientPlayback`. No
  underrun count in shared mode, but the position passing the frames written is one.
- **Linux:** miniaudio 0.11.25 and 0.11.26 have no PipeWire backend; a PipeWire system is reached through PulseAudio's
  or ALSA's. PulseAudio's `pa_stream_get_timing_info` and its underflow callback, and ALSA's `snd_pcm_status` (a
  timestamp on `CLOCK_MONOTONIC` when asked for, its delay, and its xrun state), give the moment and the misses.

**Measured again through the built device** (2026-12-04, `MiniaudioDevice` on miniaudio 0.11.26, the package gate's
real-output leg, debug and release, four runs, under the kama session's load):
- **the median latency from a callback's entry to its first frame heard** (21 readings): 8.73 to 8.74 ms, 0.5 to 12.6 µs
  from the open's 419 frames, as above;
- **frames heard over half a second:** 0 to 7 µs from their rate;
- **three callbacks stalled for 6 ms each:** 3 overloads, and the sample time jumping 876 to 888 frames in all;
- **a stop of 200 ms and a start:** no jump in the sample time. CoreAudio's count does not move on while the device is
  stopped, so a device reading it needs no new run at a start.

**What the peers do** (read on 2026-12-04 in each one's source at the commit or tag named, or its official documentation,
when the owner asked whether the OS's clock is what other engines use). The question is where each learns the moment a
frame is heard:
- **(A)** the host's clock read as the callback runs, plus a latency read once;
- **(B)** the OS's own output clock;
- **none:** a count of samples rendered, never mapped to a moment.

| | platform | | where |
|---|---|---|---|
| Chromium (`b402b1e`) | macOS | B | `media/audio/apple/audio_auhal.cc`, `AUHALStream::GetPlayoutTime`: `mHostTime`, then `+ hardware_latency_`, read once at the open from the unit's, the device's and the stream's latency (`CoreAudioUtilMac::GetHardwareLatency`) |
| Chromium | Windows | B | `audio_low_latency_output_win.cc`, `RenderAudioFromSource`: `IAudioClock::GetPosition(&device_position, &qpc_position)` |
| Chromium | Linux | `Now()` with a delay the OS answers each fill | PulseAudio's `pa_stream_get_latency`, ALSA's `snd_pcm_delay` |
| cubeb-coreaudio-rs (`3f9015c`), Firefox's | macOS | B | `src/backend/mod.rs`, `compute_output_latency`: `mHostTime` less now, plus the device's and the stream's latency |
| cubeb (`0f20bf7`) | Windows | B, its position only | `cubeb_wasapi.cpp`, `current_stream_delay`: `GetPosition(&pos, NULL)`, the QPC time dropped |
| Firefox's page (`e3e659a`) | all | A | `AudioContext::GetOutputTimestamp`: `performance.now()` less a latency cached once |
| PortAudio (`4587471`) | macOS | B | `pa_mac_core.c`, `AudioIOProc`: `outputBufferDacTime` from `mHostTime` plus an offset that property listeners refresh |
| PortAudio | WASAPI | A | the clock at the callback plus the buffer's padding (`GetCurrentPadding`); no `IAudioClock` |
| PortAudio | ALSA | B | `snd_pcm_status_get_htstamp` and `_get_delay` |
| JUCE (`654bdbc`) | macOS, iOS | B, no latency added | `juce_CoreAudio_mac.cpp`: `hostTimeNs` from the IOProc's `mHostTime`; none on WASAPI or ALSA |
| cpal 0.18.2 | macOS, Windows, ALSA, AAudio | B | `mHostTime` plus the buffer, the device's latency and the safety offset; `IAudioClock::GetPosition` with its QPC time plus `GetStreamLatency`; ALSA's htstamp; AAudio's timestamp |
| AVAudioEngine, AAudio | Apple, Android | B, in the OS's own API | the render block's "HAL time the audio data renders" and `presentationLatency`; `AAudioStream_getTimestamp` |
| Godot 4.4 | all | A | `AudioDriver::update_mix_time` reads `get_ticks_usec()` at each mix. The CoreAudio driver never reads the `AudioTimeStamp` it is handed, and its latency there is 0 |
| Unity 6, FMOD 2.03, miniaudio 0.11.26, RtAudio, SDL 3 | all | none | `dspTime` "based on the actual number of samples the audio system processes"; `getDSPClock` in samples; no timestamp in miniaudio's or SDL's callback |
| Bevy 0.20.1 | all | none | rodio 0.22.2 drops cpal's timestamp (`build_output_stream(… move \|data, _\| …)`) |
| Unreal 5 | all | none, from its documentation | its audio render thread's clock; its source was not read. Wwise: not verified |

So the libraries whose work is to say when a frame is heard read the OS's clock, and among the game engines only Godot
maps its clock to a moment at all, by (A). Decision 60 took (B).

### 17.1 The callback's entry on miniaudio's read/write loop (2026-12-05, decision 65)

**What was found.** The Windows box ran this package's gate on kyoten's pin, 0.9.1068, at its sixty-second session's
readying. Its real-output case failed about one run in three: 24,480 frames at 48 kHz were heard 518.8 ms apart where
510 were due, against the case's ±1 ms bound. In ten runs by hand, three failed, each about one device period (480
frames, 10 ms) off, and seven passed within 0.8 ms. Off CoreAudio, the device's clock was decision 60's stopgap (A): a
callback's entry plus the latency read at the open, miniaudio's period times its periods.

**Why.** On WASAPI, ALSA and PulseAudio, and on its null device, miniaudio runs one blocking read/write loop. It calls
the data callback, then `ma_device_write__<backend>` blocks until the OS's buffer has room (on WASAPI, `GetBuffer` fails
with `AUDCLNT_E_BUFFER_TOO_LARGE` and the loop waits on the event). So it writes while there is room and waits once the
buffer is full. A callback is entered right after the previous write returns:
- **within a burst,** at once, though its frames are a callback later;
- **after the wait,** when the OS has taken a period, late by whatever the scheduler added.

So the entry runs early against the frames by up to the buffer's free room, and late by the wake-up's delay. A
fixed latency added to it misses by up to a period, which on WASAPI is 10 ms.

**Measured on the Mac** (`.scratch/aud40-entry/`, the null device, which runs the same loop, at 48 kHz with callbacks of
128 frames; the load average 6 to 100 from kama's own iOS test matrix):
- **its callbacks come in bursts of four to six,** each entered about a callback (2,665 µs) earlier than the last
  against the frame grid, then one 10 to 12 ms later. So the entry is a sawtooth about 12 ms wide;
- **a burst's last callback,** entered with the buffer full, sat at its lowest phase, which over 400 callbacks varied by
  2.6 ms. That is the alignment of the 128-frame callbacks with the backend's own period;
- **under the stopgap, in 20 trials,** frames heard over half a second were −1.8 to +2.3 ms from their rate, and 6 missed
  the case's ±1 ms;
- **placed by their frames** (below), the same 20 trials were −15 to +366 µs from it.

**The rule decision 65 took:** a callback is placed by its frames.
- **Its phase** is its entry less its first frame's place on the frame grid.
- **The earliest phase** over the last quarter of a second, four blocks of 62.5 ms, places every callback: heard at its
  place on the grid, plus that phase, plus the open's latency. The burst's last callback, entered with the buffer full,
  is the earliest, and the open's latency is that buffer. This assumes the reported buffer only for that one callback, as
  the stopgap assumed it for every callback.
- **What breaks a run:**
  - a run that ran dry, or a device drifting from kama's clock, moves the earliest phase, and is followed within the
    window;
  - a device's start begins a new run, as a stamped callback does.

**What was tried first and dropped:** a gap rule, restarting the run when a callback came later than the open's buffer
and the last callback's frames could have filled. The null device reports a buffer of 384 frames (8 ms), but its timer
waits 10 to 13 ms between bursts. So every burst restarted the run, and the trials were still ±2.3 ms off. A rule that
trusts the reported buffer to find a gap is wrong wherever the report is, so the window took its place.

JACK smooths a callback's clock with a delay-locked loop. A loop of that kind follows the sawtooth's mean, which moves
with the load. The earliest phase follows the moment the buffer is full, which the scheduler can only delay.

## 18. The web's device: what a page gives, and to which thread (AUD-29, step 2)

Measured on 2026-12-05 on the Mac (Apple M4, macOS 26.7.3) on the pin, kama 0.9.1056, with emsdk 7.0.0 and the pinned
Firefox 160 and Chrome for Testing 157, headless.
- **The runs.** Each ran under `kama run --target WASM --headless`. Its server isolates a build whose memory is shared,
  and a headless run lets sound start with no gesture.
- **The probe.** `.scratch/aud2-web/` (`run.sh`; its rows in `results/`) runs one Wasm Audio Worklet node writing
  silence. Once a tick, for 240 ticks at up to 60 Hz, the program's thread reads the page's `getOutputTimestamp()`,
  `outputLatency`, `baseLatency` and `playbackStats`, and kama's clock.
- **Two builds, each debug and release.** In one, `main` runs on the page (no pthreads). In `spawn/`, the program
  spawns, so it is built threaded and `main` runs in a worker (`PROXY_TO_PTHREAD`). Debug and release answered alike.

**The gate can run a web device.** Each browser ran both builds, debug and release:
- the page was cross-origin isolated;
- the context ran with no gesture;
- the worklet was called 375 times a second for 128 frames at 48 kHz;
- `kama run` returned the program's exit status.

**The whole tests program cannot run on a page as it stands.** In Firefox it printed its first case and hung until the
probe's 400 s bound. `tests/csrc/thr.c`'s `thr_join` spins on the page's thread for a Wasm Worker, and a browser starts
the worker only once that thread is idle. Under node the worker starts on its own.

**The worklet has no clock of kama's.**
- Neither browser's `AudioWorkletGlobalScope` has `performance.now()`
  ([WebAudio/web-audio-api#2527](https://github.com/WebAudio/web-audio-api/issues/2527)).
- So emscripten's `emscripten_get_now` there is `Date.now` (its `src/lib/libcore.js`), a wall clock in whole
  milliseconds. Its last reading was 0.7 to 5.1 ms behind kama's clock in the worker build, of which up to 2.7 ms is
  the reading's own age.
- The worklet's `currentFrame` is read from the process callback through `EM_ASM`. It was 0 at the first callback in
  every run.

**kama's clock on the program's thread, against the page's** (in milliseconds; the median, and the extremes where they
matter):

| `main` runs | kama's `monotonicNow` is | the page's `performance.now()` less it | its `timeOrigin + performance.now()` less it | the page's `emscripten_get_now()` less it |
|---|---|---|---|---|
| on the page (no pthreads) | `performance.now()` | 0 (−0.06 to 0.13) | the `timeOrigin`, about 1.8 × 10¹² | 0 to 0.01 (to 0.2) |
| in a worker (pthreads) | `timeOrigin + performance.now()` | minus the `timeOrigin` | 0.01 to 0.02 (−0.43 to 0.89) | 0.01 to 0.03 (−0.43 to 0.89) |

So emscripten's `emscripten_get_now` is one clock on the page and in its workers. With `AUDIO_WORKLET` it checks for
`performance.now()` when the program starts, and with pthreads it adds the `timeOrigin`. The page's own
`emscripten_get_now()`, read with the timestamp, puts its `performanceTime` on kama's clock in either build:
`(getNow − (performance.now() − performanceTime)) × 10⁶` nanoseconds. The extremes in the worker's row come from the
proxied call's own spread.

**The page's timestamp:**

| | Firefox 160 | Chrome 157 |
|---|---|---|
| `outputLatency` | 11.375 ms, constant | 16 ms, constant |
| `baseLatency` | 0 | 5.33 ms |
| the timestamp's age (`performance.now()` less `performanceTime`) | 11.375 ms at every read | 0.02 to 5.4 ms, 2.6 to 3.1 at the median |
| the worklet's latest `currentFrame` less `contextTime` × rate | 418 frames (8.7 ms) at the median, 930 at the worst | 930 frames (19.4 ms) at the median, 1,187 at the worst |
| `playbackStats` | none | `underrunEvents` 0, `totalDuration` 3.99 s, `averageLatency` 18.0 ms |

Firefox's `performanceTime` is the read's own moment less its output latency, as § 17's table has it (`performance.now()`
less a latency cached once). Chrome's moves with each quantum.

**What a read costs the program's thread.** One read takes `getOutputTimestamp()`, three latencies, `playbackStats` and
the state, and writes them to wasm memory:
- **on the page:** 0 to 20 µs at the median, 130 to 415 µs at the worst;
- **from a worker,** through emscripten's synchronous proxy (`__proxy: 'sync'`): 60 to 80 µs at the median, 425 µs to
  1.8 ms at the worst, on an idle page.

A proxied call waits for the page's thread, so a long task there holds the worker's `update()` for as long as it runs.
The probe put no load on the page.

### 18.1 What the peers do (read on 2026-12-05)

The owner asked "what do others do?" of both questions the step raised. Each answer below was read from the projects'
own sources, and line numbers drift.

**Where a worker's game loop learns the output's timing.** An `AudioContext` lives only on the page's thread. Exposing
one in workers is [WebAudio/web-audio-api#2423](https://github.com/WebAudio/web-audio-api/issues/2423), still open: an
editor planned to take it up in 2026-07, and an outline was posted on 2026-10-27.

| system | where the context is | how its timing reaches the logic's thread | how often |
|---|---|---|---|
| Godot 4's web build (`platform/web/js/libs/library_godot_audio.js`) | the page's thread | the page reads `baseLatency` and `outputLatency` on a `setInterval` and calls into wasm, which stores them; control calls and a sample's position on demand are `__proxy: 'sync'` | every 1 s |
| cpal (`src/host/audioworklet.rs`), Bevy's through rodio | the page's thread | "outputLatency … is only readable on the main thread, so poll it here and publish it to the worklet via the shared atomic"; the worklet stores its own `currentTime` in an `AtomicU64`; setup through `emscripten_proxy_sync` | latency every 500 ms, the time every quantum |
| emscripten's OpenAL (`src/lib/libopenal.js`) | the page's thread | 93 functions `__proxy: 'sync'`, among them `alGetSourcef`'s `AL_SEC_OFFSET` from `currentTime` | every call |
| SDL 3 (`SDL_emscriptenaudio.c`) | the page's thread | `MAIN_THREAD_EM_ASM` for setup and the rate; it reads no timing | once |
| emscripten's Web Audio (`src/lib/libwebaudio.js`) | the thread that made it | no timing getter and no proxying; its docs offer `AudioParam`s, lock-free atomics and posted functions | none |
| Construct 3's worker mode | the page side | async `postMessage`, in its lead developer's words "a very complicated (and, as it turned out, bug-prone) postMessage co-ordination system … posting messages adds to latency" (#2423) | not public |
| Unity 6's web build | the browser, "a custom back end … based on the Web Audio API" | not verified: its `Audio.js` is not public | not verified |

So the page's thread owns the context, and a value the logic's thread reads per frame is written into shared memory by
the page (Godot, cpal) or by the worklet (cpal's time). Synchronous proxying is used for setup, control and occasional
on-demand reads, and no peer was found reading timing through it every frame. The pattern its own author calls bug-prone
is Construct's message bridge.

Two of the peers' findings bear on the device:
- **`performance.now()` in the worklet** ([#2413](https://github.com/WebAudio/web-audio-api/issues/2413), closed on
  2026-11-04) ships in Firefox 163 without `timeOrigin`. Emscripten's worklet clock then returns NaN in a pthreads build
  ([#2715](https://github.com/WebAudio/web-audio-api/issues/2715), open). The pinned Firefox 160 predates it, so the
  device's audio-thread code must not read kama's clock, and it never needs to.
- **`playbackStats` updates "only once per second"** (the spec's text), so a read once a frame loses nothing.

**How real-time Web Audio is tested.**

| project | in a browser | its runner, and how sound may start | offline or real time |
|---|---|---|---|
| emscripten (`test/test_browser.py`, `test_audio_worklet*`) | small dedicated programs, one a page | `btest_exit`, the status an HTTP hit; Chrome `--autoplay-policy=no-user-gesture-required`, Firefox `media.autoplay.default` 0. Its Firefox job marks the machine soundless, so they only compile: "Audio tests are flaky under firefox headless in CI" (#24205, open) | the page's thread never blocks: it polls with `emscripten_set_timeout_loop`, then `emscripten_force_exit(0)`. Its Wasm Worker tests run under node |
| WPT `webaudio/` | one page a test file | `wpt run`, headed under xvfb, a dummy pulseaudio sink, the same autoplay switches | of 315 files, by a grep: 59 % `OfflineAudioContext` only, 24 % `AudioContext` only, 4 % both |
| Tone.js | the whole suite (145 files) | `@web/test-runner`, headless Chrome, `retries: 2` | 70 of 145 files render offline |
| standardized-audio-context | split by kind: unit on Firefox, integration on Chrome and on node, memory on Chromium | vitest in browser mode, `--mute-audio`, a button clicked to resume | each `AudioWorkletNode` case against both contexts; skipped under node |
| web-audio-api-rs, node-web-audio-api | none | `cargo test`, the "none" sink: "Our CI runner has no sound card enabled" | — |
| cpal, Godot | the web build is never run | built only | — |

So a narrow real-time leg is the norm: each case that needs a running context in a program or page of its own, never
blocking the page's thread, and everything else where it is cheap and deterministic. Tone.js runs everything in a
browser because a JS library has no other runtime, the position `@kama/gpu` is in. No peer moves its suite into a
worker to get it onto a page, and none guards against a skipped case: emscripten's audio tests quietly become
compile-only on a machine with no sound.

### 18.2 The worklet thread's stack: what fills it, and when it may go (measured and read on 2026-12-06)

Measured on the Mac (Apple M4, macOS 26.7.3) on kama 0.9.1073 with emsdk 7.0.0, in `.scratch/aud29-stack/`.

**What emscripten puts on it every quantum** (its `src/audio_worklet.js`, 7.0.0): before it calls the program's
callback, the processor `stackAlloc`s each input's and output's `AudioSampleFrame` and every channel's frames (`channels
× quantum × 4` bytes), copies the inputs in, calls the callback, copies the outputs back, and `stackRestore`s. So a node
with no input and one output of 2 channels at 128 frames takes 1 KiB of frames, and 32 channels at 512 take 64 KiB. Its
own check of the size runs only under `ASSERTIONS`.

**What the engine's render takes on it.** The probe paints the stack below its own frame, renders one quantum through
an `AudioContext` over a planar `ManualDevice`, as the worklet hands its frames, and reads the deepest byte written; the
most over 400 quanta. Its graph: a looping stereo buffer source at a playback rate of 1.25, through a gain with a ramp
and a target, and a constant source, into the destination. "Convert" is the same graph with the device keeping 44.1 kHz
under a 48 kHz context, so the converter runs too. A calibration call writing 8,192 bytes of its own stack read as 7,936
to 7,967, so each figure below is about 250 bytes short.

| leg | plain | convert |
|---|---|---|
| wasm, debug | 3,024 B | 2,928 B |
| wasm, release | 200 B | 200 B |
| native, debug | 4,323 B | 4,083 B |
| native, release | 1,183 B | 1,215 B |

On wasm only what LLVM cannot keep in locals goes on this stack, so a release render barely touches it. A program's own
processors (decision 11) and later nodes (a convolver's FFT, HRTF) add their own.

**When it may go.** A close cannot wait for the audio thread: `AudioContext.close()` resolves later, and until then the
browser may still call the processor, which writes to the stack before the program's callback runs. emscripten's
`emscripten_destroy_audio_context` only suspends. The peers:
- **miniaudio 0.11.26** (`miniaudio.h`, its Web Audio backend with `MA_ENABLE_AUDIO_WORKLETS`) draws a 128 KiB stack
  (`MA_AUDIO_WORKLETS_THREAD_STACK_SIZE`) and never frees it: "Web Audio teardown does not wait for all stack users to
  stop. Retain this allocation after handing it to Emscripten, including when initialization fails." Its uninit
  disconnects the node and destroys the context, with no guard on its callback;
- **cpal** (`src/host/audioworklet.rs`, read on 2026-12-06 at its default branch) hands the user's callback to the
  worklet as a leaked box, never freed, with no flag; its stream's drop calls `close()` without awaiting it and never
  disconnects the node. The worklet instance's stack is wasm-bindgen's, and nothing in cpal frees it.

Decisions 66 and 68 follow from this.

**A context closed while its worklet starts** (measured the same day, building the device, Firefox 160 and Chrome for
Testing 157, headless, debug builds, each step timed on the page with `performance.now()`):
- emscripten's start is three steps, each calling back on the page: `addModule` resolves, and emscripten posts the boot
  to the worklet and calls back (`started`); the program asks for the processor, whose registration the worklet
  answers (`created`); then the node. The worklet runs the boot when it reads that message, writing its thread's TLS
  and stack into the block, so `started` alone does not say the boot is done; `created` does, since a port's messages
  come in order;
- **Chrome** refuses the start of a context closed meanwhile: `started` comes back failed within 0.1 ms of the close;
- **Firefox** runs it: the page's close resolves first, then `started` succeeds 15 to 40 ms later, and the worklet
  answers the processor 2 to 7 ms after that, having booted on the stack. Freeing the block once the close resolved
  would have let that boot write into memory given back. And asking for the processor after emscripten's table had
  forgotten the context threw inside emscripten's `addModule` handler, which called back a second time, failed, and
  the run went no further.

So the device keeps the context registered until its start has ended, asks for the processor after a close too, and is
`Closed`, its block free to go, only once the close has resolved and the start has ended (SPEC.md
§ `audio::WebAudioDevice`).

### 18.3 `main` in a worker: the worklet's thread record, and what sits below its stack (measured on 2026-12-06)

Measured on the Mac (Apple M4, macOS 26.7.3) on kama 0.9.1073 with emsdk 7.0.0, in the pinned Firefox 160 and Chrome for
Testing 157, headless, building step 2.2: the tests program built with `--define MAIN_IN_WORKER`, which spawns, so kama
builds it with `-pthread -sPROXY_TO_PTHREAD` and its `main` runs in a worker.

**In a build with pthreads, the worklet's stack can never be given back.** emscripten's
`emscripten_start_wasm_audio_worklet_thread_async` (`system/lib/wasm_worker/audio_worklet.c`) calls
`_emscripten_init_pthread` (`library_wasm_worker.c`) on the stack it is handed. That puts a `struct pthread` and its TSD
slots at the stack's low end and links the record into musl's thread list after the calling thread's:

```c
new->next = self->next;
new->prev = self;
new->next->prev = new;
new->prev->next = new;
```

musl unlinks a record only when its thread exits, or when `pthread_create` fails (`pthread_create.c`). A worklet does
neither, and `emscripten_destroy_audio_context` only suspends. So the record stays in the list after the context has
closed, for the program's life:
- **what the device saw:** the web device gave its block back once the page's close had resolved (decision 66). The next
  worklet's start then wrote `new->next->prev = new` into the record in the freed block. The case that poisons a block
  given back saw 4 bytes written there after a later device's worklet started, in both browsers, and never with `main`
  on the page. Before the case was written, an `AudioContext` made over a later device read its `before` field as
  812,752, an address beside the blocks, where the device's frames are counted;
- **reuse does not help:** a second worklet started on the same block writes a fresh record over the linked one and
  links it again, after the calling thread's, which is the record itself when it was the last linked, so the list loops;
- **the peers:** emscripten's own tests and examples start the worklet on `uint8_t wasmAudioWorkletStack[4096]`, a static
  array, as `test/webaudio/audioworklet.c` does; miniaudio keeps its stack forever (§ 18.2).

So decision 69: in a build with pthreads, the device keeps its block for good.

**What sits below the stack the render gets** (the stack left below the seam's first callback, read with
`emscripten_stack_get_current()` less `emscripten_stack_get_end()`, for 2 channels of 128 frames and a reserve of 65,536
bytes, the block sized as decision 68 first had it):

| build | `main` on the page | `main` in a worker (pthreads) |
|---|---|---|
| debug | 65,392 | 64,736 |
| release | 65,488 | 64,832 |

- **On every build**, `_emscripten_wasm_worker_initialize` (`wasm_worker_initialize.S`) puts the worker's TLS at the low
  end, `(__tls_size + 15) & -16` bytes, and the seam's own `process` callback takes a frame of its own: 48 bytes in a
  release build, 144 in a debug one.
- **With pthreads**, the thread record and its TSD slots take 656 bytes more.

Decision 68's sizing left these to the reserve. The open now adds the TLS (`__builtin_wasm_tls_size()`), 1 KiB for the
thread record in a build with pthreads, and 256 bytes for the callback's frame, and a case holds the stack left at the
first callback to the whole reserve.

**A standalone C repro confirmed it outside the package** (2026-12-06, emsdk 7.0.0, the pinned Chrome for Testing
157 and Firefox 160, headless, `-O0` and `-O2`; the programs are kept outside the repository with the request):
- **an Audio Worklet and a plain Wasm Worker alike:** a worklet started on a heap stack whose context's `close()` had
  resolved, or a Wasm Worker terminated after its work, and the stack then refilled as the allocator's next user
  would. Without `-pthread`, the next start changed none of its bytes. With `-pthread`, the next start wrote 4 bytes,
  the old record's `prev` at offset 8, holding the new record's address;
- **the list is walked, not only written:** musl's `pthread_key_delete` zeroes the key's slot in every record on the
  list, following each `next`. With the old stack refilled, it followed the old record into the pattern and trapped
  (`memory access out of bounds` in Chrome, `index out of bounds` in Firefox). With the stack kept untouched, as
  decision 69 keeps it, it returned in both, so the kept record is harmless to the list's walks;
- **emscripten's start calls its callback twice when the callback throws:** it calls the success callback inside the
  start's promise, whose `catch` calls the same callback again with `success` false. Our callback does not throw.

**Upstream** (decision 69): emscripten's `main` had not changed this as of 2026-12-06, and its tracker held no report
of it. A request, kept outside the repository with the repro, is the owner's to file: remove a Wasm Worker's or a
worklet's record when it is terminated or its context closed, or document that in a `-pthread` build the stack must
outlive the program.

**Firefox loses a page's first audio stream, once in a few hundred runs** (seen on 2026-12-06 and 2026-12-07, Firefox
160 on the Mac, macOS 26.7.3, the pin; never in Chrome for Testing).

**What it looked like:**
- **The symptom:** in the web device's cases, every case that needs sound fails, from the sizing case on. A later
  device's worklet never calls back, every device reads `Stopped` after its start (the page's `suspended`), and an
  `AudioContext`'s `currentTime` stays 0 for 8 s.
- **The count:** seen twice on 2026-12-06 in about 48 runs with `main` in a worker, inside the gate or the mutation
  pass. The gate's log of the second is `.scratch/aud29/ffstall-2026-12-06.log`.
- **None in 262 runs on 2026-12-07** of the gate's own worker leg (`.scratch/aud29/ffstall_loop.sh`, debug and release
  in turn):
  - 20 alone;
  - 100 beside kyoten's whole gate (a mean load of 5.6 on 10 cores);
  - 36 with every core held busy (loads of 35 to 67);
  - 40 beside two headless Chrome for Testing pages playing and spinning, as step 2.1's leftovers did on 2026-12-06;
  - 2 × 32 with two runs at once, from two trees;
  - the 2 of the gate.
- **Then the gate, armed that day (below), caught it on its first run:** Firefox, debug, `main` in a worker, 12:17.
  Its evidence is kept in `.scratch/aud29/ffstall-2026-12-07/`.

**What the evidence showed.** Firefox plays a page's sound through an AudioIPC server in its main process, and the
page's graph runs on a fallback clock until the stream's first callback arrives:
- **The page's graph log** (MOZ_LOG `MediaTrackGraph`): the page's first `AudioCallbackDriver` was made and "started",
  and its fallback clock never stopped. There was no "Switching to new driver", no "Fallback driver has stopped", and no
  `State:` line for the stream. A healthy run logs those within milliseconds of the start, and all 260 healthy runs'
  logs of the day hold them. No other `AudioCallbackDriver` was ever made in the page.
- **coreaudiod's log** (the unified log): Firefox's main process selected the built-in speaker and started the page's
  stream at 12:17:30.833 (`_StartIO succeeded`). 36 ms later another thread of the same process set its play state to
  `Stopped`, and the stream's I/O context stopped. The thread that started it is Firefox's `AudioIPC Server RPC`; the one
  that stopped it was gone by the time of the sample.
- **The samples, taken while the later cases waited:**
  - in the page's process: the graph's threads blocked on condition variables (`MediaTrackGrph`, the fallback clock,
    on a timed wait; `GraphRunner` idle between iterations), and AudioIPC's client threads idle;
  - in the main process: the AudioIPC server's threads idle, and no CoreAudio I/O thread at all.

  Nothing spun.

So the server started the page's first stream and stopped it, and the page heard neither a callback nor a state change.
Its graph stayed on the fallback clock for good, and a context's `resume()` waits for the audio driver.

**Why every later context waited:** `MediaTrackGraphImpl::GetInstance` (`dom/media/MediaTrackGraph.cpp`,
mozilla-central, read on 2026-12-07) keeps one graph per window, sample rate and output device. A page's contexts at one
rate share it, and so share that one stream: no later context in the page could run. A graph is retired only once the
page holds no track on it (`RemoveTrack`). Its worklets run on the graph's rendering thread
(`AudioWorkletImpl::SendControlMessage`, `WorkletNodeEngine::ProcessBlocksOnPorts`).

**It is not the sizing case:**
- The first three cases need no sound, so the sizing case is only the first to notice. 2026-12-06's log agrees: cases 1
  to 3 passed, and every case that needs sound failed.
- The two devices closed while their worklets started, and the late boots (§ 18.2), were a coincidence of order.
- It is not the package's code: the seam's `process` waits on nothing, and the stream was lost below the page.

**Not reproduced from plain JS.** A fresh headless Firefox for each run, its page making its first streams as the cases
do, ran 150 of 150 (`.scratch/aud29-ffstall/js/first.html`, `first_loop.sh`). So there is no minimal repro yet. The
page doing the sizing case's steps ran 240 iterations in a few browsers, alone and with every core busy.

**How it is handled** (the owner, 2026-12-07):
- **The gate names it and stays red** ("Name it, stay red"). A browser-leg run that fails keeps its evidence in
  `tests/out/evidence/` ("Record + arm gate"): what `tools/stall-watch.sh` took at its first failed case, and Firefox's
  graph log. A failed Firefox run whose graph log shows a driver started and its fallback never stopped is named
  Firefox's own fault (`tools/firefox-stall.sh`), and still fails.
- **A report to Mozilla is drafted outside the repository**, the owner's to file once it has a repro.
- **A player could meet it too:** a page whose first stream Firefox lost plays nothing for its life, and the device just
  reads `Stopped`. AUD-41 measures whether making the page's contexts anew recovers it ("Roadmap row: measure").


### 18.4 The page route: the way back, a buffer's copy, and the instance's build (measured on 2026-12-08)

Measured on the Mac (Apple M4, macOS 26.7.3) with emsdk 7.0.0 and the pinned Firefox 160 and Chrome for Testing 157,
headless, on a page that is not isolated (`crossOriginIsolated` false, `SharedArrayBuffer` undefined), for decisions 71
to 75.

**The way back's cadence** (`.scratch/aud-page/cost/`, `run.sh`; its rows in `results/`). A stand-in for the far side,
in C, built `ENVIRONMENT=worklet` and `SINGLE_FILE`: the package's snapshot shape (a 56-byte header and a 16-byte row
for each of 1,024 slots, decision 55), 8 rows changed each quantum, an event of 24 bytes every 40 quanta. The program's
frame is a 60 Hz timer on the page that flushes 72 bytes, transferred, and reads the newest snapshot; a busy page spends
12 ms and 20,000 allocations of each frame. Each mode ran 5 s idle and 5 s busy. The age is the frames the page's
context has rendered past the quantum the newest snapshot was taken at, in quanta.

| the far side posts | the age, Chrome (median, p99): idle, busy | Firefox: idle, busy | bytes a second | Chrome's underruns |
|---|---|---|---|---|
| every quantum, every row | 1, 2; 5, 7 | 1, 4; 1, 17 | 6.2 MB | 0 |
| every quantum, every row, in buffers the page hands back | 1, 2; 5, 7 | 1, 32; 1, 3 | 6.2 MB | 0 |
| every quantum, the rows that changed | 1, 1; 5, 7 | 1, 13; 1, 5 | 84 KB | 0 |
| once a flush, on request | 6, 8; 6, 14 | 6, 18; 2, 8 | about 1 MB | 0 |

- **What a post costs the audio thread** (2,000 in one handler, timed by `Date.now`): every row 6 µs in Chrome and 8 µs
  in Firefox, transferred, 17.5 and 16.5 µs structured-cloned; the rows that changed 2.5 and 3.5 µs. A quantum is
  2,667 µs at 48 kHz.
- **The page's side:** 1 to 2.4 ms a second in Chrome's handler at 375 posts a second, under 1 ms in Firefox.
- **Handing buffers back** made the worklet allocate 9 to 68 new ones in 5 s, against about 1,880.
- **Headless Chrome held `requestAnimationFrame` near 15 Hz** once a node posted, where Firefox kept 60, so the
  probe's frame is a timer. A player's visible page is not headless; not chased further.

**A buffer's copy into the far side** (the same probe): a transferred `ArrayBuffer` copied into the instance's heap in
`port.onmessage`, which runs on the audio thread between quanta, the heap grown from 16 MB as needed.

| copied | Chrome | Firefox |
|---|---|---|
| 1 MB | 0 ms | 1 ms |
| 10 MB | 2 to 4 ms, no underrun | 1 to 4 ms |
| 100 MB | 9 to 35 ms, 5 underruns in one run | 29 to 34 ms |
| 200 MB | 23 to 40 ms, 3 to 7 underruns | 22 to 84 ms |

A copy into freshly grown memory is the slow one (0.35 ms a MB); into memory already grown, about 0.1. Firefox counts
no underruns.

**The instance's build and its serving** (`.scratch/aud-page/serve/`, `run.sh`). A library standing in for the
package (`pagelib`): `@linkName` entry points, its own `EXPORTED_FUNCTIONS` and page JS. A program with `select.TARGET`s
`WEB_PAGE` (its assets the instance's folder), `WEB_SHARED`, and `WEB_WORKLET` (`ENVIRONMENT` `worklet`,
`SINGLE_FILE`, `MODULARIZE`, `EXPORT_ES6`, `EXPORT_NAME`, `INVOKE_RUN` 0, and once more with `WASM_ASYNC_COMPILATION`
0). The instance is built first; then `kama run --target WEB_PAGE --headless` in each browser, debug and release: the
page reads the instance from its build's files, appends the processor's source, loads the result by `addModule` from a
Blob URL, makes a node, and posts one flush of 64 bytes whose sum the far side answers.

- **All eight runs passed,** unisolated: the far side answered 2080, its instance ready 1 to 11 ms after its processor
  was made, no quantum before it. It is 11 KB at release and 317 KB in debug.
- **The entry points were reachable by their fixed names alone** (`_pagelib_far_version`, `_pagelib_far_sum`), from
  the package's own list, which unions with kama's and the program's. The shared build linked with it too.
- **Three faults on the way, each a rule now:**
  - **a dependency's `EXPORTED_FUNCTIONS` stops the consumer's `main`.** emcc exports `_main` by default only while no
    list is given, and kama adds none to the union: the build warns (`-Wunused-main`), succeeds, and the program never
    starts. So the package's list names `_main`. KAUD-17, with its repro;
  - **the instance must be read as bytes.** emsdk 7's `SINGLE_FILE` embeds the wasm as a raw byte string, NULs
    included, and emscripten's UTF-8 reader stops at the first: the module arrived cut mid-string;
  - **the instance carries none of the program's page code.** emscripten's HTML5 library, which `std::app` brings,
    runs `var specialHTMLTargets = [0, document, window]` as it loads, and the worklet has no `document`. The program
    keeps its `main` out of the worklet's build with a flag of its own.
- **`WASM_ASYNC_COMPILATION` 0 changed nothing:** the factory still answers a promise, so the far side queues what
  arrives before it is ready.

### 18.5 What the peers do without shared memory (read on 2026-12-08)

Each read at its source, on its default branch that day: Elementary `main` (`60e7234`), faustwasm `master`
(`f9e6865`), Godot `master` (`a87a55f`), Web Audio Modules 2 (`sdk` `d425ee7`, `sdk-parammgr` `c176175`), Csound
`develop` (`af9c7fc`, `wasm-wasi/browser`), and Superpowered's npm package 2.8.2 (its wasm is closed; its JS glue
read). Line numbers drift.

| | calls in | the way back | a buffer's samples | with shared memory |
|---|---|---|---|---|
| Elementary (`web-renderer`) | one batch a `render()`, cloned, a request each, unbounded | polled by the page every 16 ms; one batch of events, its arrays transferred; a meter keeps its latest | cloned, then copied into wasm twice in one handler (`Main.cpp`, `AudioBufferResource.h`) | none |
| Faust (`FaustAudioWorkletProcessor`) | one message a call, a timed queue unbounded | every 6th block, one message a bargraph, full values | decoded on the page, passed at the node's make, copied in the constructor | sensors only |
| Godot 4 (`audio.worklet.js`) | the mixer never runs in the worklet | no threads: one read and chunk round trip a quantum, mixed on the page | played as Web Audio buffers; a position worklet posts every quantum | a ring the worklet reads |
| WAM 2 | one message an event, acknowledged when processed | one message an event; the parameter manager posts every parameter every quantum | none defined | a ring of 1,024 events, polled every 100 ms |
| Csound (single-thread worklet) | one request and reply a call (Comlink over the port) | on request; logs and state on a second port | kept in a JS file system, copied when Csound reads it | a ring, in its worker mode |
| Superpowered | `postMessage` | `postMessage`, at the app's cadence | decoded in a Worker, transferred twice, copied whole | decoded straight into shared memory |

So a calls-in message a call or a batch is the norm, and none bounds it; the way back is pushed at a block cadence or
polled, full values each time, and nobody hands buffers back; a buffer is copied whole on the audio thread, and none
paces it or speaks of a glitch. Where the page has shared memory, WAM, Superpowered, Csound's worker mode and Godot's
threaded build use it, behind the same API.

### 18.6 The worklet's first frame: when `currentFrame` lags, what reading it costs, and what the peers read (measured and read on 2026-12-22; AUD-52, decision 125)

Measured on the Mac (Apple M4, macOS 26.7.3) at 48 kHz, the load average 3 to 5, headless in the pinned Chrome for
Testing 157.0.8103.50 and Firefox 160.0: `.scratch/aud52/probe/` (`serve.mjs` serves a page and prints what it posts),
its runs in `.scratch/aud52/results/`.

**At a context's start** (`start.html`): a fresh `AudioContext`, the module added, an `AudioWorkletNode` with no input
and one silent output connected to the destination, then `resume()`, the order both routes start in; for each of the
node's first 375 quanta, `currentFrame` less the frames it rendered before the call. That difference is the offset
between the context's frames and the node's, and the greatest seen is the true one, since a read is only ever behind:
Chromium sets the worklet's frame at a quantum's end only when its try at the graph's lock succeeds
(`BaseAudioContext::UpdateWorkletGlobalScopeOnRenderingThread`), and otherwise leaves the frame it had.

| Chrome for Testing 157, 60 contexts each | first read behind | by | the true offset first read | reads behind later |
|---|---|---|---|---|
| the page idle | 36 | 256 frames, one by 128 | at the 2nd callback | none |
| a second worklet node and four gains made at the start, as a page that records does | 42 | 256, one by 128 | at the 2nd | none |
| the page connecting and disconnecting two gains in 8 ms bursts through the first second | 36 | 128 to 768 | by the 8th | in every context, up to 8 in a row, the last at quantum 367 |

Firefox 160: no read behind in 120 contexts, 40 under each load.

**A stale read, not a quantum the node missed** (`heard.html`): a node that writes its call's count into each quantum
it renders, feeding a taker connected to the destination that keeps each count it receives beside its own call count.
- Added to a context already running, with the page idle: in 30 of 30 the taker received count 1 first, and every read
  was true.
- Made with the taker at a context's start: in 30 of 30 the taker received counts 1, 2, 3 and 4 in its calls 0 to 3, so
  no quantum was missed. In 2 of them both nodes read 0 at their first call and 384 at their second, where the frames
  rendered say 128: the first quantum was in the graph and heard, and its read was two quanta stale.
- So the read-once rule leaves the output timestamp 256 frames (5.3 ms) ahead for the context's life in most of
  Chrome's starts. AUD-52's first count, 1 quantum of 11,680 labelled early by sfx's recorder, saw only the lag mid-run.

**What the read costs** (`cost.c`, a Wasm Audio Worklet at `-O2` on emsdk 7.0.4, and `start.html?cost`, the page route's
JS): a million reads inside one callback, timed by `Date.now` (a worklet has no `performance.now()`), three times.

| a read | Chrome 157 | Firefox 160 |
|---|---|---|
| the worklet route's, `EM_ASM_DOUBLE` of `currentFrame` | 62 to 65 ns | 29 to 31 ns |
| of which the crossing, an `EM_ASM_DOUBLE` answering a constant | 25 to 26 ns | 26 to 28 ns |
| the worklet route's, with the subtraction and the greatest kept | 62 to 63 ns | 29 to 30 ns |
| the page route's, in the processor's JS, either way | 41 to 42 ns | 3 to 4 ns |

A quantum at 48 kHz lasts 2,667 µs, so a read every quantum costs at most 0.002% of it.

**What the peers read,** each at its source on its default branch that day (line numbers drift):
- **Faust's worklet** (faustwasm `902788d`, `FaustAudioWorkletProcessor.ts`): `currentFrame` at every `process()`, to
  place each queued control on its frame, taken as it is.
- **Web Audio Modules 2** (`sdk` `d425ee7`, `WamProcessor.js`, `_getProcessingSlices`): `currentTime` at every quantum,
  each event placed at `event.time − currentTime`, taken as it is.
- **Elementary** (`60e7234`, `wasm/Main.cpp`): its own count of the samples it rendered, never mapped to the context's.
- **Tone.js** (`d529569`): its worklets read no clock; its scheduling is the page's, a look-ahead ahead.
- So the two that read the context's frame in the worklet read it every quantum, and under Chrome's lag place an event
  late by the quanta the read lags. None corrects it.
- **Natively** (§ 17): the OS hands the device's position with every callback (CoreAudio's `AudioTimeStamp`, WASAPI's
  `IAudioClock::GetPosition`, ALSA's status), and the libraries whose work is timing (Chromium, cubeb, PortAudio, JUCE,
  cpal) read it at every callback.
- **Keeping the greatest** is a clock filter's rule for an error on one side only: NTP keeps, of its last samples, the
  one of least delay (RFC 5905 § 10).
- **Not taken:** a `ConstantSourceNode` started at a known time into an input of the worklet node, whose first frame
  that is not zero would place the device's frames exactly without `currentFrame`. It is more graph work at the start,
  which is what makes Chrome's read lag, and gives no timestamp until it starts. No peer does it.

## 19. AUD-21's layout: how a program opts into a codec, WAV's path to kama, and the decode's rate (measured on 2026-12-11 and 12)

On the pin, kama 0.9.1113 (`0.9.1113+gec35da78`), emsdk 7.0.4, node 26.13.0, on the Mac (Apple M4). The probes are in
`.scratch/aud21/`: `setup.sh` makes the package's copies and their consumers, `sizes.sh` sizes them, `reader/` holds the
kama reader against dr_wav, `src-size.sh` sizes and times libsamplerate, and `cloop/` the same loop in C. Each size is
a `--release` build. The machine was shared with kama's own session throughout, at loads of 4 to 21, so a time is the
fastest of five or seven runs, read beside the other contenders of the same run.

### 19.1 What a decoder costs a program, and how it can opt in

A minimal consumer of the package makes one `AudioBuffer` (`apps/main-plain.kama`); a second one also builds a 16-bit
WAV at run time and decodes it whole (`apps/main-called.kama`). The package is copied three ways: as it is, with
dr_wav (dr_libs `f12e197`) behind a C seam compiled into every program, and with the same seam behind a package flag,
`AUDIO_WAV`, off by default (`file @compileFor(AUDIO_WAV)` on the kama half, `"compileFor": ["AUDIO_WAV"]` on the C).

| consumer | native, bytes | web: wasm, brotli | web: wasm and JS, brotli |
|---|---:|---:|---:|
| no decoder | 52,464 | 7,387 | 10,822 |
| dr_wav compiled in, never called | 52,464 | 7,387 | 10,822 |
| dr_wav behind the flag, off | 52,464 | 7,387 | 10,822 |
| dr_wav called | 87,552 | 15,603 | 19,038 |
| the kama reader (§ 19.2) called | 69,536 | 9,698 | 13,133 |

- **A release build drops a decoder nothing calls.** kama compiles a release with `-ffunction-sections -fdata-sections`
  and links with `-dead_strip` on macOS and `--gc-sections` elsewhere (its `src/kama.driver.cpp`), and wasm-ld drops
  what nothing reaches. The native binary held no `drwav` symbol.
- **A debug build drops nothing:** 515,456 bytes with no decoder, 620,544 with dr_wav compiled in and never called
  (190 `drwav` symbols), 515,648 behind the flag, off.
- **Every program compiles what is compiled in:** dr_wav's one file took 0.57 s at `-O2`; libopus is a library of its
  own (§ 9.3).
- **A loader that recognises a file's format from its bytes calls every decoder compiled in,** so the linker keeps
  them all. Web Audio's `decodeAudioData` is such a loader.
- **The flag, on the pin:** a program turns it on in its own manifest, `"flags": { "AUDIO_WAV": { "default": true } }`,
  or with `--define AUDIO_WAV`; the package's own `kama check` analyses the gated file in the configuration that needs
  it, an error there tagged `[--define AUDIO_WAV]`; a program that calls the decoder with the flag off is refused at
  check, but for a package named with a scope, as this one is, the words name no flag (KAMA_GAPS.md KAUD-20).
- **What the peers do** (read on 2026-12-12): each gives a codec a switch at build time. Rust's symphonia and Bevy's
  audio crate take a Cargo feature per codec: `bevy_audio` 0.18 turns none on by default (its `wav`, `flac`, `mp3` and
  `vorbis` map to rodio's features), and the `bevy` crate turns on `vorbis`; symphonia turns on the royalty-free ones by
  default. miniaudio takes `MA_NO_WAV`, `MA_NO_FLAC` and `MA_NO_MP3`, each decoder on unless turned off. SDL3_mixer
  leaves Ogg and Opus out by default for the size of their libraries.
  ([bevy_audio's features](https://docs.rs/crate/bevy_audio/latest/features),
  [symphonia's](https://docs.rs/crate/symphonia/0.6.0/features),
  [miniaudio's decoders](https://deepwiki.com/mackron/miniaudio/7-encoding-and-decoding),
  [SDL3_mixer's CMake](https://wiki.libsdl.org/SDL3_mixer/INTRO-cmake).)

### 19.2 A WAV reader in kama, held to dr_wav

`reader/src/wav.kama`, about 120 lines: RIFF and RF64 (its `ds64` chunk), PCM at 8, 16, 24 and 32 bits, IEEE float at
32 and 64, and `WAVE_FORMAT_EXTENSIBLE` over either, any other chunk skipped with its pad byte; to float32 by dr_wav's
own conversions (8-bit `(x - 128) / 128`, 16-bit `x / 2^15`, 24-bit `x / 2^23` in float64, 32-bit `x / 2^31` in
float64, float64 rounded). `reader/gen.py` writes twelve fixtures, each holding its format's extremes first, then a
pseudo-random walk: the formats above, 6 channels, a `LIST` and an odd-sized chunk before the data, 44,100 Hz, and a
minute of 16-bit and of 24-bit stereo.

- **Every sample of every fixture was dr_wav's, bit for bit, natively and in wasm,** and every header the same
  channels, rate and frames.
- **Its size, called:** 2,311 bytes of brotli on the web and 17,072 natively, against dr_wav's 8,216 and 35,088 (§ 19.1).
- **Its speed,** a minute of stereo, 5,760,000 samples, interleaved:

  | | 16-bit, native | 16-bit, node | 24-bit, native | 24-bit, node |
  |---|---:|---:|---:|---:|
  | the reader as first written | 3.7 ms | 3.9 to 4.2 | 4.5 | 4.9 to 5.0 |
  | its range checked once, raw pointers, 16-bit as int16 loads | 0.38 to 0.73 | 1.5 to 1.7 | 1.8 | 2.0 to 2.1 |
  | dr_wav | 0.85 to 1.17 | 0.9 to 1.0 | 1.9 | 3.0 to 3.2 |

- **Why the first was slower.** Its loop was bounded by the header's sample count, and each view access is a call
  that checks its index and can panic, which a release build keeps (`NDEBUG` takes out the arithmetic checks, not the
  bounds), so clang could neither hoist the checks nor vectorize the loop: three checks a sample. dr_wav's loop has none.
- **Checked once, the loop is the C a person writes** (`--keep-c`): an `int16` load, a conversion and a multiply into a
  `float*`. Natively it beat dr_wav's 16-bit and matched its 24-bit. In node dr_wav's 16-bit stayed ahead (0.9 to 1.0 ms
  against 1.5 to 1.7) when each decoder had its own runs and when their output buffers were swapped, which is not the
  code: the same loop written in C (`cloop/`, `-O3 -msimd128`, kama's flags for wasm) took 0.55 to 0.63 ms in one
  program and 1.30 to 1.41 in another, and dr_wav's own call 0.95 ms in the kama probe and 1.5 in the C program. With
  its output moved by 0 to 4,092 bytes against its input (`cloop/offset.c`), that loop took 0.47 to 1.40 ms in node and
  0.35 to 1.12 natively, from run to run at one offset too: where the two buffers lie decides a factor of about 3, so a
  decoder's time is read against its own runs, never against a single other program's.
- **Safe code is at C's speed only over typed elements.** A loop bounded by both views' lengths keeps no check
  (`.scratch/kaud19/loop.kama`, int16 to float32: natively 0.35 to 0.42 ms safe and raw alike; node 1.39 against 1.19).
  Over bytes, 16-bit by `b[2 * i]` and `b[2 * i + 1]` took 0.95 ms natively and 2.2 to 2.4 in node, and 24-bit by
  `b[3 * i + k]` kept its checks, 3.9 and 4.9 ms. kama has no safe view of a byte buffer's little-endian integers
  (KAMA_GAPS.md KAUD-19).
- **What dr_wav reads that this reader does not:** MS and IMA ADPCM, A-law, µ-law, Sony Wave64, big-endian RIFX, AIFF
  and AIFC, and metadata: the `smpl` chunk's loop points, `cue`, `bext`, `LIST` and `acid`.
- **dr_wav hands its samples over interleaved;** the package's buffers are planar, so dr_wav needs a pass after it,
  where a kama reader writes each channel in its one pass.

### 19.3 What converting a whole buffer's rate costs

libsamplerate 0.2.2's best converter alone (`ENABLE_SINC_BEST_CONVERTER`), its 340,239 float coefficients:

- **Size:** 1,421,912 bytes native against 33,432 without it; on the web 1,386,350 bytes of wasm, 999,554 after brotli,
  against 4,317.
- **Time,** 10 s of stereo from 44,100 to 48,000 Hz: 117 ms natively at `-O2`, 728 ms in node at `-Oz` (kama's level
  for a package's C in a size-first build), 412 ms at `-O3`. A three-minute song is about 2 s natively and 7 to 13 s
  in wasm. § 9.4's `src_best` at 10.4 ms a second is the same converter on mono.
- **The player already plays a buffer at its own rate,** at the buffer's rate over the context's (SPEC.md § The
  buffer source), through decision 46's linear reader; AUD-23's band-limited rungs read at -115 dB on § 9.4's Doppler
  sweep, against libsamplerate's -101.
- **What games' engines do** (*unchecked*, from their documentation as known): FMOD, Unity (an `AudioClip` keeps its
  rate unless its import settings override it), Godot (`AudioStreamWAV`'s `mix_rate`) and miniaudio's engine keep a
  sound at its own rate and convert it as it plays, through the resampler each voice has for pitch. Web Audio's
  `decodeAudioData` converts at decode, to the context's rate.

## 20. CI's macOS reds of 2026-12-12 and 13: what each measured (AUD-29)

Two cases failed on CI's macOS runner on 2026-12-12, each on a docs commit, `d730bf3` and `ef6372c`, and neither on the
commit after them, `fd51f44`. The pin is kama 0.9.1113 (`0.9.1113+gec35da78`), on the Mac (Apple M4, 10 cores, macOS
26.7.3), shared with kama's own session throughout, at a load of 6 at rest.

### 20.1 The real-output leg's latency: what a callback that starts late does to it (measured on 2026-12-12)

**The failure.** On `d730bf3` the leg's median latency was 3,873,125 ns, 876,875 ns short of the open's 228 frames
(4.75 ms), against a bound of 0.5 ms; on `3bd51dd` (2026-12-10) it was 3.90 ms against the same. That is about 2 runs
in 7 on the runner, and each time every other check of the leg passed.

**What a reading is.** A stamped callback's first frame is heard at CoreAudio's `mHostTime` plus the device's and the
stream's latency, read at the open (decision 60), and a reading is that moment less kama's clock at the callback's entry
(`OutputClock.note`: `late = at - entered`). The OS's moment is its I/O cycle's, set by the device's clock, and does not
move when the thread that runs the callback starts late. So a late start shortens a reading by its lateness and never
lengthens it, and a median of 21 says how late the middle callback was.

**Measured:** the leg built with every reading printed, each sorted, 8 to 10 runs per build, debug and release, and per
condition (`.scratch/aud-ci/latency/`: `lat_loop.sh`, its results `*.txt` summed by `latsum.py`). The default output
was the Mac mini's speakers, 48 kHz, a period of 128, the open's 419 frames. Each reading is given as its distance from
the open's latency:

| condition | runs reaching the readings | every reading | the median | the longest |
|---|---|---|---|---|
| at rest (loads 6) | 20 of 20 | −11.0 to +15.2 µs | −2.5 to +12.0 µs | +11.6 to +15.2 µs |
| beside 14 busy loops (loads 8 to 33) | 16 of 16 | −3.6 to +15.8 µs | +10.8 to +14.5 µs | +13.8 to +15.8 µs |
| the same, the leg clamped to utility QoS (`taskpolicy -c utility`; loads 31 to 41) | 16 of 16 | −5.2 to +15.7 µs | +3.5 to +14.3 µs | +14.5 to +15.7 µs |
| the same, the leg at background priority (`taskpolicy -b`; loads 38 to 50) | 8 of 16 | −480 ms to +5.9 µs | −176 ms to −89 µs | −135 to +5.9 µs |

- **CoreAudio's I/O thread is a real-time thread, and only background priority reaches it.** Busy loops at the same
  priority as the leg, or the leg clamped to utility QoS, moved no reading by more than a few microseconds.
- **At background priority callbacks start late,** by up to 480 ms. The median failed the bound in 7 of the 8 runs
  that reached it, while the longest reading stayed within −135 to +5.9 µs of the open's in all 8. The priority
  starves the leg's own thread too: 8 of the 16 runs failed before their readings, a frame heard 97 to 343 ms before the
  leg read its clock, a reading the leg makes on its own thread.
- **So the runner's misses were its scheduler.** Its I/O thread started about 0.88 ms late at the median, while its
  other checks passed, which nothing on this Mac reproduces: utility QoS reaches nothing, and background priority
  reaches everything.

**The check made to hold the longest reading** (decision 87): the leg reads its latency 21 times and holds the longest
to the open's to 0.5 ms, printing the median and the shortest beside it (`new_loop.sh`).
- At rest, 6 runs: the longest 0.9 to 15.1 µs from the open's, the shortest down to −18.8 µs.
- At background priority beside 14 busy loops, 26 runs, 10 of them with CI's `KAMA_AUDIO_OUTPUT_VIRTUAL=1`:
  - every run that reached the latency check passed it, 21 of 21;
  - each then failed a check that the priority breaks: the rate bound (over seconds, as the device stalled), or
    tens of thousands of frames missed across a stop;
  - the other 5 failed before it, on a frame heard before the leg read its clock (4), or a first reading below 0 (1).
- **The latency mutations on record** (`.scratch/aud29/mutate_miniaudio.py`), each built native debug and run on the
  real-output leg alone (`mut_latency.py`, `mutations.txt`):
  - **5 of the 8 are caught by the check itself:** heard-after taken as nanoseconds, or as the entry's latency; the
    clock with no heard-after; heard after the device's latency alone; the entry's without the buffer. Each moved
    every reading by 2.7 to 5.1 ms.
  - **2 are on the unstamped path,** which a CoreAudio device never takes: the entry's latency taken as nanoseconds, and
    the clock with no entry latency. The leg cannot see them, and with the median it saw the second no better, run
    against the old case. The native leg catches both: 6 `clock` cases, and 2 null-device cases.
  - **1 was missed on record already and shown equivalent:** the entry latency one period.

**CI's hosted Mac on runs that pass and runs that fail** (2026-12-21; decision 122). The leg's line is a CI notice since
`c419144`, so its readings are read on a passing run too, and since `cef5cb0` it says how many it took:

| run | longest from the open's | median from the open's | shortest from the open's |
|---|---|---|---|
| `2db960f`, failed | −525,833 ns | −938,042 ns | not printed then |
| `75d0ce8`, failed | −557,458 ns | −946,666 ns | −4,106,542 ns |
| `6188cb9` debug, passed | −60,958 ns | −871,875 ns | −1,316,792 ns |
| `6188cb9` release, passed | −22,542 ns | −846,917 ns | −1,152,209 ns |
| `06def42` debug, passed, 21 readings | −65,458 ns | −886,917 ns | −1,230,875 ns |
| `06def42` release, passed, 21 readings | −23,458 ns | −850,875 ns | −1,212,792 ns |
| `bfecca1` debug, passed, 21 readings | −49,500 ns | −875,250 ns | −1,217,375 ns |
| `bfecca1` release, passed, 21 readings | −117,708 ns | −955,041 ns | −1,261,125 ns |

`bfecca1`'s release build missed 300 frames across its stop. `06def42`'s two builds missed none. The case holds what
the output played, less what it missed, to every frame its callbacks were asked for, and it passed.
- **The runner is late at the median on every run, by about 0.85 to 0.96 ms,** and a run fails only when none of its
  21 callbacks started on time. Read as independent readings, 2 failed runs in about 50 put one reading in seven
  within 0.5 ms of the open's.
- **Not measured:** whether a runner's late readings come in spells, which would make two seconds more of them less
  rare than independence says.

### 20.2 The page route's far side stopping at 0.069 s (measured on 2026-12-12)

**The failure.** On `ef6372c`, in Chrome for Testing 157, debug, on the page route, the case "an AudioContext over it
renders on the far side" read the following after 8 s:
- a `currentTime` of 0.0693 s, exactly 26 quanta of 128 at 48 kHz, with 26 posts;
- an output timestamp of 0 s at 0 ms;
- a page that went at most 149 ms between reads.

On the second session of 2026-12-09, CI's runner had read 0.08 s (30 quanta), in Chrome for Testing, release. There the
output timestamp was mapped, at a performance time near now: the browser's output was heard, and only the far side's
clock had stopped. That is what a processor that throws does, and the page has listened for one since (`98aea09`).

**What the words said, and what they could not:**
- **The far side was not short of buffers.** Its pool is 32, and it had posted 26 (decision 81).
- **The page did not stop reading.** It read at least every 149 ms.
- **The device's output timestamp of 0 at 0 means it had none to give** ([kama_audio_web.c](csrc/kama_audio_web.c),
  `heard`). Either Chrome's `getOutputTimestamp()` gave a `performanceTime` of 0, as it does until its output has
  played, or its `contextTime` fell before the far side's first frame.
- **Either way, Chrome's output was not heard after 8 s, which the 0.08 s case's was.** The words could not say
  whether Chrome's render had stopped with the far side, or only the far side's posts.

**Not reproduced on the Mac.** The gate's page-route leg, in Chrome for Testing, debug (`page_loop.sh`, kept in
`.scratch/aud-ci/page/`), passed all 14 cases in every run:
- 15 runs at rest;
- 40 beside kyoten's whole gate, at loads of 9 to 59.

**What a red now says** (`tests/js/page.js`'s `audiotests_browser_clock`): each case that waits on the far side adds
the browser's own clock for the newest node to its words. That is its context's state, its `currentTime`, its own
output timestamp beside the page's `performance.now()`, and its base and output latencies.
- **Forced to fail,** with the case's bound set past its 8 s, both browsers give a running context and an output heard
  within 12 ms of now:
  - Chrome for Testing: running at 7.91 s, its timestamp 7.89 s at 8,844.9 ms, now 8,847.4 ms, output latency 16 ms;
  - Firefox 160: running at 7.90 s, its timestamp 7.89 s at 9,289.6 ms, now 9,301 ms, output latency 11.4 ms.
- **So the next red tells the two apart:**
  - a browser context near 0.069 s, its output never heard, would be Chrome's output stream lost below the page, as
    Firefox's was in § 18.3;
  - a browser context near 8 s would be the far side, or its posts, stopped.

**Again on `2d7d32e`, in Firefox 160, debug,** the first run to carry the browser's clock in its words. It read a
`currentTime` of 0.0693 s again, the same 26 quanta and 26 posts, the page reading every 37 ms. `tools/firefox-stall.sh`
did not name Firefox's lost stream (§ 18.3). The browser's clock was past the 300 characters CI's annotation kept of a
FAIL line, so `.github/annotate.awk` now keeps 1,200.
- **The same 26 quanta in two browsers looked like the package's** page route or far side, not a browser's output.
  `1dfb9a9`'s run then failed the case twice more:
  - Chrome for Testing, release: 0.0747 s, 28 posts, its timestamp 0 at 0, the page reading every 148 ms;
  - Firefox, debug: 0.165 s, 62 posts, its timestamp mapped at 0.158 s at a performance time of 9,424.6 ms, the page
    reading every 60 ms.

  So the count is not fixed. In Firefox the device stayed open (its timestamp mapped), and Firefox's own context had
  reached only about 0.16 s in 8 s: the browser's render stalled, not only the far side's posts. 28 quanta in Chrome
  and 62 in Firefox also fit each browser filling its output buffer ahead, then waiting on a device that took nothing
  more: the runner's audio output stalling under both, the class of § 18.3's lost stream. CI's macOS runner has failed
  the case in three runs of four since `ef6372c`, and the Mac in none of 55.
- **A device closed gives an output timestamp of 0 at 0** (`heard` returns nothing once `closed`), and the far side
  lost closes it, so a far side lost after 26 to 28 quanta also fits every word of the three reds whose timestamp read
  0 at 0:
  - posts stopped;
  - `currentTime` frozen at the last post's;
  - the page still reading, finding nothing.

  A far side whose processor throws is lost so, and so is one whose processor posts that it is.
- **So the page now counts how its newest device was lost** (`kama_audio_webjs_page_count(4)`): 1 its processor threw,
  and as the processor posts it, 2 its instance was not made, 3 its instance has no far side, 4 its far side was not
  made, 5 its open found no room.
  - The far-side cases' words name it with the program's context's state.
  - The crafted cases hold each cause: the throwing instance 1, a new one whose factory throws 2, the flagless 3, the
    hostless 4, and the 100,000-node far side 5. The rendering case holds 0, right after the throwing case.
  - The processor's two ways for a factory to fail, a throw and a rejection, are one now: a promise whose executor
    calls the factory, still synchronously.
- **Starving the browser did not reach it.** The leg run at background priority beside 14 busy loops timed out at
  400 s in its own build, twice, so it measured nothing.

### 20.3 The fifth red, and each browser's fake output (measured on 2026-12-13)

**The red, on `8d08b1c`** (a docs commit, on 0.9.1113), in Firefox 160, release, on the page route: the case "an
AudioContext over it renders on the far side" read the following after 8 s:
- a `currentTime` of 0.0587 s, 22 quanta, with 22 posts, the page reading at most every 28 ms;
- the context running, its far side not lost (0, § 20.2's count);
- the browser's own context running at 0.0693 s, its own output timestamp 0 s at 8,296.6 ms (now 9,068 ms), its base
  latency 0 and its output latency 0.771 s.

So it is the first of § 20.2's two: the browser's own context stopped near 0.07 s, its output never heard, while the
far side was alive and the page reading. The runner's audio output stopped taking frames, and the browser's render
stalled above it. It is the fifth red on that runner since `ef6372c`. The runner's macOS legs were green on `c68224d`,
`0b97bfb`, `0c2ac12` and `00f7a90`. CI runs the browser leg on the macOS runner alone (`KAMA_BROWSER_LEGS`), so no
other runner says anything either way.

**Each browser can render Web Audio on its own timer, with no device below it.** Measured on the Mac, the browser
leg's cases run as the gate runs them, each with one switch added through `kama run`
(`.scratch/aud-ci/fakesink/probe.sh`):
- **Chrome for Testing 157, `--disable-audio-output`** (`--chromium-arg`): the page route's 15 cases passed, debug
  and release, and the web device's 13 on the isolated route, debug and release.
- **Firefox 160, `media.cubeb.force_mock_context=true`** (`--firefox-pref`): the page route's 15 passed, debug and
  release; the web device's 12 of 13, debug and release. "Its timestamp is known once a frame is heard, within a second
  of the frames asked and of now" failed with "a latency of 0 ns": the mock reports no output latency.
- **Firefox's `media.cubeb.force_null_context=true` is no output at all:** every open answered NotSupported, and the
  page route's 15 cases failed.

`currentTime` advanced on both fake outputs in every case that waits on it. The probe left no browser running.

### 20.4 Firefox's mock output runs slower than real time (measured on 2026-12-13)

**The red, on `f49f836`** (decision 91 built, on 0.9.1136), the first run of the browser leg on fake outputs: every
case passed in Chrome for Testing on its fake output, and in Firefox on its mock every case of the web device and its
gesture's. On the page route, Firefox failed one case in debug and in release, "a page that stops reading for a second
… then reads what came meanwhile":
- debug: the page's `currentTime` 0.4905 s, from 0.1103 s before the second unread, its source's end unread; the
  page read every 1,008 ms at most and found at most 32 posts waiting; the far side not lost;
- the browser's own context running at 0.5224 s, its timestamp mapped at now, base and output latency 0, which is the
  mock's;
- release: the same 0.4905 s, from 0.1016 s, the browser's context at 0.5108 s.

**Again on `a11d65c`,** the next commit, in debug and release: the page's time 0.4005 s and 0.5021 s, each from
0.1016 s, the browser's context at 0.4209 s and 0.5283 s. Two more checks failed beside it:
- in release, the case before it, the pool idle and then flushing every update: "the page had 82 posts in a second of
  the far side, not 100 or more", the page reading every 27 ms;
- the close case after them, in both: "the page kept -2000 more of its audio objects once the context went", as on
  `f49f836`'s release. It has followed this case's failure in 3 runs of 4, and nothing here explains it yet.

The four Firefox runs on its mock passed the web device's and its gesture's cases. Chrome for Testing passed every case
on its fake output in both runs, each leg, debug and release, and `examples/loop`'s live legs passed in both browsers, debug and release.

The rate was 44.1 kHz: each time is a whole number of frames there, and 0.4905 s is 21,632 frames, 169 quanta, in
both. The case's two stages count a second each on the page's clock: a second unread, then a second to read what came
meanwhile, a currentTime 0.9 s past the one before and the source's end. So the browser's own clock moved about 0.41 s
in a little over 2 s. The cases after it made new contexts on the same graph and passed, so the graph was not stopped.
It ran slow.

**Why, in the mock's source** (Firefox's `dom/media/MockCubeb.cpp` on main, read on 2026-12-13, kept with the
probe): the mock's thread renders each live stream 10 ms at a time (`Process10Ms`: `rate * 10 / 1000` frames
through the data callback, which renders the graph), then sleeps a fixed 10 ms (`sleep_for(10 * PR_USEC_PER_MSEC)`,
0 in its gtests' fast mode). Nothing measures the wall clock. So each 10 ms of audio costs 10 ms of sleep, the graph's
render and the sleep's overshoot, and the clock runs at a fraction of real time that the machine sets and never catches
up. Chrome's fake output (`media/base/fake_audio_worker.cc`) schedules each read at an absolute time,
`first_read_time_` plus the frames read, with `DelayPolicy::kPrecise`, and skips ahead to the next interval when it
falls behind. Its clock follows the wall clock while each render fits its interval.

**Measured on the Mac** (`.scratch/aud-ci/mockpace/`): Firefox's page route on its mock, debug, with the graph log at
Verbose (`MediaTrackGraph:5`, synchronous), which adds its own cost to each iteration. Each `AudioCallbackDriver`
period's rendered frames against the wall time they took (`pace.py`) ran at 0.64 to 0.81 of real time, 7 contexts.
- **The case needs about 0.45:** 0.9 s of audio in its 2 s on the page's clock.
- **The Mac at rest gives 0.7 to 0.8,** and it passed 15 runs of 15 at rest and 15 of 15 beside 10 busy loops, debug
  and release each.
- **The runner gave about 0.2 in this case,** each 10 ms block taking about 50 ms. The loop's live legs agree with
  that, reading the analyser every 100 ms: Firefox took 87 and 88 reads for the 2.5 s render on the runner and 26 to 28
  on the Mac, about 3.2 times as many; Chrome for Testing took 17 to 19 on each.
- **At background priority** (`taskpolicy -b`), which slows every thread of the run, the Mac failed the case in
  Firefox on its mock, with the browser's clock at 0.27 s, as the runner's words read. It also failed two cases the
  runner passed. Chrome for Testing on its fake output failed the same three, and Firefox on real output failed the
  case alone, 0.89 s past the one before where 0.9 is asked. So background priority slows the browser's render itself,
  and does not stand for the runner, where Chrome passed every case.

**So the case holds something the mock cannot give:** a second of the page's clock taken as a second of audio. The
page route's other cases wait on the browser's clock up to their 8 s deadline, so they pass at the runner's pace. The
one before it, the pool idle and then flushing, needs 2.25 s of audio within 8 s, about 0.28, and counts at least 100
posts in a second of the far side. The far side posts each quantum it holds a buffer, and the mock renders about 3.4
quanta in each 10 ms block. At the Mac's background priority that count failed too, in both browsers.

Decision 94 leaves those two checks out on Firefox's mock, and the close case's words now name its counts.

### 20.5 A hitched run's lateness on Firefox's mock (measured on 2026-12-19; decision 112)

**The red, on `df61a08`:** CI's macOS job failed `examples/sfx`'s `sfx live --hitch 200` in Firefox on its mock, on the
isolated route at release: "its latest play landed 4736 frames late, under the 4800 its frames that far apart make".
Every other hitched run passed, natively and on the web, and the same runs passed on `fc844cf` with no code changed.

**How a hitched run makes its plays** (`examples/sfx/src/weblive.kama` and `src/scene.kama` as of `df61a08`):
- a tick acts at least the hitch after the one before that did, on the wall clock (`nowNs`);
- an acting tick makes every cue whose scripted frame the playhead has passed, then updates the mixer. The playhead is
  the context's `currentTime`, settled by the last update (`renderedSoFar / rate`), so the cue is judged by the update
  before: made once P(k−1) ≥ s;
- its update lands the play at P(k) + its lead, P(k) the playhead it settled;
- so a play's lateness is (P(k−1) − s) + (P(k) − P(k−1)) + lead: at least its update's step, P(k) − P(k−1), when its
  lead is not negative.

**Measured** on a copy of the example with each acting tick's wall time and playheads, and each cue's scripted frame,
made-at playhead, update's playhead and start printed (`.scratch/aud30-hitch/`). Runs at release, the web ones in the
pinned browsers on their fake outputs. The runner's pace came from the utility QoS clamp (`taskpolicy -c utility`);
background priority (`taskpolicy -b`) slowed the mock to 0.11, too slow to end the scene in the run's 20 s:

| run | pace of real time | its acting updates' steps, in frames | its leads | its latest play |
|---|---|---|---|---|
| Firefox, isolated, at rest | 0.89 | 7,168 to 9,600 | 0 | 16,512 |
| Firefox, isolated, clamped, 8 runs | 0.24 to 0.25 | 896 to 3,456 | 0 | 4,736 to 6,144; under 4,800 in 2 |
| Chrome for Testing, isolated | 1.06 | 9,216 to 10,496 | 0 | 20,224 |
| Chrome for Testing, page | 1.02 | 4,096 to 10,496 | 5,376 to 6,400 | 23,808 |
| Firefox, page | 0.83 | 0 to 9,600 | 3,200 to 5,504 | 19,968 |
| native, the null device | (the wall clock's sleeps) | 9,088 to 10,240 | 0 | 19,328 |

The page route's smallest steps: Chrome's 4,096 is its first, from the context's start; Firefox's 0 is one pair of
acting updates 200 ms apart with no playhead between them, the page having read nothing from the worklet in that time,
seen once and not explained. A step of 0 holds nothing of its play, and the plays around it held.
- **Each play of each run,** 13 runs with their unhitched page run, landed at least its update's step late: made at a
  playhead at or past its scripted frame, and started at or after its update's playhead.
- **The page route's leads** are the page's snapshot behind the worklet's render. Unhitched they were 0: the page reads
  the worklet's posts every tick, so its playhead is fresh at the update.
- **At the runner's pace the latest play is about two steps,** one of the phase of the hitch against the cues and one
  of the update's step, so a 200 ms hitch makes about 4,700 to 6,100 frames there and 16,000 to 24,000 at real time.

**So the floor of half the hitch held the context's clock, not the hitch.** Decision 112 holds the hitch where it acts,
the frames that could make cues at least its ms apart on the wall clock, and a play's lateness on the context's own
clock, at least its update's step.

### 20.6 A live run's choices and its rebuild's (measured and read on 2026-12-21)

**The failures.** CI's macOS job on `a9799d5` (run 50903449779) failed two of `examples/sfx`'s live runs. `06def42`,
before AUD-53, fails the same way. `bfecca1`'s run (50920512669) passed both on the same code.
- **Hitched by 1,000 ms on the web,** both routes, in Chrome for Testing: "the rebuild: the shot of cue 5 no longer
  plays, where it was within the limit of 3".
- **Live on the null device, in debug:** channel 0's frame 63,744 was one float step from the rebuild's
  (−0.00042036813 against −0.00042036816).

**What the rebuild assumes.** A live run is held bit for bit to the scene rendered again offline (decision 111). The
rebuild makes each play before the update whose quantum starts where the live run reported it landed, and runs an
update every quantum. So it assumes the landings are all of the run's timing that reaches the render.

The mixer's choices depend on that timing too:
- **A steal and a voice node are chosen from what the mixer's last update read.** The steal is `victimFor`'s. The node
  is `freeSeat`'s: the first at rest wired to the play's bus, else a bare one, else one from a dropped bus, else
  another.
- **The two runs read ends at different times.** The live mixer reads them only at its updates, which fall where the
  game's frames and the device's periods put them. The rebuild reads them every quantum.
- **A live play is chosen ahead of where it lands.** It lands at or after the playhead its own update settled
  (decision 112), so it is chosen from older knowledge than the rebuild's.

**Measured here.** All runs were native, in debug, on `ec5193c`'s code. A scratch tree's sfx printed the steal check
instead of failing on it, and printed each play's voice node (`.scratch/sfx-choices/`, its diff and its logs).
- **Hitched 610 ms** (cues 3 to 6 landing at 88,320, cues 7 and 8 at 117,632):
  - the live mixer still held the first three shots when the fourth and fifth were made, and stole cues 3 and 4, both
    already silent;
  - the rebuild had read their ends and stole none, so its check failed;
  - in the run that printed both sides whole, 11 of the 13 plays took another node in the rebuild;
  - each of 3 runs held the live render bit for bit to the rebuild, over 201,984 to 203,136 frames.
- **Plain, 3 runs:** no play took another node, and each held bit for bit.
- **Plain, 10 runs at background priority beside 14 busy loops** (§ 20.1's load):
  - 6 runs had plays take other nodes in the rebuild, 2 to 13 of them;
  - 2 runs failed before the hold, their plays landing past what the tape holds;
  - 7 runs held bit for bit, 3 of them with nodes differing;
  - 1 run failed the hold. Its game stalled from 62,464 to 147,584, where cues 9 to 12 landed in one quantum, and 6 of
    its 13 plays were on other nodes. Channel 0's first frame of that quantum was −4.0681196e−05 live and
    −2.2320528e−06 rebuilt. That is a difference in what is heard, not in rounding.
- **The node alone, offline:** the scene was rendered with `freeSeat` scanning the nodes from the last, then again
  preferring a bare node to one wired to the bus, so that no node is reused. Each matched its golden bit for bit. So in
  this scene a play sounds the same on whichever node it takes, and the nodes do not explain the stalled run's
  difference. Its cause is not found.

**The peers, read at source** (FMOD 2.03.16, Wwise SDK 2026.1.5, Unreal 5.9's docs, Godot at `505cb71`, Unity 6000.7,
kira at `b032571`; Unreal's own source was not reached).
- **None holds a run on a real-time device to an offline render.** For a deterministic render each takes the device's
  clock out, rendering a fixed amount of audio per game frame on the game's own thread:
  - **FMOD:** `FMOD_OUTPUTTYPE_NOSOUND_NRT` and `WAVWRITER_NRT` make "one mix per System::update", which then
    "drives the software / DSP engine, instead of it running asynchronously in a thread" (`core-api-system.html`).
  - **Wwise:** "Enabling offline rendering disables asynchronous command processing and audio rendering from the audio
    thread", and each `RenderAudio()` "will generate sample data as if this much time has elapsed"
    (`SetOfflineRenderingFrameTime`; `goingfurther_offlinerendering`).
  - **Unity:** with `AudioRenderer.Start`, "Unity performs audio rendering on the main thread instead of the audio
    thread", and `Render` is called "once per frame".
  - **Godot:** Movie Maker's dummy driver mixes `mix_rate / fps` frames for each frame written
    (`servers/movie_writer/movie_writer.cpp`).
  - **Unreal:** `FMixerPlatformNonRealtime` is a non-realtime renderer. At runtime, Movie Render Queue's WAV output
    needs it, "unless your application is launched with -deterministicaudio and -audiomixer". What the flag does in
    source was not read.
  - **kira:** `MockBackend` is stepped by hand: `on_start_processing()` applies the queued commands, and `process()`
    renders a buffer.
  - **Web Audio:** `OfflineAudioContext.suspend` is "rounded up to the nearest render quantum boundary", for
    "manipulating the audio graph synchronously".
- **Where each makes its choices:**
  - **FMOD:** Core sorts virtual and real channels in `System::update` ("After System::playSound, the virtual Channel
    sorting needs to be done in System::update"). Studio runs its commands on a thread "every 20ms".
  - **Unreal:** the audio thread, apart from the render, "does the work to determine what sounds to play", Sound
    Concurrency among it.
  - **Godot:** `max_polyphony` is held in `play()` on the caller's thread. A playback that has finished counts against
    it until the node's next process removes it, as here.
  - **Wwise:** it takes the game's calls once a game frame (`RenderAudio`: "Processes all commands in the sound
    engine's command queue … once per game frame"). No source found states where it holds its limits.
- **A capture replayed:** FMOD Studio records its API's commands "for debugging and profiling purposes", each with the
  frame it belongs to and its time. It replays them at their timing, or `FAST_FORWARD`. Its docs claim nothing about
  determinism.

**So the rebuild replays the landings and not what each update read.** A choice the live mixer made from older
knowledge can differ in the rebuild. The check that holds one steal outcome is the red reproduced here. Whether the
stalled run's difference is such a choice, or the route's own, is open.

**Replayed update for update** (decision 124, AUD-54; measured on 2026-12-21 on `cad00d9` and `ee8154e`). The live run
records every update's playhead, and the rebuild makes one offline update for each, its cues held to where their
plays started (`holdUntil`), its render stopped at that playhead. Each play's steal and start are held to the live
run's before the bits.
- **Hitched 610 ms:** red on every run before, it now holds bit for bit natively in debug and release, each run
  stealing cues 3 and 4 by 7 and 8, as its replay does. The crafted case of its updates was red against a rebuild
  that read ends every quantum: "cue 3's play was not stolen in the replay, where it was stolen by cue 7 live".
- **On the web,** both routes in Firefox and Chrome for Testing: debug plain, and release plain and hitched by 200 and
  1,000 ms. All 16 runs held. In Chrome for Testing, the run hitched by 1,000 ms stole cues 3 and 4 two updates after
  they started, as CI's red run did, and held.
- **Plain, 20 runs at background priority beside 14 busy loops** (§ 20.1's load):
  - 18 held bit for bit, every play's choices first, each stealing cues 3 and 4 by 7 and 8;
  - 2 failed before the hold, their plays landing past what the tape holds (ending on frames 312,320 and 403,968);
  - none failed the hold or its choices. Before the replay, 1 of 31 such runs failed the hold: the stalled run above,
    among the first 10, and none of 21 more on 2026-12-21 with the printing tree, of which 20 held and 1 failed before
    the hold.
- **The stalled run's cause stays unshown.** Nothing like it came back under the replay, whose knowledge is the live
  run's: in 20 loaded runs, none failed the hold.
- **What can still differ, read from the code.** A live update learns of starts and ends from the way back, which
  `ContextState.settle` reads before it takes its snapshot ("the way back is read first, so the snapshot is at least as
  new as every report read"). The audio side can render quanta between the two, so the playhead an update settles
  can be ahead of what it read, and an end in that gap waits for the next update. The replay renders to that playhead
  and reads all of it.
  - An end there that changes the next update's steal shows as a choice red, naming the cue.
  - One that changes a voice node shows in the bits alone, and in this scene the node moves no bit (above).
  - Not seen in any run above.

## 21. A worklet's instance that packs the program's files (measured on 2026-12-13; AUD-29)

`examples/loop` on the page route (AUD-29's step 5) played exactly in debug, in both browsers, and in release was
silent: the analyser tapped, 163 windows read and all silent, the browser's clock past 19 s, the context running. A
debug instance under a release page played, and a release instance under a debug page did not, so the instance was
at fault.

- **What it carried:** the loop's instance is the program built again with `--target AUDIO_WORKLET_INSTANCE`, and kama
  packed the program's files into it as into any web build: the root's `assets` (`loop.wav`) and the harness's
  `goldens`, with emscripten's file packager. Its loader is a pre-js that adds a run dependency,
  `datafile_loop-worklet.data`, fetches the file, and removes the dependency once the files are written. The module
  starts (`run()`) only once no dependency is left.
- **A worklet has no `fetch`:** the loader's fetch throws, its promise rejects, and the dependency stays. Under node
  with `fetch` removed, as an `AudioWorkletGlobalScope` stands, and `monitorRunDependencies` counting, the release
  instance added one dependency and its factory was still pending after 3 s; the same build with no files added none
  and resolved (`.scratch/kaud21/`, `probe.mjs`).
- **Why debug started:** a debug build carries emcc's assertions-only check that the packed files' `preRun` tasks
  survive a later pre-js, and its first line empties `Module.preRun` in a pthread, a Wasm Worker or an audio worklet
  (emscripten's `tools/js_manipulation.py`, which kama copies into `preload-pre.js` where ASSERTIONS is on). The
  loader's task goes with it, so a debug instance starts with none of the files, and a release one, without the check,
  waits forever. Emscripten's own audio worklets share the page's memory and its files, so it drops their loader
  there; a page-route instance shares nothing.
- **A dependency's files too:** a program with no files of its own, depending on a library that packs some through
  `preloadFiles`, carried the same loader and its release instance waited the same way. kyoten's engine packs its
  content so. An adopting entry refuses `assets` beside `from`, so a program cannot even name none for the target.
- **Built with none it plays:** the loop's release instance built with no files, 108,048 bytes against 270,908, played
  exactly under a release page, 20 windows in Chrome for Testing.

KAUD-21 asks kama for the fix, and decision 95 keeps the package's builds right meanwhile.

## 22. A device's errors and a page's route, read at source (2026-12-14; AUD-29, decisions 100 and 101)

**Web Audio 1.1** (editor's draft of 2026-11-17, <https://webaudio.github.io/web-audio-api/>, § 2.8 "Handling an error
from System Audio Resources on the AudioContext"):
- **It fires** "When initializing and activating a selected audio device encounters failures. When the audio output
  device associated with an AudioContext is disconnected while the context is running. When the operating system
  reports an audio device malfunction."
- **On the rendering thread**, a running or interrupted context releases its resources and is set suspended. A task
  then fires `error` at the context and sets its `state` to `"suspended"`, firing `statechange`. On an already
  suspended context the `error` fires alone. A start whose resources cannot be had fires `error` and stops there.
- **The event is a plain `Event`:** no cause, type or message.
- **An interruption is not an error** (§ 2.7): the state goes to `"interrupted"`, and back when it ends.

**Chromium** (main at `a574b230`):
- `third_party/blink/renderer/modules/webaudio/audio_context.cc`'s `HandleRenderError()` follows the spec: on running
  or interrupted, it stops rendering, dispatches `error` and sets the state suspended; on suspended, it dispatches
  `error` alone; on closed, nothing.
- **A default device lost** (`OnDevicesChanged`, the page having chosen no `sinkId`): Chromium fires `error`, then
  falls back to the new default device "to keep the audio playing", so the state does not change. With a `sinkId`, it
  calls `HandleRenderError()`.
- Firefox has no `onerror` (§ 7.2's table).

**miniaudio 0.11.26** (`third_party/miniaudio/miniaudio.h`, `ma_device_notification_type`): `started`, `stopped`,
`rerouted`, `interruption_began`, `interruption_ended` and `unlocked`, through the device config's
`notificationCallback`.

**Wwise** (audiokinetic.com refused every fetch; read from Wayback copies of its SDK pages, 2022.1.9 and 2024.1.3):
- `AK::SoundEngine::RegisterAudioDeviceStatusCallback(AK::AkDeviceStatusCallbackFunc)`;
- the callback takes the plug-in context, the device's shareset and id, an `AkAudioDeviceEvent` and an `AKRESULT`. The
  event is `Initialization` ("Initialization might have failed, check the AKRESULT"), `Removal` (an explicit
  `RemoveOutput` or `Term`) or `SystemRemoval` ("a system event (disconnection), hardware or driver problem");
- it is called from the audio thread, read only in a 2017.2.1 copy of the header.

**FMOD Core API 2.04** (<https://www.fmod.com/docs/2.04/api/core-api-system.html#fmod_system_callback_type>):
- `DEVICELISTCHANGED` and `DEVICEREINITIALIZE` (its output type and driver index) are called from `System::update`,
  on the program's thread;
- `ERROR` is called as an API function returns its error, carrying `FMOD_ERRORCALLBACK_INFO`: the result, the
  instance, the function's name and parameters;
- `DEVICELOST` is "Deprecated".

**Godot 4's web export** (master at `2940f79`):
- it ships two templates, threaded and `_nothreads` (`platform/web/export/export_plugin.cpp`, `variant/thread_support`,
  off by default), and an export picks one;
- `platform/web/js/engine/features.js`'s `getMissingFeatures` lists "Cross-Origin Isolation" among what a threaded
  build lacks, and the default shell (`misc/dist/html/full-size.html`) refuses to start on that list, after trying its
  service worker for the headers when the progressive web app option asks;
- nothing falls back to the other build at run time.

## 23. The upper tier's first part: what the peers give a game, read at source (2026-12-16; AUD-30, decision 62)

What AUD-30's first part must decide first (ROADMAP_DETAIL.md § AUD-30's questions): what a sound's definition and its
variations are, what a program holds for a playing voice, and what happens at a voice limit, with the peers' defaults.
Read on 2026-12-16 at each one's own pages or source: FMOD 2.03's manual (build 2.03.16), Godot's `master` at
`ca637b8`, miniaudio 0.11.26 at `877ea4a`, Unreal 5's and Unity 6's documentation. Wwise is not here: audiokinetic.com
refused every fetch, and its public SDK headers stop at 2017.2 (`AK_DEFAULT_PRIORITY` 50 of 0 to 100 there).

### 23.1 A sound and its variations

- **FMOD's multi instrument** picks Shuffle, Randomize, or Sequential, and "Playlists are set to shuffle by default".
  Shuffle never picks the same entry twice in a row once the list holds three or more and no play percentages, which
  weight the pick (<https://www.fmod.com/docs/2.03/studio/instrument-reference.html>). A random modulator draws at each
  start; on a level in dB it only lowers it, from the set value down by its amount, and elsewhere it is centred
  (<https://www.fmod.com/docs/2.03/studio/modulator-reference.html>).
- **Godot's `AudioStreamRandomizer`** is a stream any player plays. Its default mode is `PLAYBACK_RANDOM_NO_REPEATS`, a
  weighted pick that leaves out only the last stream played, kept on the resource, so every player of it shares it.
  Pitch is drawn log-uniformly in [1/r, r], "to avoid an upward bias", and volume uniformly in ±dB; both default to no
  variation (`scene/resources/audio/audio_stream_randomizer.h`, lines 53–69; `.cpp`, lines 173–192 and 332–349).
- **Unreal's Sound Cue Random node** weights its pick, and "Randomize Without Replacement" exhausts the list before a
  repeat; MetaSound's Random Get has weights and "No Repeats", the number of picks to avoid repeating
  (<https://dev.epicgames.com/documentation/en-us/unreal-engine/sound-cue-reference-for-unreal-engine>, and its
  MetaSound function node reference).
- **Unity's Audio Random Container** is Sequential, Shuffle ("avoids repetition until all audio clips have played") or
  Random with "Avoid Repeating Last" N, with volume and pitch ranges
  (<https://docs.unity.com/en-us/engine/6000.6/manual/audio/random-container/ui>). miniaudio has none.
- **Where the draws come from** (read on 2026-12-18 for step 4a's seed): Godot's randomizer draws from the engine's
  global generator (`Math::random` for the pick, `Math::randf` for pitch and volume), a PCG with a fixed default seed
  that `SceneTree`'s constructor randomizes from the clock at start (`scene/main/scene_tree.cpp:2092`,
  `core/math/random_pcg.cpp`, at `a7f39f70eb`), its docs saying `randomize()` "is called automatically when the
  project is run" and `seed()` fixes it. Unity's `Random` "is randomly initialized at startup"
  (<https://docs.unity.com/en-us/engine/current/script-reference/unityengine/random/initstate>), and the Random
  Container's pages name no seed. FMOD 2.03's API pages gave no text to the fetch, so its `randomSeed` is not read here.

### 23.2 What a program holds for a playing voice

- **FMOD Studio:** `createInstance`, `start`, then `release`, which "can be done at any point while the event is
  playing" and frees the instance once it stops, so it plays to its end; a call after it stops returns
  `ERR_INVALID_HANDLE`, and `isValid` says whether a handle still names one
  (<https://www.fmod.com/docs/2.03/api/studio-guide.html>, `studio-api-eventinstance.html`). In the Core API a stolen
  channel's handle returns `FMOD_ERR_INVALID_HANDLE` from then on
  (<https://www.fmod.com/docs/2.03/api/managing-resources-in-the-core-api.html>).
- **Godot's `AudioStreamPlaybackPolyphonic.play_stream`** returns an `int64`: the slot's index shifted 32 bits, with a
  count of plays below it, so an id from an earlier play of the slot resolves to nothing, and "becomes invalid when the
  stream ends" or is stopped (`scene/resources/audio/audio_stream_polyphonic.cpp`, lines 208–282).
- **Fire and forget is the common call:** Unreal's `PlaySoundAtLocation` and Unity's `PlayOneShot` and
  `PlayClipAtPoint` return nothing; miniaudio's `ma_engine_play_sound` gives no handle and keeps a pool its own comment
  says "doesn't scale well" (`miniaudio.h`, lines 78527–78588). Unreal's `SpawnSoundAtLocation` returns a component
  that cleans itself up when the sound ends.

### 23.3 Limits, stealing and priority

- **FMOD:** an event's Max Instances is 1 to 64 or ∞, stealing Oldest, Furthest, Quietest, Virtualize or None, its
  defaults not stated; a group bus allows "infinite simultaneous instances" by default
  (<https://www.fmod.com/docs/2.03/studio/event-macro-controls-reference.html>, `mixing.html`). A higher priority is
  never stolen by a lower one, and among equals the quietest goes. The Core API mixes 64 real voices by default
  (`System::setSoftwareChannels`, "Default: 64"), a channel's priority is 0, the most important, to 256, "Default: 128",
  and within one priority the lowest audibility is stolen first (`core-api-system.html`, `core-api-channel.html`).
- **Unreal's Sound Concurrency:** Max Count, Limit to Owner, Retrigger Time, a ducking volume scale, and a Resolution
  Rule: PreventNew, StopOldest, StopFarthestThenPreventNew, StopFarthestThenOldest, StopLowestPriority, StopQuietest or
  StopLowestPriorityThenPreventNew. 5.0's documented defaults are a Max Count of 16 and StopFarthestThenOldest
  (<https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/SoundConcurrencySettings?application_version=5.0>).
  A sound's priority is 0 to 100, the higher winning.
- **Unity** keeps the loudest voices real each frame; a source's priority is 0, the highest, to 256, default 128, and
  over the real voices the lowest priority, then the quieter, is made virtual, muted with its position kept. A
  Unity-authored project file sets 32 real and 512 virtual voices
  (<https://docs.unity.com/en-us/engine/6000.7/manual/audio/reference/class-audio-source/source-reference>).
- **Godot:** a player's `max_polyphony` is 1, and a play past it stops its oldest
  (`scene/audio/audio_stream_player_internal.cpp`, `ensure_playback_limit`); a polyphonic stream holds 32 and refuses a
  play past it, stealing nothing. No global cap and no priority were found. miniaudio has none of these.
- **The farthest, read for AUD-30's step 6, its second part (2026-12-18):** FMOD 2.03's Furthest is "Stop the event
  instance that is the furthest away from the listener", and its Quietest "the least audible, taking distance
  attenuation into consideration" (`event-macro-controls-reference.html` § 19.7, read from FMOD's CDN mirror,
  d1s9dnlmdewoh1.cloudfront.net, its manual 2.03.16). Unreal 5.0's StopFarthestThenPreventNew is "stop the furthest
  sound. If all sounds are the same distance then do not start a new sound", and StopFarthestThenOldest "If all sounds
  are the same distance then stop the oldest" (`MaxConcurrentResolutionRule`, the Python API above; the 5.9 Sound
  Concurrency Reference Guide says the same). Neither text says whether the new sound is weighed among them.

### 23.4 Buses, and where a sound is heard from

- **Every peer routes to a master bus by default:** FMOD's events, Godot's players ("Master"), Unreal's sounds (the
  Master Submix), and miniaudio's sounds with no group; Unity's sources go straight to the listener unless a mixer group
  is named. FMOD's VCAs scale without being in the path.
- **Attenuation defaults:** FMOD's Core API inverse, minimum 1 and maximum 10,000 (`core-api-channelcontrol.html`,
  `core-api-common.html`), as Web Audio's `PannerNode` defaults are; FMOD Studio's spatializer linear squared over 1 to
  20; Godot's player inverse at a unit size of 10, no maximum; Unreal's linear, inner radius 400 and falloff 3,600
  (5.0's documented defaults); miniaudio's inverse, 1 to `FLT_MAX`, rolloff 1 (`ma_spatializer_config_init`, lines
  52250–52275).
- **The panning law:** FMOD pans mono "using constant power panning (non linear fade)"; Godot's stereo is equal power,
  L = √((1 − f·cos θ)/2), R = √((1 + f·cos θ)/2), "the most standard implementation" (`audio_stream_player_3d.cpp`,
  lines 153–163), at a project strength of 0.5; Unreal offers linear or equal power; miniaudio's is linear, each
  channel max((d·s + 1)/2, 0.2), its comment saying a sound ahead loses power.

### 23.5 What holds the voices, how a voice cut short ends, and a level's unit (decision 104)

Read the same day for the first part's layout, at Godot's `ca637b8` (`servers/audio/audio_server.cpp`), miniaudio
0.11.26, FMOD Core's manual, Wwise's 2017.2 headers and Unreal 5.0's `SoundConcurrencySettings`.
- **The upper tier owns the lower:** FMOD Studio's system owns its Core system (`Studio::System::getCoreSystem`), and
  the program calls one `update()`. miniaudio's `ma_engine` owns its node graph and opens the default device itself,
  unless handed one (`pDevice`) or told to open none (`noDevice`, the program then reading its frames)
  (`miniaudio.h`, lines 1040–1091). Wwise's sound engine is one `RenderAudio()` a frame.
- **What a program holds for an emitter:** Wwise registers a game object by a 64-bit id and unregisters it explicitly
  (`RegisterGameObj`, `UnregisterGameObj`, `AkSoundEngine.h`, lines 1366–1399). FMOD has no emitter: each instance and
  channel takes its own 3D attributes (`ChannelControl::set3DAttributes`). Unity's and Godot's emitters are scene
  objects, living as long as their node.
- **A voice cut short:**
  - Godot's stop sets its playback fading out to deletion (`stop_playback_stream`, lines 1097–1127), and the mix step
    takes its volume to 0 across one mix step, 512 frames (`buffer_size = 512`, line 1339), 10.7 ms at 48 kHz,
    linearly; every volume change is interpolated across a step the same way "to avoid pops" (lines 175–295, 470–495).
    A stream that ends early decays over its 64-frame lookahead by 0.94 a frame (lines 206–216);
  - FMOD Core ramps a volume change while not paused "to avoid a pop sound", on by default (`setVolumeRamp`); its
    `stop` says nothing of a fade;
  - Unreal's `voice_steal_release_time`, "time taken to fade out if voice is evicted or culled due to another voice in
    the group starting", defaults to 0.0;
  - miniaudio's `ma_sound_stop` "will stop the sound immediately", and `ma_sound_stop_with_fade_in_pcm_frames`
    schedules the stop a fade's length ahead (lines 79048–79071); its volume smoothing defaults to 0 frames.
- **A level's unit:** FMOD Core's `setVolume` is "Units: Linear … Default: 1"; Wwise's API takes "a multiplier where 0
  means silence and 1 means no change" (`SetGameObjectOutputBusVolume`); miniaudio's `ma_sound_set_volume` is linear,
  with `ma_volume_db_to_linear` and `ma_engine_set_gain_db` beside it; Unity's `AudioSource.volume` and Unreal's
  multipliers are linear. Godot's API (`volume_db`) and the authoring tools' faders are dB.

### 23.6 A level changed while its voices play (decision 109)

Read on 2026-12-18 for step 5, the buses: whether each peer ramps a volume set on a playing sound or a bus, and over how
long. Every point is from the peer's own docs or source; what none says is named so.
- **FMOD Core** ramps a volume change on a `Channel` and a `ChannelGroup` alike, `ChannelControl::setVolumeRamp`,
  "Default: True": "Volume changes when not paused will be ramped to the target value to avoid a pop sound"
  (core-api-channelcontrol, 2.03). The ramp's length is in no doc page; a forum answer of 2020-06-16 gives "over 64
  samples" (qa.fmod.com, thread 15883), and FMOD's staff advise leaving it on, since off gives "instant volume changes
  and popping" (thread 19689). It is on or off, its length not the program's; `addFadePoint` ramps linearly between
  sample-accurate points for a fade of a chosen length. Its mix block is 1,024 samples by default
  (`System::setDSPBufferSize`). FMOD Studio's `Bus::setVolume` and `EventInstance::setVolume` say nothing of a ramp; a
  seek speed moves a parameter "at a fixed rate when it is set to a new value".
- **Wwise** ramps every input a mixer takes, "voice or bus", across one audio frame, its `AkRamp` from "the beginning"
  to "the end of the buffer" (`IAkMixerPlugin.h`, lines 63 and 73, SDK 2017.2.1); a frame is 1,024 samples at 48 kHz on
  many platforms, 21.3 ms (`AkSoundEngine.h`, line 156). `SetRTPCValue` takes a duration to interpolate over and a
  curve, and warns against it when called every game frame (lines 2870–2887). The current SDK's wording was not
  reachable.
- **Unreal 4.18's mixer** ramps a source's volume across one callback buffer: `VolumeSourceParam.SetValue(Volume,
  NumOutputFrames)`, its step `(InValue - CurrentValue) / InNumInterpFrames` (`AudioMixerSourceManager.cpp`, line 731;
  `DSP/ParamInterpolator.h`, lines 20–36, from a public mirror). Its callback's default size, and UE5's, were not
  verified.
- **Godot** lerps a player's volume across one mix step, `buffer_size = 512`, "11ms with default mix rate"
  (`servers/audio/audio_server.cpp`, lines 477–491 and 1339, master `1c20993e`), but a bus's volume is stored and
  applied flat across the step, so a bus steps (lines 822–830 and 403–417).
- **miniaudio** smooths nothing by default: `volumeSmoothTimeInPCMFrames` "Defaults to 0 in which case no smoothing is
  used", for a sound and, through `defaultVolumeSmoothTimeInPCMFrames`, the engine (lines 11169, 11238 and 11317); a
  group is a sound. Its spatializer's gain is smoothed over 8 ms by default (lines 77974–77980).
- **Unity's** docs for `AudioSource.volume` and `AudioMixer.SetFloat` say nothing of a ramp; its issue 24176, "Audio
  mixer clicks when changing volume in playmode", was a regression fixed in 6000.0.84f1.

### 23.7 Where the listener is moved from (decision 110)

Read on 2026-12-18 for step 6, the emitters: what moves each peer's listener, and how its upper tier and its lower share
it. FMOD's pages came back empty to the fetcher at fmod.com and were read from its documentation's CDN
(`d1s9dnlmdewoh1.cloudfront.net/2.03/api/`); Wwise's current SDK page refused the fetch (403), so its 2017.2.1 header
stands for it.
- **FMOD Studio** moves the listener with `Studio::System::setListenerAttributes(listener, attributes,
  attenuationposition)`, an index, its position, velocity, forward and up, and an optional "Position used for
  calculating attenuation". "The programmer needs to call Studio::System::setListenerAttributes once per frame for the
  listener", and "It is important to update all orientations before calling Studio::System::update. If some
  orientations are set before Studio::System::update and some are set afterwards, then some frames may end up having
  old positions relative to others." Studio and Core share it: "When calling Studio::System::setNumListeners and
  Studio::System::setListenerAttributes, there is no need to call the equivalent Core API functions
  System::set3DNumListeners and System::set3DListenerAttributes, as FMOD Studio passes the information into the Core API
  automatically" (`studio-api-3d-events.html`, 2.03); Core's own call says "Users of the Studio API should call
  Studio::System::setListenerAttributes instead of this function" (`core-api-system.html`). Whether Studio re-applies
  its listener over a direct Core set, neither page says.
- **miniaudio 0.11.26's engine** moves its own: `ma_engine_listener_set_position`, `_set_direction` and `_set_world_up`
  each set the engine's `ma_spatializer_listener`, the lower tier's (`miniaudio.h`, lines 78389–78396, 11390 and
  11396). An engine holds several, each sound heard from its closest (`ma_engine_find_closest_listener`, line 11387),
  and a spatialized sound's gains are smoothed over 8 ms by default (lines 77974–77980), its spatializer's own default
  360 frames, "7.5ms @ 48K" (line 52272).
- **Wwise** makes a listener a game object: `SetListeners`, `AddListener` and `SetDefaultListeners` name which game
  objects an emitter is heard by (`AkSoundEngine.h`, lines 2754–2835, SDK 2017.2.1), and `SetPosition` places any game
  object, listener or emitter (line 1430).
- **The engines hear from the camera:** Unity's Audio Listener "is always added to the Main Camera by default", and
  "Each scene can only have 1 Audio Listener" (docs.unity.com, 6000.7, `class-audio-listener`); Godot's
  `AudioListener3D`, once `make_current()`, "will override the location sounds are heard from", and `clear_current()`
  goes back "to use the current camera's listener" (docs.godotengine.org, 4.8); Unreal's `SetAudioListenerOverride`, on
  the player controller, is "Used to override the default positioning of the audio listener", attaching it to a
  component with an offset (dev.epicgames.com, 5.9). That page does not say where the default is; its forum answers say
  the camera, not read at source.
- **None leaves the listener to its lower tier:** where a peer has two, the upper moves it and the lower's call tells
  the upper's users not to.

### 23.8 Where a playing sound is read back from (decision 111)

Read for AUD-30's step 7, 2026-12-18, once the package was found to report no start: a play at 0 starts in the first
frame of the quantum its command lands in, and the program learns only that it ended.
- **Unity:** `AudioSource.timeSamples`, `public int timeSamples { get; set; }`: "Use this to read current playback time
  or to seek to a new playback time in samples, if you want more precise timing than what AudioSource.time variable
  allows" (docs.unity3d.com, ScriptReference, 6000.7).
- **FMOD Core 2.03:** `Channel::getPosition`, "Retrieves the current playback position", in a time unit the caller
  names (`core-api-channel.html`); and `ChannelControl::setDelay`, "a sample accurate start (and/or stop) time relative
  to the parent ChannelGroup DSP clock", with `getDSPClock`, "the DSP clock values at this point in time"
  (`core-api-channelcontrol.html`), each read from FMOD's CDN mirror, d1s9dnlmdewoh1.cloudfront.net.
- **Wwise 2017.2.1:** `AK::SoundEngine::GetSourcePlayPosition`, the position in ms of a playing ID's source, which
  needs `AK_EnableGetSourcePlayPosition` at `PostEvent`: "The source's position is updated at every audio frame, and
  the time at which this occurs is stored", and extrapolated by default from the time since (`AkSoundEngine.h`).
- **miniaudio:** `ma_sound_get_cursor_in_pcm_frames`, a data source's cursor, and `ma_sound_get_time_in_pcm_frames`,
  the sound's node's time (`miniaudio.h`, lines 79770 and 79637), beside `ma_sound_set_start_time_in_pcm_frames`.
- **Web Audio** has none: a source's `ended` event is all it says of where it is.
- **Each peer reads a playing sound back,** by its place in its data or its time, and each offers a scheduled start
  apart from it; none leaves a game to guess where a sound it played began.

## 24. The upper tier's second part: virtual voices and a source started again, read at source (2026-12-19; AUD-30, AUD-50, decisions 114 to 116)

What AUD-30's second part asked first, laid out on 2026-12-19: what makes a voice virtual, where it comes back, and
whether a source starts again. Read the same day at FMOD 2.03's manual (build 2.03.16, from FMOD's CDN mirror,
d1s9dnlmdewoh1.cloudfront.net), Unreal 5.9's and its Python 5.8 API pages, Unity 6.7's manual, and miniaudio 0.11.26
(`third_party/miniaudio`). audiokinetic.com still refuses a fetch, so Wwise's is § 10.1's survey.

### 24.1 Virtual voices

- **FMOD Core** (`managing-resources-in-the-core-api.html` § 9.1, "Virtual Voice System"):
  - "FMOD dynamically makes Channels 'virtual' or 'real' depending on real time audibility calculations". A channel
    goes virtual three ways: its audibility below the Vol0 Virtual threshold; "the maximum number of software (i.e.:
    non-virtual) channels" passed, when "the software channel with the lowest priority is automatically virtualized",
    the least audible among equals; or a Studio event instance stolen with "virtualize";
  - the program gives System::init "the number of virtual Channels specified in the maxchannels parameter", "256, 512
    or even 1024" reasonable (§ 9.3.2), and "The number of real software Channels is often set lower, at anywhere from
    32 to 128"; `setSoftwareChannels`' default is 64 (§ 23.3). The sorting is done in `System::update` (§ 9.1.6);
  - a virtual channel is "emulated with a simple position and audibility update, and so are not heard and don't
    consume CPU time". "When going virtual, the sound's time will still be ticked and any fade points will still
    continue to interpolate", and "When the Channel becomes real again, it will resume as if it had been playing
    properly" (§ 9.1.1); "they resume from their proper place, part-way through the sound" (§ 9.1.6);
  - `FMOD_VIRTUAL_PLAYFROMSTART` (`core-api-common.html`, `FMOD_MODE`): "For Channels that start virtual (due to being
    quiet or low importance), instead of swapping back to audible, and playing at the correct offset according to
    time, this flag makes the Channel play from the start";
  - `FMOD_INIT_VOL0_BECOMES_VIRTUAL`: "Any sounds that are 0 volume will go virtual and not be processed except for
    having their positions updated virtually", with `FMOD_ADVANCEDSETTINGS::vol0virtualvol`, "Channels with
    audibility below this will become virtual", linear, default 0 (`core-api-system.html`). The manual: "it is
    strongly recommended that FMOD_INIT_VOL0_BECOMES_VIRTUAL is specified in System::init, and that … vol0virtualvol
    … is set to a small non-zero amount, such as 0.001" (§ 9.1.3), and Studio sets the flag itself;
  - "If the virtual Channel limit is hit then Channels will be stolen and start returning FMOD_ERR_INVALID_HANDLE",
    "permanently stopped" (§ 9.1.5); "Channels with a high priority will never be stolen by those with a lower
    priority, ever" (§ 9.1.4).
- **FMOD Studio's** event stealing "Virtualize": "The quietest event instances will be virtualized, meaning they are
  created (if needed) and played but produce no output until an existing event instance stops"
  (`event-macro-controls-reference.html`), beside Oldest, Furthest, Quietest and None.
- **Unreal 5's `EVirtualizationMode`,** the "Method of virtualization when a sound is stopped due to playback
  constraints (i.e. by concurrency, priority, and/or MaxChannelCount)": `Disabled`; `PlayWhenSilent`, "Sound continues
  to play when silent and not virtualize, continuing to use a voice", restarting a looping sound stopped by a limit;
  `Restart`, "If sound is looping, sound restarts from beginning upon realization from being virtual"; and
  `SeekRestart`, "EXPERIMENTAL - Sound fully virtualizes, but attempts to seek to the proper part of its looping
  duration when realized", "similar to PlayWhenSilent, but does not take up a voice slot" (5.9's API page, and the 5.8
  Python page). Neither page names the default mode or the channel count's.
- **Unity 6's** Audio Manager: Max Real Voices, "The default is 32", and Max Virtual Voices, "the total number of
  sounds, real and virtual, that the audio system manages. The default is 512"; "Unity tracks sounds over this limit
  as virtual voices, which aren't mixed", and "Every frame, Unity chooses which sounds to mix based on their Priority
  and volume". Past the virtual voices "Unity stops a lower-priority sound if one exists. Otherwise, Unity doesn't
  play the new sound". `AudioSource.isVirtual` is true when every sound it plays is "culled by the audio system". Its
  position kept while muted is § 23.3's reading; the 6.7 pages gave it only in the fetch's summary.
- **Wwise** (§ 10.1): a sound's behaviour below the volume threshold is to continue to play, kill the voice, send it
  to a virtual voice, or kill it if finite, and a virtual voice returns from its start or its elapsed time.
- **Godot and miniaudio have none:** Godot's playback limit stops a player's oldest and a polyphonic stream refuses
  past its 32 (§ 23.3); miniaudio's sounds are nodes started and stopped by the program.
- **So:** every middleware keeps more voices than it renders, the least important by priority then audibility left
  virtual, and FMOD, Unity and Wwise count a virtual voice's time so it comes back where it would be; FMOD's manual
  recommends a silence threshold of 0.001, −60 dB.

- **Decision 116's four points left to the build, read on 2026-12-22** (decision 126; FMOD 2.03's docs, Wwise
  2026.1.5's library, Unity 6's Audio Manager, Unreal 5's API pages and console commands, its source not readable
  unsigned, SoLoud at `e82fd32`):
  - **the counts' names:** FMOD's `System::init` `maxchannels`, "also known as virtual voices", and
    `setSoftwareChannels`' "real Channels", 64 by default; Unity's Max Real Voices, 32, and Max Virtual Voices, 512,
    "the total number of sounds, real and virtual"; Wwise's Max Voice Instances, where "Virtual voices don't count as
    active voices", with no cap on all voices; SoLoud's `setMaxActiveVoiceCount`, 16 by default (`soloud.cpp` line
    167), and its 1,024 "virtual voices"; OpenAL Soft has none;
  - **fades:** Wwise alone documents one, "When sounds are becoming virtual, they stay active for a few ms (one audio
    frame) to fade out and avoid clicking… the number of active voices will temporarily be 2"
    (`limiting_object_playback_instances`), and none is given for the voice's return. FMOD documents none for going
    virtual, ramps a volume change by default "to avoid a pop sound" (`ChannelControl::setVolumeRamp`), and says
    "only the quietest… should be swapping in and out". Unity and SoLoud document none;
  - **flipping at a threshold:** none documents a margin or a least time virtual. FMOD sorts at `System::update`,
    Unity "Every frame", and Unreal re-checks a virtual loop on a timer, `au.VirtualLoops.UpdateRate.Min` 0.1 s to
    `.Max` 3 s by distance, a listener moved 2,500 units forcing a check; SoLoud's source reads "TODO: consider whether
    we need to re-evaluate the active voices all the time" (`soloud.cpp` line 1968);
  - **a virtual voice's time:** FMOD's is "still ticked", pitch not named; Wwise's "Play from elapsed time" is "not
    sample accurate", its voices "serviced at each buffer when virtual"; Unreal's `GetEffectivePlaybackTimes` factors
    "in pitch multipliers" for its experimental seek; SoLoud, told to tick an inaudible voice, steps it by its play
    speed each mix block, seeks a loop to its loop point and stops a one-shot at its end (`soloud.cpp` lines 1810 to
    1906).

### 24.2 A source started again

- **miniaudio's `ma_sound_start`:** "If the sound is at the end it means we want to start from the start again", a
  seek to frame 0 and its end flag cleared, then started (`miniaudio.h`, lines 79019–79045); a sound already playing is
  left alone.
- **FMOD Core** plays on channels from a pool of `maxchannels` made at `System::init` (§ 24.1); a channel stolen
  returns `FMOD_ERR_INVALID_HANDLE` from then on (§ 23.2).
- **Godot's polyphonic stream** reuses its slots, each play's id carrying a count of plays below the slot's index
  (§ 23.2).
- **Web Audio's `AudioBufferSourceNode`** starts once: a second `start()` throws `InvalidStateError`, and a second
  non-null `buffer` too, so a page makes a node a play, which its collector frees.

### 24.3 The voice pool: how a chain wired once reaches its bus (read and measured on 2026-12-20; AUD-30's second part, step 2, decisions 117 to 119)

What step 2 asks first: a pool wires each real voice's chain once, at the mixer's make, so how does a play reach the
bus its sound names, placed or not? Read at miniaudio 0.11.26 (`third_party/miniaudio`), Chromium's and Godot's sources,
Unreal 5.9's and Unity 6000.7's documentation, and FMOD 2.03's Core API manual
(build 2.03.16, from FMOD's CDN mirror, `d1s9dnlmdewoh1.cloudfront.net/2.03/api/`, whose DSP white paper and threads
page are not there; fmod.com gave the fetch no text). audiokinetic.com still refuses a fetch, so Wwise is not here.

- **miniaudio's graph is pulled, and keeps no order.**
  - `ma_node_graph_read_pcm_frames` reads the endpoint, and each node reads its input buses first. Each input bus is a
    lock-free list of the outputs attached to it, walked forward on the audio thread with no lock
    (`ma_node_input_bus_read_pcm_frames`, `miniaudio.h` lines 74453–74560).
  - `ma_node_attach_output_bus` "will deal with detaching if the output bus is already attached to something", under
    a spinlock on that output bus alone (lines 75093–75161). So a connection changed costs that connection.
  - A sound is one node, and its spatializer is a flag set at any time (`ma_sound_set_spatialization_enabled`, line
    79186, an atomic the node reads as it processes): placed or not changes no connection.
  - `ma_engine_play_sound` takes an ended sound from its list, uninitializes and initializes it again, and attaches
    it where the call says, a group or the endpoint (lines 78527–78590).
- **FMOD connects on each play, and pulls.**
  - "When FMOD plays a PCM sound on a Channel (using System::playSound), it creates a small sub-graph consisting of a
    fader and a Wavetable Unit", and "A Wavetable Unit is only connected when the user calls System::playSound"
    (`using-dsp-effects-in-the-core-api.html`).
  - `Channel::setChannelGroup`: "Channels may only output to a single ChannelGroup. This operation will remove it from
    the previous group first" (`core-api-channel.html`). The page says nothing of its cost.
  - Its network runs "from the right to the left, tail to head", and a unit "will pull the signal"
    (`using-dsp-effects-in-the-core-api.html`). No page read says whether it keeps an order, or what a connection
    changed costs.
  - Placed or not is a level on the same channel: `set3DLevel` runs from "panning/attenuating solely with 2D panning
    functions" to "solely 3D" (`core-api-channelcontrol.html`). No page read says whether a change of mode connects
    anything.
- **Read after the owner asked whether the first recommendations were the state of the art** (the same day):
  - **Chromium's Web Audio pulls** (`third_party/blink/renderer/modules/webaudio/`, at `e90d7c0d8b`):
    `AudioHandler::ProcessIfNecessary` processes a node "only once per rendering quantum", comparing its
    `last_processing_time_` with the context's time and pulling its inputs first (`audio_handler.cc` lines 296–318,
    371–378); an output connected to several inputs caches its bus (`audio_node_output.cc` lines 113–133). It keeps
    no order, and a feedback loop reads the quantum before, "because of feedback loops in the rendering graph".
  - **Godot routes a voice by a field** (`servers/audio/audio_server.cpp`, at `1c20993ef3`): each playback holds its
    buses and their per-channel volumes in one atomic `bus_details`, which a change of bus replaces whole (line
    1076); `_mix_step` mixes each playback into each of its buses' buffers, ramping from the volumes it last mixed
    with (lines 176–310), then runs the buses from the last to the first, each into its send (line 331). Its panning
    is those per-channel volumes, which its 3D player computes and its 2D one sets flat.
  - **Unreal's sound names its bus too:** "The Submix property on sound assets is considered the base submix of the
    sound, and 100% of the audio is sent to that submix", with Submix Sends for more; "The master submix is the root
    node of the submix graph", and "The output of each submix object is generated by first generating the output of
    the submix's child submixes" (5.9's `overview-of-submixes-in-unreal-engine` and
    `audio-mixer-overview-in-unreal-engine`).
  - **Unity's placement is a blend:** `AudioSource.spatialBlend`, "0.0 makes the sound full 2D, 1.0 makes it full
    3D", "useful to morph between the two modes" (6000.7's script reference, read from the page's summary; its
    default not stated there).
  - **What a voice's nodes cost here** (`.scratch/aud30-pool/hops/`: 64 voices, each a looping mono second, into one
    bus, a quantum an update, release builds, the load about 2.5): a source into a gain into a panner renders in 105
    to 123 µs a quantum natively and 150 to 155 µs on wasm; without the gain, 89 to 94 µs and 128 to 133 µs; the
    sources alone, 49 to 52 µs and 66 to 92 µs. So each voice's gain node costs 0.24 to 0.45 µs a quantum natively
    (16 to 29 µs, 15 to 24 % of the chain) and 0.28 to 0.41 µs on wasm, and its panner node 0.6 to 0.7 µs and 0.6 to
    1.0 µs.
- **So:** every peer read pays for a voice's routing only where it changes. The graphs (Chromium's, FMOD's,
  miniaudio's) keep no order, pulling from the output; the game engines (Godot's, Unreal's) do not connect a voice at
  all, its bus a field and its buses a tree processed children first; and each keeps placed or not inside the voice,
  as a blend or a flag, and runs a voice as one unit that reads, levels and pans in one pass. Gecko's graph is the one
  read that sorts again on a change, as this package's engine does: Tarjan's over every declared slot in any quantum
  a make, a connection, a disconnect or a free lands in (SPEC.md § The render's order). The owner's answers are
  decisions 117 to 119.
- **What it costs here** (`.scratch/aud30-pool/`; release builds on the 0.9.1136 pin, natively on the M4 and on wasm
  under node; the load average 13 to 15, the machine busy with kama's own builds, so each figure is the least of five
  runs or the mean over 1,500 reps, and none is a quiet machine's):
  - **How often:** `sfx count` on a worktree whose engine prints each search (never committed) searched the order in
    26 of the scene's 1,125 quanta, at quantum 0 for the mixer and its buses and 25 times for its 13 plays and their
    ends: 8.3 a second. Twice the scene searched 51 times, four times 102.
  - **One search** (`order/`: a timed update carrying one new connection, less the update after it): at sfx's density,
    32 nodes held of 1,024 declared, 1.9 µs natively (its median 2.4 µs) and 2.9 µs on wasm (the median, its least
    within noise); 200 held, as 64 placed voices hold, 3.1 µs and 3.3 µs; a full graph, 1,024 nodes and 4,096 connections, 42 µs and 54
    µs; 200 held of 4,096 declared, 11 µs and 11 µs; 4,096 full with 16,384 connections, 297 µs and 312 µs. So the
    search grows with the slots declared, not only the nodes held, and SPEC's 27 µs natively and 40 µs on wasm for a
    full DAG of 1,024 (2026-11-19, load about 4) are 42 µs and 54 µs today, on this load.
  - **A play and its end** (`play/`: `Mixer.playAtPosition` of a placed sound, against a source, a gain and a panner
    made once into a bus, a play their sets and a start again, AUD-50's step 1; the mixer's defaults, a mono second
    at 48 kHz, stereo out): today a play adds 8.0 to 8.1 µs to its quantum natively and 8.3 to 8.8 µs on wasm, and
    pooled 0.0 and 0.3 to 0.4 µs; an end adds 0.6 to 1.0 µs natively and 1.7 to 2.8 µs on wasm more than pooled (each end the slowest of the
    eight updates after its stop, less an update with nothing, which both pay alike). Of
    today's play, about 2 to 3 µs is the search and the rest its makes and connections. An update with nothing is 5.4
    µs natively and 5.8 µs on wasm.
  - **What a pool holds:** 64 placed chains hold 192 of the 1,024 node rows by default, which are drawn at the
    context's make whether held or not, 192 of its 4,096 connections, and 64 panners' 640 of the 1,280 parameters
    past a node's own two (decisions 105 and 106), all for the mixer's life.

### 24.4 A pool at rest, and a voice fading after its slot is freed (read and measured on 2026-12-20; AUD-30's second part, step 2's third part)

What the pool's build asked first: the mixer makes a voice node for each real voice at its make (decision 119), so most
of them sit at rest most of the time; and a voice stopped or stolen fades out over its sound's fade (decision 107) while
its slot already serves the next play. What does a node at rest cost, here and in the peers, and where does a voice
fading out play from?
- **What a node at rest costs here** (the voice probe's shapes 5 to 7, in `.scratch/aud45/linux/cmp30/probe`: 64 voice
  nodes into one gain, never started or played out, against the gain alone; an update a quantum; counted by cachegrind
  in the `kama-dev` container, aarch64 Linux, and timed natively on the M4 at a load of 2.2 to 2.5, three runs of 20,000
  quanta each):
  - the gain alone takes 138,106 instructions a quantum and 5.1 µs; with 64 voices never started, 226,106 and 8.4 µs;
    with 64 played out, 223,098 and 8.3 to 8.6 µs. So a voice at rest costs 1,330 to 1,375 instructions and about 52 ns a
    quantum, and 64 of them 3.3 µs a quantum, 1.2 ms of each second of audio, where 64 playing, each a source into a
    gain, cost 63 µs a quantum;
  - where, a voice a quantum: its fifteen parameters' quantum end, 850 instructions (`Automation.endQuantum` 529,
    `Engine.endQuanta` 281, `Engine.automate` 39), with nothing scheduled since `77706eb`; its snapshot row staged, 415
    (`stageRows` 385, `stageSnapshot` 30); and the render's visit, 121;
  - against what the pool saves: since the order is kept, a play's makes and connections add 7.1 to 7.3 µs to its
    quantum and its end 0.6 to 1.0 µs (§ 24.3), so sfx's 13 plays in 3 s save about 35 µs a second, and the 64 voices at
    rest would cost 35 times that. A game playing 50 sounds a second would save 0.4 ms a second against the same
    1.2 ms;
  - **the update's own walk:** `ContextState.settle` places and drops each parameter the context declares, two a row,
    every update, whatever plays: 54,000 instructions in `settle` and 81,000 in `Timelines.dropPassed` an update at the
    probe's options. sfx's count updates every quantum, so the two are 300 M of its 423 M instructions twice over
    (aarch64, `cg-after-sfx`), 71 %; the loop's renders its whole length in one update, so
    neither is among its profile's fourteen largest.
- **The peers do next to nothing for a node at rest:**
  - **Chromium** (at `e90d7c0d8b`, `third_party/blink/renderer/modules/webaudio/`): a source not playing is still pulled
    by the node it feeds, but `AudioHandler::ProcessIfNecessary` takes
    `if (silent_inputs && PropagatesSilence()) { SilenceOutputs(); ProcessOnlyAudioParams(frames_to_process); }`, and
    `AudioBufferSourceHandler::PropagatesSilence()` is `!IsPlayingOrScheduled()`, so its `Process` never runs
    (`audio_handler.cc`, `audio_buffer_source_handler.cc`). A finished source leaves the render:
    `DeferredTaskHandler::BreakConnections()` calls `finished->BreakConnectionWithLock()`, which at a count of none
    calls `DisableOutputsIfNecessary()` (`deferred_task_handler.cc`, `audio_handler.cc`). A parameter's timeline is
    read only when its node processes (`AudioBufferSourceHandler::ComputePlaybackRate`'s `FinalValue()`), and one with
    no events answers at once: `if (n_events == 0) { return false; }` (`audio_param_handler.cc`,
    `HasSampleAccurateValues`). The per-quantum deferred tasks walk dirty sets alone, and no walk over every node or
    parameter was found on either thread.
  - **miniaudio** (0.11.26): `ma_node_read_pcm_frames` begins "Don't do anything if we're in a stopped state" and
    returns (`miniaudio.h`, lines 75363–75366); a sound's volume, pan and pitch are values read as it processes, with no
    timeline walked each block.
- **A voice fading out after its slot is freed:**
  - **Godot** (master, `servers/audio/audio_server.cpp`, `scene/audio/audio_stream_player_internal.cpp`): a stop sets
    the playback `FADE_OUT_TO_DELETION`, and it stays in the server's playback list, fading over one mix step, until the
    mix deletes it. `ensure_playback_limit` stops the oldest past `max_polyphony` and takes it from the player's list at
    once, so a voice fading counts against no limit. Each play allocates its playback node
    (`new AudioStreamPlaybackListNode()`), and no bound on the list was found.
  - **miniaudio:** `ma_engine_play_sound` reuses a sound only once it is at its end, and otherwise allocates one, never
    freeing them: "we don't ever actually free the sound objects" (lines 78528–78537).
  - **FMOD Core 2.03:** `System::init`'s maxchannels is the "Maximum number of Channel objects available for playback,
    also known as virtual voices", and "The maximum number of real playing Channels will be the limit set by
    System::setSoftwareChannels" (`core-api-system.html`, `managing-resources-in-the-core-api.html` § 9.1.5, from the
    CDN mirror): a pool declared at its init, larger than its real voices. "If the virtual Channel limit is hit then
    Channels will be stolen", and a stolen one is "permanently stopped and will never return". The pages read do not
    say whether a channel fading to its stop holds its place until the fade ends, or which channel is stolen.
  - Unreal's concurrency pages gave the fetch no text, as § 23.3's 5.0 pages did not say either.
- **So:** a pool is cheap in every peer because a voice at rest costs a check, and the work of a quantum and of an
  update follows what changed; here it follows what is declared. And no peer makes a play wait for a voice fading out:
  Godot and miniaudio make another, FMOD declares more channels than voices.
- **Work following change, prototyped and measured** (the owner, asked: "is option 1 the production answer or a
  guess?"; `.scratch/aud30-pool/rest/`, a copy of `37eb9a3`'s tree never committed, counted and timed as above, the
  load 10 to 12). Four changes, each a list of what has work, kept where a command lands and left when the work is
  done:
  - **the parameters with something to do:** every call that changes a parameter on the audio side puts it on a list,
    and the quantum's end runs for those alone; one leaves once it holds its value, with no event or one alone that has
    passed (a set, a ramp's end or a curve's end; `dropBegun` always keeps a timeline's last event, so an empty
    timeline alone would keep every parameter ever scheduled). A voice at rest fell from 1,375 instructions a quantum
    to 532;
  - **the snapshot's rows staged where they changed:** the triple buffer hands the writer back a copy any number of
    publishes old ("the writer stages every row it means to publish, each time"), so each copy records the quantum it
    is whole as of, each owner the quantum its rows last changed in, kept in that order, and a stage writes the owners
    changed since its copy's: a parameter's end, a playback's step, a make. With it, 120 a voice never started and 74
    one played out;
  - **the render passes a source at rest,** not started or ended, on a flag kept where its state is written: 39;
  - **the update's own:** the program side lists the parameters with a call waiting or more than one event, and
    `settle` places and drops those alone. A bare context fell from 138,106 instructions a quantum, an update each, to
    3,505, and natively from 5.5 µs to 0.22 µs.
  - **All four together:** a voice at rest costs 39 instructions and about 2 ns a quantum, 64 of them 0.13 µs where
    they cost 3.4 µs, 47 µs of each second of audio; 64 playing voices take 9 % fewer instructions placed and 13 %
    fewer unplaced (1,835,005 and 1,258,815 a quantum), natively 84 µs where they took 92; the loop's render 4.3 %
    fewer (11,035,564 a second of audio) and sfx's 74 % fewer (17,625,944, from 69,061,169).
  - **What held:** every case but those that hold what was changed on purpose, 740 of 749 natively in debug and 720 of
    729 on wasm under node, and the four goldens on both: eight of the nine hold the context's memory, which grew by 56
    to 72 bytes a row, about 3 % of a context at the defaults, and one counts the slots a quantum's walks visit
    (AUD-43). The one defect on the way, the listener's chunk rows left out of the rows' owners, an existing case
    caught at its first run.
  - **What it leaves for the build:** the 39 instructions a voice at rest still costs, the render's two passes over
    the order; the links as 32-bit indices, for the memory; the order two curves leaving in one quantum report in; and
    cases holding each list to the whole walk it replaces on random graphs changed at random, as the kept order's are.

### 24.5 Cooldown, and a sound's definition as data (read on 2026-12-23; AUD-30's second part, step 4, decision 127)

What step 4 asked first: what a cooldown measures and what a play inside it does, and what shape a sound's definition
takes as data a program loads. Read at FMOD 2.03's manual and API (build 2.03.16, from FMOD's CDN mirror,
d1s9dnlmdewoh1.cloudfront.net, since fmod.com's pages gave the fetch no text), Unreal's Python 5.0 API and its 5.9
Sound Concurrency reference, Godot's `master` (`scene/resources/audio/audio_stream_randomizer.cpp`,
`doc/classes/AudioStreamPlayer.xml`, `AudioStreamRandomizer.xml`) and Unity 6.0's manual. audiokinetic.com refused
every page again (403), so Wwise has nothing here.

- **FMOD Studio's event Cooldown** (`event-macro-controls-reference.html` § 19.8): it "determines how soon an instance
  of this event can be played after an instance of this event has started to play", and "If you attempt to start an
  instance of an event before the cooldown period has fully elapsed, that instance does not start". It is per event,
  from the last start, 0 ms to 60 s, for "ensuring two instances of the same event are not played at the same time,
  which can cause phasing issues". The page says nothing of how it meets Max Instances and Stealing. The API's
  `FMOD_STUDIO_EVENT_PROPERTY_COOLDOWN` overrides it for one instance, "-1 for default"; `EventInstance::start` lists
  no error for it, and `FMOD_STUDIO_EVENT_CALLBACK_START_FAILED` is documented for polyphony alone.
- **Unreal's Retrigger Time** (`SoundConcurrencySettings.retrigger_time`, 0.0 by default): "Amount of time to wait (in
  seconds) between different sounds which play with this concurrency. Sounds rejected from this will ignore
  virtualization settings." It is a rule of a Sound Concurrency asset, and "You can use the same Sound Concurrency
  across multiple sound source assets … the properties and state of the Sound Concurrency are shared between the
  sources"; Limit to Owner scopes the asset's rules "to each actor that plays the sound". Neither page says whether
  it counts from a sound's start or end, nor whether Limit to Owner reaches it.
- **Godot and Unity have none.** Godot's `AudioStreamPlayer` has `max_polyphony` alone ("Calling `play` after this
  value is reached will cut off the oldest sounds"), and its randomizer gates nothing by time. Unity's Audio Random
  Container times only its Automatic trigger, a Pulse or an Offset; a manual `Play` is never held back.
- **Definitions as data:**
  - **Godot's `AudioStreamRandomizer`** is a resource saved by the engine's own serializer (`.tres`), its properties
    `playback_mode`, `random_pitch` (its editor showing semitones), `random_volume_offset_db` and `streams_count`, and an
    array `stream_<i>/stream`, a reference to another resource, with `stream_<i>/weight`, 1.0 by default.
  - **FMOD** builds events into banks: `System::loadBankFile` "Loads the metadata of a bank", and `System::getEvent`
    finds one by "a path, such as event:/UI/Cancel … or an ID string", a path only once the strings bank is loaded.
  - **Unity's container** is an asset listing its Audio Clips, each with its own volume, its file format undocumented.
  - **Unreal** shares a Sound Concurrency asset among many sounds, as above.
  - Each names a sample by a reference the engine resolves, and none puts its format in the sound's API.
- **kama's side, probed on the package's 0.9.1136** (`.scratch/recprobe/`, `kama run kama.json`): a
  `@generate(Serializable, Deserializable)` record with an enum, `@field(default)` fields, a `string` and a
  `DynamicArray` of records reads JSON strictly (`{"gain":0.5,"steal":"Oldest","variations":[…]}`), writes it back
  with every field, the enum by its name, and `mergeJsonBuffer` writes one layer's fields into it, leaving the rest. A
  record holding a `string` is a `type resource`, so its fields are private behind readers, and an `isize` has no wire
  form (kama's SPEC), so `voiceLimit` crosses as an `int64`.

### 24.6 The lower tier's effects, a node's state and its tail (read on 2026-12-23; AUD-30's second part, step 5, decision 128)

What step 5 read first: Web Audio's formulas for `BiquadFilterNode`, `StereoPannerNode` and `DynamicsCompressorNode`,
how Chromium and Firefox build them, how long a node with a tail renders, and where the peers keep a node's state. Read
at Web Audio's editor's draft of 21 December 2026 (`WebAudio/web-audio-api`'s `index.bs` on `main`, whose change log
says "Last updated: 2026-08-27"), Chromium's `main` (`third_party/blink/renderer/platform/audio/biquad.cc`, `biquad.h`,
`dynamics_compressor.cc`, `stereo_panner.cc`; `modules/webaudio/audio_handler.cc`, `biquad_filter_handler.cc`),
Firefox's `main` (`dom/media/webaudio/BiquadFilterNode.cpp`, `StereoPannerNode.cpp`, `DynamicsCompressorNode.cpp`,
`PanningUtils.h`, `blink/Biquad.cpp`, `blink/Biquad.h`, `blink/DynamicsCompressor.cpp`,
`blink/DynamicsCompressorKernel.cpp`), Godot's `master` (`servers/audio/audio_effect.h`) and this repository's miniaudio
(`third_party/miniaudio/miniaudio.h`). FMOD's API pages gave the fetch no text, audiokinetic.com's SDK page was gone
(404), and JUCE's header moved, so those three are named from their APIs alone.

- **Tail-time (§ 1.5.2):** a node with internal state "can have a tail-time": fed silence, its output can stay
  non-silent for "the calculated tail-time", which the spec never defines. `BiquadFilterNode`: yes; `DynamicsCompressorNode`:
  yes, "due to the look-ahead delay"; `DelayNode`: yes, up to its `maxDelayTime`; `StereoPannerNode` and `GainNode`: no.
  - **Chromium computes a biquad's tail from its coefficients:** `Biquad::TailFrame` finds the frame where the impulse
    response falls below `kMaxTailAmplitude = 1 / 32768.0` ("less than 1 bit of a 16-bit PCM value"), a repeated pole by
    a root finder of at most 10 iterations; the handler clamps it to `kMaxTailTime = 30.0` s, recomputed when the
    coefficients change. `AudioHandler` renders silent input until `last_non_silent_time_ + LatencyTime() + TailTime()`
    has passed. Its compressor's `TailTime()` is `5 * kMeteringReleaseTimeConstant`, 1.625 s.
  - **Firefox computes nothing:** `Biquad::hasTail()` is `m_y1 || m_y2 || m_x1 || m_x2`, "true iff the next output block
    will contain sound even with silent input". On a null input with no biquad holding a tail, the engine clears them
    and lets its track go inactive. `Biquad::process` snaps its state to 0 when its input is silent and both outputs are
    below `FLT_MIN`. Its compressor passes a null input straight through (`*aOutput = aInput`), so its 6 ms delay line
    is never played out.
- **`BiquadFilterNode`:** "All attributes of the BiquadFilterNode are a-rate AudioParams": `frequency` 350 Hz, from 0
  to the Nyquist frequency; `detune` 0 cents, about ±153,600; `Q` 1, any float; `gain` 0 dB, up to about 1,541. Its
  `type` is one of "lowpass" (the default), "highpass", "bandpass", "lowshelf", "highshelf", "peaking", "notch" and
  "allpass". Two channels, `"max"`, `"speakers"`, as many channels out as in.
  - **The formulas** a conforming implementation "MUST implement": the computed frequency `f0 = frequency · 2^(detune /
    1200)`, clamped to its nominal range [0, Nyquist]; `A = 10^(G/40)`, `ω0 = 2π f0 / Fs`, `αQ = sin ω0 / 2Q`,
    `αQdB = sin ω0 / (2 · 10^(Q/20))`, `S = 1`, `αS = (sin ω0 / 2) · √((A + 1/A)(1/S − 1) + 2)`; the difference
    equation `a0 y(n) + a1 y(n−1) + a2 y(n−2) = b0 x(n) + b1 x(n−1) + b2 x(n−2)`, from a state of 0; and Robert
    Bristow-Johnson's cookbook for each type, lowpass and highpass on `αQdB` (Q a resonance in dB), bandpass, notch,
    allpass and peaking on `αQ` (Q linear), the shelves on `αS` (Q unused). Gain is used by peaking and the shelves
    alone.
  - **Both browsers compute the spec's lowpass and highpass:** Chromium's `pow10(resonance / 20)` and
    `alpha = sin(theta) / (2 * resonance)`, Firefox's `pow(10.0, -0.05 * resonance)` and `alpha = 0.5 * sin(w0) * g`,
    the same; the normalized frequency clamped to [0, 1]. At the edges: a lowpass at 1 and a highpass at 0 pass their
    input, a lowpass at 0 and a highpass at 1 make silence; the other six clamp Q to at least 0, a peaking filter at Q 0
    being a gain of A², an allpass −1, a notch 0 and a bandpass 1; and peaking, allpass and notch at 0 or Nyquist pass
    their input.
  - **Coefficients in time:** Chromium computes them each frame where a parameter has sample-accurate values and is
    a-rate (once where they are constant across the quantum), else once a quantum, and only when a value changed since
    the last. Firefox computes them once a block, every block, for every channel. Neither smooths.
  - **The kernel is direct form I in both.** Chromium's coefficients and state are `double`, but each output is a
    `float` before it feeds back, and it flushes denormals once a block (`DenormalDisabler::FlushDenormalFloatToZero`);
    on macOS `vDSP_deq22D` runs in double. Firefox's is `double` throughout: "Double precision for the output values is
    valuable because errors can accumulate."
  - **`getFrequencyResponse`:** three `Float32Array`s of one length, or `InvalidAccessError`; a frequency outside
    [0, sampleRate/2] answers NaN in both outputs; the magnitude linear and the phase in radians, from the parameters
    "sampled for the current processing block".
- **`StereoPannerNode`:** `pan` a-rate, −1 to 1, 0 by default; at most two channels, `"clamped-max"`, a `"max"` mode or a
  count above 2 refused; always two out; no tail. Its algorithm, which "MUST be implemented": `pan` clamped to
  [−1, 1]; for a mono input `x = (pan + 1) / 2`, for a stereo one `x = pan + 1` at `pan ≤ 0`, else `x = pan`;
  `gainL = cos(x π / 2)`, `gainR = sin(x π / 2)`; mono, `outL = in · gainL`, `outR = in · gainR`; stereo at `pan ≤ 0`,
  `outL = inL + inR · gainL`, `outR = inR · gainR`, else `outL = inL · gainL`, `outR = inR + inL · gainR`. Both browsers
  do exactly this in double (Chromium's `pan_radian`, Firefox's `GetGainValuesForPanning`), each frame where `pan` is
  automated and once a block where it is not, and neither smooths: § 2.3 measured them equal to 7 digits.
- **`DynamicsCompressorNode`:** `threshold` −24 dB (−100 to 0), `knee` 30 dB (0 to 40), `ratio` 12 (1 to 20), `attack`
  0.003 s and `release` 0.25 s (0 to 1), and the editor's draft's `makeupGain`, automatic by default, each k-rate and
  refused as a-rate; `reduction`, the gain reduction in dB, set once a block; at most two channels, `"clamped-max"`.
  - **What the spec fixes:** a 6 ms look-ahead (its internal graph is a `DelayNode` of 0.006 s into a `GainNode` whose
    gain an envelope follower drives); the follower's two slots, `[[detector average]]` from 0 and `[[compressor gain]]`
    from 1; its steps each frame (an input below 0.0001 attenuated by 1, else the curve's output over the input; a
    detector average moving toward the attenuation at the detector curve's rate and held at most 1; the compressor gain
    multiplied by the envelope's rate as it releases, else moved toward the detector average; the reduction gain the
    compressor gain times the makeup gain); a curve that is the identity to the threshold, `x / ratio` past the knee and
    "continuous and piece-wise differentiable" between; and a makeup gain of `(1 / curve(1))^0.6`.
  - **What it leaves to the implementation:** the knee's shape ("User-Agents can choose the curve shape"), the
    envelope's rate (attack "a continuous, monotonically increasing function in the range [0, 1]", release "a
    continuous, monotonically decreasing function that is always greater than 1", their shapes something attack and
    release "MAY" control), and the detector's curve (monotonic, continuous, into [0, 1]).
  - **Both browsers carry WebKit's kernel:** `kPreDelay = 0.006f`; a knee `linear_threshold + (1 − exp(−k (x −
    linear_threshold))) / k`, its k found by `KAtSlope`'s bisection of 15 steps; an adaptive release from a polynomial
    over release zones (`kA` to `kE`) in 5 dB steps, an attack of `1 − x^(1 / attackFrames)`; a detector's release of
    `kSatReleaseTime = 0.0025f`; a makeup gain of `powf(1 / Saturate(1, k), 0.6f)`; a meter smoothed over 0.325 s; blocks
    of 32 frames; one detector on the louder channel. Firefox wraps the kernel in pre-emphasis and de-emphasis filters
    (`ParamFilterStageGain` 4.4 dB, `ParamFilterStageRatio` 2, an anchor at 15,000 Hz over Nyquist), which Chromium's
    has dropped; it is the likeliest cause, in the code, of § 2.3's RMS of 0.43 against 0.11, not yet measured.
- **Where a node's state lives:**
  - **miniaudio** draws it at the node's init through the program's callbacks: `ma_biquad_node_init(pNodeGraph,
    pConfig, pAllocationCallbacks, pNode)` and `ma_delay_init(pConfig, pAllocationCallbacks, pDelay)`, a delay's buffer
    `ma_malloc(bufferSizeInFrames * ma_get_bytes_per_frame(…))` (line 50600); `ma_biquad_get_heap_size` and
    `ma_biquad_init_preallocated` (lines 47407 and 47428) take a heap the program drew itself.
  - **Chromium** makes a biquad's kernels in its handler's `Initialize()`, "one per channel" (`biquads_.push_back(
    std::make_unique<Biquad>())`), from its constructor, and again from `CheckNumberOfChannelsForInput`
    (`DCHECK(Context()->IsAudioThread())`) once the input's channels change: `Uninitialize()`, the new count, then
    `Initialize()`, on the audio thread.
  - **Firefox** sizes its engine's `mBiquads` in `BiquadFilterNodeEngine::ProcessBlock`, on the graph's thread: "Adjust
    the number of biquads based on the number of channels", `mBiquads.SetLength(aInput.ChannelCount())`.
  - **Godot:** an `AudioEffect` resource makes each bus's state through `virtual Ref<AudioEffectInstance> instantiate()`,
    an `AudioEffectInstance` being `RefCounted`.
  - **From their APIs, unread here:** FMOD's DSPs come from the memory `Memory_Initialize` was handed, a pool or
    callbacks; a Wwise effect allocates in its `Init` through the `IAkPluginMemAlloc` it is handed; JUCE's processor
    sizes its state in `prepareToPlay` before playback.

### 24.7 The compressor's kernel, read and measured (2026-12-25; AUD-30's second part, step 5d, decision 130)

What step 5d read and measured before its question. Read at source: Web Audio's editor's draft (`index.bs` on `main`,
§ The DynamicsCompressorNode Interface), Chromium's `main` (`platform/audio/dynamics_compressor.cc` and `.h`,
`audio_utilities.cc`, `modules/webaudio/dynamics_compressor_handler.cc`), Firefox's `main` (`blink/DynamicsCompressor.cpp`,
`blink/DynamicsCompressorKernel.cpp`, `DynamicsCompressorNode.cpp`), Godot's `master`
(`servers/audio/effects/audio_effect_compressor.cpp`), JUCE's `master` (`juce_dsp/widgets/juce_Compressor.cpp`,
`processors/juce_BallisticsFilter.cpp`) and Faust's `compressors.lib`, the first 40 KB of its 107. The paper the textbook
design comes from, D. Giannoulis, M. Massberg and J. D. Reiss, "Digital Dynamic Range Compressor Design — A Tutorial and
Analysis" (JAES 60(6), 2012), was not reachable: its author's host reset every connection, and no copy authorized by its
publisher is free. Its gain computer and level detector are read as A. Wright and V. Välimäki restate them, citing it
equation by equation ("Grey-Box Modelling of Dynamic Range Compression", DAFx 2022, eqs. 1 to 6), and as Faust builds
them, whose comments name the paper.

- **What the spec fixes and leaves.** Its prose is WebKit's kernel's shape: an internal graph of a `DelayNode` of
  0.006 s into a `GainNode` whose gain an `EnvelopeFollower` drives; the follower's `[[detector average]]` from 0 and
  `[[compressor gain]]` from 1; a makeup gain of (1 / curve(1))^0.6; and `reduction` set once a block. Attack is "The
  amount of time (in seconds) to reduce the gain by 10dB", release "to increase the gain by 10dB", both k-rate, from 0
  to 1. The curve is the identity, then a soft knee that "MUST be a monotonically increasing function", then a slope of
  1 / ratio, "continuous and piece-wise differentiable", the knee "the range above the threshold". The knee's shape, the
  envelope's rate (a function of the ratio of the compressor gain and the detector average) and the detector's curve are
  the user agent's. "Side-chaining is not supported."
- **Chromium's kernel** (BSD, "Copyright (C) 2011 Google Inc.", Apple's clause): float throughout, `sin` and `exp` in
  double. The knee `linear_threshold + (1 − exp(−k (x − linear_threshold))) / k`, k by `KAtSlope`'s 15 bisection steps to a
  slope of 1 / ratio at the knee's end; the detector's release `kSatReleaseTime = 0.0025f` scaled by the attenuation's dB
  (at least 2); the envelope's rate once a division of `kNumberOfDivisionFrames = 32`, from the detector average
  pre-warped by `asinf(·) / (π/2)`: an attack of `1 − (0.25 / max(0.5, the largest difference in dB))^(1 / attack frames)`,
  attack frames at least 0.001 s, and a release of 5 dB over a quartic in the compression, its zones `kReleaseZone1` to
  `4` (0.09, 0.16, 0.42 and 0.98) times the release frames; the gain post-warped by `sin(π/2 · g)`; the louder channel's
  absolute value detecting for both; a pre-delay of `(unsigned)(0.006f · rate)` frames, 288 at 48 kHz, set at the first
  quantum; `TailTime()` `5 · kMeteringReleaseTimeConstant`, 1.625 s; two channels always (`CHECK_EQ`), a mono input
  duplicated. Its handler sets no `makeupGain`. Firefox carries the same kernel inside pre-emphasis and de-emphasis
  filters, as § 24.6 says.
- **The peers' compressors:**
  - **Godot**: a hard knee on the louder channel, `gr = −overdb · (ratio − 1) / ratio` in dB; its detector a one-pole on
    the dB over the threshold, `exp(−1 / (t · rate))` for attack (in µs, 20 to 2,000) and release (in ms, 20 to 2,000);
    a makeup gain in dB, a mix and a sidechain bus by name. Its threshold's dB is scaled by an uncommented 2.08136898.
  - **JUCE**: `pow(env / threshold, 1 / ratio − 1)` above a hard threshold, after a one-pole on the linear peak or RMS
    level, its constant `exp(−2π · 1000 / (rate · ms))`, so its time is the parameter over 2π; no knee, no look-ahead.
  - **Faust** (the paper's): a quadratic knee centred on the threshold, `(level − thresh + knee/2)² / (2 · knee)`, times a
    strength of 1 − 1 / ratio, and a one-pole switching between attack and release, placed before or after the gain
    computer.
  - **The paper as Wright and Välimäki restate it**: the hard knee (their eq. 1), the soft knee
    `x + (1/R − 1)(x − T + W/2)² / (2W)` for 2|x − T| ≤ W (eq. 2), a one-pole level detector `α = e^(−1/(τ fs))`, τ the
    time to 1 − 1/e (eqs. 3 to 5), and its branching form with αa on a rise and αr on a fall (eq. 6); their compressor
    takes the absolute value to dB, the gain computer, the detector, then back to linear.
- **Measured** (`.scratch/aud30-step5d/`): `page/` renders 29 cases offline through the pinned Chrome for Testing 157
  and Firefox 160, 48 kHz stereo from a mono input, and posts each case's input and output; `kernels.c` runs three
  kernels on the same inputs. *webkit* is Chromium's ported line for line in float. *textbook* is a quadratic knee placed
  from the threshold to threshold + knee, as the spec places it, and a branching one-pole on the gain in dB, τ the
  attack and the release, in float64. *slew* is the same knee, the gain moving at most 10 dB per attack or release, the
  spec's definitions taken literally. Each applies its gain 288 frames late, with the spec's makeup gain.
  - **The port is Chrome's:** −146.1 dB of Chrome's power on § 2.3's noise, its largest difference 1.2e-7, and −202 dB on
    DC steps; the same to 0.01 ms in every timing below. Firefox against Chrome is −2.7 dB on noise and −24.7 on DC steps,
    the same kernel timed alike, its emphasis the difference. textbook and slew are −16 dB of Chrome's on noise.
  - **The times,** from a step of 0.001 (−60 dB) to 1, threshold −50, knee 0, ratio 20, a move of 47.5 dB, read from the
    frame the detector sees the step. At the defaults the gain moves 6.1 dB, which no 10 dB time reaches:

    | attack (s) | webkit: 10 dB down | 63 % of the move | textbook: 10 dB | 63 % | slew: 10 dB | 63 % |
    |---|---|---|---|---|---|---|
    | 0.003 | 1.56 ms | 2.94 ms | 0.71 ms | 2.98 ms | 2.98 ms | 9.00 ms |
    | 0.01 | 3.65 | 8.25 | 2.35 | 9.98 | 9.98 | 30.0 |
    | 0.1 | 30.6 | 76.6 | 23.6 | 100.0 | 100.0 | 300.2 |
    | 1 | 299.8 | 624.2 | 236.4 | 510.0 | 1,000.0 | 632.0 |

    | release (s) | webkit: 10 dB up | 63 % of the move | textbook: 10 dB | 63 % | slew: 10 dB | 63 % |
    |---|---|---|---|---|---|---|
    | 0.01 | 2.46 ms | 6.06 ms | 2.35 ms | 9.98 ms | 9.98 ms | 30.0 ms |
    | 0.1 | 18.7 | 54.8 | 23.6 | 100.0 | 100.0 | 300.2 |
    | 0.25 | 45.7 | 135.9 | 59.1 | 249.9 | 250.0 | 750.5 |
    | 1 | 180.7 | 529.3 | 236.4 | 999.7 | 1,000.0 | never in 1.5 s |

    At an attack of 1 the loud second is too short for a whole move, webkit's 38.5 dB, textbook's 30.0 and slew's 10.0,
    so its 63 % is of those. WebKit's attack moves 10 dB in about half to a third of its parameter and its release in
    about a fifth; the
    textbook's parameters are its time constants exactly; slew's are the spec's 10 dB exactly, and slow on a deep move.
    WebKit's attack and release of 0 are 0.96 and 0.67 ms, its floor of 0.001 s and its zones; the other two's are
    instant.
  - **The static curve,** a sweep of DC from −60 to 0 dB in 1 dB steps of 0.25 s, each read at the end of its own step:
    textbook and slew sit on the quadratic knee with the spec's makeup to the hundredth of a dB at every setting. WebKit's
    is its exponential knee, with its own makeup (+3.66 dB at the defaults, where the quadratic knee's is +5.28). At a
    ratio of 1 it is not the identity the spec's third part makes it: +0.23 dB at −60 dB in, −0.15 dB at 0. With a hard
    knee all three are the same curve.
  - **Distortion,** harmonics 2 to 10 over the fundamental, the last second of a sine at 1 (0 dBFS), defaults: at 100 Hz
    webkit −53.6 dB, textbook −54.5, slew −46.2 (Chrome −53.6, Firefox −54.3); at 1 kHz webkit −80.8, textbook −73.4,
    slew −63.2.
  - **The cost,** the best of five runs of 60 s of noise on the M4, `cc -O2`: webkit 0.70 ms of one core a second of
    audio, textbook 0.38, slew 0.38. Neither is tuned: webkit computes a `log10f` and a `powf` a frame in its curve and a
    `sin` in double, and the other two a `log10` and a `pow` in double.

### 24.8 The compressor's tail, arithmetic and channels, measured (2026-12-25; AUD-30's second part, step 5d, decision 131)

What step 5d's build measured before its three questions. The probes are in `.scratch/aud30-step5d/`.
`webkit_t.h` is § 24.7's port written once over a type, built three ways and run on § 24.7's 29 cases:
- in float on Apple's libm, the same bits as `kernels.c`'s port in every case;
- in float on musl's, from the pinned kama's `include/kama_libm.h`, as `reproducible-float` builds it;
- in float64, its output rounded once.

`probe2.c` holds them to Chrome 157's samples and times the tail. `probe3.c` measures the rest points and the deeper
reductions, `probe4.c` the freezes, and `probe5.c` the knee's constant on each libm. Read at source as well: Godot's
`master` (`servers/audio/audio_server.cpp`, `audio_effect.h`, `effects/audio_effect_compressor.cpp`) and JUCE's
`master` (`juce_dsp/widgets/juce_Compressor.cpp`, `processors/juce_BallisticsFilter.cpp`), beside § 24.7's
Chromium and Firefox. FMOD's page served 453 bytes and Wwise's refused the fetch.

- **The arithmetic,** against Chrome's samples:
  - in float on Apple's libm: −145 dB of their power at worst, as in § 24.7;
  - in float on musl's: −128 dB or better in 28 of the 29 cases. At a threshold of −60 it is −77 dB, the largest
    difference 2.6e-5: there `KAtSlope`'s 15 steps of bisection compare a slope taken from two `log10f`s 0.0087 dB
    apart, and one comparison turns on the last bit. The knee's constant is 122.197 on Apple's libm and 122.253 on
    musl's, the knee's end 0.003 dB apart. The thresholds of −50, −40, −24 and −12 give the same constant on both.
  - in float64 rounded once: −50 dB at worst, the largest difference 0.05, on the attacks of 0.01 to 1; −71 to −115 dB
    elsewhere.

  The cause is the rest point. From a make, on silence, the float kernel's detector stalls at 0.999984503, 260 ulps
  under 1, where its release step `(1 − d) · 0.00192` falls under half an ulp. The asin warp, steep there, makes that
  a compressor gain of 0.9964619, and so an output gain of −0.00013 dB. In float64 the detector climbs to
  1 − 3e-14 and the gain to 0.9999998, so every compression in float64 starts from a gain the float kernel never
  holds.
- **The tail,** from a second of DC at 1, then silence, the float kernel:

  | settings | reduction at the silence | gain still | meter still | Chrome's gain at 1.631 s | Chrome's `reduction` then |
  |---|---|---|---|---|---|
  | defaults, release 0 to 0.25 | −6.4 to −6.5 dB | 0.13 to 0.25 s | 5.8 s | at rest | −0.04 to −0.05 dB |
  | defaults, release 1 | −6.9 dB | 0.82 s | 6.0 s | at rest | −0.09 dB |
  | threshold −50, knee 0, ratio 20, release 0 to 0.25 | −47.5 dB | 0.15 to 0.41 s | 6.4 to 6.5 s | at rest | −0.32 to −0.45 dB |
  | the same, release 1 | −47.5 dB | 1.57 s | 7.0 s | at rest | −1.90 dB |
  | threshold −80, knee 0, ratio 20, release 1 | −76.0 dB | 2.09 s | 7.5 s | 0.712 | −9.14 dB |
  | threshold −100, knee 0, ratio 20, release 0.5 | −95.0 dB | 1.22 s | 7.2 s | at rest | −3.22 dB |
  | threshold −100, knee 0, ratio 20, release 1 | −95.0 dB | 2.43 s | 7.9 s | 0.363 | −22.4 dB |

  The output is silent from the 288th frame; the delay line's whole ring of 1,024 frames is zeros after 21.3 ms. "At
  rest" is the compressor gain of 0.9964619 every case reaches. The rest is a fixed point, the same in every row to the
  bit, but not one point everywhere: after 3 s at an attack of 1 it is 0.9965628. A node never fed reaches the same
  rest after 6.09 s of silence from its make, its detector rising from the spec's 0.
- **The freezes,** each against a render that runs on, a second of a 220 Hz sine at 0.5, a pause, then a second:
  - frozen at Chromium's 1.631 s, the same samples, bit for bit, in every case whose gain is at rest by then;
  - frozen at Chromium's 1.631 s, at threshold −100 and a release of 1: the next second −47.0 dB at a pause of 2 s
    and −43.2 dB at 3 and 10 s, its first 10 ms 0.38 dB low, and −50.4 dB with the next sound at 0.02, 0.30 dB low;
  - frozen at the draft's 6 ms, the same sine next: −61 to −106 dB at the defaults, −39 to −50 dB at threshold −50,
    and −30 to −47 dB at −100;
  - frozen at the draft's 6 ms, a quiet sine at 0.02 next: −21 to −29 dB at the defaults, its first 10 ms 0.9 to 2.8
    dB low; at threshold −50, −12 to −14 dB, its first 10 ms 19.5 to 23.4 dB low; at −100, −6 to −17 dB, its first
    10 ms 5 to 28 dB low.
- **The peers, on silence:** Godot runs a bus's effects while the bus is active. A bus goes inactive once its peak
  has stayed under `audio/buses/channel_disable_threshold_db` (−60 dB) for `audio/buses/channel_disable_time` (2 s),
  unless an effect's `process_silence()` answers true, and its compressor does not define it. Chromium's
  `TailTime()` is `5 · kMeteringReleaseTimeConstant`, 1.625 s, "a tradeoff between how long we keep the node alive and
  how close we approach the final value". Firefox's `ProcessBlock` returns silence at once on a null input, before
  its kernel runs.
- **The peers, on channels:**
  - Chromium's kernel holds two, a mono input copied into both;
  - Firefox's kernel is made for its input's channel count, at most two by the node, and detects on the largest
    `abs` across them;
  - Godot's instance processes a stereo `AudioFrame`, detecting on `MAX(left, right)`, and a surround bus is several
    such pairs, each its own effect instance;
  - JUCE's `Compressor::processSample(channel, …)` runs a `BallisticsFilter` whose `yold` is per channel, so each
    channel has its own envelope.

### 24.9 The peers' meters, read at source (2026-12-25; AUD-30's second part, step 5e, decision 132)

Read from each engine's own reference, and Godot's at source (`master` `1d0a6fe`, 2026-12-22,
`servers/audio/audio_server.cpp`, `editor/audio/editor_audio_buses.cpp`); copies of the pages in
`.scratch/aud30-step5e/peers/`. fmod.com serves its pages from `d1s9dnlmdewoh1.cloudfront.net/2.03/api/`,
audiokinetic.com answers a browser's user agent alone, and Unreal's source is private, so its reference gives no
defaults.

- **FMOD 2.03:** `DSP::setMeteringEnabled(inputEnabled, outputEnabled)`, both off by default, input "pre processing"
  and output "post processing", or `FMOD_INIT_PROFILE_METER_ALL` ("Slower… every single DSP unit"); then the polled
  `DSP::getMeteringInfo(&input, &output)`, `FMOD_ERR_BADCOMMAND` when not enabled. `FMOD_DSP_METERING_INFO` is
  `{ int numsamples; float peaklevel[32]; float rmslevel[32]; short numchannels; }`, linear, per channel up to
  `FMOD_MAX_CHANNEL_WIDTH`, 32. What `numsamples` spans is not written, the mix running in blocks of 512 or 1,024. No
  ballistics. A Studio bus has no meter of its own: `Studio::Bus::getChannelGroup`, which exists only while needed
  unless `lockChannelGroup` keeps it, then its head DSP's; a VCA has none. Its loudness meter effect,
  `FMOD_DSP_TYPE_LOUDNESS_METER`, gives BS.1770's momentary, short-term and integrated loudness and the true peak.
- **Wwise 2026.1.5:** `AK::SoundEngine::RegisterBusMeteringCallback(busID, callback, AkMeteringFlags, cookie)` on a
  mixing bus, "called… at every audio frame… just after metering has been computed", after the bus's inputs are mixed
  and its effects run; the flags `AK_EnableBusMeter_Peak`, `_TruePeak` ("most CPU and memory intensive"), `_RMS`,
  `_KPower` and `_3DMeter`, "a significant cost to registering". `AK::AkMetering` holds `peak`, `truePeak` and `rms`,
  linear, a value a channel of the bus's configuration, of one audio frame (1,024 samples on many platforms), and
  `fMeanPowerK` summed. Its Meter effect "measures the level of a signal without modifying it", inserted on a bus or
  any object, and outputs it as a game parameter: `Mode` Peak or RMS (RMS by default), `Attack` "for the output value
  to rise by 10 decibels" (0 s), `Hold` (0 s) and `Infinite Hold`, `Release` "to fall by 10 decibels" (0.1 s), each
  0 to 10 s, and `Min` −48 and `Max` 0. A game reads that parameter with `Query::GetRTPCValue`, which "might stall for
  several milliseconds" and is meant for development builds.
- **Godot 4:** `AudioServer.get_bus_peak_volume_left_db(bus_idx, channel)` and `_right_db`, polled, a value a stereo
  pair, at most four pairs. `_mix_step` takes, a bus and a pair, after its effects and its volume (0 when muted or
  another is soloed), before its send, the largest `abs` of one 512-frame step, and stores
  `linear_to_db(peak + 1e-10)`, read with no lock: each step overwrites the last, with no decay and no hold, so at
  60 frames a second (800 frames at 48 kHz) a peak in a step not read is lost. Silence reads −200 dB, an inactive
  channel too. Always on, every bus. Its editor's meter falls 60 dB a second on the main thread
  (`peak -= delta * 60`) over the loudest pair.
- **Unity 6000.7:** no meter at run time. `AudioMixerGroup` and `AudioMixer` have none, the mixer window's VU meter
  being the editor's. `AudioSource.GetOutputData` and `AudioListener.GetOutputData` copy the last N samples of one
  channel, N a power of two, recorded from the first call; its page says it "isn't suited for… real-time data
  analysis". `OnAudioFilterRead` runs on the audio thread, about every 20 ms, and not on the web.
- **Unreal Engine 5:** `USoundSubmix::StartEnvelopeFollowing` and `AddEnvelopeFollowerDelegate`, an envelope a channel
  with `EnvelopeFollowerAttackTime` and `EnvelopeFollowerReleaseTime` in ms, broadcast on the game thread. Audio
  Synesthesia's `UMeterAnalyzer` analyzes a `UAudioBus` on an async task: `UMeterSettings` has `AnalysisPeriod` (0.01
  to 0.25 s), `PeakMode` (`MeanSquared`, `RootMeanSquared`, `Peak`, `TruePeak`), `MeterAttackTime`,
  `MeterReleaseTime` and `PeakHoldTime` in ms, `bIsAnalog` ("covers about 63% of a level change in the attack or
  release time") and `ClippingThreshold`. `FMeterResults` holds `MeterValue`, the envelope, and `PeakValue`, the
  peak held, in dB, `ClippingValue` and `NumSamplesClipping`, a channel each or "overall", the average of the
  channels' linear values; `OnOverallMeterResults` hands every result since the last call, and
  `OnLatestOverallMeterResults` the latest.
- **Web Audio's `AnalyserNode`:** passes its input through, and `getFloatTimeDomainData` copies the latest `fftSize`
  frames (32 to 32,768, 2,048 by default) of a mono down-mix, whatever its channels, at the call. Its
  `smoothingTimeConstant` (0.8) smooths the frequency data alone. No peak, no RMS and no ballistics.

| | a reading covers | between two reads | ballistics | channels | where | enabled |
|---|---|---|---|---|---|---|
| FMOD | `numsamples`, unwritten | unwritten | none | each, 32 | any DSP, its input or output | each DSP, off |
| Wwise, callback | one audio frame | every frame to the callback | none | each | a mixing bus | each bus, by flags |
| Wwise, Meter | its envelope | held by its release | attack, hold, release | one | where it is inserted | inserted |
| Godot | one 512-frame step | lost | none (its editor's 60 dB/s) | each pair, 4 | every bus, after its fader | always |
| Unity | the last N samples | lost | none | one a call | a source, the listener | at the first call |
| Unreal, Synesthesia | an analysis period | every result to the delegate | attack, release, hold | each, or averaged | an audio bus | started |
| `AnalyserNode` | the last `fftSize` frames | lost | none | a mono down-mix | where it is connected | made |

### 24.10 The peers' sends, ducking and parameters, as a shipped game runs them (2026-12-25; AUD-30's second part, step 6, decision 133)

Read from each engine's own reference, and Godot's at source (`master` `1d0a6fe`, unmoved since § 24.9); copies of the
pages in `.scratch/aud30-mix/peers/`, each folder's `SOURCES.md` naming them. FMOD's are 2.03.16's, from its
documentation's CDN; Unreal's 5.9's, dev.epicgames.com's default, with 5.7's where they differ; Unity's 6000.3's.
audiokinetic.com refused every new page (403 to a plain client), so Wwise's facts are those of the SDK pages saved for
§ 24.9 (2026.1.5): its auto-ducking, its aux send's fields, a game parameter's interpolation and its built-in
parameters' definitions are unread. Each fact is of what runs in a shipped game, authored or called; an editor's view
is said so.

- **Sends: where a copy is taken.**
  - **FMOD Core:** `FMOD_DSP_TYPE_SEND` (`SEND_RETURNID`, `SEND_LEVEL` linear 0 to 1, 1 by default) into an
    `FMOD_DSP_TYPE_RETURN`, which "adds one mix block of latency". Each channel group's fader is a DSP of its chain,
    `FMOD_CHANNELCONTROL_DSP_HEAD` "closest to the output", `FADER`, and `TAIL` "closest to the input", so a unit
    toward the head is post-fader and one toward the tail pre-fader (`core-api-channelcontrol`, `using-dsp-effects`
    7.1, `advanced-topics` 10.8.2). **FMOD Studio:** a send "duplicates the audio signal at its position in the signal
    chain", −∞ to +10 dB, −∞ by default, automatable by any parameter, Distance included; left of the fader it is
    pre-fader, right of it it "will include gain or ducking from that fader"; an event's send goes to a return track
    or a return bus, a bus's to a return bus, which takes no routed input (`mixing` 9.3, `glossary` 28.122 to 28.144).
  - **Unity:** a Send unit "anywhere in the signal chain" of a group, its level in dB, to a Receive or a Duck Volume;
    each group has one Attenuation unit, which "can be applied anywhere in the Effect Unit chain… useful for… Send and
    Receive Units", so a Send's place against it makes it pre- or post-fader (AudioGroup Inspector, Mixer Specifics).
  - **Unreal:** a sound's submix sends (`FSoundSubmixSendInfo`), a linear level, by hand or by distance between a
    minimum and a maximum, at `ESubmixSendStage`'s `PreDistanceAttenuation` or `PostDistanceAttenuation`; bus sends
    before the source's effects, after them, and in 5.9 after attenuation. A submix has "multiple inputs but only one
    output", its parent, and no page sends a submix elsewhere.
  - **Wwise:** auxiliary sends from a game object (`SetGameObjectAuxSendValues`), game-defined and user-defined, each
    with its own distance curve (`AttenuationCurveID_VolumeAuxGameDef`, `_VolumeAuxUserDef`), after the distance
    filters, marked "(pre send)" (`AkEnums.h` 151 to 183). Pre- or post-fader: unread.
  - **Godot:** no parallel send. A bus sends its whole output, after its effects and its volume, to one bus of a
    lower index, so a loop cannot form (`audio_server.cpp` 331 to 449, 385 to 389); an `Area3D`'s reverb send takes
    `reverb_bus_amount` of a player's direct gains, after its volume, distance and pan.
  - **A loop:** FMOD's `FMOD_ERR_DSP_CONNECTION` "possibly caused a cyclic dependency"; Godot's by construction;
    Unity's and Unreal's pages say nothing. Web Audio's render mutes a cycle with no delay, as this package's does.
- **Ducking by the signal: a key on a compressor, at audio rate.**
  - **FMOD Core:** the compressor's `USESIDECHAIN`, its key wired by `DSP::addInput(key, FMOD_DSPCONNECTION_TYPE_SIDECHAIN)`
    into a buffer that is not heard; threshold 0 dB, ratio 2.5, attack 20 ms, release 100 ms, makeup 0, linked
    (`core-api-common-dsp-effects`). **Studio:** a compressor's Sidechain names a sidechain effect "in the same event or
    mixer", and the sidechain modulator, "an envelope follower", lowers a dB property of one bus by another's level,
    up to 80 dB between a threshold's minimum and maximum, attack 10 to 500 ms, release 10 ms to 5 s, no defaults
    given (`modulator-reference` 22.5).
  - **Godot:** `AudioEffectCompressor.sidechain` names a bus whose buffer the detector reads in the same 512-frame
    step, `max(|L|, |R|)` a sample; a key bus already mixed is heard after its fader, one not yet mixed before it
    (`audio_effect_compressor.cpp` 54 to 67); threshold 0 dB, ratio 4, attack 20 µs, release 250 ms.
  - **Unity:** Duck Volume, "side-chain compression from signal sent from Sends", its parameters shown only in a figure
    (threshold −11.2 dB, ratio 4:1, attack and release 100 ms, knee 10 dB).
  - **Unreal:** the submix dynamics processor's `KeySource`, its own input, an audio bus or a submix, with a key gain
    and shelves; no defaults published.
  - **Wwise:** the Meter effect "most useful for achieving side-chaining, where the measured level of a bus drives the
    volume of another bus through RTPC", a frame late (§ 24.9); Sidechain Send and Receive effects exist, unread.
- **Ducking on an event: a mix pushed while something plays.**
  - **FMOD Studio:** a snapshot holds values for the bus properties scoped into it and is played as an event, from the
    game or by a snapshot instrument on an event's timeline; its values revert when its last instance ends. An
    overriding snapshot replaces values, a blending one adds the −∞ to +10 dB properties (bus volume, send level) and
    overrides the rest; priority by order, one group averaged; an AHDSR on its intensity fades it (`mixing` 9.9,
    `instrument-reference` 20.9).
  - **Unreal:** a sound mix (`USoundMix`: per sound class a volume multiplier, a pitch, a low-pass, with fade-in,
    duration and fade-out times) pushed and popped by the game, or pushed by a class's `PassiveSoundMixModifiers`
    "automatically when a sound of this class is playing" above a volume threshold ("Volume ducking is achieved using
    a Passive Mix Modifier"); sound mixes are "intended to be replaced by the Audio Modulation system", whose control
    bus mixes ramp to a stage's value by an attack and back by a release. Modulation's Volume values on one destination
    add in dB, −6 and −12 giving −18 (modulation reference 93 to 97).
  - **Unity:** a snapshot holds a mixer's volumes, pitches, send levels and effect parameters, reached by
    `AudioMixerSnapshot.TransitionTo(timeToReach)` or blended by `TransitionToSnapshots(snapshots, weights, time)`,
    which a game's script calls on an event.
  - **Wwise:** auto-ducking on a bus, and states, each unread; `SetState` is global.
  - **Godot:** none; a script sets a bus's volume, a step at the next block.
- **Game parameters: a value the game sets, mapped to properties.**
  - **FMOD Studio:** a parameter is continuous, discrete or labeled, local to an event instance
    (`EventInstance::setParameterByName`, `…ByID`, `…WithLabel`) or global (`Studio::System::setParameterByName`),
    clamped to its range; a seek speed of 0 to 25 range units a second moves it to a value set, and a velocity runs it
    on; it automates "nearly any property of an event, effect, track, or bus" by curves, evaluated at each Studio
    update (20 ms by default), heard at the mix block's granularity (`parameters` 7.1 to 7.2, `parameters-reference`
    23, `studio-api-threads` 15.1.2).
  - **Wwise:** `SetRTPCValue(id, value, gameObject = AK_INVALID_GAME_OBJECT, valueChangeDuration = 0 ms, curve =
    Linear, bypassInternalInterpolation = false)`, global with no game object, a game object's with one, and
    `SetRTPCValueByPlayingID` one playing sound's; `Query::RTPCValue_type` names Global, GameObject and PlayingID.
    Switches are per game object, states global. `Query::GetRTPCValue` is for "development builds only".
  - **Unreal:** Audio Modulation's control buses, normalized 0 to 1, mapped by patches' curves to Volume (dB), pitch,
    HPF and LPF, global to a modulation instance; MetaSounds' parameters per component, a trigger sample-accurate.
  - **Unity:** an exposed mixer parameter set by name (`AudioMixer.SetFloat`), the property itself in its own unit, no
    curve, global to its mixer.
  - **Godot:** none; 4.3's stream parameters (`parameters/looping`, `switch_to_clip`) are per player and discrete.
- **Built-in parameters: what the engine works out from where a sound and its listener are.**
  - **FMOD Studio** alone defines them whole, each local, set at each update from `set3DAttributes` and
    `setListenerAttributes` (`studio-api-common` `FMOD_STUDIO_PARAMETER_TYPE`, `parameters-reference` 23.3): Distance to
    the nearest listener, in game units; Distance (Normalized), 0 to 1 between the event's minimum and maximum;
    Direction, −180° to 180° on the listener's horizontal plane from its forward to the event, 90 to its right;
    Elevation, −90° to 90° from that plane, 90 above; Event Cone Angle, 0° to 180° from the event's forward to the
    listener; Event Orientation and Listener Orientation; Speed, the relative velocity's magnitude in units a second
    (a listener at 1 and an event the other way at 10 give 11); Speed (Absolute), the event's own.
  - **Unreal:** MetaSounds' `UE.Attenuation` (Distance) and `UE.Spatialization` (Azimuth, Elevation), units
    undocumented; Doppler only as a Sound Cue node, from the listener, the velocity and the frame's time.
  - **Godot** works distance, the pan's angle, an emission angle and Doppler from a velocity it tracks over 0.2 s, and
    hands none to a game; **Unity** works distance and the horizontal angle at each source, hands them only to a
    native spatializer, and samples velocity on its update; **Wwise**'s definitions are unread.
- **A level driving a parameter:** FMOD's sidechain modulator, from one bus to another's property, and no page puts a
  bus's level on a game parameter; Wwise's Meter effect outputs one; Unreal's envelope follower generator drives a
  control bus at block rate, and its submix envelope delegate reaches the game thread "for visualizations or gameplay
  systems"; Godot and Unity have no route but a script polling a peak or samples.

| | a send's place | a send's level | signal duck | event duck | game parameters | built-in parameters |
|---|---|---|---|---|---|---|
| FMOD | anywhere in a chain, against its fader | Core linear 0 to 1, 1; Studio dB, −∞ | a compressor's sidechain input; a sidechain modulator | a snapshot played as an event, blending in dB | local to an instance, or global; curves; seek speed | distance, direction, elevation, cone, orientation, speed |
| Wwise | unread | a game object's, by distance | the Meter to a game parameter | auto-ducking, states (unread) | global, a game object's, a playing sound's | unread |
| Unreal | fixed stages | linear, by distance | the dynamics processor's key | a mix pushed, or a class's passive one | control buses, patches' curves | distance, azimuth, elevation (units unwritten) |
| Unity | anywhere in a group's stack, against its attenuation | dB | Duck Volume, fed by a Send | a snapshot reached by a script | a mixer's exposed property, no curve | none handed out |
| Godot | none; a bus's one output | none | a compressor's sidechain bus | none | none | none handed out |

### 24.11 The peers' parameter curves and kinds (2026-12-27; AUD-30's second part, step 6d)

From the pages § 24.10 read, `.scratch/aud30-mix/peers/` and, for Wwise's enumerations, `.scratch/aud30-step5e/peers/`.

- **What joins two points of a curve.**
  - **FMOD Studio:** a curve is a line graph through points, a value of the property for each value of the parameter, and
    each stretch between two points can be bent by a handle ("the diamond shape handles allow the line's curve to be
    adjusted", glossary 28.16). A volume is in dB and a pitch in semitones.
  - **Wwise:** each point names the shape of the stretch after it, `AkCurveInterpolation`: linear by default, three
    bends each way, two S shapes and a constant, a step (`AkEnums.h` 187 to 203).
  - **Unreal:** a modulation patch's input takes one curve over its whole range, a preset such as linear or a sine, a
    shared curve asset, or a custom one drawn in its curve editor (modulation reference, Inputs > Curve Type).
  - **Unity and Godot:** none. An exposed mixer parameter is set to its property's own value.
  - *Straight stretches for a bend:* a cube's bend over 40 dB, Wwise's strongest by its name, takes six to stay within
    half a dB of it (worked here).
- **Several curves on one property:** FMOD combines them, and does not say how; Unreal's Volume values add in dB.
- **Kinds:** FMOD's are continuous, a float; discrete, a whole number; and labelled, a discrete one with a name for each
  value, set by name or number (`setParameterByNameWithLabel`), its automation read at whole values alone. A labelled
  one's range "is automatically derived from its labels, and is always 0 to n"; a label looked up by a set is matched
  with its case, and one not found is `FMOD_ERR_EVENT_NOTFOUND`. What a seek modulator does to a discrete one, no page
  read here says. FMOD's user parameters may also have a velocity, units a second it moves at unasked. Wwise's game
  parameter is a float, and what goes by name is its switches, a game object's, and its states, global. Unreal's control
  bus is a float from 0 to 1.
- **A value reached over time:** FMOD's seek modulator, a rate in parts of the parameter's range a second up to 25, or
  instant, one rate or one up and one down, its default not given, and skipped where a call asks (`ignoreseekspeed`);
  Wwise's `SetRTPCValue` takes a duration and a shape for one change.

### 24.12 The rest of spatial sound, as the peers have it (2026-12-30; AUD-30's second part, step 7, decision 134)

From the pages and sources §§ 24.9 and 24.10 saved: `.scratch/aud30-step5e/peers/` and `.scratch/aud30-mix/peers/`,
miniaudio's `third_party/miniaudio/miniaudio.h`, and Godot's `audio_stream_player_3d.cpp` at `1d0a6fe`. Unread: how
FMOD's panner turns a sound size into an extent, Wwise's page of its spread curve and what its default is, and Unreal's
own blend inside its non-spatialized radius, whose page says "interpolated".

- **A near sound's width.**
  - **FMOD Studio's spatializer narrows by default.** Its envelopment is *Auto*, which "sets min extent to 0 degrees and
    sets sound size to twice the spatializer's min distance property, and is usually sufficient to prevent event
    instances from suddenly 'flipping' from one side of the listener to the other when they pass the listener at close
    range"; *User* takes a sound size and a least extent, and *Off* neither. Core's pan DSP has the same three.
  - **Wwise's runtime widens a sound by its height by default:** `AkBehavioralPositioningData::enableHeightSpread`, true
    at its make, gives a sound placed onto speakers in a plane "a minimum spread value based on their elevation angle,
    equal to sin(elevation)\*\*2" (`AkCommonDefs.h` 263 and 273). A sound's spread, 0 to 1, is a value of its own beside
    it.
  - **Unreal** has a non-spatialized radius, set for each attenuation: within it a sound goes from placed to unplaced,
    "ending with a 100% bleed at the sound's origin", for "preventing sudden, and jarring jumps in the spatial position of
    a sound when close to the source", with a start, an end and a way to map it to the speakers.
  - **Unity**'s spread is an angle, 0 by default, or a curve by distance, for a stereo or multichannel sound's channels.
  - **Godot** and **miniaudio** have neither. Godot's stereo pan is of the direction on the listener's plane, its height
    left out, as Web Audio's azimuth is; miniaudio's is each speaker's dot product with the direction in space, so a
    sound below is near the middle by that alone, and one at the listener's side is not.
  - **What each rule does to a footstep,** worked with this package's pan law and a pan narrowed in proportion
    (right less left, each 1.6 m below the ears):

    | | no rule | nearness, twice a reference distance of 1 | height | both |
    |---|---|---|---|---|
    | the listener's own foot, 0.2 m aside | the right alone | 16.3 dB | 0.2 dB | 0.2 dB |
    | another's, 1 m to the right | the right alone | 27.0 dB | 4.0 dB | 3.7 dB |
    | another's, 2 m to the right | the right alone | the right alone | 10.0 dB | 10.0 dB |
    | a voice at the ears' height, 0.5 m to the right | the right alone | 3.5 dB | the right alone | 3.5 dB |

    Nearness alone, as AUD-60 was filed, does not answer the footstep it was filed for: the foot is 1.6 m away.
- **The distance models past `maxDistance`.** FMOD's inverse "stops attenuating" there, and its inverse tapered falls to
  silence at it; miniaudio clamps every model's distance to its two bounds (`ma_attenuation_inverse` and its two others);
  Unity's logarithmic one ignores it; Godot multiplies by `1 − d / max_distance`. A curve: FMOD Core's points or callback,
  Unity's drawn over the distance, Wwise's and Unreal's, each by a designer.
- **Cones.** FMOD's inside and outside angles and an outside volume, 360°, 360° and 1, linear between the angles; miniaudio's
  the same three, linear in the angle's cosine, for a sound and for the listener; Godot's one angle, 45°, past which its
  filter takes 12 dB more, off by default. Unreal has a cone only as a shape its distance is measured from. Web Audio's
  `coneInnerAngle`, `coneOuterAngle` and `coneOuterGain` are 360, 360 and 0, linear in the angle.
- **Air absorption.** Godot's is on by default: a high shelf at 5 kHz, as deep as −24 dB as the distance's gain falls.
  Unreal's is off by default: a low-pass and a high-pass, each between two cutoffs over two distances, on a log scale
  where asked. FMOD Core's distance filter, a band-pass, is off unless the system is made with it. Unity's is a low-pass
  component's curve by distance.
- **Occlusion.** Unreal's is a trace the engine makes, then a low-pass cutoff, a volume and a time to move between; FMOD's
  Core takes a direct and a reverb factor from 0 to 1, from the program or its own geometry; Unity and Godot have none.
- **Doppler.** By OpenAL's formula in miniaudio, `(c − k·v_l) / (c − k·v_s)`, `c` 343.3 and `k` 1 by default. FMOD Core's
  level is 0 to 5 and 1 by default; Unity's level is a source's, 0 none. Godot's tracking is off by default, its speed of
  sound 343, its ratio held within 1/8 and 8. Unreal's is a node of a sound cue. FMOD Core does none with more than one
  listener, and Studio takes the closest's.
- **Several listeners.** miniaudio's sound is heard by the closest, or by one it is pinned to. FMOD Studio's gain is the
  closest's and its pan every listener's in range, each weighed by how near it is, with a weight a listener and a mask an
  event; its automatic parameters are the closest's. Godot takes, speaker by speaker, the loudest of its listeners'.
  Unity has one.
- **Head-relative.** FMOD's `FMOD_3D_HEADRELATIVE` and miniaudio's `ma_positioning_relative`: a sound's position is measured
  from the listener, turning with it.
