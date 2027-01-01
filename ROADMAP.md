# @kama/audio roadmap

**The order of work, and nothing else.** One row per item: what it is, and a link to its reasoning in
[ROADMAP_DETAIL.md](ROADMAP_DETAIL.md) or in [AGENTS.audio.md](AGENTS.audio.md) § Decided.
- Every feature the library will have, with its rungs, status, test and budget, is [FEATURES.md](FEATURES.md).
- What the library is, as each piece lands, is [SPEC.md](SPEC.md).
- The history is the git log.

> **Keep this file short.** `tools/check-roadmap.sh` holds the split, as `@kama/graphics`' guard does:
> - a line ceiling, and a ceiling per row;
> - every detail section scheduled by a row;
> - every id valid.
>
> **`AUD-<n>` is a permanent id, not a position.** It is assigned once, from the counter below, which the same edit
> bumps. It is never reused or renumbered, and a shipped row's id retires with it.

**Next id: AUD-67**

**The order is by example** (decision 28, 2026-11-15: "sounds good to me so far", so it may change). Each slice is what one of the library's examples needs, built depth-first on
the web and natively, and every example is a test. The parts that areas 2 to 4 decided are built by the first slice
that needs each ([§ The parts](#the-parts)).

## NOW: a game's sounds, an fps's first

The first slice, `examples/loop`, has shipped: its record is [SPEC.md](SPEC.md) and the log. The two costs its profile
found (decision 99) are fixed, and its render's work is held as the instructions it executes (2026-12-16). The second
slice is in two parts (decision 62): the sounds an fps needs, which kyoten's audio module binds, are built, held by
`examples/sfx`'s first form (2026-12-19); the rest was laid out voices first on 2026-12-19 (decision 114), and its
first two steps are built, a source that starts again and the mixer's voices on voice nodes made once (2026-12-21). A
start, an end and an update cost what they change, at any capacity declared (2026-12-21). A live run is held to its
rebuild update for update, through the lower tier's held flush (2026-12-21). Its third step is built: a sound's loop,
and virtual voices, each sound choosing where its voices come back, held by a bed in sfx's scene that goes virtual far
off and comes back where its clock says (2026-12-23).

| id | item | why |
|---|---|---|
| AUD-30 | *First part built, second claimed: the Mac, 2026-12-19* **A game's sounds**: the upper tier's sounds, variations, voices, stealing, buses, sends and ducking; emitters and a listener with panning and HRTF; Vorbis and Opus; the voices' resampling; a streamed bed; the reverbs. In two parts, an fps's sounds first (decision 62) | [detail](ROADMAP_DETAIL.md#sfx) |

## NEXT: a slice per example

| id | item | why |
|---|---|---|
| AUD-31 | **Adaptive music**: a tempo and bar clock, quantized starts, transitions, playlists, layers and stingers, exact seeks, gapless hand-offs, and snapshots | [detail](ROADMAP_DETAIL.md#music) |
| AUD-32 | **Voice chat**: the microphone with the platform's echo cancellation, a tap to the program, Opus encoded, a source the program feeds, voice activity, and the output as a media stream on the web | [detail](ROADMAP_DETAIL.md#voice) |
| AUD-33 | **Spatial sound on a standalone headset**: Ambisonics turned by the head's pose, natively on Android and on WebXR | [detail](ROADMAP_DETAIL.md#headset) |
| AUD-34 | **A synth on MIDI**: oscillators, noise, envelopes and modulators, a-rate parameters, the waveshaper and modulation effects, polyphony, MIDI in as stamped frames, and a program's processor registered by name | [detail](ROADMAP_DETAIL.md#synth) |
| AUD-35 | **A multitrack session**: tracks as clip players with inserts, faders, sends and sidechains; latency compensation; EQ, the limiter and dither; loudness and true peak; recording; render workers; and a bounce | [detail](ROADMAP_DETAIL.md#session) |

## LATER: the state of the art, as programs ask

| id | item | why |
|---|---|---|
| AUD-19 | **Reading SOFA at run time**, a module a program opts into, natively and on the web: libmysofa, converted in memory into the same table | [decision 22](AGENTS.audio.md#decided) |
| AUD-20 | **Geometric acoustics, a later tier**: triangles with acoustic materials and a ray-tracing contract the program fills; occlusion and transmission by ray casts, a reverb from the room, pathing around corners, convolution reflections. Its own probe, Steam Audio the reference | [decision 20](AGENTS.audio.md#decided) |
| AUD-36 | **Audio objects and height beds**: 7.1.4 and object output through each platform's spatial audio | [detail](ROADMAP_DETAIL.md#objects) |
| AUD-37 | **Haptics from sound**: a controller's or a headset's vibration as a bus | [detail](ROADMAP_DETAIL.md#haptics) |
| AUD-38 | **kama in place of the vendored C**, behind each seam, once it measures equal: a kama FFT for pffft, kama device backends for miniaudio, a kama rung for libsamplerate | [detail](ROADMAP_DETAIL.md#kama-native) |

## ALONGSIDE

| id | item | why |
|---|---|---|
| AUD-41 | **A page whose first stream Firefox lost**: measure whether making the page's contexts anew gets a working stream, and how long a start that never runs takes to tell from a page waiting for its gesture; then decide whether `WebAudioDevice` detects it and remakes its context | [detail](ROADMAP_DETAIL.md#lost-stream) |
| AUD-42 | **A buffer the far side had no room for, reported per buffer**: on the page route, the refusal named on the way back and a read a program learns it from, its shape decided once FMOD's, Wwise's and Web Audio's error surfaces are read at their source. Until then it is refused and counted, its sources silent | [decision 76](AGENTS.audio.md#decided) |
| AUD-47 | **A change heard from where it lands**: a ramp, a target or a hold from the quantum its command lands in, replacing later events, as decision 107's fade; a smoothing time each parameter keeps for its sets; each flush's landing frame reported back. Before AUD-30's buses | [decision 108](AGENTS.audio.md#decided) · [detail](ROADMAP_DETAIL.md#landing) |
| AUD-46 | **Two threads' times on the web**: the page's and the worker's `emscripten_get_now()`, each `timeOrigin + performance.now()`, agree only to float64's 256 ns at epoch scale and the browser's timer, so the errors case once saw an event a step before its window. Decide the bound such times are held to, or one clock for both | [the gate, 2026-12-16](AGENTS.audio.md#where-things-stand) |
| AUD-57 | **A record's settings checked with no mixer**: `SoundRecord` and `BusRecord` answer what `fromRecord` would refuse of their own values, naming the field, so a build tool refuses a negative level or a fade that is no number where the record is written, and a program can say which setting it was | [decision 127](AGENTS.audio.md#decided) |
| AUD-62 | **A voice's cutoff by a game parameter**: a sound's curve over its filter's cutoff, as its level's and its pitch's are, so one facing away or far under water is duller as well as quieter | [decision 135](AGENTS.audio.md#decided) |
| AUD-65 | **An output for each listener**: two players on one machine with a headset each, every listener's mix sent to a device of its own, as Wwise ties a listener to an output. After choosing the device (AUD-30's step 12); on the web, where `setSinkId` is | [step 7g](ROADMAP_DETAIL.md#sfx) |
| AUD-63 | **The direct sound occluded alone**: an occlusion on what a voice sends straight on and another on what it sends to a reverb, FMOD's direct and reverb factors, so a sound round a corner keeps its room. With the reverbs (AUD-30's step 10) | [decision 135](AGENTS.audio.md#decided) |
| AUD-66 | *Claimed: the Mac, 2027-01-01.* **What kama 0.9.1523 costs the package**: CI on `c9b89c0` is 3.7 to 10.3 KB of web code over its records, and 2.4 % of the loop's instructions. Found by function, fixed here or filed with kama, then recorded; and the browser legs run, which no runner has | [the gate](AGENTS.audio.md#where-things-stand) |
| AUD-59 | **A page that leaves out the mixer it never runs**: on the page route the engine runs in the worklet, yet the page's build links it too, so a player downloads it twice. Measured first: what `examples/loop`'s page wasm, 106,737 B of its 183,203 B, saves without it, and what a page that also renders offline keeps | [decisions 71 to 75](AGENTS.audio.md#decided) |

<a id="the-parts"></a>
## The parts: what areas 2 to 4 decided, by the slice that first builds each

| id | item | why |
|---|---|---|
| AUD-1 | **The command protocol**: flat, typed commands on one ordered ring per context, each applied in the quantum it lands, a call's time inside it as an int64 frame its node keeps; a flush published whole, by the shared ring or one transferred buffer; the backlog bounded, an error past it; late calls counted; replay offline | [decisions 7, 8, 32, 33](AGENTS.audio.md#decided) · AUD-35 |
| AUD-3 | **The way back**: an event ring sized from the slot capacity (a sound's end, a slot freed, an error, a block handed back), and snapshots of meters and the playhead, all read in `update()` | [decision 9](AGENTS.audio.md#decided) · AUD-30 |
| AUD-5 | **`update()`**: the upper tier's home on the program's thread. It polls the way back and turns the upper tier's decisions into stamped lower-tier commands | [decision 10](AGENTS.audio.md#decided) · AUD-30 |
| AUD-6 | **`AudioWorkletProcessor` as a contract**: a `@noheap` `process`, a render callback typed `@noheap @noparks`, processors built and dropped on the program's side, and the web's quantum natively behind a FIFO | [decision 11](AGENTS.audio.md#decided) · AUD-34 |
| AUD-8 | **Processors registered by name**: a factory per type over plain-data options, run on the program's side with shared memory and in the worklet's instance without | [decision 13](AGENTS.audio.md#decided) · AUD-34 |
| AUD-10 | **Starting**: the page-side unlock on the first gesture, the context's states in `update()`, and iOS's audio session as an option | [decision 16](AGENTS.audio.md#decided) · asked |
| AUD-11 | **The native device layer**: miniaudio vendored (its device layer only, frameworks linked on Apple), device added and removed events from each OS, the custom-backend seam for a console's package, offline rendering for tests | [decision 17](AGENTS.audio.md#decided) · AUD-30, asked |
| AUD-12 | **Input**: a media-stream source node on the web, a capture or duplex device natively, echo cancellation from the OS's voice processing where it has one | [decision 18](AGENTS.audio.md#decided) · AUD-32 |
| AUD-13 | **Render workers natively**: a declared count, real-time threads joined to the device's workgroup (MMCSS, rtkit elsewhere), woken by a semaphore, summed in a fixed order | [decision 19](AGENTS.audio.md#decided) · AUD-35 |
| AUD-15 | **Spatial sound's core, in kama on both legs**: equal-power panning; HRTF binaural (four HRIRs blended, minimum phase with onsets, partitioned FFT convolution, crossfaded); Ambisonics (encoded, rotated by the head, decoded binaurally once); the room's inputs | [decision 20](AGENTS.audio.md#decided) · AUD-30 |
| AUD-16 | **pffft vendored through the C seam** as the core's FFT, its FFTPACK notice kept, built with `-ffp-contract=off`, its twiddles computed in double and rounded once to float; its SSE path compared with NEON's and wasm's on the Windows box first | [decisions 21, 26](AGENTS.audio.md#decided) · AUD-30 |
| AUD-17 | **The HRTF converter**, the package's build tool: any SOFA set to the compact table (the regular grid, minimum phase with onsets, MagLS SH HRIRs), another grid resampled onto one | [decision 22](AGENTS.audio.md#decided) · AUD-30 |
| AUD-18 | **The default HRTF set**: SADIE II's D1 (KU100) at 2°, 64 taps and float16, about 1 MB, its citation in the package's notices | [decision 22](AGENTS.audio.md#decided) · AUD-30 |
| AUD-21 | **The decoders and containers on every leg**, each a flag a program turns on: WAV in kama (built); dr_flac, dr_mp3, stb_vorbis and libopus in the C seam; libogg, nestegg and minimp4; each container's priming trimmed; a polled decode at the file's own rate | [decisions 23, 83 to 86](AGENTS.audio.md#decided) · AUD-30 |
| AUD-22 | **AAC through the platform**: WebCodecs on the web, fed by the package's MP4 reader, which trims the edit list's priming; AudioToolbox and Media Foundation natively. Documented as the one codec whose samples differ between legs | [decision 23](AGENTS.audio.md#decided) · asked |
| AUD-23 | **The voices' resampling ladder, in kama**: linear, cubic, and band-limited interpolation at 8, 16 and 32 zero crossings (the cutoff following the pitch), a fractional read position and a ratio per frame; a polyphase bank and SIMD. Its band-limited rung is built at a fixed ratio, for the device's rate natively | [decisions 24, 54](AGENTS.audio.md#decided) · AUD-30 |
| AUD-24 | **libsamplerate's best vendored behind the package's seam** for converting a whole buffer (at load, in a bounce, or by a tool at authoring, decision 86); replaceable by a kama rung measured at 140 dB or better | [decision 24](AGENTS.audio.md#decided) · AUD-30 |
| AUD-25 | **Streams**: one decode step for our decoders, on a decode thread natively, a Wasm Worker on the shared route, and a decode Worker on the page route paced by the worklet's read count; each stream's ring a declared capacity; prepared, then started, stopped and handed off on stamped frames | [decision 25](AGENTS.audio.md#decided) · AUD-30 |
| AUD-26 | **Exact seeks and loops**: each codec's pre-roll measured and decoded before the target (Opus: 1 s), a seek as a second stream handed off on a stamped frame; a loop back to the start exact, a loop point mid-file by the exact seek | [decision 25](AGENTS.audio.md#decided) · AUD-31 |
| AUD-27 | **A stream's bytes and AAC streams**: the compressed bytes through the package's source, whole in memory or read in chunks (a file natively, a fetch's body on the web) through each decoder's callbacks; AAC streams through the platform's decoder in the same decode step | [decisions 23, 25](AGENTS.audio.md#decided) · AUD-30 |
| AUD-28 | **The convolution reverb**: a non-uniform partitioned convolution in kama on every leg, a 128-frame head and longer stages spread over the quanta before they are due, staggered; the layout from the response's length; natively the tail optionally on render workers | [decision 26](AGENTS.audio.md#decided) · AUD-30 |
| AUD-51 | **The engine's block, the program's setting**, 128 frames by default: every block and each row's cost sized from it, the goldens held at 128. its first row retired with the loop without it; a session at a 32-frame device period, or a graph spreading its work over 512, asks for it | [decision 15](AGENTS.audio.md#decided) · AUD-35 |
| AUD-40 | *Claimed: the Mac, 2026-12-10, its Linux half* **The OS's output clock on Windows and Linux**, in place of the callback's entry: WASAPI's `IAudioClock::GetPosition` with its QPC time, built and measured on the Windows box; PulseAudio's timing info or ALSA's `snd_pcm_status`, on a Linux machine; each with its underrun count | [decision 60](AGENTS.audio.md#decided) · AUD-30 |
