# @kama/audio — what is true in THIS repo

The two generated files carry the general rules: `AGENTS.md` is the language, and `AGENTS.package.md` is the half a
publishable library needs. `kama agents install` writes both, and a re-install rewrites them, so they are **not**
hand-edited. This file is the project-specific third, and it is the one to edit.

## What this is

**An audio library for kama, on the browser's Web Audio and the same API natively:** playback, mixing, effects and
spatial sound. It names no engine concept, so a tool, an editor, a product or a game can use it. In the owner's words
(2026-11-13): "Then other apps can use the same audio engine." And on the Mac, the same day: "This will be a general
purpose audio package that can be used in DAWs and Kyoten game engine or any other application … it should be low
overhead on web by using the state of the art native web API for the purpose. Then the native side will be abstracted
by the same interface." So the bar is two at once: what a DAW's engine and a game's middleware do, and the least
overhead the web allows.

It is the audio half of kyoten's rule that each engine module is built on a general-purpose library (kyoten's
`../kyoten/docs/design/architecture.md` § Decided, 2026-11-02), as `@kama/graphics` is for rendering. Its first users:
- **cosmic-forge**, whose page cannot play a loop exact to the sample through an `<audio>` element (its
  `../cosmic-forge/docs/KAMA_GAPS.md` CF-24);
- **kyoten's audio module** (kyoten's KYR-15), which binds kyoten's components and phases to it;
- later, **kyoten's DAW tool** (KYR-35).

## Where things stand

**Seeded on 2026-11-13 with `kama seed` on kama 0.9.938+g94365be5 (kyoten's pin). The design pass is done
(2026-11-15): areas 1 to 5 are decided (§ Decided, 1 to 30), and so are the first slice's module cut (31) and its
command protocol's timing (32 and 33), its slots (34 and 35), the program's memory (36), the offline render (37),
where a node's samples live (38), the first source (39), `AudioParam`'s timeline (40 to 43), a buffer's samples
(44 and 45), the buffer player's reader and the loop seam's test (46 and 47), how a buffer is written (48), the loop's
edges (49 and 50), a curve's end (51), `disconnect`'s names (52), the real-time context's device (53), its rate (54), how its snapshot crosses (55), how it holds its device (56), how its state is learned (57), its output timestamp's form (58), how a device's timestamp and underruns are learned (59), where a native device learns them (60), the gate's real output (61), AUD-30's two parts (62), what the web's page publishes (63), the gate's browser leg (64), how an unstamped callback is placed (65), a web close and the worklet's stack (66), `latencyHint`'s place (67), the worklet's stack's size (68), its stack in a pthreads build (69), which devices the unlock resumes (70), the page route's link (71), way back (72), buffers (73), instance (74), gate leg (75) and a copy refused (76), the output timestamp held to the render (77), AUD-40's Linux half now (78), the virtual outputs' rate bound (79), a close after the start (80), posts only with a buffer in hand (81), the null device's live case holding its wiring exactly (82), each codec a flag a program turns on (83), WAV read in kama (84), a decode polled as a request (85), a decoded buffer keeping its file's rate (86), the
real-output leg's latency held at its longest reading (87), `examples/loop`'s WAV (88), live legs (89) and shared
budget (90), CI's browser leg on fake outputs (91), the loop's web legs on them (92), the stalls' ceiling left out on
a virtual output (93), the page route's two real-time checks left out on Firefox's mock (94), a worklet's instance
carrying none of the program's files (95), the loop's player measured on both web routes (96), its volume (97), its
memory held and its times compared (98), its costs recorded with their causes (99), the loader that picks a web route
(100), a device's errors with their cause (101), a second thread's start held to its own bound (102), the upper tier's
voices, stealing, limit and variations (103), its mixer, emitters, fade and levels (104), a node's parameters past
two (105) and its attributes (106), a stop's fade (107), a parameter's change from now (108), a bus's glide (109), the listener's mover (110), a start reported (111), a hitch held on the context's clock (112), a source's playhead and pause (113), AUD-30's second part voices first (114), a source that starts again (115), virtual voices (116), the order kept between quanta (117), placement as a 2D-to-3D level (118), a voice in one node (119), the work of a quantum following what changed (120) and spare voice nodes for voices fading out (121),** on the evidence in [RESEARCH.md](RESEARCH.md), measured where it could be.
This repository's documents, each to one purpose:
- [FEATURES.md](FEATURES.md) is every feature the library will have, with its rungs, status, example, test and budget
  (decision 27);
- [ROADMAP.md](ROADMAP.md) is the order, by example (decision 28), and [ROADMAP_DETAIL.md](ROADMAP_DETAIL.md) its
  reasoning;
- [SPEC.md](SPEC.md) is what is built.

**AUD-30's first part, the sounds an fps needs, is built** (2026-12-16 to 19; ROADMAP.md § NOW; decision 62): sounds and
their variations, voices with limits and stealing, priority, buses, and an emitter and a listener with equal-power
panning and distance attenuation, which kyoten's audio module binds. Its questions were answered and it was laid out on
2026-12-16 (decisions 103 and 104; ROADMAP_DETAIL.md § AUD-30): a `Mixer` owns its context and runs it in one
`update()`; a voice is a value id safe when stale, an emitter, a bus and a sound counted resources; a limit steals the
lowest priority then the quietest, a context holds 64 voices, a voice cut short fades over 10 ms, a sound never plays
the same variation twice running, and levels are linear gains; a node's parameters past two come from a declared pool
(decision 105), and its attributes are parameters from that pool, set at once and never automated (decision 106). It was
built test-first: the pool, the lower tier's `PannerNode`, its parameters and attributes, `AudioListener`, and the
panner's render, `"equalpower"` and the three distance models, were built on 2026-12-16 (SPEC.md § Space: the panner and
the listener), and a start at 0, Web Audio's "now", never counted late; then `audio::sound`: its `Mixer`, `Sound`,
plays, stops with a fade, limits and stealing (steps 1 to 3, 2026-12-16), and the picks drawn from the mixer's seed, a
play's random pitch and volume, and `Oldest` (step 4, 2026-12-18), and buses under the master, each level gliding over
10 ms, a voice weighed through them when the mixer steals (step 5, decision 109, 2026-12-18), emitters and placed plays,
the listener moved by the mixer, and a steal weighing distance (step 6, decision 110, 2026-12-18), and each source's
start reported, and `examples/sfx`'s first form, offline to its golden on every leg and live natively and on both web
routes, held bit for bit to its scene rebuilt from where each play started, its player, its player's web code held to
its record, its costs measured, the scene's instructions counted on CI's Linux job, and the first part's FEATURES rows
measured by it (step 7, decision 111, 2026-12-18 and 19), with CI's macOS job's fix: a voice freed keeps its start until
its slot is freed again, an ended source is silent, and a scene played late is held whole, and the hitched run held to
what a hitch makes, on the wall clock and the context's own (decision 112, 2026-12-19); and AUD-47's first three parts,
a hold, a ramp and a target from now, each begun where its command lands, the program side placing it there once the
snapshot says, and each parameter's smoothing time, which makes its `setValue` a ramp from now (decision 108,
2026-12-18). **The second part** was laid out voices first on 2026-12-19 (decisions 114 to 116; ROADMAP_DETAIL.md §
AUD-30), and its step 1 is built: a buffer source that starts again once its end is read, its buffer set whenever it is
not playing (AUD-50's step 1, decision 115, 2026-12-19); and step 2, the voice pool, was laid out, measured and decided
on 2026-12-20 (decisions 117 to 121): the engine keeps its order between quanta, a voice's placement is a 2D-to-3D level
inside it, a real voice is one node past Web Audio's, the mixer making one for each at its make, the work of a quantum
and of an update follows what changed, and voices fading out play on spare nodes, declared. A start, an end and the
mixer's update cost what they change at any capacity declared (AUD-53, 2026-12-21): a start finds its buffer through an
index of its samples' address (decision 123), the lifetime walk runs only for a released node and over the released
nodes, and an update visits only the voices and voice nodes with work. Its steps 3 to 6 are built since: virtual voices,
a cooldown and sounds as data, the lower tier's effects, and the mix, its sends, keys, snapshots and game parameters
(decisions 126 to 133, 2026-12-22 to 28), which sfx's scene uses. Its step 7, the rest of spatial sound, was laid out
in eight parts on 2026-12-30 (decision 134), and its first seven are built: a placed sound narrowed near the listener and
above or below it; the listening bench, `examples/bench`, whose page an ear judges such defaults by; a voice held at
its `maxDistance` by every distance model, a curve by distance beside it; Web Audio's cones, an emitter facing one way; and
one low-pass a voice, for the highs the air takes and for what stands in the way (decision 135); a pitch that bends as a sound
passes (decision 137); and several listeners, and sounds fixed to the head (decision 138). The owner heard the first five
on the bench on 2026-12-30, and two defaults changed by it: a sound at a side is never in one ear alone (decision 136). AUD-43 to AUD-45 shipped on 2026-12-16. **It is on
kyoten's next pin since 2027-01-01,** 0.9.1523, past kama's `const` rules (AUD-64), and KAMA_GAPS.md's KAUD-22 is closed. 0.1.0 is on the registry (AUD-39,
2026-12-28); 0.2.0 is on `main`, not published, with what kyoten's audio module asked for (AUD-56, `decodeSamples` and
`BusRecord`). **That module plays through the package since 2026-12-28** (kyoten's KYR-15), so an API it uses moves with a
commit there: it names `Mixer`, `Sound.fromRecord`, `Emitter`, `Bus`, `WebAudioDevice` and `MiniaudioDevice`.

**AUD-29, a sample-exact loop, the first slice, shipped on 2026-12-15,** built test-first, depth-first, on the web and
natively. What it built is SPEC.md; how, session by session, follows.
- **Built** ([SPEC.md](SPEC.md)):
  - on 2026-11-15:
    - the modules' first cut (decision 31);
    - AUD-1's two halves: `audio::rt::Ring`, which publishes a batch with one release store (`stage`, `publish`), and
      `audio::rt::Backlog` in front of it, which flushes what the ring has room for and counts its two high-water marks.
      Both refuse a make with `audio::rt::CapacityError`;
    - the tests program (`tests/`, one program), with its second-thread harness in `tests/src/crossing.kama`;
    - the gate, `tools/test.sh`: the guards, `kama check`, then the tests natively and on wasm under node.
  - on 2026-11-17:
    - **AUD-2's slot table, `audio::rt::SlotTable`** (decisions 4, 34 and 35), beside `Slots` in `src/rt/ring.kama`,
      with its 15 `slots` cases in `tests/src/slots_tests.kama`, each seen red against a stub first. An id is the slot
      in the low 32 bits and the generation in the high 32, read by `audio::rt::slotOf` and `generationOf`.
      Generations start at 1, so no live id is 0;
    - every wasm leg in debug and release, the release held to Closure (kama 0.9.966's KR-289; kyoten's rendering.md
      § Decided, 2026-11-17).
  - on 2026-11-18, **AUD-2's counted handle with the first node** (decisions 4, 34, 35 and 36):
    - `audio::AudioMemory` (`src/memory.kama`), the program's memory as a user pointer and three callbacks, ready-made
      for the global heap and an std `Arena`;
    - `audio::OfflineAudioContext` and its options, the `audio::BaseAudioContext` contract and `audio::AudioError`
      (`src/context.kama`);
    - `audio::GainNode` (`src/gain.kama`);
    - the internal module `audio::graph` (`src/graph/graph.kama`): `ContextState`, the slot table and the context's
      properties in one `Shared` made by `try new`, and `NodeHold`, which counts the row on a copy and at a drop;
    - its 11 `nodes` cases (`tests/src/nodes_tests.kama`), each seen red against a stub or a mutation first. The tests
      program hands the package its own allocator as callbacks, and counts its global heap (`tests/src/heap.kama`).
  - on 2026-11-18, **AUD-1's first commands over the handle** (decisions 7, 8, 33 and 35; SPEC.md § The commands):
    - `audio::graph::Command`, a kama enum whose variants carry only numbers: `Made(node, kind)` with `NodeKind`
      (`Gain`), and `Release(node)`. It is 24 bytes, so it crosses as its bytes, and the audio side applies it by name;
    - `ContextState` holds the backlog and the command ring beside the table. Its `flush()` stages the backlog, then,
      once the backlog has drained, the due releases while the ring has room, and publishes everything with one store;
    - `GainNode.make` sends its make. A full backlog answers `AudioError::TooManyCommands`, checked before a row is
      taken, so nothing changes;
    - `OfflineAudioContextOptions` declares `ringCapacity` and `backlogCapacity`. `audio::graph::stateFrom` draws the
      four parts in order, and gives back every part taken before a refusal;
    - `audio::rt::Ring.room()` and `audio::rt::Backlog.stageInto(ring:)`;
    - 8 `commands` cases (`tests/src/commands_tests.kama`), one each for the room and the move, and 4 `nodes` cases
      sharpened, each seen red against a stub first but the defaults'.
  - on 2026-11-18, **the audio side and the way back's first report** (AUD-1, AUD-2 and AUD-3; decisions 4, 5, 9, 32,
    34 and 35; SPEC.md § The slots and § The audio side and the way back):
    - `audio::rt::SlotArray`, the audio side's half of the slots: a value put at the slot an id names, read and removed
      only at the generation it was put at, beside `SlotTable` in `src/rt/ring.kama`, with its 12 `slot array` cases
      (`tests/src/slot_array_tests.kama`);
    - `audio::graph::Engine` (`src/graph/engine.kama`): a render quantum drains the command ring at its top, applies
      every command in order, and publishes its reports on the way back with one store. A released gain, having no
      input, is freed at once and reported as `Event::Freed`. A command it cannot apply is refused and counted;
    - the way back, a `Ring<Event>` of the node capacity, and `ContextState.poll()`, which reads it and frees each
      reported row in the table. A context now draws six parts;
    - 9 `audio side` cases (`tests/src/audio_side_tests.kama`) and 3 `nodes` cases sharpened to six parts, each seen
      red against a stub first, or, for the last two audio side cases, against the mutation each was written for.
  - on 2026-11-18, **`connect()` and the lifetime rule** (AUD-1 and AUD-2; decisions 3, 4, 6, 8 and 34; SPEC.md
    § Connections):
    - `audio::store`, an internal module holding `Slots`, moved out of `src/rt/ring.kama` so `audio::graph`'s parts take
      their storage the same way;
    - `SlotArray.set(id:, value:)` and `idAt(slot:)`, for the walk;
    - `audio::AudioNode`, the contract every node implements, with `connect(destination:)`; `AudioError::InvalidAccess`
      and `TooManyConnections`; `OfflineAudioContextOptions.connectionCapacity`, 4,096 by default;
    - `audio::graph::Connections` (`src/graph/connections.kama`), held by each side; the engine's lifetime walk, which
      keeps a released node while a node that can sound feeds it and frees a released cycle nothing feeds. A context
      draws eleven parts;
    - 16 `connect` cases (`tests/src/connect_tests.kama`), 2 `slot array` cases and 4 `nodes` cases sharpened, each
      seen red against a stub first, or, for the last two connect cases, against the mutations they were written for.

  - on 2026-11-19, **the offline render's first slice** (decision 37; AUD-29, AUD-5 and AUD-9; SPEC.md § The offline
    render):
    - `OfflineAudioContext.startRendering()`, answering an `audio::RenderRequest`, and `update()`, which flushes, renders
      whole quanta up to the new `framesPerUpdate` and reads the way back; `RenderRequest.poll()`, answering
      `audio::RenderStatus`;
    - `audio::AudioBuffer`, a counted resource over `audio::graph::Samples`, with Web Audio's `copyFromChannel`;
      `AudioError::InvalidState` and `IndexSize`; the engine's block, silence until a node renders into it; the output
      a declared part, fourteen in all;
    - `audio::store::Slots` refusing a capacity whose bytes overflow a `usize` as `OutOfMemory`: a ring of 2^62 had been
      made over 0 bytes;
    - 12 `render` cases (`tests/src/render_tests.kama`), 1 `command-ring` case and 4 `nodes` cases sharpened, each seen
      red against a stub first but the start's, or, for the last three render cases, against the mutations they were
      written for. The tests' allocator now poisons every block it hands out.

  - on 2026-11-19, **suspending and resuming a render** (decision 37, with decisions 3 and 6; SPEC.md § The offline
    render):
    - `OfflineAudioContext.suspend(suspendTime:)`, `resume()` and `currentTime()`; `RenderStatus::Suspended`;
      `OfflineAudioContextOptions.suspendCapacity` and `AudioError::TooManySuspends`; the suspends a declared part, the
      fifteenth;
    - decision 3's one rounding rule, `audio::graph::frameAt`, its first use;
    - 12 `suspend` cases (`tests/src/suspend_tests.kama`) and 4 `nodes` cases sharpened, each seen red against a stub
      first, or, for the two at each quantum's first frame after its start, against the rule they were written for.
      The first build reported pending where a suspend's frame was reached on an update's last quantum: the render now
      checks after each quantum.

  - on 2026-11-19, **the destination and the render's order** (decisions 3, 4, 6 and 37; SPEC.md § The destination and
    the render's order):
    - `audio::AudioDestinationNode` (`src/destination.kama`) and `destination()` on `BaseAudioContext` and
      `OfflineAudioContext`;
    - the engine's order, Web Audio's ordered node list, with every cycle muted, a sixteenth part;
    - the store's indexer skipping its division for an index in range, measured;
    - 11 `destination` cases (`tests/src/destination_tests.kama`) and 3 `nodes` cases sharpened to sixteen parts, each
      seen red against a stub first, or, for the cycles reached through their feeder, against the mutation it was
      written for.

  - on 2026-11-19, **the render over a block per node, and `ConstantSourceNode`** (decisions 38 and 39, with 3, 4 and
    32; SPEC.md § The render and the first source):
    - the engine's render: every node's block summed into the nodes it feeds, the destination's into the output, one
      channel up-mixed by the speaker rules, a silent flag per slot; `OfflineAudioContextOptions.channelCapacity`;
      eighteen parts;
    - `audio::ConstantSourceNode` and `ConstantSourceOptions` (`src/constant.kama`), `start(when:)`, a `Start`
      command carrying its frame, late starts counted, and a started source kept while it can sound;
      `AudioError::Range`;
    - 13 `constant` cases (`tests/src/constant_tests.kama`), each seen red against a stub first, or, for the last three,
      against the mutations they were written for; the `nodes`, `render` and `destination` cases sharpened;
    - `AudioNode.numberOfInputs()` and `numberOfOutputs()`, and a connect to a source refused as `IndexSize`, the
      defect the mutation pass found.

  - on 2026-11-19, **a source's stop and its end** (decisions 4, 9, 32 and 39; SPEC.md § The render and the first
    source):
    - `ConstantSourceNode.stop(when:)` and `ended()`; a `Stop` command carrying its frame; `Event::Ended` on the
      way back, kept in the row's source state; a released source freed once it ends; the way back at two reports a
      row;
    - 8 `stop` cases (`tests/src/stop_tests.kama`), each seen red against a stub first, or, for the last two, against
      the mutations they were written for.

  - on 2026-11-20, **`AudioParam` and its automation timeline** (decisions 3, 32 and 40 to 43; SPEC.md § Parameters):
    - `audio::AudioParam` (`src/param.kama`), answered by `GainNode.gain()` and `ConstantSourceNode.offset()`: `value()`,
      `setValue(value:)`, `setValueAtTime`, both ramps, `setTargetAtTime`, `cancelScheduledValues` and
      `cancelAndHoldAtTime`, a-rate, with a quantum the timeline does not change computing one value. A gain now
      multiplies its input by its gain at every frame, and a constant's output is its offset's value;
    - the pool and the one rule: `audio::graph::Timelines` (`src/graph/timelines.kama`), the program side's copy and
      the audio side's lists, and `audio::graph::Automation` (`src/graph/automation.kama`), the events' values, each
      parameter's state and Web Audio's computation; `OfflineAudioContextOptions.eventCapacity` and
      `AudioError::TooManyEvents`; seven parameter commands; twenty-five parts;
    - 14 `param` cases (`tests/src/param_tests.kama`) and 11 `param-automation` cases
      (`tests/src/automation_tests.kama`), each seen red against a stub first, or, for the unrendered node's and the
      last two automation cases, against the mutations they were written for, and the bytes case pinning what it
      measured; the `nodes` cases
      sharpened to twenty-five parts and `eventCapacity`'s default and range;
    - the same bits on every leg under `reproducible-float`: a probe's ramps, target and hold hash
      `18433848700149987868` natively and on wasm, debug and release (`.scratch/aud29-param/hash/`).

  - on 2026-11-24, **the program's buffers** (decision 44; SPEC.md § `audio::AudioBuffer`), the buffer player's first
    step, after `start(when:)` and `stop(when:)` took Web Audio's name (KAUD-11 retired):
    - `AudioBuffer.make(options:)` and `AudioBufferOptions` (`src/buffer.kama`): the samples drawn from the options'
      memory, never a context's, each 0 (`Samples.clear()`); and `copyToChannel(source:, channelNumber:,
      bufferOffset:)`;
    - Web Audio's shape ranges in one place, `audio::graph::shapeSupported` beside `Samples`, for the context and the
      buffer. Found reading it: a context with a NaN rate was made, both comparisons false for NaN. Fixed first,
      test-first, its own commit;
    - 8 `buffer` cases (`tests/src/buffer_tests.kama`), each seen red against a stub first, the two copies' against
      the make built and the copy stubbed; the `nodes` ranges case sharpened with NaN and infinite rates.
  - on 2026-11-24, **the buffer source's make, its parameters and its buffer** (decisions 4, 41 and 44; SPEC.md § The
    buffer player):
    - `audio::AudioBufferSourceNode` and `AudioBufferSourceOptions` (`src/buffersource.kama`), `NodeKind::BufferSource`
      carrying its two parameters' values, `playbackRate()` and `detune()`, and `buffer()` and `setBuffer(buffer:)`;
    - `PARAMETERS` two a slot, a kind's initial value per index; the rows' buffers, the twenty-sixth part, a
      `FixedArray<Optional<AudioBuffer>>` drawn with `tryWithAllocator` since KAUD-7's fix;
    - 5 `buffer source` cases (`tests/src/buffer_source_tests.kama`), each seen red against a stub first, the
      defaults' against options stubbed wrong; the `nodes` cases re-counted to twenty-six parts, and the bytes case to
      1,381 a row on a 64-bit target and 1,353 on wasm32, its breakdown measured on each.
  - on 2026-11-24, **the buffer source plays** (decisions 3, 4, 5, 9, 32 and 44; SPEC.md § The buffer player):
    - `start(when:, offset:, duration:)`, `stop(when:)` and `ended()`; the render reads its buffer one frame a frame
      from its offset, for its duration or to its end, and it ends there;
    - the context's buffers (decision 44): `OfflineAudioContextOptions.bufferCapacity`, a table counted by the sources
      playing each buffer, its samples held until the last is done, `AudioError::TooManyBuffers`; on the audio side a
      view of each and each slot's playback; four commands, `Install`, `Forget`, `Cue` and `Attach`; thirty-one parts;
    - 10 `buffer source` cases more, each seen red against a stub first but the last two, which mutations proved; the
      `nodes` cases re-counted to thirty-one parts, their options declaring four buffers; the bytes case to 1,429 a
      row, 1,401 on wasm32.
  - on 2026-11-24, **a write into a playing buffer goes to a copy** (decision 45; SPEC.md § `audio::AudioBuffer`):
    `Samples` is now the box a buffer's handles share over its block, `SampleData`, which counts the contexts holding
    it; `copyToChannel` copies first when it is held, `OutOfMemory` with no room. 2 `buffer source` cases, each seen
    red first against the write in place; the cases counting a buffer's blocks re-counted to three, and a context's
    parts to thirty-two.
  - on 2026-11-24, **the guarded write window** (decision 48; SPEC.md § `audio::AudioBuffer`): `channelsMut()`, the
    package's `@viewable` contract `SamplesWritable` and its guard `ChannelsMut`, `opened()`, `writing()`, and a start or
    a set refused while a window is open. 3 `buffer source` cases, each seen red against a stub first.
  - on 2026-11-24, **the loop** (decision 47's seams; SPEC.md § The buffer player): `loop`, `loopStart` and `loopEnd`
    and their setters, the rows' loop attributes (the thirty-third part), a `Loop` command, Web Audio's actual loop
    points, the seam spliced at `loopEnd`, and a playhead past `loopEnd` entering at `loopStart`. 8 `buffer source`
    cases, each seen red against a stub first; the `nodes` cases re-counted to thirty-three parts, a row to 1,477 bytes.
  - on 2026-11-25, **reading between frames** (decision 46; SPEC.md § The buffer player): the step from `playbackRate`
    and `detune` read once a quantum and the two rates, clamped, the linear reader with the splice and the
    extrapolation, the start's fraction in its command, negative rates, and a duration at the rate. 13 `buffer source`
    cases, each seen red first against the reader of one whole frame a frame, the hash pinned at its measure; a row to
    1,485 bytes.
  - on 2026-11-25, **the buffer player proved by mutation** (SPEC.md § Proved by mutation, the buffer player): 111 of
    117 caught through the whole gate, from a worktree; thirteen cases sharpened or written for its misses, two
    redundant parts gone, four mutations equivalent, two waiting for stereo buffers.
  - on 2026-11-27, **the loop's edges** (decisions 49 and 50; SPEC.md § The buffer player), step 2's open ends, on
    Chromium's, WebKit's and Firefox's sources read first (RESEARCH.md § 14):
    - each loop point read as its own definition reads it (49), and a step longer than the loop wrapping by whole
      loops (50), which also ends a read before the buffer's first sample going backwards;
    - going backwards, a playhead below `loopStart` entering at it, one past `loopEnd` playing its tail down into the
      loop, and a start at or past the buffer's end, its offset clamped, playing a silent frame and then the buffer
      down (settled, below);
    - 15 `buffer source` cases, each seen red first or proved by mutation: the backward wrap's, held by no case until
      then, and a stereo buffer's, which also catches the buffer player's two mutations that waited for stereo.
  - on 2026-11-27, **stereo buffers** (decision 38; SPEC.md § The render), step 2 of the buffer player's Next:
    - the `mix` cases (`tests/src/mix_tests.kama`), which catch six of the seven render mutations that waited for a
      node of more than one channel besides the destination, the seventh, the capacity's bound, equivalent;
    - Web Audio's speaker rules, up and down, between mono, stereo, quad and 5.1, and the in-place mix-up writing
      silence where nothing goes, where it wrote 0 times a stale block (NaN where it was never written);
    - decision 38's down-mix at the capacity, in the buffer's render, counted once a quantum it plays;
    - 20 `mix` cases, each seen red first or proved by mutation; the speaker rules' 9 mutations and the down-mix's 6,
      each caught.

  - on 2026-12-02, **the golden harness** (decision 27; SPEC.md § The goldens), step 3 of the buffer player's Next:
    - `tests/src/golden.kama`, the hash and the comparison; `Tally`'s count of goldens declared and matched;
      `tools/legs.sh`, the four legs; `tools/goldens-agree.sh` and `tools/update-goldens.sh`; the gate's count on each
      leg;
    - its 9 `golden` cases, each seen red against a stub first, and 7 in the gate on crafted records;
    - **measured first:** `std::asset` reads on wasm under node, debug and release, with Wasm Workers and Closure, only
      when node runs from the build's folder (`.scratch/aud29-golden/`).
  - on 2026-12-02, **the first golden, `loop-exact`** (decision 47; SPEC.md § The goldens), step 4: the seeded noise, the
    exact comparison, the float64 reference, and the hash `37ab5d03…260559`, the same on every leg. 5 cases
    (`tests/src/loop_tests.kama`), the golden's and the reference's seen red first.

  - on 2026-12-02, **`setValueCurveAtTime`** (decisions 43, 44 and 51; SPEC.md § The curve), step 5: the call, its overlap
    rule, the curve in the timelines and the automation, its branch of `cancelAndHoldAtTime`, its values in the context's
    buffer table, and the way back's `CurveDone`. 37 `param-automation` cases (`tests/src/curve_tests.kama`), the first 33
    seen red against a stub first and four written for mutations, and the golden `param-automation`, its hash
    `cff67a47…96a87`, the same on every leg. The `nodes` cases re-counted to thirty-four parts, an event to 72 bytes and
    a buffer's place to 184 (160 on wasm32).
  - on 2026-12-02, **the harness, the loop golden and the curve proved by mutation** (SPEC.md § Proved by mutation, The
    goldens and the curve), step 6: 128 mutations from a worktree through the whole gate, 117 caught (9 by a hang). Of
    the 11 misses, four cases were sharpened (one new), four redundant tests removed, and three are equivalent; the
    rerun caught 122 of the 125 left, the other 3 equivalent. Reading the misses moved the loop golden's source to frame
    37, so its seams fall inside quanta.
  - on 2026-12-03, **`disconnect()` and `disconnectFrom(destination:)`** (decision 52; SPEC.md § Connections), step 1,
    the rest of AUD-1's commands, on Web Audio's text and the three engines' read first (RESEARCH.md § 15):
    - the program side's record cut at the call, `Disconnect` and `DisconnectAll` applied in the quantum they land in,
      the order's search due after either and the walk after a cut from all (the engine's flag now `walkDue`);
    - 12 `disconnect` cases (`tests/src/disconnect_tests.kama`), each seen red against a stub first, two sharpened
      before the mutation pass;
    - proved by mutation (SPEC.md § Proved by mutation, Disconnecting): 41 of 42 caught, the other equivalent, and the
      render order's last equivalent, a muted node never unmuted, caught by them.
  - on 2026-12-03, **`audio::dsp::RateConverter`** (decisions 24 and 54; SPEC.md § Rate conversion), step 1's first part,
    the band-limited rung converting the context's rate to the device's, in a new public module `audio::dsp`:
    - 11 `rate` cases (`tests/src/rate_tests.kama`), the first 8 seen red against a stub first, and the golden
      `rate-down`, its hash `663355a3…cf41e6` the same on every leg;
    - proved by mutation (SPEC.md § Proved by mutation, Rate conversion): 45 of 47 caught on the code as it stands, the
      other 2 held by review, after the first pass's 11 misses sharpened two cases, removed three redundant parts and
      the kernel's padded reach.
  - on 2026-12-03, **`audio::AudioDevice` and `audio::ManualDevice`** (decision 53; SPEC.md § The device), step 1.1,
    the device seam the real-time context is handed, and a device a test drives (`src/device.kama`):
    - 14 `device` cases (`tests/src/device_tests.kama`), each seen red against a stub first, one sharpened after the
      mutation pass;
    - proved by mutation (SPEC.md § Proved by mutation, The device): 56 of 56 caught, after a redundant guard went
      before the pass, and the copies case sharpened for the one mutation only wasm's crash had caught.

  - on 2026-12-04, **`audio::rt::TripleBuffer<H, R, A>`** (decision 55; SPEC.md § The latest value), the snapshot's
    crossing, a public `audio::rt` primitive (`src/rt/triple.kama`): three copies of a header and rows and one atomic
    index; 10 `triple` cases (`tests/src/triple_tests.kama`), each seen red against a stub first, among them a hundred
    thousand snapshots of 256 rows published back to back on another thread, each read whole.
  - on 2026-12-04, **the audio side as a resource of its own, and the offline render's parts beside the state** (SPEC.md
    § The offline render), no change in what renders: `audio::graph::AudioSide` (`src/graph/audioside.kama`) holds the
    engine and the rings' far ends, which `ContextState` reaches only through their near ends; `audio::graph::
    OfflineRender` (`src/graph/offline.kama`) holds the output, the suspends and the update, drawn after the state, so a
    real-time context's state draws no output. The `nodes` cases re-counted.
  - on 2026-12-04, **step 1.2, the real-time context's audio side, with as much of `AudioContext` (step 1.3) as its cases
    need** (decisions 53 to 56; SPEC.md § The real-time context), test-first:
    - `audio::AudioContext` and `AudioContextOptions` (`src/realtime.kama`): `make(options:, device:)`, the device in an
      `Owned<AudioDevice, AudioMemory>` that `audio::boxDevice(memory:, device:)` makes (decision 56, KAMA_GAPS.md
      KAUD-15), opened with the context's `Feed`, the state drawn at the rate asked or the device's, a `RateConverter`
      when the device gives another, then started; `update()`, `currentTime()`, and the drop closing the device;
    - the audio side on the device's thread: the FIFO the last quantum's rest at the device's rate, the converter at
      another; each quantum's snapshot (`src/graph/snapshot.kama`) staged and published before its reports, and taken by
      `update()` after it reads them; a parameter's `value()` read from it on both contexts;
    - 15 `realtime` cases (`tests/src/realtime_tests.kama`), each seen red against a stub first but the two of memory with
      no room, which the mutations prove; the `nodes` cases re-counted to thirty-seven parts, and the bytes case to
      1,533 a node row (1,505 on wasm32).
    - proved by mutation (SPEC.md § Proved by mutation, The triple buffer and the real-time context's audio side): 63 of
      67 caught on the code as it stands, the other 4 held by review (two memory orders, the order race, an unreachable
      guard). The first run's misses sharpened six `realtime` cases and two `triple` ones, over a scripted device written
      for them, and changed two parts: the snapshot draws no row for the destination, and both contexts settle on the snapshot's playhead, so an
      offline render's `currentTime()` after a last quantum its output holds only part of is the whole quanta, Web
      Audio's frame after the last block processed.
  - on 2026-12-04, **the rest of step 1.3, the context's states** (decision 57; SPEC.md § `audio::AudioContext`):
    `AudioContextState`, `state()` read from the device at each `update()` through the contract's new `state()`, and
    `suspend()`, `resume()` and `close()` answered at the call; 4 `realtime` cases, each seen red against a stub first;
    proved by mutation (SPEC.md § Proved by mutation, The real-time context's states): 10 of 10 caught, after the
    first run's misses removed the context's own refusal of a suspend and a resume after `close()`, which the device's
    contract answers, and sharpened the refused-resume case with a refused stop.
  - on 2026-12-04, **step 1.4, output timestamps and the underrun count** (decisions 58 and 59; SPEC.md
    § `audio::AudioDevice`, § `audio::ManualDevice`, § `audio::AudioContext`, and § The output timestamp and the
    playback statistics):
    - `DeviceTimestamp` and `DeviceUnderruns`, and the contract's `timestamp()` and `underruns()`;
    - the manual device is told them (`hears`, `misses`, `countsUnderruns`), and counts its callbacks' frames through
      an atomic;
    - the context reads both at each `update()`, and the underruns at the make. It answers `getOutputTimestamp()`,
      `outputLatency()`, `baseLatency()`, `playbackStats()` and `resetLatency()`;
    - 3 `device` and 9 `realtime` cases, and the cross-thread case holding the frames played. Each was seen red against
      a stub first, except the unknown device's and the stale timestamp's, which the mutation pass holds;
    - proved by mutation (SPEC.md § Proved by mutation, Output timestamps and the underrun count): 68 of 70
      caught, all on the native debug leg, and the other 2 (the frame count's release store and acquire load) held by
      review. The list sharpened the cases before the run and removed two redundant parts: the timestamp read at the
      make, and `resetLatency()`'s reset of the least and the most.
  - on 2026-12-04, **step 1.5, `MiniaudioDevice`** (decisions 17, 53, 60 and 61; SPEC.md § `audio::MiniaudioDevice`
    and § `audio::rt::OutputClock`):
    - miniaudio 0.11.26 vendored pristine by `tools/vendor-miniaudio.sh`, and the package's C seam,
      `csrc/kama_audio_miniaudio.c`, its only C source, gated `!ARCH_WASM32`;
    - `audio::MiniaudioDevice` and `MiniaudioDeviceOptions` (`src/miniaudio.kama`, the file gated `!ARCH_WASM32`), on
      the platform's own backends or the null device when asked, from the program's memory;
    - the OS's own output clock on CoreAudio (decision 60): a render notify reads the `AudioTimeStamp`, and the
      overload listener counts the events. `audio::rt::OutputClock` (`src/rt/clock.kama`) folds each callback's stamp
      into the frame heard, when, and the frames missed, and crosses to `update()` by a `TripleBuffer`;
    - 8 `clock` cases on every leg and 9 `miniaudio` cases on the native legs, each seen red against a stub first but
      the running device's drop, which the mutation pass holds;
    - the gate's real-output leg (decision 61), on the default output, writing silence, guarded by the program's listing
      and, on macOS, `system_profiler`. On this Mac it measured:
      - a median latency of 8.73 ms, 0.5 to 11 µs from the open's 419 frames;
      - frames heard 0 to 7 µs from their rate over half a second;
      - three callbacks stalled for 6 ms counted as 3 underruns of 876 to 888 frames, RESEARCH.md § 17's 888;
    - proved by mutation (SPEC.md § Proved by mutation, `MiniaudioDevice`): 88 of 100 caught, 86 on the native debug
      leg with its real-output run and 2 by the gate's guard alone. The other 12 are equivalent here (four on CoreAudio,
      three on this machine) or held by review (five). The first run, 89 of 108, removed the clock's restart and the
      seam's state checks on a start and a stop, and sharpened two cases. Reading it found that fields drop in reverse
      declaration order, so the seam's block moved last, to close the device first by the order alone, and a case drops
      a running device.
  - on 2026-12-05, **decision 65, a callback the OS gives no moment for placed by its frames** (SPEC.md
    § `audio::rt::OutputClock` and § `audio::MiniaudioDevice`; RESEARCH.md § 17.1). It fixes the Windows box's
    real-output failure at 0.9.1068, which was handed to the Mac:
    - `OutputClock` places an unstamped callback at its frames' place on the grid, plus the earliest phase over four
      blocks of 62.5 ms, plus the open's latency. Its `restart()` begins a new run, and `MiniaudioDevice`'s start of a
      stopped device calls it;
    - 4 `clock` cases on every leg, among them miniaudio's read/write loop simulated, and 1 `miniaudio` case, the null
      device's frames at its rate across a stop and a start. Each was seen red against the rule before it (the burst
      case at 8.9 ms apart, the null device's in 2 of 3 runs), or held by the mutation pass;
    - proved by mutation (SPEC.md § Proved by mutation, An unstamped callback placed by its frames): 15 of 16 caught
      through the whole gate. The first run caught 14; the grid's rounding to the nearest was then held by a sharpened
      case, and a block beginning at 62.5 ms or just past it is equivalent.
  - on 2026-12-06, **the pin's four closed gaps, their workarounds gone** (kama 0.9.1073; KAMA_GAPS.md, Retired): a
    callback crosses a contract's member as written (KAUD-12, `fc304f5`), array literals take no suffix (KAUD-14,
    `b4f20d0`), and `boxDevice`, no longer `unsafe`, and the context's converter box with `try new(allocator:) give`
    (KAUD-15, `fde07a3`), with a `device` case for `boxDevice`'s no-room branch, which no case had held, proved by two
    mutations. KAUD-13 had no site here. Both floors are 0.9.1073.
  - on 2026-12-06, **decision 67, `latencyHint`** (SPEC.md § The device and § `audio::AudioContext`):
    `AudioContextOptions.latencyHint` and `LatencyHint`, handed to the device in `DeviceRequest.latencyHint`, a latency
    in seconds not finite `NotSupported`, and `ManualDevice.openedWith()`; 2 `realtime` cases, each seen red against a
    stub first (`792b5b7`).
  - on 2026-12-06, **step 2.1, `WebAudioDevice` on the shared route, `main` on the page** (decisions 12, 53, 63, 64
    and 66 to 68; SPEC.md § `audio::WebAudioDevice`; RESEARCH.md § 18.2):
    - `audio::WebAudioDevice` and `WebAudioDeviceOptions` (`src/webaudio.kama`, gated `ARCH_WASM32`), its C seam
      (`csrc/kama_audio_web.c`) and its page JS (`js/kama_audio_web.js`, in the manifest's `jsLibraries`);
    - the worklet's stack measured first (`.scratch/aud29-stack/`, RESEARCH.md § 18.2), and decisions 66 to 68 asked on
      it;
    - 12 `web device` cases (`tests/src/webdevice_tests.kama`), run by the gate's browser leg (decision 64) in Firefox
      160 and Chrome for Testing 157, debug and release, each seen red against a stub first: the tests program built
      without `AUDIO_WORKLET`, so every open was `NotSupported`. The first real run found a closed-during-start device
      red in Firefox, whose worklet still boots on the stack after the close resolved (RESEARCH.md § 18.2): the seam
      now ends a start only on the worklet's answer;
    - `tools/browsers.mjs` (kyoten's, with this package's flags) and `tools/closure-names.mjs` (@kama/window's), the
      page JS's names held to the release build;
    - the mutation pass's first run missed the guard (the page's own close stops the render as soon) and a start not
      ended by the worklet's answer (a write into freed memory no case saw), so a 13th case holds the guard alone, a
      callback held mid-render, through a friend seam, and the stack's case draws from a memory that poisons a block
      given back and never reuses it (`2eb3e3e`);
    - **found by the gate's Chrome debug leg, once: `AudioContext.update()` read the snapshot before the device,** so a
      pause of the program's thread between the two let the output timestamp run ahead of `currentTime` (0.2819 s
      against 0.256 s). Not reproduced in the browser by stalls or by starts and stops; reproduced natively by a
      scripted device that renders 20 quanta while its timestamp is read, and fixed by reading the device first
      (`2eb3e3e`);
    - proved by mutation (SPEC.md § Proved by mutation, `WebAudioDevice`): 37 of 49 caught, each in Chrome for
      Testing or Firefox, the other 12 shown equivalent (five), unreachable here (two), or held by review (five). The
      first run, 33 of 48, sharpened three cases: a device is `Stopped` once `close()` returns, the stack after the
      control block holds the frames, and a frame's moment is no later than now.

  441 cases natively and 431 on wasm, debug and release, 3 goldens matched on each leg, the real-output leg run debug
  and release, and the 13 web device cases in Firefox 160 and Chrome for Testing 157, debug and release, on 0.9.1073.
  - on 2026-12-06, the second session that day, **step 2.2, `main` in a worker** (decisions 63, 68 and 69; SPEC.md
    § `audio::WebAudioDevice`; RESEARCH.md § 18.3):
    - the gate's browser leg runs the 13 cases with `main` on the page and in a worker, a tests build that spawns
      (`--define MAIN_IN_WORKER`, so kama builds it with `-pthread` and `PROXY_TO_PTHREAD`), each run held to the
      placement it prints; in the worker build all 13 were red first, every open `NotSupported`;
    - every page JS call that acts on the page is `__proxy: 'sync'`; what only the page can read is published, never
      proxied: opened from a worker, the device draws a `TripleBuffer` of the page's readings at the open, and the page
      JS's watch publishes once each animation frame (once a second while hidden) through the device's
      `@foreignEntry` publish, until the close resolves or the drop ends it synchronously;
    - **found on the way, decision 69:** in a build with pthreads emscripten links the worklet thread's record from the
      stack's low end into the thread list and never unlinks it, so a block given back was written by the next
      worklet's start (4 bytes in a poisoned block, in both browsers; an `AudioContext` field read as an address). The
      device keeps its block for good there, the owner's choice ("Keep + report (Recommended)"), and the issue for
      emscripten is drafted in RESEARCH.md § 18.3 for the owner to file;
    - **decision 68 measured again:** the render had 48 to 800 bytes less than its reserve (TLS, the thread record, the
      callback's frame); the open now sizes for them, and a case holds the stack left below the first callback to the
      whole reserve;
    - the gate's bound ends a run's whole process group (`2cd6aaa`): two headless Chrome for Testing pages left by step
      2.1's mutation pass were found spinning a core each an hour on, since perl's ALRM ends `kama run` without its
      browser (`kama run` closes it on TERM, INT and HUP). They were left running: stopping them was not allowed here,
      so they are the owner's to end;
    - proved by mutation (SPEC.md § Proved by mutation): 43 of 54 caught, the other 11 shown equivalent (eight), out of
      a headless page's reach (two) or held by review (one). The first run, 35 of 55, sharpened six things: seams count
      the page's audio objects and its contexts no close reached, the tests program carries 4 KiB of thread-locals of
      its own, the page draws no published copy and a worker's refused copy is `OutOfMemory`, a hasty drop draws from
      the poisoning memory, and a running device's underruns are read alone.

  - on 2026-12-07, **step 2.3, the first gesture's unlock, `main` on the page** (decision 70, AUD-10; SPEC.md
    § `audio::WebAudioDevice`; RESEARCH.md § 7.2):
    - measured first in both pinned browsers under `kama run` with the rule put back and a trusted click
      (`.scratch/aud-probe-gesture/`): a `resume()` asked for before the first gesture stays pending after it, and one
      inside the handler runs a context, started or not;
    - `start()` and `stop()` record the program's wish in the control block; the open adds a one-shot capturing listener
      for the first `pointerdown`, `keydown` or `touchend`, which resumes the context only if the device is started
      then; the close removes it;
    - 5 `web gesture` cases (`tests/src/webgesture_tests.kama`) in the leg's third run, `-- web-gesture <kind>`, debug and
      release in each browser, with the browser's own rule put back. The click case was seen red first. The worker
      placement's cases wait for KAUD-16;
    - proved by mutation (SPEC.md § Proved by mutation): 8 of 10 caught, 2 equivalent, after the page was made to stop
      the gesture's propagation and a redundant check went;
    - **found on the way:** the Firefox stall of step 2.2 is Firefox losing a page's first audio stream (RESEARCH.md
      § 18.3). The leg now keeps a failed run's evidence (`tools/stall-watch.sh`), and names that fault
      (`tools/firefox-stall.sh`) while staying red. AUD-41 measures a player's recovery.

  - on 2026-12-08, **step 2.4's first part, the seam** (decision 71): `audio::graph::Link`, the context's link to its
    audio side, an enum held by value in the state, its end in place; no change of behaviour.
  - on 2026-12-08, the second session that day, **step 2.4's second part, the page route by message** (decisions 71 to
    73 and 76; SPEC.md § The page route by message), natively and under node through `ManualDevice`'s in-process port:
    - `audio::PagePort` and `PageSegment`, the page's half of a device's port, a user pointer and two functions (a third since
      2026-12-31, decision 137); `AudioDevice.pagePort()`, none on every device but `ManualDevice` made `byMessage`;
    - the by-message end, `audio::graph::Posted`: an outbox ring standing for the far side's, so a flush's room is the
      capacity less what is in flight; one message a flush, an install's address crossing as null and its samples
      appended; every post read at the top of the update's settling; `audio::rt::Ring.stagedAt(k:)`;
    - the far side, `audio::graph::Far`, an ordinary `AudioSide` from the open's options in memory of its own: arrivals
      copied in and a block drawn an install, the copy paced at `AudioContextOptions.copyBudget` (1 MiB) a quantum, a
      flush landing whole and in order, the post after every quantum of what it drained, its reports, the header and
      the rows that changed, a block given back by the quantum that applied its forgetting, and a copy it has no room
      for refused at its landing (decision 76, asked; the per-buffer report is AUD-42);
    - the messages' bytes (`src/graph/wire.kama`); the route chosen at the make, a page route at another rate than the
      context's `NotSupported`; `ManualDevice`'s page route, `renderFar(frames:)`, `farQuanta()` and `farRows()`;
    - 17 `by message` cases (`tests/src/bymessage_tests.kama`), five of them the realtime cases run by message, each
      checking its route, and the `loop-exact` golden's graph played by message as offline, bit for bit; each seen red
      against a stub that left every context in place, but three written after the first build;
    - proved by mutation (SPEC.md § Proved by mutation): 44 of the 44 that can be reached, after two cases were
      sharpened; two more are unreachable, the offline context's reads;
    - **found on the way:** a slot holding no node staged its parameters' state, memory nothing had written for a slot
      never used. In place a row with no node says nothing, so nobody saw it; by message the far side posted those rows
      as changed, on wasm, and natively on the tests' poisoned memory. Such a slot now stages the empty row.

  - on 2026-12-09, **step 2.4's third part, the page route on the web** (decisions 71 to 76; SPEC.md § The page route on
    the web), in Firefox 160 and Chrome for Testing 157, debug and release:
    - `audio::graph::FarHost`, the far side's host, which the worklet's processor and `ManualDevice`'s fake both run:
      a message's head copied into its inbox and delivered by its number, the open making the far side or lost, a flush
      taken or dropped, a callback filled once the far side is made; `ManualDevice.postRaw(head:, bytes:)`;
    - the instance's entry points, `kamaaudio_far_*` (`src/farentry.kama`), first in the package's `EXPORTED_FUNCTIONS`
      with `_main` (KAUD-17), then, at the owner's word the same day, exported by being exposed behind the package's own
      flag (`a161963`), and then for the package's own target, `AUDIO_WORKLET_INSTANCE`, which a program adopts by name
      (decision 74, revised twice): the far side's port through its own C seam (`csrc/kama_audio_far.c`), the only code
      that reaches the instance's memory;
    - `WebAudioDevice` choosing its end by the build, `make(options:, module:)` taking the instance's URL, and the page
      route's JS in a file of its own (`js/kama_audio_page.js`): the instance fetched as bytes, the processor appended,
      loaded from a Blob URL; a flush one buffer transferred, the samples appended; each post's buffer handed back;
    - the template, `tests/kama.json`'s `WEB_PAGE` and the package's target adopted, and the tests' page JS
      (`tests/js/page.js`): Blob URLs, and an `AnalyserNode` on the far side's node;
    - 12 `web page` cases (`tests/src/webpage_tests.kama`) in the gate's browser leg, the instance built first each
      mode, the first 8 seen red against a stub; 2 more `by message` cases, for the host; the gate's guards that the
      instance exports the three entry points, that no other build carries them, and that the package's `emSettings`
      are its target's alone;
    - proved by mutation (SPEC.md § Proved by mutation): the host 12 of 15, 3 equivalent; the page route 32 of 38 on the
      first build, two redundant checks gone and a case added, then 26 of 34 on the package's target, after the
      two-buffer case was made stereo, the 8 left out of reach of the package's own calls, memory only, or the node's
      connection, held by review;
    - **found on the way:** emscripten takes a library entry that is a string as code, so the processor's text is a
      function's answer; the page's build has a fixed 16 MB memory unless the program lets it grow, so both page-route
      builds set `ALLOW_MEMORY_GROWTH`; and the C seam read `__builtin_wasm_tls_size()` in every build, which a build
      without shared memory cannot link.

  441 cases natively and 431 on wasm, debug and release, 3 goldens matched on each leg, the real-output leg run debug
  and release, the 13 web device cases in Firefox 160 and Chrome for Testing 157, debug and release, each with `main`
  on the page and in a worker, and the 5 gesture cases with `main` on the page, on 0.9.1073. Since 2026-12-09: 460
  natively and 450 on wasm, and the 12 page-route cases in both browsers, debug and release, on 0.9.1085.
- **Settled while building `WebAudioDevice`, reported to the owner to object to** (within decisions 12, 15, 36, 53, 63
  and 66 to 68):
  - **the program sets `AUDIO_WORKLET` and `WASM_WORKERS`, never the package** (decision 12, KAUD-5): `emSettings` take
    no gate, so a package that set them would make every consumer's memory shared and close the page route. Every
    page-side call goes through the package's JS, built `#if AUDIO_WORKLET`, since emscripten's worklet functions
    exist only then and `__EMSCRIPTEN_WASM_WORKERS__` does not say it: a program built without it links, and its every
    open is `NotSupported` (the stub run showed both);
  - **the page's context is the package's JS's own,** registered in emscripten's table, since emscripten's maker takes
    a latency category only, never seconds. It is suspended at once, so the device opens `Stopped`;
  - **`renderSizeHint` is the period asked, and a browser that refuses it is asked again without it,** a request only
    (decision 15). Both pinned browsers gave 128;
  - **more channels than the destination's `maxChannelCount` are `NotSupported`,** and the destination's
    `channelCount` is set to the channels asked;
  - **the block is drawn at the open, not the make,** once the quantum is known; the make draws nothing and refuses
    only a negative reserve. An open with no room is `OutOfMemory`, the context closed;
  - **`state()` is `Closed` only once the page's close has resolved and the worklet's start has ended,** and a closing
    device is `Stopped` until then. Decision 66 said "once the page's close has resolved"; Firefox showed that is not
    enough, so `Closed` waits for the worklet's answer too, and a program that drops on `Closed` gets its block back.
    A start that failed is `Closed`;
  - **the processor is asked for after a close too,** so the worklet's answer ends the start, and the context stays in
    emscripten's table until then;
  - **a callback after the close returns false,** so emscripten copies nothing back and the browser plays silence;
  - **the timestamp's frame is counted from the worklet's `currentFrame` at its first callback,** read in the worklet
    once; it is unknown until then, and after the close;
  - **underruns' frames and totals are `playbackStats`' durations at the context's rate,** rounded.
- **Settled while building `MiniaudioDevice`, reported to the owner to object to** (within decisions 14, 17, 36, 53,
  54, 60 and 61):
  - **the vendoring:**
    - 0.11.26 from the tag's GitHub archive, its hash pinned in `tools/vendor-miniaudio.sh`;
    - `miniaudio.h`, `miniaudio.c` and the `LICENSE` copied pristine;
    - `csources` lists the glue alone, which sets the device layer's defines and includes miniaudio's implementation,
      so the defines never reach a consumer's other units, as `cflags` would.
  - **`MA_API static`:** no miniaudio symbol reaches the link, so a program that links its own miniaudio does not
    collide. FFD and the mallow man each link one.
  - **the null device is a public option, `MiniaudioDeviceOptions.nullOutput`,** documented as a smoke test's. A program
    could ask for it too, as a headless server might. The platform's list never holds it, so a machine with no output
    refuses the make.
  - **its memory:** four blocks from the program's: the seam's (miniaudio's context and device), the clock's three
    copies (two blocks, their headers and their rows), and the state. miniaudio's own small allocations inside its open go to the C heap: its converter, and its
    device list. miniaudio also makes them on CoreAudio's thread when it follows a new default device, where the
    program's memory may not be called.
  - **the open plays at the device's own rate, whatever is asked** (decision 54), after checking the asked rate is in
    Web Audio's range. Its settings:
    - the period asked, as a hint (`noFixedSizedCallback`), capped at 1,048,576 frames for miniaudio's `uint32`;
    - the low-latency profile;
    - `noDisableDenormals`, so a real-time render makes the offline render's samples (decision 14). miniaudio flushes
      denormals on x64 by default, and does nothing on ARM64. What denormals cost the DSP is measured with decision
      14's waiting row.
  - **the clock is `audio::rt::OutputClock`, public in `audio::rt`,** for a console's package to fold its own OS clock
    the same way. It reads in a fixed way:
    - the OS's count is read only between two stamped callbacks in a row;
    - a step under half a frame is no miss;
    - a count going back is no miss;
    - a jump no `int64` holds is not read.

    The events are the overload listener's atomic count, read at `underruns()`. The frames missed come from the clock.
    **The OS's count has no restart at a start:** CoreAudio's count does not move on while the device is stopped. A stop
    of 200 ms counts no frame missed, and the first mutation pass could not tell a restart from none, so it was removed.
    AUD-40 adds one, test-first, if another OS's clock needs it. An unstamped run does restart at a start (decision 65).
  - **(A), the stopgap elsewhere, was the callback's entry plus miniaudio's buffer** (its period times its periods), read
    at the open. Since decision 65 (2026-12-05), an unstamped callback is placed by its frames from the earliest entry
    over a quarter of a second, plus that buffer. Off CoreAudio the absolute moment is unmeasured until AUD-40 builds
    each OS's seam; frames heard at the device's rate are measured (RESEARCH.md § 17.1).
  - **after a reroute, the device answers from its callbacks' entries.** miniaudio disposes its `AudioUnit` and makes a
    new one, and the render notify goes with the old one. Its latencies stay the open's, and its overload listener stays
    on the old device. This holds until decision 17's device-change seams, where re-installing both is the first part.
  - **a start or a stop miniaudio refuses is `InvalidState`.** It refuses a device it has not initialized, or has let go
    of. Neither the seam nor kama checks the state a second time.
  - **the files are gated whole** (`file @compileFor(!ARCH_WASM32);`), the device's and its tests', since an import of
    a gated name is refused on wasm. A web twin, `tests/src/miniaudio_web.kama`, gives `main` the same two entries.
  - **the real-output leg** runs only its case under `KAMA_AUDIO_TESTS=real-output`. Its three stalls glitch silence,
    which no one hears.
  - **unchecked here:** the seam's compile on Windows (WASAPI) and Linux, and its link libraries there. The Windows box
    runs the package's gate on it first.
- **Settled while building output timestamps and the underrun count, reported to the owner to object to** (within
  decisions 15, 58 and 59):
  - **the device's frame is mapped at the make, and nothing new crosses in the snapshot.** From the feed's placement
    on, every frame the device's callback asks for is the context's next one, and the converter's positions are exact.
    So the device's frame f is heard at (f − b) / r_d seconds of the context's clock, the context's rate cancelling.
    Here b is the frames the feed played as silence before it was placed (`Feed.before()`), fixed before the device
    starts. The plan had the map in the snapshot's header; nothing there was needed;
  - **a device's timestamp counts its callbacks' frames, not its clock's:** frame f is the f-th frame its callback was
    asked for since the open. So frames an underrun skipped, which no callback wrote, never shift the map. A native
    device whose clock jumps over an overload (CoreAudio's `mSampleTime`) reports the callback frame heard;
  - **`timestamp()` and `underruns()` are not `const`,** unlike `state()`: a device that learns them on its callback's
    thread reads them through a crossing whose reading side moves. kama's `Atomic` load is not `const`, and a triple
    buffer's take swaps;
  - **`baseLatency()` is the most the context holds rendered ahead of its device at a callback's end,** each callback
    asking for the period the device gave (SPEC.md § The output timestamp and the playback statistics). At the
    device's rate that is 128 less the period's greatest common divisor with 128. With a converter it is its reach and
    a quantum, less an output frame: 161.9 frames for 44.1 kHz under 48 kHz. A device asking other counts than its
    period may hold up to 127 frames at its rate. So `currentTime()` less `contextTime` is at most `baseLatency()` and
    `outputLatency()` together, which is what Web Audio's two mean;
  - **`playbackStats()` is known from the make, and none where the device cannot count.** Its latencies are the
    device's `outputLatency`, sampled once an update: the least, average and most since `resetLatency()`. That
    function is the context's, since the statistics are a value copied out; Web Audio has it on the statistics object;
  - **the engine counts no underrun of its own natively.** A callback renders the quanta it needs, so the FIFO never
    runs dry, and the converter's room is sized for the device's period. A count of its own would be code no case
    could reach, so it comes with the first FIFO that can run dry: the web's shared route, a ring a worker fills for
    the worklet (AUD-7);
  - **the manual device is told on the thread that reads it,** as a test drives it, and counts its callbacks' frames
    through an atomic, since another thread may render it.
- **Settled while building the context's states, reported to the owner to object to** (within decisions 16, 53 and 57):
  - **`AudioDevice` gains `state()`,** a `const fn` answering its `DeviceState`, which `ManualDevice` had: the context
    reads it at each `update()`, so a change nobody asked for shows, and a console's device reports its own;
  - **`AudioContextState` is `Suspended`, `Running` or `Closed`,** Web Audio's three, and a device `Stopped` or
    `Unopened` is `Suspended`. Safari's `interrupted` joins it when the web's device can report one;
  - **a suspend while suspended and a resume while running are taken,** as Web Audio's are, the device's own answers;
    after `close()` every call is `InvalidState`, as Web Audio's `close()` on a closed context rejects: a suspend's and a
    resume's the device's own, as its contract has every call after its close answer, and a second close the context's;
  - **`update()` goes on after a close,** flushing and reading the way back, the playhead where the device left it.
- **Settled while building the real-time context's audio side, reported to the owner to object to** (within decisions
  9, 11, 15, 16, 36 and 53 to 56):
  - **the triple buffer is `audio::rt::TripleBuffer<H, R, A>`,** public beside `Ring`, as a program's own DSP will report
    its meters the same way: a copy is one header and `count()` rows, so one type serves any snapshot; the writer's
    `stageHeader(header:)`, `stageRow(index:, row:)` and `publish()`, the reader's `take()`, `header()` and
    `row(index:)`; fewer than one row is `BadCapacity`, and every copy starts as the header and row it was made with;
  - **the audio side is a resource of its own, `audio::graph::AudioSide`,** inside the state's box, as the layout had it,
    and **the offline render's parts are their own, `audio::graph::OfflineRender`,** shared by the offline context and
    its `RenderRequest`, so a real-time context draws no output: an offline context's output and suspends now go with
    its handle and its request while a node still holds the state;
  - **the snapshot's header is the playhead and the seams' counts, and a row a slot is the id it holds beside its two
    parameters' values,** 16 bytes, written whole every quantum: 48 bytes a node row in three copies, about 48 KiB at
    the default 1,024 rows. The destination's slot has a row, which nothing reads;
  - **both contexts read a parameter's value from the snapshot,** the offline one's taken at the end of each update, so
    there is one path; the offline context's seams (the order, the mute, the counts) still read its audio side, which it
    runs on the program's own thread;
  - **the device comes boxed: `make(options:, device:)` takes an `Owned<AudioDevice, AudioMemory>`, which
    `boxDevice(memory:, device:)` makes from any implementation.** kama has no generic ctor, and boxes a value into a
    contract's handle only from the global heap (KAUD-15), so boxing is one step before the make, and `boxDevice` is an
    `unsafe fn` that moves the device into the program's memory with a raw store;
  - **the device is handed one callback, `renderFeed`, its user pointer the context's `Feed`, drawn before the open,**
    since a callback is fixed at the open and the rate the device gives is known only then; the feed is filled in with
    the audio side and the converter, if any, before the device starts, and plays silence until then;
  - **the make asks for the context's channels, the rate asked or 0, and a quantum's period, and starts the device:**
    running from the make (decision 16). A device that gives other channels than asked is `NotSupported`;
  - **`AudioContextOptions`** has `numberOfChannels`, 2 by default, as Web Audio's destination's `channelCount`;
    `sampleRate`, a `float32` as Web Audio's, 0 by default for the device's own, whole natively or `NotSupported`; and
    the offline context's capacities with their defaults, and `memory`;
  - **a refusal before the open leaves the device unopened, and one after it closes it;** either way the make drops it.
    A device's refusal is the `AudioError` of the same name;
  - **a converter is moved into a block of the program's memory by a raw store, as `boxDevice` moves a device,** since
    `RateConverter.make` is fallible and `new` panics on a box with no room for an error that is not `AllocError`; with a
    converter a make takes thirty-seven allocations, without one thirty-three;
  - **at the device's rate a channel the context does not have is silence, and a silent or muted destination's block is
    cleared before it is read;** at another rate, a converter with no room for a quantum pulls silence rather than spin;
  - **the drop closes the device first,** so no callback runs while what the feed names goes;
  - **the snapshot draws no row for the destination,** which has no parameter, and **an offline render's `currentTime()`
    after its last quantum is the whole quanta,** Web Audio's time of the frame after the last block processed, since
    both contexts settle on the snapshot's playhead (the mutation pass found both);
  - **what a device does that a manual device cannot is tested through a scripted device in the tests program,** over a
    manual one: other channels or another period answered, an open or a start refused, a callback at the open, and a
    callback for a channel the context lacks;
  - **the order on each side cannot be forced by a case:** the audio side's snapshot before its reports, and `update()`'s
    reports before the snapshot, go wrong only when the other thread runs between the two. They are held by review and
    by the crossing case's check that the snapshot never counts more nodes than the program side's rows; a parameter's
    value never depends on them, since a row names its node's generation.
- **Settled while building the device, reported to the owner to object to** (within decisions 4, 11, 15, 17, 36, 53
  and 54):
  - **the contract and the manual device are in the root module, `audio`,** beside the contexts, since a program names
    its device where it makes its context; `ManualDevice` is public, as decision 53 has a program's own tests hand it to
    the context, as kyoten's will;
  - **a device is opened once, with its callback and the callback's user pointer,** as miniaudio takes its data
    callback at `ma_device_init` and a worklet its processor at its creation; then `start()` and `stop()` as often as
    the program likes, and `close()`, after which every call is `InvalidState`, a second close changing nothing. A
    start while running and a stop while stopped are taken, as Web Audio's `resume()` on a running context is;
  - **the request is only a request:** `DeviceRequest.make(channels:)` with `sampleRate` 0, miniaudio's convention for
    the device's own, and `period` 128, the engine's block; the device answers a `DeviceFormat`, what it gave. Rates are
    whole hertz, as the converter's are; a request outside Web Audio's range, of no channel, more than the device has,
    or no period, is `NotSupported` and leaves it unopened;
  - **the callback is `@foreignEntry @noheap @noparks`,** with the user pointer, the output, its channels, and a frame
    and a channel stride, `RateConverter.pull`'s: miniaudio hands interleaved frames, and the Wasm Audio Worklet each
    channel's frames one after another (`AudioSampleFrame`), so a stride for each covers both. CoreAudio's
    non-interleaved buffers, a pointer a channel, are miniaudio's to gather, and no backend of ours sees them;
  - **`DeviceError` is `NotSupported`, `InvalidState` or `OutOfMemory`,** its own, not `AudioError`, since a device is
    not a context; the context will map them when it opens one;
  - **`ManualDevice` is a counted handle,** `Copyable` with a bare hand-off that moves, the package's idiom, so a test
    keeps one copy to drive while the context holds another: decision 53's "a test drives it" needs a handle the context
    does not own alone;
  - **its options:** its own `sampleRate`, 48 kHz; `keepsRate`, false, true for a device that answers its own rate
    whatever is asked, as WASAPI's shared mode does; `channels`, 2, the most it plays; `interleaved`, true; `mostFrames`,
    4,096, the most a callback asks for; and `memory`, the global heap. A request for a period past its most is answered
    with its most;
  - **a render runs the callback on the caller's thread,** once a call, for 1 to its most frames, any count, changing
    call to call, and only while started, answering whether it ran. A planar device's channel stride is the frames of
    that call, as the worklet's is;
  - **before each callback its frames are NaNs,** so a context that leaves a frame unwritten, on an underrun or a FIFO's
    edge, is seen; `sampleAt(channel:, frame:)` reads what the last callback left, `None` outside it;
  - **frames no `isize` can count are `OutOfMemory`,** without asking the memory, on wasm32 as natively, never a trap.
- **Settled while building the rate converter, reported to the owner to object to** (within decisions 14, 24, 31, 36
  and 54):
  - **a public module of its own, `audio::dsp`,** for decision 31's reasons for `audio::rt`: the tests program and the
    DAW and speech packages reach only public modules, and decision 24's ladder, the FFT and the convolver will join it;
  - **its rates are whole hertz,** stepped exactly as `up / down` reduced by their gcd, so a stream never drifts; a
    context asking natively for a rate that is not whole is the context's question, when it comes;
  - **it is pulled** (`push`, `ready`, `room`, `pull`), the shape decision 15's FIFO needs in front of a device, and a
    pull writes through a frame stride and a channel stride, so interleaved and planar devices take it alike;
  - **it never traps on the audio thread:** a push past its room takes nothing, and a pull it is not ready for writes
    silence and moves nothing, as an underrun does;
  - **its promise is that no image folds into the band,** below -100 dB. Down to a rate close below, a tone in the
    kernel's transition band folds above the band, where decision 24's kernel leaves it: from 48 kHz to 44.1 kHz no
    tone can fold below 20.1 kHz, and a 23 kHz tone's image at 21.1 kHz is at about -74 dB;
  - **its first frames read `span` frames of silence before the stream,** and a stream that starts loud steps in with a
    band-limited step's overshoot.
- **Settled while building `disconnect`, reported to the owner to object to** (within decisions 4, 8, 32 and 52, on Web
  Audio's text and Chromium's, Firefox's and WebKit's sources, RESEARCH.md § 15):
  - **`disconnect()` with nothing to cut is taken and sends nothing,** the backlog full or not, as Web Audio's refuses
    nothing; with something to cut, a full backlog is `TooManyCommands`;
  - **a source named by `disconnectFrom` is `InvalidAccess`, not `connect`'s `IndexSize`,** as Chromium's and WebKit's
    answer: there is no input to cut, so it is not connected;
  - **Web Audio's refusals come before the backlog's,** as a buffer source's start orders its own;
  - **a cut is one command, `Disconnect(from, to)` or `DisconnectAll(from)`,** so a cut from all takes one place in the
    backlog however many connections it cuts;
  - **a cut gives its declared connection back at the call,** before any flush, since the connect behind it lands
    behind it;
  - **only a cut from all makes the walk due:** a cut naming a destination cannot free anything, since the program held
    that node at the call and its release comes after. The engine's flag `released` is now `walkDue`;
  - **the audio side refuses and counts a cut from all of a node with no connection,** which no call sends, as it
    refuses a connection it holds already;
  - **a cut lands at once, with no fade,** as in every browser: a fade before it is the program's, or the upper tier's
    (AUD-30).
- **Settled while building the curve, reported to the owner to object to** (within decisions 43, 44 and 51, on Web
  Audio's text at `afa7542e`, then Chromium `4168f4bc` and Firefox `f422736c`, read on 2026-12-02):
  - **a cancel at exactly a curve's end keeps it,** as Chromium and Firefox do, though the text's range is closed,
    `[T0, T0 + TD]`: an open issue asks to make it exclusive
    ([WebAudio/web-audio-api#2643](https://github.com/WebAudio/web-audio-api/issues/2643)), and the closed range would
    silence a curve that has wholly played;
  - **a hold at a curve's first frame holds its first value,** the text's, where Chromium drops the curve with no event;
  - **inside a curve the curve is heard,** Firefox's reading, where Chromium lets a ramp ending at the curve's end run
    over it: the text claims the interval for both;
  - **a curve's end goes before a curve that starts there,** so curves that touch each play whole: the text's order would
    put it after, where by its own overlap rule it would be refused;
  - **a curve's duration is its frames,** as a ramp's is (decision 32), where the text uses exact times; and frames made
    into times add as frames;
  - **a curve between the same two frames is a set of its last value,** and takes no place;
  - **the curve is two commands, its end first,** so a command keeps its 40 bytes; split over two quanta they are at
    worst late;
  - **a context's refusals of a curve** are `InvalidState`, `Range`, `NotSupported`, `TooManyCommands`, `TooManyEvents`,
    `TooManyBuffers`, then `OutOfMemory`, the draw last;
  - **its block goes back with the report, and its place one flush later,** as a source's buffer's does.
- **Settled while building the first golden, reported to the owner to object to** (within decision 47):
  - **the gain ramps from 0.25, never from 0,** so no frame is silent and every seam is heard in the hash, and it ends at
    12 s of the 16, so the steady gain is in it too;
  - **the source starts at frame 37,** so the seams fall inside quanta: 2 s is 750 quanta, and the mutation pass showed
    that a start at 0 put every seam of the whole loop on a quantum's edge (the golden rewritten before it was pushed);
  - **a second case loops between points inside the buffer,** beside the golden's whole loop: only there does a frame
    follow `loopEnd` for a seam to play wrongly;
  - **the float64 reference is checked on every run,** not only when the golden changes, since it costs little.
- **Settled while building the golden harness, reported to the owner to object to** (each within decision 27, on
  `@kama/graphics`' pattern):
  - **the hash is SHA-256 from std, over the shape and the rate as well as the samples' bits,** so a render of another
    length or rate is another golden, and one hash serves every render;
  - **there is one golden a test, not one a machine or leg,** since `reproducible-float` makes every leg's samples one
    (decision 14), so `update-goldens.sh` refuses without `emcc` and `node`;
  - **a golden that is no hash fails by itself,** 64 lowercase hex digits and at most one line's end, never trimmed.
- **Settled while building stereo buffers, reported to the owner to object to** (each within decision 38, on Web
  Audio's § Channel Up-Mixing and Down-Mixing):
  - **every mix sums each output channel over the input's channels in their order,** each times its weight, from its
    first part, and sqrt(0.5) is its `float32`: the bits can differ from Chromium's grouping (`L + sqrt(0.5) * (C +
    SL)`), and are the same on every leg;
  - **the capacity's down-mix happens in the buffer's render,** the one source of more channels than a node carries,
    by the same rules and sums as a mix into a node; the mix's own bound stays as a guard on the slot's block;
  - **its count is one a quantum a node plays down-mixed,** none for an ended source still rendered, read through a
    tests' seam as `late()` is, and made public with playback statistics (FEATURES.md's row), not as a call of its own;
  - **a sum mixed up in place writes silence on a channel nothing goes to,** never a multiple of what its block held.
- **Settled while building the program's buffers, reported to the owner to object to** (each within decision 44, on
  Web Audio's text):
  - **`AudioBufferOptions.make(length:, sampleRate:)`,** Web Audio's two required members, its `numberOfChannels` a
    field, 1 by default, and the package's `memory` beside them, the global heap by default, as
    `OfflineAudioContextOptions` holds its own;
  - **a buffer's shape takes the context's ranges,** as Web Audio's constructor and `OfflineAudioContext`'s state the
    same ones, checked by one function; **a NaN or infinite rate is `NotSupported`,** where Web Audio's IDL throws a
    `TypeError`, as the package folds a NaN time into `Range`;
  - **a make with no room for the block that counts the samples gives the samples back,** so a refusal leaves nothing
    out, though it drew; only a refusal of the shape, or of a length no `isize` can count, draws nothing at all;
  - **`copyToChannel`'s source is a `ConstView<float32>`,** read-only, as the call only reads it, and the call is
    `unsafe`, as `copyFromChannel` is, since a view is indexed through an `unsafe` operator;
  - **`OutOfMemory`'s message names a buffer's samples** beside a context's capacities.
- **Settled while building the buffer source's make, reported to the owner to object to** (each within decisions 4,
  41 and 44, on Web Audio's text):
  - **`AudioBufferSourceOptions` carry no buffer:** a value cannot hold a counted resource, so the buffer is set with
    `setBuffer(buffer:)`, Web Audio's attribute, and the options hold the rest, Web Audio's defaults;
  - **the buffer is set once, and a set to none is not offered:** Web Audio's `[[buffer set]]` refuses a second
    buffer, and its `null` set is the one way it has to clear one, which a program here never needs;
  - **the row holds the buffer on the program side,** a `FixedArray<Optional<AudioBuffer>>` beside the source states,
    so every copy of the node sees one attribute; it goes at the node's freeing or when the row is taken again. It is
    seven pointers a row, 56 bytes on a 64-bit target and 28 on wasm32, the `Shared`'s allocator four of them;
  - **the make's text names its parameters' values,** `made buffer source 0:1 at rate 2 detune -300`, so a case sees
    they travel in the make, as a constant's offset does;
  - **`playbackRate` and `detune` are unbounded,** Web Audio's nominal range for this node's two (an oscillator's
    `detune` is the one bounded), and k-rate is the render's to honour, not the handle's: `automationRate` comes with
    the synth (decision 41).
- **Settled while building the buffer source's playing, reported to the owner to object to** (each within decisions
  3, 4, 5, 9 and 44, on Web Audio's text, and where it leaves the choice, Chromium's, the browser most players use):
  - **`start(when:, offset:, duration:)`, the offset always given and the duration an `Optional<float64>`,** none to
    the buffer's end, since kama has no default arguments: MDN's three-argument call, written out;
  - **an offset and a duration become the buffer's frames by decision 3's idea:** one a frame made lands on that frame
    exactly (0.1 s at 48 kHz is frame 4,800, though `0.1 × 48000` is not), else the time times the rate;
  - **a source that is not looping ends when its buffer has played,** Web Audio's prose, where its pseudocode waits
    for the stop (RESEARCH.md § 14.1, disagreement 5), in the quantum that plays the last frame;
  - **with no buffer it plays silence, and a buffer set after the start plays from its offset** from the quantum it
    lands in, Chromium's reading: its read index stays put while it has no buffer;
  - **decision 44's table is the package's `SlotTable`,** each buffer counted by the sources playing it, a second
    source of a buffer sending nothing more; **nothing is added to the way back:** a source's end or freeing, read
    already, counts its buffer down, and at the last the context lets the samples go, its `Forget` sent at the next
    flush, its id free once staged since every later install lands behind it;
  - **a start needs room for all its commands, two or three, before it sends any,** and `TooManyBuffers` comes after
    `TooManyCommands`, both after Web Audio's own refusals;
  - **`bufferCapacity` is 1,024 by default,** one for each default node row, since a source plays one buffer at a time:
    128 bytes each on a 64-bit target, 104 on wasm32, 128 KiB at the default;
  - **the install carries the samples' address,** which an audio side in the program's memory reads in place; on the
    page route the worklet's instance holds its own copy of each buffer, once, which is AUD-7's to build;
  - **until stereo buffers, a buffer of more channels than a node carries plays its first ones,** the speakers'
    down-mix at the capacity being step 3's; and the render reads one frame a frame until the rates (step 2's third
    part);
  - **a command's text is `unsafe` to read,** since an install's address is a raw pointer.
- **Settled while building the copy on a write, reported to the owner to object to** (within decision 45):
  - **a buffer's handles share a box over the block they see now,** so a write that goes to a copy turns every handle,
    as every reference to one Web Audio buffer sees one buffer; it costs a buffer a third block;
  - **"held" is a context holding the block for a source,** counted on the block, from the first start that takes it to
    the moment the context lets it go after its last source; a write before any start, or after, is in place;
  - **the render's own output is written in place,** since no source can hold it before the render hands it over.
- **Settled while building the guarded window, reported to the owner to object to** (within decision 48):
  - **with no room for the copy, the window opens over no samples, and its guard's `opened()` answers `OutOfMemory`:**
    a mint cannot answer a `Result`, so the window cannot refuse, and writing nothing is how it changes nothing;
  - **the window's refusal of a start comes first among a start's own,** beside a second start's `InvalidState` and
    before `Range`;
  - **a window counts itself on the buffer's box,** so a window through one handle refuses a start through every other,
    and two windows at once are counted apart.
- **Settled while building the loop, reported to the owner to object to** (on Web Audio's text, its prose where its
  pseudocode differs, and Chromium's where it leaves the choice):
  - **the loop attributes are setters,** `setLoop(loop:)`, `setLoopStart(loopStart:)` and `setLoopEnd(loopEnd:)`,
    each answering `Range` for a time not finite and `TooManyCommands` with no room while it plays; the make refuses a
    point not finite before it takes a row;
  - **a start sends a `Loop` only when it loops,** so a start that does not costs nothing more;
  - **a playhead at or past `loopEnd` enters the loop at `loopStart` exactly,** a start past it and a `loopEnd` moved
    before it alike, as Chromium's read index does, where Web Audio's prose says playback begins at `loopEnd`: with the
    seam spliced there, `loopStart`'s frame is the one after it;
  - **a negative `loopStart` loops from 0, and a `loopEnd` of 0 or below to the buffer's end,** each loop point as its
    own definition reads it: decision 49, the owner's on 2026-11-27, once Chromium's source was read. The pseudocode's
    condition, which loops the whole buffer for both, was taken here until then.
- **Settled while building the reader, reported to the owner to object to** (within decision 46, on Web Audio's text,
  then the four implementations, then Chromium's):
  - **the start's fraction is kept** (disagreement 1): the `Start` command carries it, a `float64`, 0 for a time made
    from a frame; the playhead moves by it times the step on the first frame; a late start drops it;
  - **an offset and a loop point between frames are kept,** the prose's "without rounding", where Chromium rounds the
    offset to a frame at a rate of 1;
  - **the step is clamped to 1,024 either way,** Chromium's and WebKit's, and **a step that is not a number is 0,** so
    the source holds its frame as a rate of 0 does;
  - **a whole frame is read exactly, frame by frame,** where Chromium skips the interpolation for a whole quantum: the
    samples are the same, and the quantum's skip is a cost to measure with the slice's budget;
  - **past a buffer's last frame, not looping, the reader extrapolates** from its last two, as three of the four do;
  - **a duration counts `|step|` a frame** (disagreement 4), and **a negative step plays backwards,** ending at the
    buffer's start; going backwards a loop wraps from `loopStart` to `loopEnd`, held by a case since 2026-11-27.
- **Settled on 2026-11-27, where Web Audio's pseudocode, Chromium and WebKit agree, reported to the owner to object
  to** (RESEARCH.md § 14.1 and § 14.2; each case seen red first):
  - **going backwards, a playhead below `loopStart` enters at it,** a start below it (the pseudocode's first frame) and
    a `loopStart` moved above the playhead alike (Chromium's and WebKit's clamp; the pseudocode would wrap a moved one
    into the loop), as a forward playhead past `loopEnd` enters at `loopStart`. The build played the frame below and
    then jumped by the overshoot;
  - **going backwards, a playhead past `loopEnd` plays its tail down into the loop,** the reader splicing at `loopEnd`
    only from a frame inside the loop. The build made it jump to `loopEnd`, on a misreading of `start()`'s prose, whose
    backward clause names `loopStart` (disagreement 3, corrected);
  - **an offset past the buffer's end is clamped to it,** `start()`'s "silently clamped to [0, duration]", and going
    backwards the frame at the buffer's end is a silent one, then the buffer down. The build ended such a source at
    once, so `start(offset: buffer.duration)` at a rate of −1, the usual way to reverse a sound, played nothing;
  - **that silent frame counts nothing toward a duration:** the prose's "buffer content to be output" and Chromium's,
    where the pseudocode's `bufferTimeElapsed` counts it.
- **Settled while building the table, reported to the owner to object to** (each within decisions 34 and 35):
  - the name `SlotTable`, and its calls: `take()`, `countUp(id:)`, `countDown(id:)`, `nextRelease()`, `free(id:)`,
    `countOf(id:)`, `length()`, `capacity()`, `retired()`;
  - an id is a bare `int64`, as decision 34 words it, not a type of its own: a `type value` would need `Equatable`
    for `==`, and a command's field is the `int64` either way;
  - generations start at 1, and the last is 2^32 − 1;
  - a row has five states: free, taken, marked (its last drop made), released (`nextRelease()` handed it to the flush)
    and retired. `free(id:)` takes only a released row, so a report can never free a row whose release was not sent;
  - an id that names no row in the state a call needs is refused with `false`, `None` or a count of 0, never a trap;
  - a capacity above 2^32 is `BadCapacity`, checked before the allocator is asked, and the error's message says so.
- **Settled while building the handle, reported to the owner to object to** (each within decisions 3, 4, 6, 34 to 36):
  - **`BaseAudioContext` is a contract, not a base type.** kama's inheritance forbids a derived type to add a public
    member, and each context adds its own, as `GainNode` adds `gain`. The node that `connect()` takes will be a
    contract, `AudioNode`, for the same reason, when `connect()` comes;
  - **what a context and its nodes share is an internal module, `audio::graph`,** which no program can import.
    `BaseAudioContext.stateFor(key:)` is public, as a contract's members are, but its key's type is in that module, so
    only the package can call it. Decision 31's cut gains it;
  - **a node is `Copyable` with a bare hand-off that moves,** as `@kama/gpu`'s handles are: `copy g` counts up;
  - **the first context is `OfflineAudioContext`,** made with `make(options:)` from `OfflineAudioContextOptions.make(
    length:, sampleRate:)`, whose other fields take Web Audio's defaults (`numberOfChannels` 1), then
    `nodeCapacity`, 1,024 by default, and `memory`, the global heap by default;
  - **`AudioError` is `NotSupported`, `OutOfMemory` or `TooManyNodes`.** `NotSupported` is Web Audio's
    `NotSupportedError` for its ranges: 1 to 32 channels, at least one frame, 3,000 to 768,000 Hz; a node capacity
    below one is the same;
  - **`GainNode.make(context:)` takes no options yet.** Its `gain` comes with `AudioParam` and the commands;
  - **the test seam into a context is two `friend` grants,** `audiotests::rowsHeldIn` and `releaseDueIn`.
- **Settled while building the commands, reported to the owner to object to** (each within decisions 6 to 8, 31 to 33
  and 35):
  - **`Command` is in the internal `audio::graph`,** since it is the protocol between a context, its nodes and the
    engine, and no program needs it. The tests read it as text through two more `friend` grants, `audiotests::flushIn`
    and `sentIn` (`made gain 0:1`). A probe showed that a module's `visibility` list names only the package's own
    modules, so the tests program cannot import it;
  - **a command is a kama enum with number payloads,** not a struct with a kind field. It is flat bytes all the same,
    and the audio side's `match` over it is exhaustive. Each kind arrives with the call that sends it, so there is no
    frame field yet: the first timed call brings it;
  - **the options are `ringCapacity`, 1,024 by default, and `backlogCapacity`, 4,096,** each at least one or
    `NotSupported`. The backlog is the larger, since every call of a frame waits in it until the flush (decision 33);
  - **a full backlog is `AudioError::TooManyCommands`,** and with both the backlog and the table full, the backlog
    answers first: it is checked before a row is taken;
  - **a release is taken from the table only when the ring has room,** by `Ring.room()`, so `nextRelease()` never hands
    over a release that cannot be sent;
  - **the backlog's move is `Backlog.stageInto(ring:)`,** and `flushInto` is it plus `publish()`, so a caller can stage
    more and publish once;
  - **the flush is not public yet.** Its callers come with their rows, `update()` (AUD-5) and the offline render's start
    (AUD-9).
- **Settled while building the audio side, reported to the owner to object to** (each within decisions 4, 5, 9, 31,
  32 and 34):
  - **the audio side's half of the slots is a public `audio::rt` primitive, `SlotArray<T, A>`,** the sibling of
    `SlotTable`: decision 31 gives `audio::rt` the real-time primitives the engine and a program's own DSP share, and
    the DAW and speech packages keep their own objects' audio-side state the same way. Its storage is the private
    `Slots`, since std's `FixedArray` traps when its allocator has no room (KAUD-7). Its calls are `put(id:, value:)`,
    `at(id:)`, `remove(id:)`, `length()` and `capacity()`; a value is put only into an empty slot, and generation 0
    marks one;
  - **the engine is `audio::graph::Engine`, internal,** in a file of its own. It owns only its array, and each quantum
    is handed the command ring and the way back, so the same engine serves a real-time context's audio thread and an
    offline render's. `EngineNode`, what it keeps of a node, holds the node's kind, which nothing reads until the
    render does;
  - **a command the audio side cannot apply is refused and counted,** not reported as an event: no call can send one,
    so each is the package's bug. Decision 9's error event comes with the first error a program can cause;
  - **the way back is a `Ring<Event>` of the node capacity,** so a report always has room (decision 9), and its one
    kind so far is `Event::Freed(node)`. Each later kind arrives with what sends it;
  - **the read of the way back is `ContextState.poll()`,** not yet public: `update()` (AUD-5) is its caller;
  - **five more seams to the tests program,** nine in all: `audiotests::quantumIn`, `pollIn`, `audioHeldIn`,
    `refusedIn` and `forgeIn`, the last adding a command no call would send, so a refusal can be tested.
- **Settled while building `connect()`, reported to the owner to object to** (each within decisions 3, 4, 6, 8, 31 and
  34, on Web Audio's text, read from its source on 2026-11-18):
  - **`connect(destination:)` alone,** Web Audio's `connect(destinationNode)` with `output` and `input` both 0: kama has
    no default arguments (a default is a parse error), and every node so far has one input and one output. The form
    that names them, and `connect` to an `AudioParam`, each take a name of their own when they come, since kama has no
    overloading;
  - **it answers `Result<Unit, AudioError>`,** std's idiom for a call that can fail and returns nothing, where Web Audio
    returns the destination for chaining: a refusal is an answer, never a trap;
  - **`AudioNode`'s members are `connect(destination:)` and `linkFor(key:)`,** the latter keyed as `stateFor` is, so only
    the package can call it;
  - **the refusals, in order:** a node of another context is `AudioError::InvalidAccess`, Web Audio's
    `InvalidAccessError`, contexts told apart by their state's address; a full backlog is `TooManyCommands`; every
    declared connection held is the new `TooManyConnections`. A duplicate is taken and sends nothing, even with every
    connection held, as Web Audio ignores "multiple connections with the same termini";
  - **`connectionCapacity`, 4,096 by default,** four for each of the default 1,024 node rows, at least one or
    `NotSupported`;
  - **cycles are allowed,** as in Web Audio, whose rendering algorithm mutes a cycle with no `DelayNode`. The muting
    comes with the render;
  - **the lifetime rule is a walk, a mark from the nodes that can sound,** not a count of live inputs, which would keep a
    released cycle forever: decision 4's "a node with a live input" read as Web Audio's dynamic lifetime does, a node
    kept while something that sounds reaches it. It runs only in a quantum that applied a release, and costs 5.0 µs
    natively and 6.6 µs on wasm at 1,024 nodes and 4,096 connections (`.scratch/aud1-mark/`), a quarter of a percent
    of a quantum. An incremental form can replace it later with no change to the API;
  - **`Connections` is internal, and each side holds one:** the program side's answers a duplicate and the limit at the
    call and gives a freed node's connections back when the way back is read; the audio side's is what the walk
    follows. A slot's list is the connections of the node in it, and leaves with it, so only outputs are listed and a
    connection records only its destination: a freed node's inputs all come from nodes freed in the same walk;
  - **`Slots` moved to an internal module, `audio::store`,** a fourth module beside decision 31's three and `audio::graph`;
  - **`SlotArray` gains `set(id:, value:)` and `idAt(slot:)`;**
  - **one more seam, ten in all:** `audiotests::forgeConnectIn`.
- **Settled while building the render's first slice, reported to the owner to object to** (each within decisions 3, 4,
  6, 15 and 37):
  - **`framesPerUpdate`, 8,192 frames by default** (64 quanta: a game at 60 frames a second renders about ten times
    faster than real time), at least one or `NotSupported`. An update renders whole quanta until it has rendered at
    least that many, so it can pass it by up to 127 frames;
  - **`startRendering()` answers `Result<RenderRequest, AudioError>`,** a second start `AudioError::InvalidState`;
  - **`RenderStatus` is `Pending(framesRendered)` or `Ready(buffer)`:** no `Failed` until something can fail mid-render,
    and `Suspended` comes with `suspend()`;
  - **`update()` before the start flushes and reads the way back, and renders nothing;** the flushed commands wait in the
    ring for the render's first quantum;
  - **`AudioBuffer` is a counted handle on internal `Samples`, channel-planar `float32`,** and outlives its context. Its
    first calls are `sampleRate()`, `length()`, `duration()` (a `float64`, Web Audio's double), `numberOfChannels()`
    and `copyFromChannel(destination:, channelNumber:, bufferOffset:)`, the offset always named; an offset below 0 is
    `IndexSize`. `getChannelData` and `copyToChannel` come with the buffers a program makes, whose sample memory is the
    owner's question then;
  - **the output is the fourteenth part,** drawn at the make; an output past an `isize`, or a capacity whose bytes pass
    a `usize`, is `OutOfMemory` before the allocator is asked;
  - **a quantum is a constant 128 frames** until the engine's declared block (decision 15, AUD-9) makes it the program's
    setting;
  - **one more seam, eleven in all:** `audiotests::markIn`, which writes a value into the render's output, where silence
    could not show an overrun or a read of the wrong channel.
- **Settled while building suspend and resume, reported to the owner to object to** (each within decisions 3, 6 and
  37, on Web Audio's text):
  - **decision 3's one rounding rule:** a time takes effect at the first frame whose own time, the frame divided by the
    rate in float64, is at or after it. A time made from a frame lands on that frame, where a plain round-up of
    `time × rate` would put one frame in six at 48 kHz a frame late, a quantum late on a quantum's edge. It is
    `audio::graph::frameAt`, and every later timed call uses it. A time past 2^51 frames, about 1,500 years at 48 kHz,
    is refused, as negative, NaN and infinite times are;
  - **`suspend(suspendTime:)` and `resume()` answer `Result<Unit, AudioError>`,** the program learning of the stop from
    `poll()`, which answers `RenderStatus::Suspended(framesRendered)`. Web Audio's refusals are `InvalidState`, checked
    first;
  - **`suspendCapacity`, 64 by default,** at least one or `NotSupported`; every declared suspend held is the new
    `AudioError::TooManySuspends`, and a suspend reached gives its place back;
  - **the render stops after the quantum that reaches the frame,** so `poll()` says so at once, and updates while
    suspended flush and read the way back but render nothing;
  - **`currentTime()` is on `OfflineAudioContext`,** the frames rendered over the rate; `BaseAudioContext` gains it with
    the real-time context.
- **Settled while building the destination and the order, reported to the owner to object to** (each within decisions
  3, 4, 6 and 37, on Web Audio's text):
  - **the destination takes no row in the program side's table,** where the session's plan had said one more row:
    a program never makes or releases it, so a counted row would hold nothing a program does. Its handle holds the
    context's state, the audio side holds it from the make at the slot past the table's rows, and `nodeCapacity` stays
    the nodes a program makes. A `nodeCapacity` of 2^32 or more leaves its slot no id, and is `OutOfMemory`;
  - **`destination()` is a member of `BaseAudioContext`,** as Web Audio's `destination` attribute is, and the node
    answers `channelCount()` and `maxChannelCount()`, both the context's channels; it has an output, as Web Audio's
    does, so it connects onward;
  - **the order holds every node, reaching the destination or not** (Web Audio §1.5), and a node in a cycle, the
    destination too, is muted and left out;
  - **the order is one Tarjan search over the whole graph, run in a quantum that changed it,** as Gecko's is: 27 to
    39 µs natively and 40 to 50 µs on wasm at 1,024 nodes and 4,096 connections, 1 to 2% of a quantum; 172 to 244 µs
    at 4,096 nodes. An incremental order can replace it with no change to the API;
  - **`Slots`' indexer skips its division for an index in range,** which was over half of the search; a ring's counter
    past the end still takes it, and every element is the same;
  - **two more seams, thirteen in all:** `audiotests::orderAtIn` and `mutedIn`. `audioHeldIn` counts the program's
    nodes the audio side holds, the destination not among them.
- **Settled while building the render and the first source, reported to the owner to object to** (each within
  decisions 3, 4, 32, 38 and 39, on Web Audio's text):
  - **`start(when:)`, as decision 3 wrote it,** since 2026-11-24. From 2026-11-19 it was `start(startTime:)`, and
    `stop` `stop(stopTime:)`, the name Web Audio gives its other times, since kama reserved `when` (KAMA_GAPS.md
    KAUD-11); 0.9.1015 lets `when` name a parameter (KR-430), and both took Web Audio's name on the pin, 0.9.1027;
  - **a time Web Audio refuses is the new `AudioError::Range`,** for its `RangeError`, negative; NaN and infinity,
    which Web Audio's IDL refuses as a `TypeError`, are folded into it, as is a time past 2^51 frames;
  - **the option is `channelCapacity`, 2 by default, 1 to 32 or `NotSupported`,** and a context uses its
    `numberOfChannels` when that is more, so the destination always fits;
  - **a node's input is summed by its feeders:** each adds its output into the block of the node it feeds as soon as
    it renders, so a node's block is its input and then its output, and no node keeps a second block for its sum;
  - **only the up-mixes a node can reach are built:** one channel by the speaker rules, equal counts, and discrete
    otherwise. The speakers' down-mixes, and decision 38's down-mix at the capacity with its count, come with the
    buffer player, the first source of more channels, since no node can pass the capacity before it. The speakers'
    rules, up and down, are built since 2026-11-27 (SPEC.md § The render);
  - **`ConstantSourceOptions.make()`, its `offset` a field, 1 by default,** sent in the make's own command as
    `NodeKind::Constant(offset)`, so a make and its offset land together; the `AudioParam` comes with parameters;
  - **a constant starts on a frame:** decision 3's sub-frame fraction is a buffer source's, and comes with it;
  - **the late count is on the audio side,** read through a fourteenth seam, `audiotests::lateIn`, until playback
    statistics make it public;
  - **the program side keeps a byte a row for its source's state,** the eighteenth part, so a second start is refused at
    the call; it is cleared when the row is taken;
  - **`stop(when:)`, as the start,** and **Web Audio's `ended` event is polled:** `ended()` on the
    source, true once an `update()` has read the end on the way back, as what kama cannot await is polled (decision
    37's reasoning). A stop after the end changes nothing, as in Web Audio;
  - **a source ends in the quantum that renders up to its stop,** reported then, and its freeing, if released, comes in
    the next quantum's walk;
  - **the way back holds two reports a row,** a node's end and its freeing, where decision 9 sized it at one: an update
    may render many quanta before it reads them;
  - **`numberOfInputs()` and `numberOfOutputs()` are members of `AudioNode`,** Web Audio's, and a connect to a node
    with no input is `IndexSize`, after `InvalidAccess`, as Web Audio's connect checks them. The first mutation pass
    found it: a connect to a constant was taken, and one not playing passed its input on.
- **Settled while building `AudioParam`, reported to the owner to object to** (each within decisions 3, 32 and 40 to
  43, on Web Audio's text at `afa7542e`):
  - **a node answers its parameter as a handle,** `gain()` and `offset()`, each a fresh `AudioParam` holding a counted
    copy of the node's row, one accessor as MDN's `gain.gain`, where decision 3's `x()`/`xMut()` pair would have split
    reading `value()` from the calls. Both shapes compiled on the pin (`.scratch/aud29-param/`); a kept parameter keeps
    its node's row, so its timeline is never another node's;
  - **every call answers `Result<Unit, AudioError>`,** as `connect` does, where Web Audio returns the parameter for
    chaining; `setValue(value:)` is the `value` setter;
  - **a refused `setValue` changes nothing,** `[[current value]]` included, where Web Audio assigns the slot before the
    `setValueAtTime` it calls throws;
  - **event times are frames** by decision 3's rule, where Web Audio's text says times "are not quantized", so a ramp
    runs between two frames;
  - **a command landing after its frame keeps it,** counted late: the render is from then on what it would have been
    had it landed in time, and a replay is the same run. Chromium moves a late event to its landing time, which can
    reorder it after an event that began meanwhile;
  - **a ramp's implicit start is a command of its own,** an anchor sent first at the call's frame, which takes a place
    in the pool, as Chromium inserts a `setValueAtTime`. Web Audio's "current context time" for a ramp after a started
    target is that frame;
  - **a hold that adds a set needs room for it once the events it cuts are counted out;**
  - **both sides apply the one rule to a parameter whenever they change it,** the program side at the call and the
    audio side as the command lands, not only as time passes. Found while building: otherwise calls that each pass the
    one before (three `setValue`s at one frame, two events declared) land together in one quantum and overflow the
    audio side's pool. So decision 42's "never below" is, exactly: at every command the audio side holds no more events
    than the program side counted when it made the call; a cancel on its way makes the program side count fewer until
    it lands, before any call that uses its room;
  - **`TooManyEvents` is a new `AudioError`,** and `Range` takes a value, a target or a time constant not finite,
    Web Audio's IDL `TypeError` folded in as for times;
  - **the clamp to `[minValue, maxValue]` and the NaN rule wait** for the first parameter with a narrower range or an
    input: with `gain` and `offset` unbounded and inputless, nothing can reach them, so code for them now could not be
    tested;
  - **a command grows from 24 bytes to 40,** a target's value and time constant beside its frame: 16 KiB more for the
    default ring and 64 KiB for the backlog;
  - **`PARAMETERS` is one a slot,** a gain's and a constant's; the buffer player's two widen it (two since
    2026-11-24);
  - **the getter reads the engine's value at the last quantum's first frame directly,** which a real-time context's
    snapshot (decision 9) replaces;
  - **its cost, measured:** an event takes 64 bytes, a point of 24 on each side and its values' 16 on the audio side
    (256 KiB at the default 4,096), and a node slot's parameters 48 (48 KiB at 1,024 rows);
  - **two more seams, sixteen in all:** `audiotests::eventsHeldIn` and `audioEventsIn`.
- **Proved by mutation:**
  - `AudioParam` and its timeline (`.scratch/aud29/mutate_param.py`, through the whole gate): **99 of 107 caught,** 2
    by a hang, none refused by kama. Four cases were written before the pass for the misses it would have had (the
    held value once every event is cut, two targets in a row, an unrendered node's events, a freed node's event at
    frame 0). The first pass caught 93 of 109. Six misses showed a case too loose, each now written and caught on the
    rerun; two were redundant code in a make's reset, now gone; eight are equivalent (two guards no call reaches, three
    that only cost, two refusals or parameters no call sends, and the program side's reset of `setAt`, which the tests'
    poison hides), two of them held by review.
  - a source's stop and its end (`.scratch/aud29/mutate_stop.py`, through the whole gate): **33 of 38 caught,** none
    by a hang, none refused by kama, the other 5 equivalent (refusals of stops no call can send, an unstarted source
    ending, and a stop before its start written as silence). Four cases were written before the pass for the misses it
    would have had; its one miss showed an ended source's repeated report, now written as a way back filled by it.
  - the render and the first source (`.scratch/aud29/mutate_render2.py`, through the whole gate): **69 of 81 caught,**
    none by a hang, none refused by kama. The first pass caught 58 of 75, `blockAt`'s channel and `frameAt`'s negative
    time among them, and found a defect: a connect to a source was taken, so a constant not playing passed its input
    on. Now `numberOfInputs()` refuses it as `IndexSize`, and its 8 mutations are caught. Three misses showed a case
    too loose, now written (a node feeding two, a destination muted mid-render, a start's command); two were redundant,
    now gone; eleven are equivalent for now (seven wait for a node of more than one channel besides the destination,
    two only cost, two are refused by the program side first), and one is held by review.
  - the destination and the render's order (`.scratch/aud29/mutate_order.py`, through the whole gate): **72 of 77
    caught,** 3 by a hang, none refused by kama, the other 5 equivalent. The first pass caught 71 of 78. One miss showed
    every cycle reached from its own lowest slot, now written as cycles reached through their feeder; one was a
    redundant clearing, now gone. The equivalents: a node made muted (the search writes it first), the search every
    quantum or left due (cost only), a muted node never unmuted (caught by the `disconnect` cases since 2026-12-03),
    and the 2^32-row guard (held by review).
  - the ring and the backlog (`.scratch/aud29/mutate_ring.py`, through the whole gate): 38 of 39 mutations of
    `src/rt/ring.kama` are caught, none by a hang.
    - **The miss is the publish made relaxed,** a weak-memory race: caught in one run, missed in the next. So the
      release and acquire pair is held by review. RESEARCH.md § 6.1 found that ThreadSanitizer is not the evidence
      either.
    - **A flush publishing each item on its own** is visible only from another thread. The backlog's thread case
      catches it on every leg in 5 of 5 runs.
  - the slot table (`.scratch/aud29/mutate_slots.py`, through the whole gate): **47 of 47 mutations caught,** none by
    a hang. The first pass caught 43, and each of the four it missed showed a case too loose, now sharpened (SPEC.md
    § Proved by mutation). `free()`'s second clearing of a row's link was dropped before the pass as redundant.
  - the memory, the context and the first node (`.scratch/aud29/mutate_handle.py`, through the whole gate): **39 of 40
    caught,** none by a hang, the 40th equivalent (the options' default `length`, which the one constructor writes
    first). The first pass caught 37; its two other misses showed the tests blind to the global heap, which the tests
    program now counts.
  - the commands (`.scratch/aud29/mutate_commands.py`, through the whole gate): **52 of 53 caught,** none by a hang, and
    none refused by kama. The miss is the flush sending releases while the backlog still holds commands. On one
    thread that is invisible, since a backlog left holding commands means the ring is full. It matters only when the
    audio side pops on another thread between the move and the releases, a race held by review, as the ring's release
    store is.
  - the slot array, the engine and the way back (`.scratch/aud29/mutate_audio_side.py`, through the whole gate):
    **52 of 52 caught,** none by a hang, and none refused by kama. The first pass caught 49 of 51, and each miss showed
    a case too loose, now sharpened: the slot array's read past the array, which wraps onto slot 0, held nothing there;
    and no case had a command ring smaller than its rows, so the way back sized by the ring passed. The 52nd proves the
    no-room case, green against the stub.
  - suspending and resuming (`.scratch/aud29/mutate_suspend.py`, through the whole gate): **35 of 37 caught,** none by a
    hang, none refused by kama, the rule's edges held by the cases written for them before the pass. The other 2 are
    equivalent for suspend, since a frame of 0 or below is always at or before the current time: `frameAt` taking a
    negative time, and an unconvertible time read as frame 0. **The first guard waits for the first timed call:** a
    source's `start(when:)` with a negative time, Web Audio's `RangeError`, brings the case that catches it.
  - the offline render's first slice (`.scratch/aud29/mutate_render.py`, through the whole gate): **54 of 55 caught,** 1 by
    a hang, none refused by kama. The first pass caught 45 of 54, silence hiding most misses; seven are caught by
    sharpened cases (a mark where the last quantum's overrun lands, a render with less than a quantum left, the bytes
    each channel adds, the copy case's channels marked apart), and `renderDone`'s check of the start was equivalent and
    is gone. **The 55th, `blockAt` reading channel 0 for every channel, waits for a node that renders:** only the engine
    writes its block, with silence.
  - connect and the lifetime rule (`.scratch/aud29/mutate_connect.py`, through the whole gate): **78 of 81 caught,** 4 by
    a hang, none refused by kama, and the other 3 equivalent. The first pass caught 66 of 82. Eleven misses showed a
    case too loose, now sharpened or written: no node had two outputs, no pool of more than one was filled, no freed
    slot was reused and connected from, the engine's duplicate and second release were forged only where they would be
    refused anyway, and no case filled the backlog and the connections at once. Two showed the connections' source
    field could not matter, and it is gone. The equivalents: `firstOut`'s range guard, whose callers name held slots,
    and the walk in every quantum, which frees nothing more, only costs more.
- **Decided on the way:**
  - on 2026-11-15, where a call scheduled ahead waits (32, in its node, as in Web Audio) and that a flush lands whole
    (33);
  - on 2026-11-16, AUD-2's four questions: a node's count in the program side's slot table, a public `audio::rt`
    primitive, its ids 32 + 32 bits (34), and a dropped node's release sent after the backlog (35);
  - on 2026-11-18, the program's memory as callbacks, `AudioMemory` (36), and kyoten's pin at 0.9.978 on both
    machines, for `try new` into a `Shared` (KR-399 to KR-402);
  - on 2026-11-19, the offline render as a request the program polls, advanced by `update()` (37), a node's output
    samples in a block of its own drawn at the make (38), and `ConstantSourceNode` as the first source (39);
  - on 2026-11-20, `AudioParam`'s four questions: one pool of events per context (40), `gain` and `offset` a-rate from
    the start (41), the program side's own copy of each timeline with one rule for dropping events (42), and the curve
    with the buffer's sample memory (43);
  - on 2026-11-21, the buffer player's two, asked at the end of `AudioParam`'s session: a buffer's samples from the
    program's memory at its make, belonging to no context (44), and a write into a playing buffer going to a copy (45);
  - on 2026-11-24, the buffer player's last two, asked while readying its session on RESEARCH.md § 14: the node reads
    between frames linearly, the ladder's other rungs with AUD-30's voices (46), and the loop seam's test is seeded
    noise compared exactly (47); and, found building the buffer's make, how a program writes a buffer's samples:
    Web Audio's calls and a guarded window (48);
  - on 2026-11-27, the buffer player's loop edges, asked once Chromium's, WebKit's and Firefox's sources were read for
    step 2's open ends: each loop point read as its own definition reads it (49), and a step longer than the loop
    wrapping by whole loops (50).
- **Found on the way: KAUD-7, KAUD-8, KAUD-9 and KAUD-10.**
  - std's collections trap when their allocator has no room (KAUD-7, kama's KR-403, briefed). So every declared
    capacity takes its storage as the ring's does, through `Slots`, since 2026-11-18 in the internal module
    `audio::store` (`src/store/slots.kama`), so `audio::graph`'s parts take theirs the same way.
  - `try new(allocator:)` into a `Shared` trapped when the object fit and its control block did not (KAUD-8). Fixed in
    0.9.973 and retired.
  - A generic function's instance could not be bound to an `fnptr` (KAUD-9), so the package could not write the
    callbacks for any allocator, and a program with its own writes three free functions. Fixed in 0.9.1005 and
    retired: `AudioMemory.of(allocator:)` comes when a program asks for it (decision 36's later).
  - `try new(allocator:)` whose box has no room leaks a temporary built in its argument list (KAUD-10), though KR-402
    drops a local given to it. The nodes' no-room case caught the engine's array left out at a budget of 640 bytes,
    so the engine is bound to a local before the state's `try new`.
  - std's `FixedArray` traps when its allocator has no room, as KAUD-7's collections do, so the slot array takes its
    storage through `Slots` too.
  - On 2026-12-03, building the device, three more, each with a repro on the pin and a workaround (KAMA_GAPS.md): a
    function bound to an imported contract member's `fnptr` parameter is refused through a generic bound (KAUD-12),
    so a callback is bound to a typed local first; a member call on an indexed call result cannot resolve its receiver
    (KAUD-13); and an array literal's elements are not typed by the destination's element type (KAUD-14), so a frame
    count past 2^31 takes a suffix.
- **Next:**
  - **AUD-29's buffer player and its first golden are built** (decisions 44 to 51), each step proved by mutation (SPEC.md
    § Proved by mutation): the start (the rename to `when:`), the buffer's make, its writes and window, and the buffer
    source, its table, loop and reader (2026-11-24 and 25); its loop's edges and stereo buffers (2026-11-27); and the
    golden harness, the first golden `loop-exact`, and `setValueCurveAtTime` with the golden `param-automation`, which
    finishes `AudioParam`'s timeline (2026-12-02). What is left, in order:
    0. **The start:**
       - pull kyoten;
       - fast-forward `../kama-window`, `../kama-gpu`, `../kama-graphics` and `../kama-jolt`, which kyoten's workspace
         names (`@kama/image` comes from the registry since 2026-12-07, `../kama-image` no longer a member), and kyoten's
         example clones, `examples/games/fps` and `vr`, whose hello cube kyoten's gate draws. Clone any member that is missing. A `kama.lock` that `pkg install` rewrote is set aside once it is
         seen to be origin's own. kama-registry's session works in the package trees on this machine too: a commit or an
         edit there that is not on its origin is its own, left alone;
       - run both gates on the pin, the package's with its real-output leg, which writes silence to the default output
         (decision 61), and its browser leg, which runs the web device's cases and its gesture's headless in the pinned
         Firefox and Chrome for Testing. A failed browser run keeps its evidence in `tests/out/evidence/`, and a Firefox
         run that lost its first stream is named so (RESEARCH.md § 18.3): run the gate again;
       - **run each open entry's repro in KAMA_GAPS.md on kama's newest,** not only look for the id expected to fix it
         (2026-12-28: KAUD-22 was fixed under KR-654 while this step watched KR-532, unseen for six days). kama's newest is
         a clean clone of origin's `dev` built beside the pin; the runs take a minute (`.scratch/port/gaps.sh`);
       - read kama's log on origin's `dev` since `b3631af1` (0.9.1377, 2026-12-28; the package's pin is 0.9.1232,
         `94f35abb`, kyoten's, since that day): `git -C ../kama fetch origin dev`, then `git log b3631af1..origin/dev`.
         Never read `../kama`'s own `dev`, which
         holds kama's Mac session's commits before it pushes them;
       - read this package's CI on `main`'s newest commit, and fix it first if red: GitHub's API is readable without
         signing in, and `gh` is not on the Mac (`curl -s https://api.github.com/repos/cosmic-canopy/kama-audio/actions/runs?per_page=3`,
         then each job's `check-runs/<id>/annotations`, which carry the FAIL lines and, since `37eb9a3`, each record's fall
         as a notice). A run's own FAIL line is an
         annotation even where the gate then skips it: on Windows' runners, which have no output, the native players'
         "the context was refused" lines are always there, green job or red;
       - kyoten records the sibling repositories' commits its gate builds in its `.siblings`
         (`tools/siblings.sh check`); fast-forward each clean checkout to its origin.

       **At the session of 2026-12-23, its second, run on into 2026-12-26** (the owner: "lets start the next session";
       asked step 5's three questions, the owner took the recommended answers, first asking of the state "is option 1
       the production answer? what do peers do?", which a pool per kind was not):
       - **Step 0:** kyoten pulled to `61c840b` and kama-graphics fast-forwarded to `fc8f303`; kama-window `1b1608a`,
         kama-gpu `3699981`, kama-jolt `2326030`, fps `55cf5ab` and vr `d876083` even with their origins and clean; this
         one's untracked `kama.lock` of 2026-12-15 left as it was. kama's `dev` on origin read from `e1768c89` to
         `b57009a6`, 57 commits to 0.9.1323: KR-532 still open, claimed by kama's Linux box, so KAUD-22 stands and the
         package stays on 0.9.1136; none touches an open KAUD entry. The native tests in debug the baseline, 855 cases,
         none failed.
       - **CI's red on `918e297`** (run 51410344463), Linux alone: sfx's render 33,533,338 instructions a second of
         audio, 254 over its record (0.00076 %). Both commits were counted in a Linux container on aarch64 with their
         symbols kept (`.scratch/ci918/`): at `918e297` clang inlines kama's access check into the engine's
         `Samples.writeRuns`, 2,250 out-of-line calls a pass of the scene gone, and compiles `writeRuns`,
         `ContextState.flush` and the scene's update otherwise, 18,296 a second fewer there; no work was added. CI's
         count recorded with that reason (`e44b5ae`). CI on `9e73965` (run 51634245873) green on all three jobs, the
         record holding.
       - **The times not measured:** the load read 1.7 to 4 through the session, the mutations and the web builds
         running; they stay owed.
       - **Decision 128** (`9e73965`): the owner's three choices, a bus carrying an effect chain, a node's state drawn
         at its make as a buffer's samples are, and a filter's tail until its state is silent. RESEARCH.md § 24.6 read
         Web Audio's editor's draft of 21 December 2026, Chromium's and Firefox's biquad, stereo panner and compressor
         at source, and miniaudio's and Godot's state; FMOD's, Wwise's and JUCE's pages refused the fetch, so theirs are
         from their APIs.
       - **Step 5a built, test-first: `StereoPannerNode`** (`6842cad`): `pan` a-rate in [−1, 1], clamped where it is used;
         at most two channels in, stereo out; the spec's law in float64, rounded once. The equal-power law is now
         `Pan`'s, written once for the panner, the voice's place and the stereo panner, the panner's and the voice's
         goldens unchanged. 10 `stereo-panner` cases, 7 red against a stub that passed its input through, and the
         `stereo-panner` golden, its error 1.3e-15 of the reference's power (−148.7 dB), held within 2e-15. The rest
         oracle's random graphs hold stereo panners fed by constants. 31 mutations: 30 caught, the node made a source
         only once a forged start was refused by a new case, and one equivalent, a NaN kept, which no parameter
         computes. The engine's render carries it whatever a program makes: the loop's web code 1,235 B more on its
         page build, 1,023 without WAV and 570 isolated, of which the render is 313, the law written once 87 and the
         kind's arms about 170, each measured by taking it out; sfx's 1,273 and 351. FEATURES' Stereo panner row stays
         planned until sfx uses it in 5c. The gate green in 53 min, sfx's times warning at a load of 8.8.
       - **Found, older than this session:** the makes take an option Web Audio's IDL refuses as not finite (its
         `TypeError`): `ConstantSourceOptions.offset`, `AudioBufferSourceOptions`' `playbackRate` and `detune`, and
         `VoiceOptions`' `gain` and `spatialBlend` with its source's two, where the panner's and the stereo panner's
         refuse theirs as `Range`.
       - **The makes' options not finite refused, test-first** (`467b76c`): each `Range` before anything is taken, the
         check written once in `audio::graph`'s `finite.kama` (`finite`, and `playbackFinite` for a buffer's playback).
         Three cases red first, each at its first refusal; 10 mutations, all caught. sfx's web code 41 B less on its page
         build and 45 isolated. The gate green in 48 min: 869 cases native and 848 on wasm, 0 failed.
       - **CI's red on `6842cad`** (run 51652008020), Linux alone, Windows green and macOS's job never acquired by
         GitHub's hosted runners: sfx's render 1,015,923 instructions a second over its record (3.03 %), the loop's 750
         (0.0049 %). Counted in the container on aarch64 (`.scratch/ci684/`): `6842cad` moved a frame's reads and
         writes into `placeFrame`, a method of the engine's called from both panning loops, which clang compiled out of
         line, its `Pan` copied and the block's place read again at every frame, 4,137,877 a pass more, all in the
         panning loop. Fixed in `9592a4c`, each loop writing its frame again, the law still `Pan`'s alone (`leftOf`,
         `rightOf`, inlined), and the reason in `pan`'s comment, kama having no inline attribute: sfx 34,321 a pass under
         `9e73965` there, the goldens unchanged. The loop's moved only in `Engine.render`'s match on a node's kind, its
         new arm compiled otherwise (2,250 a pass fewer on aarch64), no work added: its record raised from CI's count
         with that reason. The web code 183 B less on the loop's page build, 192 without WAV and 171 isolated, sfx's 204
         less and 40 more isolated.
       - **The times still owed:** the load read 4 to 24, kama's own session building and testing in the Mac's
         container.
       - **CI on `9592a4c`** (run 51664189306): Windows and macOS green, Linux red on sfx's record alone, 33,533,730
         instructions a second, 392 over it (0.0012 %), the loop's at its new one. Counted in the container on aarch64,
         `9592a4c` is 34,392 a pass of the scene fewer than `9e73965` (`Engine.render` 29,389 fewer, `panOf` 9,398
         fewer, `levelAndPlace` 3,675 more), and no play or make function moved, so `467b76c`'s refusals cost a pass
         nothing: x86_64's clang compiles the panning loop otherwise. CI's count recorded with that reason (`e4b2044`).
         CI on `e4b2044` (run 51676781234) green on Linux and Windows, macOS's job never acquired by GitHub's hosted
         runners, as on the two runs before, its capacity's notice said.
       - **Step 5b built, test-first: a node's state, `BiquadFilterNode` and its tail** (`6f95ad0`):
         - *the state:* drawn from the context's memory at the make, sized by the kind and the most channels a node
           carries, `OutOfMemory` with no room and nothing changed; its address crossing in `Command::Made`; given back
           once `poll` reads the node freed. On the page route the far side draws its own where the make lands
           (`Far.land`), and gives it back in the quantum whose post reports the node freed. A make it has no room for
           is refused and counted there, and its release is answered with a `Freed` of its own, so the program side's
           row comes back, which would otherwise have leaked.
         - *the filter:* the eight types by the cookbook's coefficients in float64 with both browsers' limits; its four
           parameters a-rate, each clamped to its range where the render uses it; its type an attribute. Coefficients
           once a steady quantum and at every frame otherwise, only on a change; direct form I in float64, rounded
           once; `getFrequencyResponse`.
         - *the tail:* it rings until its state is silent, denormals flushed at each quantum's end, a channel its input
           no longer carries cleared; the lifetime walk keeps a released filter while it rings. The walk's random
           graphs found a released filter muted in a cycle held for good, since a muted node is never rendered, so its
           ring never ended: a muted filter now ends its tail where it is muted, making the walk due once released.
         - *held by* 18 `biquad` cases, 7 of the 13 first written red against a stub that passed its input through,
           and the `biquad` golden, its error 5.8e-16 of the reference's power (−152.3 dB), held within 1e-15; the page
           route's two; and filters in the random graphs of the rest oracle and the lifetime walk.
         - *proved by* 68 mutations: 66 caught and two equivalent. Five cases were added and one changed for seven at
           first missed, with nine mutations more to prove them, and one line no case could notice was taken out.
         - *its costs:* a context 64 B a node row more natively and 48 on wasm32, 2,930,092 B at the loop's options and
           2,859,592 on wasm32. The engine's render carries the filter whatever a program makes: the loop's web code
           5,895 B more on its page build, 5,926 without WAV and 2,879 isolated, of which the filter's render is 1,736
           and the program side's draw 81; sfx's 6,152 and 3,252. The gate green in 39 min.
       - **The times measured at last,** at a load of about 1.6, this Mac's floor at rest (its moving
         wallpaper's decoder and podman's idle machine), nothing else of the package's running: the loop's render's
         medians 0.411 ms of one core a second of audio natively, 0.617 on wasm and 2.390 at `-Oz`, where its last record,
         at 5.4 to 7.5, read 0.592, 0.73 and 3.109; sfx's 1.027, 1.440 and 5.218, where its first, at about 3, read
         2.994, 3.197 and 6.307. The gap is the load and the changes since, which each record's reason lists; what each took
         of it was not measured.
       - **CI on `6f95ad0`** (run 51693961535): Linux red on sfx's instruction record alone, 285 a second over it
         (0.00085 %), the loop's 375 under, Windows green, macOS's job never given a runner.
         Counted in the container on aarch64 (`.scratch/ci6f9/`), `6f95ad0` is 244,037 a pass of sfx's scene more than
         `9592a4c`, all where clang compiled the code otherwise: kama's access check out of line again in the engine's
         unchanged `Samples.writeRuns`, 2,250 calls a pass, as before `918e297`; `Engine.render`, its match on a node's
         kind gaining the filter's arm; and five of the context's functions a quantum, 4 to 7 more each; none of a play
         or a make. Both records written from CI's counts with that reason, beside the times.
       - **CI on `8d1c9d9`** (run 51699718305) green on all three jobs, macOS's given a runner at last, so the stereo
         panner and the filter ran there on GitHub's hosted runners for the first time, and both instruction counts
         held their records on Linux.
       - **Decision 129, step 5c's design:** the owner's five choices, asked with Godot's `audio_server.cpp` and
         Tone.js's `Channel.ts` read at source, FMOD's pages refusing the fetch: a bus's effects before its level,
         behind an input every bus is made with (of which the owner first asked "what is the production answer and
         what do others do?"); named by node in Godot's word; no count of the chain's own; and a bus's drop cutting
         its effects, the chain holding the backlog's room for that cut.
       - **Decision 129 amended twice in the build** (run on into 2026-12-25):
         - the chain is the lower tier's public `audio::EffectChain`. Built as first recorded, it reached into the lower
           tier's internals. The owner took a public chain over an internal one, with decision 2 amended, and the name
           `EffectChain`;
         - a voice stopped, stolen or gone virtual holds its bus on its voice node until an update reads that node's
           end. The pool's `droppedBusComesBack` found a fade through a dropped bus cut mid-fade. Asked "is option 1 the
           production answer?", I answered with FMOD Studio's bus held while an instance routes into it and Godot's
           fallback to Master; the owner said "yes, record option 1 and build it".
       - **Step 5c built, test-first: a bus's effects** (`be1534d`; SPEC.md § `audio::EffectChain`, § Buses):
         - every bus is its input into its level;
         - the chain holds N + 1 commands back for N effects and cuts its whole path at its drop;
         - each effect's place is drawn from the context's memory;
         - a fading voice's node holds its bus;
         - a bus is one counted handle to its state.
         - *held by* 15 `effects` cases and a `pool` case. 12 of the first 13 were red against a stub whose add and
           removal answered `Ok` and whose drop cut nothing; keepsItsState was green against it, since it compares two
           mixer renders, and is proved by mutation, an engine resetting a node's state at a new connection. The two
           fade cases were red before the hold. Every pinned count of rows, connections and commands moved for the
           bus's input: 906 cases natively in debug, none failed.
         - *proved by* 66 mutations, 65 caught and one shown equivalent (SPEC.md § Proved by mutation, A bus's
           effects). A seat at rest keeping a bus given was missed at first, and the `pool` case of a start the graph
           refuses was written for it: the room left for 0 commands, then 1, until the start is taken, a bus made again
           each time, red with the mutation at room for 2.
         - *found in the build:* `throughEachParent`, silent at first, had a backlog of 64 with no room for the
           voice's start at the first update, so the start was refused and the voice freed unheard. Each render now
           checks its voice started at frame 0.
         - *its costs:* a context 8 bytes more natively. sfx's mixer and scene 23,264 bytes less natively and 13,872
           less on wasm32: a whole bus handle held by each seat would have cost 13,440 and 7,680. The loop's web code
           98 bytes more on its page build, 200 without WAV and 345 isolated, the context's send checking the room the
           chains hold back at each of its 33 sites, measured by taking it out. sfx's 3,361 and 3,462, of which every
           bus's chain is 1,706 and the steps' two effects 1,655. sfx's golden recorded again.
         - *the gate* green on this Mac: 906 cases natively in debug and release, 885 on wasm, debug and release, every
           golden matched on all four legs, and the real-output and browser legs passed.
       - **CI on `be1534d`** (run 51762237724): Windows and macOS green, Linux red on sfx's instruction record alone,
         42,941,888 a second of audio, 9,407,873 over it (28.05 %), the loop's holding. Counted in the container on
         aarch64 (`.scratch/ci5c/`), two passes of the scene: 151,193,760 at `3f9f236`; 178,750,481 at `be1534d` with
         `3f9f236`'s scene, every bus's input alone, of which `applyGain` 14.2 million more and `mixInto` 12.5 million,
         each input multiplying its block by 1, then added into its level; 195,922,037 at `be1534d`, the steps' two
         effects 3.9 million in the stereo panner, 5.8 million in the filter and 6.2 million in `mixInto`. The input
         was 18 % of a pass for no change to a sample.
       - **A gain held at 1 skips its multiply, test-first** (`90e9b1d`): `Engine.applyGain` returns
         at once for a gain held at exactly 1 through the quantum, the bits its multiply would write, so every bus's
         input, and a level or a voice at 1, cost none. Two passes 26,523,157 fewer at `be1534d` with the old scene,
         `applyGain` 26,645,787 fewer, so the input now costs 1,033,564 over `3f9f236` (0.7 %), and 169,348,364 with the
         effects, 18,154,604 (12.0 %) over `3f9f236`, theirs. A `param` case holds a constant of 1.5 through a gain at
         0, either side of 1 and at 1, to the bit: 907 cases natively in debug. *Proved by* 4 mutations, all caught
         (SPEC.md § Proved by mutation, A gain held at 1); the first run caught 2, a skip near 1 and one at 0 missed,
         which the case was written for. The web code 168 B more on the loop's page build, 70 without WAV and
         78 isolated, the check inlined at the gain's and the voice's calls; sfx's 142 less and 48 more.
       - **Decision 130, step 5d's kernel** (`c3a51c1`): `DynamicsCompressorNode` runs WebKit's kernel as Chromium has
         it, the owner taking "WebKit's kernel (Recommended)". RESEARCH.md § 24.7 holds the probe
         (`.scratch/aud30-step5d/`): Chromium's `dynamics_compressor.cc` ported to C held Chrome 157's own samples to
         −146 dB and their timing to 0.01 ms; the textbook design, measured beside it, was on its curve exactly at
         about half the cost but 16 dB from either browser's node.
       - **Decision 131, the rest of step 5d's layout:** the owner's three choices, each asked first ("is option 1
         the production answer?"; "is this ONLY when runing on web in chrome? is that the production answer? is it
         cross platform?"; "what is the production answer? what do others do?"), answered with Godot's and JUCE's
         sources read and the port measured again (RESEARCH.md § 24.8). A compressor with silent input is rendered until
         its whole state rests, 5 to 8 s. It runs in the kernel's own float on musl's libm, the same on every leg, which
         departs from decision 118 for this kernel. It takes every channel of its input up to the most a node carries,
         one gain for all, past Web Audio's cap of two.
       - **CI on `d07dafd`** (run 51822498551), its code `90e9b1d`'s: Linux red on the two instruction records alone,
         sfx's 37,548,363 a second of audio, 11.97 % over it, the steps' two effects, and the loop's 1,500 over, `90e9b1d`'s
         test of a gain held at 1, 4 instructions a quantum; Windows green; macOS's job never given a runner. Both
         recorded from CI's counts (`262aaba`). CI on `262aaba` (run 51831087184): Linux and Windows green, the records
         holding.
       - **Step 5d built, test-first: `DynamicsCompressorNode`** (`3ec0dba`; SPEC.md § `audio::DynamicsCompressorNode`,
         § The compressor's render), on decisions 130 and 131:
         - WebKit's kernel as Chromium has it, in float on musl's libm, so one kernel on every leg;
         - its six k-rate parameters, `makeupGain` the draft's and automatic by default, `reduction` Chromium's meter, set
           by the render;
         - every channel of its input up to the most a node carries, the loudest detecting for all;
         - its state, 2,496 B in stereo at 48 kHz, drawn at its make as a filter's is, and its tail until a quantum of
           silence leaves its whole state as it found it, then passed until it is fed or a parameter changes;
         - a parameter its node sets refuses every change (`AudioParam`'s lock, 13 calls), and the package's first
           `THIRD-PARTY-NOTICES.md`, WebKit's notice.
         - *held by* 20 `compressor` cases, each render held bit for bit to a C port of Chromium's kernel compiled
           beside the tests (`tests/csrc/compressor_ref.c`), the anchor to Chrome 157's own first 4,800 frames; 11 of the
           17 first written red against a stub whose render left its input as it was; the `compressor` golden, one hash
           on every leg; the page route's two, its render at 44.1 kHz; and compressors in the rest oracle's graphs.
         - *proved by* 92 mutations, 89 caught and three shown equivalent (SPEC.md § Proved by mutation, The
           compressor). The first 91 caught 84. Three cases were added and one changed for four of the seven missed:
           a delay line heard out where the state rests already; the detector held at 1, which matters at a ratio of 1,
           where the curve's rounding attenuates past 1 at about half the levels over the threshold and asin would take
           the detector past 1; the knee's exponential in float64, Chromium's, where musl's `expf` differs at about one
           argument in 11,500 and moves the automatic makeup at 218 of 162,405 settings; and a compressor muted with
           its lines empty, its state still settling. The page route's render was moved to 44.1 kHz for a far side
           rendering at 48 kHz, the 92nd. The runner stops at a mutant's first failure, so that case was seen red in a
           run of every case (`MUTATE_FULL=1`).
         - *found in the build:* KAUD-29: a literal past `int32`'s range beside a `uint32` operand is multiplied in
           `int64` and traps, so the tests' noise hash keeps its three multipliers in `uint32` locals. Reproduced on
           0.9.1136, 0.9.1232 and 0.9.1337.
         - *its costs:* a context 8 B more natively and on wasm32, the count of the compressors whose kernel ran, which
           the tests read. The engine's render carries the compressor whatever a program makes: the loop's web code
           8,059 B more on its page build, 8,178 without WAV and 3,799 isolated, of which the render is 7,739 and 3,816,
           about 3.8 KB in each copy of the engine, measured by taking it out; sfx's 8,524 and 4,127. FEATURES'
           Compressor row stays planned until an example uses it.
         - *the gate* green on this Mac in 41 min: 932 cases natively in debug and release, 911 on wasm, debug and
           release, every golden matched on all four legs, and the real-output and browser legs passed. sfx's times
           warned over their record, 1.256 ms of one core a second of audio natively and 1.707 on wasm at a load of 2.4
           to 5.5, owed since step 5c's effects.
       - **CI on `3ec0dba`** (run 51844732757): Linux red on the two instruction records alone, the loop's 375 a second
         of audio over it (0.0024 %) and sfx's 13,134 (0.03 %): the compressors' count reset at each quantum's start, the
         walk of the tails still ringing and the dispatch's new arm, none of them a compressor's work; Windows and macOS
         green. The loop's recorded from that count in `3ce89eb`, sfx's folded into its record from `3ce89eb`'s.
       - **sfx's master compressor** (`3ce89eb`), the owner's "On the master (Recommended)", asked with its cost
         measured: the whole mix heard through WebKit's kernel at Web Audio's defaults before the destination. sfx's
         golden recorded again, one hash on every leg; its web code 503 B more on its page build and 775 isolated; its
         mixer 2,600 B more natively and 2,552 on wasm32, the compressor's state and its hold. FEATURES' Compressor row
         partial, held by sfx's budget.
       - **CI on `3ce89eb`** (run 51856529531): Windows and macOS green, Linux red on sfx's instruction record alone,
         58,124,568 a second of audio, 20,576,205 over it (54.80 %), 13,134 of them `3ec0dba`'s and the rest the master's
         compressor; recorded from that count in `d430ab8`. CI on `d430ab8` (run 51868310161) green on Linux, the record
         holding.
       - **Decision 132, step 5e's design** (`45cf600`, `7553e30`): the owner's five choices, asked once the peers'
         meters were read (RESEARCH.md § 24.9: FMOD's DSP metering, Wwise's bus callback and Meter effect, Godot's bus
         peak at source, Unity's `GetOutputData`, Unreal's submix envelope and Synesthesia meter, Web Audio's
         `AnalyserNode`). The first, the ballistics' side, was asked again once its problem was explained ("I will take
         your rec"): a read once a frame sees one quantum of six, so the peak rises at once and falls at a release on
         the audio side, as Wwise's Meter and Unreal's do. A node that passes its input through, a bus taking one after
         its level when its options ask; a peak and an RMS a channel and the loudest; IEC 60268-18's release of 20 dB
         in 1.7 s and the VU meter's 0.3 s to 99 %; `audio::MeterNode`, which a metered bus hands out.
       - **Step 5e built, test-first: a meter, and a bus's** (SPEC.md § `audio::MeterNode`, § Buses):
         - `MeterNode` and `MeterOptions`, its ballistics a quantum at a time on the audio side, its readings linear
           and crossing as values the render sets, its state 120 B in stereo drawn at its make, its readings past its
           row's two from the pool, its four times attributes;
         - `BusOptions.meter` puts one after a bus's level and `Bus.meter()` hands it out; `MixerOptions.master` is
           the master's `BusOptions`, its level from its first frame, its smoothing time and its meter.
         - *held by* 21 `meter` cases, each run held bit for bit at every quantum to a float64 reference of the
           decision's formulas and to the standards' own figures; 14 of the 17 first written red against a stub whose
           render metered nothing and whose make sent none of its times; the `meter` golden, one hash on every leg; five
           `bus meter` cases, the bus's and the master's meter read as one wired by hand; the page route's two; and
           meters in the rest oracle's random graphs.
         - *found in the build:* `setByRender` compared a reading with the parameter's last snapshot, which after a
           make still holds what the row or the pool chunk last reported for another node, or, where no quantum has yet
           ended a parameter there, whatever the context's memory held, since `Slots` leaves its elements unwritten. A
           node whose first reading matched it read its kind's value instead. `setWhileMetering` was red with it; it
           compares with the value held now, which the quantum's end reports. `firstQuantumRead` was written for it,
           a second meter made where a first was freed, but a whole mutation run showed it green with the bug, the
           second's `channels` on a chunk that had held another reading; it now makes a meter in a context whose memory
           reads 2.0 everywhere until written, which the bug turns red whatever order the pool hands chunks out in.
         - *found, harmless:* the end of a parameter's first quantum also reads its unwritten snapshot (`automate`'s
           `was`), but only to touch its owner, whose make enlisted it in that quantum already, so the touch does
           nothing either way.
         - *proved by* 81 mutations, 79 caught and two shown equivalent (SPEC.md § Proved by mutation, The meter). The
           first run caught 71. Two cases were added and four extended for the eight others: a meter at 44.1 kHz,
           whose ballistics, hold and quantum were each taken at 48 kHz unseen; a steady reading that sets nothing, the
           work following what changed; a muted meter metering afresh once its cycle opens; a hold kept from the last
           quantum a level held at the peak reached it; a quantum 97 dB quieter after a loud one, where an average
           moved the whole way differs from the quantum's own by an ulp; and a release of 0, whose peak rests before
           its RMS.
         - *its costs:* a context 8 B more natively and on wasm32, the count of the meters whose ballistics ran, which
           the tests read; a bus's state 64 B more natively and 40 on wasm32, sfx's mixer 192 and 120 more. The engine's
           render carries the meter whatever a program makes: the loop's web code 2,441 B more after brotli on its page
           build, 2,393 without WAV and 1,495 isolated; sfx's 3,364 and 1,955, the program side's meter a bus may ask
           for among it. FEATURES' Meters row stays planned until an example uses one.
         - *the gate* green on this Mac in 44 min: 961 cases natively in debug and release, 940 on wasm, debug and
           release, every golden matched on all four legs, and the real-output and browser legs passed. sfx's times
           warned over their record, 2.189 ms of one core a second of audio natively and 2.703 on wasm at a load of 4
           to 5.4, owed since step 5c's effects, and its master compressor since.
       - **sfx's use of the meter asked** with its cost measured in the Linux container (`.scratch/ci5e/`): one on
         its master, two passes of the scene 6.8 % more instructions. My first recommendation, the master checked by
         sfx's harness, was a test's use; the owner asked "is that the productin answer? is that what the peers do?
         FMOD and Unity?", and took "In step 6 (Recommended)", a bus's level driving a game parameter (decision 132).
       - **Found, not a gap:** the `pow` inference trouble met in the build did not reproduce on 0.9.1136 in any shape
         tried (a literal beside a typed local or an expression), so nothing went to KAMA_GAPS.md.
       - Every tree clean and pushed: this one at `677f23e` and the brief after it, and kyoten at `56f9dbc`; this one's
         untracked `kama.lock` of 2026-12-15 left as it was.
       - **CI on `677f23e`** (run 51886338201): Windows green; macOS given no hosted runner in 72 min ("Due to
         capacity constraints"), so cancelled; Linux red on sfx's instruction record alone, 58,124,702 a second, 134
         over (0.00023 %), the loop's held exactly. 134 a second is a third of an instruction a quantum, so no work a
         quantum: counted by function in kama-dev's Linux container, `677f23e`'s scene is 44,681 instructions a
         two-pass *fewer* than `d430ab8`'s, spread over the render's recursive body, the biquad's and the buffer's, and
         three functions each moved by one a quantum, the code clang lays out otherwise, its sign opposite on the two
         toolchains (`.scratch/ci5e/`). Recorded from CI's count with that reason (`10ee2dc`), its Linux job green on
         run 51902107346.
       - **Step 6, the mix, laid out** (decision 133, RESEARCH.md § 24.10): FMOD's, Unreal's, Unity's and Godot's
         sends, ducking and parameters read as a shipped game runs them, by four agents, their pages in
         `.scratch/aud30-mix/peers/` and their reports in `.scratch/aud30-mix/reports.md`. audiokinetic.com refused
         every new page: a first brief that set a browser's user agent to pass that refusal was itself refused by the
         session's permission check, and was not done another way; Wwise's facts are those of the pages saved for
         § 24.9, its auto-ducking and built-in parameters unread, which the owner may save from a browser. What the
         package has to build on is in `.scratch/aud30-mix/ours.md`: a bus's chain wires its last effect straight into
         its level, a node has one input, and the graph mutes a cycle rather than refusing it. The owner took the four
         recommendations: a send anywhere in a bus's chain, a key input on the compressor, a snapshot for a duck on an
         event, and a local parameter an emitter's or a voice's.
       - **CI on `10ee2dc`** (run 51902107346) green on all three jobs, so step 6's layout went to ROADMAP_DETAIL.md
         with decision 133's names for 6a (`e906cca`).
       - **6a's names asked at its start** (decision 133, "Post-fader (Recommended)"): `Bus.addSend`, `insertSend`,
         `removeSend` and `sendCount`, an `audio::sound::Send`, post-fader by default; and the lower tier's
         `EffectChain` taps, which a send in a bus's chain is.
       - **Decision 103 amended at the owner's word** ("Sum of the paths (Recommended)"): built, the pre-fader send's
         case was red, a voice on a bus at 0 heard only through its send weighed 0 by the dry path, never made real
         and never heard. FMOD's Core counts sends and returns in a channel's audibility and its effects report a gain
         "for parallel signal paths"; Unity and Unreal document a product of gain stages, and Wwise's pages refused
         the fetch (`.scratch/aud30-mix/peers/<peer>/audibility-*.txt`, saved by an agent with curl's own user agent).
         A bus's weight is the sum of every path from it to the destination, worked once a change of its mixer's mix.
         An earlier session's `scripts/unreal/fetch.sh` sent a browser's user agent; it no longer does, and that
         folder's SOURCES.md says so.
       - **Step 6a built, test-first: a bus's sends and the lower tier's taps** (SPEC.md § `audio::EffectChain`,
         § Sends).
         - *held by* 22 `sends` cases: nine of the taps, ten of a bus's sends and three of the weighing, each render to
           the bit against the same nodes wired by hand, each refusal's boundary exact. 20 were red first, against a
           stub or against the weighing by the dry path alone; two were written for mutations.
         - *99 mutations, all caught* (SPEC.md § Proved by mutation): the first 90 missed 13, two cases added and two
           extended for them. One more showed a check no test could hold, that a bus holds the send it is asked to
           remove, which the graph and the chain answer already, so it was taken out.
         - *sfx makes no send until 6f,* so its golden is unchanged; its mixer 416 B more natively and 248 on wasm32,
           136 and 80 a bus. Its web code 1,796 B more on its page build and 1,972 isolated; the loop's 166 and 102
           more and 55 less without WAV, `AudioError`'s messages naming the sends. FEATURES' Sends and returns row
           stays planned until sfx uses one.
         - *the gate* green on this Mac in 24 min, run in three parts at once, each in a copy of the tree, their steps
           and verdicts checked together against the last whole gate's (`.scratch/gate-parts/`): 983 cases natively in
           debug and release, 962 on wasm, debug and release, every golden matched on all four legs, and the real-output
           and browser legs passed. The times are still owed.
       - **6b's two questions asked at its start** (2026-12-27, decision 133): how a bus feeds another's compressor, "A
         send into the compressor (Recommended)", and what turns a compressor's key on, "Its key, chosen when made
         (Recommended)" (`2934fc6`).
       - **Step 6b's first half built, test-first: a node's input past its first, and a compressor's key** (SPEC.md §§
         `connectAt`, `audio::DynamicsCompressorNode`): `AudioNode.connectAt` and `disconnectAt` on every node, a
         connection carrying its destination's input in the 16 bytes it had, and `DynamicsCompressorOptions.key`.
         - *held by* 21 `key` cases, each render to the bit against the C reference, WebKit's kernel hearing the key, and
           the `compressor-key` golden, the same on all four legs; and one case each of the compressor's, the
           connections' and the page route's. The rest oracle's random compressors have a key half the time.
         - *96 mutations, all caught* (SPEC.md § Proved by mutation): the first 98 missed three; one case extended, and a
           branch taken out that two of them showed changed nothing.
         - *WebKit's start is not a keyed one's:* its detector at 0 dips a node's first quarter second by up to 14 dB,
           and a key with nothing in it must lower nothing, so a keyed compressor starts settled.
         - *the render is about 23 % fewer instructions* a second of audio, the loop's 10,960,939 to 8,408,689 and sfx's
           48,400,310 to 37,143,570 in kama-dev's Linux container (aarch64, `.scratch/ci6b/`): the mix read its blocks
           through `this` at every sample, which clang could not vectorize, and reads plain pointers now, one mix for an
           input and a key. No golden moved. It costs 1.2 to 1.5 KB of the engine's web code after brotli. The gain's, the
           buffer's and the panners' loops read theirs the old way still: AUD-55, new. CI counted it on x86-64: 21 % off
           the loop's and 25 % off sfx's.
         - *the gate green on the Mac* in four parts at once, 27 minutes: every step and every one of the 1,458 lines of
           step 5e's, 48 new; no memory record moved; the times over their records at a load of 23 to 25, the gate's
           own, so owed still.
       - **Step 6b's second half built, test-first: a bus keys another's compressor** (SPEC.md § Keys): `Bus.addKey`.
         - *held by* eleven `bus key` cases, each seen red against a stub, each render to the bit to the same nodes
           wired by hand.
         - *45 mutations, all caught* (SPEC.md § Proved by mutation), a forty-sixth equivalent.
         - *the gate green on the Mac* in four parts at once, 33 minutes: every line of step 5e's, 58 new, 1,019 cases
           natively and 998 on wasm. CI on the first half's `af5daf2`: Windows green, macOS "not acquired by Runner",
           GitHub's capacity again.
         - *two choices of its building, confirmed by the owner the same day:* a voice weighed by what its keys lower,
           and a keyed effect kept in its chain (decisions 103 and 133).
       - **AUD-55 built and retired: a buffer's, the gain's and the panners' loops read plain pointers, a buffer's
         frames in runs** (SPEC.md § `audio::AudioBufferSourceNode`).
         - *the loop's render is 85 % fewer instructions a second of audio,* 8,408,689 to 1,224,896, and sfx's 33 %,
           37,145,000 to 24,704,372, counted in the container (aarch64, `.scratch/aud55/`). What is left of sfx's is
           most of all its compressor's kernel, 36 %, and the range reduction under the panners' `cos` and `sin`, 18 %.
         - *proved the same to the bit:* every golden, and four hundred playbacks at random against Web Audio's worked
           one frame at a time, which held on the engine before it too. 42 mutations, all caught (SPEC.md § Proved by
           mutation): two were not until the cases were sharpened, and one of those showed no case held a gain other
           than 1 over a second channel.
         - *a bug found reading it, fixed first in a commit of its own:* a source going backwards from its start,
           started between frames under a pause and turned forwards before its resume, read the sample before its
           buffer.
         - *its gate on this Mac,* in four parts at once, 40 min on a machine loaded to 43 by kama's own sessions: 1,022
           cases natively and 1,001 on wasm, debug and release, every golden matched on every leg. Its two debug Firefox
           runs with `main` in a worker reached their 300 s before printing a line: that bound covers the build too,
           148 s of it at a load of 15. Run again alone, both passed, 16 and 5 cases.
       - **6c's question asked at its start** (2026-12-27, decision 133): a snapshot's starts are counted, and `stopAll`
         is the force (`1764bb5`). The two choices of 6b's building were confirmed with it.
       - **Step 6c built, test-first: snapshots, and the duck on an event** (SPEC.md § Snapshots):
         `audio::sound::Snapshot`, level changes in dB on buses and sends, faded in and out together, turned on by the
         program's starts or by a bus's voices.
         - *a fade is sent whole:* a gain has a second parameter for the change, after the level the program sets, and
           the graph a ramp that follows the last of a parameter's calls, so a way of several corners meets at each
           wherever its first lands, and runs though the program stalls.
         - *held by* thirty-two `snapshot` cases, the first twelve red against a stub, each render within 2 parts in a
           million of its lines summed apart in float64, forty scenes at random among them; three `landing` cases; and
           the `snapshots` golden.
         - *90 mutations, all caught* (SPEC.md § Proved by mutation): 17 of the first 93 were missed. Fourteen have a
           case or a scene of their own now, and three showed code nothing needed, a guard and a mark, taken out.
         - *a bug its mutations led to, fixed:* a snapshot dropped while at rest was never looked at again, so its memory
           stayed with the mixer until another faded.
         - *its costs:* sfx's web code 5,036 B more on its page build and 5,341 isolated, though it makes no snapshot
           until 6f, since a mixer's update turns whatever it has; the loop's 468 and 394; sfx's mixer 168 B more
           natively and 96 on wasm32.
         - *its gate on this Mac,* in four parts at once, 40 min on a machine kama's own sessions kept loaded: 1,058
           cases natively and 1,037 on wasm, debug and release, every golden matched on every leg. Two of its debug
           Firefox runs reached their 300 s, which covers their build too; run again alone, both passed, 16 and 5 cases,
           in 262 and 223 s. The times read over their records at a load of 11 to 29, and were recorded that evening.
       - **The times recorded,** at a load of about 3.4: the loop's render 0.063 ms of one core a second of audio
         natively, 0.150 on wasm and 0.320 at `-Oz`, where 2026-12-24's record read 0.411, 0.617 and 2.390, AUD-55's.
         sfx's 1.247, 1.520 and 3.673, where it read 1.027, 1.440 and 5.218. Its native raise was traced by building ten
         commits and timing them in turn (`.scratch/times6c/`): 0.13 of it is this Mac's own that evening, and the rest
         what is left of the effects' inputs and the master's compressor, 2.233 at `3ce89eb`, once the mix on plain
         pointers (`af5daf2`) and AUD-55 took theirs off.
       - **CI:** `af5daf2` (run 52144415844) and `304aac1` (run 52150720835) green on Linux and Windows; the macOS job
         got no runner from GitHub either time, so this Mac's gates stand for that leg. `cc3aa2f` (run 52158917870)
         green on all three, and so is 6c's `54b8359` (run 52183364571), whose Linux counts are the records now:
         1,535,076 instructions a second of audio for the loop, 87 % under what was recorded, and 24,925,217 for sfx, 43
         % under, AUD-55's all but 21,750 more and 57,311 fewer, which are 6c's, counted by function in the container
         (`.scratch/aud30-6c-count/`).
       - **The gate had forgotten failures, found and fixed** (`7f98004`): its check of the instruction counter's
         crafted cases, there since `c9d43cb` (2026-12-19), set the gate's count of failures back to 0, so a FAIL in a
         step before it, the native and node test legs among them, still ended "all passed". A crafted case of the
         gate's own, seen red, holds it now. The newest green runs' annotations were read again for what it may have let
         through: nothing but the Windows runner's players refused with no output, which is expected there.
       - **CI's Linux red on `0d3a1f2`** (run 52196454307), Windows and macOS green: sfx's render 2,625 instructions a
         second over its record on the same code. The length of the process's environment moves its stack, and at one
         alignment in several glibc's `memset` takes one more turn of 7 instructions, once a quantum, reproduced in an
         x86-64 container. The gate counts in an environment of its own now (`7f98004`), and that commit's Linux job is
         green on the records as they stand (run 52209651641); its macOS job got no runner from GitHub.
       - **The tests' allocator fills a block at once** (`26fc4d4`): the native suite's running in debug is 36 s where
         it was about 400, a byte at a time through `UnsafePtr` before.
       - **A case that failed on a busy machine** (`0ee5588`): the two threads' case needs the program's side to read
         twice while the device's thread renders, and that thread now waits halfway for the first. Its Linux and
         Windows jobs are green (run 52214903835); macOS got no runner.
       - **Step 6d1 built, test-first: game parameters, and a bus's and a send's level by them** (SPEC.md § Game
         parameters): `audio::sound::GameParameter`, `Bus.setGainCurve` and `Send.setLevelCurve`.
         - *held by* twenty-one `game-params` cases, twenty red against a stub, each render within 3 parts in a million
           of its curves worked apart in float64, forty scenes at random among them, and the `game-params` golden.
         - *106 mutations, all caught* (SPEC.md § Proved by mutation): seventeen were missed at first. Thirteen have a
           case, a count or a scene of their own now, and four showed code nothing needed, taken out.
         - *a snapshot's change on a bus or a send made since the last update* is heard from its first frame now, where
           it glided there: a parameter's needed the same.
         - *its costs:* sfx's web code 2,369 B more on its page build and 2,353 isolated, the loop's none; sfx's mixer
           216 B more natively and 136 on wasm32.
       - **Step 6d2 built, test-first: a sound's level and pitch by a game parameter, and an emitter's and a voice's own
         value of one** (SPEC.md § Game parameters): `Sound.setGainCurve` and `setPitchCurve`, and `setParameter`,
         `clearParameter` and `parameterValue` of `Emitter` and of `Mixer`, for a voice.
         - *held by* twenty-three `voice-params` cases, a scene and the `voice-params` golden, forty voices at random to
           the bit as wired by hand among them. 94 mutations, all caught; sixteen were missed at first, and one of those
           showed code nothing needed.
         - *a defect of step 3's found by reading and fixed:* a voice given the node of one that ended inside its fade
           in went on with that fade.
         - *the voices' own values are one list of the mixer's:* in each voice's row they took 64 B of every voice kept,
           with a value or without.
         - *its costs:* about 41 B of the mixer's memory for each voice it may keep, sfx's mixer 21,056 B more natively
           and 21,440 on wasm32; sfx's web code 1,965 B more on its page build and 2,290 isolated, the loop's none.
       - **A comparison to the bit that heard a quarter,** found by two of 6d3's faults getting through: `sameBits`, the
         bus effects' cases', compared the first 1,024 frames of any render, and 6d2's random voices run for 4,096. It
         compares all of both now and refuses two lengths. 6d2's voices matched to their end as they were.
       - **Step 6d3 built, test-first: an effect's parameter by a game parameter** (SPEC.md § Game parameters):
         `Mixer.setParamCurve(param:, parameter:, points:)`, for any `AudioParam` of the mixer's context.
         - *held by* eight `param-curves` cases, a scene and the `param-curves` golden, all red against a stub, forty
           scenes at random to the bit as sent by hand among them. 48 mutations, all caught, four missed at first.
         - *its costs:* 8 B of a context and 72 of a mixer, 40 on wasm32; sfx's web code 693 B more on its page build and
           542 isolated, the loop's 8 more isolated and 64 fewer on its page.
       - **6d1 to 6d3's gate on this Mac** (`2610cee`), in four parts at once, 22 min: every step and every one of the
         1,458 lines of step 5e's, 157 new, no debug Firefox run at its 300 s; the times over their records at a load of
         7 to 10, the gate's own.
       - **Step 6d4 built, test-first: whole numbers, labels and records** (SPEC.md §§ Game parameters, Sound records):
         `GameParameterOptions.discrete`; `GameParameterRecord`, whose `labels` name a parameter's values; and
         `SoundRecord.gainCurves` and `pitchCurves`, each by its parameter's name, its points at a number or a label.
         - *held by* nine `param-data` cases, eight red against a stub, forty scenes at random to the bit as put at each
           whole number by hand among them. 94 mutations, all caught at the first run.
         - *its costs:* sfx's web code 3,068 B more on its page build and 3,546 isolated, which reads its sounds from
           records, half of it std's reader and half the curves' making; the loop's none, and no memory unless used.
       - **6d4's gate on this Mac** (`53b80af`), in four parts at once, 28 min: every step and every one of the 1,458
         lines of step 5e's, 167 new; its one warning sfx's render time on the wasm leg, at a load of 11.
       - **CI's Linux red on `4fbbc6d`** (run 52226326204), Windows green: sfx's render 100,457 instructions a second
         over its record, 0.40 %, which 6d1 to 6d3 are; macOS green, in 96 minutes. Counted by line in the container
         (`.scratch/aud30-6d-count/`), each of its 375 updates asks the mixer whether a game parameter moved, each voice
         whether its sound has a curve and each voice node whether a glide is over, about 260 instructions in all.
         Meant, so it is the record now, and 6d4 counts 5 fewer.
       - **Step 6e1 built 2026-12-28, test-first: a voice's distance, direction and elevation** (SPEC.md § Game
         parameters): `GameParameterOptions.type`, each of them worked by the mixer for each voice and read by a sound's
         curves.
         - *held by* thirteen `builtin-params` cases, a scene and the `builtin-params` golden, all but one red against a
           stub, forty voices at random to the bit as by hand among them. 107 mutations, all caught, five missed at
           first.
         - *found on the way,* by the mutation of a clamp: a source straight above or below a tilted listener was panned
           to whichever side rounding left it, up to 76.7°, since the panner was built. Fixed apart (`4146d20`), red
           first.
         - *its costs:* 8 B an emitter and 16 a sound, 64 of sfx's mixer; sfx's web code 960 B more on its page build
           and 938 isolated, the loop's 96 and 180, two messages' words; and 17,000 instructions a second of sfx's audio
           on aarch64, 0.07 %, each update taking the listener's place once and asking each voice's sound whether it
           reads one. The fix's apart: sfx's web code 202 B more and 274 fewer, the loop's 50 and 91 more, and 783
           instructions.
       - **6e1's gate on this Mac** (`526010d`), in four parts at once, 29 min: every step and every one of the 1,458
         lines of step 5e's, 182 new, no debug Firefox run at its 300 s; two warnings, the loop's and sfx's times on the
         wasm leg, at a load of 9 to 25.
       - **The owner's two answers** (2026-12-28, "I will take your recs on both"): a stretch of a curve bends by an
         amount a point says, and the program sets a velocity (decision 133). Asked then whether sound bouncing off
         objects is a later item: it is AUD-20 (decision 20), the reverbs, their zones and occlusion as the program sets
         them AUD-30's steps 7 and 10.
       - **Step 6d5 built, test-first: a curve's bent stretches** (SPEC.md §§ Game parameters, Sound records):
         `CurvePoint.bend`, and a record's.
         - *held by* six `bent-curves` cases, a scene and the `bent-curves` golden, all but one red against a stub,
           forty voices at random to the bit as by hand among them. 36 mutations, all caught at the first run.
         - *its costs:* 4 B a point of a curve, no memory of sfx's or the loop's; sfx's web code 190 B more isolated and
           89 fewer on its page build, the loop's none.
       - **Step 6e2 built, test-first: a voice's speed** (SPEC.md §§ Game parameters, Emitters and the listener):
         `Emitter.setVelocity`, `Mixer.setListenerVelocity`, and `ParameterType`'s `Speed` and `SpeedAbsolute`.
         - *held by* five `speed-params` cases, a scene and the `speed-params` golden, all red against a stub, forty
           voices at random to the bit as by hand among them. 54 mutations, all caught, one missed at first.
         - *its costs:* 12 B an emitter and 12 a mixer, 32 of sfx's in all; sfx's web code 198 B more on its page build
           and 81 isolated, the loop's none; and 2,973 instructions a second of sfx's audio on aarch64, 0.01 %, where
           6d5 added none.
       - **CI on `0c804f5`** (run 52241324018): Windows green; Linux red on sfx's instructions alone, 20,404 a second
         over their record, 0.08 %, which 6d4, 6e1 and the azimuth's fix are, and the record now; and macOS never ran,
         GitHub having no runner to give it for 15 minutes.
       - **6d5's and 6e2's gate on this Mac** (`0683c33`), in four parts at once, 28 min: every step and every one of
         the 1,458 lines of step 5e's, 197 new; two warnings, sfx's times, its render 6.97 ms natively at a load of 13
         to 20 and 1.25 run alone after, under its record.
       - **CI on `3a3e0b8`** (run 52250106927): Windows and macOS green, macOS's first whole run on this week's work, in
         110 minutes; Linux red on sfx's instructions alone, 1,176 a second over their record, which is 6e2, and the
         record now (`9d1fd69`).
       - **A leak found by 6f and fixed apart, red first:** a mixer with a parameter set by `setParamCurve` was never
         freed, nor its context, since 6d3. The state its parts share held the list of those parameters, each with its
         curve, a curve holds its game parameter, and that holds the state. sfx, which renders its scene many times
         over, ran out of memory on wasm. The list is the `Mixer`'s own now, as its snapshots are. Two `mixer drop`
         cases hold a mixer to giving back all it drew, wired eleven ways, whichever goes first. 15 mutations, all
         caught.
       - **Step 6f built, and step 6 with it: sfx's uses of the mix** (2026-12-28, the owner: "yes, build all five into
         the sound-effects example"; SPEC.md § `examples/sfx`, decision 133's **sfx's uses**): the shots' bus keys a
         compressor on the steps', in place of the level the script set by hand; a quarter of the shots into a bus that
         squeezes them; the fight's snapshot; the shots' meter, read at each cue, closing the steps' lowpass; the
         walker's own surface, by its labels; and its own speed.
         - *held by* the harness's `usesHeard`: the scene rendered without each of the six is the scene to the bit up to
           the first cue that use changes, and quieter or louder after, as it is for, all six red on the scene without
           them. A live run keeps the shots' level each cue read, and its replay reads that. The golden recorded again,
           `288460cf…5d8a`, one hash on all four legs, its loudest sample 0.584. 70 mutations, all caught, 31 of them
           by the golden alone.
         - *its costs:* sfx's web code 16,000 B more on its page build, 256,764, and 17,327 isolated, 196,730; its
           mixer 11,774 B more natively and 9,718 on wasm32; and 60,796,052 instructions a second of its audio on
           aarch64 where 6e2 took 24,788,046, by function about 30 million of it the two compressors' and their libm
           calls, as the master's took at 5d. The loop's are unchanged.
         - FEATURES' Meters, Sends and returns, Ducking, Game parameters and Built-in parameters rows are built.
       - **6f's gate on this Mac,** the leak's fix in it, in four parts at once, 26 min: every step of step 5e's and
         none failed, two of its 1,458 lines not said, one reworded by 6f and one the loop's times, which warned at a
         load of 12; 206 new.
       - **The times owed, taken** at this Mac's floor, a load of about 1.8: sfx's render 2.79 ms of one core a second
         of audio natively, 3.22 on wasm and 6.49 at -Oz, where it was 1.25, 1.52 and 3.67 before step 6f; the loop's
         0.063, 0.149 and 0.315, unmoved.
       - **CI on `9d1fd69`** (run 52336723223): Linux and Windows green, sfx's record holding; macOS never ran, GitHub
         having no runner for it.
       - **CI on `70fcf62`** (run 52351159052): Windows green; Linux red on sfx's instructions alone, 58,805,848 a
         second where 6e2 took 25,047,254, which 6f's two compressors mostly are, and the record now; macOS still
         running when the record was pushed, which ended it.
       - **At the session of 2026-12-28, its second** (the owner: "lets start the next session. Also give me an update on
         how many sessions until kyoten has audio and what is blocking our unpublished packages from being published on
         our registry"; of what comes first, "Sound into kyoten (Recommended)", and of the compiler, "Work around it in
         audio (Recommended)"): **the package builds on kyoten's kama again,** the move to 0.9.1232 that KAUD-22 had held
         since 2026-12-14, and it opens KYR-15's kyoten half, claimed for this machine.
         - *KAUD-22 passed with a type of the package's own around each entry,* `RowBuffer` (`src/graph/graph.kama`) and
           `KeptVariation` (`src/sound/sound.kama`), a stopgap that goes once the pin is 0.9.1311 or later.
         - *What else 0.9.1156 to 0.9.1377 asked of the source:* `Sound.make` takes a `View<Variation>` in place of a
           `ConstView`, since a buffer that can write its samples is not copied out of a read-only view; the store's
           `Slots` read through a named accessor, `read(at:)`, where the holder is `const`, 98 sites, since a read-only
           `[]` beside the writable one is refused on 0.9.1232 and needed from 0.9.1283; and in the tests a node
           connected to itself through a second handle, `toItself`, one name no longer lent twice in a call.
         - *It builds on both,* 0.9.1232 and 0.9.1377: the native tests in debug on each, 1,157 cases, none failed, and
           the 16 goldens unchanged.
         - *KAUD-21 is fixed on the pin* (KR-528), so the examples' `FILES` groups and the gate's selects are gone, and
           `packsNone` is held to crafted instances, seen red with its refusal taken out. KAUD-31 filed; KAUD-28 fixed
           past the pin.
         - *Its costs:* the web code 1,604 B more on the loop's page build, 185,318, 1,684 with no WAV, 183,731, and
           1,198 isolated, 122,600; sfx's 2,477 more on its page build, 259,241, and 667 isolated, 197,397. Isolated, where
           the two causes were told apart, the port was 132 B of the loop's and 224 of sfx's and the compiler the rest. The
           memory is unmoved to the byte. On CI's Linux the loop's render takes 375 instructions a second more, 1,535,451,
           and sfx's 32,721 more, 58,838,569, 0.02 and 0.06 %.
         - *CI on `c052e4b`* (run 52395545000): Linux and Windows red on those records alone, macOS with no runner. The
           web sizes had been measured, and this Mac's gate started, before the long lines of three source files were
           rewrapped, so neither saw the tree as committed. The wasm is the same size uncompressed, 329,308 B isolated:
           only the line numbers its traps name moved, which compress up to 161 B apart. Undone in a clone, the rewrap gives
           the first record to the byte. **A record is measured on the tree as committed, after the last edit of a source
           file, a comment or a line break too.**
         - *What CI's Windows runner says each run,* and the gate skips, since it has no sound output: the examples' `play`
           is refused with the words for a wrong option. A program on such a machine cannot tell the two apart: AUD-56.
         - *Its times:* the old tree on 0.9.1136 and this one on 0.9.1232 and 0.9.1377, run in turns so each saw the same
           load, take the same: sfx's render 2.945, 2.950 and 2.958 ms of one core a second of audio natively, the medians
           of 15, the loop's 0.064, 0.065 and 0.063, and sfx's on wasm 3.37 and 3.36 (not measured on 0.9.1377). So what
           kama added past 0.9.1136 costs the render nothing, and the gate's two warnings on sfx's times were a load of 8:
           the records stay as they were.
         - *The whole gate on this Mac, on 0.9.1232,* in four parts, each in a copy of its own, none failed, and every step
           `tools/test.sh` declares said in one log or another. 6 mutations of the port, all caught. `kama check` of the
           four manifests on both compilers, none refused.
         - *The first publish readied, AUD-39* (the owner: "I published jolt as well as freetype on the registry project.
           so the audio package is what remains"). The notices read against the source: miniaudio's and WebKit's
           compressor are all the package holds of others' code. The publish rehearsed at `c052e4b` in throwaway clones,
           `./ops publish`'s own steps stopped before the upload, 250 files and 2,560,587 bytes, kama-registry's
           `check.py` passing; then `examples/loop`, taken out of the archive and naming `^0.1.0` on that registry, built
           natively and isolated on the web, debug and release, and for an ordinary page at release, and its player run
           natively and in both pinned browsers on both routes, none failed. The changelog's section is dated and the
           README and the SPEC no longer say "not published", before the upload, since an archive is never replaced.
           **Published on 2026-12-28 by the registry's session** (kama-registry `b41e5ed`), 0.1.0 from `66828e3`, tagged
           `v0.1.0`, its archive's SHA-256 beginning `71a3f001`, which a program's install from the registry then locked.
           By that session's report, `examples/loop` out of the live archive, naming `^0.1.0` on a store of its own, ran on
           0.9.1331: natively and on wasm under node, debug and release, to its golden, and its player in both pinned
           browsers on both routes. AUD-39 is retired.
       - **At the session of 2026-12-28, its third** (the owner: "lets start the next session"; the plan approved): what
         KYR-15's player asks of the package first, each general and each built here before kyoten uses it. **0.1.0 is
         `66828e3`,** and the manifest says 0.2.0 from the first of these on, so nothing after it is published as 0.1.0.
         - *AUD-56, no output has its own error,* `NoOutput` in `DeviceError` and in `AudioError`. The name is ours: Web
           Audio's specification names none, a failed acquiring of the output firing `error` at the context and a sink id
           that is not there answering false.
           - natively any failure of miniaudio's own open is one but `MA_OUT_OF_MEMORY`, since what the request could get
             wrong is refused before it. A machine with no output cannot be scripted from outside, so the seam takes the
             next open's answer from a test (`kama_audio_ma_answer_next_open`), and it was run for real in a Linux container
             twice: with no audio library the make answers it, and with ALSA and no card the open does. There ALSA lists one
             output, "default", so the gate's real-output leg says FAIL and not skip; no machine that runs the gate is so;
           - on a page the first form was wrong, and only a real refusal showed it: Firefox 160 with
             `media.cubeb.force_null_context` still makes a context, whose destination takes 0 channels, so it was answered
             as too many channels asked. RESEARCH.md § 20.3 had recorded the refusal and not its cause;
           - the examples' players say `skip` and no FAIL where the machine has no output, and the gate skips them only
             where they say so, where a player that failed at anything else on such a machine was skipped too.
         - *A decoded sound that crosses threads,* `decodeSamples`, `AudioSamples` and `AudioBuffer.fromSamples`: an engine's
           loader decodes on its own thread, and an `AudioBuffer` cannot leave it, its samples shared by a count that is
           not atomic. The samples are owned outright until the main thread makes the buffer over them, which copies
           nothing, so the store of a buffer is one of two, the slots a context draws or a program's array.
           - an argument built inside a `try new` leaks where there is no room (KAUD-32), found by the no-room cases and
             worked around with a local.
         - *`BusRecord`, a bus as data* as `SoundRecord` is a sound (decision 127), its parent by name through the program's
           `SoundAssets`, the last thing KYR-15's records ask of the package. A value out of range is refused before a name
           is asked for, as a sound's is.
         - *27 mutations of the three, all caught,* one only once a case was sharpened: a write's copy of a playing buffer
           that copied its first channel alone passed every case, each of whose buffers had one channel.
       - **At the session of 2026-12-29** (the owner: "lets start the next session"; the plan approved): what a kyoten
         game's web page asks of the package, KYR-15's web half.
         - *AUD-58, a missing worklet instance has its own error,* `NoWorkletInstance` in `DeviceError` and in
           `AudioError`, where a page-route open with no module was `NotSupported`, a wrong option's: an engine tells its
           developer what to build, not that their request was wrong. The name is ours. A request the device could not
           play is `NotSupported` first. The page case was red on both browsers' build before the open answered it, and
           `fromDevice`'s arm is held by the scripted refusals.
         - *The instance as a project of its own,* recorded in SPEC.md § The template: kyoten's tool writes one, so its games
           state nothing. All 18 page cases passed on such an instance in both pinned browsers in place of the tests' own.
           Adopting a target brings the package's C and not its kama, so the project imports one name of the package's, or
           the build succeeds at 1,819 B with no far side in it.
         - *AUD-59 is filed:* a page of the page route links the mixer that only its worklet instance runs. Found by what one
           sound adds to kyoten's hello cube, 174,636 B after brotli in the page and 62,631 for the instance.
       - **At the session of 2026-12-30** (the owner: "lets start the next session"; the plan approved, and two questions
         answered, decision 134): AUD-30's step 7 laid out in eight parts (`5292009`; ROADMAP_DETAIL.md § AUD-30, RESEARCH.md
         § 24.12), and three of them built, test-first.
         - *7a, a near sound's width* (`813dd26`; AUD-60, retired): `nearSpread` and `heightSpread`, on for a mixer's placed
           sounds. 11 cases; 67 mutations, all caught. AUD-60 was filed for nearness alone, which would have left the
           footstep it was filed for 16 dB to one side: height is what mends it.
         - *7b, the listening bench* (`ee115fb` and `3f9ad4c`; AUD-61, retired): `examples/bench`, and a sound's placing
           settings set as it plays. 69 mutations, all caught, four of them only once a case or the script was sharpened,
           and one line of the mixer that did nothing taken out.
         - *7c, a voice held at its `maxDistance`,* and a curve by distance (`9cc960e`). 5 cases; 30 mutations, all caught.
         - *The bench was heard by nobody that session.* What each default does was measured, and how it sounds the owner said
           that night (decision 136, below).
         - *kyoten takes 7a and 7b* (its `e5cc2fa`), and 7c with its next bump.
         - *kama's newest that day,* 0.9.1402: every KAUD entry's repro answers as KAMA_GAPS.md says. No bump.
       - **At the second session of 2026-12-30** (the owner: "lets start the next session"; the plan approved, and two questions
         answered, decision 135: the bench is heard after the session, and a far sound's highs are a setting a program opts
         into, on in kyoten): AUD-30's step 7, two more of its eight parts, each test-first.
         - *Where a voice keeps its settings,* measured before 7d (`d542de8`): the attributes of a panner and of a voice are the
           node's own block, and take nothing of the parameter pool, which is for what is automated.
         - *7d, cones* (`c6236d6`): Web Audio's three on `PannerNode`, `VoiceNode` and a sound, `Emitter.setOrientation`, a voice
           weighed by its cone, and FMOD's three built-in parameters by angle. 51 mutations, 47 caught and 4 the same program.
         - *7e, one low-pass a voice* (`f986988`): `airAbsorption`, `MixerOptions.unitsPerMetre` and `Emitter.setOcclusion`. 22
           cases; 68 mutations, 66 caught and 2 the same program. The filter first built, a Butterworth, took 19.7 dB of 16 kHz at
           30 m where the air takes 10.9, since the plan's figures were an analogue filter's: measured against the air, two equal
           poles are the closest of three, and a case holds that.
         - *The bench has both* (`f66f9d1`): a way to face and a wall for each source, the cone's three, the air, what a wall
           leaves, and a map that reaches 40 m or 200. Its script is 30 acts.
         - *The gate:* `tools/test.sh` on 0.9.1232, 6,089 checks passed and three failed, each a debug browser leg that
           ran out of time before its page loaded while kama's session loaded the machine; run again alone, their 18, 16
           and 16 cases passed. The tests are 1,234 cases natively and 1,212 on wasm.
         - *Filed:* AUD-62, a curve over a voice's cutoff, and AUD-63, the direct sound occluded alone.
       - **The same night, the owner's ear on the bench** (the owner: "open the listening bench", then "can you drive the
         tests and ask what you are wanting or expecting to hear?"): each test played by a script over the bench's own page
         (`.scratch/bench/drive.mjs`, `play-driven.sh`), one plain question beside it, the two compared never named until
         the answer. Two defaults changed by it (decision 136, which has every answer).
         - *What was wrong:* a sound 1 m off was hard to tell the side of, narrowed from 2 m in; and a far ear left silent
           was a pressure in it. The first remedy proposed, a `nearSpread` of 0.5 alone, would have made more of the second,
           which the test after it showed.
         - *`sideSpread`,* 0.1 for a sound, and `nearSpread` 0.5 where it was 2, built test-first, 10 cases red first, then
           heard again: the pressure gone, and the step easier to tell. 35 mutations of the package and six of the bench, 40
           caught and one the same program (SPEC.md § Proved by mutation, What a side keeps back).
         - *What it costs:* sfx's web code 385 B more on the page route and 194 isolated; the loop's 53 more, 128 less and 318 more
           by route; and 6,040 B more of sfx's memory, 1,280 in its 80 voice nodes' blocks, 640 for what each was last set to,
           4,096 in its 512 voices and 24 in its three sounds. Of the goldens sfx's alone changed, and with the old defaults
           written in its three sounds' records it renders the old one.
         - *The gate:* `tools/test.sh` on 0.9.1232, run as its two halves side by side in copies of the tree
           (`.scratch/sides/gate.py`), every one of its 84 steps in one of them: all passed but the bench's twelve, which
           held 31 of the script's holds where the gate still wrote 29. The number is moved, and the twelve passed run
           again. The tests are 1,235 cases natively and 1,213 on wasm.
         - *The rest was heard and stands:* the height's 1, a cone, the air at 1, and a wall at 0.3 and 800 Hz.
       - **At the session of 2026-12-31** (the owner: "lets start the next session"; the plan approved, and one question of the
         package's answered, decision 137: "Package off, kyoten on"): AUD-30's step 7f, Doppler, test-first.
         - *What was wrong:* a car passing at 30 m/s was at one pitch, coming and going, where air drops it three semitones.
         - *Built:* `dopplerFactor` on a sound and its record, 0 until asked for; each update aims a voice's pitch at where the two
           will be over the next two; and a context's `landing()`, by which the aim is not moved by a device's bursts. 16 cases, nine
           of the bend and seven of the landing.
         - *Beyond the plan:* `landing()`. The plan's model had each update heard as it is sent, and a device takes them in bursts,
           which cost most of what the aim had won. It adds `AudioDevice.nanosNow()` and a `PagePort`'s `newest`, so a program with
           a device of its own writes one or two more functions.
         - *Against the plan:* `playbackRate` and `detune` stay read once a quantum. Read at every sample, the bend was no smoother.
         - *82 mutations,* all caught, 21 of them only once a case was sharpened, and three lines that did nothing gone; 16 of the
           bench's, 14 caught (SPEC.md § Proved by mutation, How a pitch bends).
         - *The bench has it:* its slider, and **Fly past**, a source going by at a speed and a distance set. Its script is 38 acts.
         - *What it costs a sound that does not ask:* sfx's web code 3,746 B more on the page route and 3,910 isolated, and 24,600 B
           more of its mixer's memory, 48 in each of its 512 voices; the loop's 576 B more, 549 and 128 by route, and 8 of its
           context. sfx's golden is the same to the bit. Of instructions a second of
           audio, the loop's render executes 750 more, 2 a quantum, and sfx's 88,070, 0.15 %, counted by CI's Linux job.
         - *The gate:* `tools/test.sh` on 0.9.1232 in its three parts, every one of its 84 steps in one of them: all passed but the
           nine costs above, over their records then and recorded since. The tests are 1,252 cases natively and 1,229 on wasm.
         - *Two faults of the tests, found by CI's Mac job,* neither the package's. A page case of `landing()` turned a frame into
           seconds at 48,000 where the context ran at 44,100, as Firefox's fake output did here: it failed 12 runs of 12 on that
           output, and none of 12 once it read the context's own rate. And nine of the ten debug browser runs were ended at 300 s
           before their page opened: `kama run` compiles the program each time, C file by C file (kyoten's KY-102), 116 s here,
           3 to 4 s of it 7f's, and the bound counts it. Those runs have 900 s now (`BOUNDED_SECONDS`).
         - *kama's newest that day,* 0.9.1420: every KAUD entry's repro answers as KAMA_GAPS.md says, and `kama check` passes. No
           bump.
       - **At the session of 2027-01-01** (the owner: "lets start the next session"; the plan approved, and two questions
         answered: split screen's blend, decision 138, and CI's red run taken from the Windows box): kama 0.9.1523's cost found
         (AUD-66), then AUD-30's step 7g, test-first.
         - *CI was red from the move to kama 0.9.1523* (`c9b89c0`): five web builds 3.7 to 10.3 KB over their records, and the
           loop's instructions 2.4 %. Found function by function against the kama before it. Two things are kama's, filed: an
           element read through a `Shared`'s object is checked, and the check is compiled for speed (KAUD-33); and every
           argument of a call is bound to a temporary first (KAUD-34). One was the package's: the render's walk copied each
           node twice. It reads one once now, and sfx executes fewer instructions than before the move.
         - *CI's instruction count can be had here* (`.scratch/k1523/x86count.sh <loop|sfx> <copy>`, about 15 s): its clang
           and glibc in a container, its Valgrind in an emulated one. It gives CI's count less a constant, so a change is
           weighed on x86_64 and on arm64 (`incount.sh`) before it is pushed, and `x86fn.sh` says which function. A form of the
           walk that was 0.4 % quicker on arm64 cost x86_64 1 %, which the Mac alone could not have said.
         - *What was wrong with one listener* is decision 138's first lines. *Built:* `listenerCapacity`, `listenerAt(index:)` on
           a context and a mixer, a listener's `weight`, and an emitter's `listenerMask` and `headRelative`.
         - *Found by the cases on the way, and fixed:* a weight sent to 0 over a second took its voices virtual at once; and a
           voice on the head was a last bit off, its pitch aimed again as the listener turned.
         - *45 cases, and 99 mutations,* 95 caught and four that change only the work done; 17 were missed at first, and 14
           cases written for them (SPEC.md § Proved by mutation, Several listeners, and what is fixed to the head).
         - *The bench has a second listener* to drag and its weight. Its script is 41 acts, and nobody has heard it.
         - *What it costs a game of one listener:* 6.9 KB of the loop's web code on the page route and 3.6 isolated, 11.0 and
           7.3 of sfx's; 14.6 KB of a context's memory, and 7.5 of sfx's mixer's. Its instructions are 0.4 % fewer on x86_64. Both
           goldens are the same to the bit.
         - *Filed:* AUD-65, an output for each listener, which a headset for each player needs.
         - *The gate:* `tools/test.sh` on 0.9.1523 in its three parts, every one of its 84 steps in one of them: all passed. The
           tests are 1,297 cases natively and 1,274 on wasm.
       - **Next:**
         0. *The start:* CI's run on `4252515`, the listeners' (53219636993), is green on Linux and Windows; its macOS job, which takes two and a
            half hours, was still going at the readying, and this Mac's own gate passed whole. **With the next push that changes
            code,** the two instruction records are lowered to that run's: the loop's 1,537,331 and sfx's 58,589,004, one listener
            costing less than before there were several. Alone it would have ended that job.
         1. **Publishing,** once a kama release at 0.9.1523 or later is out (`kama`'s newest was 0.9.1392 on 2027-01-01) and at the
            owner's word: 0.2.0, with `@kama/window`, `@kama/image` and `@kama/jolt`, kyoten's `FIRST-SLICE.md` naming each commit.
         2. **The Mac goes to kyoten's native window next** (the owner, 2027-01-01): `@kama/window`'s WIN-12 and `@kama/gpu`'s GPU-11.
            What is left of this package's AUD-30 stands as it is meanwhile: step 7h, sfx's uses, which is asked, then step 8.
         3. *The owner's ear,* when they ask for it, and no other work waits on it (the owner, 2026-12-31: "I will do the listening
            session later"): nobody has heard the bend, nor two listeners. On the Mac, a headset picked as the output first
            (`system_profiler SPAudioDataType`), and nothing played before they say so. Driven for them: `.scratch/bench/play-driven.sh`, then
            `node .scratch/bench/drive.mjs <test>`, the first two each a *one* without the bend and a *two* with it, not named until the answer:
            - `car`, a hum going by at 30 m/s, 3 m off: which sounds like a car going past?
            - `run`, past a hum at 7 m/s, 1 m off: can they tell the two apart, and does either bother them?
            - `smooth`, the car again, bent: does its pitch slide, or step and wobble?
            By their own hand: `.scratch/bench/play.sh`, the Hum turned on, **How much it bends** at 0 and then 1, and **Fly past**. What they
            hear may change kyoten's `app.dopplerFactor`, 1, or what a pitch aims at (decision 137). For two listeners, the second
            one dragged to the Hum's other side and its weight moved from 0 to 1: is it still clear where the Hum is?
         4. *The gate's page builds:* the tests' three page programs built once a mode and served by `tools/route-page.mjs`, where
            `kama run` builds them ten times, 7 builds of 116 s in debug here and 7 of about 46 s in release; or `@kama/graphics`'
            way, whose gate gives each run its build's own seconds beside the bound (kyoten's KY-102, kama's KR-782, which would
            end the need for either).

       **At the session of 2026-12-23** (the owner: "lets start the next session", and a summary of what remains for
       audio in kyoten, with an estimate of sessions; asked step 4's three questions, the owner took the recommended
       answers and names):
       - **Step 0:** kyoten pulled to `2d2cbea` and kama-graphics to `08a0719`; kama-window, kama-gpu, kama-graphics and
         kama-jolt ahead of kyoten's `.siblings`, the Windows box's to record; this one's untracked `kama.lock` of
         2026-12-15 left as it was. CI on `e74cddd` (run 51290284170) green on all three jobs, the bed's first whole run
         on Windows and macOS. kama's `dev` on origin read from `03b4c4e4` to `3574855b` (KR-558 at 0.9.1276, KR-560 at
         0.9.1277, KR-559 and KR-561 briefed), and at the readying to `e1768c89` (0.9.1278, KR-559 and KR-561 at
         0.9.1279, KR-665 and KR-666 filed): KR-532 still open, so KAUD-22 stands and the package stays on 0.9.1136.
         The native tests in debug the baseline, 842 cases, none failed.
       - **The times not measured:** the load read 2.8 while planning and 2.0 to 3.3 through the session, kama's own
         session busy on the machine, and 18 at the mutations' peak; they stay owed.
       - **Decision 127** (`8268ce8`): the owner's three choices, a cooldown per sound from its last play taken, a
         sound's definition a record any std backend reads, and FMOD's names. RESEARCH.md § 24.5 read FMOD Studio's
         Cooldown, Unreal's `retrigger_time`, Godot and Unity at source, Wwise's site refusing again.
       - **Step 4a built, test-first: the cooldown** (`bbf749a`): `SoundOptions.cooldown`, a play inside it
         `AudioError::TooSoon` with nothing drawn or changed. 6 `cooldown` cases, 4 red against a stub; 13 mutations,
         all caught. sfx's bed played twice with the first step, its cooldown of 1 s refusing the second, red with a
         cooldown of 0, its golden unchanged. Each sound 24 B more of the mixer's memory; sfx's web code 564 B more on
         its page build and 47 isolated, the loop's 178, 157 and 26, the new error's message. The gate green in 37 min
         but the loop's three web-size records, raised with that reason.
       - **Step 4b built, test-first: sound definitions as data** (`918e297`): `SoundRecord` and `VariationRecord`, read
         and written through `@generate`, `Sound.fromRecord` through the program's `SoundAssets`, a name not resolved
         `AudioError::NotFound`. 7 `sound-data` cases, 6 red against a stub whose options were the defaults and whose
         `fromRecord` refused every record, and the seventh, the defaults' JSON, std's own code, proved by mutation.
         sfx's three sounds defined in its `assets/sounds.json`, its golden unchanged, red three ways when the file was
         changed (a cooldown of 0, a gain of 0.25, an unknown field); its player build ships the file. sfx's memory
         unchanged to the byte; its web code 11,836 B more on its page build and 11,929 isolated, std's JSON reader of
         its records; the loop's 126 B less, 90 and 46 more, the new error's message. sfx's worklet instance is the
         loop's in size and code but lies 12 B further on in its static data, 18 B after brotli, so SPEC's "to the byte"
         was rewritten. 23 mutations, all caught. The gate green in 40 min.
       - **CI on `bbf749a`** (run 51397953627): Windows green; Linux red on sfx's instruction record alone, 121
         instructions a second of audio over it (0.00036 %), the cooldown's comparison at each play, raised in
         `918e297` from that count; macOS cancelled by the next push.
       - Every tree clean and pushed: kama-audio and kyoten; this one's untracked `kama.lock` of 2026-12-15 left as it
         was. No browser left running. The Mac's claims stand: AUD-30's second part and AUD-40's Linux half.
       - **Next:**
         1. **CI on `918e297`** (run 51410344463), running at the readying: sfx's records' first run on every job and
            its instruction record raised from `bbf749a`'s Linux count. The readying's push changes docs CI skips.
         2. **The loop's times and sfx's on a quiet machine,** with the reasons since their last records: the kept
            order, the voice node, the work that follows what changed, the pool, AUD-53, the virtual voices, the bed,
            the cooldown and sfx's records.
         3. **AUD-30's second part, step 5: the lower tier's effects in Web Audio's names** (ROADMAP_DETAIL.md
            § AUD-30): `BiquadFilterNode`'s eight types, `StereoPannerNode` and `DynamicsCompressorNode`, each held by
            goldens checked against the spec's formulas in float64, and meters, peak and RMS as snapshots. Read the
            spec's formulas and the peers' first; no new question is due unless the meters' API needs one.

       **At the session of 2026-12-22, its second, run on into 2026-12-23** (the owner: "lets start the next session";
       asked the return rule's and the query's names, the owner took the recommended ones):
       - **Step 0:** every tree clean and even with its origin; this one's untracked `kama.lock` of 2026-12-15 left as
         it was; the siblings still ahead of kyoten's `.siblings`, the Windows box's to record. CI on `b9250a4` (run
         51192947071, carrying `a37133c`'s record): Linux and Windows green, macOS "not acquired by Runner of type
         hosted". The native tests in debug the baseline, 807 cases, none failed.
       - **The owner's names** (decision 126): `SoundOptions.virtualReturn`, a `VirtualReturn` of `Elapsed`, the
         default, `FromStart`, `Resume` and `Kill`, and `Mixer.isVirtual(voice:)`, Unity's name.
       - **Step 3b built, test-first: the virtual voices** (`945282a`): `MixerOptions.virtualCapacity`, 512 by default;
         each update weighs every voice kept in a heap of the real voices, a real one 3 dB louder, real only at −57 dB
         or more; a voice going virtual fades out and keeps a clock, one coming back starts where its clock says, faded
         in; a paused voice keeps its node until its pause is heard. 19 `virtual-voices` cases, 10 red against a stub
         and 9 green, proved by mutation; a pool case of the starts going on past a refusal, red against the first
         draft. 42 mutations: a first run caught 30, and a case was written for each of the 11 it missed, all 11 then
         caught on the whole suite; the twelfth shown equivalent. The cases decision 116 changed were rewritten to it,
         each with its reason. sfx's mixer 407,680 B natively where it was 57,472, each voice kept 760 B; with 64 voices
         an update 1.0 % more instructions, each virtual voice a nineteenth of a real one; its web code 1,828 B more on
         its page build and 2,495 isolated; each record with its reason. AUD-49 retired. KAUD-27 filed: a subscript of
         a function's name passes `kama check` and its C fails. The gate green in 39 min.
       - **Each sound's return built, test-first** (`28e87be`): `Elapsed` as the virtual voices came back; `FromStart`
         from its buffer's start with no fade in, its clock still counting, so a one-shot ends; `Resume` held where its
         fade out leaves it and faded in; `Kill` ended as a steal where it would go virtual, a play past the real voices
         freed unheard; a paused voice keeping its place whatever its rule. 9 cases: 6 red against a stub whose every
         sound answered `Elapsed`, 2 green and proved by mutation, and 1 for the mutation a first run missed, a voice
         of `FromStart` back at the very next update. 17 mutations, all caught; one kama refused, its arms all
         literals, filed as KAUD-28 (a `match` whose arms are a `match` of literals alone is typed `int32`) and recast.
         With 512 voices, 448 virtual, an update 0.66 % more instructions, 26 a virtual voice reading its rule; sfx's
         mixer 16 B more and its web code 358 B more on its page build, 520 isolated; each record with its reason.
         FEATURES: Virtual voices, built. The gate green in 41 min.
       - **A voice goes virtual only once an update has read its playhead** (`d0290a8`), which sfx's bed found. In a
         live run a play lands after its update's playhead, by a whole update in a hitch, and a voice outranked at the
         update after its start counted its clock from the frame it was started at: in the bed's replay of the run
         hitched by 610 ms it read 29,440 frames ahead. A real voice not chosen whose start no update has read stays
         real until one has; re-basing the clock at that read was turned down, as it must undo each hold and run made
         before it (decision 126, settled for the owner to object to). 1 case red first; the two cases that weighed
         voices with no render now render. One instruction a voice an update more; sfx's render unchanged on aarch64 to
         the instruction. The gate green in 42 min.
       - **sfx's bed built, test-first** (`9e6f084`): its seventh sound, `bed.wav`, a loop of 0.5 s with no seam, on the
         master at an emitter of its own, 4 m behind the listener with the first step, moved 2 km off with the first
         shot, 66 dB down, so it goes virtual, back with the step that restores the steps' bus, and stopped with the
         last. Every render, replay and live run reads it after each update and holds where it went virtual, where it
         came back and its clock to the frame (`Scene.bedHeld`), red first. The gate's first run failed three web runs
         hitched by 1000 ms, the rule's alone: a frame a second late makes two of the bed's cues before one update, so
         the bed brought back before it was due to go is never virtual, and one stopped by the update that brings it
         back never comes back; and one played where it was already sent off, a gap a little longer, is virtual from its
         first frame. Three crafted landings hold them offline, each red against the rule before it (decision 126). Its
         golden `47209a56…ec85` on all four legs; its memory 96,200 B natively for the buffer and 592 B of the mixer's;
         its web code 1,671 B more on the page build, 183,039, and 1,847 isolated; each record with its reason. sfx's
         render 53.9 % more instructions on aarch64, one voice more through about two thirds of the scene. SPEC's golden
         and loudest sample, stale since step 2's first part, rewritten. The gate green in 34 min.
       - **CI on `945282a`** (run 51245158901): Linux red on sfx's instruction record alone, 114,983 instructions a
         second of audio over it (0.54 %), each update weighing every voice kept; raised in `28e87be` from CI's count,
         its three runs alike. **On `28e87be`** (run 51257361874): Linux and Windows green, sfx's render 491 under its
         record; macOS cancelled by the next push. **On `d0290a8`** (run 51268926537): all three green, sfx's render 316
         under. **On `9e6f084`** (run 51285595961): Linux red on sfx's instruction record alone, as due, 33,532,963 a
         second of audio, 12,138,034 over (56.73 %), its three runs alike, its web code this Mac's to the byte; the
         record raised from that count in the readying's commit, which cancels the run's Windows and macOS jobs.
       - **kama's `dev` on origin read from `47a22576` to `03b4c4e4`** (0.9.1265 to 0.9.1275: KR-647, 624, 637, 631,
         614, 653, 661, 663 and 664), and again on 2026-12-23, unmoved: KR-532 still open, so KAUD-22 stands and the
         package stays on 0.9.1136.
       - Every tree clean and pushed: kama-audio, and kyoten, kama-graphics, kama-image and fps fast-forwarded to their
         origins (kyoten `3608569`, kama-graphics `113285d`, kama-image `1653f6c`, fps `55cf5ab`); this one's untracked
         `kama.lock` of 2026-12-15 left as it was. No browser left running. The Mac's claims stand: AUD-30's second part
         and AUD-40's Linux half.
       - **Next:**
         1. **CI on the readying's push,** sfx's instruction record raised from `9e6f084`'s Linux count: all three
            jobs, the bed's first whole run on Windows and macOS.
         2. **The loop's times and sfx's on a quiet machine,** sfx's with the bed, with the reasons since their last
            records.
         3. **AUD-30's second part, step 4: cooldown, and sound definitions as data** (ROADMAP_DETAIL.md § AUD-30), a
            `Sound`'s record past the first part's asked of the owner first, then test-first.

       **At the session of 2026-12-22** (the owner: "lets start the next session"; asked AUD-52's two questions, the
       owner asked first for the production answer and what the peers do, then took both recommendations):
       - **Step 0:** kyoten pulled to `2e9a36f` and fps fast-forwarded to `5a3fe03`; kama-window `1b1608a`, kama-gpu
         `3699981`, kama-graphics `45d19e3` and kama-jolt `2326030` ahead of kyoten's `.siblings`, the Windows box's to
         record; this one's untracked `kama.lock` of 2026-12-15 left as it was. kama's `dev` on origin read from
         `914288d8` to `e5a219d2` (0.9.1258's fiber scheduler, and claims): KR-532 still open, so KAUD-22 stands and the
         package stays on 0.9.1136. CI on `906c0af` (run 51113141016): Linux and Windows green, macOS "not acquired by
         Runner of type hosted" for the third run running, GitHub's capacity. The native tests in debug the baseline,
         807 cases, none failed.
       - **AUD-52 measured** (RESEARCH.md § 18.6, `75f5437`): in Chrome for Testing 157 a context's first callback read
         `currentFrame` 256 frames behind in 36 of 60 starts with the page idle and 42 of 60 with a recorder made at the
         start, true by the second; under graph work at the start, 128 to 768 behind and lags as late as quantum 367. A
         stale read, not a quantum missed. Firefox 160: none in 120. A read costs 62 to 65 ns on the worklet route in
         Chrome and 29 to 31 in Firefox, 41 and 3 ns on the page route's JS. Faust's worklet and WAM 2 read the clock
         every quantum and take it as it is; natively the OS hands the position with every callback.
       - **Decision 125, the owner's** (`75f5437`): every quantum read, the greatest kept, the timestamp known at once
         and corrected.
       - **AUD-52 built, test-first, and retired:** each route reads `currentFrame` less the frames it rendered before,
         at every quantum, and keeps the greatest, the page route's processor posting only a rise and the page storing
         each as it comes. Two `placed` cases, one a route, shadow the worklet's `currentFrame` with a scripted clock, a
         module added before the device's own: its first read a quantum behind, from the tenth two behind. Both were red
         on the read-once code in both pinned browsers, then green: web-device 16 cases and web-page 18, debug and
         release, `main` on the page and in a worker. 13 mutations, all caught (SPEC.md § Proved by mutation). sfx's
         recorder now prints the quanta that read behind its count, held by the gate; none did in the gate's 16 runs
         here, of 1,162 to 2,462 quanta each, its node made once the context runs. The gate green in 35 min. The web code: the loop's builds 19 to 130 B more, sfx's isolated 103 B more and its page
         build 122 B less, brotli packing its 53 B more of wasm smaller; each record with its reason. The Chromium draft
         has the start's numbers (`.scratch/chromium/report-worklet-current-frame-lags.md`), the owner's to file.
       - **Decision 126, the owner's:** AUD-30's step 3 laid out, with the peers read for decision 116's four points
         left to the build (RESEARCH.md § 24.1): a sound's loop first, fades both ways, a 3 dB margin, and
         `virtualCapacity`, each as recommended.
       - **Step 3a built, test-first: a sound's loop** (decision 126): `SoundOptions`' `loop`, `loopStart` and `loopEnd`,
         a time not finite `Range`, each play's voice node set to them where they differ. Five `sound-loop` cases, red
         against a stub that kept them and sent nothing; 14 mutations, all caught. sfx's web code 905 B more on the page
         route and 232 B isolated, 1,121 B of wasm before brotli on each; its mixer's memory 1,584 B more on each leg,
         24 B in each of its 64 voice rows and 2 sounds; each record with its reason. The gate green but for those two
         records, which the gate's own check then held; CI runs the whole gate on the push. FEATURES: Looping sounds,
         built.
       - **Readied for the next session** (the owner: "get things ready for next session"):
         - **CI:** `655cbfa` (run 51173336240), AUD-52's code, green on all three jobs, macOS acquiring a runner for the
           first time in four runs. `fdac9e7` (run 51187740430), step 3a: Linux red on sfx's instruction record
           alone, 190 instructions a second of audio over it (0.00089 %), each play's voice node now comparing and
           setting its sound's loop; raised from CI's count, its three runs alike (`a37133c`). macOS was cancelled, never
           acquiring a runner, and Windows by that push, which starts all three again.
         - **kama's `dev` on origin read from `e5a219d2` to `47a22576`** (0.9.1259 to 0.9.1264: KR-627, 638, 642, 648,
           649, 652 and 658, and Linux's `-Werror` build): KR-532 still open, its `nonconst` gate noted, so KAUD-22
           stands and the package stays on 0.9.1136.
         - kama-graphics fast-forwarded to the Linux box's `7f7b478`. Every tree clean and pushed: kama-audio, kyoten,
           fps, vr, kama-window, kama-gpu, kama-jolt, kama-image and kama-registry; this one's untracked `kama.lock` of
           2026-12-15 left as it was. No browser left running.
         - The Mac's claims stand: AUD-30's second part, AUD-49 (done with 3b) and AUD-40's Linux half.
       - **Next:**
         1. **CI on the readying's push** (`a37133c` and the record after it), step 3a's first whole run: all three jobs,
            sfx's instruction record now CI's count; its memory and web-size records were written here.
         2. **AUD-30's second part, step 3b, the virtual voices** (decisions 116 and 126; ROADMAP_DETAIL.md § AUD-30),
            which closes AUD-49, test-first. The build's shape read from the mixer is in `.scratch/aud30-step3/3b-sketch.md`:
            one ranking each update with the 3 dB margin folded in, a real voice's heard taken 3 dB louder and a voice
            real only above −57 dB so; each voice's own clock, an origin frame and position and its rate, which places
            a virtual voice and a returning one; the seats unchanged, a voice going virtual faded out on its node and
            one coming back started at its clock's position with its gain ramped in.
         3. **The loop's times and sfx's on a quiet machine,** with the reasons since their last records.

       **At the session of 2026-12-21, its third** (the owner: "lets start the next session"; asked, the owner took the
       readying's recommendation for sfx's live hold, `holdUntil(time:)` for its shape, and @kama/jolt 0.1.1's publish as
       the session's own time):
       - **Step 0:** kama-graphics fast-forwarded to `97f6166` and fps to `f27943d`; kama-window, kama-gpu and
         kama-graphics ahead of kyoten's `.siblings`, the Windows box's to record; this one's untracked `kama.lock` of
         2026-12-15 left as it was. kama's `dev` on origin read from `d4549a8e` to `e388637a` (KR-659 and KR-660 filed):
         KR-532 still open, so KAUD-22 stands and the package stays on 0.9.1136. CI green on `bfecca1`, and nothing
         after it started a run; the native tests in debug the baseline, 797 cases, none failed.
       - **Decision 124, the owner's** (`bcdc765`): a live run held to its rebuild update for update. AUD-54 claimed.
       - **AUD-54 built, test-first, and retired:**
         - **the held flush** (`e5db0e6`): `OfflineAudioContext.holdUntil(time:)`, a `LandAt` command whose frame the
           engine's drain stops at until a quantum begins there. 10 cases, 9 red first against a stub; the context 8 B
           more and the web code 88 to 343 B, each record with its reason. 13 mutations, all caught, the tenth case's
           among them;
         - **sfx's replay** (`cad00d9`, sharpened in `ee8154e`): each shot held to the steal rule as it is made, the
           scene's record of every update's playhead and of each play's steal, and `replayScene`, each play's choices
           held before its bits. The crafted `--hitch 610` case was red against a stub that read ends every quantum.
           `sfx live --hitch 610`, red on every run before, holds natively in debug and release; on the web, both routes
           in both pinned browsers, debug plain and release plain and hitched by 200 and 1,000 ms, all 16 hold. 15
           mutations, 13 caught; a playhead kept a quantum on was caught once `recordHeld` held the record, and the
           scripted steals' check switched off was dropped as a mutation of a check (SPEC.md § Proved by mutation);
         - **its records:** sfx's web code 980 B more on the page route and 571 B isolated; CI's Linux job on `ee8154e`
           (run 50964225355) counted the loop's render 1,500 instructions a second of audio over its record and sfx's
           11,903, the held flush's drain and the scene's bookkeeping, recorded with that reason; its macOS job was
           cancelled when the Linux job failed;
         - **the stalled run** (Next 1's first step; RESEARCH.md § 20.6): a stall of 1,770 ms made by hand held bit for
           bit in 9 runs; at background priority beside 14 busy loops, 21 more runs of the code before the replay held
           or starved before the hold, so its cause stays unshown. On the replay, 20 such runs: 18 held, every play's
           choices first, 2 starved before the hold, none failed. What can still differ is read from the code: an
           update learns of ends from the way back, read before its snapshot, so its playhead can run ahead of what it
           read, where the replay reads all of it; a steal changed so would be a choice red naming the cue.
       - **@kama/jolt 0.1.1 readied for the owner's publish** (kama-jolt `4fb9e8f`, annotated tag `v0.1.1`, both
         pushed): its gate green on 0.9.1165, its floor, and on 0.9.1232, 313 cases natively and 312 on wasm; the dry
         run 608 files, 1,022,045 bytes. The publish, permanent, is the owner's to run from the Mac:
         `cd ~/Documents/kama-registry && KAMA=~/Documents/kyoten/.kama-pin/kama ./ops publish ../kama-jolt/kama.json && git push`.
       - **Readied for the next session** (2026-12-22, the owner: "I have the registry project publishing the jolt
         package... you can make any claims you need and be sure they are pushed and then get ready for next session"):
         - **CI on `2aa2204`** (run 50968180418): Linux and Windows green, the loop's and sfx's instruction records
           holding on Linux's counts. macOS's job never ran: "The job was not acquired by Runner of type hosted even
           after multiple attempts", GitHub's macOS arm64 capacity, as kyoten's macOS part on 2026-12-21. So the replay
           has not yet run on a hosted Mac: `bcdc765` to `cad00d9` were cancelled by the pushes after them, and
           `ee8154e`'s macOS job by Linux's failure. This readying's claim touches ROADMAP.md, so its push starts a run
           of all three jobs.
         - **@kama/jolt 0.1.1 published** by the registry's session (kama-registry `8665871`): the index lists 0.1.1
           at `4fb9e8f`, its tarball's sha256 is the index's integrity, and its 608 files are tag `v0.1.1`'s byte for
           byte, the 13 the tag holds beside them the repository's own. JOLT-16 retired and the publish recorded
           (kama-jolt `26c9335`, its SPEC's line `2326030`), and kyoten's FIRST-SLICE item marked done (`983d2e0`).
         - **AUD-52 claimed** for the next session (ROADMAP.md); AUD-30's second part, AUD-49 and AUD-40's Linux half
           were already the Mac's.
         - **kama's `dev` on origin read from `e388637a` to `914288d8`**: one roadmap commit, KR-646 claimed by the
           Windows box. KR-532 is still open, so KAUD-22 stands and the package stays on 0.9.1136.
         - Every tree clean and pushed: kama-audio, kama-jolt, kyoten and kama-registry; kama-graphics and kama-image
           fast-forwarded to the Linux box's `45d19e3` and `4ce11cf`.
       - **Next:**
         1. **CI on the readying's push,** all three jobs, macOS's the first on a hosted Mac since the held flush and
            the replay landed. A choice red in sfx's live runs names its cue: read it against RESEARCH.md § 20.6's
            last point before anything else.
         2. **AUD-52, the worklet's first frame** (claimed; ROADMAP_DETAIL.md § AUD-52): the device's place on the
            context's clock from more than one quantum, test-first on a faked read. The report for Chromium is drafted
            (`.scratch/chromium/report-worklet-current-frame-lags.md`), the owner's to file.
         3. **AUD-30's second part, step 3, virtual voices** (decision 116), which closes AUD-49, and where the product
            question of a stale view's steal is weighed.
         4. **The loop's times and sfx's on a quiet machine,** with the reasons since their last records.

       **At the session of 2026-12-21, its second** (the owner: "lets start the next session"):
       - **Step 0:** every repository clean and even with its origin, kyoten at `15e0cc3`, but kama-image, fast-forwarded
         to `0ae1e30` (0.1.1 run ahead of the registry); this one's untracked `kama.lock` of 2026-12-15 left as it was.
         kama-window `1b1608a`, kama-gpu `3699981` and kama-graphics `6233d57` are ahead of kyoten's `.siblings`, the
         Windows box's to record. kama's `dev` on origin still at `4a140ca4`: KR-532 open, so KAUD-22 stands and the
         package stays on 0.9.1136. CI green on `06def42`, and nothing after it started a run, so Next's step 1 is
         answered. The native tests in debug the baseline, 786 cases, none failed.
       - **AUD-53 taken in this order:** an end making the walk due only when it can free something, then the walk over
         the released nodes, which need no question; then the buffers' lookup, both shapes measured and the peers read
         before the owner is asked; then the mixer's update.
       - **AUD-53's first part built** (`7589af0`; SPEC.md § The lifetime rule): a source's end makes the walk due only
         when its source was released, since a source held can start again; a mixer's voice nodes are never released,
         so none of their ends walks. An end at 4,096 rows 1.62 µs natively and 2.10 to 2.13 on wasm, from 7.24 to 7.31
         and 8.34 to 8.41. Its 9 mutations, 9 caught. The commit wrote none of the examples' records, its 8 bytes a
         context; its CI run was cancelled by the next push, whose records carry them.
       - **AUD-53's second part built** (`fa93dd8`; SPEC.md § The lifetime rule): the engine lists each node as it is
         released, each slot counts the connections into it, and the walk passes over the released nodes alone, seeded
         at a source that can sound or a node fed from outside them. Held each quantum to the old walk, kept as the
         tests' oracle, on 40 random graphs. A released source's end at 4,096 rows an update of 0.21 to 0.29 µs
         natively and 0.29 on wasm, from 6.9 and 7.8, as at 96 rows. A slowdown on wasm at 96 rows in the first probe was
         V8's: both builds' render runs in its baseline code for about the first 3,000 quanta, the new one's larger, and
         on each of V8's tiers alone, and after a warm-up, the new walk costs the same or less. **For the owner to object
         to:** a free's order is now the list's, the order in which the nodes were released, where it was the rows'
         (no golden moved); and the program side's `Connections` counts inputs too, 8 bytes a slot it never reads,
         since one type serves both sides.
       - **Part 2's mutations, and what they sharpened** (SPEC.md § Proved by mutation): 38 on `fa93dd8`, 33 caught
         (`a9358fd`'s message says 34). Of the five not caught, one is equivalent and one blinds the oracle; three let
         the walk follow into nodes the program holds, which frees nothing else and is the work the part took away, so
         the walk's count takes each node it reaches along an output too, and the oracle holds the list of released
         nodes to each row's mark. The oracle, called from every quantum, was linked into every program, 466 B
         of the loop's isolated wasm after brotli and 420 B of each page route's worklet instance, where `restBroken`,
         which only a test seam calls, costs nothing; it is built now only under the package's flag
         `AUDIO_TEST_ORACLES`, which the tests' manifest turns on, and its seam answers -1 without it, so the random
         case fails rather than agreeing with nothing. **For the owner to object to:** a flag of the tests' own in the
         package's manifest, beside the codecs'.
       - **KAUD-26 filed:** `cast<usize>(addr(of: this))` passes `kama check` and its C does not compile, on 0.9.1136,
         kyoten's 0.9.1232 and kama's 0.9.1255; found prototyping the third part.
       - **The third part's shape, decided** (decision 123): both shapes prototyped in worktrees and measured with a
         probe of a source's `start`, the peers read at source (Chromium's and Gecko's buffer sources, miniaudio's
         resource manager); the owner took the hash index of the samples' address beside each context's table.
       - **AUD-53's third part built** (decision 123; SPEC.md § `audio::AudioBufferSourceNode`, the buffers' index): a
         start and a buffer's set read the index once, and the hold, the let-go and the curve's hold keep it, a let-go
         shifting the ids after it back. Red first on the scan, a start at 4,096 buffers reading 8,190 places; the
         `lookup` cases, 2, the second held to the package's oracle `indexBroken` after every one of 40 seeds' 300
         random steps. 793 cases natively in debug and 772 on wasm, none failed. A start, timed alone, is 41 to 42 ns
         natively and 83 to 84 on wasm at 8, 1,024 and 4,096 buffers alike, from 83 ns, 6.8 µs and 27 to 28 µs and
         from 125 ns, 5.5 µs and 22 µs. **Its records, each with its reason:** a buffer 16 B more in its index at the
         default, at a power of two of places so from 16 to under 32 at others, and the index's own fields 64 B, 48 on
         wasm32: the context 16,448 B more natively and 16,432 on wasm, 2,864,484 and 2,810,392 at the defaults, and a
         make's parts forty-seven offline and forty-four or forty-eight real-time (SPEC.md's real-time counts, stale
         since the second part, corrected); the web code 0.8 to 1.1 KB more a route, the loop's page 159,277 B,
         page-no-wav 157,696 and isolated 108,716, sfx's page 176,498 and isolated 126,323; FEATURES' 159.3 KB · 2.81 MB
         and 176.5 KB · 2.85 MB, and WAV's 1.6 KB, from 1.5, 108 B more apart in brotli's two builds.
       - **Part 3's mutations, and what they sharpened** (SPEC.md § Proved by mutation): 30 on `ca8a3ad`, 28 caught,
         six by a hang or a trap. A lookup that does not wrap at the end is a defect the random case's 16 places never
         reached: a let-go of an id stored past the end leaves the id after it unreachable. A case of its own now builds
         that run from buffers chosen by where their lookups start (seams `homeOf` and `indexPlaces`), and the random
         case runs at 2 buffers in 4 places and 3 in 8 too, each start's count of places held from 1 to every place;
         both caught. The oracle's three checks each proved alone. The seams link nothing, the loop's isolated wasm the
         same 284,035 B before brotli, but they shift `graph.kama`'s lines, so the line each trap site carries changes and
         brotli's figures move both ways: the loop's page 159,475 B, page-no-wav 157,692 and isolated 108,852, sfx's page
         177,176 and isolated 127,369, each recorded with that reason; FEATURES' 159.5 KB and 177.2 KB, and WAV's 1.8 KB.
       - **AUD-53's fourth part built** (SPEC.md § `audio::sound::Mixer`, an update visits what has work): the mixer
         keeps three lists, the voices held, the freed voices whose start is unread and the voice nodes playing, each
         joined where its state changes and left where its work is done, and its update's walks, its plays' rounds and
         a steal's weighing go over them. Red first on the walks over every slot and node, an update before any play
         visiting 36 at 8 voices and 2,052 at 512; the `mixer rest` cases, 2, the second held to the package's oracle
         `listsBroken` after every one of 40 seeds' 300 random steps. 795 cases natively in debug and 774 on wasm, sfx's
         golden and live run natively, none failed. An update at rest 41 to 42 ns natively and 83 on wasm at 8, 64 and
         512 voices, from 42 ns, 125 to 166 ns and 1.1 to 1.2 µs, and 83 ns, 292 to 583 ns and 1.75 to 1.79 µs.
         **For the owner to object to:** the voices whose end one update reads are freed in their list's order, where
         they were freed by slot, which names the slot and so the id a later play takes, and nothing heard; and a
         start still walks the voice nodes to choose one, `freeSeat`'s first by bus, which a play's cost carries.
         **Its records, each with its reason:** the mixer three blocks more, ten, its lists two of a pointer's width a
         place, sfx's mixer 55,888 B natively and 38,264 on wasm, from 52,560 and 36,600; sfx's web code 845 B more on
         its page, 177,343, and 1,141 on its isolated route, 127,464; FEATURES' 177.3 KB · 2.85 MB.
       - **Part 4's mutations, and what they sharpened** (SPEC.md § Proved by mutation): 28 on `df6f36e`, 25 caught,
         six by a hang or a trap alone. The three not caught each need an update that passes while a stopped voice's
         start is unread, which the random case never made, every offline update rendering before it reads: its steps
         now suspend the render at its next quantum or resume it, and `startsOfStopped` runs an update before its
         device plays; all three caught. So the guard in a list's join is needed: a slot whose freed voice waits can be
         freed again with a start to read before an update reads the first. On those cases the 28 again, 27 caught:
         the voice node moved into a resting one's place, passed by the update, had been caught by chance, a dropped
         voice still playing at seed 39's last update. What it breaks is now a pool case of its own, two nodes at rest
         in one update each free for the next update's plays; caught by it alone. The oracle's five checks each proved
         alone. 797 cases natively in debug, none failed (`26cf1d8`).
       - **The instruction records, from CI's Linux notices on `df6f36e`** (run 50896749487, red on the loop's count
         alone; the runs on `7589af0` to `a9358fd` and on `ca8a3ad` were cancelled): the loop's render 15,434,131 a
         second, 375 more (0.0024 %), the same on `37e8eee` before parts 3 and 4: one store a quantum, the walk's count
         of rows set to 0 at each quantum's start, the oracle's two checks beside the walk compiled away in a program's
         build, where neither function has a symbol. sfx's 21,267,826, 1,590,881 fewer (6.96 %), 125,668 of them from
         parts 1 and 2, the rest from 3 and 4. The hosted Mac's real-output leg took 21 readings in each build on
         `37e8eee`, none past the first 21.
       - **AUD-53 retired as built:** a start 41 to 42 ns natively and 83 to 84 on wasm at 8 and at 4,096 buffers; an
         end at 4,096 rows 1.62 µs natively and 2.10 to 2.13 on wasm, as at 96; an update at rest 41 to 42 ns and 83 at
         8 and at 512 voices; each held by cases as a count of work, the `lookup` cases' places read, the `walk` cases'
         rows walked and the `mixer rest` cases' visits. Its row leaves ROADMAP.md and its section ROADMAP_DETAIL.md,
         SPEC.md holding the probes; `tools/check-roadmap.sh` and `tools/check-features.sh` pass.
       - **Readied for the next session:**
         - **kama's `dev` on origin read from `4a140ca4` to `d4549a8e`** (0.9.1257, 2 commits): KR-532 still open, so
           KAUD-22 stands and the package stays on 0.9.1136. 0.9.1257 names a module an installed dependency does not
           list from its manifest; KR-656, ruled, makes a `preloadFiles` entry an object, a field none of the package's
           manifests use.
         - **The checkouts:** kyoten pulled to `1a0bcbd`, its pin and `.siblings` unmoved; every other checkout clean
           and even with its origin, kama-image at `64ba7cd`. This session's worktrees under `.scratch/aud53/` removed, decision 123's two
           prototypes kept as `shape-a-hash-index.diff` and `shape-b-id-in-block.diff` beside them; the probes there
           of the code before each part reach it through `pkg` links to `head`, `before4`, `shape-a` and `shape-b`,
           which `git worktree add` at `ca8a3ad` or `fa93dd8`, and each diff applied, bring back.
       - **CI on `a9799d5` red on macOS in `examples/sfx`'s live runs, which predate AUD-53** (run 50903449779; its
         Linux job red on the loop's count alone, recorded in `26cf1d8`; Windows green):
         - **Hitched by 1,000 ms on the web, both routes, in Chrome for Testing:** "the rebuild: the shot of cue 5 no
           longer plays, where it was within the limit of 3". The run was slow, its latest play landing 142,848 frames
           late, and an update fell between the third shot (cue 5, quantum 444) and the fifth (cue 8, 488). The rebuild
           updates every quantum, so it read the first three shots' ends, 500 ms each, before the fourth was made, and
           stole none; the live run reads ends only at its updates, so it stole two shots already played out and silent.
           The audio is the same, and the check fails. Reproduced on every run natively with `--hitch 610`, whose second
           update falls at quantum 457, on `26cf1d8` and on `06def42`, before AUD-53: under bash, with
           `.scratch/env.sh` and `tools/legs.sh` sourced, `buildSfxLeg native release`, then
           `runSfxLeg native release live <log> --hitch 610`.
         - **Live on the null device, in debug:** channel 0's frame 63,744 one float step from the rebuild's
           (-0.00042036813 against -0.00042036816), at quantum 498, just after the last shot. Not reproduced: 6 plain
           runs in debug and 19 hitches from 5 to 900 ms at release, all bit for bit. The likely mechanism is the same
           difference in when ends are read: a voice node read at rest later live than in the rebuild leaves a play to
           take another node, whose rewiring makes the order the search's rather than the starts', so a bus sums in
           another order. Not shown.
         - **What it asks, for the owner to weigh:** the rebuild making each update where the live run made it, so the
           mixer's bookkeeping, its steals and the nodes it chooses, is the live run's (what bit-exactness needs if
           the second mechanism is right; the offline render must then land a play without an update reading ends
           there); or the check holding the steal rule at each shot against what the mixer had read, not one outcome.
       - **After the readying** (the owner: "get things ready for next session... what is the production grade solution
         you recommend? what do others do?"):
         - **CI on `bfecca1`** (run 50920512669, `26cf1d8`'s code):
           - green on all three jobs, sfx's live runs among them;
           - Windows' "context was refused" annotations are the usual ones;
           - Linux is green, so the instruction records hold;
           - the hosted Mac's real-output leg took 21 readings in each build. Its release build missed 300 frames
             across its stop, which the case allows for (RESEARCH.md § 20.1).
         - **The rebuild's choices measured against the live run's, and the peers read** (RESEARCH.md § 20.6):
           - **Why they differ:** the live mixer chooses each steal and voice node from what its last update read, and
             the rebuild from every quantum's. So their choices differ wherever an end falls between.
           - **Under `--hitch 610`:** the two runs steal differently (the red), and 11 of 13 plays take other nodes,
             yet the render holds bit for bit.
           - **At background priority beside 14 busy loops:** 1 plain run in 10 failed the hold with a difference in
             what is heard. It came at the quantum where four cues landed after the game stalled 1.77 s, and its cause
             is not found.
           - **The node alone moves no bit offline.**
           - **The peers:** none holds a real-time run to an offline render. Each takes the device's clock out for a
             deterministic one: FMOD's NRT outputs, Wwise's offline rendering, Unity's `AudioRenderer`, Godot's Movie
             Maker, Unreal's non-realtime renderer, kira's `MockBackend`.
         - **The recommendation, the owner's to take** (asked what the production-grade solution is):
           1. **The rebuild replays what each live update read, not the landings alone.**
              - The live run records the playhead each update settled. It already keeps each cue's: `madeIn`,
                `madeAt` and `started`.
              - The rebuild runs one offline update for each live one. It renders to that update's playhead and
                settles there, makes the cues the live run made before it, and lands its commands where the live run's
                landed.
              - The one new mechanism is the lower tier's: an offline update whose commands are held until a frame it
                is given, since a live play is chosen ahead of where it lands (decision 112).
              - Every change in a cue lands with its flush (decision 33), so nothing in the mixer takes a time of its
                own.
              - The rebuild's mixer then makes the live mixer's steals and node choices. The hold covers the whole
                program under any timing, and a red left is the route's.
           2. **The steal check holds the rule against what the mixer had read,** in both runs: at each shot past the
              limit of 3, the voice stolen is the oldest shot the mixer still held. One fixed outcome holds only for
              the timing it was written for.
           3. **The rebuild holds each play's choices to the live run's before its bits,** where the public API reads
              them (each voice playing or stolen, each start), so a red of choices is told apart from a red of the
              route.
           - **Turned down, each with its reason:**
             - **The check alone:** the reproduced red goes, but the hold then passes only while no choice the rebuild
               makes differently is heard, and a steal by priority or `Quietest` can be heard. A stopgap.
             - **A live leg in lockstep, the peers' way:** deterministic by taking out the device's timing, which is
               what the live legs are for. The offline golden already holds that case.
             - **Steals decided on the audio side where a play lands:**
               - for: the render then depends on the landings alone, and a stale view could never steal a voice still
                 sounding;
               - against: it moves decisions 103, 104, 120 and 121's choices into the render, and `play` could no
                 longer answer at once which voice it replaced;
               - no peer read is shown to place them there (Wwise's not found);
               - a product question, not the test's fix.
             - **Scheduled plays on the mixer** (AUD-31's `when`, Unity's `PlayScheduled`): each change in a cue
               would need a time of its own, and the rebuild would exercise scheduled plays rather than the "now" plays
               a game makes.
         - **A product question it surfaced, for later:**
           - at a limit, the mixer can steal a voice still sounding while another it still counts has already ended,
             since it learns of ends at its updates;
           - that is one update stale at most, or the whole hitch under one;
           - Godot does the same, and FMOD sorts its channels at its update;
           - virtual voices (decision 116) are where to weigh it.
       - **Next:**
         1. **sfx's live hold, first** (RESEARCH.md § 20.6, and the recommendation above, the owner's to take).
            - **Find the stalled run's cause first, red first.** It reproduces in about 1 plain run in 10, natively in
              debug, at background priority beside 14 busy loops:
              - under bash, source `.scratch/env.sh` and `tools/legs.sh`, then run `buildSfxLeg native debug`;
              - run `taskpolicy -b` with `runSfxLeg native debug live <log>`;
              - the diff and logs are in `.scratch/sfx-choices/`.
              On a failure, print both renders around the first differing frame and each update's commands, live and
              rebuilt. A choice the rebuild made differently is what the replay removes. A difference left is the
              route's own defect.
            - **Then, on the owner's word, test-first:**
              - the lower tier's held flush: a play made "now" in an update held to frame F starts at F, and the update
                settles its own render;
              - the `--hitch 610` run's recorded updates (cues 3 to 6 landing at 88,320, cues 7 and 8 at 117,632)
                crafted as an offline case, its rebuild stealing cues 3 and 4 as the live run did. Red now: "the shot
                of cue 5 no longer plays";
              - the steal rule held against what the mixer read, on crafted knowledge;
              - a ROADMAP row for it.
         2. **AUD-52, the worklet's first frame** (ROADMAP_DETAIL.md § AUD-52): the device's place on the context's
            clock from more than one quantum, test-first on a faked read. The report for Chromium is drafted
            (`.scratch/chromium/report-worklet-current-frame-lags.md`), the owner's to file.
         3. **AUD-30's second part, step 3, virtual voices** (decision 116), which closes AUD-49.
         4. **The loop's times and sfx's on a quiet machine,** with the reasons since their last records, AUD-53's
            among them.

       **At the session of 2026-12-20** (the owner: "lets start the next session"):
       - **Step 0:** kyoten even, then fast-forwarded to `57436cf` as its other machines pushed; kama-graphics
         fast-forwarded to `88cccee`, then `954fa6f`, and fps to `2a11392`; every other checkout clean and even, this
         one's untracked `kama.lock` of 2026-12-15 left as it was. kama's `dev` on origin read from `4a175260` to
         `0cef13f5` (0.9.1229's KR-597, 0.9.1230's KR-598, KR-599's brief, KR-600 to 603 filed): KR-532 still open, so
         KAUD-22 stands and the package stays on 0.9.1136. The native tests in debug the baseline, 733 cases, none
         failed, in 18.5 s.
       - **CI on `183de39`** (run 50572452451): green on all three jobs, Windows' "context was refused" annotations the
         usual ones; Linux's green, so its instruction counts held or fell.
       - **AUD-30's second part, step 2, the voice pool, laid out, measured and decided** (`a0537dc`; decisions 117 to
         119; RESEARCH.md § 24.3, Chromium's, FMOD's, miniaudio's, Godot's, Unreal's and Unity's read at source or in
         their docs): sfx's scene searched its order in 26 of its 1,125 quanta, a play added 8.0 µs to its quantum and
         its gain node 0.24 to 0.45 µs a voice. The owner asked whether the first recommendations, the order kept and a
         placed voice rewired around its panner, were the state of the art; reading the peers again answered the
         rewire no, and found a voice in one node missing from the layout. The owner took the revised recommendations:
         the order kept between quanta (117), placement a 2D-to-3D level inside the voice (118), and a voice in one node
         (119). CI green on `a0537dc`, all three jobs.
       - **Step 2's first part built, the order kept between quanta** (`4919e24`; decision 117, what the build settled
         recorded there; SPEC.md § The render's order): a make appends, a connection that fits moves nothing, one
         against the order moves only the span between its ends (Marchetti-Spaccamela, Nanni and Rohnert's, along the
         outputs alone), a cut moves nothing, the walk's frees close the order up, and the whole search runs only for a
         cycle and while a node is muted.
         - **Its cases:** the `order` cases, 7, through `audiotests::searchedIn`; six red against the search in every
           changed quantum, the random graphs' held to the whole search's rule. The bus cases found the build's one
           defect, a slot no search had reached keeping its poisoned marks; the random case was sharpened to catch it.
           29 mutations: 28 caught, one by a hang, one shown equivalent (SPEC.md § Proved by mutation, The order kept
           between quanta). 740 cases natively in debug, 719 on wasm under node.
         - **What it measured:** sfx's scene searches once, in its first quantum, at one, two and four times over; a
           connection costs below the probe's noise where the whole search was 42 µs at 1,024 nodes and about 300 µs at
           4,096, and at worst, its span the whole order, 0.3 µs and 4 µs natively; a play still adds 7.1 to 7.3 µs,
           its makes and wiring, which the pool removes.
         - **Its records, each with its reason:** a node row 1,749 B in stereo (1,721 on wasm32); a context 8,216 B
           more on each leg, 2,787,740 at the defaults (2,733,728); the web code 0.9 to 1.9 KB more a route, the
           engine's new code in the wasm and in the page route's worklet instance alike, measured at HEAD first to
           rule out the toolchain: the loop's page 148,098 B, page-no-wav 146,589 and isolated 102,404, sfx's page
           163,492 and isolated 117,824; FEATURES' 148.1 KB · 2.73 MB and 163.5 KB · 2.76 MB, WAV's 1.5 KB. sfx's golden
           re-recorded on every leg: only its sums' order moved, by at most 2^-27, 154 dB below the scene's peak,
           read sample for sample against the old engine's render.
       - **CI on `4919e24`** (run 50654034254): green on all three jobs.
       - **Step 2's second part built, the voice node** (`08e5f9f`; decisions 118 and 119, what the build settled
         recorded under each; SPEC.md § A voice in one node): `VoiceNode`, made from `VoiceOptions`, a buffer's
         playback levelled and placed in one pass, `spatialBlend` taking it from unpanned to placed, blended in the
         destination's layout. Each law is written once: the render plays a buffer source's buffer and a voice's at one
         place, `applyGain` takes its parameter, `pan` is the panner's body, and the panner's checks and attributes are
         `audio::graph`'s placing. `AudioParam`'s range is each parameter's own.
         - **Its cases:** `voice-node` and `spatial-blend`, 9, on random scenes, the six render cases red against a
           bare buffer source; held to the chain to the bit at 1 and at 0 on 60 seeds, and to the two chains blended on
           30, steady and ramped. 65 mutations, all caught, two after the cases were sharpened for them (SPEC.md § Proved
           by mutation, A voice in one node). 749 cases natively in debug, 729 on wasm under node.
         - **What it measured,** under cachegrind in the `kama-dev` container (aarch64 Linux, `.scratch/aud45/linux/`'s
           `cmp30*.sh`, HEAD against the tree, and `.scratch/aud30-pool/voice`'s probe, now with `count <shape>
           <quanta>`): placed, 11 % fewer instructions than a source into a gain into a panner; unplaced, 1.2 % more
           than the source into the gain. Three rewrites took the engine's own rise to +750 a second of audio for the
           loop and +24,451 for sfx: the node passed by `const ref` where it was copied, `parametersOf` answering
           whether its chain held every parameter, and the playback put back at its one call site, since a call of its
           own cost each source about 25 instructions a quantum (KAUD-24, filed with `.scratch/kaud24/`).
         - **Its records:** the web code 2.1 to 4.7 KB more a route, the voice's render in every engine; FEATURES' A
           voice in one node and A 2D-to-3D blend built.
       - **A parameter with nothing scheduled costs nothing at a quantum's end** (`77706eb`): the probe's profile
         showed the voice at 0 paying for its twelve parameters past the chain's, each walked twice a quantum, empty or
         not. Kept as it is now, the loop's render takes 4.5 % fewer instructions, sfx's 1.5 % fewer, and a voice at 0
         6 % fewer than a source into a gain, at 1 12 % fewer than the chain. Three mutations: two caught, one
         equivalent, `snapshotAt`, which nothing reads.
       - **CI's annotations:** an ok line saying to lower a record is a notice (`37eb9a3`), so a fall's count is read
         without signing in, as a rise's is from its FAIL line.
       - **The loop's times** were not re-recorded: the Mac's load was 3 to 21 all session, kama's own session and the
         container on it.
       - **The records lowered from CI's notices on `37eb9a3`** (`77871f6`): the loop's render 16,036,006 instructions
         a second of audio (7.15 % fewer) and sfx's 77,130,066 (2.78 % fewer), by the kept order, the voice node and
         the fast path together.
       - **Step 2's third part laid out, measured and decided** (`a28b562`, `6f5ae11`, `2b58416`; decisions 120 and
         121; RESEARCH.md § 24.4): a voice node at rest cost 1,330 to 1,375 instructions and about 52 ns a quantum,
         its parameters' quantum end, its snapshot row and the render's visit, so 64 made at the mixer's make would
         have cost more at rest than a play's makes did. The owner asked "is option 1 the production answer or a
         guess? I need the best solution rec": the work following what changed was then prototyped in a scratch tree
         and measured before it was recommended. The owner took it (120), and voices fading out on spare voice
         nodes, declared, 16 by default (121).
       - **Part 3a built, the work that follows what changed** (`43e7e46`, sharpened by `d96c3be`, proved in
         `436ec09`; decision 120, what the build settled recorded there; SPEC.md § The work that follows what
         changed): a quantum's end runs for the parameters with something to do, the snapshot stages the rows of the
         owners that changed, a source at rest is passed, and an update drops events from the parameters listed.
         - **Its cases:** the `rest` cases, 14, four red by their counts against the walks over every node held, the
           rest held to those walks by an oracle on random graphs. 82 mutations: 78 caught, six by a hang, and four
           shown equivalent, two removed with their code (SPEC.md § Proved by mutation).
         - **What it measured:** a voice at rest 39 instructions a quantum, from 1,375; CI's count of the loop's
           render 15,433,756 a second of audio (3.76 % fewer) and of sfx's 22,883,275 (70.33 % fewer).
         - **KAUD-25 filed:** a name imported under another with `as` still takes its own name in the importing
           file.
       - **CI's red run on `436ec09`** (run 50718554961), fixed first:
         - **every leg, one line:** the loop's isolated build 4 B over the record `43e7e46` wrote, `d96c3be`'s three
           lines. The web-size records were written as they measure, the same to the byte on the Mac as on CI's legs,
           and the instruction records lowered from Linux's notices (`d9ebc20`; FEATURES after them, `57d530e`);
         - **macOS, sfx's hitched live run in Chrome for Testing:** "a window read matches the tape nowhere". The
           example's reader stitched an analyser's windows by their overlap, and a window whose overlap held only
           silence could not be placed. Its reader is now a worklet node of the page's own that posts every quantum
           (`ed7a6f6`).
       - **The reader sharpened by its mutations and by a failed run** (`c382839`; SPEC.md § `examples/sfx`): 26
         mutations on `ed7a6f6` left 10 uncaught, and one real run of 12 failed on the page route in Chrome for
         Testing, its run's label a quantum behind. Chromium's render thread sets the worklet's `currentFrame` at a
         quantum's end only when it takes the graph's lock at a try, and processes a node with no output only when it
         takes another (read at 157.0.8103.50; one quantum of 11,680 lagged in 10 runs here). The recorder now counts
         its own frames and has a silent output, and the run ends on its tape, reading no clock. 42 mutations on
         `c382839`: 38 caught on the pass, one on 5 of 8 further runs, and three guards against races no run here
         loses, each of which could fail a run and none pass one (SPEC.md § Proved by mutation).
         - **The package reads `currentFrame` once too,** at its worklet's first callback, to place its frames on
           the context's clock, so an output timestamp can be 128 frames ahead for a context's life: ROADMAP.md's
           AUD-52, with a report for Chromium to draft in `.scratch/chromium/`.
       - **Part 3b built, the mixer's pool** (`75d0ce8`; decisions 119 and 121, what the build settled recorded under
         121, for the owner to object to; SPEC.md § `audio::sound::Mixer`, § Voices): `voiceCapacity + fadeCapacity`
         voice nodes made at the mixer's make, each into the master; a play takes a slot and sends nothing; the
         update gives each of the frame's plays a node at rest, most important first, sets only what differs from
         what the node last played with, and starts it; with none at rest a play waits, unheard.
         - **Settled in the engine by the build:** a node that plays a buffer takes, at each start, the place in the
           render's order of a node just made and connected (`renew`). Without it a bus summed its voices in the
           order their nodes were made, and sfx's golden hashed `3ae0159b…` against its record's `dd574d19…`; with
           it the golden is unchanged, and a mixer's render is, to the bit, that of a graph with a node made for each
           play.
         - **Its cases:** 13 `pool` cases and three `order` cases; 781 cases natively in debug.
         - **What a play costs** (release, 1,500 plays): 0.53 to 0.58 µs natively with 8 buffers declared, and 6.7 to
           6.8 µs at the defaults, from 7.1 to 7.3 before the pool. The 6.2 µs between are two walks older than the
           pool: a start walks every declared buffer twice, and every end makes the lifetime walk of every declared
           row due. ROADMAP.md's AUD-53.
         - **Its records, each with its reason:** sfx's mixer 53,200 B natively (37,240) and 37,240 B on wasm
           (23,604), its 80 voice nodes' seats and rows; the web code 0.9 to 3.0 KB more a route, the loop's page
           156,929 B, page-no-wav 155,458 and isolated 107,091, sfx's page 174,348 and isolated 125,069; FEATURES'
           156.9 KB and 174.3 KB, and Voice nodes made once and played again, built.
       - **The pool's mutations, and what they sharpened** (`4afb0c3`; SPEC.md § Proved by mutation, The mixer's voice
         nodes): 80 on `75d0ce8` left 16 uncaught. A voice node's record of the voice on it was redundant with its
         being at rest, and is gone with the check for a voice already on a node; the count of nodes wired into a
         dropped bus is a flag its walk clears; a cut names its node wired into none in one place; and five cases
         were written, for a node keeping its wiring, a play refused at its node's cut or its connection, a maximum
         distance kept, an emitter moved before its voice's start, and a source into several nodes. On `4afb0c3` 76
         of 80 are caught, three shown equivalent and one a cost alone, the walk's flag left set after a bus's first
         drop. 785 cases natively in debug.
         - **Its records, lowered with their reason** (`c51f43a`): sfx's mixer 52,560 B natively and 36,600 on wasm,
           640 B fewer each, the node's record of its voice and the count; sfx's page 174,221 B and isolated
           124,714; FEATURES' 174.2 KB. AUD-50, built, left the roadmap, its record in § AUD-30's.
         - **A simplification counted before it was kept:** the dropped buses' walk folded into the update's own
           cost 325,478 more instructions a second of sfx's audio, 1.8 %, one check a voice node an update, so it
           stayed behind a flag (17,930,803 a second before, 17,930,978 after, aarch64 under cachegrind). The
           update's own walks are of that size each, now in AUD-53's detail.
       - **CI on `75d0ce8`** (run 50735593483): Linux and Windows green, Windows' "context was refused" annotations
         the usual ones.
         - **macOS failed the real-output leg's latency, decision 87's, a second time** (the first on `2db960f`,
           2026-12-16): the longest of its 21 readings was 4,192,542 ns, 557,458 ns under the open's 4,750,000, where
           the bound is 0.5 ms (the median 3,803,334 ns, the shortest 643,458), with no code of the device's changed
           and every other check of the job passing. That is 2 of the 50 or so macOS jobs that ran to their end
           since 2026-12-12, an estimate from the 52 runs of 108 that completed. The record of the first said the
           owner chooses if it recurs, between keeping it, a bound on one side on a virtual output, and more
           readings. **The owner took more readings** (decision 122, below).
         - **What decides it had never been read:** how near the bound a hosted Mac's best reading is on a run that
           passes. A failed run says its readings in its annotation, and a run that passes in a log that needs a
           sign-in. Since `c419144` the leg's line of what it read is a notice (`.github/annotate.awk`, its crafted
           case red first), so each macOS job says it twice, in debug and in release, and no check moved.
         - **Linux's notice:** sfx's render 22,859,666 instructions a second of audio, 23,609 under its record (0.10
           %), the pool's. The record was not lowered from it, since `4afb0c3` moves the count again.
       - **CI on `c51f43a`** (run 50743005728): Linux and Windows green, Windows' annotations the usual ones. macOS's
         job, 21 minutes into its 55, was cancelled by this session's last push, which carries the same code.
         - **sfx's instruction record lowered from Linux's notice,** the pool's reason: 22,858,707 a second of
           audio, 24,568 fewer than its record (0.11 %). `4afb0c3` took 959 off on x86_64, where the aarch64
           container counted 175 more.
       - **CI on `6188cb9`** (run 50745892353), this record's first push: green on all three jobs.
         - **A hosted Mac's readings on a run that passed, from its two notices,** debug and release: the longest
           60,958 and 22,542 ns under the open's 4,750,000, the median 871,875 and 846,917 ns under, the shortest
           1,316,792 and 1,152,209 under.
         - **What they say:** its callbacks start about 0.85 ms late at the median on a run that passes as on one
           that fails (938,042 and 946,666 ns), so the lateness is the runner's ordinary state and no slow spell;
           and a callback on time, within 61 µs, is among the 21 on most runs. The two failed runs had none within
           0.5 ms in theirs. At 2 failed runs in 50, about one reading in seven is within the bound, if the
           readings are independent.
       - **Decision 122 built, test-first** (the owner: "Read on until on time (Recommended)"): where the longest is
         held, the leg reads on past its 21 readings until a callback is on time, 2 s more at most, the bound on both
         sides on every runner. Its rule is a value, `LatencySeen`, held by a case on crafted readings on every native
         leg, red first on decision 87's rule ("one on time at the 22nd took 21 readings, where 22"); 786 cases
         natively in debug, and the leg on this Mac's own output, three runs, 21 readings each, the longest 9.9 to
         12.4 µs from the open's. RESEARCH.md § 20.1 has the hosted Mac's readings.
         - **CI on `06def42`** (run 50760468112): green on all three jobs. macOS's leg took 21 readings in debug
           and in release, the longest 65,458 and 23,458 ns under the open's, so it did not need to read on.
         - **Its mutations** (SPEC.md § Proved by mutation): 25 of the rule and the loop on `5efb0fa`, the case
           feeding the leg's own loop through a scripted device by then, 23 caught; the two not caught were the
           leg's arguments at its call, so the leg now reads through one function the case calls too (`06def42`):
           four of it, three caught, one not, readings 9 ms apart, which sleep's overrun hides.
       - **The loop's times** were not re-recorded: the Mac's load was 4 to 26 all session. Tried once at its end,
         the load at 3 to 5 beside a container of kama's own session: the five runs of a leg were 5 to 25 % apart,
         where the record's are 0.5 to 3 %, so nothing was written (the loop's medians read 0.530 ms natively, 0.754
         on wasm and 3.028 at -Oz; sfx's 0.999, 1.423 and 5.025, from 2.994, 3.197 and 6.306, whose record is as
         owed). A run is quiet when its five are within 3 %.
       - **For the owner to object to,** each recorded where it was settled: a start's place in the render's order
         (under decision 121, settled in the engine by the pool's build); what the pool's build settled, a play
         given its node at the update and setting only what differs; and the default `parameterCapacity` of 1,280,
         of which a default mixer's 80 voice nodes take 1,120, leaving 160 for a program's own panners and voices.
         Two more from the pool's sharpening and CI: a voice node free when it is at rest, with no record of the
         voice on it (`4afb0c3`), and CI's notice of the real-output leg's line (`c419144`).
       - **Readied for the next session** (2026-12-21, the owner: "get things ready for the next session"):
         - **kama's `dev` on origin read from `0cef13f5` to `4a140ca4`** (0.9.1231 to 0.9.1256, 44 commits): KR-532 is
           still open on the Linux box, its next the `const` audit's matrix as a guard, then point h, then step 1, so
           KAUD-22 stands and the package stays on 0.9.1136. None of the 44 names an open entry's kama id. KR-590
           (0.9.1249), five `?:` and `match` shapes kama passed and clang refused, is not KAUD-23's shadow; KR-586
           (0.9.1243) puts a build's generated C in `.kama-cache/<binary>/`, and no script of the package's reads it.
         - **The checkouts:** kyoten pulled to `6c2f4dc`; kama-graphics fast-forwarded to `6233d57`, kama-image to
           `2b7063a`, and fps to `b39db8f`, which kyoten's `.siblings` records; kama-window, kama-gpu and kama-graphics
           ahead of `.siblings`, the Windows box's to record. kyoten's pin on this Mac rebuilt at its new 0.9.1232
           (`94f35abb`), from 0.9.1165, and the engine checked on it. The worktrees `.scratch/mut-w0` and
           `.scratch/aud30-pool/pkg` removed, the second's one-line sample dump kept as
           `.scratch/aud30-pool/golden-sample-dump.diff`; the probes in `.scratch/aud30-pool/` reach the package
           through their own `pkg` links to the root.
       - **Next:**
         1. **CI:** green on `06def42` (run 50760468112), this session's last push of code, all three jobs; the docs
            commits after it start no run, so step 0's read of `main`'s newest run is all that is left. On a later
            run, each macOS job's two notices say how many readings the leg took on a hosted Mac (decision 122); a
            count over 21 is the rule at work, and goes in RESEARCH.md § 20.1's table with its readings.
         2. **AUD-53, a start and an end that cost what they change** (ROADMAP_DETAIL.md § AUD-53): the buffers a
            context holds found without a pass, the lifetime walk due only for a node that can be freed, and the
            mixer's update over the voices and nodes with something to do; test-first, held to the walks they
            replace, its Done a play that costs the same at 8 buffers and at 4,096.
         3. **AUD-52, the worklet's first frame** (ROADMAP_DETAIL.md § AUD-52): the device's place on the context's
            clock from more than one quantum, test-first on a faked read. The report for Chromium is drafted
            (`.scratch/chromium/report-worklet-current-frame-lags.md`, 2026-12-21), its page of plain JS showing
            1,581 of 3,720 quanta lagging while the page connects and disconnects two nodes, none idle and none in
            Firefox: the owner's to file, the tracker not yet searched for a duplicate.
         4. **AUD-30's second part, step 3, virtual voices** (decision 116), which closes AUD-49.
         5. **The loop's times and sfx's on a quiet machine,** with the parameter pool's, the kept order's, the
            fast path's and decision 120's reasons, and for sfx the pool's.

       **At the session of 2026-12-19, its second** (the owner: "lets start the next session"):
       - **Step 0:** kyoten was four docs commits behind and pulled (`01efe07`), and kama-graphics fast-forwarded to
         `5577b6c`; every other checkout was clean and even with its origin, this one's untracked empty `kama.lock` of
         2026-12-15 left as it was. kama-window, kama-gpu and kama-graphics are ahead of kyoten's `.siblings`, which the
         Windows box records. Both pins as they were: kyoten's 0.9.1165, this package's 0.9.1136 (`.scratch/env.sh`).
         CI green on this package's `fbb45e0` and on kyoten's `6c8876b`, all seven jobs, so no gate ran first; the
         native tests in debug were the baseline, 724 cases, none failed, in 18 s.
       - **kama's `dev` on origin, read from `efff8766` to `4a175260`** (0.9.1222 to 0.9.1228, 16 commits): KR-532 is
         still open, KR-576 (a contract's `const fn` handing out a writable handle through a `const` place) and KR-578
         (a handle copied out through a read-only raw pointer) filed and claimed with it, so KAUD-22 stands and the
         package stays on 0.9.1136. None of the rest touches a KAUD entry: KR-567 (a composite built in place for a
         `const ref` parameter dropped at the statement's end), KR-596 (a fallible base constructor in a fallible
         derived one), the `?:` and lock-guard fixes, std's JSON reader.
       - **AUD-30's second part laid out, voices first, and decided by the owner** (decisions 114 to 116, `b23c095`;
         RESEARCH.md § 24, the peers read at source): thirteen steps in ROADMAP_DETAIL.md § AUD-30, every planned or
         partial `sfx` row placed; AUD-50 first, a buffer source that starts again in place (decision 115); then the
         voice pool, its question asked first; then virtual voices past the 64 real ones and below −60 dB, 512 in all,
         back from their elapsed time (decision 116), which close AUD-49. The owner took every recommendation.
       - **AUD-50's step 1 built, test-first** (decision 115, its rules settled in the build and recorded there): a
         buffer source starts again once an update has read its end, played out or stopped, and begins afresh; its
         buffer is set whenever it is not playing. The program side counts its starts, the audio side its cues, and the
         snapshot's row names the start its playhead belongs to, so a source started again reads no position until its
         new start lands; the events carry no count, since a start again waits for the last end to be read. On the
         audio side the cue makes an ended source anew, so the start's rule is a first start's.
         - **Its cases:** the `source-restart` cases, 8: seven seen red against the build before it, which refused every
           start again, and the eighth against the step's first engine, which took a start of any ended source and so
           a forged start with no cue; the buffer's set amended, red first, its second set before the start refused;
           and the page route's one, read on both routes. 27 mutations: 22 caught, 21 as first written and one after the
           slot taken again's case was sharpened, its second source started, and 5 shown equivalent (SPEC.md § Proved
           by mutation, A source that starts again). 733 cases natively in debug, 713 on wasm under node.
         - **What reading the gates found:** the step's first engine took a start of any ended source, clearing its
           end, stop and fade in the start, so a start forged with no cue, which no call sends, replayed the last
           playback. The cue now makes an ended source anew and the start's rule is Web Audio's one start; the eighth
           case holds it, red first against that engine. A mutation naming a local as the `Made` arm's binding of the
           kind passed `kama check` and failed in clang: KAUD-23, reproduced on 0.9.1136, 0.9.1165 and 0.9.1230.
         - **Its records, each with its reason:** a node row 1,741 B in stereo (1,713 on wasm32) and a chunk 240, the
           start's 24 in the snapshot's three copies and each side's count 8; the rest 7,556 (6,792) and a context at
           the defaults 2,780,036 (2,726,024); the loop's and sfx's contexts 56,472 B more on each leg, 2,779,524 and
           2,725,512, to the byte what 1,670 rows of 24 and 2,049 counts of 8 make, sfx's mixer and buffers unchanged.
           The web code 159 to 627 B more a route, each measured at this code: the loop's page route 146,304 B,
           page-no-wav 144,700 and isolated 101,307; sfx's page 161,751 and isolated 116,931. FEATURES' 146.3 KB ·
           2.73 MB and 161.8 KB · 2.75 MB, the sound tier 15.4 KB more than the loop's, WAV's 1.6 KB (1,604 B, where
           it was 1,429: WAV's code unchanged, the difference of two compressed builds), and the start again's row
           built. CI's Linux job counts the render's
           instructions after the push.
       - **CI on `183de39`** (run 50572452451): still running at the session's end, every job inside the gate at
         03:06 UTC; the next session reads it first. The docs commit after it changes `AGENTS.audio.md` alone, which
         starts no run, so this run is not cancelled.
       - **Next:**
         1. **CI first:** read the run on `183de39` if this entry does not give its end, and fix a red leg before
            anything else. Linux's job counts the render's instructions a second of audio, the loop's and sfx's, which no
            machine here can count: a raise is recorded from that job's line, with this step's reason (every node row's
            snapshot copy 8 B wider, and a cue that makes an ended source anew).
         2. **AUD-30's second part, step 2, the voice pool** (AUD-50's Done; ROADMAP_DETAIL.md § AUD-30, the second
            part's step 2 and its first question), laid out and asked before any code. Today each play makes its
            source, its gain and, placed, its panner, and feeds its sound's bus (`VoiceRow.make`, `src/sound/mixer.kama`
            lines 190 to 220; `placedInto`, line 366; `Bus.feed`, `src/sound/bus.kama` line 213), and its end frees them,
            so every play and every end marks the render's order due (SPEC.md § The render's order: 27 to 50 µs at 1,024
            nodes, 172 to 244 µs at 4,096). A chain wired once at the mixer's make must still reach the bus its sound
            names, panned or not as its play is placed. The question: how, with each option's mechanism and data path,
            what FMOD's channel pool and channel groups, Wwise's voices and busses and miniaudio's node graph do, read at
            source, whether it is a stopgap, and what `examples/sfx`'s scene measures for it: the plays and ends a
            second that mark the order due today, and the search's cost they add. The source's half is built
            (`183de39`): a play is then a set, a cue and a start on a chain that is already there.
         3. **The loop's times re-recorded on a quiet machine,** with the pool's reason, owed since 2026-12-19: this
            Mac was busy with kama's own session both times (a load of 6 to 23).

       **At the session of 2026-12-19** (the owner: "lets start the next session"):
       - **Step 0:** every repository was clean and even with its origin, kyoten, the four packages, this one, fps and
         vr; the packages one CI-only commit past kyoten's `.siblings`, as the Linux box's readying left them. Both pins
         as they were: kyoten's 0.9.1165, this package's 0.9.1136 (`.scratch/env.sh`). kyoten's CI on `15f87f8`, its
         newest code, was green, so the Mac had no kyoten failure to take. This package's CI on `df61a08` was red on
         macOS alone, the session's first work; on `0fabc79`, which changed no code, it was green on every leg, the
         same hitched run passing on the old guard, as on `fc844cf`.
       - **kama's `dev` on origin, read from `e036d66b` to `efff8766`** (about 0.9.1185 to 0.9.1222): KR-532 is not
         done, so KAUD-22 stands and the package stays on 0.9.1136. KAUD-21 is fixed upstream as KR-528 (0.9.1186): a
         build whose ENVIRONMENT is `worklet` alone packs no file. 0.9.1220 turned memory growth on in every wasm build,
         and 0.9.1222 keeps a worklet build's memory fixed, its growth KR-575, to be measured in a real AudioWorklet;
         both are read again at the move. None of the rest touches a KAUD entry: fibers and isolates (KR-502's step 2),
         locks in one `borrow`, `foreach` temporaries, a `do … while`'s condition, deflate's preset dictionary.
       - **CI's macOS red, fixed** (decision 112; RESEARCH.md § 20.5): `sfx live --hitch 200` in Firefox on its mock,
         on the isolated route at release, its latest play 4,736 frames late under the guard's 4,800. Reproduced on a
         copy of the example printing each acting tick's wall time and playheads and each cue's (`.scratch/aud30-hitch/`):
         at rest the mock ran at 0.89 of real time, its latest play 16,512 frames late; under the utility QoS clamp, the
         runner's pace, at 0.24 to 0.25, the latest 4,736 to 6,144, under 4,800 in 2 runs of 8, in CI's words. Every play
         of 13 runs, every leg, landed at least its update's step late. The owner took the guard held on the context's
         own clock, asking "what is the production grade answer? is that option 1?": it is.
         - **Built test-first:** `hitchHeld` takes each update's wall time and each cue's made-at playhead, its
           update's, and its start, and holds the frames that could make cues at least the hitch apart and each play at
           least its update's step late, the scene printing what the run made. Every live run holds it first on crafted
           runs, the playheads of a run at the runner's pace: taken, red first against the floor of half the hitch in
           CI's words; and refused with every frame 10 ms apart, its first two or its last two 199 ms apart, none
           recorded, or its first or its last cue made a quantum early, each red first against a stub. The gate holds
           the crafted cases' line in every live run and the guard's summary in every hitched one.
         - **Its proof:** 22 mutations, 21 caught and one of the checks themselves (G14: the made-at playhead recorded as
           the cue's scripted frame, which every correct run passes, since a cue is made only once the playhead has
           passed it), after two sharpenings: the hiccup put at the first gap and at the last in two cases, and the
           run's summary printed by the scene alone (SPEC.md § Proved by mutation).
         - **Its runs:** natively, the package's 697 cases in debug, and `sfx live` and `live --hitch 200` in debug
           and at release with `offline` (its latest play 19,712 frames late, its least step 9,216); on the web at
           release, both routes, in Firefox and Chrome for Testing, hitched and not, and Firefox's isolated route
           hitched once more at the runner's pace (its latest play 5,248 frames late, its least step 2,304), all
           green, no browser left running. The batch before the last sharpening ran that one three times, one run's
           latest play 4,480 frames late, which the old guard would have refused.
         - **Its web size:** `Scene.madeAt` reaches the player's build, so sfx's records were written with that reason:
           the page route 159,887 B (+114), the isolated 115,753 B (+5), each first measured at `HEAD` in a worktree,
           which matched the old records to the byte; FEATURES.md's 14 rows read 159.9 KB.
       - **AUD-49 decided by the owner** (decision 113): a source's playhead read in seconds of its buffer from the
         snapshot, `playbackPosition()` and `Mixer.position(voice:)`; `pause(when:, fade:)` and `resume(when:, fade:)`,
         faded as `stopWithFade` from where the command lands; one clock, a stop at its time paused or not. The second
         and the third were asked "is option 1 the production answer?": each is. Its steps are in ROADMAP_DETAIL.md
         § AUD-49.
       - **CI** on `4506bd1`, this session's two code commits (`5c59dfb`, `4506bd1`) in one run: macOS green (52 min),
         its hitched runs held by decision 112's guard, and Windows green; Linux red on one count, sfx's render 79,299,811
         instructions a second of audio, 311 over its record (0.00039 %), the scene's `madeAt`, which no machine here can
         count: recorded from that job's line in `8a2ef44`, its median written for each of its three runs, since an
         annotation gives no more.
       - **AUD-49's step 1 built, test-first** (decision 113): each buffer source's playhead in its snapshot row, in its
         buffer's frames after the quantum, so at the instant `currentTime()` names; a NaN in every other row and a
         source not placed in its buffer, a node's make clearing its slot's playback. `playbackPosition()` and
         `Mixer.position(voice:)` read it in seconds of the buffer's time, held between the buffer's start and its end,
         `None` until placed; on the page route a playing source's row is posted each quantum it moves.
         - **Its cases:** the `playhead` cases, 7, the first six seen red against a stub answering none; the page
           route's two, the read on both routes and a playing source's posts, and the voices' one, each seen red against
           the far side's old compare or the mixer's stub; and three written for the mutations: a slot taken again, an
           end overshot at a rate of 1.5, and a voice's slot serving the next play. 19 mutations, all caught, 17 as
           first written, two after sharpening: the read on both routes wraps a loop, which a far side posting only a
           growing playhead missed, and the taken slot's first source is held three quanta, so every copy of the
           snapshot names it (SPEC.md § Proved by mutation, A source's playhead).
         - **Its records, each with its reason:** a node row 1,677 B in stereo (1,649 on wasm32) and a chunk 216, the
           playhead's 24 in the snapshot's three copies; a context at the defaults 2,698,964 B (2,644,952), and the
           loop's and sfx's contexts 40,080 B more on each leg, 2,698,452 and 2,644,440, to the byte what 1,670 rows of
           24 make; the web code 12 to 217 B more on each route, the loop's page route 144,329 B and sfx's 160,008;
           FEATURES' 144.3 KB · 2.64 MB and 160.0 KB · 2.67 MB, and the playhead's row partial. CI's Linux job counts
           the render's instructions, which no machine here can, so its raise is read from that job after the push, as
           each before.
         - **Its runs:** natively in debug, the package's 707 cases; on wasm under node in debug, 687, the wasm32
           records among them; `kama check` on the package and both examples; check-features and check-roadmap.
       - **CI on `febe8fd`** (`a107f4a`'s code): Linux red on the render's instructions, the loop's 17,271,624 a second
         of audio (13,125 more, 0.08 %) and sfx's 79,332,302 (32,491 more, 0.04 %), each held node's row staging its
         playhead each quantum, recorded from that job's lines; and Linux and Windows red on the loop's page route,
         144,329 B of web code, 57 over the record. **The web size was mine:** I measured the five routes before the
         commit's last two changes to the code and wrote those records, and quoted their growth against Linux's records,
         which is where "79 to 350 B" came from. Measured again here at the commit, each route matched CI's Linux job to
         the byte, so the Mac and Linux build the same web code, and each route's record took a new entry from that
         measure with that reason, four of the five lower and the loop's page route 57 B higher (`a852fe3`). Measured at
         the same commit on the same host, the step's growth is 12 to 217 B. FEATURES' WAV row then read 1.5 KB, the
         page route less page-no-wav, 1,518 B where it was 1,394: the page route's wasm 120 B more with the step,
         page-no-wav's 21 B less, a difference of two compressed builds (check-features). Windows' players' "the context
         was refused" lines were there as always (step 0).
       - **CI on `a852fe3`:** green on Linux, Windows and macOS, the two instruction records and the five routes held.
       - **AUD-49's step 2 built, test-first** (decision 113, its rules settled in the build and recorded there): a
         buffer source's `pause(when:, fade:)` and `resume(when:, fade:)`. Each source keeps one ramp, the latest
         call's, which takes over one under way from the level reached or replaces one not begun, as a later stop does;
         a frame at level 0 reads nothing, so the playhead and a `duration` hold and nothing is heard twice; a stop ends
         it paused or not, the two levels multiplied; a pause before its start's frame holds it at its offset; and a
         released source held for good ends and is freed. Two commands of a stop's size, so the page route carries them
         as they are. The mixer's is step 3.
         - **Its cases:** the `pause` cases, 10, each seen red against stubs that took every call and did nothing, and
           the page route's one, read on both routes. 36 mutations: 34 caught, 28 as first written and six after five
           sharpenings, and 2 shown equivalent (SPEC.md § Proved by mutation, A source's pause). Taking a ramp over and
           replacing it coincide for a call made now, so a resume called ahead now lands on a fade under way; a ramp due
           as a later call lands, and one ending as it lands, each have a case; the held start begins between frames, so
           its fraction is seen dropped; and each command is said with its fade and without. 718 cases natively in
           debug, 698 on wasm under node.
         - **Its records, each with its reason:** a node row 1,701 B in stereo (1,673 on wasm32), the player's ramp 24
           with its flag in the loop's padding; the rest 7,404 (6,640) and a context at the defaults 2,723,564
           (2,669,552); the loop's and sfx's contexts 24,600 B more on each leg, 24 B in each of 1,025 slots. The web
           code 592 to 1,447 B more a route: the loop's page route 145,708 B and sfx's 161,343, of which the worklet's
           JS is 713 more, the audio side's engine being in it as well as in the page's wasm. Measured first before the
           last edits to the code's comments and the order of its declarations, every route came out 11 to 156 B lower
           at the code committed, the build carrying the code's lines and order, so each entry was written again from
           that measure before the commit. FEATURES' budgets 145.7 KB · 2.67 MB and 161.3 KB · 2.69 MB, and WAV's 1.4 KB
           still (1,450 B). The render's instructions are CI's Linux job's to count, after the push.
       - **CI on `ae9a835`:** Windows green, and on Linux every route's web code held to its record and sfx's count
         to its own. Linux red on the loop's render, 17,473,383 instructions a second of audio, 201,759 over its record
         (1.17 %). macOS was cancelled by the next push, whose run covers the same code.
       - **That count, explained in a container on this Mac** (aarch64, clang 18.1.3, glibc 2.39, Valgrind 3.22.0;
         `.scratch/aud49/linux`, its `cmp.sh` and `lines.sh`), a second of audio: `a852fe3` 13,072,177, `ae9a835`
         12,310,940, and `ae9a835` with its held frames left out once a quantum 12,067,563. All of it is
         `renderBuffer`'s: step 2 cut the engine's own lines there by 1.6 M and moved 0.86 M to lines the compiler gave
         no source line, a reshuffle of the code that copies the player in and out each quantum, 24 B larger, and tests
         each frame. So it netted 5.8 % less on this toolchain and 1.17 % more on CI's x86_64 with clang 21. The test of
         each frame was the step's own cost, and is gone: the frames a quantum holds are one run, at its start or its
         end, so the render narrows the frames it reads once, in a quantum a ramp crosses, 243,377 less here (2.0 %).
         CI's Linux job counts it on its own toolchain after the push, and the record is written from its line.
       - **AUD-49's step 3 built, test-first** (decision 113, its rules settled in the build and recorded there): the
         mixer's `pause(voice:)` and `resume(voice:)`, its source's at its sound's fade. A paused voice keeps its place,
         a steal weighs it silent, one paused before its start waits for its resume to start, and a refused call
         changes nothing.
         - **Its cases:** 6 `voice pause` cases. Four were seen red against stubs that took every call and did nothing;
           a paused voice holding its place needs no code of the pause's, and the refused call's weighing was written
           after the code, before its mutation. 25 mutations, all caught: the mixer's 16, 13 by the cases as first
           written and 3 by parts written for them before the run, and the 9 of the frames left out (SPEC.md § Proved
           by mutation, A voice's pause). 724 cases natively in debug, 704 on wasm under node.
         - **Its records, each with its reason:** sfx's memory unchanged on both legs, the voice row's flag in its
           padding. The web code: the worklet's JS 32 B less on each page route, the per-frame test gone; the routes moved
           by −219 to +135 B after brotli, the loop's page 145,677 B and sfx's 161,437 B, each measured at this code.
           FEATURES' sfx budgets 161.4 KB · 2.69 MB, WAV's 1.4 KB still (1,429 B).
       - **CI on `fbb45e0`:** Linux green, the loop's render and sfx's held to their records with the held frames left
         out once a quantum, so neither record moves; a green job's count is in its log alone, which needs signing in.
         Windows and macOS green.
       - **Next:** AUD-30's second part with AUD-50, laid out first: its steps from ROADMAP_DETAIL § AUD-30, virtual
         voices among them, which keep a paused voice a steal takes and close AUD-49, and the questions each leaves for
         the owner. And the loop's times re-recorded on a quiet machine, with the pool's reason: this Mac was busy with
         kama's own session again (a load of 3 to 8).

       **At the session of 2026-12-18** (the owner: "lets start the next session"):
       - **Step 0:** kyoten was 20 commits behind and pulled; kama-gpu, kama-graphics, kama-jolt and fps were behind
         and fast-forwarded, every checkout clean. kama-graphics' origin is ahead of kyoten's `.siblings` by the Linux
         box's glTF work, which the Windows box records. Both pins as they were: kyoten's 0.9.1165, this package's
         0.9.1136 (`.scratch/env.sh`). CI on `b9af461` was green on Linux, Windows and macOS, so no gate ran first; the
         native tests in debug were the baseline, 608 cases, none failed, in 27 s. kyoten's CI on `f97f172` was red only
         for a macOS job GitHub never gave a runner, so there was no macOS-only failure to take.
       - **kama's `dev` on origin, read from `68915d9e` to `e036d66b`** (0.9.1175 to about 0.9.1185): KR-532 is still
         at its spike, its next steps the `const` audit's matrix as a guard and its point h, so KAUD-22 stands and the
         package stays on 0.9.1136. KR-551, filed on 2026-12-16 and claimed by the Linux box, closes with KR-532's step
         2: a `const fn` handing out a writable copy of a handle held in a `const` field. The package's `const fn`s that
         copy an `AudioBuffer` out (`Variation.buffer()`, the sound's `bufferAt`) are that shape and are read again at
         the move. None of the rest touches a KAUD entry: `Shared.intoInner()` (0.9.1182), an adapter's member's return
         type (0.9.1181), a `slot` filled only by its `out` (0.9.1177), CRC-32 (0.9.1184).
       - **On 0.9.1165 the package now has three errors, two of them step 2a's** (checked 2026-12-18): the buffer
         source's array, KAUD-22's; `SoundState`'s `FixedArray<Optional<Variation>>`, KAUD-22's shape again, added to its
         entry; and `Sound.make`'s copy of each variation out of the program's `ConstView<Variation>`, which KR-531
         refuses by design, since the copy keeps a writable handle to the samples. That last one is not a kama gap: the
         package answers it at its move, once KR-532 says what a read-only handle a program can keep is.
       - **The seed's default, read at source before it was settled:** Godot's `SceneTree` constructor calls
         `Math::randomize()` (`scene/main/scene_tree.cpp:2092` at `a7f39f70eb`), its docs saying it "is called
         automatically when the project is run", `seed()` fixing it; Unity's `Random` "is randomly initialized at
         startup" from the OS's entropy. FMOD's pages gave no text to the fetch. The two read agree, so a mixer given no
         seed seeds its stream from the OS, a seed given for a run to repeat.
       - **Step 4a, built** (SPEC.md § The picks): `MixerOptions.seed`, an `Optional<uint64>`, the mixer's one stream
         std's `Rng`, `fromSeed` or `fromEntropy`; `PickRule`, `SoundOptions.pick`, `RandomNoRepeat` by default, then
         `Shuffle`, `Sequential` and `Random`, a weight of 0 never played; the stopgap `firstHeard` and its case gone.
         Details settled for the owner to object to:
         - **a mixer given no seed draws one from the OS,** as Godot and Unity do, so a game hears another sequence
           each run; tests and replays give one;
         - **a pick draws once and only where it has a choice,** one draw in [0, 1) times the open weights' total, the
           first open variation whose running sum passes it: a sound of one variation heard, or a sequential one, never
           moves the stream, so adding a plain sound to a program changes no other sound's picks;
         - **a refused play spends its draw and keeps nothing,** where the sound is in its picks kept only at a play
           taken, so a replay of the same calls picks the same and a refusal never moves a sound on. The stream cannot
           be put back, std's `Rng` being move-only with no state to read, and the draw comes before the steal, which
           step 4b's random volume needs;
         - **a shuffle's weights order its round,** a weighted draw among the variations the round has not played, and
           a new round's first pick is never the last round's last, so none plays twice running;
         - **every copy of a sound shares where it is in its picks,** as Godot keeps the last on the resource;
         - **a shuffle's round is a byte a variation, drawn with the sound;** a sound of another rule draws none.
         Red first: the nine `variations` cases against a stub taking the first variation heard and keeping nothing.
         The `sound` sweep now runs for a shuffled sound too, and counts each make's draws, two or three. 35 mutations,
         33 caught, two by a trap, 1 shown equivalent and 1 missed that no case can reach (SPEC.md § Proved by
         mutation, The picks). 616 cases natively in debug and release and 596 on wasm in debug and release, none
         failed, each seed's picks the same on every leg, the OS's seed read under node too.
       - **Step 4b, built** (SPEC.md § The picks): `SoundOptions.randomPitch`, in cents either way, and `randomVolume`,
         in dB either way, both 0 by default; a play's source detuned by the cents it draws, its gain its sound's at the
         dB it draws, and that level the one stealing weighs. Details settled for the owner to object to:
         - **a play draws its variation, then its pitch, then its volume,** from the mixer's one stream;
         - **a spread draws only where it is above 0,** as a pick draws only where it has a choice, so a sound with no
           spread moves no other sound's draws;
         - **the pitch is uniform in cents and the volume uniform in dB,** Godot's log-uniform rate in [1/r, r] and its
           ±dB (RESEARCH.md § 23.1), a step up as likely as the same step down;
         - **a play's level is worked in float64 and rounded once to float32,** the sound's gain times 10^(dB/20);
         - **stealing weighs the play's drawn level, and its voice is heard at it once playing,** so the draws come
           before the steal, as 4a's order has them, and a play drawn quiet can be refused where one drawn loud steals;
         - **a random volume whose loudest level, the gain at the top of its spread, passes a float32 is `Range` at the
           make,** as a gain past it is; a random pitch is bounded only by being finite, since the lower tier clamps a
           buffer source's rate to 1,024 either way.
         Red first: the three new `variations` cases against a stub keeping both spreads and drawing neither. 19
         mutations, 18 caught; the 19th, the level worked in float32, was missed at the case's gain of 0.5, where halving
         is exact either way, and caught once the case moved to 0.3 and fails unless some play's level would differ so.
         A second pass on the cases as they stand caught all 19 (SPEC.md § Proved by mutation, A play's pitch and
         volume). 619 cases natively in debug and release and 599 on wasm in debug and release, none failed.
       - **Step 4c, built** (SPEC.md § Limits and stealing): `StealRule::Oldest`, a sound at its limit taking its own
         oldest voice however loud, as FMOD's Oldest and Unreal's StopOldest take theirs (RESEARCH.md § 23.3); and the
         case step 3 owed, a sound at its limit by `Quietest` whose play draws quieter than each of its own voices,
         `TooManyVoices`. One detail settled for the owner to object to: **`Oldest` never refuses a play,** taking the
         oldest whatever the levels drawn, as the peers' rule does, its age step 3's, the play's order; a sound whose
         quiet plays should give way keeps `Quietest`.
         Red first: `ownLimitOldest` against a stub taking a sound's own voice by `Oldest` as `Quietest` does.
         `ownLimitQuietestDrawn`, green on the rule step 3 built, was proved by mutation with it, and step 3's one
         equivalent mutation, a sound at its limit by `Quietest` always taking its own least important voice, is now
         caught by its refusal. `ownLimitOldest` plays five times in a mixer of four, since a slot freed is reused
         after every slot freed before it: only then does a newer voice hold a lower slot than an older one, and two of
         the mutations, a rule taking the first of its voices in slot order, are caught at the fifth play alone. 16
         mutations, all caught (SPEC.md § Proved by mutation, `Oldest`). 621 cases natively in debug and release and
         601 on wasm in debug and release, none failed.
       - **AUD-47 laid out and decided** (decision 108): read from the code, each call's frame travelling in its command
         and both sides' timelines kept alike by it (decision 42), a flush landing whole in one quantum; and from the
         peers, Tone.js's `Param` read at source today (`main`), Unreal's and FMOD's fade calls from their manuals. Four
         questions, the owner choosing each as recommended, the first once asked "is that the production answer?" and
         answered with the engines' calls: a change from now starts where it lands, it replaces the parameter's later
         events, each parameter keeps a smoothing time, 0 by default, and Web Audio's timed calls keep Web Audio's rule.
       - **AUD-47's build, laid out from the code** (decision 108; details settled for the owner to object to):
         - **why the frame must come back, not be guessed:** the program side's copy of a timeline is exact (decision
           42), and a change from now reshapes it where it lands, a hold there cutting later events and cutting a curve
           short. Mirrored at the program's own playhead instead, it would count one event fewer than the audio side for
           the quantum it lands in, and drop events before the audio side does, its frames running ahead by the
           lateness, which breaks decision 42's "never fewer";
         - **the landing comes back in the snapshot:** the audio side counts the changes from now it applies, and the
           snapshot carries the last four quanta that applied any, each the count through it and its first frame. A
           snapshot is the latest's, so nothing is queued, and no report on the way back grows: an `Event` stays 16
           bytes. A flush holds back while four flushes holding a change from now have not been placed, as a full ring
           holds commands back, so four always reach the program side; with one flush and one read an update, at most
           two are ever unplaced;
         - **the program side applies a parameter's calls in order:** a change from now on a parameter, and every call
           on it after it, wait in its order, counted as the events they may add, until the change's landing is read,
           and are then applied to the copy at their frames, as the audio side applied them. A call's own checks are made
           at the call; a curve on a parameter whose change from now has not landed, or a timed call on one that holds a
           curve, is `InvalidState`, since whether it overlaps depends on where the change lands, and every other call is
           taken;
         - **its parts, each test-first:** the landing and the program side's order, with the hold from now, the
           simplest change from now; then the ramps and the target from now; then the smoothing time; then the records.
       - **AUD-47's first part, built** (decision 108; details settled for the owner to object to; SPEC.md § Parameters,
         A change from now):
         - **the first change from now is the hold,** `AudioParam.cancelAndHold()` with no time, `HoldNow(node, param)` on
           the wire, held at the first frame of the quantum its command lands in. The ramps and the target from now are the
           second part;
         - **the landings:** the audio side counts the changes from now it applies, and the snapshot's header carries the
           last four quanta that applied any, each the count through it and its first frame (`Landings`, 64 bytes). The
           program side numbers its changes from 1 in the order it sends them, and change k landed at the first of the four
           whose count reaches k;
         - **a call behind a change from now waits as a point of the pool,** kept, not yet in the timeline, chained after
           the parameter's earlier waiting calls (`Current.waits`), so what it may add is counted while it waits: a cancel
           and a timed hold one each, and a hold from now one, for the set a hold may add. `Timelines.add` is now `keep`,
           then `place`. At each update `settle()` places them as the audio side applied them, up to the first change from
           now the landings do not hold;
         - **a ramp behind a change from now always sends its anchor,** `Anchor` naming the ramp's frame, and each side
           judges it where the change landed by `Timelines.bare`, the rule the immediate path already had: no event at or
           before the ramp, or a target begun by the anchor's frame;
         - **until a change lands, a curve on its parameter is `InvalidState`,** and so is an event on one that holds a
           curve, since whether either overlaps depends on where the change lands; every other call is taken;
         - **the flush holds back at its first change from now while the oldest of the last four flushes that staged one is
           unplaced,** reading the backlog in place (`Backlog.at`), staging at most what it read (`Backlog.stageSome`),
           and counting only the changes it stages. With one flush and one read an update, at most two are ever unplaced;
         - **a node freed lets its waiting calls go** with its events, the way back read before the snapshot is taken;
         - **its cost:** 8 bytes a parameter, so a node row 16 more (1,589 natively, 1,561 on wasm32) and a chunk of the
           pool 16 (176), and 416 bytes a context; 27,040 B more at the defaults on both pointer widths (`cost.json`
           re-recorded). The loop's web code 142,411 B on the page route, 2,351 more after brotli, 10,258 B raw on its
           wasm, counted function by function in builds keeping their names (`--cc` a wrapper adding emcc's
           `--profiling-funcs`): the program side's placing alone 3,967 (`web-size.json` re-recorded on each route, with
           the functions). Folding `place`'s two placements into one saved 649 B raw and was not kept, the code as the
           mutations proved it. FEATURES' loop budgets 142.4 KB and 2.52 MB, WAV's 1.3 KB, the node rows' share 63.2 %,
           stale since the pool (decision 105);
         - **its proof:** 11 `landing` cases, the first four red first against a stub that held at the program's
           playhead, and two backlog cases. 50 mutations, 45 caught (one by a hang), 1 shown equivalent, and 4 caught once
           their cases were sharpened, with the backlog's two in a second pass (SPEC.md § Proved by mutation, A change from
           now). 634 cases natively in debug and release, 614 on wasm in debug and release, none failed;
         - **CI on `3e7277d`:** Linux and Windows green; macOS cancelled, GitHub never giving its job a runner ("not
           acquired"), so nothing to fix.
       - **AUD-47's second part, built** (decision 108; details settled for the owner to object to; SPEC.md § Parameters,
         A change from now):
         - **the names are Web Audio's without "AtTime",** `linearRampToValue(value:, duration:)`,
           `exponentialRampToValue(value:, duration:)` and `setTarget(target:, timeConstant:)`, a duration in seconds
           where Web Audio's call takes an end time; `RampNow(node, frames, value, param, exponential)` and
           `TargetNow(node, value, constant, param)` on the wire, a command still 40 bytes;
         - **each is a hold from now, then its timed call where the hold landed,** on both sides alike: a ramp runs from the
           event the hold left at that frame, a ramp it cut short, a curve's end or a set, or else from a set of the value
           there, which each side adds (`Timelines.startsAt`), to its value its frames on; a target begins at that frame,
           from the value held there;
         - **a ramp or a target from now waits as two points of the pool,** its number and its own, so what it may add is
           counted while it waits: the set where it lands and its own event. With one event free it is `TooManyEvents`,
           where a hold from now is taken, and the audio side never needs a third, the set the hold leaves being the
           ramp's start;
         - **a duration of 0 steps,** the cursor passing a ramp that ends where it starts, so it needs no rule of its own,
           and a target with a time constant of 0 steps, as Web Audio's does;
         - **a ramp from now whose end passes 2^51 frames from the playhead the program last read is `Range`,** as a timed
           ramp's end past it is;
         - **its cost:** no byte more of memory, a command still 40 bytes and each point one of the pool (`loop cost`
           natively at its record). The loop's web code 142,980 B on the page route, 569 more after brotli, 1,797 B raw
           on its wasm and 510 on its worklet's instance, counted function by function: the program side's placing 979 B
           more, `Timelines.startsAt` 154, `setKind` now out of line 134, the render quantum 432, and 95 in the player's
           tick, laid out anew (`web-size.json` re-recorded on each route). FEATURES' loop budgets 143.0 KB, WAV's 1.4 KB;
         - **its proof:** 10 more `landing` cases, the first seven red first against a stub that held, then made the timed
           call, at the program's playhead, and four flushes of ramps and targets from now holding a fifth back. 47
           mutations, 38 caught, 3 shown equivalent, and 6 caught once their cases were sharpened, in a second pass
           (SPEC.md § Proved by mutation, The ramps and the target from now). 644 cases natively in debug and release, 624
           on wasm in debug and release, none failed;
         - **CI on `aef8bca`:** Windows green; Linux red on the loop's instruction count alone, 19 more a quantum on CI's
           x86_64, re-recorded with its reason in `8ea4453` (14 a quantum in a container on this Mac: the snapshot's
           landings copied each quantum, 10, and the render's test of whether a change from now was applied, 4); macOS
           cancelled by that push. On `8ea4453` Linux green.
       - **AUD-47's third part, built** (decision 108; details settled for the owner to object to; SPEC.md § Parameters,
         A change from now):
         - **the names:** `AudioParam.smoothingTime()` and `setSmoothingTime(smoothingTime:)`, in seconds, as the
           panner's attributes are set (`setRefDistance(refDistance:)`); above 0, `setValue` is
           `linearRampToValue(value, smoothingTime())`, refused where that is;
         - **it lives on the program side alone,** 8 bytes a parameter, since the ramp from now carries its frames: the
           audio side holds nothing new, and setting it sends nothing and changes no event, a glide under way keeping its
           own. Decision 108's cost line named a smoothing time on each side; one is enough;
         - **`value()` reads the glide as rendered,** never its end before it is reached: a smoothed set sets no
           `[[current value]]`, as no ramp does, where Web Audio's setter, kept at a smoothing time of 0, sets it at once;
         - **every smoothed set is a ramp from now,** before a node starts or a context runs too, so a program sets a
           node's first value in its options, or before its smoothing time;
         - **a node's make sets its parameters' smoothing times to 0,** whatever node the row held, and a context's make
           every parameter's, the listener's among them;
         - **its cost:** 8 bytes a parameter, so a node row 16 more (1,605 natively, 1,577 on wasm32), a chunk of the pool
           16 (192), and 96 bytes a context, the destination's and the listener's twelve; 26,720 B more at the defaults on
           both pointer widths, 2,600,980 B natively and 2,546,984 on wasm (`cost.json` re-recorded, the node rows' share
           still 63.2 %). The loop's web code 143,393 B on the page route, 413 more after brotli, all of it its wasm,
           2,056 B raw: the player's tick 1,956, where the loop sets its gain with `setValue`, the smoothed branch's ramp
           from now inlined into it, and a node's make 86 net. The worklet's instance did not move (`web-size.json`
           re-recorded on each route). FEATURES' loop budgets 143.4 KB and 2.55 MB, WAV's 1.5 KB;
         - **its proof:** 5 more `landing` cases, the first four red first against a stub that kept no smoothing time,
           with the capacities' cases of a node row and a chunk raised to their new bytes; the context's bytes besides
           its rows, 96 more, held once the code measured the sum the case was written to. 17 mutations, 11 caught, and 6
           caught once their cases were sharpened, in a second pass: a context of one node row, since the destination's
           slot comes besides `nodeCapacity`; the tests' poisoned memory for the listener's parameters; and a panner's
           positionZ for a parameter past a node's own two (SPEC.md § Proved by mutation, The smoothing time). 649 cases
           natively in debug and release, 629 on wasm in debug and release, none failed.
       - **AUD-47's records:** FEATURES' row "A change from where it lands" names its test `landing`, the name its 26
         cases print, where it named `param-landing`, so they hold it once it is marked. Its three rungs are built, and
         it stays `planned` until sfx, its example, measures its budget (step 7), as the rows of steps 1 to 4 do; AUD-47
         is done when AUD-30's buses, ducking and emitters change through it (ROADMAP_DETAIL.md § AUD-47).
       - **Step 5's question, asked and decided** (decision 109): a bus's level, the master's included, glides over 10
         ms by default, each bus able to set its own, 0 included. Asked with the peers read at source (RESEARCH.md §
         23.6): Godot ramps a player's volume over its 11 ms mix step and steps a bus's, Wwise ramps every input across
         its 21 ms frame, FMOD Core over 64 samples, and miniaudio not at all. The owner took the recommendation.
       - **Step 5's first part, built** (SPEC.md § Buses): `Bus.make(mixer:, parent:, options:)`, a counted resource made
         through `SoundMixer`, a `GainNode` into its parent's; the mixer's master a `Bus` too (`master()`), its node into
         the destination; `BusOptions`' gain (1) and smoothing time (10 ms, decision 109); `gain()`, `setGain(gain:)`,
         `smoothingTime()` and `setSmoothingTime(smoothingTime:)`, a change being the parameter's smoothed `setValue`
         (AUD-47's third part); `Sound.setBus(bus:)`; `MixerOptions.busCapacity` (64) and `AudioError::TooManyBuses`.
         `SoundMixer` gains `masterFor(key:)` and `gainFor(key:)`, and the upper tier's range check moves to `audio::mix`
         (`inRange`), which the sound and the bus share. SPEC.md's modules table gains `Bus` and `BusOptions`, and
         `StealRule` and `PickRule`, which steps 3 and 4 left out of it. Details settled for the owner to object to:
         - **a bus is made under a parent named at its make,** the master reached by `master()`: one way to make one, as
           FMOD's `createChannelGroup` puts a group under the master until it is added elsewhere and a Godot bus sends to
           Master until it names another. No bus moves to another parent until a game asks;
         - **a bus holds its node and its shared state side by side,** the state holding its parent, so a voice holding
           its bus keeps every bus above it, and a bus the program drops plays its voices out;
         - **a bus's state is drawn before its node is made, and the master's with the mixer's own,** so a refusal for
           memory leaves the graph as it was. Built node-first at first, the memory case's sweep ran a context of two
           rows out of rows, each refusal leaving a node for the audio side to free;
         - **`busCapacity` counts the buses under the master, from 0,** the master holding no place: 64 by default, as
           `voiceCapacity` is; one below 0 is `NotSupported`;
         - **a sound's bus is the sound's,** set by `setBus`, as Godot's player's `bus` and Unity's source's output group
           are: every copy shares it, its next plays take it, and the voices playing keep theirs. A `SoundOptions` is a
           value and cannot hold a counted bus;
         - **a bus made at a level is heard at it from its first frame:** its level set before its smoothing time.
         Stealing does not yet weigh a bus's level: decision 103's "heard" gains it in the second part.
       - **Its proof:** 11 `buses` cases (`tests/src/bus_tests.kama`), red first against a stub whose `Bus.make`
         answered its parent and whose sets kept nothing; then the memory case moved to a context of two rows, with a
         sweep of the mixer's make there, and the graph case gained the refusals' order and a set refused by a full ring
         and backlog. 41 mutations, all caught on the first pass; step 2b's equivalent, a voice's gain into the
         destination past the master, run again and caught (SPEC.md § Proved by mutation, Buses). 660 cases natively in
         debug and release and 640 on wasm in debug and release, none failed.
       - **Its cost:** `AudioError`'s new text alone reaches the loop's web code, which links no `audio::sound`: 256 B
         more of the wasm's data raw, the only change past `__wasm_init_memory`'s 27 B less, counted function by
         function on the isolated build; the JS's two numbers naming where the data ends move with it, and the worklet's
         instance did not. After brotli 30 B more on the page route (143,423 B), 96 without WAV and 204 isolated, each
         re-recorded with that reason; FEATURES' WAV 1.4 KB. The context's memory did not move.
       - **CI:** 8c3fd4d's run, docs alone, was cancelled by 978c8f6's push (step 5's first part), whose Linux and
         Windows jobs were running and macOS's queued at the second part's commit.
       - **Step 5's second part, built** (SPEC.md § Limits and stealing, § Buses): a voice is heard through its buses
         when a mixer steals, decision 103's "heard": its level times its bus's and each parent's up to the master's, as
         last set, multiplied from the master down in float32 (`Bus.heard(key:)`), as FMOD's audibility counts its
         channel groups'. `VoiceRow.loudness()` reads it at each call, so a level set since a play counts, and a play is
         weighed the same through its sound's bus. Settled for the owner to object to: **the master's level counts,**
         as heard: it weighs every voice alike, and at 0 hears each at 0, so the oldest goes; and **a bus's level as
         last set, not as its glide has reached,** the level the program chose.
       - **Its proof:** 5 more `buses` cases, 16 in all; four red first against the first part's code, which weighed a
         voice by its own level alone, and the fifth, the master at 0, green on it, where every voice weighs alike,
         proved by mutation with them. 7 mutations, all caught, the runner taught to apply a mutation of two edits (SPEC.md
         § Proved by mutation, Buses' weight in a steal). 665 cases natively in debug, none failed.
       - **Its cost:** none to the loop, which links no `audio::sound`.
       - **Step 6's question, asked and decided** (decision 110): the mixer moves the listener, its moves recorded and
         applied at the next update with the emitters', gliding over 10 ms by default, and the steal weighing it where it
         was set. Asked first as a choice between the mixer's calls and the context's `AudioListener`; the owner asked
         whether the first was the production answer and what the others do, and the peers were read at source
         (RESEARCH.md § 23.7): FMOD Studio's `setListenerAttributes` passes the listener to FMOD Core, whose own call tells
         Studio's users not to use it; miniaudio's engine moves its own; Wwise positions its listener as any game object;
         Unity, Godot and Unreal hear from the camera. The owner took the recommendation.
       - **Step 6's first part, built** (SPEC.md § Emitters and the listener): `Emitter.make(mixer:, options:)`, a counted
         resource made through `SoundMixer`, with `EmitterOptions`' position (0, 0, 0) and smoothing time (10 ms),
         `positionX()` to `positionZ()`, `setPosition(x:, y:, z:)`, `smoothingTime()` and `setSmoothingTime(smoothingTime:)`;
         a sound's `placed` and its panner's distance settings in `SoundOptions`; `playAt(sound:, emitter:)` and
         `playAtPosition(sound:, x:, y:, z:)`, a placed voice's gain into a `PannerNode` of its own and that into its bus;
         the mixer's listener (decision 110), `setListenerPosition`, `setListenerOrientation`, its nine getters and its
         smoothing time; `MixerOptions.emitterCapacity` (1,024) and `AudioError::TooManyEmitters`. `audio::mix` gains
         `EmitterPlace`, `finite` and `countable`. FEATURES gains the upper tier's row "Emitters and placed plays", its
         test `emitters`, the name its cases print, `planned` until sfx measures it (step 7), as the rows of steps 1 to 5
         are; the spatial rows `emitter` and `listener` stay the lower tier's panner and listener. Details settled for
         the owner to object to:
         - **a sound is unplaced until made placed,** `placed` false by default, as FMOD's, Unreal's, Unity's and Wwise's
           are until made 3D, and a sound's setting decides: a placed sound played by `play` plays unplaced, as
           Unreal's `PlaySound2D` plays any sound, and an unplaced one played at a place plays unplaced, the place
           unused. A play at an emitter of another mixer is refused whether the sound is placed or not, so a program's
           mistake shows the first time;
         - **the distance settings are the panner's own,** Web Audio's names and defaults (inverse, 1, 10,000, 1), set
           on the sound, as Godot's `AudioStreamPlayer3D` and Unity's `AudioSource` hold theirs; the panning model
           and the cones stay the panner's defaults, equal power and none, until the panner has the others (HRTF's rungs,
           AUD-15 to AUD-18, and the cones' row);
         - **a voice holds where its emitter was last set,** `EmitterPlace` shared between the emitter and its voices, so
           an emitter dropped while its voices play frees its place in the mixer at once and its voices play out where
           it was, as FMOD Studio's event instance released plays out where it was last set;
         - **an emitter moves its voices over its own smoothing time,** 10 ms by default, decision 110's for the
           listener, each coordinate that moved by the panner's smoothed `setValue` (AUD-47), and its smoothing time
           counted against the context's rate, as the graph counts it, so a time the graph would refuse is refused at the
           call;
         - **`emitterCapacity` counts the emitters held, from 0,** 1,024 by default, as `soundCapacity`: a game holds
           a place for each thing that may sound, many more than it plays at once; one below 0 is `NotSupported`;
         - **the mixer's record of the listener starts from the context's,** each parameter's `value()` at the make, and
           sends a value only once one is set apart from it, so a program's own schedule on the context's listener before
           a mixer is made plays on;
         - **a move the graph refuses is tried again,** the emitter's and the listener's record of what was sent moved
           only when the set was taken.
       - **Its proof:** 12 `emitters` cases (`tests/src/emitter_tests.kama`), each placed voice held, every frame, to a
         panner made by hand given the same calls at the same updates. Ten red first against a stub whose emitters and
         listener kept nothing, whose placed plays played unplaced and which refused nothing; the unplaced plays and the
         memory green on it. 68 mutations, 65 caught, 2 more once their cases were sharpened, a play's position checked
         first and a panner's `refDistance` not the default, and 1 shown equivalent until step 6's second part read it,
         a voice's place as made not kept, which an update re-sends as a glide to where the panner is, caught there
         (SPEC.md § Proved by mutation, Emitters and the listener). 677 cases natively in debug, none failed.
       - **Its cost:** as step 5's first part's, `AudioError`'s new text alone reaches the loop's web code, which links no
         `audio::sound`: 416 B more of the wasm's data raw and 4 B of its code, two addresses of the data, counted
         function by function on the isolated build; the JS's numbers naming where the data ends move with it, and the
         worklet's instance did not. After brotli 169 B more on the page route (143,592 B), 42 without WAV and 172
         isolated, each re-recorded with that reason; FEATURES' loop budgets 143.6 KB, and WAV's 1.5 KB, its own code
         unmoved, the same text compressing apart in the two builds. The context's memory did not move. A placed voice
         holds a panner, whose parameters a glide keeps computing each frame rather than once a quantum: step 7 measures
         it.
       - **Step 6's second part, built** (SPEC.md § Limits and stealing, § Emitters and the listener, § The panner's
         render): a placed voice is heard, for a steal, at its level through its buses times the gain its sound's
         distance settings give at its distance from the listener, each where it was last set (decision 110), and a
         placed play the same where it is played; `StealRule::Farthest` takes a sound's farthest voice; and the lower
         tier's `distanceGain(model:, distance:, refDistance:, maxDistance:, rolloffFactor:)` answers the panner's
         distance gain, so the upper tier weighs it on the public API alone (decision 2), its formula the graph's own.
         Details settled for the owner to object to:
         - **an unplaced voice is at the listener,** weighed at its level and, under `Farthest`, at a distance of 0, the
           nearest, whatever place its play was given, as its setting makes it heard;
         - **`Farthest` weighs the play,** as `Quietest` does: a play farther than each of its sound's voices is
           `TooManyVoices`, so a far shot never takes a near one's place. Neither FMOD's Furthest nor Unreal's
           StopFarthestThenOldest says in its text whether the new sound is weighed (RESEARCH.md § 23.3); among voices as
           far the oldest goes, Unreal's tie rule;
         - **the distance is worked in float64** from the float32 places, and the gain from the sound's settings as set,
           where the render rounds them to float32: the steal's order, not a sample.
       - **Its proof:** 9 more `emitters` cases, 21 in all, and a `distance` case for `distanceGain`, each held to the
         reference and a panner's render; eight and the `distance` case red first against a stub that weighed no
         distance, took the oldest under `Farthest` and answered 1, two once their plays were reordered so the stub's
         oldest was not the voice due. 35 mutations, 30 caught on the first pass, and 5 once their cases were sharpened,
         the listener moved along each axis, a tie whose newer voice holds the earlier slot, and a ninth case for the
         frame's starts in a context of one buffer, all 35 run again on them; step 6's first part's equivalent caught
         (SPEC.md § Proved by mutation, The distance in a steal). 687 cases natively in debug, none failed.
       - **Its cost:** none to the loop, which links neither `audio::sound` nor `distanceGain`: its web code the same to
         the byte on each route. A steal walks the mixer's voices as before, each placed voice's distance worked for its
         weight, and a limited sound's own again for `Farthest`'s, a square root each.
       - **Step 7's question, asked and decided** (decision 111): the audio side reports the frame each source started
         on, an event on the way back beside `Ended`, and the mixer answers it for each voice, so `examples/sfx`'s live
         runs rebuild their render offline from where each play started and hold it bit-exact, and the same frames
         measure how far ahead of the update's playhead each route lands a play. Laid out from the code first: the
         package reported no start, a start at 0 taking the first frame of the quantum its command lands in, and the
         loop's live runs hold their render only because its one start is scheduled at a fixed frame. The peers read at
         source (RESEARCH.md § 23.8) each let a game read where a playing sound is: Unity's `timeSamples`, FMOD Core's
         `Channel::getPosition`, Wwise's `GetSourcePlayPosition` and miniaudio's `ma_sound_get_cursor_in_pcm_frames`.
         The owner took the recommendation over plays scheduled at a time and a search of the live render.
       - **Step 7's first part, built** (SPEC.md § The render and the first source, § The way back, § Voices): the audio
         side reports `Event::Started(node, frame)` in the quantum a source's start lands in, with the frame it takes
         effect on, and `AudioBufferSourceNode.startFrame()`, `ConstantSourceNode.startFrame()` and
         `Mixer.startFrame(voice:)` answer it once an update has read it. The way back holds three reports a row,
         `reportsFor`, on the far side as on the shared route. Details settled for the owner to object to:
         - **a frame, an `int64` on the context's clock,** not seconds: exact, as the peers' sample clocks are (FMOD's DSP
           clock, miniaudio's cursor in PCM frames, Unity's `timeSamples`), where a time in seconds fed back to `start`
           need not land on the same frame;
         - **reported where the start lands,** not where the source first sounds, so a start scheduled ahead is known
           before it plays, and a source stopped before its start still reports the frame it was given; a start at 0 or
           one already past reports the first frame of the quantum it landed in, where it took effect;
         - **a voice answers while the mixer holds it,** none once freed: a voice too short to outlive the update after
           its start is read through another voice of its update, every play of an update landing in one quantum.
       - **Its proof:** 4 `started` cases, a `voice` case and two `web-routes` cases, the way back's case made three
         reports a row in a context of one buffer's place; five red first against a stub answering none. 17 mutations,
         14 caught on the first pass and 2 once their cases were sharpened, a forged start the audio side refuses
         (`forgeStart`, the tests' seam) and a mixer of two voices, so a new play takes a stopped voice's slot; one shown
         equivalent, the far side's post sized for two reports a row, which always has room since a third report comes
         only with a freeing, whose rows are no longer posted (SPEC.md § Proved by mutation, A start's report). 694
         cases natively in debug and 674 on wasm, none failed.
       - **Its cost:** every report 24 bytes where it was 16 and a row's start frame kept, 48 bytes a node row (1,653 in
         stereo, 1,625 on wasm32) and 8 a buffer's place (200 and 176), so the loop's context 57,392 B more natively,
         2,658,372, and 57,376 on wasm32, 2,604,360, each re-recorded with that reason (FEATURES' 2.60 MB). Its web code
         after brotli 437 B more on the page route (144,029 B), 546 without WAV and 240 isolated: the program's wasm
         1,319 to 1,416 B more raw, counted function by function, the update's read of the way back, the engine's
         quantum, the context's make and drop, and the package's `Slots<int64>` take outlined, and the worklet's
         instance 309, its fill and its deliver; FEATURES' loop budgets 144.0 KB, and WAV's 1.4 KB. Its render's
         instructions a second of audio did not move: 13,058,302 before and after, counted under cachegrind at 2 s and
         4 s in a container on this Mac (aarch64, clang 18.1.3, glibc 2.39, Valgrind 3.22.0), the make 536 more once.
       - **Step 7's second part, its first piece, built** (SPEC.md § `examples/sfx`): `examples/sfx`, a program of its
         own beside the loop. Its six WAVs are written by its script, four footsteps and two shots. Its scene is 13 cues
         over 3 s on a mixer of 64 voices seeded 2026: steps with variations, random pitch and volume at a walker circling
         the listener, and five shots past their limit of 3, the oldest stolen, on two buses under the master, the steps'
         ducked at the first shot and restored, and the listener moved once. `sfx offline` holds its render to its golden,
         `5762a308…0f67`, on every leg, each play reported where its cue landed and the steals as due. `sfx live` plays it
         natively on the null device, its cues made as a game makes its plays, then rebuilds it offline from each play's
         start frame and holds the device's every frame to it, bit for bit. The gate runs both on the tests' legs and
         checks its sounds, and `tools/update-goldens.sh` writes its golden. Details settled for the owner to object to:
         - **each change is made in a cue with a play,** so it lands in the quantum the play's report names. A change
           made alone lands in a quantum nothing reports, which no rebuild could place. A game's changes need no such
           care; the example's do, to be held;
         - **the live run makes a cue once the playhead passes its scripted frame, checking every 10 ms,** as a game's
           frame makes its plays, so each lands where a game's would, a little later than scripted;
         - **a lead is measured from the playhead the update that carried the play settled,** after its flush: how far
           past what the program last knew the play lands. Natively on the null device, on this Mac, it was 0 or 128
           frames, varying from run to run: 0 to 128 in one debug run, and 0 alone in another and in a release run;
         - **its sounds are written by a script, as the loop's is:** seeded noise shaped as a footstep and a shot, so
           every machine's bytes are the script's, and the repository holds no recording it cannot regenerate;
         - **a stopgap: its golden check and its recording device are the loop's, copied** (`src/golden.kama`,
           `src/recorder.kama`), each file saying so. What replaces them is one library of the examples' harness, the
           golden check and the recording device, that each example imports by path, made when a third example needs
           them, or sooner at the owner's word.
       - **Its proof:** its runs red first, `sfx offline` failing with no golden yet. 12 mutations, all caught: six in
         the example, by the live render's hold, the steals' and the golden; six in the package, a start reported or
         made a quantum late caught offline and live, and the random pitch, the random volume and a bus's level caught
         by the golden (SPEC.md § Proved by mutation, `examples/sfx`'s first form). Its legs green natively in debug and
         release and on wasm under node, debug and release, and the gate's 3 crafted cases on its sounds.
       - **Its cost:** none to the package or to the loop, since no package code changed. The gate gains about 30 s on
         this Mac: four builds, four offline runs and two live runs of 3 s.
       - **Step 7's second part, its second piece, built** (SPEC.md § `examples/sfx`): `sfx live` on the web, on both
         routes, in the pinned Firefox and Chrome for Testing, debug and release. A real-time context plays the scene on
         each browser's fake output, its cues made at each tick of an app paced at most 100 a second; an `AnalyserNode`
         on the worklet's node reads the newest 32,768 frames every 0.1 s, the windows with sound are stitched into one
         tape, and once the playhead is past the scene the tape is held bit for bit to the scene rebuilt from each play's
         start frame. The page route's worklet instance is built from a player's part with none of the example's files,
         as the loop's is. Details settled for the owner to object to:
         - **the windows are stitched by their frames, not placed by the browser's clock:** each later window goes at the
           one place within 4,096 frames of where the clock puts it where every overlapping frame equals the tape's, some
           of them sound, tried first at the tape's newest frame with sound. A window matching nowhere or at two places
           fails the run. The clock alone lands a window a quantum or two off, which a bit-exact hold cannot take;
         - **the tape is held from silence before the first sound through the scene's last frame,** placed by the first
           frame with sound in each, so a tape begun late, cut short or a frame off fails, and the run first holds that
           comparison on crafted tapes, one held and three refused, since no real run reaches a tape begun at its first
           sound;
         - **a lead, measured as natively, from the playhead the carrying update settled:** on this Mac, over four runs
           of the gate's block, 0 to 128 frames on the isolated route, and up to 512 in Firefox and 256 in Chrome on the
           page route, where an update's commands cross by `postMessage`, in debug and release alike; most runs read 0
           throughout. It varies from run to run, so the gate prints it and holds none;
         - **a stopgap: its page JS and its web half are the loop's, copied** (`js/sfx.js`, `src/web.kama`), each file
           saying so, to be replaced by the same library of the examples' harness as its golden check and recording
           device.
       - **Its proof:** the web run red first against the stub that refused it. 8 mutations in its web run, 7 caught on
         the first pass and the eighth once the run was sharpened: the tape's first frame with sound held, which no real
         run reaches, caught once the run held its comparison on crafted tapes first; all 8 and a ninth, a tape short of
         the scene's end held, then caught on a second pass (SPEC.md § Proved by mutation,
         `examples/sfx`'s first form). Its eight legs green twice through the gate's block, no browser left running.
       - **Its cost:** none to the package or to the loop, since no package code changed. The gate gains about 2 min on
         this Mac: eight browser runs of about 4 s of audio and their builds, and two worklet instances, 1,641,643 B in
         debug and 137,995 B in release.
       - **Its reader replaced, 2026-12-20, for the owner to object to:** CI's macOS leg failed the hitched run once
         in Chrome for Testing (run 50718554961 on 436ec09), "a window read matches the tape nowhere".
         - **What went wrong:** a window is placed by the frames it shares with the tape, so one that shares only
           silence cannot be placed, and the browser's clock is a quantum or two off. The scene's footsteps are 5,760
           frames, 0.4 s apart, and a run hitched by 200 ms lands each one or two updates late, so two can be 23,040
           frames of silence apart. A window is 32,768 frames and reads are 4,800 apart, which leaves about 100 ms:
           a read that late on a busy runner loses the tape's last sound, and that run's came 9,856 frames after the
           one before. `sfx live --hitch 800` gave the same line on every run on the Mac in Chrome for Testing.
         - **The fix, the production answer:** the page records the package's node with a worklet node of its own
           (`js/sfx.js`'s `sfx-recorder`), whose processor posts each quantum, both channels, with `currentFrame`.
           The tape takes each run at the frame after its last, so every frame is read once at the frame the browser
           rendered it, whatever the page's thread was doing and however long a silence lasts, and a run that skips
           or repeats frames fails. The hold is each channel's, bit for bit, where the analyser gave their mix.
         - **Turned down:** reading the analyser at every tick, which narrows the gap and keeps the limit; and a
           window that shares only silence placed by the clock, which a bit-exact hold cannot take.
         - **Its tests:** the gate runs the hitched leg at `--hitch 1000` too, red on the reader before in each
           browser, and the run first holds its reader on crafted runs, a silence of 40,960 frames between two
           sounds among them. `examples/loop`'s live run keeps the analyser, its sound never silent; the two share
           one reader when the examples' harness is one library.
         - **Its cost:** none to the package or to a player's build, sfx's web-size records as they were. The gate
           gains four browser runs of about 6 s.
         - **Sharpened the same day, by its mutations and by a failed run,** for the owner to object to (SPEC.md
           § `examples/sfx`):
           - **The run ends on the tape, not on the browser's clock.** As pushed (ed7a6f6) the run was held once
             the tape reached the context's frame of a tick past the scene. Ten of that reader's 26 mutations were
             missed, six of them in that mark. Now the scene is rebuilt once every play has started, and the run
             goes on until the tape holds the rebuild's last frame and 4,096 more, which the hold itself requires.
           - **The recorder counts its own frames.** As pushed it labelled each quantum with the worklet's
             `currentFrame` and refused a label that did not follow the last. Chromium sets `currentFrame` at a
             quantum's end only when it takes the graph's lock at a try
             (`BaseAudioContext::UpdateWorkletGlobalScopeOnRenderingThread`, read at 157.0.8103.50), so a quantum
             rendered while the page's thread holds that lock carries the label of the one before. One run of 12
             failed on it here, on the page route in Chrome for Testing ("begins at the context's frame 62976,
             where 63104 follows"). With the label posted beside the count, 1 quantum of 11,680 lagged in 10 runs,
             the count unbroken and the tape held bit for bit: the frames were all there, the label was wrong.
           - **The recorder has an output, silent, connected to the destination.** A node with no output connected
             is one of Chromium's automatic pull nodes, processed only when their list's lock is taken at a try
             (`DeferredTaskHandler::ProcessAutomaticPullNodes`), so a quantum can pass it by. None was seen to.
           - **What the count cannot see, the hold does:** a quantum the browser passed by or rendered twice
             between the scene's first sound and its last moves every later sound, and the hold is bit for bit.
           - **The package reads `currentFrame` too,** once, at its worklet's first callback on each route
             (`csrc/kama_audio_web.c`'s `process`, `js/kama_audio_page.js`'s processor), to place its frames on
             the context's clock for the output timestamp (decision 58): ROADMAP.md's AUD-52.
       - **Step 7's second part, its third piece, built** (SPEC.md § `examples/sfx`): `sfx play [--volume <0 to 100>]`,
         the player's own run, as the loop's: the scene on the default output, natively miniaudio's and on the web the
         package's web device on either route, its cues made as `sfx live` makes them, to the scene's end. The gate
         plays the player's build, `--select PART=SFX_PLAYER`, its six sounds its only assets, at volume 0: natively in
         debug and release, and on the web at `--release` on each route in each pinned browser. Each run now says
         whether its harness is in, as the loop's do. Details settled for the owner to object to:
         - **the volume is the master's,** set first at once, with no glide, so the scene is heard at it from its first
           play; the loop's player sets its one gain the same way;
         - **it holds nothing but that it played to the scene's end, every cue made,** and the master's gain read back:
           what the scene sounds like is `sfx live`'s to hold.
       - **Its proof:** its runs red first, `sfx play` having no run of that name. 19 mutations, 14 caught on the first
         pass, 3 once the gate was sharpened (two more refusals, and the scene's end held to 3 s rather than any number),
         and 2 shown equivalent (SPEC.md § Proved by mutation, `examples/sfx`'s first form). The gate's sfx blocks green
         natively, on wasm and in both browsers on both routes, no browser left running.
       - **Its cost:** none to the package or to the loop. The gate gains about 40 s on this Mac: two player builds and
         two native plays of 3 s, and four web plays, the sfx web block 168 s in all.
       - **Step 7's second part, its fourth piece, built:** the player's web code as a player gets it, held to
         `examples/sfx/web-size.json` as the loop's is to its own. `tools/web-size.mjs` and `tools/update-web-size.sh`
         take `--example <name>`, the loop's by default, each example's builds its own; `tools/legs.sh`'s player builds
         and measures take the example. The first measurement, on kama 0.9.1136 and emcc 7.0.4: the page route 157,677 B
         after brotli, 13,648 B more than the loop's measured in the same run (its wasm 13,577, the sound tier, and its JS
         71), its worklet's instance the loop's to the byte; the isolated route 114,190 B, 13,954 more. Red first, 5 new
         crafted cases and the gate's two sfx steps with no record; the loop's three builds held to their record as
         before.
       - **Step 7's second part, its fifth piece, built** (SPEC.md § `examples/sfx`): its costs, as the loop's. `sfx
         cost` plays the scene 8 times over on one offline context and one mixer, its 104 plays in 24 s, the cues made
         and the updates timed together, and its six sounds' decodes timed; the memory its offline context, its mixer
         with the scene's buses, sounds and walker, and its sounds' buffers draw is held to `examples/sfx/cost.json`.
         `sfx count <times>` plays the scene that many times over once, which the gate counts under Valgrind at 2 and 4
         times. `tools/loop-cost.mjs`, `tools/update-loop-cost.sh` and `tools/legs.sh`'s readers and count take
         `--example sfx`, the loop's by default, and the `-Oz` build takes any example; sfx's manifest gains the
         `WASM_SIZE` target. The scene's update reads only the plays whose start it has not read, so an update's own cost
         stays the mixer's however many plays were made. Details settled for the owner to object to:
         - **the scene played 8 times over a render,** each time after the last's end, rather than a longer script: a
           game keeps playing the same sounds, the record's figures are a second's, and 24 s keeps a render's time far
           above the clock's resolution;
         - **the context's memory is what is out at the render's end that is no other part's,** so what its graph keeps
           for the plays would show as the context's growth; the run also says what was drawn while the scene played,
           none today.
       - **What it measured** (kama 0.9.1136, emcc 7.0.4): the offline context at the scene's options draws the loop's
         to the byte on each leg, 2,658,372 B natively and 2,604,360 on wasm32, so the scene's plays draw nothing from
         it; nothing is drawn while the scene plays, and the most out at once is the four parts' sum. The mixer with the
         scene's buses, sounds and walker draws 31,608 B natively and 19,508 on wasm32, the six buffers 285,360 and
         284,904. On this Mac, a podman machine busy on two of its cores, the scene's render is 2.994 ms of one core a
         second of audio natively, about 4.7 times the loop's beside it, 3.197 on wasm and 6.306 at `-Oz`; its decodes
         0.003, 0.012 and 0.017, mono files needing no split of channels.
       - **Its proof:** its runs red first, `sfx cost` and `sfx count` having no runs of those names, and the tool's 10
         `--example` cases each red against the tool that took none. 22 mutations, 19 caught, one of them by `sfx live`,
         1 a cost alone that the count will show and 2 shown equivalent (SPEC.md § Proved by mutation, `examples/sfx`'s
         first form). Two sharpenings came of it: the render's line says its plays, held by the gate, and a case holds
         the count's warning words, from which CI's first count is read.
       - **Its cost:** none to the package or the loop. The gate gains a few seconds here, two cost runs of 120 s of
         audio and six count cases, and on CI's Linux job six runs of `sfx count` under Valgrind.
       - **Found on the way:** the loop's render reads 0.627 to 0.654 ms of one core a second of audio here against its
         record's 0.592, so its times warn on this Mac. That record was written on 2026-12-16 before the parameter pool
         (`8106574`), whose 6.19 % more instructions CI's count recorded; the rest is the podman machine's load.
       - **Step 7's second part, its sixth piece, built:** the first part's FEATURES rows measured, their budgets
         sfx's, `157.7 KB · 2.62 MB, the sfx's`: its page route's web code, and the memory of its offline context and its
         mixer on wasm32, `tools/check-features.sh` now adding a record's mixer to its context where it has one, its
         sounds' buffers apart as the loop's WAV is. Built: sounds and their variations, voices, voice limits and
         stealing, priority, buses, emitters and placed plays, and the lower tier's the scene uses, a stop's fade, a
         change from where it lands and the panner's place. Partial, a rung each built: the listener (one), panning (equal
         power), distance attenuation (its three models) and playback rate and detune (linear). The voices' 12 cases print
         as `voices:`, the map's name, and the 8 cases of a source's rate and detune as `playback-rate:`, so each row is
         held by its own name. Red first, the guard's 14th crafted repository passing under the guard before it; 2
         mutations, both caught. The package's tests natively in debug: 694 cases, none failed.
       - **CI on `1b74075`** (2026-12-19): macOS red on `sfx live`, the first run of the sfx web legs, Linux and
         Windows green; `a6685e3`'s run cancelled by it. Three causes, each fixed test-first:
         - **a start lost with its voice:** natively in debug "cue 9's play was never reported started", and on the
           isolated route "the scene was not read in 20 s". The mixer's update freed a voice whose end it read in the
           update that read its start, so `startFrame` answered none: a step is 5,760 frames, about 120 ms, and frames
           that far apart lose it; a voice stopped or stolen before an update read its start lost it too. The mixer now
           keeps, for each slot, the voice last freed from it and its start, or a copy of its source while its start is
           unread, which an update reads and drops, so a voice freed answers until its slot is freed again (decision
           111's build; SPEC.md § Voices);
         - **an ended source, held, added +0:** natively at release "channel 1's frame 87808 played 0 where the rebuilt
           render has -0". The engine rendered an ended buffer source every quantum the program still held it, zeros
           marked heard, so the master's sum turned the hard-left step's −0 into +0; the live run drops a voice's nodes
           later than its rebuild, whose updates come every quantum. Reproduced natively with a single stall of 90 to
           120 ms at the ninth cue. An ended source is now silent from the next quantum, held or not, as Chromium's
           finished source, as a constant source already was (CHANGELOG);
         - **a scene played late, past its own end:** on the page route "frame 144000, outside it, was read as
           7.89e-05", plays landing late sounding past the scripted 144,000 frames, which the rebuild did not render; at
           frames 150 ms apart the native rebuild refused "cue 12 lands at frame 150656". The example now renders the
           scripted scene and its latest lateness (`framesFor`), holds every frame of that, waits for the scene's landed
           end (`Scene.endFrame()`), and puts a play stolen before the update that would start it, never heard nor
           reported, where the first later play reported started began, which a stall of about 176 ms reaches.
       - **`sfx live --hitch <ms>`** (SPEC.md § `examples/sfx`): frames that many ms apart, natively and on the web, a
         guard failing a hitched run whose latest play landed less than half the hitch late; the gate runs it at 200 ms
         natively in debug and release and on the web at release on both routes in each browser, and holds its 6
         refusals. Details settled for the owner to object to:
         - **a voice freed answers its start until its slot is freed again,** where decision 111's first build answered
           none once freed; a slot freed waits longest before it serves again, so the start is kept as long as the
           mixer's capacity allows, and `startsReported`'s expectations changed with the rule;
         - **a voice stopped or stolen before its start was read keeps a copy of its source** until an update reads it,
           its rows held that long;
         - **the gate's hitched runs,** each at 200 ms, which by the scene's cue times lands its latest play at least
           about 53 quanta late, past the web's 4,096-frame tail (natively 19,584 and 20,096 frames late here).
       - **Its proof:** the three `voice` cases on a freed voice red first against the mixer answering none for one,
         and the buffer source's against the engine rendering an ended source (frame 128 holding +0); the bus draw case
         moved to five blocks. 11 mutations of the package, all caught, one by a trap; 20 of the example, 15 caught, one
         once its crafted frame moved past the hold's 256-frame block, 3 shown equivalent, the same-update check taken
         out with one, and 2 of the checks themselves; 4 of the web run, all caught (SPEC.md § Proved by mutation, A
         voice freed, an ended source and a scene played late). The package's tests natively in debug, 697 cases, none
         failed; `sfx offline` and `sfx live` and `live --hitch 200` natively in debug and release; on the web, the
         ordinary runs, debug and release, and the hitched at release, on both routes in Firefox and Chrome for
         Testing, all green, no browser left running. The stall was reproduced first, and held after, on a copy of
         `examples/sfx` whose frames could be held apart (`.scratch/aud30-step7/stall/`).
       - **Its records, each with its reason:** sfx's mixer memory 37,240 B natively and 23,604 on wasm32, where it was
         31,608 and 19,508, 64 kept rows at the scene's options; its web code 159,773 B on the page route and 115,748
         isolated, where the record said 157,677 and 114,190: 186 and 271 B of it step 7f's, the scene's update, never
         recorded, which failed every job on `3eb3c3c`, and the rest this fix's; the loop's 144,193 B on the page route
         (+164), 142,799 without WAV (+189) and 100,294 isolated (+58), the engine's change alone, its size wasm-opt's
         inlining, since the same test as a short-circuit measured +50 and +107. FEATURES' sfx rows say `159.8 KB · 2.63
         MB, the sfx's` and the loop's 144.2 KB; WAV's 1.4 KB stands.
       - **CI on `3eb3c3c`, every job red:** sfx's web size on all three, and macOS's `sfx live`, both above. Its
         Windows annotations also carried both examples' native players' "the context was refused" lines, which I read
         as a new failure on an output the real-output leg had opened, and answered in `fc844cf` with the gate printing
         what the leg opened. **That was a misreading:** each is the player's own FAIL line on a runner with no output,
         printed before the gate skips the player with the leg (`playSkipped`); `1b74075`'s green Windows job carries
         the same five, and so does `fc844cf`'s. The gate's change, `legOpened`, was taken out in the next commit, and
         `fc844cf`'s message and FIRST-SLICE's first account of it are wrong on that point. **Found on the way:** an
         annotation of a skipped run's FAIL line reads as a failure, and the gate's summary of a red job lists it too;
         marking a skipped player's lines, or `.github/annotate.awk` dropping a FAIL its next verdict skips, would end
         it. Not done: the awk is kyoten's, shared.
       - **CI on `fc844cf`:** green on all three, macOS's job 71 min where `3eb3c3c`'s red one took 50, its sfx web
         block running the hitched runs and waiting for each scene's landed end. Linux's job counted sfx's render at 79,299,500
         instructions a second of audio on its toolchain (x86_64, clang 21.1.8, glibc 2.43, Valgrind 3.26.0), its 3
         runs the same to the instruction, 275,884 more than on `3eb3c3c` (0.35 %), the mixer's kept rows settled each
         update and the engine's ended source skipped; about 4.6 times the loop's. **Step 7 closed with it:** that is
         `examples/sfx/cost.json`'s first instructions entry, written by `node tools/loop-cost.mjs instructions record
         --example sfx` with its reason, and the gate's `KAMA_AUDIO_INSTRUCTIONS=0` on sfx's leg dropped, so CI's Linux
         job requires it, as the loop's first count was (`1c062a2`). AUD-30's first part is built: its ROADMAP row says
         so, its second part after AUD-49, and kyoten's FIRST-SLICE says what reaches KYR-15.
       - **CI on `df61a08`:** Linux and Windows green, Linux's job with no annotation, so sfx's required count held.
         **macOS red on one run** (50 min): `examples/sfx`, live on the web, hitched, the isolated route, in Firefox,
         release, its own guard failing: "hitched by 200 ms, its latest play landed 4736 frames late, under the 4800
         its frames that far apart make" (`hitchHeld`, `examples/sfx/src/scene.kama`, a floor of half the hitch, 24
         frames a ms). Every other hitched run passed, natively and on the web; Chrome for Testing's page route on the
         same job printed its latest play 29,696 frames late. On `fc844cf` the same runs were all green, and the commit
         changed no code the run takes. So the floor is not what a 200 ms hitch guarantees: its comment says frames that
         far apart make half the hitch "whatever their phase", and the record above says the scene's cue times land its
         latest play about 53 quanta late (6,784 frames). Neither is shown. Not yet read, only noted: the steps fall
         every 0.4 s, all at one phase of a 200 ms hitch, and the five shots 22 quanta (58.7 ms) apart, so ticks exactly
         200 ms apart would leave one shot about 141 ms late whatever their phase; this run's latest was 98.7 ms. The
         ticks act on the wall clock (`nowNs`), and a play's lateness is counted in the context's frames from where it
         landed.
       - **Next:** CI's red first, `df61a08`'s macOS run above: reproduce it on the Mac (the pinned Firefox, the
         isolated route, release, `sfx live --hitch 200`, run several times, the leads and every play's lateness
         printed), find what the hitch guarantees a play's lateness from the scene's cue times, the ticks' pace and
         the two clocks, and hold the guard to that, a test red first; a floor lowered is a ratchet loosened, so it
         goes with its reason. Then AUD-49 (*Claimed*, 2026-12-19), where a source plays and a pause, which AUD-30's
         second part needs first (ROADMAP.md), its questions laid out from the code and brought to the owner; then
         AUD-30's second part with AUD-50. And the loop's times re-recorded on a quiet machine, with the pool's reason:
         this Mac was busy with kama's own build when this session ended (a load of 14).

       **At the session of 2026-12-16** (the owner, on KAUD-22: "If we are not blocked by not bumping to latest kama we
       can continue on latest and wait... I know the linux box is working on const and it would be good for it to read
       KAUD-22 if that relates to that work"):
       - **KAUD-22: wait for kama's fix, no stopgap.** Nothing that builds the package needs a kama past 0.9.1136 yet,
         so the package stays there and the two `FixedArray`s of optional buffers keep their elements. CI on `7550801`,
         which carried the last session's code commits, was green.
       - **KAUD-22 relates to the Linux box's work:** kama's KR-532, a read-only handle that can be kept, which it
         claimed on 2026-12-13, beside KR-541, a `const` field write-once where SPEC says deep (filed 2026-12-14). It
         reproduces on kama's `dev` head, 0.9.1175 (`68915d9e`, built in a scratch clone in 48 s), in eight lines with
         no type of the program's own: any `FixedArray` of optional handles. `filled(value:)` is refused even from a
         writable value, while `DynamicArray.addAll` and `Map.get` are judged at their callers, refused there from a
         `const` place and accepted from a writable one, the shape the fills could take (KAMA_GAPS.md KAUD-22). No
         way out of a `const` place through std was found. The owner relays it, since this Mac cannot message the
         Linux box.
       - **AUD-43's walks** (claimed in `ba1e072`, decision 99 made precise): `SlotArray` lists what it holds in its
         slots' own block, and the engine's two walks a quantum and the far side's post walk that list, so a quantum
         visits the nodes a context holds, never its declared slots. Red first: the walks' counts, 2,049 slots at 1,024
         declared nodes against 17 at 8 holding three gains, and the far side's 1,024 against 8. Cases held to exact
         counts: 2 slot array, 2 audio side, 1 by message. 22 mutations, 19 caught and 3 shown equivalent, two caught
         only once the cases were sharpened (SPEC.md § Proved by mutation). The records moved, each with its reason:
         the context 16,400 B more natively and on wasm32, 8 bytes a slot for the list, and the page route's code
         932 B more; on this Mac the loop's render fell from 1.339 to 1.002 ms of one core a second of audio natively,
         1.961 to 1.433 on wasm and 5.121 to 4.212 at `-Oz`. The two gates ran green, 2,575 and 2,583 lines `ok`,
         but for the first's records and, once, the triple case's "only 1 takes were made" on the wasm release leg
         while 22 mutation builds ran beside it: run three times alone on that build, it passed each time.
       - **AUD-43's second part, what each declared row costs, and the row retired:** SPEC.md's table under
         `audio::OfflineAudioContext`, each row's bytes natively and on wasm32 and its share at the defaults. The node
         rows are 65.5 % of the context, their sample blocks alone 43.5 %; the events 12.2 %; the buffers 8.2 %; the
         backlog 6.8 %; the connections 5.4 %; the ring 1.7 %; and 4,940 bytes besides (4,256 on wasm32). The sum is the
         loop's memory record to the byte. Measured first by a probe in the worktree, then held by five `capacities`
         cases: a command, a connection, a suspend, a channel, and the defaults adding up to their rows and the rest.
         Green on their first run, they were proved by 17 mutations, all caught. Four were caught by the new cases
         alone, among them the snapshot or the source states drawn a slot more. A cross term, the way back growing
         with the nodes times the buffers, which no one-row-more case can see, was caught by the defaults'. The node
         row's, the event's and the buffer's cases now measure through the same helper, `drawnFor(options:)`.
         FEATURES' capacities row quotes the 65.5 % in place of decision 99's estimate of 83 %, which was what
         shrinking the node slots alone saved. 522 cases natively in debug and 502 on wasm, none failed.
       - **AUD-44, the offline output copied a channel at a time** (claimed in `2db960f`, decision 99 made precise). The
         render reads the destination's block once a quantum, as a device does, and copies each channel's run with
         `copyElements`, one `memcpy`. Red first: the copies' count, 900 for three quanta of three channels against the
         9 due. 19 mutations, 14 caught, and 5 shown equivalent, each unreachable from the render (SPEC.md § Proved by
         mutation). Measured against the build before it, five runs each alternating under the same load: natively at
         release the loop's render fell from 1.034 to 0.627 ms of one core a second of audio, 39 %. Its times on this
         Mac are recorded as 0.592 natively, 0.730 on wasm (was 1.433) and 3.109 at `-Oz` (was 4.212). Its memory is 8
         bytes more, the copies' count. The web code moved though the player runs none of the changed code: the page
         route without WAV 104 B more after brotli, with WAV 159 B less, the isolated build 39 B less. The emitted C
         says why: every overflow check carries its kama file and line as constants, so lines moving in the package's
         sources change the code. Built from the same two sources, the page route without WAV was 107 B more raw with
         the gate's flags and 107 B less with `--no-line`. All three records were written with that reason.
       - **CI:** on `2db960f` its macOS job failed the real-output leg once: the longest of 21 latencies was 4,224,167
         ns, 525,833 ns under the open's 4,750,000, outside decision 87's ±0.5 ms, every reading under it (the median
         3,811,958 ns), with no code of the latency's changed. On `30d132d`, carrying AUD-44's code, every runner was
         green, macOS's among them, so it is left as decision 87 has it; if it recurs, the owner chooses between keeping
         it, a bound on one side on a virtual output, and more readings.
       - **AUD-45's count and its leg** (claimed in `30d132d`, decision 98 made precise): the harness's `loop count
         <seconds>` renders the loop once, and the gate counts it under Valgrind's cachegrind at 2 s and at 4 s, three
         runs, and holds a toolchain's count a second of audio to `examples/loop/cost.json`. Valgrind runs neither here
         nor on Windows, so the leg was held to a fake `valgrind` and run in a podman container on this Mac (aarch64,
         clang 18.1.3, glibc 2.39, Valgrind 3.22.0): 12,268,552 instructions a second of audio, the same on every run.
         Red first: the tool's 30 cases with no `instructions` command, the leg's with no counter, the run's two of
         shape, and CI's annotations, where a warn line was no warning. 64 mutations, 61 caught and 3 shown equivalent;
         on the real Valgrind, one count more a quantum, 1,125 a second, failed the leg. CI's Linux job installs Valgrind
         and counts, warning for want of its toolchain's record; a warn line is now a warning annotation, readable without
         signing in, as a job's log is not. The player's build carries the dispatch of `count`, refused by its stub,
         77 to 81 B of raw wasm on every route measured against the build before it, the same with `--no-line`, so the
         web code's records moved after brotli: the page build 21 B more, without WAV 93 B less, the isolated 90 B
         more, and the WAV row reads 1.5 KB.
       - **AUD-45's second part, and the row retired:** CI's Linux job on `0eb86a7` counted 16,238,874 instructions a
         second of audio on its toolchain (x86_64, clang 21.1.8, glibc 2.43, Valgrind 3.26.0), its 3 runs equal, read
         from its warning without signing in. That count is the record's first entry, and the job now sets
         `KAMA_AUDIO_INSTRUCTIONS=1`. The Done's mutation, work added to each quantum, was shown failing the leg on the
         container's toolchain; the comparison is the same code on every toolchain. AUD-30 moves into NOW.
       - **CI on `1c062a2`:** Linux, now requiring its count, and Windows green; macOS was cancelled after 15 minutes
         with no step run, no runner having taken it, which is no failure of the code. This Mac's gate on the same code
         was green.
       - **AUD-30's first part, its questions answered** (decision 103): what FMOD, Unreal, Unity, Godot and miniaudio
         give a game, read at their pages and source, is RESEARCH.md § 23. Wwise's pages could not be read, every fetch
         refused, so nothing is said of it. The owner took the four proposals: `play` hands back a `Voice`, a slot and a
         generation, which a program may drop without stopping the sound and which errs once its voice ended or was
         stolen; a limit steals the lowest priority, 0 to 256 and 128 by default, then the quietest as heard; a context
         holds 64 voices by default, a sound unlimited unless it says; and a sound picks its variation by weighted
         random, never the last twice. Priority joins the first part.
       - **AUD-30's first part claimed** (`3aeab9b`) **and laid out** (ROADMAP_DETAIL.md § AUD-30): laying it out
         found four more questions, put with the peers read at source (RESEARCH.md § 23.5), and the owner decided each
         (decision 104): a `Mixer` owns its context; an emitter is a counted resource, asked twice, since the first
         proposal, a value id, leaned on kyoten's components, and the owner holds the package to the general answer for
         any engine, kyoten binding it as kyoten needs; a voice cut short fades over 10 ms; and levels are linear
         gains, dB beside them. By the emitter's reasons a bus and a sound are counted resources too. Its rows are
         settled: the listener, the emitter, equal-power panning, the three distance models, playback rate and detune
         at the linear rung, sounds and their variations, voices, limits and stealing, priority and buses.
       - **Where a panner's parameters live** (decision 105): every slot holds two; measured in a worktree, widening
         every slot to six made a node row 1,733 bytes from 1,541 (8 % more at the defaults). The owner asked whether a
         pool can be calculated up front and is the production answer; told yes, once it hands out chunks of two a node
         chains so it never fragments, the owner took the pool.
       - **A node's attributes** (decision 106): a panner's five would cost every node row about 64 bytes kept a row
         each, as the buffer source's loop attributes are; FMOD sets every DSP setting as a parameter. The owner took
         the pool: an attribute is a parameter past the public ones, set at once by an `Assign` and never automated,
         its getter the exact double kept on the program side, its render a float32. `parameterCapacity`'s default
         became 1,280, 128 panners.
       - **The pool, `PannerNode`'s parameters and attributes, and `AudioListener`, built** (SPEC.md § Parameters,
         The pool of a node's parameters, and § Space: the panner and the listener), the render next:
         - **the pool:** a chunk of two parameters is a row of its own past the slots', the snapshot's and the
           timelines', chained to its node in its parameters' order; the program side takes chunks from a free list
           threaded through the links and gives them back when the way back reports the node freed, and the audio
           side appends each as its `Chain` lands and marks a chunk in no chain free, so a forged one is refused and
           never cuts another chain. The listener's nine parameters are the context's own row and four chunks past the
           pool. A chunk costs 160 bytes, and a node row 16 more for its chains' heads, 1,557 natively and 1,529 on
           wasm32; the context at the defaults 2,530,724 and 2,476,728 bytes, the pool 4 % of it (SPEC.md's table).
         - **written with the code, its cases green on their first run** (14 then, 15 now): the first run's nine
           failures were the counts the pool moved, each updated with its reason. So each is proved by mutation:
           68 mutations, 67 caught, one by a trap, and one shown equivalent (SPEC.md § Proved by mutation). Four
           were missed at first and sharpened the cases: a freed node's chain head kept, which a gain
           on a freed panner's slot now shows giving back a chunk the next panner holds; the audio side's pool bound
           and its count of a kind's chunks, which forged chunks sharing one free chunk hid; and an odd pool taken,
           which `poolRanges` never asked, returning at its first refusal. Asking each showed its last check would
           have asked the native heap for tens of GB, so the largest even `isize` stands for a pool no memory holds.
         - **the tests' wasm build was given 32 MB of memory to start** (`tests/kama.json`'s `INITIAL_MEMORY`): its
           `loop` group's peak, about 15.6 MB of the 16 MiB emscripten gives by default, did not fit beside the pool's
           parts at the defaults. The tests are a program, and choose their own.
         - **the loop's records moved with it,** the engine carrying the chains in every build: its context's memory
           2,530,724 B natively and 2,476,728 B on wasm32, as SPEC.md's table said, and its web code after brotli
           5,360 B more on the page route, 5,150 B without WAV and 3,096 B isolated. Measured apart with names kept
           (`EMCC_CFLAGS=--profiling-funcs`, which emscripten reads on every call), it is 10,020 B of raw code, all
           of it the pool's machinery and none of it the panner's. Each was re-recorded with its reason, and the
           loop's FEATURES rows' budgets with them, 129.9 KB · 2.48 MB, WAV's 1.7 KB.
       - **The panner's render, built** (SPEC.md § Space, The panner's render): the spec's azimuth in float64 from the
         float32 parameters, `"equalpower"` for a mono and a stereo input, the three distance models with linear's
         rolloff clamped, the pan once a quantum when its twelve positions hold still and each frame when any moves,
         a quad input down-mixed first (clamped-max, a byte in the output state's padding, so a node row stays 1,557
         and 1,529 bytes), and in nodes of one channel the stereo output carried down-mixed and counted. Cones and
         HRTF are not built.
         - **its cases, `tests/src/spatial_tests.kama`,** each held to a reference the test writes from the spec's
           formulas in float64, apart from the engine's code: eight were seen red against the input passed through;
           the rest, written with the render, were proved by mutation with it: 61 mutations, 60 caught, one shown
           equivalent (no right vector carried on, which the fold makes the same). Five missed at first sharpened
           the cases: the listener's up leaning forward, linear under `refDistance`, and the clamped-max bound, which
           contexts of two channels hid, now held in a quad context.
         - **the `panning` golden:** a second of two sources and a listener rising and turning, within 2e-15 of the
           reference's power (1.6e-15 measured, −148.0 dB), its hash the same on every leg under `reproducible-float`.
         - **the loop's web code rose,** the render compiled into every program on the engine: after brotli 9,012 B on
           the page route, 9,153 B without WAV and 2,105 B isolated. Measured apart with names kept, the isolated
           program's raw code is 7,152 B more: musl's `__rem_pio2`, which `sin` and `cos` reach, 5,221 B; `panOf`
           2,825 B; the render's quantum 3,610 B more, the player's tick 5,681 B less. Each re-recorded with its
           reason, the loop's FEATURES budgets with them, 138.9 KB, WAV's 1.6 KB.
       - **CI on `8106574`:** Linux counted the loop's render at 17,243,874 instructions a second, 6.19 % over its
         record, the listener's nine parameters ended every quantum; recorded with its reason (`d6ff3e4`). Windows
         had been red since `586cd5a`, a docs commit: msys2's git 2.56.1-2, built that morning, stopped bringing perl,
         so a Windows perl on the inherited PATH ran the gate's. msys2's perl is installed by name (`66dc2b1`), and the
         gate's step refuses a perl that cannot set a process group or see msys2's paths (`217f336`), after a first
         guard that matched `$^O` to "msys" refused msys2's own, which is built as Cygwin's.
       - **A start at 0, "now", never counted late** (SPEC.md § `audio::ConstantSourceNode`), the lower tier's last
         piece for the first part: decision 32's call with no time of its own, which the upper tier's plays send. Only
         a time of 0 makes frame 0, so the audio side reads "now" from the frame. Red first, a start at 0 and one at
         frame 1 landing in the same late quantum, both counted; two cases whose constant starts at 0 after the first
         quantum now count their parameter's late command alone. Three mutations, all caught. Web Audio's `stop(0)`
         is "now" too, and is asked when `audio::sound`'s stop sends one. The comparison is 7 B of raw wasm on every
         route and shifts every byte after it, so after brotli the loop's web code moved from 86 B less to 130 B more
         by route; re-recorded with that reason, the budgets 138.8 KB and WAV's 1.5 KB.
       - **CI on `3c61ccd`:** Windows green; macOS found no runner in 15 minutes; Linux counted the loop's render at
         17,250,624 instructions a second, 6,750 over its record (0.04 %). Counted function by function in the
         container (a `--cc` wrapper adding `-g`, the stripped build's total kept to the instruction), the whole rise
         is `Engine::mixInto`'s, 10 a quantum on aarch64: the clamped-max bound read and tested at every mix. Recorded
         with that reason.
       - **`audio::sound`'s order** (each step red first and proved by mutation; its details the owner's to object to):
         1. the frame: `update()` and `currentTime()` join `BaseAudioContext`; the public module; `Mixer<C>` owning its
            context, its master bus, `update()` and `context()`; and the dB conversions;
         2. a `Sound` and its variations, unplaced plays returning a `Voice`, the 10 ms fade at a stop, and a stale
            voice answering gone;
         3. limits, priority and stealing;
         4. the variations' picks, drawn from the mixer's seed;
         5. buses under the master, where whether a level change ramps is asked;
         6. emitters and placed plays, on the panner;
         7. `examples/sfx`'s first form.
       - **Its first step, built** (SPEC.md § The upper tier): `Mixer<C: BaseAudioContext>`, generic since a contract
         typed parameter is a borrow kama cannot keep, takes either context by `give`; a refused make hands the context
         back in a `Refusal<C>`, `Refused(error:, context:)`, which a consuming `match` gives out, so a refusal never
         costs the program its context, as Rust's `IntoInnerError` gives back its writer. The master bus is a gain into
         the destination. `gainOf(decibels:)` and `decibelsOf(gain:)` convert. Its 5 cases were red against a stub, two
         sharpened before 16 mutations, all caught. The contract's two members make `AudioContext`'s `update` and
         `currentTime` functions of their own, 84 B of raw wasm the loop now carries, re-recorded with that reason.
       - **The editor's kama diagnostics are stale:** VS Code's `cosmic-canopy.kama-0.9.1` runs a server older than kama
         0.9.1015, which flags `when` as reserved and the package's own imports as missing; the pin and kama's `dev`
         take both. The compiler is the authority.
       - **Step 2, laid out in three commits:**
         - 2a, `Sound.make(mixer:, variations:, options:)`, a counted resource made through a contract the mixer
           implements, as a node is made through `BaseAudioContext`, its state drawn from the mixer's memory and
           `soundCapacity` (1,024 by default) bounding how many are held: each variation a buffer and a weight, and
           `SoundOptions`' gain, priority (0 to 256, 128) and fade (10 ms), each refused at the make outside its range;
         - 2b, `play(sound:)` returning a `Voice`, its source and gain made at the call and started at 0, "now", into
           the master; `update()` freeing a voice whose source ended; a call naming a voice that ended or was stolen
           answering it gone. Until step 4's picks a play takes the first variation, a stopgap inside the build;
         - 2c, a stop's fade: the voice's gain ramped to 0 over its sound's fade, then its source stopped, its slot free
           at once and its nodes playing the fade out.
       - **CI on a8ae3ed:** Linux and Windows green.
       - **Step 2a, built** (2026-12-16): `Sound`, `SoundOptions`, `Variation` and the `SoundMixer` contract in
         `src/sound/sound.kama`, and the internal `audio::mix` (`src/mix/state.kama`): `MixerState`, which the mixer and
         its sounds share, and `MixerKey`, as `audio::graph`'s `ContextKey` keeps a context's state. `MixerOptions` gains
         `soundCapacity` (1,024) and `memory`, from which the mixer's state is one block; `AudioError` gains
         `TooManySounds`. Three details settled for the owner to object to:
         - **The variations are a `ConstView<Variation>`, copied into the mixer's memory,** not a `DynamicArray` given:
           kama's ctors cannot be generic, so a given list would be the global heap's. The whole sound lives in the
           memory the program chose, and the program's list stays its own.
         - **A sound's state holds the mixer's place from its make to its drop,** so a box refused after the variations
           were drawn gives the place back as its state drops (`try new … give built` drops what it could not box).
         - **No variations is `NotSupported` as weights all 0 are,** one check, since no variations sum to 0.
         Red first on four cases, a sound always refused and a mixer drawing nothing from its memory; then `keeps`
         sharpened with a variation's copy, the memory case swept every budget byte by byte, and `holdsBuffers` written.
         45 mutations, all caught, one after `keeps` gained a weight of 3 before one of 0 (SPEC § Proved by mutation, The
         sound). 564 cases natively in debug, none failed. The loop's web code re-recorded on each route: `AudioError`'s
         messages' new text, 269 to 288 B raw in the wasm's data and 77 to 341 B after brotli, the code 3 B less and the
         worklet unchanged, no function of `audio::sound` linked; the FEATURES budgets 138.9 KB and WAV's 1.4 KB.
       - **CI on 09041bf:** Linux and Windows green; macOS found no runner in 15 minutes. On a8ae3ed macOS's gate was
         cancelled mid-run by 09041bf's push, its steps before it green. This Mac's gate stands in.
       - **Step 2b, built** (2026-12-16): `Mixer.play(sound:)` answers a `Voice`, a value of the mixer's `SlotTable` id,
         made only by the mixer (`friend Mixer[of, id]`), `Voice.none()` naming none as a program or a component holds
         one before its first play; the voice an `AudioBufferSourceNode` of the sound's variation into a `GainNode` at
         its gain into the master, started at 0, "now", its `VoiceRow` holding both nodes and a copy of the sound.
         `update()` frees a voice whose source ended, its slot free at its next generation; `playing(voice:)` answers
         whether it is held, false for a gone or stale id. The id table and the rows are drawn from the mixer's memory,
         sized by `voiceCapacity`. Details settled for the owner to object to:
         - **a sound of another mixer is `InvalidAccess`,** as Web Audio refuses another context's node, since the
           buses of step 5 are a mixer's own: `Sound.pick(key:, mixer:)` compares the states' places;
         - **every voice playing is `TooManyVoices`** until step 3's stealing, then the answer of a sound that refuses;
         - **a query on a gone voice answers false, never an error;** an action on one, step 2c's stop first, answers
           an error (decision 103's `ERR_INVALID_HANDLE`), its variant settled there;
         - **the pick is a stopgap:** the first variation weighted above 0, held by `firstHeard`, which step 4's seeded
           picks replace.
         Red first on six cases; four sharpened or written after; 36 mutations, 34 caught, 2 shown equivalent, one of
         them, the gain into the destination past the master, for step 5's cases to hold once the master's level can
         be set. 571 cases natively in debug, none failed. The loop's web code re-recorded: `TooManyVoices` and
         `InvalidAccess`' new text, 160 to 179 B raw.
       - **CI on 4aa70a5:** Linux and Windows green.
       - **This Mac's gate on 4aa70a5,** macOS's leg (21 min 48 s, a load average up to 122 from kama's own suite):
         2,849 lines `ok` and two red, neither in what the session touched.
         - The triple case's "only 1 takes were made" on the wasm release leg, as once before under load: run three
           times alone on the gate's build at a load of 4, it passed each time.
         - The web device's errors case in Firefox, debug, main in a worker: an event stamped at
           1,797,450,460,890,359,808 ns, 256 ns before its window's start. Both are multiples of 256 ns, float64's step
           at epoch nanoseconds: under pthreads emscripten's `emscripten_get_now()` is `timeOrigin + performance.now()`,
           each thread reading its own `timeOrigin` once (`src/lib/libcore.js:1442`), so the page's stamp and the
           worker's mark agree only to that rounding and the browser's timer. Run three times alone, it passed each
           time. AUD-46 holds the decision: the bound the cases hold two threads' times to, or one clock for both.
         The loop's times warned at that load and were not re-recorded.
       - **Step 2c's timing, brought to the owner,** became decision 3's amendment (6aed790): Web Audio is the lower
         tier's model, never its limit, and an addition is a detail settled in its row for the owner to object to.
       - **Step 2c, built** (2026-12-16): decision 107. A source's `stopWithFade(when:, fade:)`, not Web Audio's, ramps
         its output to 0 from where its command lands and stops it at the ramp's end, the fade's frames in the `Stop`
         command; `Mixer.stop(voice:)` is it at the sound's fade, freeing the voice, its slot and its copy of the sound
         at once while the nodes play out the fade; a voice gone or naming none is the new `AudioError::VoiceGone`.
         A stop at 0 is "now", never counted late. Details settled for the owner to object to:
         - **a fade landing on one under way takes over** from the level reached, to 0 at its own end, and one landing
           before an earlier fade has begun replaces it whole: found while sharpening, when a fade called ahead of its
           time stepped the level back up to 1 until it began;
         - **a later plain stop replaces a fade's end,** the fade's frames past it silent, and a fade of 0 is a stop;
         - **`Range` for a fade ending at or past 2^51 frames,** the frames a stop's time is held to.
         Red first on ten cases, one green on the stub proved by mutation; 48 mutations in four passes, of the 37 that
         hold the code as it stands 35 caught and 2 shown equivalent, both costs alone. 583 cases natively in debug,
         none failed. Its cost: a node row 16 B more, 1,573 natively and 1,545 on wasm32, a context at the defaults
         16,400 B more (`cost.json` re-recorded); the loop's page web code 139,734 B, 802 more, the fade's walk called
         once after the source's render rather than in each kind's, which -O3 had inlined twice (`web-size.json`
         re-recorded); the FEATURES budgets 139.7 KB and 2.49 MB, and a new `planned` row for the fade.
       - **The audit the owner asked for** after the amendment, of where the lower tier copies a limit of Web Audio's
         (read-only, at 6aed790, its claims checked at source before they were written down). The owner: "we can
         roadmap that after this if needed though... unless it is easy". Eight findings, by weight:
         - **a time worked from `currentTime()` lands about a program's frame late,** and decision 32 renders a late
           event as if on time, so a ramp, a target, a hold or a curve from "now" steps: AUD-47, decision 107's rule
           for every parameter, before AUD-30's buses;
         - **the engine's counts reach only the tests:** AUD-48, the easy one, taken next;
         - **a source reports neither the frame it began nor its playhead, and has no pause,** which virtual voices
           need: AUD-49, before AUD-30's second part;
         - **a source starts once,** so every play reshapes the graph and searches its order: AUD-50, with AUD-30's
           second part;
         - **the block is fixed at 128,** decision 15's setting lost when its first row retired with the loop: AUD-51,
           restored, and FEATURES' row now `partial`;
         - **`playbackRate` and `detune` are fixed k-rate,** which Doppler's ratio a frame needs a-rate; **the inverse
           and exponential models ignore `maxDistance`;** and **a buffer holds float32 alone:** each noted where it
           comes up, in AUD-30's detail and FEATURES' rows.
         Also read and found right as they are: the decode at the file's rate, the loop points, untimed connections, a
         late start playing from its offset, context-wide suspend, polled state, the strict refusals, the channel and
         rate ranges, and a write into a playing buffer going to a copy.
       - **CI on `0da6001`:** Windows green; Linux counted the loop's render at 17,251,374 instructions a second, 750
         over its record (0.0043 %). Counted function by function in the container, `04a076c` against `4aa70a5`, the
         whole rise is `Engine::render`'s, 24 a quantum on aarch64: step 2c's fade test after each node renders, and the
         node's state, three fields larger, copied out of the node table for each node. Recorded with that reason
         (`9ce459f`).
       - **AUD-48, built and its row retired** (2026-12-16; SPEC.md § `audio::AudioEngineStats`): the engine's own
         counts, public. Details settled for the owner to object to:
         - **`AudioEngineStats`, read by `engineStats()` on each context:** the late calls and the most seconds one was
           late, the commands refused, the down-mixes, and the most held at once of each declared capacity (node rows,
           connections, events, buffers, parameters, the backlog's calls and the most a flush left behind);
         - **counted since the context's make, never reset,** where the row's detail had "since the last update": a
           window is the program's subtraction, and a high water's reset comes when a program asks for one;
         - **the audio side's counts as the snapshot the last update took them,** its header 8 B more with the most
           lateness, so they read the same in place, through the shared copies and by message; the high waters the
           program side's tables', read live;
         - **on each context, not on `BaseAudioContext`:** a contract's member is linked into every program whose
           context goes through the contract, called or not, 1,047 B of the loop's page wasm raw that it never calls;
         - **an event is late only when its command lands after the playhead the call read,** since a time before
           `currentTime()` is clamped to it, as Web Audio's is, found when the first case's past event was not late;
         - **the late calls' seam is gone,** `audiotests::lateIn` and the private chain only it read, its six reads now
           through `engineStats()`, each after an update; `refusedIn` and `downMixedIn` stay, read between the quanta a
           case runs by hand, which the public read cannot see.
         Red first on 8 of its 10 cases against a stub that counted nothing; the fresh context's, green on it, and
         `lateEventCounted`, written once the clamp was found, proved by mutation. `heldAtMost` was sharpened before
         its mutations so a high water answering the count at its last take is caught: more dropped than is made
         again, then every most held. Its ring is 64, since a buffer let go is forgotten only at a flush that leaves
         the backlog empty, which a ring of 32 did not at the first update. 33 mutations, all caught. 594 cases natively in debug, none
         failed, and 574 on wasm in debug. Its cost: 96 B of a context's state (`cost.json` re-recorded); the loop's page web code
         140,086 B, 352 more after brotli, 265 B raw on its wasm and 232 B on its worklet's instance (`web-size.json`
         re-recorded); the loop's render 1,500 instructions a second of audio fewer on aarch64, 4 a quantum in
         `stageSnapshot`, counted in the container; the FEATURES budgets 140.1 KB and 2.49 MB, WAV's 1.7 KB after brotli though its raw code is 4 B less, and Playback
         statistics `built`.
       - **Step 3, built** (2026-12-16; SPEC.md § Limits and stealing): decision 103's limits and stealing, and decision
         104's default, the lowest priority then the quietest stolen. `SoundOptions` gains `voiceLimit`, 0 for none,
         and `steal`, a `StealRule`; `TooManyVoices` now means no voice less important than the play. Details settled
         for the owner to object to:
         - **a play's voice is made at the call and started by the mixer's next `update()`,** before the context's, so
           its start lands in the same flush as before: a steal's only change at the call is then the stolen voice's
           fade, so a steal refused for it changes nothing, and a voice stopped or stolen in its own frame is never
           heard and takes no command;
         - **importance is the priority, then the level as heard, then the age,** "heard" the sound's gain until the
           buses and the distance join it; a play as important as every voice is refused, so the voices held never
           churn among equals;
         - **each play evicts the least important of the voices and itself,** which leaves the most important whatever
           order a frame's plays come in, and the frame's starts go most important first, so with room in the graph for
           fewer the least important are refused, their voices freed;
         - **a sound's limit is checked before the mixer's,** taking one of its own by its rule even with the mixer's
           room, as FMOD's Max Instances and Unreal's Max Count limit an event's own (RESEARCH.md § 23.3);
         - **two rules now, `Quietest` and `RefuseNew`:** `Oldest` waits for step 4's random volume, before which a
           sound's voices differ only in age and `Quietest` already takes the oldest, and `Farthest` for step 6's
           emitters, so neither enters as a rule no case can tell apart.
         Red first on 12 cases against a stub that never stole and started a voice at its play; two green on it and one
         written after, each proved by mutation. Two voice cases' setups no longer held what they meant: `refusedPlays`'
         buffer refusal moved to the update, and `voiceStopRefusals` started its voice before filling the backlog,
         since an unstarted voice's stop takes no command; neither expectation was loosened. 36 mutations, 35 caught,
         one of them by a hang, and 1 shown equivalent, which step 4's random volume must hold (SPEC § Proved by
         mutation, The voices' limits). 608 cases natively in debug, none failed, and 588 on wasm in debug. Its cost:
         the loop's web code re-recorded on each route, `TooManyVoices`' message 118 B longer, 116 to 128 B raw on the wasm, its code and the worklet's
         unchanged, no function of `audio::sound` linked; the FEATURES budgets 140.1 KB, WAV's 1.6 KB. The sfx's rows,
         Voices, Voice limits and stealing and Priority among them, stay `planned` until step 7 measures the sfx, as
         the loop's rows waited for its records.
       - **Next:** step 4, the picks drawn from the mixer's seed, random pitch and volume, and `Oldest`, with a case of a
         sound at its limit whose play is quieter than each of its own voices, which step 3's equivalent mutation waits
         on.
       - **The empty `kama.lock` at the package's root,** dated 2026-12-15 and untracked, is not this session's, and is
         left as found.

       **At the second session of 2026-12-14** (the owner: "lets start the next session"):
       - **Step 0:** every repository was clean and even with its origin, and every sibling at kyoten's `.siblings` once
         `fps` was fast-forwarded to `2bba424`. kyoten's pin is 0.9.1152. This package's gate was green on `0346390`
         as the baseline: 2,464 lines `ok`, none skipped, 12 min 48 s, on 0.9.1136. CI on `0346390` was green on Linux
         and Windows, and its macOS job was cancelled after GitHub found no runner for 28 minutes.
       - **kama's `dev` on origin, read from `26c2b063` to `c3ba9e37`** (0.9.1143 to 0.9.1161):
         - **0.9.1149** (KR-502's step 1): the owner walk and the `@noheap` requirement retire on a `recover` region.
           The package has no `recover` region, and its `@noheap @noparks` callbacks are untouched by it.
         - **0.9.1153 to 0.9.1155,** which the move to kyoten's 0.9.1152 does not reach: a raw element bound to a
           contract is borrowed in place, a borrow's mint over a fixed array's element takes the element's place, and a
           raw pointer is never the value it points at.
         - **Past the pin:**
           - 0.9.1156, KR-531: `const` is deep through a copied `Shared` or `Weak`, which the package's `const fn`s over
             its `Shared` state must meet when it moves past it;
           - 0.9.1157: a store through a `ref` method's place drops the old value (kyoten's KY-85).

         None touches a KAUD entry.
       - **kama-jolt `8a22a0c` on arm64,** standing in for CI's macOS job, which GitHub never ran: its gate on kyoten's
         pin was green, 210 cases natively and 209 on wasm, debug and release, the scene's hash held under
         `reproducible-float` (kyoten's FIRST-SLICE).
       - **Decisions 100 and 101** (`3400c3d`, the shape `11b5298`). Mapping the loop's rows against SPEC.md found two
         things AUD-29 lists unbuilt: the loader that picks a web route by `crossOriginIsolated`, and a device's
         errors with their cause. The owner took building both before the *Done* ("Build it in AUD-29 (Rec.)" to
         each). For the shape, the owner took "Events in order (Rec.)", once Web Audio 1.1's text, Chromium, miniaudio,
         Wwise and FMOD were read at source (RESEARCH.md § 22). I had told the owner that Godot ships one web build,
         which was wrong: it ships two templates and an export takes one. Decision 100 records it as read.
       - **The feature map's guard** (`1379199`): a built row's test is held by its golden or by cases printed
         `<test>: …`, and its budget by its example's records, `<n.n> KB · <n.nn> MB, the loop's` (the page build's
         web code and the context's memory on wasm32) or `<n.n> KB, what <flag> adds to the loop's`, a cost's causes
         after `; `. 13 crafted repositories, red first under the old rules; 22 of 22 mutations caught, one after the
         crafted reason's brackets were made not to cancel.
       - **The loop's 26 rows** (`a4db3d5`): 20 built and 6 partial, each `123.5 KB · 2.34 MB, the loop's`, WAV's
         `1.6 KB, what WAV adds to the loop's`, decision 99's causes on their rows. To hold each row by name, 49
         cases moved to their row's name and five groups were renamed whole. The gate was green on real output: 2,477
         lines `ok`, the baseline's and the guard's 13, each old group's count the sum of its new ones.
       - **Decision 102** (`2978109`): CI on `a4db3d5` was red on Windows, the ring's million commands stopped at 256
         with the consumer reporting 0 seen, its thread made and not yet run. At the owner's "Separate start bound
         (Rec.)", the consumer says it has started, the window counts from the producer seeing that, and the start has
         a bound of its own. 15 of 16 mutations caught, the other shown equivalent; CI green on Linux, Windows and macOS.
       - **Decision 101, built in three parts, each red first:**
         - the context reads its device's events at each update (`10b59a8`): 19 of 19 mutations caught, CI green on
           all three;
         - the miniaudio device's, from miniaudio's notifications, in a ring of many writers (`5e8c24a`): 25 of 25, one
           by a hang, two after their cases were sharpened;
         - the web device's, from its page context's `error`, read once the task that fired it has ended (`ab1e1a4`):
           18 of 19, the other shown equivalent. The gate found the last bug: in Firefox, debug, `main` in a worker, a
           device closed while its start was under way kept an error told after, since the page's close waits for the
           start (decision 80); the program's close now marks the context quiet. Holding Firefox by no `error`
           arriving was dropped: a dispatched `error` reaches the listener in every browser, so each case runs in both.

         The loop's web code grew 170 to 331 B a build, its records rewritten with the reason. The gate was green on
         `ab1e1a4`: 2,543 lines `ok`, none skipped, 18 min 12 s, its two times warning under the machine's load.
       - **Decision 100, built** (`66caee0`): `examples/loop/site/index.html` picks `isolated/` or `page/` by
         `crossOriginIsolated`, and the gate serves one site both ways with `tools/route-page.mjs` in Firefox and
         Chrome for Testing, after 4 crafted pages hold the tool. 21 of 21 mutations caught, three by a hang, one after
         a crafted page made the batches arrive out of order.
       - **AUD-29's *Done*** (`927626f`): each item held by the gate; the row retired with AUD-2, AUD-4, AUD-7, AUD-9
         and AUD-14, the other parts rows naming their next slice; NOW is AUD-43 and AUD-44, then AUD-45. Writing the
         CHANGELOG found SPEC.md's modules table 19 exported names short, decision 101's among them.
       - **The move to kyoten's pin, stopped by a bug in kama's std.** kyoten moved to 0.9.1165 during the session
         (`15d7d5d`), so the Mac's pin was rebuilt at it, and a gate already under way on 0.9.1152 was stopped, its
         `kama check` green first. KR-531's deep `const` refused six sites. Five were the nodes' parameter getters, now
         plain `fn`s, which builds on both compilers (`7550801`, a breaking CHANGELOG entry; the native tests' 512
         cases on 0.9.1136). The sixth is std's: `FixedArray`'s fill with copies is refused for an element that holds a
         `Shared`, though nothing calls it (KAMA_GAPS.md KAUD-22). So the package builds on no kama from 0.9.1156 and
         stays on 0.9.1136. On 0.9.1165, KAUD-20 is fixed (0.9.1150), and KAUD-2, KAUD-19 and KAUD-21 reproduce.
       - **Next:**
         1. **CI on `7550801`** and on the records' commit; a red is fixed first.
         2. **KAUD-22, for the owner:** wait for kama's fix, or a stopgap that keeps the package building on current
            kama, each of the two `FixedArray`s of optional buffers holding a row type that is not `Copyable`, so std's
            fill is never instantiated, removed with kama's fix. It matters once a program on kama 0.9.1156 or later
            builds the package: kyoten's audio module, or cosmic-forge's CF-24.
         3. **AUD-43, then AUD-44,** each claimed first, red first; then AUD-45.
         4. **The move to kyoten's pin** once KAUD-22 is answered, a commit of its own on `7550801`'s port.
         5. The second session of 2026-12-13's items 3, 4 and 5 stand: what each build carries that it cannot run, the
            gate's last word on itself, and KAUD-21.
         6. A guard holding SPEC.md's modules table to each module's exports, which drifted 19 names unseen.

       **At the second session of 2026-12-13** (the owner: "lets start the next session"):
       - **Step 0:** every repository was clean and even with its origin, every sibling at kyoten's `.siblings`, and
         kama's `dev` on origin still `26c2b063`. This package's gate was green on 0.9.1126 as the baseline (2,274 lines
         `ok`, 13 min 7 s), and kyoten's on `3fbc9db` on 0.9.1136 (6,307 lines `ok`, none skipped, 1 h 24 min).
       - **A power cut at about 12:55** stopped both gates and restarted the Mac. Nothing was lost: step 1's change was
         uncommitted and intact, both repositories passed `git fsck`, and nothing was left running. kyoten's spin case
         had written its misspelt binding into its fixture for one run and was cut off before writing it back, so the
         fixture was restored with `git checkout` (kyoten's FIRST-SLICE records it).
       - **Decision 93** (`b5360b0`): on a virtual output the real-output leg leaves out its stalls' 3,000-frame
         ceiling, the owner's "Ceiling off on virtual (Rec.)", which fixed `45b2b9b`'s macOS red. A case on crafted
         counts and the gate's `virtualSays` on crafted logs; 17 of 18 mutations caught. CI green on every runner.
       - **The move to 0.9.1136** (`549ba00`), kyoten's pin: the gate green with no source changed (2,283 lines `ok`,
         as on 0.9.1126 just before); KAUD-2, -19 and -20 reproduce, and KAUD-5 stands. CI green on every runner.
       - **Decision 91 built** (`f49f836`): the browser leg on each browser's fake output under
         `KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1`, which `ci.yml` sets. Firefox's mock holds its latency to 0, which says the
         fake output reached the browser. 27 of 29 mutations caught. The gate green on real output (2,299) and on fake
         outputs (2,296). CI: green on Linux and Windows, red on macOS in Firefox's page route on its mock, debug and
         release (decision 94).
       - **`examples/loop`'s step 4** (`a11d65c`): `loop live` on the web's isolated route, on the fake outputs
         (decision 92), read through an analyser on the worklet's node, each window held where it lies in the offline
         render, in Firefox and Chrome for Testing, debug and release. 12 of 13 mutations caught. The gate green, 2,307
         lines `ok`. CI: green on Linux and Windows. On macOS the loop's web legs passed in both browsers, debug and
         release, and Firefox's page route was red again, as on `f49f836`.
       - **Decision 94** (`8e7e298`): Firefox's mock renders 10 ms, then sleeps 10 ms, so its clock runs slower than real
         time, about 0.2 to 0.3 of it on the runner (RESEARCH.md § 20.4). The page route's two checks that take the
         page's seconds as the audio's are left out on it by name, the owner's "Skip 2 checks on mock (Rec.)". Red first:
         5 of the gate's 8 new crafted logs, and the committed program's Firefox run read by the new guard. Green at
         rest and at background priority, where both checks had failed. 22 of 23 mutations caught. The gate green on
         fake outputs (2,315 lines `ok`, the 8 skips said) and on real output (2,315, none skipped). CI: green on Linux
         and Windows. On macOS both checks were left out as said, and the close case was red, debug and release.
       - **The close case counts its own objects**: on CI's macOS runner, an earlier case's context and node were let
         go after the close case began, so it read "-2000 more … 2000 when the case began, 0 after". The case now waits,
         within its deadline, until the page holds none of an earlier case's. Red first with a probe holding a lost
         context's release 150 ms; green in Chrome for Testing and on Firefox's mock, debug and release; 2 of 2
         mutations caught (SPEC.md § Proved by mutation).
       - **CI on the close case's commit** (`513ff44`): the page route green on macOS, and two reds elsewhere, each a
         first. On macOS the loop's isolated route in Firefox, debug, on its mock: a read whose newest frame was the
         start's quantum's last, 37 frames of silence then the loop's first 27, which the placement called nowhere in
         the loop; the run now places it at the start, and holds that first on crafted windows (5 of 5 mutations
         caught). On Windows the ring's million commands: the consumer drained nothing in the producer's 5 s, which a
         probe starting it 6 s late reproduces word for word; the words now say what the consumer had reported and the
         producer's longest gap between checks, so a recurrence tells a late thread from a paused machine.
       - **`examples/loop`'s step 5, the page route, and decision 95** (`a2a8141`): `loop live` on the `WEB_PAGE` build, its
         worklet's instance packed from `examples/loop/instance/` and opened on a Blob URL, played exactly in debug
         and was silent in release. kama packs a build's files into its worklet build too, and a worklet cannot fetch
         them: the release instance waits on emscripten's data loader forever, and the debug one starts without them
         (RESEARCH.md § 21). The owner took "Gap + guards (Rec.)": KAUD-21 filed; the loop's WAV named in a `FILES`
         group, its instance the player's with none; the gate failing an instance that carries the loader; the
         processor reporting an instance that waits at its start as lost (6), a new page case on a fake one; and
         `loop live` failing as soon as its context closes. 8 of 8 mutations caught. The gate green on real output,
         2,333 lines `ok`, none skipped.
       - **CI on the placement's and the words' commit** (`9cb6f8e`): green on every runner, macOS in 28 min.
         Step 5's run, on `a2a8141`, was cancelled by it, its Linux job green.
       - **Decision 96:** the loop's player measured on both web routes, each held to its own record, the page route's
         the headline, the owner's "Yes, measure both, page route as the headline".
       - **Decision 97:** the player takes `--volume`, and the gate runs it natively at volume 0 on every machine, the
         owner's "yes, add --volume and run it at 0 everywhere".
       - **Step 6's first part, the player plays** (`0a1fcdb`): `loop play [--volume <0 to 100>]`,
         natively on the default output and on the web on either route, saying the gain read back from its node and the
         clock it reached. The gate refuses 7 malformed volumes, plays it natively at volume 0, debug and release, on
         this Mac's real output in silence, and on the web on both routes in both browsers at `--release`, and reads the
         clock reached itself (`playedThrough`). A machine with no output skips the native run only where the
         real-output leg skipped the same mode. The loop now follows the template: its `main` is gated out of the
         worklet's instance beside a stub, which took the release instance from 108,048 bytes to 106,125. 16 of 16
         mutations caught, none heard: a native run a mutation could sound was stopped at its gain line, before the
         source starts. The gate green on real output, 2,376 lines `ok`, none skipped.
       - **Step 6's second part, the web code held to its record** (decision 96): `tools/web-size.mjs`, from
         `@kama/graphics`' ratchet for its cube, holds each route's player, built at `--release` as a player gets it
         with its harness left out and run through Closure, to `examples/loop/web-size.json` at brotli quality 11. The
         page route, the headline, is 123,321 B: its wasm 76,470, its JS 13,722 and its worklet's instance 33,129,
         which ships among the page build's packed files. The isolated route is 89,994 B: its wasm 76,414 and its JS
         13,580. Both are on kama 0.9.1136 and emcc 7.0.4. `tools/update-web-size.sh <page|isolated> "<why>"` alone
         writes an entry. Red first on the tool's absence and then on no record; 21 crafted cases and 2 crafted Closure
         files; 21 of 21 mutations caught. The gate green on real output, 2,404 lines `ok`, none skipped.
       - **CI on the ratchet's commit** (`86c0a73`): green on Linux and macOS, the records holding there to the byte.
         Red on Windows on 3 of the tool's crafted cases alone: each named the record by the gate's absolute path, which
         msys hands node converted (`/d/a/...` as `D:/a/...`), so the words differed from the case's by the path, every
         verdict right. The cases now run in their own folder on the record's bare name, as the WAV's do since
         `45b2b9b`; a mutation naming the record by its absolute path turns all 3 red. The player's commit, `0a1fcdb`,
         was green on Windows and Linux, its macOS job cancelled by the newer push.
       - **Decisions 98 and 99,** on the loop's costs, measured by a new harness run, `loop cost`. Natively at release
         the render costs 1.457 ms of one core per second of audio; wasm at `-O3` 2.06, and at `-Oz` 5.44. The decode
         costs 0.025 ms a second. The context draws 2.39 MB. Memory is held on every leg, and times on each machine that
         has a record (98, the owner's "Memory held, times per machine (Rec.)"), amended the same day to compare the
         times and warn, never fail. A profile put 31 % of the render in walks over every declared slot and 28 % in the
         offline output's copy, so AUD-43 and AUD-44 fix them after AUD-29 records today's numbers with their causes
         (99).
       - **Step 6's third part, the costs measured, memory held and times compared** (decision 98): `loop cost`, the
         harness's run, and `examples/loop/cost.json`, written only by `tools/update-loop-cost.sh <memory|times>
         "<why>"` and read by `tools/loop-cost.mjs`. Memory is held natively and on wasm: the context draws 2,394,428 B
         and 2,340,496 B, the buffer 384,200 B and 384,124 B. Times are compared on this Mac, which names itself
         `mac-mini-m4` in its own `.scratch/env.sh`: render medians of 1.339 ms natively, 1.961 on wasm and 5.121 at
         `-Oz`, decodes of 0.022 and 0.027, at a load average of 1.6. A first recording was taken again: one of its five
         native runs read 1.619, the others near 1.33, which would have widened that leg's band to 0.88 ms either side.
         A time over its record warns with the machine's load and passes (decision 98, amended): while kama's suite ran
         beside it, the native render read 1.57 to 1.84 ms. A second of audio is the frames the render or the decode
         made over their rate, so the cost is the audio's made, whatever length was asked. The player's web code grew
         191 B on the page route and 72 B on the isolated route, since it refuses `cost` by name, and both records say
         so. 42 crafted cases; 37 of 38 mutations caught and one more shown equivalent and dropped. The one not caught,
         no warm-up, changes the times alone, and its run warned.
       - **Step 6's fourth part, what the WAV decoder adds** (decisions 83 and 96): built with `AUDIO_WAV` off, the loop
         makes its buffer from the file's samples itself (`decoded`'s twin in main.kama, beside `fileSamples`, moved
         there from the harness) and says so. The gate builds it so three times: the harness natively at release, its
         `loop offline` held to the file and the same golden, so that buffer is the decoder's to the bit; the native
         player at release, played at volume 0, which must say it, where the other players must not; and the page
         route's player, `page-no-wav`, a third build in `examples/loop/web-size.json`: 121,907 B against the page
         build's 123,512, so the decoder adds 1,605 B (its wasm 1,611 B more, its JS 6 B less, the worklet's instance
         the same bytes). Red first on the program before it, whose builds without the decoder were refused their
         decode; 10 of 10 mutations caught, and an 11th, the instance built with the flag on, shown equivalent. The cost
         step's comment, still saying times are held, is corrected.
       - **AUD-45 added, after AUD-43 and AUD-44:** the loop's render held as the instructions it executes, which no
         load moves, counted by Valgrind's cachegrind on CI's Linux job, so its CPU work is held as its size and memory
         are (ROADMAP_DETAIL.md § AUD-45).
       - **CI on parts 3 and 4:** on `5cda679` green on Linux and Windows, GitHub finding its macOS job no runner ("not
         acquired"); on `44f8be9` green on every runner, macOS among them. **Every repository is even with its origin
         and clean,** nothing is left running, and every sibling is at kyoten's `.siblings`: `../kama-gpu` `e758573`,
         `../kama-graphics` `ef0c73e` (0.2.0, which kyoten's engine now names), `../kama-jolt` `bf4f662` and `fps`
         `064014a` were fast-forwarded. kyoten's `.kama-pin` was rebuilt at 0.9.1152 (`7f9c5a4b`), kyoten's since this
         session, from a clean clone, and the workspace reinstalled on it. The package stays on 0.9.1136, kept in
         `.scratch/kama-pin-0.9.1136` and named by `.scratch/env.sh`, until its own move.
       - **Next:**
         1. If the ring's million commands stall again, its words say which: a gap past 5 s is the machine paused, and
            a short one with 0 reported is the consumer thread late to start. Each is the owner's to decide (the window
            counting only the producer's watched time, or a longer one), with the evidence.
         2. Step 6's rest (decisions 90, 96, 98 and 99):
            - the FEATURES rows, each reading `<n.n> KB · <n.nn> MB, the loop's`: the page route's web code and the
              context's memory, the two growth records the gate already holds, which the guard holds each row to. The
              WAV row's budget is 1.6 KB, the page build's less `page-no-wav`'s. Each row names its causes from
              decision 99, and the page route's memory holds the buffer's samples twice. Then AUD-29's *Done*.
         3. Measure what each build carries that it cannot run, for the owner. `audio::graph::Link` (decision 71)
            picks in place or by message at run time, so the isolated route's and the native builds carry the
            by-message side (`Posted`), which only the page route uses. The page build needs its in-place side, since
            an offline context renders in place on every route. A probe with the by-message arm left out of the
            isolated build says the bytes, and then the owner decides whether a build-time choice is worth it.
         4. The gate's last word on itself, as `@kama/graphics`' has: a run that printed a FAIL line fails, whatever
            its status. Today a check that prints FAIL and forgets to set `failed` passes, so part 1's and part 2's
            mutations dropping `failed=1` were not counted.
            Before it lands: on Windows's runner, which has no output, `loop play` prints its own FAIL line ("the
            context was refused: an option is outside what Web Audio allows") before the gate skips the run, as the
            real-output leg skipped its mode, and CI's annotation carries it. The default output opened there, and the
            context refused what it reported, where the open should fail with no output: find what the device reports
            on that runner, so the open says no output and the player prints no FAIL.
         5. When kama answers KAUD-21: the loop's WAV back at its root, its `FILES` group and the gate's two selects
            gone; `packsNone` and the processor's guard stay. *Done on 2026-12-28.*

       **Readied at the owner's word at the end of the session of 2026-12-13** ("Are we ready for next session?"):
       - **CI:** the move, `0c2ac12`, is green on every runner. `00f7a90` is green on Linux and macOS and red on Windows
         on the 5 crafted WAV cases alone: msys hands node the gate's absolute path converted (`/d/a/...` as
         `D:/a/...`), so each message differed from the case's by the path, every refusal itself right. `45b2b9b`
         checks each copy on its bare name: green on Windows and Linux. **Its macOS run was red on the real-output
         leg's stalls alone, the first red of that bound anywhere:** "three stalls of 6 ms were 7 underruns of 3444
         frames", over the case's 3,000 (SPEC.md's 1 to 3,000; this Mac counts 3 of 876 to 888). The runner's virtual
         output (decision 79) added underruns of its own, about 780 frames over the three stalls', and the case,
         untouched by `45b2b9b`, was green there on `0c2ac12` and `00f7a90`.
       - **kama's `dev` on origin is read from `51fd156d` to `9b214459`** (0.9.1135 to 0.9.1137): a native webgpu build
         finds its SDK beside the compiler (KR-518), and a query's and a hover's answers name types (KR-520, KR-521).
         They change the compiler's webgpu lookup and its query tooling alone: nothing this package builds, and no KAUD
         entry. **Read on to `26c2b063`** (0.9.1138 to 0.9.1142, past kyoten's pin):
         - KR-502's step 1: a recovered panic drops what was built and in flight, every body a region reaches keeping
           a frame of its owners, and `recover:` taking a case with no payload. The package has no `recover` region.
         - KR-496: std's copy constructors and fills, `FixedArray`'s among them, leave nothing counted by nobody when an
           element faults. It is a cost to measure on the real-time paths when the package moves past 0.9.1136.
         - 0.9.1142: a mutating call or a `ref` loop on a module `static` counts as a write. The package has none.

         None touches a KAUD entry.
       - **kyoten moved to kama 0.9.1136 during the session** (`856223c0`, kyoten `64baa6d`, the Windows box's).
         This Mac's `.kama-pin` was rebuilt at it from a clean clone (46 s), and 0.9.1126 is kept in kyoten's
         `.scratch/kama-pin-0.9.1126`, which this package's `.scratch/env.sh` names until it moves. **The move is
         tried, read-only:** `kama check` on 0.9.1136 is OK on `kama.json`, `tests/kama.json` and
         `examples/loop/kama.json` in every configuration (3, 6 and 4), so the move is its suite, the KAUD repros and
         the floor.
       - **Every repository is even with its origin and clean,** and every sibling is at kyoten's `.siblings`: `fps`
         was fast-forwarded to `116838a`, the commit recorded there.
       - **Nothing is left running:** no worktree, browser or `kama run`.
       - **The Mac ran out of memory at 02:21,** with this session idle. VS Code's crash reporter held 5.4 GB beside
         an 11.7 GB VM. Every program started under VS Code, both sessions' runs among them, hands its crash to VS
         Code's reporter, and kama's suite's planned crashes had left 12,005 dumps there, 15 GB, which it reread at
         each start, uploads on. They were cleared, and the reporter turned off (`"enable-crash-reporter": false` in
         `~/.vscode/argv.json`, from VS Code's next start), at the owner's word. macOS's own crash reports stay.
       - **Next:**
         1. CI first: the real-output leg's stall bound on the macOS runner (run `49129816606`). Its annotation
            carries the FAIL line. The job's whole log, with the leg's `real-output:` line, needs a signed-in request
            (the API answers 403 without one), so ask the owner for it or read it from a rerun. Then lay out with the
            owner what a virtual output's own underruns ask of the bound under
            `KAMA_AUDIO_OUTPUT_VIRTUAL=1`, as decisions 79 and 87 did. A bound is loosened only as a decision, with
            its reason.
         2. Move this package to kyoten's pin, 0.9.1136: its suite, the KAUD repros and the `"kama"` floor, a commit
            of its own; then `.scratch/env.sh` back to kyoten's `.kama-pin`.
         3. Decision 91: `KAMA_AUDIO_BROWSER_OUTPUT_FAKE` on CI's macOS runner, red first, its skip guarded.
         4. `examples/loop`'s step 4: the web's isolated route `loop live` on the fake outputs (decision 92), which
            replaces `src/weblive.kama`'s refusal. Then step 5, the page route, and step 6, the measurement and
            AUD-29's *Done* (decision 90), with the owner's question of which build is the loop's.

       **At the session of 2026-12-13** (the owner: "lets start the next session"):
       - **Step 0:** every repository was clean and even with its origin, and every sibling at kyoten's `.siblings`.
         kama's `dev` on origin was still `51fd156d`, and CI green on `0b97bfb`. This package's gate was green on
         0.9.1113 as the baseline (2,250 lines `ok`), and kyoten's on `71c4943` in its checkout (6,207 lines `ok`,
         1 h 43 min).
       - **The move to 0.9.1126** (`0c2ac12`): the gate green on it with no source changed, 2,250 lines `ok`. KAUD-2,
         -19 and -20 reproduce, and KAUD-5 stands. CI green on every runner.
       - **AUD-29's *Done* claimed** (`8d08b1c`). Its macOS run was red on the page route's rendering case in Firefox,
         release: the browser's own context stopped at 0.069 s, its output never heard, the far side alive (RESEARCH.md
         § 20.3).
       - **`examples/loop`, steps 1 to 3 of 6:**
         - its WAV (`8b2be5a`, decision 88);
         - its offline run and golden, natively and under node, debug and release (`00f7a90`);
         - its live run natively, over a recording device around the null device, every frame equal to the offline
           render's from the context's first (decision 89);
         - the player's build, which refuses both runs and ships the WAV alone.

         31 mutations, 31 caught (SPEC.md § Proved by mutation). The gate green, 2,274 lines `ok`.
       - **Each browser's fake output measured** (RESEARCH.md § 20.3), then **decisions 91 and 92**, each the owner's
         recommendation taken: CI's macOS runner runs the browser leg on fake outputs, and this Mac's full suite holds
         real output; `examples/loop`'s web legs run on them everywhere.

       **Readied at the owner's word at the end of the session of 2026-12-12** ("get things ready for the next
       session"):
       - **CI is green on every runner on `0b97bfb`**, and on `c68224d` before it: two green macOS runs in a row. The
         brief's two commits after it are docs alone, so they started no run.
       - **kama's `dev` on origin is read from `593999e2` to `51fd156d`** (0.9.1133 and 0.9.1134): a call chained on a
         refused call names the refused one (KR-516), and an override reaches its package anywhere in the graph (KR-517,
         which fixes kyoten's KY-82). Neither touches KAUD-2, KAUD-5, KAUD-19 or KAUD-20. kyoten's bump to 0.9.1134 waits
         on the owner's word, the Windows box's to make: **if kyoten's pin has moved past 0.9.1126 by the next session,
         this package moves to kyoten's pin then**, not to 0.9.1126.
       - **The move is tried, read-only:** `kama check` on `kama.json` and `tests/kama.json` on 0.9.1126 is OK in every
         configuration (3 and 6, 56 and 112 units), so 0.9.1121's `Castable<T>` source break does not reach this package.
         The suite, the KAUD repros and the `"kama"` floor are still the move's.
       - **Every repository is even with its origin and clean,** and every sibling at kyoten's `.siblings`:
         `../kama-graphics`, `fps` and `vr` were fast-forwarded to the commits recorded there.
       - **Nothing is left running:** no worktree, browser or `kama run`. kama's session's `t16.s` has ended.
       - **Next,** as the session's record below has it: CI; the move to kyoten's pin; `examples/loop`.

       **At the session of 2026-12-12** (the owner: "lets start the next session"):
       - **Step 0:** every repository clean and even with its origin. kama's `dev` on origin read from `42627f86` to
         `593999e2` (0.9.1130 to 0.9.1132: KR-502 D6, a panic in a lock window that may write never recovered; KR-515, a
         call has one type; KR-514, a generic inferring from a module constant), none touching KAUD-2, -5, -19 or -20.
         CI green on `fd51f44`. This package's gate green on the pin (2,246 lines `ok`, 11 min 31 s), and kyoten's as CI
         runs it, in a worktree with every sibling at its recorded commit (6,062 lines `ok`, 2 h 10 min beside this
         session's loops).
       - **The real-output leg's latency, decision 87** (`318c4ab`; RESEARCH.md § 20.1): a callback that starts late
         only shortens a reading, so the runner's misses measured its scheduler. Every reading was within −11 to +16 µs
         here at rest, beside 14 busy loops and at utility QoS. At background priority the median fell 23 to 176 ms
         short, while the longest stayed within −135 to +6 µs. The owner took "Longest reading (Rec.)": the leg holds the
         longest of its 21 readings and prints the median and the shortest. 5 latency mutations are caught by it, and
         the 2 on the unstamped path by the clock's and the null device's cases.
       - **The page route's far side stopping, CI's macOS runner alone** (RESEARCH.md § 20.2): the rendering case's
         `currentTime` stopped at 26 to 62 quanta, on `ef6372c`, `2d7d32e` and twice on `1dfb9a9`, in both browsers,
         debug and release. `c68224d` was green. It was not reproduced here in 55 runs, at rest and beside kyoten's gate
         at loads to 59; starving the browser at background priority timed out in its own build. In Firefox on
         `1dfb9a9` the device stayed open and Firefox's own render stalled near 0.16 s. Its words were sharpened in three
         commits, each held by cases and mutations:
         - the browser's own clock (`2d7d32e`);
         - CI's annotation keeping 1,200 characters of a FAIL line (`c68224d`);
         - the page counting how a far side was lost, 1 to 5, and the context's state (`0b97bfb`): a new case, a
           factory that fails, 15 page cases, 13 mutations, 13 caught.
       - **AUD-29's *Done* laid out, decisions 88 to 90** (`1dfb9a9`), each the owner's recommendation taken:
         `examples/loop` ships a WAV generated from the first golden's seeded noise and committed; its live output is
         held equal to its offline render frame for frame, natively through a recording device around the null device
         and on the web through an analyser; and its rows share its measurement, as the cube's do, WAV measured as what
         its flag adds.
       - **kyoten moved during the session:** the Windows box bumped it to kama 0.9.1126 (kyoten `e7343d4`) and moved
         `.siblings` to the packages' published heads (`1c63062`). This Mac's `.kama-pin` is still 0.9.1113, this
         package's own pin, so its gates stand.
       - **At its end:** CI green on every runner on `0b97bfb`, the second green macOS run in a row (`c68224d` before it).
         kyoten's `.kama-pin` rebuilt at 0.9.1126 from a clean clone (`be2d5e8c`, 55 s), the 0.9.1113 pin kept in
         kyoten's `.scratch/kama-pin-0.9.1113`, which this package's git-ignored `.scratch/env.sh` names until it moves.
       - **Next:**
         1. CI first. A page-route red on macOS now names the browser's clock, the context's state and how its far side
            was lost (RESEARCH.md § 20.2), so it can be laid out with the owner.
         2. Move this package to 0.9.1126, kyoten's pin: its suite, the KAUD repros, 0.9.1121's `Castable<T>` source
            break checked, and the `"kama"` floor, a commit of its own; then `.scratch/env.sh` back to kyoten's pin.
         3. AUD-29's *Done*: build `examples/loop` (decisions 88 to 90).

       **Readied at the owner's word at the end of the session of 2026-12-11, run on into 2026-12-12** ("get things ready
       for the next session"):
       - **CI is green on every runner on `fd51f44`**, WAV's commit. macOS's two reds of the session, the real-output
         leg's median latency and the page route's far-side render stopping at 0.069 s, came on its two docs commits
         before it (`d730bf3`, `ef6372c`), not on it; each is still the next session's first work, to reproduce under
         load and lay out, the real-output miss now seen twice in about seven runs.
       - **Every repository is even with its origin and clean.** `../kama-gpu` and `../kama-graphics` were fast-forwarded
         to their first publishes (`bb43ebb`, `e1cd12c`): `@kama/window`, `@kama/gpu` and `@kama/graphics` 0.1.0 went to
         the registry on kama 0.9.1126 on 2026-12-12, the Mac's other session's work. kyoten's `.siblings` is behind all
         four, and its pin at 0.9.1113: the Windows box's to record, after the owner's bump.
       - **kama's `dev` on origin is read from `be2d5e8c` to `42627f86`** (0.9.1127 to 0.9.1129): a cast the compiler
         evaluates answers what run time does (KR-506), a generic type's members at compile time (KR-507), and `This` as
         a type argument (KR-505). None touches KAUD-2, KAUD-5, KAUD-19 or KAUD-20, so the package stays on 0.9.1113 with
         kyoten.
       - **kyoten's `docs/design/audio.md` has decisions 83 to 86** (kyoten `203dbed`), as each decision binding kyoten does.
       - **No worktree and no browser is left:** kyoten's gate root is removed, and the mutation copy in
         `.scratch/aud21/mut/` is git-ignored scratch.

       **At the session of 2026-12-11, run on into 2026-12-12** (the owner: "lets start the next session"):
       - **Step 0:** every repository clean and even with its origin, kyoten one docs commit behind and pulled; kama's
         `dev` on origin still at `be2d5e8c`, read before; this package's CI green on `bb9b2f4`; its gate green on the pin
         (2,115 lines `ok`, 10 min 39 s). **kyoten's gate failed in 54 s on this Mac's own checkouts:** `../kama-window`
         at `98a5f0a` names kama 0.9.1126, past kyoten's pin, and waits on the bump. So it ran as CI runs it, in a
         worktree with every sibling cloned at `.siblings`' commit beside it (`git worktree add` under kyoten's
         `.scratch/gate-root/`, then `KYOTEN_SIBLINGS_ROOT=<that worktree> tools/siblings.sh checkout`, and the gate with
         `KAMA_WGPU_DIR` at `../kama-gpu`'s): green, 6,062 lines `ok`, in 71 minutes beside kama's own session.
       - **AUD-21 claimed** (`d730bf3`), **its layout measured and decided** (RESEARCH.md § 19; decisions 83 to 86,
         `ef6372c`), each answer the owner's, two of them after a second question (above); kyoten's KYR-29 gained the
         conversion at authoring (kyoten `49dc33c`).
       - **WAV built** (`fd51f44`, SPEC.md § Decoding): `decodeAudioData` and its polled request, `AudioError::Encoding`,
         and WAV read in kama in the internal module `audio::codec` behind `AUDIO_WAV`. 32 decode cases, each WAV held to
         dr_wav's samples bit for bit, the first 25 red first; 25 mutations, 25 caught; a gate leg built with the flag off.
         The gate green but for AUD-21's row grown past 400 characters, shortened in the same commit.
       - **CI, read at the session's end:** `d730bf3` failed macOS's real-output leg, its median latency 3.87 ms against
         the open's 4.75, the second time in about six runs, so it is no longer left as it is (above). `ef6372c` failed
         AUD-21's row on every runner, fixed in `fd51f44`, and on macOS the page route's case "an AudioContext over it
         renders on the far side" again: `currentTime` 0.069 s after 8 s, 26 posts, at most 149 ms between reads, the
         0.08 s failure of the second session of 2026-12-09, which a thrown processor's loss did not explain. On
         `fd51f44` Linux was green and Windows and macOS were running when GitHub's unauthenticated quota ran out.
       - **Next:** CI first: read `fd51f44`'s Windows and macOS; then reproduce each of macOS's two on the Mac under load
         (RESEARCH.md § 18.3's busy loops) and lay each out, a timing bound being the owner's to loosen, with its
         measurement. Then AUD-29's *Done*: `examples/loop` natively and in both pinned browsers, decoding its WAV, its
         costs measured, the WAV decode's among them, so FEATURES.md's WAV row turns `built` with a budget measured on
         the package (RESEARCH.md § 19.2's are the probe's); then AUD-30's first part (decision 62).

       **Readied at the owner's word at the end of the second session of 2026-12-09, run on into 2026-12-11** ("get
       things ready for the next session"):
       - **CI is green on every runner on `bb9b2f4`**, the session's last commit (Linux in 8 minutes, Windows in 10,
         macOS in 27), so the move to 0.9.1113 and the gesture cases in a worker hold on each. `b6adffe`'s run was
         cancelled by the pushes after it, which carry its fixes.
       - **Every repository is even with its origin and clean:** `../kama-window` was fast-forwarded six commits (to
         `98a5f0a`: its own pin at 0.9.1126 and WIN-24 among them) and the fps clone seven (to `fcd9215`, `.siblings`'
         commit). `../kama-window` and `../kama-jolt` (`0054a69`, its first publish) are ahead of kyoten's `.siblings`:
         kama-window's move waits on kyoten's bump to 0.9.1126, the owner's to say (kyoten's FIRST-SLICE), and neither
         is this track's to record.
       - **The probe worktree is removed** (`wt-gate`, clean), and no browser is left running.
       - **kama's `dev` on origin is read from `ec35da78` to `be2d5e8c`** (0.9.1114 to 0.9.1126, 24 commits): a `Map`
         whose growth a recovered `hash()` panic interrupts leaks nothing (KR-496's half); a NaN prints `nan` everywhere;
         `cast<T>` runs at compile time and its result takes an operator; a float converts to an integer when its
         truncation fits, and `try cast` takes a float (0.9.1120); a cast through a type parameter needs a bound that
         promises it, `Castable<T>` or `Truncatable<T>` (0.9.1121), and this package casts through none; `kama run`'s
         browser input on macOS (KR-508 to KR-511); and KR-485's first capture. None touches KAUD-2 or KAUD-5, so the
         package stays on 0.9.1113 with kyoten.
       - **Open and watched:** the real-output case's median latency missed once on macOS's runner (3.90 ms against the
         open's 4.75 ms, one run in four), left as it is unless it comes again.
       - **The next session goes on with AUD-21, WAV first, from its layout,** its row claimed in ROADMAP.md before the
         work. The layout brings the owner three questions, each measured or compared first:
         1. **How a program opts into a codec** (decision 23: "each codec is a module a program opts into"), since kama
            compiles a package's C into every program that imports anything from the package: a package per codec, a
            flag the program sets (a `csources` entry gated by `compileFor`), or the linker dropping a decoder nothing
            calls. Measure a minimal consumer's web build, with brotli, and its native binary, with dr_wav compiled in
            and called, compiled in and not called, and left out.
         2. **WAV's path to kama:** a WAV is a RIFF header over PCM, small enough that a reader written in kama may be
            the production answer from the start, against dr_wav vendored behind the seam as decision 23 names it, its
            kama path stated (how kama code replaces it, and when).
         3. **The decode call's shape:** Web Audio's `decodeAudioData` is asynchronous and resamples to the context's
            rate; decision 23 keeps a decode off the audio thread, and decision 24 converts a whole buffer with
            libsamplerate's best. So: whether a decode is a request polled as a render is, and whether AUD-21's first
            part brings libsamplerate, or refuses a WAV at another rate until it comes.

         **Laid out on 2026-12-12, each answer the owner's:** each codec a flag a program turns on, all off (decision
         83); WAV read in kama, its loops checked once and at C's speed (84); a decode a request the program polls (85);
         and a decoded buffer keeping its file's rate, converting at authoring the author's choice (86). The
         measurements are RESEARCH.md § 19, and two kama gaps went to KAMA_GAPS.md (KAUD-19, KAUD-20). WAV was built
         the same session, below.

         Then AUD-29's *Done* (`examples/loop` natively and in both pinned browsers, its costs measured, its FEATURES.md
         rows `built`), then AUD-30's first part (decision 62), which kyoten's audio module binds for the fps.

       **At the second session of 2026-12-09** (the owner: "lets start the next session"): every repository even with
       its origin (`../kama-window`, `../kama-gpu` and `../kama-graphics` ahead of kyoten's `.siblings`, the Windows
       box's to record), kama's `dev` on origin still at `b6fd6099`, and the gate green on the pin in 8 min 45 s (460
       natively, 450 on wasm, 3 goldens on each leg, the real-output leg, the whole browser leg). CI, read on `f55f939`
       and `72c7214`, is being fixed in order, each fix red first:
       - **The browser leg on macOS's runner alone** (`35d08c8`): kyoten's `KAMA_BROWSER_LEGS`, `0` on Linux and
         Windows, `1` on macOS. 12 crafted cases, 16 mutations caught. CI's Linux run on it skipped the leg by name.
       - **The pinned Firefox never updates itself** (`8e511c7`): kama-graphics' `tools/fetch-browsers.sh`, byte for
         byte, and its cases, with one more (the folder is the home node reads). This Mac's own
         `~/browsers/firefox-160.0` has no policy yet, and macOS refuses a write into an app that has run: the
         script, run here, would refuse it, naming the folder to remove.
       - **stall-watch's cases ask it what this machine lists** (`1680744`): the Windows failures reproduced here with a
         `uname` answering `MINGW64_NT`; one predicate, `tools/stall-watch.sh --lists`, and a case pinning its rule.
       - **CI's Linux runner gets a virtual output** (`748e0e4`, decision 61 revised at the owner's word): PulseAudio's
         null sink, and the guard asks `pactl` on Linux.
       - **The output timestamp is held to what the context has rendered** (`0546a09`, decision 77, the owner: "Cap in
         the context (Rec.)", after asking what other libraries do: Chromium caps its own at `currentTime`). The page
         route read the browser's live timestamp against a snapshot a quantum old; on this Mac the output's 22 ms hid it
         (20 runs alone and loaded, 0 failures; a probe: 804 to 1,060 frames behind). 1 case, 6 mutations caught.
       - **AUD-40's Linux half, and CI's virtual outputs** (`dc5c0c0`, decisions 78 and 79, both at the owner's word):
         PulseAudio's timing info stamps each callback; Linux's virtual output is PipeWire's null sink, PulseAudio's
         having starved the stream; and every runner, its output virtual (the macOS runner's 0.35 to 0.65 % slow,
         PipeWire's in a VM 1.7 %), leaves the 1 ms rate bound out by `KAMA_AUDIO_OUTPUT_VIRTUAL=1`, which every
         machine's full suite holds. Reproduced and proved in a podman container on this Mac (`.scratch/aud-ci/linux/`,
         kama-dev's Ubuntu 24.04, kama built there at the pin).
       - **A web device closed while its worklet starts has its page's close made once the start has ended** (decision
         80, the owner: "Close after the start (Rec.)", after asking for the production answer). CI's macOS runner had
         the stack-sizing case's devices never reading `Closed`; reproduced here beside kama's session's iOS sweep and a
         build of kama (1 of 12), a step marked in the case's words showed the start stuck at "its processor asked":
         Chrome's worklet never answered a context closed meanwhile. Red deterministically first (both closes made at
         the start's step 1), then 0 hangs in 16 runs beside a compile storm (loads 41 to 62); 5 mutations caught, one
         after the case's record of the close was made to keep the first close made.
       - **CI on `df5b139`: Linux and Windows green, and macOS's stack-sizing case passed.** macOS's page route, release
         in Chrome for Testing, failed two cases: the posts' buffers (54 made for 380 posts, idle), and a new one,
         `currentTime` at 0.08 s after 8 s, while the browser's own output timestamp read a performance time of about
         now: the browser's context was rendering and heard, the far side's clock as the page saw it stopped about 30
         quanta in. The run's log holds the program's lines alone, so the browser's console is not on CI.
       - **A far side whose processor throws loses the device** (`98aea09`): the page never listened for the node's
         `processorerror`, so a processor that threw, a trap in the far side's instance among the ways, left the device
         `Running` and silent for good, which fits the 0.08 s case. Now it reports the far side lost, and the device
         reads `Closed`. 1 case, a crafted instance whose render throws: red first ("after 8000 ms it read Running"),
         then green; the handler removed is that red, and reporting kind 3 in place of 4 was caught. Both cases' words
         now name the longest the page went between two reads of its posts and the most posts waiting at one, so
         CI's next red says which it was. The gate green here (2,083 lines `ok`).
       - **The posts' buffers, measured, and decision 81:** the far side posts every quantum and keeps at most 32
         buffers handed back, and the page reads its posts only when the program updates; with the page's reads stalled
         here, 100 ms made none past the pool, 250 ms 98 (106 posts waiting), 1 s 380 (388), 5 s 1,872 (1,882):
         linear, about 375 buffers a second made on the audio thread and as many posts waiting, without bound, as a
         hidden tab's paused `requestAnimationFrame` would leave them. CI's 54 is one stall of about 200 ms. The owner
         took "Post only with a buffer (Rec.)" (decision 81).
       - **Decision 81 built** (`3bd51dd`): `FarPort` asks `ready` before each post, the far side skipping a quantum's
         post with none in hand and the next carrying its reports and rows; the processor makes its 32 buffers with
         itself and replaces one a post outgrows; the page hands back what a read read at its end, the flush carrying
         none. `ManualDevice`'s page route models the pool (`farBuffers`, `farPosts`, `farUnbuffered`), so every by-message
         case runs it. Red first: natively a far side of one buffer "posted 3 times with no buffer in hand", and on the
         page a second unread found 380 posts waiting; green after, 463 natively and 14 page cases, the buffers case now
         asking none made past the pool. A post of 48 gains' rows, about 1.2 KiB, holds the replacement. 9 mutations, 9
         caught: the check removed, or moved past the reports or the rows (each losing the constant's end), `ready`
         always true, no hand-back, hand-backs ignored, no replacement (33 waiting), a pool of none, and of 64. The gate
         green here (2,091 lines `ok`).
       - **The null device's 1 ms bound, measured, and decision 82** (`1d7e5ea`): a null device's only clock is its
         thread, so under contention its rate measures the machine (4 of 40 spans past 1 ms at background priority
         beside 14 busy loops), and decision 65's bug put back misses about as far (13 of 40, to 2.16 ms), while the
         `clock` cases catch that bug six ways. The owner took exact wiring with no bound: the live case now holds that
         every callback's frames reach the clock (the frame heard after a stop and its callback's are all the render
         had) and that each frame heard is placed between kama's clock reads around its run, and prints its rate. Green
         on its first run, then 5 mutations, 5 caught: frames off by one, kama's clock 100 ms ahead or behind (each also
         by the entry case), a start not beginning a run, and decision 65's bug (the six `clock` cases). Under background
         priority beside 14 busy loops every case passed, the rate printed at −1.52 to +0.77 ms.
       - **CI on `98aea09` and `3bd51dd`:** Linux and Windows green on both. macOS on `98aea09` failed the buffers case
         as decision 81 found it, its words now saying why ("the page went at most 144 ms between reads, and found at
         most 55 posts waiting"); the 0.08 s case did not come again. macOS on `3bd51dd` failed three: the null device
         (decision 82's), the real-output leg, and the page route's 4 MiB case.
       - **The real-output leg closes its device before its case's memory goes** (this commit): its median latency
         missed on the runner (3.90 ms against the open's 4.75 ms, both builds), and the debug build then died, `Abort
         trap: 6`. The case had returned early with its device running, whose callback writes into the case's own
         cells, a frame that had gone. Shown with the latency check forced to fail: the device `Running` after the case,
         where it is now `Closed`; the abort itself did not come here, the stack laid out otherwise. The latency miss is
         a runner's virtual device under load, seen once in four runs, and left as it is unless it comes again.
       - **The 4 MiB case's ear hears a chunk between two reads** (this commit): both sources ended, and only the ear
         missed the last chunk's 0.1 s: it read one frame a tick, and CI's page goes up to 144 ms between ticks. The case
         now reads half a second apart, as a slow page does, which turned it red three runs in three with CI's words;
         its ear is put on the far side's node before anything plays and scans the analyser's whole window, 32,768
         frames, green three in three. A window of 128 missed in two of two, and a source played from chunk 2 was
         reported as another chunk's sample.
       - **CI green on every runner on `1d7e5ea`**, the first since the package's CI was added.
       - **The package moves to kama 0.9.1113** (this commit), kyoten's pin since its `cfb66dd`, rebuilt on the Mac from a
         clean clone: `.kama-version` and both manifests' minimum. kama's range from 0.9.1103 carries KR-488 on origin
         (0.9.1105, KAUD-17's fix) and 0.9.1108's KR-493, which traps an `Arena` reset under a live block: the native
         run panicked in `readyMade`, which reset its arena over blocks it had drawn, and now gives each back first. The
         package's own arena callbacks forward all three calls, so they keep the arena's rule. KAUD-2 reproduces on it.
         The smoke on it: 463 natively in debug; CI runs the rest.
       - **The gesture cases with `main` in a worker** (this commit), the brief's next item: the gate's browser leg now
         runs them in both placements. Red first: in a worker the stopper, `emscripten_run_script`, which runs where
         `main` does, threw "document is not defined". It is now the tests' JS, `audiotests_stop_gesture`, proxied to the
         page's thread; green, 5 of 5 in Chrome for Testing, and the unlock moved to the bubble phase fails the click's
         case in a worker as on the page.
       - **kyoten's pin moved to 0.9.1111** (kyoten `8ff620c`, the Windows box's, at the owner's word): this Mac's
         `.kama-pin` is rebuilt before any kyoten gate, and this package moves to it once its CI is green, its gate
         meanwhile on a kept 0.9.1103.

       **Readied at the owner's word at the end of the session of 2026-12-09** ("get things ready for the next
       session"):
       - **Every repository is even with its origin and clean:** `../kama-window`, `../kama-gpu` and `../kama-graphics`
         were fast-forwarded to their Firefox update policy commits (`03ee60c`, `038a350`, `76de832`). `../kama-graphics`
         differs from kyoten's `.siblings` (`bd42661`), which is the Windows box's to record.
       - **The two worktrees the session made are removed:** `.scratch/aud-page/wt-farhost` (the mutation pass) and
         `size2/pkg-before` (the size measured before the page route). No browser is left running.
       - **kama's `dev` on origin is read to `b6fd6099`:** 0.9.1104 there makes a web build's `.js` and `.html` end their
         lines in LF on every host (`9498693b`, kyoten's KY-79), and KR-489 is a fiber scheduler fix. Neither touches
         KAUD-2 or KAUD-5. **The session's read "to `7adb6bdb`" was `../kama`'s own `dev`,** where kama's Mac session's
         0.9.1104 to 0.9.1106 wait unpushed, KR-488's fix of KAUD-17 among them, so KAMA_GAPS.md's KAUD-17 is corrected;
         it is moot here either way. Item 0 above now names origin's `dev`.
       - **This package's CI has been red on every runner since it was added** (`3d64480`, 2026-12-08), and no session
         had read it. Fixing it is the next session's first work, before the gesture cases. It was read from the
         annotations of the runs on `72c7214` and `f55f939`. kyoten's FIRST-SLICE had listed the first run's failures on
         2026-12-08 as this package's to lay out:
         - **Linux and Windows: the web device's 20 cases answer NotSupported** in Firefox, since a hosted runner has no
           audio output. kyoten's gate runs its browser legs on macOS's runner alone (`KAMA_BROWSER_LEGS`, web-and-native.md
           § Decided, 2026-12-08, question 14): each skip is printed, and macOS fails if it skips one. This package's gate
           and `ci.yml` do not have that switch yet.
         - **Linux: the real-output leg runs where no output opens** ("the default output's open answered NotSupported").
           Decision 61's guard either runs it where it should skip it, or a virtual output is wanted. FIRST-SLICE: "A
           virtual output on Linux ... `@kama/audio`'s to lay out".
         - **Windows: two stall-watch cases find no process list** ("processes.txt lists no <pid>"; "seen.txt does not
           say the group had gone").
         - **macOS: timing on a shared runner.** The null device's frames within 1 ms miss by 1.0 to 2.2 ms, and the real
           output by 5.9 ms. The stack-sizing case's closes never resolve, the flake seen here 2 times in 7 beside kyoten's
           gate, in the worker placement as well.
         - **macOS: two page-route cases this session added.** The posts' buffers case fails with "idle, the far side made
           56 buffers for 384 posts, more than one in ten" (`f55f939`). The output timestamp case fails with "its output
           timestamp's 0.26635 s is ahead of its currentTime's 0.264 s" (`72c7214`). The second may be a real fault in how
           the page route places the far side's frames on the context's clock, not timing: reproduce it first.
         - **How each is fixed:** a red case is reproduced before it is fixed, on the Mac under load (beside kyoten's gate,
           or the busy loops of RESEARCH.md § 18.3). A timing bound is a ratchet, so loosening one is the owner's decision,
           with its reason; ask it with the measurement.
       - **Then, in order:** the gesture cases with `main` in a worker; WAV through dr_wav (AUD-21); AUD-29's *Done*,
         `examples/loop` natively and in both browsers with its costs measured; then AUD-30's first part (decision 62),
         which kyoten's audio module (KYR-15) binds for the fps.

       **At the session of 2026-12-09** (the owner: "lets start the next session"): the Windows box's pushes arrived
       while the session read (kyoten to `fe74319`, `../kama-gpu` and `../kama-graphics`, fps to `9109092`), each
       fast-forwarded until every sibling matched `.siblings`. kama's `dev` was read from `30eaefdf` to `a664c29b`,
       0.9.1092 to 0.9.1103, 15 commits:
       - **0.9.1097 fixes KAUD-16** (`cce063e4`, KR-484): the runner glue's six functions run on the page whichever
         thread asks, so the worker placement's gesture cases can run once kyoten's pin passes 0.9.1097, the Windows
         box's bump "after CI is green" (kyoten's FIRST-SLICE, the sixty-seventh session's question 1);
       - **KAUD-17 is filed as KR-488** (`c4abb324`), claimed by kama's session on the Mac and open, so the package's
         list names `_main` still;
       - the rest: views held apart across a call (KR-487) and split by `@disjoint` (KR-459), a parameter's mode in
         `kama query`'s schema 3 (KR-486), and a platform's packaging step (KR-463). None touches KAUD-2 or KAUD-5.

       This package's gate is green on the pin at `a96a9ad`, in 6 minutes: 458 natively, 448 on wasm, 3 goldens on each
       leg, the real-output leg, the 13 web cases in both browsers, both placements, and the 5 gesture cases, debug and
       release. No browser was left running.

       **Then, the same session:** step 2.4's third part was built (`1c9e6ee`, § Built above); the owner asked where the
       far side's settings belong, and it was rebuilt behind a flag of the package's (`a161963`), then, once kyoten's pin
       moved to 0.9.1103 (kyoten `035772a`, the Windows box's bump) and a probe showed kama's adopted targets carry it, as
       the package's own target (decision 74, revised twice). The Mac rebuilt the pin from a clean clone (58 s, 0.9.1085
       kept in kyoten's `.scratch/kama-pin-0.9.1085`), and this package moved to it (`933c2a3`): KAUD-16 is fixed there and
       retired. kama's `dev` was read on to `7adb6bdb` (0.9.1106), which turned out at the readying (above) to be
       `../kama`'s own `dev`, kama's Mac session's commits not yet pushed: its 0.9.1104 fixes KAUD-17 (`d60fefe5`,
       KR-488), which the package had stopped needing, and is not on origin. The far side's code was proved by mutation on the package's target (SPEC.md § Proved by mutation).
       **The next session** goes on with the gesture cases with `main` in a worker, which KAUD-16 held back: the case
       stops the click's propagation with `emscripten_run_script`, which runs where `main` does, so in a worker it
       reaches no `document`; then WAV through dr_wav (AUD-21).

       **At the second session of 2026-12-08** (the owner: "lets start the next session"): every repository even with
       its origin and with kyoten's `.siblings`, kama's `dev` still at `30eaefdf` (nothing to read), the pin 0.9.1085, and
       no browser left running. kyoten's gate was green at `c96ce2f` in 59 minutes beside this session's builds (the
       engine's 1,197 cases on every leg, the tool's 646, Jolt's 31, fps and the hello cube natively and in both
       browsers). Then step 2.4's second part was built (§ Built above), and decision 76 asked on the way. **The next
       session goes on with step 2.4's third part, the web** (below), test-first, and AUD-42's report when the owner
       takes its shape.

       **Readied at the owner's word at the end of the session of 2026-12-08** (asked to continue into step 2.4's second
       part or ready the next session: "what do you recommend? do you have the context to continue now?", and told the
       second part is best begun fresh from its layout): every repository even with its origin and clean, kyoten's
       `.siblings` moved to fps's 7.0.4 record (kyoten `50550a3`), the seam's worktree removed, and no browser left
       running. The range through `30eaefdf` was read: KR-463's Xbox target, its `WIN32` family flag and a package's
       platform hooks, `IoErrorKind::Unsupported`, KR-485 filed (kama's CI on Windows), and `check-em-settings` reading
       emsdk 7.0.4's settings. None closes KAUD-2, KAUD-5, KAUD-16 or KAUD-17. **Since 2026-12-08 every machine pushes
       after each commit** (kyoten's FIRST-SLICE, three machines). **The next session goes on with step 2.4's second
       part, from its layout below,** test-first; the stack-sizing case's failure beside kyoten's gate stays open.

       **At the session of 2026-12-08** (the owner: "lets start the next session"):
       - **kama's range through `25b5daac` was read** (0.9.1089 to 0.9.1091: zig's `-mcpu=baseline` on Linux, KR-466;
         `spawn job(stack:)` and `parallel_for (…, stack:)`, KR-3's decision 8; queries in a `parallel_for` body; KR-459's
         `@disjoint` rulings; and KAUD-16 filed as KR-484, claimed by kama's Mac session). None closes KAUD-2, KAUD-5 or
         KAUD-16.
       - **This package's gate was green on 0.9.1073** at the start, in 6.5 minutes: 441 natively, 431 on wasm, 3
         goldens on each leg, the real-output leg, the 13 web cases in both browsers with `main` on the page and in a
         worker, and the 5 gesture cases, debug and release.
       - **Then the Windows box's pushes arrived:** kyoten's pin moved to 0.9.1085 (`30480394`, kyoten `bb621f4`), and
         this package gained CI on three hosted runners, its own `.kama-version` at 0.9.1085 and its floors raised to it
         (`3d64480`). The pin was rebuilt here from a clean clone (61 s, `make -j4`), 0.9.1073 kept in kyoten's
         `.scratch/kama-pin-0.9.1073`. KAUD-2 and KAUD-17 reproduce on it.
       - **kyoten's gate failed here at `fcaed5b`** (9.5 minutes): the `kyoten` tool's `loaderKama` had a 38,352-byte frame,
         over kyoten's 32 KiB guard, which is off on Windows; the Windows box had split it that morning (`7e3784e`) from
         the same finding in its new CI. Asked what the guard is, why 32 KiB and what others do, the owner chose a 64 KiB
         guard with the web's stack pinned at 256 KiB, and asked kama for KR-336, the computed stack bound (kyoten's
         components.md § Decided, 2026-12-08).
       - **Step 2.4's questions were measured and asked** (RESEARCH.md § 18.4 and § 18.5): decisions 71 to 75.
       - **emsdk moved to 7.0.4 on the Mac** (the owner: "if kama is at 7.0.4 I think we probably would want to use the
         same as we are on the same box"), since `@kama/gpu`'s bindings follow 7.0.3's WebGPU header (kama-gpu `b58a6b3`)
         and 7.0.0's lacked a type they name, so every web build on the GPU failed here. `@kama/gpu`'s
         `tools/check-bindings.sh` is green against 7.0.4's headers. The CI files of kyoten and the seven packages still
         pin 7.0.3; kama's own CI takes the newest. emsdk unpacks every release into one `upstream/`, so 7.0.0 is gone.
       - **On 0.9.1085 and emsdk 7.0.4,** kyoten's gate is green (the engine's 1,197 cases on every leg, the tool's 646,
         fps and the hello cube natively and in both browsers, their web-size records' 7.0.4 entries written); this
         package's gate is green but one run: **the stack-sizing case's two closes did not resolve within its 8 s** in
         Chrome for Testing, debug, `main` in a worker. Seen 2 times in 7 runs beside kyoten's gate (its compiles and its
         own headless browsers drawing on the GPU), 0 in 13 on a quiet machine and 0 in 6 under 14 busy loops, where the
         closes resolve in 30 to 48 ms: so not CPU starvation, and open. Until it is understood, this gate's browser leg
         does not run beside kyoten's.
       - **Two headless Chrome for Testing pages this session left were ended:** a bound of `perl alarm` around
         `kama run` killed the runner and not its browser. A bound around `kama run` ends its process group, as the gate's
         `bounded` does.


       **Readied at the owner's word at the end of the session of 2026-12-07** ("get things ready for the next
       session"): every repository even with its origin and clean, after fast-forwarding the Windows box's pushes
       (`../kama-graphics`, `../kama-jolt`, `../kama-imagediff`, and the fps and vr clones). kama's own clone holds its
       session's 7 local commits, left alone, and no browser was left running. The range through `1df29114` was read:
       - 0.9.1083 to 0.9.1088: derived facts no `--define` may set, a flag gated on the C compiler's family (KR-483),
         `kama query --impl` and its schema 2 (KR-482), pointer-width and byte-order gates, and a flag that implies others;
       - KR-384, KR-385 and KR-463 claimed by the Windows box.

       None touches the runner's glue (KAUD-16), `@noheap` (KAUD-2) or KR-327 (KAUD-5), so the pin stays. KAUD-16 is the
       owner's to relay to kama. **The next session goes on with step 2.4, the page route (below).** The worker
       placement's gesture cases wait for KAUD-16, and AUD-41 (a page whose first stream Firefox lost) waits its turn.

       **At the session of 2026-12-07, every repository was even with its origin and clean, kama's `dev` was still at
       `3204a93d`, and both gates were green on the pin:**
       - this package's gate, in 4.5 minutes: 441 natively, 431 on wasm, 3 goldens on each leg, the real-output leg, and
         the 13 web cases in both browsers, debug and release, on the page and in a worker;
       - kyoten's gate at `380f99f`, in 38 minutes: the engine's 1151 on every leg, the tool's 471, `kyoten check`, fps's
         15 lines and 348,127 B, and vr checked.

       Then step 2.2's stall was chased: not reproduced in 262 runs, then caught by the gate armed for it, and found to be
       Firefox losing a page's first audio stream (below).

       **Readied at the owner's word on 2026-12-07** ("Can you get things ready for the next session"; "best to continue
       on with kyoten audio work"): every repository even with its origin and clean (kama's own clone holds its
       session's work, ahead 4 and behind 1, left alone), and no browser left running. The range through `3204a93d` was
       read: 0.9.1081 and 0.9.1082 close KR-479, kyoten's KY-73, so a web build's JS names its data file by the name the
       page fetches, never by the folder it was built in. Neither closes KAUD-2, KAUD-5 or KR-327, so the pin stays here;
       a bump for KY-73 is kyoten's, the owner's call. Two requests to emscripten are drafted and kept on this Mac outside
       the repository, in `.scratch/emscripten/`, deferred by the owner ("We can come back to these later"):
       - **a Wasm Worker's or a worklet's stack, released in a `-pthread` build** (decision 69, RESEARCH.md § 18.3):
         `request-release-worker-stack.md`, with its tested repro in `repro/` (`build.sh`, `harness/run.mjs`, the
         results' log);
       - **the worklet's start calling a throwing success callback again, with `success` false:**
         `request-callback-called-twice.md`, a comment on emscripten's open #21178 (the owner, 2026-12-07), another
         developer's issue on the same promise chain: the start drops the error it failed with. #24031 answered it in
         part, a fixed message in a debug build; nothing there covers the second call. Its repro is still to write, as
         the draft says.

       The next session goes on with step 2.2's open Firefox stall, then step 2.3, below.

       **Readied again at the end of the second session of 2026-12-06** (the owner: "get things ready for the next
       session"): every repository even with its origin and clean (kama's own clone holds a local commit of its session,
       `ca71c1be`, not on origin, left alone). The range through `eb229b92` was read: 0.9.1080 (KR-481, a query at a
       dependency's file answered in its consumer's scope) and KR-479's brief (a web build's JS naming its data file by
       the build's path, kyoten's KY-73), awaiting the kama owner's rulings. Neither closes KAUD-2, KAUD-5 or KR-327, so
       the pin stays. The two orphaned browsers below were ended at the owner's word, their profiles removed.

       **At the second session of 2026-12-06, every repository was even with its origin and clean, and both gates were
       green on the pin:** this package's (441 natively, 431 on wasm, the 13 web cases in both browsers, debug and
       release), and kyoten's at `bf804c8` in 47.5 minutes beside this session's work (the engine's 1151 on every leg,
       the tool's 471). kama's `dev` had not moved past `cb850c32` then; by the session's end it was at `ea6fc8fd`,
       0.9.1077 to 0.9.1079: KR-477 (a generic's type argument inferred from another file's type), KR-478 (a file that
       imports a name and declares one of the same name, refused at the import: kyoten's KY-74) and KR-480 (a folder of
       the program's own headers no longer shadowing the C library's: kama-jolt's KJOLT-1). All three are the Windows
       box's; none closes KAUD-2, KAUD-5 or KR-327, so the pin stays here unless the owner asks for a bump.
       Two headless Chrome for Testing pages left by step 2.1's mutation pass were found spinning a core each (pids
       39640 and 48172, parent `launchd`); the owner had them ended at the readying. The gate's bound now ends a run's
       process group, so it leaves none.

       **Readied at the end of the session of 2026-12-06** (the owner: "get things ready for the next session"): every
       repository was even with its origin and clean, and the range from `9ec728e5` through `cb850c32` was read, so the
       pin stays. It brings 0.9.1074 to 0.9.1076: a source file of any name (KR-473 to KR-475), a program's build mark
       and name table for the debugger (KR-472), and a Windows DLL's name (KR-476); and it files KR-477 to KR-482, the
       Windows box's, among them kyoten's KY-74 and KY-73 and kama-jolt's KJOLT-1 (KR-478 to KR-480). None of it closes
       KAUD-2 or KAUD-5, or KR-327.

       **At the session of 2026-12-06, every repository was even with its origin, and the range through `9ec728e5` was
       read: 0.9.1069 to 0.9.1073 close KR-467 to KR-470, this package's KAUD-14, KAUD-12, KAUD-13 and KAUD-15, so the
       pin moved to 0.9.1073 at the owner's word ("Bump now (Recommended)"; kyoten `bf804c8`).**
       - Both gates were green on 0.9.1068 first: this package's (437 natively, 427 on wasm), and kyoten's at `8ca5310`
         in 42 minutes, fps 469 B under its 7.0.0 entry, which the empty world's frame makes smaller on emcc 7.0.0 and
         larger on 6.0.13 (kyoten-example-fps `d301e2a`, the entry lowered with that reason).
       - On 0.9.1073 with nothing else changed: this package's gate (437 and 427), kyoten's in 40 minutes (the engine's
         1151 on every leg, the tool's 471, fps unchanged), and kama-jolt's. Then the four workarounds went (`fc304f5`,
         `b4f20d0`, `fde07a3`, KAUD-13 having no site here), each removal gated, and both floors are 0.9.1073.
       - kama-jolt's JOLT-8 was the Windows box's item for the Mac, done on its new scene (kama-jolt `9806a4e`).

       **At the session of 2026-12-05, every repository was even with its origin, the range through `4c2fd7cb` was
       read, and the pin stays.**
       - The range brings 0.9.1064 to 0.9.1068: the MSVC ABI's target (KR-462, closed), an installer that counts only
         the compiler kama runs (KR-471), and KR-472 and KR-473 claimed by the Windows box. None of it closes KAUD-2,
         KAUD-5, KAUD-12 to KAUD-15 or KR-327.
       - This package's gate is green on the pin: 432 cases natively and 423 on wasm, debug and release, 3 goldens
         matched on each leg, and the real-output leg run debug and release.
       - kyoten's `tools/test.sh` is green on it at `c15e7bc`, in 29 minutes: the engine's 1151 cases on every leg, the
         frame guard, the tool's 397, `kyoten check`, fps, and vr checked.

       **At the third session of 2026-12-04, the range through `06d939bb` was read, and the pin stays.** 0.9.1063 makes a
       long operator chain check in linear time again. `06d939bb` files this package's KAUD-12 to KAUD-15 as KR-468,
       KR-469, KR-467 and KR-470, claimed by the Mac, all open (KAMA_GAPS.md). kyoten's gate was green on the pin at
       `c5f014e` (the engine's 1130 on every leg, the tool's 350, `kyoten check`, fps and vr), in 22 minutes under the
       kama session's load.

       **At the second session of 2026-12-04, the range from 0.9.1057 to 0.9.1062 was read, and the pin stays:**
       - 0.9.1057 closes KR-460. A store into a place that owns drops what it held, so a bump would let the package
         reassign a local of `Optional<string>` and its kin;
       - the rest closes no gap the package waits on: a generic's inference from a `match` payload (KR-465), macOS
         binaries stamped with their deployment target (KR-455), a job a fiber runs blocking its thread (KR-458), and
         `View.splitAt` with `spawn`'s views (KR-3).

       **Earlier that day the range from 0.9.1052 to 0.9.1056 was read, and closes no gap the package waits on:**
       0.9.1052 moves Windows' isolates, job pool and channels onto Win32's own threads (KR-462's
       decision 4), and the package starts none of kama's threads; 0.9.1053 infers a generic's type from a value
       reached through a box or a contract; 0.9.1054 builds `x86_64-windows-msvc` with Visual Studio; 0.9.1055 makes an
       enumerator outside `int` a macro of its enum's type; and 0.9.1056 runs an operator's operands, a receiver and a
       compound store in the order written on any C compiler. A bump to 0.9.1056 would bring that order, which no case
       here has shown wrong; it is the owner's to ask for. KR-460 leaks, on the pin,
       what a local of `Optional<string>`, `Result<string, E>` or `Optional<DynamicArray<…>>` held when a call's result
       is assigned to it: nothing here assigns to one, so a new local of those types is declared, never reassigned,
       until a bump past 0.9.1057 brings its fix.
    1. **The real-time `AudioContext`, natively first, its device handed in** (decision 53). Its converter is built
       (`audio::dsp::RateConverter`, decision 54, 2026-12-03), and so is its device seam (2026-12-03). In order, each
       test-first:
       1. ~~the `AudioDevice` contract and a `ManualDevice`~~: built on 2026-12-03 (§ Built above, SPEC.md § The
          device);
       2. ~~the audio side of a real-time context~~: built on 2026-12-04 with as much of step 3 as its cases needed (§ Built
          above, SPEC.md § The real-time context), and proved by mutation (SPEC.md § Proved by mutation). Its layout,
          written at the end of 2026-12-03, held: the audio side a resource of its own in the state's box, the FIFO the
          last quantum's rest at the device's rate, the converter at another, and the snapshot staged and published
          before the quantum's reports. What it found is settled above: the offline render's parts went beside the
          state, so a real-time state draws no output, and a device is handed one `Feed`, drawn before the open;
       3. ~~the rest of `AudioContext`~~: its states built on 2026-12-04 (decision 57: `suspend()` and `resume()` answered
          at the call, `state()` polled at `update()`), after decision 56 (one type, the device boxed by `boxDevice`);
       4. ~~output timestamps and the underrun count~~: built on 2026-12-04, after decisions 58 (Web Audio's form) and 59
          (polled from the device), asked at the start (§ Built above, SPEC.md § The output timestamp and the playback
          statistics). The device says when its frames are heard, and the context maps them at the make. Nothing new
          crosses in the snapshot;
       5. ~~`MiniaudioDevice`~~: built on 2026-12-04, after decisions 60 (the OS's own output clock) and 61 (the gate's
          silent real-output leg), asked at the start (§ Built above, SPEC.md § `audio::MiniaudioDevice` and
          § `audio::rt::OutputClock`). The Windows and Linux clock seams are AUD-40, and following a new default device is
          decision 17's device-change seams.

       Decisions 53 and 54 were asked at the end of 2026-12-03, once decisions 11 and 15 to 17, RESEARCH.md § 7.3 and
       § 9.4, and `area4/rt/` had been read; the rest of its questions come as each part comes up.
    2. **The next step: the web's two routes and the unlock** (AUD-7, AUD-10), after decisions 63 (the page publishes
       what only it can read) and 64 (the gate's browser leg runs the web device's cases), asked on 2026-12-05 on
       RESEARCH.md § 18's measurements and § 18.1's peers. In order, each test-first:
       1. ~~`audio::WebAudioDevice` on the shared route, with `main` on the page~~: built on 2026-12-06, after
          decisions 66 to 68, asked on the worklet's stack measured first (§ Built above, SPEC.md
          § `audio::WebAudioDevice`, RESEARCH.md § 18.2). Its 13 cases run in the gate's browser leg.
       2. ~~`main` in a worker~~: built on 2026-12-06, the second session that day, with decision 69 asked on the way
          (§ Built above, SPEC.md § `audio::WebAudioDevice`, RESEARCH.md § 18.3). The gate's browser leg runs the 13
          cases with `main` on the page and in a worker.

          **Firefox's stall, found: Firefox loses a page's first audio stream** (2026-12-07; RESEARCH.md § 18.3, the end).
          - **Not reproduced** in 262 runs that day (`.scratch/aud29/ffstall_loop.sh`), so the owner chose "Record + arm
            gate". A browser-leg run that fails keeps its evidence in `tests/out/evidence/`: what `tools/stall-watch.sh`
            took at its first failed case, and Firefox's graph log.
          - **The armed gate caught it on its first run.** Its evidence is kept in `.scratch/aud29/ffstall-2026-12-07/`,
            with coreaudiod's log.
          - **What happened:** Firefox's AudioIPC server started the page's first stream and stopped it 36 ms later. The
            page heard neither, so its graph never left its fallback clock, and no context in the page ran. Not the
            sizing case, which is only the first case that needs sound, and not the package's code.
          - **No small repro yet:** 150 fresh Firefox launches from plain JS all ran (`.scratch/aud29-ffstall/`).
          - **The owner's calls:**
            - "Name it, stay red": `tools/firefox-stall.sh` names the fault on a failed Firefox run, and the gate still
              fails, so run it again;
            - "Roadmap row: measure": AUD-41, whether making the page's contexts anew recovers a player's page.
          - **The report to Mozilla** is drafted outside the repository, in `.scratch/firefox/`, waiting for a repro. It
            is the owner's to file.
       3. ~~The unlock~~ (decision 16, AUD-10): built on 2026-12-07 with `main` on the page (§ Built above, decision 70).
          **Its gesture cases with `main` in a worker:** built on 2026-12-11, once kama 0.9.1097 fixed KAUD-16 (on the
          pin since 0.9.1103): the page's propagation stopper is the tests' JS, proxied to the page's thread
          (`audiotests_stop_gesture`), where `emscripten_run_script` ran where `main` does and met no `document`.

          **Laid out at the end of step 2.2** (read, not built):
          - **The listener is the page JS's,** added at the open on the page's thread (proxied there from a worker, as
            the make is): one `pointerdown`, `keydown` or `touchend` listener on the document, `once`, that calls the
            context's `resume()` inside the handler, so Safari's rule is met too.
          - **Measured on 2026-12-07, in both pinned browsers, with the gesture rule put back** (RESEARCH.md § 7.2,
            `.scratch/aud-probe-gesture/`):
            - a `resume()` left pending before the click stays pending after it, in both browsers;
            - the listener's `resume()` inside the handler runs a context, started or never started;
            - a later `resume()` runs too (sticky activation).
          - **Decided (70, 2026-12-07):** the listener resumes only a device the program has started. `start()`
            records the wish in the control block and `stop()` clears it. Decision 57's state is polled, so `state()`
            shows `Running` once the gesture lands.
          - **A run that needs a gesture:** `kama run --headless` lets a page start sound with none, but kama applies a
            program's browser flags after its own and the later one wins (its `docs/targets.md`, *Order*), so the case's
            run puts the policy back:
            - Chromium: `--chromium-arg --autoplay-policy=document-user-activation-required`, its default. Its
              `user-gesture-required` lets a top-level page's context run with no gesture, measured on 2026-12-07.
            - Firefox: `--firefox-pref media.autoplay.default=1` (blocked) and
              `--firefox-pref media.autoplay.block-webaudio=true`.

            Both measured: a context stays `suspended` with no gesture.
          - **The gesture:** `std::app::runner::input(steps:)` (KR-378, built in kama 0.9.967, "the consumer's proof
            owed"): a `Press` and `Release` of `Pointer::Mouse` on the page, made by `kama run`'s runner as trusted
            input, over a pipe on Chromium and BiDi on Firefox. It makes the click with `main` on the page. **With
            `main` in a worker it answers `NoRunner`** (KAUD-16, filed 2026-12-07 with its repro), so that placement's
            cases wait for kama.
          - **The cases** run in a third browser-leg run per browser and mode, the gesture's (the others keep the
            autoplay switch, so the 13 never wait on a click): started with no gesture it stays `Stopped` and calls
            nothing back; one trusted click and it runs; a device not started stays suspended through a click. With
            `main` on the page now; with `main` in a worker once KAUD-16 is fixed (the owner, 2026-12-07: "Page now,
            worker later"), the listener being added from a worker by the proxy.
       4. **The page route** (decisions 12 and 71 to 75, AUD-7), decided on 2026-12-08 on RESEARCH.md § 18.4's
          measurements and § 18.5's peers. In order, each test-first, each proved by mutation:
          1. **the seam** (decision 71): the context's link to its audio side as a contract, today's `AudioSide` its
             in-place end, with no change of behaviour: the gate's 441 and 431 cases hold it;
          2. ~~**the by-message end and the far side's driver**~~: built on 2026-12-08, the second session that day (§ Built
             above, SPEC.md § The page route by message), natively and under node through `ManualDevice`'s in-process
             port, the `loop-exact` golden's graph played by message as offline, bit for bit. Where it departs from the
             layout below:
             - **the device's port is a value,** a user pointer and functions as `AudioMemory` is, not a boxed contract,
               so `pagePort()` draws nothing; the far side's port, `FarPort`, likewise;
             - **the outbox is a ring standing for the far side's,** a command popped only once a post says it was
               drained, so the backlog stages into it as in place and its room is exact; `Ring.stagedAt(k:)` reads what
               was staged, to post it;
             - **an install's address crosses as null,** meaningless on the far side, so a far side that failed to point
               it at its block faults rather than reads the page's memory in a fake's one process;
             - **`ManualDevice`'s far side runs by `renderFar(frames:)`,** not `render`: the far side's thread draws and
               frees its blocks (decision 73), so its driver is not `@noheap`, and `render` keeps the guarantee the
               threaded realtime case proves;
             - **a flush sees what was drained as of the last update:** posts are read at the top of the settling, after
               the device, as laid out, so the output timestamp never runs ahead of `currentTime`;
             - **the buffers handed back are the page's JS's** (decision 72): the fake makes no pool of them, so part 3's
               cases count them;
             - **a refused copy is refused at its landing and counted** (decision 76), the per-buffer report AUD-42;
          3. ~~**the web**~~: built on 2026-12-09 (§ Built above, SPEC.md § The page route on the web): `WebAudioDevice`
             choosing its end by the build; the page's JS, its node and port (`js/kama_audio_page.js`); the instance's
             entry points in the package's own target, which a program adopts (decision 74, revised twice on
             2026-12-09); the processor appended at load; the template (`tests/kama.json`'s `WEB_PAGE` and the package's
             target adopted); and the gate's page-route run under `kama run`, the tests' instance packed as an asset of
             their page build. Where it departs from the layout:
             - **the module's URL is a parameter of the make,** `WebAudioDevice.make(options:, module:)`, not a field of
               the options, since a `string` would make them own memory, which a `type value` may not, and a resource's
               fields are private; @kama/window's title is the same shape;
             - **the far side runs through one host, `audio::graph::FarHost`,** which the processor and `ManualDevice`'s
               fake both run, so the fake tests the routing the web runs;
             - **the page hands the posts' buffers back on their own once 8 wait,** besides with each flush (decision
               72): a program that flushes nothing for a while would otherwise have the far side make one a quantum;
             - **the entry points are `kamaaudio_far_*`:** kama reserves `kama_` for its runtime's symbols;
             - **the page route's JS is a file of its own,** so each library is held to the release build that carries
               it, and the page's audio objects are a table of the package's own there, emscripten's Web Audio library
               being linked only with `AUDIO_WORKLET`;
             - **the C seam's TLS size is read only where the memory is shared:** without it `__tls_size` does not link;
             - **the instance is the package's own target, `AUDIO_WORKLET_INSTANCE`, which a program adopts** (decision
               74, revised twice): the package's `emSettings` are that target's alone; the entry points are exported by
               being exposed, in that build alone, three of them, the far side's output block its own and sized for the
               context's quantum, which the page passes; the processor never names the heap.

          **Laid out on 2026-12-08** (as read before part 2 was built; its departures are above):
          - **The seam is built** (part 1, 2026-12-08): `audio::graph::Link` (`src/graph/link.kama`), an enum held by
            value in `ContextState`, its one end so far `InPlace(AudioSide)`, carrying the crossing's eight calls
            (`stageFrom`, `room`, `stage`, `publish`, `nextEvent`, `takeSnapshot`, `snapshot`, `rowAt`); every read of the
            audio side's own state, the offline render's and the tests' seams, reaches the in-place end by a match. An
            enum, not a boxed contract, so a context draws no part more (probed in `.scratch/aud-page/seam/`: each end
            changed in place through a borrowing match, its address stable).
          - **The by-message end, `ByMessage(Posted)`:** the commands staged into an outbox of the ring's capacity, an
            install's samples kept by reference as a segment (address, floats), so the page's JS copies them once,
            straight into the posted buffer; `publish` posts the commands and segments as one message through the
            device's port; `room` is the capacity less what was sent and staged and not yet drained; a `receive()` at the
            top of `settle()` (none in place) applies each post that came back: the far side's drained count, its events
            into an inbox ring of the event capacity, its header and changed rows into the snapshot kept here.
          - **The far side, `Far`:** an ordinary `AudioSide` built from the options the first message carries (rate,
            channels, the capacities). A message's commands are copied in on arrival, small, and a block drawn for each
            install's samples, a refusal reported; each quantum it first copies through its port at most the budget
            (1 MiB) and lands each flush whose copies are done, an install pointing at its block, into its ring; then the
            quantum; then the post: drained, events, header, changed rows (the last posted rows kept to compare). A
            buffer's block is freed a quantum after its `Forget` or its replacement lands.
          - **Two port contracts,** the page's (post a flush, receive a post) and the far side's (copy a chunk of an
            arrived message, post), implemented by the page and processor JS on the web and by an in-process fake in the
            tests, so the pacing and the bytes are tested natively and under node. The device says which end it carries
            with a member that answers its page port, or none.

       Then WAV through dr_wav (AUD-21), and AUD-29's *Done* in ROADMAP_DETAIL.md: `examples/loop` natively and in both
       pinned browsers, its wasm and render cost measured, and its FEATURES.md rows `built`. Then AUD-30's first part
       (decision 62), which kyoten's audio module binds for the fps.
    AUD-1's last forms (an output, an input or a parameter named) come with the first node or connection that needs
    them (decision 52).
  - **A mutation pass takes about 45 s a mutation** through the whole gate on a quiet machine, so a batch of 100 is over
    an hour: run it in the background from a worktree, as `.scratch/aud29/mutate_curve.py` does.
- **Read first:** § Decided (4, 6, 7, 9, 11, 12, 15 to 17, 24 and 32 to 70 above all), RESEARCH.md § 18 (the web's
  device: what a page gives, to which thread, and what the peers do, with § 18.2, the worklet's stack and a close, and
  § 18.3, `main` in a worker and the thread record emscripten links from the stack), § 7.2 (the gesture, for step 2.3),
  § 7.1 (the web's routes and its output timestamp), § 17 (a native device's output clock) and § 7.3
  (miniaudio's device layer from kama), SPEC.md § `audio::WebAudioDevice` (and its mutation pass's survivors in
  § Proved by mutation), `audio::MiniaudioDevice` and § `audio::rt::OutputClock`, § The real-time context (with § The output timestamp and the playback statistics), § The device, § Rate
  conversion and § The latest value, then § Contexts and nodes, § The commands, § The audio side and the way back,
  § Connections, § The offline render, § The destination and the render's order, § The render and the first source and
  § Parameters, ROADMAP_DETAIL.md § AUD-29, RESEARCH.md § 11 (the engines' render memory and the layouts timed), § 12 (Web
  Audio's parameters and the engines' timelines), § 13 (sample memory) and § 14 (reading a buffer between its frames),
  SPEC.md § The goldens, and the probes it starts from (`aud29-clock` for the device's clock, `aud-probe-device` and
  `area4/rt` for miniaudio on CoreAudio, `aud-probe-cmd` for the commands and the way back, `aud-probe-routes` for slots
  and a block split at a frame, `aud29-order` and `aud29-blocks` for the render's costs, `aud29-param` for the
  parameters' shape and bits, `aud-probe-resample` for the ladder's linear rung).
- **Each slice checks the owner's games for code it can take** (2026-11-18, after the owner asked why audio came so
  fast in them). `../friendly-fire-department/audio/` and `../the-mallow-man/audio/` each answer one game: a fixed set
  of commands, a ring that drops when full, and the web leg rendered on the page's thread. But parts of them fit rungs
  already decided, and kyoten's rule lets them be taken with no credit line, their source named as provenance:
  - the mallow man's RBJ biquads (`biquad.kama`), the cookbook Web Audio's `BiquadFilterNode` is specified by
    (AUD-30, AUD-34);
  - its equal-power pan law (`space.kama`), decision 20's first spatial rung (AUD-30);
  - FFD's microphone capture through miniaudio (`mic_native.kama`, `ffd_mic_native.h`), for voice chat's native input
    (AUD-32).

  The synth's oscillators (`synth.kama`) need band-limiting first, since Web Audio's must not alias. Taken code is held
  to this package's rules like any other: test-first, proved by mutation.
- **The pin is 0.9.1073 (`07679969`, the v0.9.1073 tag), bumped on the Mac on 2026-12-06** (kyoten `bf804c8`), at
  the owner's word, for KR-467 to KR-470, this package's four open gaps. Built from a clean clone with `make -j4` in
  56 s; 0.9.1068 is kept in kyoten's `.scratch/kama-pin-0.9.1068`. The Windows box rebuilds it at its next start.
- **Before it, 0.9.1068 (`41baf742`) on both machines.**
  - The Windows box bumped kyoten's `.kama-version` to it at its sixty-second session's start (2026-12-04, kyoten
    `66e698b`), at the owner's word ("A bump now it definitely fine"), for 0.9.1061 and 0.9.1062's views split between
    a `scope`'s children (KY-15). It ran this package's suite on it: 431 cases natively and 423 on wasm, but its
    real-output case failed about one run in three on Windows, handed to the Mac and fixed by decision 65.
  - The Mac rebuilt it from a clean clone on 2026-12-05, built with `make -j4` in 4 min 42 s beside kama's own iOS
    matrix, keeping 0.9.1056 (`349fde25`) in kyoten's `.scratch/kama-pin-0.9.1056`. This package's gate is green on it
    with no change (432 natively, 423 on wasm, 3 goldens on each leg, the real-output leg debug and release), and
    with decision 65's fix (437 and 427). kyoten's `tools/test.sh` is green on it on the Mac at kyoten `2cad245`, in 29
    minutes:
    - the engine's 1151 cases natively and on wasm, each debug and release;
    - the frame guard;
    - the tool's 435, with the hello cube's frames held natively (2) and in Firefox and Chrome for Testing (4);
    - `kyoten check`;
    - fps, its 15 lines and its web size held, and vr checked.

    **The first run failed,** because `examples/games/fps` was 3 commits behind its origin (the hello cube). With it
    current, fps's web-size record had no entry for the Mac's emcc 7.0.0, its entries being the Windows box's 6.0.13.
    So the Mac's first was written by kyoten's `tools/update-web-size.sh`: 348,596 B, 1,127 B over 6.0.13's on the same
    kama and game (kyoten-example-fps `f6dfa0a`).
- **Before it, 0.9.1056 (`349fde25`) on both machines.**
  - The Windows box bumped kyoten's `.kama-version` to it at its sixty-first session's start (2026-12-04, kyoten
    `5978c76`), at the owner's word ("A: Bump now (Recommended)"), for 0.9.1053's inference through a box or a contract,
    which fixes kyoten's KY-72. It ran this package's suite green on it at step 1.4's counts.
  - The Mac rebuilt it from a clean clone at the end of its third session of 2026-12-04, keeping 0.9.1051 (`2f590b38`,
    the pin from 2026-12-03) in kyoten's `.scratch/kama-pin-0.9.1051`, beside 0.9.1045, 0.9.1033, 0.9.1027, 0.9.1026,
    0.9.981, 0.9.978, 0.9.966 and P5 to P9's 0.9.945. Step 1.5 was built and gated on 0.9.1051, and this package's gate
    is green on 0.9.1056 with no change: 432 cases natively, 423 on wasm, 3 goldens matched on each leg, and the
    real-output leg run debug and release. kyoten's `tools/test.sh` is green on it on the Mac at kyoten `e211af1`, in
    28 minutes under the kama session's load:
    - the engine's 1151 cases natively and on wasm, each debug and release;
    - the frame guard;
    - the tool's 397;
    - `kyoten check`;
    - fps natively and on wasm;
    - vr checked.
  - On 0.9.1051 the gate was green with no change too: 366 cases on every leg and its 3 goldens matched on each
    (2026-12-03), and at step 1.5 432 natively, 423 on wasm and the real-output leg (2026-12-04). The open gaps reproduce there, each repro run (KAMA_GAPS.md). kyoten's `tools/test.sh` is green on it
    on the Mac (2026-12-03, and again on 2026-12-04 at kyoten `3f1b442`):
    - the engine's 1130 cases natively and on wasm, each debug and release;
    - the frame guard;
    - the tool's 350;
    - `kyoten check`;
    - fps natively and on wasm;
    - vr checked.

    Since the engine draws through `@kama/graphics`, it needs `../kama-gpu`, `../kama-image` and `../kama-graphics`
    beside it, and wgpu-native for macOS in `../kama-gpu/third_party/wgpu/Darwin-arm64`.
    Its native legs need Homebrew's `CPATH` and `LIBRARY_PATH`, where the engine's tests compile `@kama/window`'s C;
    `.scratch/env.sh` sets both.
  - **The editor's language server is an older kama than the pin:** it flags `when:` and `out` as reserved in code the
    pin builds, so its diagnostics on this package are noise. `kama check` on the manifests is the check.
  - **`try new` covers a `Shared`'s whole box since 0.9.973 (KR-399), and leaks nothing it was given since 0.9.971
    (KR-402).** So KAUD-8 is retired, and the context's state is one `Shared` made by `try new(allocator:)`
    (`.scratch/aud2-trynew/`: `None` at every budget below 224 bytes, 0 bytes left out each time).
  - **A wasm release runs Closure over its JS since 0.9.966 (KR-289),** so the gate's wasm leg runs debug and release,
    as the owner decided for every gate on 2026-11-17 (kyoten's rendering.md § Decided). The release JS is held to
    Closure by emscripten's `ENVIRONMENT_IS_NODE`, which only Closure renames.
  - **KAUD-6 is fixed by KR-332 (0.9.965) and retired.** A wasm `--release` is `-O3`, a size-first program sets
    `release.optimize: "size"` and names the code it wants fast under `release.speed`, and an `-O` in a manifest's
    flags is refused by name.
  - **On 0.9.1027, KAUD-7, KAUD-9, KAUD-10 and KAUD-11 are fixed and retired,** each repro run (KAMA_GAPS.md):
    std's collections answer no room (`tryReserve`, `tryWithAllocator`), a generic function's instance is an `fnptr`,
    `try new` drops a temporary built in its arguments, and `when` names a parameter. KAUD-2 reproduces, and two of
    KAUD-5's three causes stand: one build makes one artifact, and KR-327's shared-memory flag is still open.
  - **So `start` and `stop` take Web Audio's `when:`** since 2026-11-24, as decision 3 wrote them, and both manifests
    need 0.9.1015.
  - The pin moves at the owner's word.
- **What area 4 taught, which the build rows need:**
  - **A wasm release is `-O3` since KR-332** (KAMA_GAPS.md KAUD-6, measured on the pin, 2026-11-17, under node):
    - the 129-bin complex multiply-accumulate over views takes 75 ns, as over raw pointers; it took 4,446 at `-Oz`;
    - the 256-tap FIR over views takes 51 µs and over raw pointers 27, so a hot kernel is still measured both ways;
    - a size-first build is still `-Oz` where it does not name the package under `release.speed`, and P7 to P9's wasm
      costs were measured at both levels through `.scratch/area4/tools/emcc`, which swapped the flag.
    - The kama FFT cannot carry a long reverb's stages at `-Oz`; pffft can.
  - **Every leg makes the same samples with `reproducible-float`**, proved by hashes, and a C seam needs
    `-ffp-contract=off`, which the flag sends it. **But a C library that calls the platform's libm is still not
    reproducible:** pffft's twiddles came from `sinf` and differed between legs from 2,048 points up (RESEARCH.md
    § 9.6). Any vendored C that computes tables with libm gets the same check, and the same fix (double, rounded once,
    or the package's own math).
  - **Inputs that must be identical on every leg are written once natively** (`gen.c` in P7 and P9), since a C `sin`
    differs between legs.
  - **WebCodecs drops Opus's pre-skip itself** and keeps every codec's end padding and MP3's and AAC's priming
    (RESEARCH.md § 9.3, corrected on 2026-11-14).
  - **A seek is exact only with pre-roll beyond the decoder's own:** 1 s for Opus (§ 9.5). AUD-26 measures each codec.
- **Staged in `.scratch/` (git-ignored):**
  - `area4/rt/` is the real-time harness P8 and P9 built (library `area4rt`), with `check/` as its smoke test (the
    same hash natively and in both browsers). It provides:
    - the device natively (miniaudio on CoreAudio at 128 frames) and the Wasm Audio Worklet on the web;
    - each callback timed, and each phase's statistics printed as one row;
    - the device's own underruns (CoreAudio's overloads, Chrome's `playbackStats`) and the lag;
    - the load, workers (real-time and joined to the workgroup natively), files the page prefetches, a ring of
      frames, and the hash.

    **Its web clock is a spinning Wasm Worker at normal priority.** Under a loaded machine it stalls, so web maxima
    are upper bounds.
  - `aud-probe-stream/` (P8) and `aud-probe-convolver/` (P9), each with its `run.sh` and `summarize.py`. P9 holds the
    patched pffft (`app/csrc/pffft/`) and the per-size bit check (`pfbits/`).
  - `area4/`: `third_party/` (every candidate at a pinned tag), `steamaudio/`, `fixtures/` with `hrtf/` and
    `hrtfconv/`, `smoke/` (the libraries natively and in wasm), and `dsp/` (the shared kama DSP).
- **The Mac's toolchain** (emsdk's Python, Homebrew's paths, the pinned browsers) is in kyoten's `AGENTS.kyoten.md`
  § Build, *On macOS*.
  - ffmpeg 9.0.2 (Homebrew) has libopus, LAME and Apple's AAC encoder;
  - CMake 4 needs `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` for libsamplerate.
  - The machine is shared with the kama project's own session, whose test matrix lifts the load average to 5 to 21.
    A timing says what load it ran under.
- **The probes' harness** is in `.scratch/`:
  - `env.sh` sets the toolchain. In zsh, write a flag list out, since `$F` does not split;
  - `browsers.sh` runs a page headless and muted, with the autoplay switches that let a realtime context start.
    `CHROME_EXTRA`, `FF_EXTRA_PREFS` and `RUN_PATH` add flags, prefs, and the page and its query;
  - `serve.mjs` serves a page, isolated or not, and collects its printed rows;
  - a trusted click comes from `@kama/window`'s `tools/webtest.mjs`, as `aud-probe-context/act/` uses it;
  - **`kama run` relays the program's own output, never the page's console:** a diagnostic printed from the page or the
    seam goes through emscripten's `out()` (`EM_ASM({ out('…'); })`), or it is lost (2026-12-06);
  - KR-387 (0.9.943) lets `kama run --headless` start sound. But `kama run` serves one artifact, so the two-build web
    route still needs this harness (KAUD-5).
  - A manifest's paths may not leave the project with `..` (link a folder in instead), and `ldflags` paths resolve
    against the working directory. A published package vendors its C as `csources` instead.

Waiting, and not area 4's:
- **Safari's measurements, deferred by the owner** (2026-11-13: "we can do safari measurements later"). They take the
  owner's focus, so they are asked for, never planned into a session:
  - its gesture rule (decision 16);
  - isolation with `require-corp`;
  - its Web Audio 1.1 rows;
  - its decoders (area 4 records Safari's rows from the sources until then).
- A real microphone, on the owner's hardware with the owner's OK (macOS asks permission): its round trip, duplex, and
  each OS's echo cancellation (decision 18).
- WASAPI's exclusive and `IAudioClient3` modes, and MMCSS for render workers (decisions 17 and 19), on the Windows box.
- What `reproducible-float` costs the DSP (decision 14), once there is DSP.
- KAUD-2 and KAUD-5 upstream.
- Area 4's open ends, each for when its row is built:
  - pffft's SSE path compared on the Windows box (decision 21), with its twiddles computed in double;
  - the loop fixture's MP3 that WebCodecs decodes 16 dB from ours (RESEARCH.md § 9.3);
  - MagLS with a covariance constraint for the SH HRIRs (§ 9.2);
  - a stream's bytes arriving progressively (AUD-27);
  - each other codec's exact seek (AUD-26);
  - the convolver's partition layout for other response lengths (AUD-28).

**It is designed and built on the Mac Mini, in parallel with kyoten's graphics track on Windows** (the owner,
2026-11-13: "the mac kyoten clone can then design it and develop it in parallel to what we are doing here for
graphics").

## The design pass: what is open

Each question is measured first where it can be (a probe on both legs, as `@kama/gpu`'s were), then asked of the owner
in full: the problem, an example, the options and the production answer. The answers are recorded here with their
reasons, and the rows they create go in a `ROADMAP.md` (ids `AUD-<n>`). kyoten first wrote the questions in its
`../kyoten/docs/design/audio.md`.

**The evidence is [RESEARCH.md](RESEARCH.md)** (2026-11-13): the peers' audio, Web Audio measured in Chrome 157 and
Firefox 160, the sources' picture of Safari and the leading edge, the native engines and their licences, and what kama
0.9.938 gives a real-time library. What it found that shapes every area:
- **The browsers' built-in nodes do not make the same sound** (§ 2.3): resampling, sub-sample starts, HRTF, the
  compressor and the waveshaper differ materially between Chrome and Firefox. An AudioWorklet running the same code
  makes identical samples in both.
- **One wasm worklet mixing N voices costs 2.7 to 4 times less than N voices of built-in nodes,** and within 14 to 18%
  of the same C natively (§ 2.4).
- **kama compiled to wasm already runs as an AudioWorklet's processor** through emscripten's Wasm Audio Worklets, and
  `@onPanic` keeps audio running through a panic (§ 2.5).
- **Web Audio 1.1 ships in Chrome only** (§ 2.1, § 3); Safari's WebCodecs fails FLAC and Vorbis (§ 3); cross-origin
  isolation keeps cross-origin WebSockets, which the peers had feared it would not (§ 2.6).
- **Natively, the clean stack is permissive end to end:** miniaudio's device layer (with a custom-backend seam for a
  private console package), Steam Audio (Apache-2.0), libopus and the dr_libs. web-audio-api-rs has no C API, cannot
  reach consoles and requires an MPL dependency; the ASIO SDK is GPLv3 or proprietary, so ASIO is a separate package
  if ever (§ 4).

The areas, each asked in full in turn (area 1 first):

1. **The engine and its tiers.** Both answers play through Web Audio; they differ in which half of it does the DSP.
   Wire Web Audio's built-in nodes on the web and reimplement them natively, or run **one engine written in kama on
   both legs**: the processor of one `AudioWorkletNode` (Web Audio's programmable node) on the web, called by
   the device's callback natively, with Web Audio supplying what only the browser can (the audio thread, the output
   device, the microphone, decoding where it is reliable, MIDI)? **Decided: one engine in kama (§ Decided, 1).** And
   its tiers: Web Audio's graph (a context, nodes, `AudioParam`s with the spec's automation) with a tier above it for
   sounds, voices, buses, snapshots and emitters, as `@kama/graphics` has a flat core with a scene graph on it?
   **Decided: two tiers in this package (§ Decided, 2).**
2. **The object model, the names and the real-time model.** **Decided (§ Decided, 3 to 11)**, after five probes measured
   on both legs (RESEARCH.md § 6):
   - **Names:** Web Audio's names and units.
   - **Ownership:** counted resources over slots with generations, and an audio thread that never waits on an
     allocator.
   - **Memory:** declared capacities and an injected allocator.
   - **Commands:** stamped on one ordered ring per context, by two routes. An overflow never drops and never blocks.
   - **The way back:** a ring of events and snapshots of levels.
   - **The upper tier** runs in `update()` on the program's thread.
   - **A program's own DSP** implements `AudioWorkletProcessor`, in the same quantum on both legs.
3. **The two legs.** **Decided (§ Decided, 12 to 19)**, after four probes measured on both legs (RESEARCH.md § 7):
   - **The web's routes:** both, the loader picking one by `crossOriginIsolated`.
   - **A program's processor:** registered by name, and built from plain-data options on whichever side runs the
     engine.
   - **Floats:** the program chooses `reproducible-float`.
   - **The block:** the engine's own, declared, the same on every leg. Web Audio 1.1's features are reported, never
     required.
   - **Starting:** the package unlocks the context on the first gesture.
   - **Natively:** miniaudio's device layer, with small seams of our own for what it lacks.
   - **Input:** Web Audio's model on both legs.
   - **Cores:** declared render workers natively, one thread on the web.
4. **The ladders: spatial sound, decoding, resampling and streaming.** Planned on 2026-11-13, and its parts are staged
   and smoke-tested (RESEARCH.md § 8). **Decided (§ Decided, 20 to 26).** A ladder is a feature in
   rungs from cheap to best. A program picks a rung per sound, and each rung is the same on every leg. Each question
   below is measured first, then asked in full.
   1. **Where a sound seems to come from.** **Decided (§ Decided, 20 and 21)** after P5 (`aud-probe-spatial/`,
      RESEARCH.md § 9.1):
      - the core is our own rungs in kama on both legs (panning, HRTF binaural, Ambisonics, and the room's inputs);
      - geometric acoustics is a later tier of this package, in kama;
      - the core's FFT is pffft, through the C seam.
   2. **Which HRTF data, and how a program brings its own.** **Decided (§ Decided, 22)** after P10
      (`aud-probe-hrtf/`, RESEARCH.md § 9.2, added at the session's start because the licence survey made the
      reduction the real question): a build-time converter, a default of SADIE II's D1 at about 1 MB, and reading
      SOFA at run time as an option.
   3. **Which code turns a file into samples, on each leg.** **Decided (§ Decided, 23)** after P6
      (`aud-probe-decode/`, RESEARCH.md § 9.3): our C decoders and containers on both legs, each codec a module, and AAC
      through the platform.
   4. **Changing a sound's rate, and its pitch.** **Decided (§ Decided, 24)** after P7 (`aud-probe-resample/`,
      RESEARCH.md § 9.4): our ladder in kama for every voice, and libsamplerate's best for converting a whole buffer.
   5. **Playing a long sound without loading it whole.** **Decided (§ Decided, 25):** our decoders on a decode thread on
      every leg, exact seeks, streams started on stamped frames.
      - *The problem:* 10 minutes of stereo at 48 kHz is 230 MB as floats. Music and dialogue are decoded a little
        ahead, off the audio thread, and the audio thread must never wait for the decoder.
      - *The options, per leg:*
        - natively, a decode thread fills a ring;
        - on the web's shared route, a Worker decodes (wasm or WebCodecs) into the shared ring;
        - on the page route, the Worker posts transferred buffers.
      - *Also:* sample-exact loops and seams between streamed sections, seeking, and starting a stream with no gap.
      - **Measured by P8** (`aud-probe-stream/`, RESEARCH.md § 9.5), on area 4's real-time harness
        (`.scratch/area4/rt/`):
        - no stream ran dry on any leg, at any ring size from 85 ms, idle or loaded. That held natively, on the shared
          route (a Wasm Worker into the shared ring) and on the page route (a decode Worker transferring buffers
          through a `MessagePort` straight to the worklet's instance);
        - the same samples on every leg, the loop's seam and the end's trim exact;
        - a seek lands on its frame but is exact only with 0.8 s more pre-roll than opusfile's own (200 of 200
          targets), which costs about 1 ms;
        - WebCodecs works on the page route, but its samples are not native's, and Firefox's takes 150 to 200 ms to
          start.
   6. **A long convolution reverb: the one built-in node in question** (decision 1). **Decided (§ Decided, 26):** our
      non-uniform partitioned convolver on every leg, and no `ConvolverNode`.
      - *The problem:* a concert hall's reverb is a 2 to 4 s impulse response, a heavy convolution. The browser's
        `ConvolverNode` may run part of it off the audio thread, which one worklet cannot.
      - **Measured by P9** (`aud-probe-convolver/`, RESEARCH.md § 9.6):
        - our non-uniform partitioned convolver with pffft, its work spread over the quanta, ran 32 halls in Chrome's
          worklet at kama's `-Oz` with no underrun. Chrome's `ConvolverNode` collapsed between 24 and 32;
        - ours and the browsers' sound the same: all are float32 convolutions, about 130 dB apart;
        - ours makes the same samples on every leg once pffft's twiddles are computed in double: as vendored, they
          come from the platform's `sinf`, which differs from 2,048 points up;
        - uniform partitions cost 10 to 30 times more;
        - the kama FFT cannot carry the long stages at `-Oz` (KAUD-6).
5. **The feature map and the order of work.** **Decided (§ Decided, 27 to 30)** after a survey of Web Audio 1.1, the
   game middleware, the DAW engines and speech (RESEARCH.md § 10):
   - **The map:** [FEATURES.md](FEATURES.md), one row per feature, naming features only, each with golden samples as
     its test and three measured numbers as its budget.
   - **The order, by example:** a sample-exact loop, a game's sounds, adaptive music, voice chat, spatial sound on a
     headset, a synth on MIDI, and a multitrack session.
   - **A DAW's own engine** is a package of its own, on this one's public API.
   - **Speech, for kyoten's accessibility** (KYR-76), is a package of its own too. This package's half is a tap, a
     source the program feeds, and the output as a media stream.

What stays kyoten's, not this package's: how kyoten's frame phases schedule sound (Output, timestamps a little ahead),
its components, and its DAW tool (KYR-35). This package must be able to serve a DAW; the DAW tool itself is kyoten's.
Those questions stay in kyoten's `audio.md`.

## Decided

1. **Decided on 2026-11-13: one engine, written in kama, on both legs** (area 1's first question). The owner first
   asked whether it meant getting sound out of the browser without its API ("How do you get sound out of the browser
   without using a browser API?"). Told that both options play through Web Audio and differ only in which half of it
   runs the DSP, the owner answered: "AH ok that makes much more sense. Yes I agree with your recommendation."
   - **Both legs play through the platform's own audio.** On the web, Web Audio supplies:
     - the audio thread, the output device and the clock (`AudioContext`, and `setSinkId` where present);
     - the microphone (`getUserMedia` into a `MediaStreamAudioSourceNode`);
     - decoding where it is reliable (`decodeAudioData`, WebCodecs);
     - MIDI (Web MIDI).

     The DSP is kama compiled to wasm, running as the processor of one `AudioWorkletNode`, Web Audio's programmable
     node, as a renderer is kama on WebGPU. The DSP is the mixing, the voices, the effects, spatial sound and
     sample-exact scheduling. Natively, the same kama runs in the device's callback; what implements the device is
     area 3.
   - **Why** ([RESEARCH.md](RESEARCH.md) § 2.3 to § 2.5):
     - The built-in nodes make different samples in each browser: their resamplers, HRTF data, compressors and
       oversampling differ. A native implementation could match the spec, but not "the browser", so neither a bounce
       nor a test comparing samples could hold between the legs. One worklet made the same samples in Chrome and Firefox.
     - Many voices mixed in one loop cost 2.7 to 4 times less than the same voices as built-in nodes, and came within
       14 to 18% of native.
     - The built-in set has no voice limits or stealing, no sidechain, no plugin hosting and no latency compensation.
       Built from nodes, each would be JavaScript on the main thread rewiring the graph.
   - **A built-in node is used only where a measurement shows it is the better tool and its differences between
     browsers do not matter,** each as a decision of its own. The likely first is a long convolution reverb, which is
     not yet measured: the browser may run part of it off the audio thread, which one worklet cannot.
   - **It keeps the web light,** as kyoten's vision asks ("The web build does not ship heavy features of its own").
     Everything the browser does best comes from Web Audio. The wasm carries only the DSP, and its size is measured as
     each feature enters. A budget is a measurement, never a cap.
2. **Decided on 2026-11-13: two tiers, in this one package** (area 1's second question). The owner: "Yes I take your
   recommendation. I like the split which is similar to what we are doing with kama graphics."
   - **The lower tier is Web Audio's graph:** a context, nodes, and `AudioParam`s with the spec's automation
     (`setValueAtTime`, the linear and exponential ramps, `setTargetAtTime`, `setValueCurveAtTime`). A DAW works here:
     a track is a clip player, its inserts, a fader and a bus, and an automation lane is a parameter's curve.
   - **The upper tier is what a game's middleware gives:** sounds with their variations, voices (limits, priority,
     stealing, virtual voices), buses, snapshots (a mix state such as music ducked under dialogue), and emitters with a
     listener for spatial sound. A game says what to play and where, as in "play this footstep here, on the effects
     bus", and the limit, the stealing, the attenuation and the ducking are settings, not wiring.
   - **The upper tier is built only on the lower tier's public API,** so a program that wants only the graph ignores
     it, and nothing the upper tier does is out of a graph user's reach. It names no engine concept: an emitter is
     audio's own word, and an engine binds its components to emitters.
   - **Why:**
     - Without the upper tier, every game solves voices, buses and ducking again.
     - As a second package, it would add a package to version and publish for code that runs in the same audio callback
       and the same wasm anyway.
     - The split is FMOD's: its Core API is channels and a DSP graph, and its Studio API adds events, buses and snapshots
       on top. It is also `@kama/graphics`', a flat core with a scene graph on it.
   - **Decided in area 5 (decision 29):** a DAW's own engine (transport, clips, plugin hosting) is a package of its
     own, on this one's public API. Delay compensation and the other properties of the graph stay here.

3. **Decided on 2026-11-13: the lower tier keeps Web Audio's names and units** (area 2, the names). The owner took the
   recommendation.
   - **The types are Web Audio's interfaces verbatim:** `AudioContext`, `OfflineAudioContext`, `AudioNode`,
     `AudioParam`, `AudioBuffer`, `GainNode`, `AudioBufferSourceNode`, `AudioWorkletNode`, `AudioWorkletProcessor`,
     `AudioListener`. Their methods and parameters become kama's named arguments, so MDN documents the lower tier:
     `src.start(when:, offset:, duration:)`, `p.setValueAtTime(value:, startTime:)`.
   - **Its times are Web Audio's:** float64 seconds on the context's clock. Each is converted once, at the API, with
     one rounding rule, to an int64 sample frame, plus a sub-frame fraction for a source's start. So no counter
     overflows in a session of any length; the peers' `int32` frames last about 12.4 hours at 48 kHz.
   - **kama's conventions bind where kama has one:**
     - construction is `GainNode.make(context:, …)`, Web Audio's constructor form, and not `createGain()` as well;
     - properties follow `@kama/graphics`' `x()`/`xMut()` pairs.
   - **The upper tier has the middleware's words, in a module of its own** (proposed `audio::sound`): `Sound` (a
     definition with its variations), `Voice` (one playing instance, which may be virtual), `Bus`, `Snapshot` and
     `Emitter`. It reuses `AudioListener`, the same concept.
   - **Why:** one decided rule, "Web Audio's names wherever the concept is the same", as `@kama/graphics` takes
     three.js's. Frames as the public unit would turn every MDN example into a conversion, and a game thinks in
     seconds; a float64 second round-trips a frame exactly.
   - **Amended on 2026-12-16 by the owner: Web Audio is the model, never the limit.** It came up when AUD-30's step 2c,
     a stop's fade, was brought to the owner as a departure from Web Audio. The owner: "I really don't care if the lower
     tier is 100% web audio... I just want the lower tier to work across all of the platforms optimally and it should
     leverage webaudio for the web and we replicate the functionality we need from webaudio on native platforms",
     "we DO want it to be a good general purpose audio library (production grade) and thus web audio is probably not a
     bad target for the most part... just not a limiting factor either", and "The same would be true for kama graphics
     (we are using Three.js as a model but not replicating it exactly)". kyoten is one consumer of the package, and a
     DAW would be another.
     - **What this means:** Web Audio's names and units stay wherever the concept is the same, and MDN still documents
       those. Where a production-grade general library needs something Web Audio lacks, the lower tier gains it, at
       parity on every platform. Since the DSP is the package's own kama on every leg (decision 1), an addition is
       built once. The lower tier already had such additions: `update()` and its backlog (decision 33), declared
       capacities, `Result` errors, the device, and the parameter pool (decision 105). From now on, an addition's
       section in SPEC.md says that it is not Web Audio's, and FEATURES.md's Web Audio column reads `—` for it.
     - **Who decides an addition:** it is a detail settled in its row and recorded for the owner to object to, as the
       upper tier's are. Only a change to the model itself goes to the owner.
4. **Decided on 2026-11-13: counted resources for the program, slots with generations for the engine** (area 2,
   ownership). The owner took the recommendation.
   - **What the program holds.** A node or a buffer is a `type resource`: a copy shares it, and the last copy dropped
     releases it, as `@kama/gpu`'s handles and `@kama/graphics`' assets do.
   - **What the audio side sees.** Only a slot index and a generation, never a pointer.
   - **Where the count lives.** On the program's side only, so the audio thread never touches it. The program's side
     picks the slot, so creating a node needs no round trip, and the next command can name it in the same frame.
   - **When a node dies, Web Audio's rule.** After the last drop the audio side keeps the node while it can still
     sound: a scheduled or playing source until it ends, and any node with a live input or a tail not yet silent. It
     then reports the slot freed (decision 9), and the program's side reuses the slot with the next generation.
   - **The context.** It is a resource, and every node holds the context's state, as `@kama/gpu`'s children hold the
     device's. Web Audio's `close()` ends it early. A later call on one of its nodes is a reported error, never a trap
     (`@kama/gpu`'s decision 9: nothing a program passes ends it).
   - **Why:**
     - A number crosses every boundary the engine has: shared memory, the separate wasm instance of a page that cannot
       be isolated (decision 7), and later a plugin in its own process.
     - A count the audio thread decremented would make it the thread that frees.
     - A plain handle with an explicit release would leak a slot when forgotten, and would depart from the siblings'
       RAII.
   - **Amended on 2026-11-16:** decision 34 says what keeps the count (a row of the program side's slot table) and
     an id's width, and decision 35 when a dropped node's release is sent.
5. **Decided on 2026-11-13: the audio thread never waits on an allocator** (area 2, ownership). The owner: "I think
   option 1."
   - **Where memory is shared (natively, and on an isolated page).** The program's side allocates everything the
     audio side will use before the command that hands it over: a node's state, delay lines, sample data and a
     program's processor (decision 11). It frees what the audio side hands back on the way back (decision 9). The audio
     thread never calls the allocator.
   - **Where it is not shared (a page that cannot be isolated).** The worklet's own wasm instance is the engine
     (decision 7), and it allocates only in its message handler, between quanta, where no other thread can hold its
     heap.
   - **Why** (RESEARCH.md § 6.3, § 6.4):
     - With shared memory one `malloc` on Firefox's audio thread waited 63.5 ms for emscripten's allocator lock (24
       quanta), and Chrome's worst was 0.9 ms.
     - mimalloc's tail was still 410 µs, and macOS natively reached 0.5 ms while the heap grew.
     - In an instance of its own, a `malloc` took 7 ns, with no lock anyone else can hold.
6. **Decided on 2026-11-13: declared capacities and an injected allocator** (area 2, ownership; asked because of the
   owner's question on decision 5). The owner asked: "Does kyotens design so far allow for the custom allocator usage?
   does it allow for pre-computed max total allocation?" kyoten's answer is yes for its own stores: a Budget record
   per (zone, layer, prefab), reserved up front or committed in controlled steps, and one block per zone once kama's
   KR-326 lands (kyoten's `components.md` question 6, KY-17). Nothing yet said how audio takes memory. Asked, the
   owner took the recommendation.
   - **Declared capacities.** Every limit is a field of the context's options: node slots, voices, the command ring,
     the backlog (decision 8), sample memory and streaming buffers. So the library's footprint is known when the
     context is created.
   - **An injected allocator.** Everything the library allocates (on the program's side, decision 5) comes from a kama
     `Allocator` the program hands the context, defaulting to the global heap. kyoten hands audio an `Arena` sized from
     a Budget record. A program that replaces the whole heap with `@globalAllocator` needs nothing more.
   - **At a limit, the answer is declared.** The upper tier steals a voice by its rules, or the call returns an error.
     The library never allocates past a limit and never drops silently.
   - **Why:** kyoten's vision asks for "a footprint you can calculate" and budgets per element. Dependency injection
     (kyoten's rule) is how a library takes what it depends on.
   - **Amended on 2026-11-18:** decision 36 says how the allocator is handed over: as callbacks, `AudioMemory`.
   - **Amended on 2026-11-21:** decision 44 makes a buffer's samples the allocator's, drawn at the buffer's make, so a
     context declares the buffers its audio side holds, not their bytes.
7. **Decided on 2026-11-13: stamped commands on one ordered ring per context, by two routes** (area 2, the real-time
   model). The owner took the recommendation.
   - **The commands.** Each call becomes a flat, typed command stamped with the int64 frame it applies at. One ring per
     context keeps them in order, levels with cues, as the peers' rings do. Only the thread that owns the context
     pushes, and that thread may be a worker.
   - **The routes.** The same bytes travel two ways:
     - natively and on an isolated page, through a ring in shared memory that the audio thread drains at the top of
       each quantum;
     - on a page that cannot be isolated, as one transferred `ArrayBuffer` per flush, sent to the engine's own
       instance in the worklet (`-sENVIRONMENT=worklet`, a second build of the program).
   - **Replay.** A recorded command stream replays offline, so a bounce and a test that compares samples are the same
     run.
   - **Why** (RESEARCH.md § 6.1, § 6.2, § 6.4):
     - The ring in kama passed 10⁷ commands in order on both legs, and its test caught a missing release on the M4.
     - It delivered every command in the next quantum in both browsers, idle or busy, and from a worker `main`.
     - emscripten's `postMessage` route was up to 6 quanta late in Firefox. It allocates an object per message, and
       only the page's thread can use it.
     - A page that cannot be isolated still gets each frame's commands within 2.4 quanta of the best case, and kama
       builds the worklet's instance with no gap.
   - **Amended on 2026-11-15:** decision 32 says what the stamp is (a call's own time, which its node keeps), and
     decision 33 says that a flush lands whole.
8. **Decided on 2026-11-13: overflow never drops and never blocks** (area 2, the real-time model). The owner took the
   recommendation.
   - **The backlog.** Commands that do not fit the ring wait in order in a backlog on the program's side, flushed
     first on the next flush. Its high-water mark is counted.
   - **Its bound.** The backlog's size is a declared capacity (decision 6). Past it the call returns an error to the
     program; the command is never lost silently.
   - **A late command,** one whose frame has passed, applies at the next quantum and is counted as late.
   - **The audio side** only ever sees whole commands, in order, and never waits.
   - **Why:** the peers drop and count, which loses a stop (a stuck note) or a release (a leaked slot). A DAW cannot
     accept that, and the program could not see it at the call.
   - **Amended on 2026-11-15:** every call waits in the backlog until a flush (decision 33), and a late command is one
     whose own time has passed when it lands (decision 32).
9. **Decided on 2026-11-13: the way back is a ring of events and snapshots of levels** (area 2, the real-time model).
   The owner took the recommendation.
   - **Events go on a second ring:** a sound's end, a slot freed, an error, and a buffer or processor handed back to
     free. It is sized from the slot capacity, so lifecycle events cannot overflow it: a slot frees at most once before
     the program reuses it.
   - **Levels are latest-value snapshots** the audio side overwrites every quantum, never queued: meters, and the
     playhead's frame with its output timestamp.
   - **The program polls both** in the context's `update()`, as `@kama/gpu` polls and `@kama/window` pumps. The engine
     never calls back into kama.
   - **Why** (RESEARCH.md § 6.2):
     - A snapshot was 1 quantum old when read.
     - An event polled once a frame arrived by the frame that acts on it.
     - 64 meters a quantum by `postMessage` is 24,000 messages a second from the audio thread, up to 12 quanta stale
       in Firefox.
10. **Decided on 2026-11-13: the upper tier runs in `update()`, on the program's thread** (area 2, the real-time
    model). The owner took the recommendation.
    - **What runs there.** The program calls the context's `update()` once a frame, as FMOD Studio's synchronous update
      is called. In it the upper tier steals voices, applies snapshots, moves emitters and computes attenuation, and
      turns "play this footstep here, on the effects bus" into lower-tier commands stamped a little ahead.
    - **The audio side only executes.**
    - **The library starts no thread of its own.** A program that wants FMOD's asynchronous update calls `update()`
      from a thread it owns, and the context moves there whole.
    - **Why:**
      - Dependency injection: nothing is hidden.
      - A page that cannot be isolated has no second thread.
      - A worker `main` drove the ring as promptly as the page's thread did (RESEARCH.md § 6.2).
      - A stamped command scheduled ahead makes the update's thread irrelevant to timing.
11. **Decided on 2026-11-13: a program's own DSP implements `type contract AudioWorkletProcessor`, in the same quantum
    on both legs** (area 2, a program's own DSP). The owner took the recommendation.
    - **The contract.** `fn bool process(inputs:, outputs:, parameters:)`, Web Audio's shape: planar `View<float32>`
      channels; an a-rate parameter as one value per frame, or one when it is constant; and a return value that keeps
      the node alive.
    - **The checks.** The contract member is `@noheap`, and the render callback's `fnptr` type is
      `@noheap @noparks`. KAUD-2's no-blocking proof joins them when kama has one.
    - **Its lifetime.** The processor is built on the program's side, moved to the audio side by the create command,
      and handed back to be dropped on the program's side (decision 5).
    - **One block size on both legs.** Natively the engine renders in the same quantum as the web, 128 frames or what
      `renderSizeHint` sets, with a FIFO in front of the device. So a processor sees identical blocks on both legs and
      the samples compare bit for bit. The FIFO adds up to 127 frames, and only when the device's buffer is not a
      multiple of the quantum.
    - **Why** (RESEARCH.md § 6.1): kama 0.9.938 refuses an implementation of a `@noheap` member that is not
      `@noheap`. Its walk follows a call through a contract value, even an `Owned<Processor>` held in a field, into
      every implementation, and refuses an allocation or a wait in any of them. A device-sized block would put k-rate
      parameters on different frames on each leg.
    - **Amended the same day:** decision 13 adds how a processor is made (and its lifetime on a page that cannot be
      isolated), and decision 15 makes "one block size" the engine's declared block.

12. **Decided on 2026-11-13: both web routes, the loader picking one** (area 3, the web). The owner took the
    recommendation.
    - **The shared route is the default.** On an isolated page:
      - one build of the program, its memory shared;
      - the `AudioContext` on the page's thread, and the engine as the processor of one `AudioWorkletNode` through
        emscripten's Wasm Audio Worklet;
      - commands through the ring (decision 7).
    - **A program that may land on a page that cannot be isolated also ships the pair:**
      - the program's build, its memory not shared, which only sends commands, one transferred `ArrayBuffer` a flush;
      - a second build of the same program for the worklet (`ENVIRONMENT=worklet`), which is the engine.
    - **The loader picks one at start by `crossOriginIsolated`,** as kyoten's `web-and-native.md` (§ Decided, item 5)
      already does for a threaded game and its single-threaded build.
    - **Until kama can build the second artifact (KAUD-5),** the package ships what a program copies:
      - the targets;
      - the worklet's entry points;
      - the loader page.

      The package's C seam picks its route when it compiles, by `__EMSCRIPTEN_WASM_WORKERS__`.
    - **Why** (RESEARCH.md § 7.1):
      - One source tree built both routes, and both made the same samples in Chrome and Firefox.
      - Shared memory alone would leave a page that cannot send the headers (an embed, some hosts) with no engine.
      - The unshared route alone would give up the ring's next-quantum delivery, a worker `main` driving audio, and
        the shared heap.
13. **Decided on 2026-11-13: a program's processor is registered by name and built from plain-data options** (area 3,
    a program's own DSP). The owner, asked whether this was the production answer and whether it changed decision 11:
    "I assume option 1 is the production answer?" Told it does, in part, the owner said to record it.
    - **Web Audio's model, on both routes.**
      - The program registers each processor type under a name, with a factory, as `registerProcessor` does.
      - A node is created with options that are plain data, as `processorOptions`.
      - The same program code works on either route.
    - **On an isolated page, decision 11 holds in full:** the program's side runs the factory, hands the processor over
      with the create command, and drops it when it comes back.
    - **On a page that cannot be isolated,** the worklet's own instance runs the same factory between quanta, from the
      create command's bytes, and drops the processor itself. Decision 5 already lets that instance allocate there.
    - **Why** (RESEARCH.md § 7.1): a processor built inside the worklet's instance from its options made the same
      samples as one built on the program's side. The other answers were to serialize a built processor whole, which
      kama has no general way to do, or to have no program DSP on such a page.
14. **Decided on 2026-11-13: the program chooses `reproducible-float`** (area 3, identical samples). The recommendation
    was that the package set it. The owner: "Is there a reason you didn't recommend option 2? It seems like the program
    that consumes the package should be able to decide? Kyoten will prefer reproducible... but some applications will
    not I assume." Re-examined, the owner was right, and the owner took the revised answer.
    - **The package sets no float mode.** `reproducible-float` is program-wide: no FMA contraction anywhere, and musl's
      math compiled in. A library setting it would impose it on every program.
    - **What it buys:** the same samples between builds, native against web and debug against release. A bounce
      already equals its own playback within one build, with or without it: the same code, block and bits.
    - **The package's own tests program sets it,** so its tests that compare legs hold. Its docs say what it buys.
      kyoten keeps it on.
    - **Why** (RESEARCH.md § 7.1): with it, native debug and release made the web's hash; without it, native release
      (fused multiply-adds, Apple's `sinf`) and native debug each made another.
15. **Decided on 2026-11-13: the engine renders in its own declared block; Web Audio 1.1's features are reported, never
    required** (area 3, the platforms' differences). The owner first asked what the problem was. Told that the block
    decides when a k-rate parameter changes, so a block that followed the browser would make a program sound different in
    Chrome and Firefox, the owner said: "it sounds like option 1 is the flexible and best production answer?", and
    confirmed it.
    - **The engine's block is the program's setting,** 128 frames by default, and the same on every leg. So a program's
      samples never depend on the browser or the device.
    - **The platform's callback size is only a request:** `renderSizeHint` on the web, the period natively. When the
      callback is a multiple of the block, the engine runs several blocks a call; otherwise a FIFO bridges them. On the
      Mac at 128, CoreAudio gave the period asked, so no FIFO was needed.
    - **Each Web Audio 1.1 feature is used where present and reported on the context, never required:**
      - `setSinkId`, and Firefox's `selectAudioOutput`;
      - `renderSizeHint`;
      - `onerror`;
      - `playbackStats`. Underruns are counted where the platform or the engine can count them (Chrome, natively),
        and reported as unknown elsewhere.
    - **Why** (RESEARCH.md § 7.2, § 7.3):
      - Chrome honours `renderSizeHint` from 64 to 512 and hands the worklet that block. Firefox always gives 128.
      - `latencyHint` moves Chrome's output latency from 17 to 33 ms; Firefox ignores it.
      - CoreAudio gave every period asked from 32 to 256 frames.
16. **Decided on 2026-11-13: the package unlocks the context on the first gesture** (area 3, starting). The owner took
    the recommendation.
    - **The unlock:** the package's page-side JS adds a one-shot listener for the first `pointerdown`, `keydown` or
      `touchend`, which calls `resume()` inside the handler. Every browser accepts that, Safari included.
    - **The program sees the context's state** (`suspended`, `running`, `interrupted`, `closed`) in `update()`, and may
      call `resume()` itself.
    - **iOS's audio session type** (whether the silent switch mutes it) is an option of the context.
    - **Why** (RESEARCH.md § 7.2):
      - In Chrome, with no gesture, `resume()` stays pending. After one click it works from anywhere, a worker's
        message and 6.5 s later included.
      - Safari is said to want `resume()` inside the handler (not yet measured), and the listener meets that.
17. **Decided on 2026-11-13: miniaudio's device layer natively, with small seams of our own** (area 3, the native
    device). The owner: "it sounds like option 1... we may eventually want to write our own in kama in the future."
    - **The vendoring:** miniaudio's sources (public domain or MIT-0), its device layer only (`MA_NO_DECODING`,
      `MA_NO_ENCODING`, `MA_NO_GENERATION`, `MA_NO_RESOURCE_MANAGER`, `MA_NO_ENGINE`, `MA_NO_NODE_GRAPH`). On Apple,
      `MA_NO_RUNTIME_LINKING`, with the frameworks linked directly, for notarization. Nothing reaches the web build.
    - **What miniaudio lacks, in small C seams of our own:**
      - render workers joined to the device's workgroup (decision 19);
      - device added and removed events, from CoreAudio's listeners, `IMMNotificationClient` and PipeWire.
    - **Consoles:** a console's private package implements miniaudio's custom-backend vtable.
    - **Tests:** a test renders offline. The null device is a smoke test of the seam only.
    - **The device seam is the package's own,** so kama-native backends can replace miniaudio later, as the owner
      foresees.
    - **Why** (RESEARCH.md § 4, § 7.3):
      - On CoreAudio it gave the period asked from 32 to 256 frames, with 8.7 ms of output latency at 128.
      - Its callback thread is real-time and already in the device's workgroup.
      - It compiles in 1.2 s and adds 121 KB, and a kama `@noheap @noparks` render recovered a forced panic in it.
      - The alternatives:
        - SDL 3 has shared-mode WASAPI only and no promised callback size, and `@kama/window`'s SDL is Windows-only
          with audio off;
        - writing each OS's backend now is much more code, with no console seam for free.
18. **Decided on 2026-11-13: input is Web Audio's model on both legs** (area 3, input). The owner took the
    recommendation.
    - **An input is a source node feeding the engine.**
    - **On the web:** `getUserMedia`'s stream, then a `MediaStreamAudioSourceNode`, then the engine's worklet input. The
      browser's processing (echo cancellation, noise suppression, gain control) is set by constraints.
    - **Natively:** a miniaudio capture or duplex device feeds the same node. Echo cancellation comes from the OS's voice
      processing where it has one (Apple's VoiceProcessingIO, Windows' communications capture, Android's
      `VOICE_COMMUNICATION`), measured with the voice-chat example.
    - **A real microphone waits for the owner's hardware and OK.**
    - **Why** (RESEARCH.md § 7.2): in both browsers a stream reached the worklet's input as planar 128-frame channels.
      Chrome turns its processing on by default, and each part turns off.
19. **Decided on 2026-11-13: declared render workers natively, one thread on the web** (area 3, cores). The owner: "I
    assume option 1 is the production grade... most flexible and most performant option?" Told it is (one thread is
    still cheaper for a small mix, which is why the default is 0), the owner's answer stood.
    - **The setting:** natively the render may use a declared number of render workers, an option of the context. 0,
      the default, means the device's own thread.
    - **The workers:** the package starts them as real-time threads joined to the device's workgroup (`os_workgroup`
      on Apple; MMCSS "Pro Audio" on Windows; `SCHED_FIFO` through rtkit on Linux). They are woken by a semaphore,
      never by spinning.
    - **The sum:** rows are summed in a fixed order, so the samples equal the one-thread render's.
    - **The exception to decision 10:** the library starts no thread except these. Only the audio side can make a
      thread that joins the device's workgroup.
    - **On the web the render stays on the worklet's one thread.**
    - **Why** (RESEARCH.md § 7.4):
      - 4 real-time workers joined to the workgroup ran a quantum in 0.34 to 0.44 ms against one thread's 1.1 to
        1.3 ms, with no overload idle or under full load, and the same bits.
      - Plain threads were slower than one thread and overloaded the device under load, and spinning workers failed.
      - On the web, Wasm Workers made a quantum slower (2.0 against 1.3 ms) and collapsed under load: 2,985 underruns
        in 16 s in Chrome.

20. **Decided on 2026-11-13: spatial sound is our own rungs, in kama, on both legs; geometric acoustics is a later tier
    of this package, also in kama** (area 4, question 1). The owner first asked: "Do we need Steam Audio? can we write
    our own? … I'm just curious what Steam Audio brings and if we can do it in kama better?" Told what Steam Audio adds
    (geometric acoustics from the scene's triangles), the owner asked where it would live, whether to use Steam Audio
    first, and how big a lift it is. Told the plan in one line, the owner took the recommendation.
    - **The core, now: four rungs in kama, the same on every leg.** Each rung is chosen per sound:
      - equal-power panning;
      - HRTF binaural: the HRIR blended from the grid's four nearest directions, minimum phase with each ear's onset as
        a fractional delay, convolved by partitioned FFT, crossfaded when the filters change;
      - Ambisonics: sources encoded into one field, rotated by the head's pose, decoded binaurally once;
      - the room's inputs, set by the program: distance and air absorption, occlusion and transmission as filters,
        reverb sends, and a slot for a reflection impulse response.
    - **The room's inputs are the seam.** Whatever computes acoustics (a program's own code, or the later tier) drives
      them through the same commands (decision 7).
    - **Geometric acoustics comes later, as a tier of this package, written in kama:**
      - occlusion and transmission by ray casts (small);
      - a reverb whose decay is estimated from rays bounced through the room (medium);
      - pathing around corners from a baked probe graph (medium to large);
      - convolution reflections, Ambisonic impulse responses traced per source or baked at probes (large).
      It takes triangles with acoustic materials and a ray-tracing contract, which a program fills with its own scene
      (kyoten with its physics scene, or a WebGPU tracer). kyoten's part is only the binding. It runs on the program's
      side, never on the audio thread. When a program first needs it, it gets its own probe, with Steam Audio as the
      reference. At Steam Audio's quality it is the package's biggest feature.
    - **No Steam Audio wrapper first:** nothing that uses this package needs it yet.
    - **Why** (RESEARCH.md § 9.1):
      - The kama renderer made the same samples natively, in Chrome and in Firefox, with SADIE II's data. A moving
        source does not click.
      - Natively it costs what Steam Audio's binaural does (64 voices: 170 against 184 ms of a core per second).
      - Steam Audio's native and wasm builds differ by rounding (107 dB down, but 359 of 51,200 samples equal), so a
        bounce or a test cannot match across legs. Its wasm is 6.03 MB and experimental, against the renderer's 76 KB.
      - Its default HRTF is CIPIC's, under CIPIC's terms, and its GPU path is AMD's OpenCL.
      - **On the web the renderer costs what it does natively at `-O3`, and 5 to 10 times more at kama's fixed
        `-Oz`.** So the web's voice count waits on KAUD-6.
21. **Decided on 2026-11-13: the core's FFT is pffft, through the package's C seam** (area 4, question 1 continued). The
    owner took the recommendation.
    - **The vendoring:** pffft (the copy r8brain 7.7 bundles), its FFTPACK v5 notice kept in the package's notices.
      It is compiled with `-ffp-contract=off`, which `reproducible-float` already sends to a C seam.
    - **Before it ships,** its x86-64 SSE path is compared with NEON's and wasm's on the Windows box.
    - **A kama FFT can replace it later behind the same seam,** as kama-native device backends may replace miniaudio
      (decision 17).
    - **Why** (RESEARCH.md § 9.1):
      - The FFT is most of a voice's cost (57 to 85%), and the probe's kama FFT is 15 times slower than pffft:
        2,701 against 180 ns for a forward and an inverse of 256 points natively, and 2,221 against 193 ns in wasm.
      - pffft made the same bits natively (NEON), in wasm SIMD and in wasm scalar.
      - It adds 37 KB of wasm.
22. **Decided on 2026-11-13: HRTF data is converted at build time; reading SOFA at run time is an option** (area 4,
    question 2). The owner took the recommendation.
    - **The converter is the package's build tool.** It turns any SOFA set into the package's compact table: the
      set's regular grid, each HRIR minimum phase with each ear's onset, and SH HRIRs for the Ambisonics rung, fitted
      by MagLS. A set on another grid is resampled onto one.
    - **The default is SADIE II's D1 (the KU100 dummy head, Apache-2.0)** at 2° of azimuth, 64 taps and float16:
      about 1 MB. The dataset's citation goes in the package's notices. A program may ship the full set, or any other.
    - **Reading SOFA at run time is a module a program opts into,** natively and on the web, for a set the program
      cannot know when it is built, such as a listener's own measured HRTF. It reads through libmysofa and converts in
      memory into the same table.
    - **Why** (RESEARCH.md § 9.2):
      - The full set is 16.3 MB as float32.
      - At 2°, 64 taps and float16 the error is 0.38 dB mean and 1.1 dB at the 95th percentile, about the threshold
        of audibility.
      - Minimum phase with onsets interpolates far better than raw HRIRs (at 5°: 0.45 against 1.57 dB).
      - libmysofa reads D1 in 101 ms natively and 117 ms in wasm, and adds 48 KB of wasm. The table reads in 2.5 ms.
      - Plain least squares makes SH HRIRs 15 dB wrong at order 3, and MagLS makes them 6 dB wrong.
23. **Decided on 2026-11-14: our C decoders on both legs; AAC through the platform** (area 4, question 3). The owner
    took the recommendation.
    - **The decoders, in the package's C seam on every leg:**
      - dr_wav and dr_flac;
      - dr_mp3, LAME's tag read for its delay and padding;
      - stb_vorbis;
      - libopus through opusfile in Ogg, and through nestegg in WebM.
    - **The containers:** libogg, nestegg (WebM) and minimp4 (MP4), with the MP4 edit list read for AAC's priming.
    - **Each codec is a module a program opts into,** so a program ships only the decoders its files need:
      - dr_wav 21 KB, dr_mp3 30 KB, stb_vorbis 43 KB, dr_flac 52 KB;
      - Opus 168 KB with its Ogg reader;
      - the containers 11 to 15 KB each.
    - **AAC goes through the platform,** since its patents keep a decoder out of the package. On the web that is
      WebCodecs, fed by the package's MP4 reader, which trims the edit list's priming itself. Natively it is the OS's
      decoder: AudioToolbox on Apple, Media Foundation on Windows. AAC's samples are the one exception to "the same on
      every leg", and the docs say so.
    - **Decoding never runs on the audio thread.** A buffer is decoded before it is handed over (decision 5), and a
      stream is question 5's.
    - **Revised on 2026-12-12 for WAV** (decision 84): WAV is read by the package's own kama code, and dr_wav is the
      tests' reference alone. How a program opts into a codec is decision 83's.
    - **Why** (RESEARCH.md § 9.3):
      - Our decoders made the same samples natively and in wasm for every fixture.
      - They trim each container's priming (the 2 s loop is exactly 96,000 frames from every codec).
      - In wasm they decode as fast as the browsers' own (10 min of Opus: 848 ms against Chrome's 838).
      - The browsers differ from ours and from each other. Chrome's `decodeAudioData` turns 16-bit PCM half an LSB
        from its own WebCodecs and drops 24 frames of WebM Opus, and the lossy codecs differ by 79 to 145 dB.
      - WebCodecs trims no padding and no priming but Opus's pre-skip, and Safari fails FLAC and Vorbis.
24. **Decided on 2026-11-14: our resampling ladder in kama for every voice; libsamplerate's best for converting a whole
    buffer** (area 4, question 4). The owner asked: "what is the best quality production answer? is that option 1? I
    assume if we choose option 1 we can later write it all in kama in the future?" Told yes to both, the owner took it.
    - **A voice reads its buffer through our ladder,** chosen per sound. The rungs:
      - linear and cubic (Catmull-Rom), the cheap ones, which alias;
      - band-limited interpolation at 8, 16 and 32 zero crossings, a Kaiser-windowed sinc whose cutoff follows the
        pitch.
      It reads at any fractional position, with a new ratio every frame, which a sub-sample start, a loop point and
      Doppler need. It is the same on every leg, and it is optimized as it is built (a polyphase bank, SIMD).
    - **Converting a whole buffer** (a file at another rate than the context's, at load or in a bounce) uses
      libsamplerate's best (BSD-2), vendored behind the package's own seam.
    - **A kama rung can replace libsamplerate later,** once it measures 140 dB or better. No program sees the change.
    - **Why** (RESEARCH.md § 9.4):
      - Every candidate but r8brain made the same samples natively and in wasm.
      - Only ours reads at a fractional position with a ratio per frame. On a Doppler sweep it leaks -115 dB at 32
        crossings; libsamplerate leaks -101 dB and speexdsp -48, since it steps its ratio per call.
      - libsamplerate's best (140 dB SINAD) is the highest quality that makes the same samples on every leg.
        r8brain reaches 152 dB, but its NEON path makes different samples in wasm.
      - Ours is not yet optimized: at equal quality libsamplerate is cheaper today.
25. **Decided on 2026-11-14: a stream is our decoders on a decode thread, on every leg** (area 4, question 5). The
    owner took the recommendation.
    - **One decode step, the same on every leg, fills each stream's ring of frames a little ahead, off the audio
      thread:**
      - natively, on a decode thread the package starts: a declared count, 1 by default, like decision 19's render
        workers. It is the second kind of thread the package starts natively;
      - on the shared route, in a Wasm Worker, into the ring in shared memory;
      - on the page route, in a decode Worker, the program's own instance. It transfers buffers of frames straight to
        the worklet's instance through a `MessagePort` the loader hands both, and the worklet hands back its read
        count. No more is in flight than the ring holds, and the main thread is never in the path. That is decision
        7's second route, carrying frames. It is a third artifact of the program, which kama cannot yet build for a
        library (KAUD-5).
    - **Each stream's ring is a declared capacity** (decision 5), 16,384 frames by default: 341 ms, or 128 KB for
      stereo.
    - **A stream is prepared, then started on a stamped frame.** Preparing opens it and fills its ring. A start, a
      stop and a hand-off from one stream to the next each fall on a stamped frame (decision 7), so the seams between
      sections are gapless.
    - **Seeks are exact.** A seek decodes from 1 s before its target and discards that, so the samples it plays are
      the file's own. It is a second stream prepared at the target and handed off on a stamped frame. Each codec's
      pre-roll is measured when its row is built.
    - **Loops:**
      - a loop back to the file's start is exact for free: the decoder restarts with its own pre-skip;
      - a loop point mid-file seeks exactly;
      - a short sample-exact loop is still a buffer (decision 5).
    - **AAC streams through the platform's decoder in the same decode step** (decision 23): WebCodecs on the web,
      AudioToolbox and Media Foundation natively.
    - **A stream reads its compressed bytes through the package's source:** whole in memory, as P8 measured, or read in
      chunks (a file natively, a fetch's body on the web) through each decoder's callbacks, which its row measures.
    - **Why** (RESEARCH.md § 9.5):
      - No stream ran dry on any leg, at any ring size from 85 ms, idle or loaded. That held natively, on the shared
        route and on the page route.
      - A stream's first frames were decoded 1 to 5 ms after it was asked for, from about 120 KB of decoder state. A
        stream is 0.3 MB, against 230 MB for 10 min decoded whole.
      - The samples are the same on every leg, the loop's seam and the end's trim included.
      - opusfile's own seek converges over half a second. 0.8 s more pre-roll made all 200 of 200 targets exact, for
        about 1 ms of decoding.
      - WebCodecs decodes 138 to 143 dB from ours and needs its end trimmed. Firefox's takes 150 to 200 ms to start,
        and Safari's fails FLAC and Vorbis (§ 3).
26. **Decided on 2026-11-14: a convolution reverb is our own convolver on every leg, and no `ConvolverNode`** (area 4,
    question 6). The owner took the recommendation. So decision 1 holds with no exception: every node is ours.
    - **A non-uniform partitioned convolution in kama:**
      - a 128-frame head, computed every quantum;
      - then longer stages. For a 3 s hall that is 16 partitions of 128 frames, 14 of 1,024 and 16 of 8,192;
      - each stage starts twice its block into the response, so its work for a block can take the whole next block.
        Its forward transform, its multiply-adds and its inverse are spread over the quanta before its output is due,
        and the stages' transforms are staggered so no quantum carries two;
      - the layout is chosen from the impulse response's length when it is loaded;
      - each output channel is convolved with its own channel of the response, as `ConvolverNode`'s stereo rule is.
        More channels (true stereo, decision 20's Ambisonic reflection slot) take the same code.
    - **pffft is its transform and its multiply-add** (decision 21), with its spectra left in its own order. **The
      vendored pffft computes its twiddles in double, rounded once to float.** As shipped, its setup takes them from
      the platform's `sinf`, so from 2,048 points up its bits differ between legs.
    - **Natively, the tail may run on a render worker** (decision 19): a stage's block is handed to a worker joined to
      the device's workgroup, and its output is due a block later.
    - **Why** (RESEARCH.md § 9.6):
      - In Chrome's worklet, at kama's `-Oz`, 32 halls ran with no underrun. Chrome's own `ConvolverNode` collapsed
        between 24 and 32.
      - A hall costs the worklet about 10 µs of its 2.67 ms (10.9 ms of a core per second offline at `-Oz`, 6.8
        natively), against 19 to 39 for a `ConvolverNode`.
      - Ours and the browsers' sound the same: all are float32 convolutions, about 130 dB from float64 and from each
        other. Ours makes the same samples on every leg, and `ConvolverNode`'s are its own.
      - Uniform partitions cost 10 to 30 times more.
      - The kama FFT's 16,384-point transform alone exceeds a quantum at `-Oz` (KAUD-6). So the long stages need
        pffft, as decision 21 has it.
      - Natively the tail on a worker took 70% off the audio thread with no late block. On one thread it already held
        32.

27. **Decided on 2026-11-15: the feature map is [FEATURES.md](FEATURES.md), one row per feature, naming only features**
    (area 5, question 1). The owner: "I think yes as drafted... I'm not sure if we should be listing production names
    though. Can we just focus on the features?" So the draft's column of the middleware's and the DAWs' names was
    removed.
    - **A row says:**
      - the feature, and its Web Audio name, which is the lower tier's own (decision 3);
      - its rungs from cheap to best, with what each needs;
      - its status (`planned`, `partial` or `built`);
      - the example that first needs it, or `asked`;
      - its test and its budget.
    - **No other product is named in the map.**
      - It names features, Web Audio's names, and the standards a feature meets (SOFA, MIDI, BS.1770).
      - A rung names its technique. Which library implements it is a decision here.
      - The products the survey read stay in RESEARCH.md § 10, as the evidence.
    - **Its test is golden samples.**
      - An offline render is hashed, and the hash must be the same in native debug, native release and wasm, and equal
        to the golden.
      - When a golden is made or changed, its render is compared with a reference within a stated dB: a float64
        implementation, the spec's formula or a reference library. Only an explicit command changes a golden.
      - The platform's own samples (AAC) are compared in dB instead.
    - **Its budget is three measurements,** and never limits what is built:
      - the wasm a feature adds (KB, brotli);
      - its render cost, in ms of a core per second of audio for one instance, natively and in wasm at `-Oz`, with
        `-O3` noted while KAUD-6 is open;
      - its memory for one instance (decision 6).
    - **Two guards hold it,** ported from `@kama/graphics`': `tools/check-features.sh` and `tools/check-roadmap.sh`.
      Each of their 27 failure cases was seen to fail, for its own reason, on a mutated copy
      (`.scratch/area5/mutate_guards.py`).
    - **Why:**
      - It is `@kama/graphics`' reason (kyoten's `rendering.md`, 2026-11-11): one list says what is built, what each
        example needs and what each costs, so the order cannot drift and nothing lands untested.
      - A hash that holds on every leg is audio's golden image. It is possible because decision 14 makes the samples
        identical.
      - The reference check keeps a wrong first render from becoming the golden.
28. **Decided on 2026-11-15: the order is by example** (area 5, question 2). The owner: "option 1 sounds good to me so
    far."
    - **Seven slices,** each what one of the library's examples needs, built end to end on the web and natively, each
      example a test (ROADMAP.md, AUD-29 to AUD-35):
      1. a sample-exact loop (cosmic-forge's CF-24), the first slice through every part;
      2. a game's sounds;
      3. adaptive music;
      4. voice chat;
      5. spatial sound on a standalone headset;
      6. a synth on MIDI;
      7. a multitrack session.
    - **Then the state of the art, as programs ask:**
      - SOFA at run time (AUD-19);
      - geometric acoustics (AUD-20);
      - audio objects (AUD-36) and haptics (AUD-37);
      - kama in place of the vendored C (AUD-38).

      The first publish runs alongside (AUD-39).
    - **The 28 parts that areas 2 to 4 decided keep their ids,** and each is built by the first slice that needs it
      (ROADMAP.md § The parts).
    - **The headset slice moves earlier** as soon as kama's Android app (kyoten's KY-2) and an XR package (kyoten's
      KYR-31) land.
    - **Why:**
      - The games come first. kyoten's audio module (KYR-15) binds the game's-sounds slice for its fps example (KYR-65),
        and the DAW (KYR-35) is later on kyoten's roadmap.
      - The loop is first because it is the smallest slice through every part, and a real user is waiting on it.
      - The survey added adaptive music, which all the game middleware has (RESEARCH.md § 10.1).
29. **Decided on 2026-11-15: a DAW's own engine is a package of its own, on this package's public API** (area 5,
    question 3, and decision 2's open question). The owner took the recommendation.
    - **That package holds what is a DAW's alone:**
      - editing the tempo and meter map, and positions in beats;
      - tracks and clips, with fades, crossfades and warping;
      - punch and loop recording, takes and comping;
      - plugin hosting (CLAP natively and WebCLAP on the web), with process isolation natively;
      - sync by MIDI clock and MTC;
      - the project document and its undo.

      It is built when kyoten's DAW tool (KYR-35) or another DAW asks for it, and named then.
    - **This package keeps what a game also uses:**
      - sample-accurate automation;
      - latency reported and compensated;
      - sidechain inputs, buses and sends;
      - an offline bounce, and render workers;
      - metering and loudness, and recording to a file;
      - the tempo map as a function from beats to frames, which adaptive music needs too.

      The multitrack session slice (AUD-35) proves the graph carries a DAW before that package exists.
    - **It uses only the public API,** as the upper tier uses the graph's (decision 2), so nothing it needs is out of
      another program's reach.
    - **Why** (RESEARCH.md § 10.2):
      - Plugin hosting loads a third party's code at run time. Natively that is a binary called on the audio thread or
        in a sandbox process, and on the web a third party's wasm instantiated in the worklet. A game never ships it,
        and a console's platform may not allow it.
      - The project document and its undo are an application's.
      - The engines that split them show the line: one DAW engine ships its graph as a layer usable without its
        session model, and a widely used plugin framework keeps its graph apart from any session.
      - The mature DAW engines are GPL or AGPL, as are Rubber Band and Ableton Link, so they are references, never
        dependencies.
30. **Decided on 2026-11-15: speech is a package of its own, on this package's public API** (area 5, question 4, for
    kyoten's KYR-76). The owner took the recommendation.
    - **Its two ladders:**
      - **text to speech:**
        - the platform's voice played by the platform. On the web it is the only rung with no model, and the engine
          ducks the mix around it;
        - the platform's voice as samples into the mix (Apple, Windows and Android);
        - a local voice model rendering into the mix on every leg;
      - **speech to text:**
        - the platform's recognizer on the device, fed the engine's frames: Chrome and Firefox through a
          `MediaStreamTrack`, Apple and Android through buffers;
        - a local model on every leg, downloaded only when a player turns it on.
    - **This package's half is three lower-tier features, built by the voice-chat slice (AUD-32):**
      - frames tapped from any node to the program's thread;
      - a source the program feeds;
      - on the web, the output as a media stream.

      None of them is speech's alone: voice chat's encoder and the network use them too.
    - **Wherever the platform or a model gives samples, the voice renders into the mix,** so it can be placed, ducked
      and sent over voice chat. One accessibility guideline sends a player's typed chat as speech on the voice channel.
    - **Which rung each leg defaults to, and what may leave the device,** are that package's and kyoten's to decide
      (kyoten's `accessibility.md`, questions 4 and 5).
    - **Why** (RESEARCH.md § 10.3):
      - Web Speech's synthesis never reaches Web Audio: measured in Chrome 157 and Firefox 160, and its proposal has
        had no activity since 2019.
      - Natively, three of the four OSes hand back samples; Linux's does not.
      - The models are tens of MB and need an inference runtime, which an audio engine does not.
      - The platforms' speech services are bindings of their own.
      - Recognition runs off the audio thread anyway.
31. **Decided on 2026-11-15: the package's first cut of modules** (AUD-29's first question). The owner took the
    recommendation.
    - **`audio`** is the lower tier, Web Audio's graph under Web Audio's names (decision 3).
    - **`audio::sound`** is the upper tier: `Sound`, `Voice`, `Bus`, `Snapshot` and `Emitter` (decision 3's proposal).
    - **`audio::rt` is public,** and holds the real-time primitives that the engine and a program's own DSP share. The
      first is the lock-free ring the command protocol runs on (AUD-1), and the tap's and the fed source's rings of
      frames follow.
    - **Why `audio::rt` is public:**
      - the tests program is a package of its own, and reaches only public modules;
      - the DAW and speech packages are built on this package's public API only (decisions 29 and 30), and move data
        between a real-time thread and the program's the same way;
      - kama's `internal` visibility would hide it from both.
    - **Amended on 2026-11-16:** the backlog in front of the ring (decision 33) and the slot table (decision 34) are
      among its primitives.
    - **Amended on 2026-11-18:** an internal module, `audio::graph`, holds what a context and its nodes share, so the
      lower tier's files share it and no program can import it (settled under decisions 4 and 34, and reported).
32. **Decided on 2026-11-15: a call scheduled ahead waits in its node, as in Web Audio** (AUD-29, the command
    protocol). Decisions 3, 7 and 8 had left this open: the audio side drains the ring once a quantum, so something
    has to hold a `src.start(when: 2.0)` for the 750 quanta until its time comes. The owner took the recommendation.
    - **A command applies in the quantum it lands in.** The audio side drains the ring at the top of each quantum and
      applies every command there, in order. A call with no time of its own takes effect in that quantum, as Web
      Audio's control messages do: a node made, a `connect()`, a property set.
    - **A call's time travels inside its command,** as the int64 frame decision 3 converts it to (a source's start
      also carries its sub-frame fraction). That is decision 7's stamp, and the node keeps it:
      - a source keeps its start and stop frames in its slot;
      - a parameter keeps its events in its timeline. The timeline's capacity is declared per parameter (decision 6),
        and a full timeline is an error at the call. The program's side knows every event it added, and from the
        playhead (decision 9) which ones have passed. So its count never says fewer than the audio side holds;
      - the render splits a quantum at each frame that falls inside it.
    - **A time that has already passed when its command lands** follows Web Audio's rule: a start begins at once, and
      an automation event takes effect at once. The command is counted as late (decision 8).
    - **Nothing queues on the audio side but the nodes' own state,** so its memory is the slots and the timelines, and
      both are declared.
    - **Why:**
      - A ramp has to reach the audio side before its end time. `linearRampToValueAtTime(value: 1, endTime: 2.0)`
        ramps from the event before it, so the timeline must live in the node either way.
      - Holding every command until its own frame would take a pending table on the audio side, a third limit. It
        would also add a lead to every untimed call, to make a `connect()` exact to the sample when Web Audio gives a
        `connect()` no time at all.
      - Web Audio's model is decision 3's, so MDN documents the lower tier's timing as well as its names.
    - **For replay** (decision 7), a run made in real time also needs the quantum each flush landed in. The way back
      can report it. How is decided when replay is built (the `session` example).
    - **Amended on 2026-11-20:** decision 40 declares the timelines' capacity per context, in one pool that its
      parameters share, and decision 42 says how each side drops the events the render has passed.
33. **Decided on 2026-11-15: a flush lands whole, in one quantum** (AUD-29, the command protocol). The owner took the
    recommendation.
    - **Calls collect in the program side's backlog** (decision 8), in order. The context's `update()` flushes it
      (decision 10), and so does an offline render before it starts:
      - as many calls as the ring has room for move into it;
      - one release store publishes them, so the audio side sees all of them in the same quantum, or none.
    - **What does not fit waits,** in order, and goes first on the next flush (decision 8). Only then can a frame's
      calls split across quanta, and the backlog's counts show it.
    - **Both web routes behave the same.** The page route already sends one transferred `ArrayBuffer` a flush
      (decision 12), and the worklet's instance applies it between quanta.
    - **Why:**
      - a crossfade made of two `.value` sets cannot land a quantum apart;
      - the shared route and the page route apply a frame's calls alike;
      - a call waits only until the end of its frame's `update()`, which is where the upper tier makes its calls
        (decision 10).
34. **Decided on 2026-11-16: a node's count is kept in the program side's slot table** (AUD-2's questions 1, 3 and 4).
    The owner took the recommendations.
    - **One row per slot, on the program's side alone,** so the audio thread never touches a count (decision 4).
      - A node's handle holds the context's state, its slot and its generation.
      - A copy counts its row up and a drop counts it down, as `@kama/gpu`'s `StateHold` counts its C block by hand.
      - A buffer is counted the same way.
    - **Its capacity is declared** (decision 6):
      - the table is taken once, when the context is made, from the allocator the context is handed, and never grown;
      - a full table is an error at the call that makes a node, and nothing is made;
      - nothing is allocated per node.
    - **An id is a 32-bit slot and a 32-bit generation in one int64,** the field a command names a node by.
      - A freed slot is reused with the next generation.
      - A slot whose generation would wrap is retired, never reused.
    - **The table is one of `audio::rt`'s public primitives,** beside `Ring` and `Backlog`, for the reasons decision 31
      gives (the owner, 2026-11-16, asked once it was found that the tests program cannot reach an `internal`
      module).
      - The DAW and speech packages (decisions 29 and 30) can keep their own objects, whose ids cross to the audio
        thread, in tables of their own of the same type.
      - It is built and tested on its own, test-first, before the first node.
    - **Its storage is the ring's `Slots`,** in the same file and never exported. std's `SlotMap` cannot serve, since
      it traps when its allocator has no room (KAUD-7).
      - The free rows are chained in the order they were freed, so a freed slot waits longest before its reuse.
    - **Why:**
      - The other way, a `Shared` per node drawn by `try new(allocator:)`, traps at an arena's limit even where the
        node fits (KAUD-8).
      - A bump arena gives nothing back before its reset, and Web Audio's sources are single-use, one per sound. So a
        `Shared` per node would spend a game's arena as it plays, where a table's release costs the allocator nothing.
      - Commands and reports are ordered, so the generation is a check that catches a bug, and it lets a report name
        its node. At 32 bits one slot wraps only after four billion reuses.
35. **Decided on 2026-11-16: a dropped node's release never needs room** (AUD-2's question 2). The owner took the
    recommendation.
    - **The last drop marks its row.** A flush sends the marked rows' releases once the backlog has drained, in the
      order they were marked.
    - **So a release is never refused, and never overtakes a command that names its node:** every such command was
      added before the drop.
    - **The table's capacity bounds the marked rows,** so they need no limit of their own.
    - **What a release means is decision 4's:** the program holds the node no more. The audio side keeps it while it
      can still sound, then reports the slot freed.
    - **Why:**
      - A destructor cannot return an error, and decision 8's error is a call's.
      - A release added to the backlog could find it full.
      - A release sent ahead of the backlog could overtake the node's own commands.
36. **Decided on 2026-11-18: the program's memory is handed over as callbacks** (AUD-2's handle; how decision 6's
    allocator is injected). The owner first asked of the erased option as framed, whose context kept its bookkeeping on
    the global heap: "is option 1 the no hack production grade answer for general purpose?" It was not. The callbacks
    were probed next and taken as recommended.
    - **`AudioMemory` is a user pointer and the allocator's functions,** as miniaudio's `ma_allocation_callbacks`,
      FMOD's memory callbacks and Wwise's memory hooks take a program's memory. It is a plain `type value` that
      implements kama's `Allocator`, so it is the allocator of every package type, and no type names the program's:
      `GainNode` and `OfflineAudioContext` are written as MDN writes them (decision 3).
    - **Every byte the library allocates is drawn through it,** the context's state included. Nothing is boxed, and
      nothing goes to the global heap behind the program's back (decision 6).
    - **The package ships the callbacks for kama's two allocators:**
      - `AudioMemory.global()`, the global heap;
      - `AudioMemory.inArena(arena:)`, an std `Arena`, which outlives every context made from it, as it outlives its
        containers.

      A program with an allocator of its own hands its pointer and three free functions, as it would in C.
    - **Its cost is one indirect call per allocation.** An allocation happens only at a make or a hand-back, on the
      program's side, never on the audio thread (decision 5).
    - **Why:**
      - kama reaches an allocator through a type parameter, so an allocator injected plainly puts its type into every
        type that holds it (`GainNode<BumpAllocator>`). kama 0.9.966, 0.9.978 and 0.9.981 infer it at no make, not
        even the default, so every program would write `GainNode::<GlobalAllocator>.make(…)` (`.scratch/aud2-generic/`).
      - kama cannot yet erase an allocator without a box. A generic function's instance cannot be bound to an `fnptr`
        ("a FunctionPtr binds a free function name or another FunctionPtr"), and a contract handle or a
        `BindableFunctionPtr` boxes on the global heap (`.scratch/aud2-handle/`, `.scratch/aud2-erased/`; KAUD-9).
      - The callbacks need neither. On 0.9.966, 0.9.978 and 0.9.981, an `Arena`'s, the global heap's and a
        program's own allocator each served a slot table and the state's `Shared`, and the program's own had every byte back
        (`.scratch/aud2-callbacks/`).
    - **Later:** once a generic function's instance binds to an `fnptr` (KAUD-9), the package can write the callbacks
      for any allocator (`AudioMemory.of(allocator:)`). That adds to the API and changes nothing in it.
37. **Decided on 2026-11-19: an offline render is a request the program polls, advanced by `update()`** (AUD-29, the
    render; AUD-5 and AUD-9). Web Audio's `startRendering()` is a promise the browser fulfils from its own thread, kama
    has no promises, and the package starts no thread (decision 10), so something had to say who runs the render's
    quanta and when. Offered a render the program steps with a one-call form, one call only, or stepped only, the owner
    asked: "I assume option 1 is the production answer? I know we already had answered similar questions regarding lack
    of promises in kama where we decided the best answer was a poll mechanism per frame?" Told that it was, and how the
    stepped render lines up with `@kama/gpu`'s polling, the owner said: "yes record it and build the first slice".
    - **`startRendering()` answers a request,** as `@kama/gpu`'s `requestAdapter(options:)` does, and starts the render
      without rendering anything. A second start is Web Audio's `InvalidStateError`.
    - **The program's `update()` does the work,** once a frame (decision 10): it flushes, renders whole quanta on the
      calling thread until it has rendered the context's declared frames per update, or the end, and reads the way back
      (decision 9). Unlike a GPU request, which the browser or the driver works on while the program polls, an offline
      render has no one else to run it, so the per-frame call that polls also advances it.
    - **`request.poll()` answers where it is:** pending, with the frames rendered so far, or ready, with the
      `AudioBuffer`. A poll after ready answers ready again.
    - **The frames per update are a declared option of the context** (decision 6), so the stall one update can cause is
      bounded. A golden or a short bounce declares the whole length, and one `update()` renders it all.
    - **Web Audio's `suspend()` and `resume()` keep their names,** in a step of their own: the render stops at the frame
      asked, `poll()` answers suspended, the program makes its calls, and `resume()` carries on, so a change lands at
      that exact frame.
    - **The output buffer is a declared part,** sized by the context's length and channels and drawn at the make with
      the rest (decision 6). The `AudioBuffer` handed over is a counted resource that outlives the context, as Web Audio's
      does.
    - **Why:**
      - It is the one asynchronous pattern the siblings share: what kama cannot await is polled, never a callback into
        kama (`@kama/gpu`'s SPEC; decision 9).
      - The program owns the thread and the pacing (decision 10): a game advances a long bounce a little each frame, and
        a test or a tool renders the whole length in one update.
      - A render in one call would stall a game's frame for the whole length (a 3-minute bounce is about 67,000 quanta),
        and would leave Web Audio's `suspend()` nowhere to run.
      - It gives FEATURES.md's "an open length rendered in chunks" its mechanism.
    - **What it pulls forward:** `update()` (AUD-5) becomes the offline render's driver as well as the way back's reader,
      and the flush and the read become public through it.
38. **Decided on 2026-11-19: a node's output samples live in a block of its own, drawn at the make** (AUD-29, the render;
    decisions 5, 6 and 19). Each quantum every node writes its samples and the nodes after it read them; a node carries
    1 to 32 channels, and its count changes as it plays (a stereo buffer makes everything after it stereo). Every engine
    surveyed allocates on the audio thread for this (RESEARCH.md § 11.1), so none could be copied. Offered a block per
    node, with a silent flag, or a shared pool with pushed sums, both timed (§ 11.2), the owner took the recommendation.
    - **Each node's slot has an output block, drawn with the context at the make** (decision 6): a quantum for each of
      a declared most channels per node, a context option. Its default is 2, or the context's channels when it has more.
      So the render's sample memory is the slots times that many quanta: 1 MiB at 1,024 rows in stereo.
    - **It never runs out while rendering.** A node whose channels would pass the declared most is down-mixed to it by Web
      Audio's speaker rules, and counted, so a program that carries more channels declares more.
    - **A silent flag per block,** as Chromium's per channel: a silent node writes nothing, and a sum skips it, so silence
      costs about what a pool's costs.
    - **Why:**
      - With everything sounding, a block per node was 10 to 28% faster than the pool, the arithmetic being the cost and a
        megabyte of blocks sitting in L2; with the flag, it matched the pool with half the sources silent (93 µs and
        105 µs a quantum at 511 stereo sources natively, 148 and 187 on wasm).
      - It cannot run out at a graph's shape, where a pool would need a reported silence at its limit, and a program
        sizes it from what it declares, not from what it measured.
      - Each node owning its output is what declared render workers need (decision 19): a pool's shared sums would make
        workers contend.
      - The pool's one gain was memory, 32 times less (3 blocks for 511 stereo sources).
39. **Decided on 2026-11-19: the render's first source is Web Audio's `ConstantSourceNode`** (AUD-29, the render). Until
    a source exists, every render is silence. Offered `ConstantSourceNode` first or `AudioBufferSourceNode` directly, the
    owner took the recommendation.
    - **`ConstantSourceNode` makes the render's first samples:** a constant, set at its make (its `offset` option; the
      `AudioParam` comes with parameters), started and stopped on exact frames with `start(when:)` and `stop(when:)`, its
      end reported on the way back, and a released one kept while it plays.
    - **Why:** the buffer player needs every one of those pieces, and this one needs no answer on how a buffer's samples
      count against the sample memory. It pulls the constant source forward from the synth example to the loop.
40. **Decided on 2026-11-20: a parameter's automation events live in one pool per context** (AUD-29, `AudioParam`;
    decisions 5, 6 and 32). Every `AudioParam` call adds an event to its timeline. That includes a `.value` set, since
    Web Audio makes it `setValueAtTime(value, currentTime)` and never replaces an earlier event. The audio side never
    allocates, so the events need memory declared at the make. Offered one pool per context, or a fixed count per
    parameter (decision 32's words), the owner took the recommendation.
    - **`OfflineAudioContextOptions.eventCapacity`, 4,096 by default,** is four for each of the default 1,024 node rows,
      as `connectionCapacity` is. It must be at least one, or `NotSupported`. It counts the events every parameter of
      the context can hold at once, and they are drawn at the make with the rest (decision 6).
    - **Each parameter's timeline is a list in the pool, sorted by frame.** A tie goes after the events already at its
      frame, as in Web Audio. Each side holds one pool (decision 42). A parameter with no events costs nothing.
    - **A full pool is `AudioError::TooManyEvents` at the call,** and nothing changes (decisions 6 and 8).
    - **Why:**
      - None of Chromium, Gecko, WebKit and web-audio-api-rs caps a timeline, and all four allocate or free events on
        the audio thread (RESEARCH.md § 12.2), so there was no layout to copy.
      - A fixed count per parameter sizes every parameter for the busiest lane: 16 events a parameter at 1,024 rows of
        one parameter is 512 KiB, and about 3 MiB once a row holds a panner's six, most of it idle. Meanwhile a DAW's
        lane can hold hundreds of points within its scheduling window.
      - Connections vary per node in the same way, and they are already one pool per context.
    - **Amends decision 32,** whose capacity "declared per parameter" becomes declared per context.
41. **Decided on 2026-11-20: `gain` and `offset` are a-rate from the start** (AUD-29, `AudioParam`; decision 3). Web
    Audio computes both at every sample frame. Computed once a quantum instead, a fade becomes a staircase of 2.7 ms
    steps at 48 kHz, an audible zipper that no browser renders. Offered a-rate now, k-rate until the synth, or both
    rates and `automationRate` now, the owner took the recommendation.
    - **A parameter is computed for each frame of the quantum** from its timeline, and clamped to its nominal range on
      the way out. Until a node can drive a parameter (AUD-34's `connect(param)`), nothing is added to it.
    - **A quantum that the timeline does not change computes one value,** as Chromium's `HasSampleAccurateValues` does,
      and the node applies it as a constant.
    - **`automationRate` and k-rate stay with the synth's row,** as FEATURES.md has them.
    - **Why:** these are Web Audio's defaults for these two parameters (decision 3). The loop's golden is a gain with a
      ramp, so its hash would otherwise change when a-rate came.
42. **Decided on 2026-11-20: the program side keeps its own copy of each timeline, and both sides drop events by one
    rule** (AUD-29, `AudioParam`; decisions 9 and 32). A call is refused when the pool is full, so the program side
    must know how many events the audio side still holds, and events leave as the render passes them. Offered the
    program side's own copy, a report on the way back for each event dropped, or a snapshot of each parameter's count,
    the owner took the recommendation.
    - **The program side keeps each timeline's frames and kinds** in a pool of its own, of the same capacity, as Gecko
      keeps a main-thread copy of each timeline beside its graph thread's.
    - **The one rule: an event is dropped once the event after it has begun,** its frame at or before the next frame to
      render. The last event that has begun stays, since a ramp starts from it and a `setTarget` decays from it. Every
      engine keeps it: Chromium's and WebKit's "always leave at least one event", Gecko's "keep one event prior".
    - **The program side applies the rule with the frames rendered:** an offline render's count now, and later a
      real-time context's playhead (decision 9). It is never ahead of the audio side, so its count is never below what
      the audio side holds; an event still in flight is counted by the program side first. **Sharpened while building**
      (2026-11-20, reported): both sides also apply the rule to a parameter whenever they change it, at the call and as
      the command lands, so at every command the audio side holds no more events than the program side counted when it
      made the call; a cancel on its way makes the program side count fewer only until it lands.
    - **Nothing is added to the way back,** but a curve's end (decision 51).
    - **Why:**
      - Reports would size the way back by events instead of node rows (decision 9), and turn a burst of `.value` sets
        into a burst of reports.
      - A count snapshot would need every command to carry a sequence number, to say which events the count includes.
43. **Decided on 2026-11-20: `setValueCurveAtTime` comes with the buffer's sample memory** (AUD-29, `AudioParam`;
    decision 6). A curve is an array of the program's values, of any length, which Web Audio copies at the call for
    the audio side to read. That is sample memory, the question already waiting for `AudioBuffer`. Offered building it
    with that question or now with a pool of its own, the owner took the recommendation.
    - **The other six methods and `.value` are built first.** The curve comes with the buffer player, together with its
      overlap rule (`NotSupportedError`), its implicit event at its end, and its branch of `cancelAndHoldAtTime`.
    - **The sample-memory question is asked once, for buffers and curves together.**
    - **Why:** it gives one answer for every program sample the audio side reads, and the loop's golden needs only a
      ramp.
44. **Decided on 2026-11-21: a buffer's samples come from the program's memory at its make, and belong to no context**
    (AUD-29, the buffer player; decisions 4 to 6, 36 and 43). The buffer player reads a buffer's samples while it plays,
    so they must sit in memory nothing frees until the audio side is done. Decision 6 named sample memory as a context's
    declared capacity, but Web Audio's `AudioBuffer` belongs to no context, plays in several at once, and is shared,
    not copied, when played. Offered the program's memory with no context, a sample pool per context, or the program's
    memory tied to one context, the owner took the recommendation.
    - **`AudioBuffer.make(options:)`, Web Audio's constructor,** draws its samples through the `AudioMemory` its options
      carry (decision 36), the global heap by default. At the allocator's limit it is `OutOfMemory`, and nothing is made.
    - **It belongs to no context:** it plays in any context, and in several sources at once, as Web Audio's does.
    - **A source shares it, with no copy** (Web Audio's "acquire the content"). The command that hands it to the audio
      side names it by id, and a context declares how many buffers its audio side can hold at once (decision 6). The
      audio side's hold comes back on the way back (decision 9) once its source no longer needs it, and the program side
      frees the samples when the last hold goes, never the audio thread (decision 5).
    - **A curve's values are copied at the call** into a block drawn from its context's memory, given back when its
      event leaves.
    - **Why** (RESEARCH.md § 13):
      - no engine surveyed declares sample memory per context; FMOD and Wwise draw sample data from the program's one
        allocator, counted apart for their statistics, and a load fails at its limit;
      - Web Audio shares a buffer between contexts, an offline bounce and the live context among them;
      - a pool per context needs a sub-allocator the package must build and prove, and can refuse a buffer for
        fragmentation with bytes free.
    - **Amends decision 6,** whose "sample memory" becomes the buffers a context's audio side holds at once, their bytes
      the allocator's, which a program sizes as kyoten's Budget record does.
45. **Decided on 2026-11-21: a write into a buffer a source plays goes to a copy** (AUD-29, the buffer player; Web
    Audio's "acquire the content"). The audio thread reads a buffer's samples in place, so a write in place would race
    it. Offered a copy, a refusal while it plays, or a write in place, the owner took the recommendation.
    - **The playing source keeps the samples it took; the write goes to a copy,** drawn from the buffer's allocator at
      the write, and the buffer's later starts take the copy. With no room the write is `OutOfMemory`, and nothing
      changes.
    - **A buffer no source holds is written in place,** with no copy.
    - **Why:** it is Web Audio's text, later writes never reaching the playing node, and web-audio-api-rs's
      copy-on-write. Chromium lets a write be heard, against the text, which here would be a data race; a refusal would
      break code written for Web Audio that refills a buffer.
46. **Decided on 2026-11-24: `AudioBufferSourceNode` reads between frames linearly; the ladder's other rungs come with
    AUD-30's voices** (AUD-29, the buffer player; decision 24). A buffer player's playhead lands between two frames for
    a sub-sample start, a fractional offset or loop point, a `playbackRate` or `detune` other than 1, or a buffer at
    another rate than the context's, and Web Audio leaves the value there to the implementation. Offered linear now
    with the ladder later, the whole ladder now with linear the default, or the whole ladder now with band-limited the
    default, the owner took the recommendation.
    - **The node reads through the ladder's linear rung,** decision 24's first, kept: a whole frame is returned exactly,
      as Web Audio's text asks, and a quantum whose every position is a whole frame skips the interpolation, as
      Chromium's does.
    - **Cubic and band-limited come with AUD-30's voices,** as AUD-23 schedules, and with them a choice of rung per
      source, named in the package's own words beside Web Audio's attributes. A program that pitches a sound until then
      hears linear's aliasing.
    - **Why** (RESEARCH.md § 14):
      - it is the reader of Chromium, WebKit and web-audio-api-rs, and FMOD's default, so a Web Audio program sounds here
        as it does in the browser most players use;
      - it costs 0.04 ms of a core a second per voice, where band-limited at 32 crossings costs 6 ms unoptimized, and
        reading faster than one input frame per output frame band-limited no longer returns an exact frame at an exact
        position;
      - the loop's example plays at rate 1 on whole frames, where every rung gives the same samples, so the slice
        needs only the reader a sub-sample start needs.
47. **Decided on 2026-11-24: the loop seam's test is seeded noise, compared exactly** (AUD-29, the first golden;
    decisions 14 and 27). A seam bug sounds almost right: the frame at `loopEnd` played once too often, a frame skipped,
    the wrap a frame late, or a reader taking the frame after `loopEnd` where `loopStart`'s comes next. Offered seeded
    noise compared exactly, cosmic-forge's real loop, or a sine judged by its step, the owner took the recommendation.
    - **The fixture is made by the tests program,** each frame from a seeded integer generator, so every frame differs
      from its neighbours and the same bits come out on every leg.
    - **Each output frame equals, bit for bit, the buffer frame it should play times the gain at that frame,** the gain
      read from a second render of the same graph over a buffer of ones, so the comparison needs no copy of the
      parameter's formula in the tests.
    - **The golden is the render's hash, the same on every leg** (decision 27), and when it is made or changed the render
      is checked against a float64 reference within a stated dB.
    - **Why:** noise makes every seam bug change a frame, where a sine's step misses a repeated frame where the sine is
      slow and a musical loop hides it in a tiny step; and a fixture the tests make needs no decoder and no licence.
      cosmic-forge's own loops are its own test, once WAV decoding lands.
48. **Decided on 2026-11-24: a program writes a buffer's samples through Web Audio's calls and a guarded window**
    (AUD-29, the buffer player; decisions 4, 5 and 45). Web Audio's `getChannelData()` hands out a live array, and once
    a source plays the buffer the browser detaches it, so a later write cannot reach what the audio thread reads. kama
    cannot detach a view: a plain writable window stays writable until its block ends, and a probe on the pin showed a
    source taking the buffer inside one and reading what the program wrote after (`.scratch/aud29-window/viewprobe/`),
    which in the package is a data race on the audio thread. Asked first as calls only or an unguarded window, the
    owner asked whether that was a kama gap; it is not, since kama's guard closes a window it can see
    (`guardprobe/`), and offered the calls with a guarded window or the calls only, the owner took the recommendation.
    - **`copyToChannel` and `copyFromChannel`, Web Audio's,** each one call, so each write can copy first when a source
      holds the samples (decision 45).
    - **Web Audio's `getChannelData` for writing is a guarded window:** `borrow b.channelsMut() as w { borrow
      w.viewMut() as v { … } }`, a `View<float32>` over every channel, one after another, a channel a `.slice` of it,
      written with no copy. Its mint returns a guard, a `type view` whose destructor runs once at the window's close
      on every path out (kama's KR-124, as std's `LockGuard`).
      - **Opening it copies the samples first if a source holds them** (decision 45), so the window never writes what
        the audio side reads.
      - **While it is open, starting a source on that buffer, or setting it as a source's buffer, through any copy of
        its handle, is `InvalidState`;** after it closes, both are taken. Web Audio would take the buffer and drop the
        window's later writes unseen, so the refusal is the departure, and it makes that mistake visible.
      - Two nested windows, since kama mints a view with no argument, and only from the type it views.
    - **Why:** every write is either one call or inside a window the buffer can see open and closed, so no write can
      race the audio thread, and a program that fills samples one at a time writes them in place with no copy, as Web
      Audio's `getChannelData()` lets it.
49. **Decided on 2026-11-27: each loop point is read as its own definition reads it** (AUD-29, the buffer player;
    RESEARCH.md § 14.1 and § 14.2). Web Audio defines `loopStart` below 0 as 0 and `loopEnd` of 0 or below as the
    buffer's end, but its normative playback pseudocode takes the loop points only when `loopStart >= 0 && loopEnd > 0`,
    and loops the whole buffer otherwise. So `loop = true` with `loopStart = 1 s` and `loopEnd` left at its default 0
    repeats 0 to 3 s of a 3 s buffer by the pseudocode, and 1 s to 3 s by the definitions. The build had taken the
    pseudocode's condition, pending Chromium's source. Asked first about a negative `loopStart` (Chromium and WebKit
    clamp it to 0, Firefox takes the whole buffer), the owner took the definitions; asked then about `loopEnd` of 0 with
    `loopStart` set (Chromium takes the buffer's end, WebKit and Firefox the whole buffer), the owner took the
    definitions again.
    - **A `loopStart` below 0 loops from 0,** and **a `loopEnd` of 0 or below, or past the buffer's end, loops to the
      buffer's end.** A negative `loopEnd` is the buffer's end too, by its definition, where Chromium clamps it to 0
      and loops the whole buffer.
    - **What is left loops when it is a range, and otherwise the whole buffer:** a `loopStart` at or after `loopEnd`,
      or past the buffer's end, loops it whole, as every reading has it.
    - **Why:** it is the package's rule for the text, the prose where the pseudocode differs; each definition says what
      its attribute means outright, where the pseudocode's condition only guards a range; and it keeps what a program
      that sets one loop point asks for.
50. **Decided on 2026-11-27: a step longer than the loop wraps by whole loops** (AUD-29, the buffer player;
    RESEARCH.md § 14.1 and § 14.2). A short loop pitched far up (a 30-frame single cycle at a `playbackRate` of 100)
    jumps past the whole loop in one frame. The build took one loop length off and then entered at `loopStart` going
    forwards, which neither reference does, and going backwards could leave the playhead below 0 and read before the
    buffer's first sample. Offered Web Audio's whole-loop wrap, Chromium's and WebKit's silence, or their silence only
    while looping, the owner took the recommendation.
    - **The playhead wraps as the playback pseudocode's `while` loops do,** computed with `std::math::fmod`: forwards
      to `loopStart` plus the overshoot past it modulo the loop's length, backwards to `loopEnd` less the overshoot
      below `loopStart` modulo the length, and to `loopStart` itself when the overshoot is a whole number of loops.
    - **It keeps playing, aliased,** where Chromium and WebKit go silent for every quantum whose step passes the loop's
      length. A source that does not loop plays its frame and ends, as built.
    - **Why:** it is the normative text, and decision 1's choice of the spec over "the browser" again: the package's
      engine renders on both legs, so a browser's guard is not a parity it owes. It has no threshold where a pitch bend
      cuts out, and the browsers' rule, applied to a source that does not loop, holds a voice that never ends while its
      rate stays that high.
51. **Decided on 2026-12-02: the audio side reports a curve it has finished with** (AUD-29, `setValueCurveAtTime`;
    decisions 9, 42, 43 and 44). Decision 44 gives a curve's block back "when its event leaves", and the program side's
    copy of a timeline can drop an event before the audio side does: a cancel is dropped at the call while its command
    waits in the backlog or the ring. A block freed then is read by the audio thread after it is freed. Offered a report
    from the audio side, the program side working it out from the ring's read count and the playhead, or keeping every
    curve until its node is freed, the owner took the recommendation.
    - **A curve's values take a place in the context's table of buffers** (decision 44): a block drawn from the
      context's memory at the call, sent by the `Install` the sources' buffers use and forgotten by the same `Forget`.
      It counts in `bufferCapacity`, and a full table is `TooManyBuffers`.
    - **When a curve's event leaves the audio side, it puts one report on the way back,** however it leaves: the rule's
      drop, a cancel, a hold, its node's freeing, or a command refused. `update()` reads it and lets the block go.
    - **The way back grows by `bufferCapacity`,** one report a place: an id is not reused until its report is read.
    - **Why:** it is the same path natively, on the shared route and on the page route, where no read count is shared,
      and the block's end is told by the one side that knows it. Working it out rests a use after free on two counters
      from two channels, and keeping a curve until its node goes grows without end on a bus that fades every bar.
    - **Amends decision 42,** whose "nothing is added to the way back" keeps that one exception. Every other event's drop
      is still counted without a report.
52. **Decided on 2026-12-03: `disconnect()` keeps its name, and the form naming a destination is
    `disconnectFrom(destination:)`** (AUD-1, the rest of its commands; decision 3, and `connect()`'s settling of
    2026-11-18). Web Audio's `disconnect()` cuts every connection out of a node, and `disconnect(destinationNode)` only
    the one to that node. kama has no overloading, so one of the two needs another name. Offered `disconnect()` with
    `disconnectFrom(destination:)`, or `disconnectAll()` with `disconnect(destination:)`, which mirrors
    `connect(destination:)`, the owner took the recommendation.
    - **The two forms come now,** since every node so far has one output and one input, and nothing connects to an
      `AudioParam`. The forms naming an output, an input or a parameter each come with the first node or connection
      that needs them, as `connect`'s do, on the same stem (`disconnectFrom…`, `disconnectOutput…`).
    - **Why:** decision 3 keeps Web Audio's names, and `node.disconnect()` is the form programs write most, for tearing a
      node down, so it ports letter for letter. The form that names a destination reads as what it does: a gain
      disconnected from the destination.
53. **Decided on 2026-12-03: the real-time context is handed its device** (AUD-29, the real-time context; decisions 11,
    15, 16 and 17, and kyoten's rule that dependencies are injected). The context's own logic must be tested without
    hardware: the FIFO when a device's period is not a multiple of the block, the underrun count, output timestamps and
    the context's states. Offered the device handed in, or chosen inside with a tests-only seam to swap it, the owner
    took the recommendation.
    - **`AudioContext.make(options:, device:)` takes any implementation of the package's `AudioDevice` contract:**
      miniaudio's natively, the Wasm Audio Worklet's on the web, and a manual device whose callback a test drives at any
      period.
    - **The contract is decision 17's device seam.** A console's package implements it, in kama or over miniaudio's
      custom-backend vtable, and kama-native backends later replace miniaudio as another implementation, with no change
      to a program.
    - **Samples are still tested offline** (decision 17); the manual device tests what only a real-time context does.
    - **Why:** kyoten's rule (AGENTS.kyoten.md § Rules, the owner, 2026-11-08) that code takes what it depends on as a
      parameter, so a test hands a fake: kyoten's own tests then hand its audio module a fake device, as they hand `run`
      a headless window. It costs one argument more than Web Audio's `new AudioContext()`.
54. **Decided on 2026-12-03: natively, the package converts between the context's rate and the device's with its own
    band-limited rung** (AUD-29, the real-time context; decisions 3, 15, 17 and 24). A device often runs at another
    rate than the context: a 44.1 kHz DAC under a 48 kHz program, or a Bluetooth headset dropping to 24 kHz when its
    microphone opens. A context's rate is fixed for its life, Web Audio's rule, and on the web the browser converts
    (Chromium's sinc resampler, Firefox's speex). Offered the package's band-limited rung, miniaudio's converter as a
    stopgap, or the device's rate only, the owner took the recommendation.
    - **The context runs at the device's rate unless the program asks for one** (`sampleRate` in its options, Web
      Audio's).
    - **When the rates differ, asked or because the device changed mid-run, decision 24's band-limited rung converts**
      after the engine and before the device, at a fixed ratio, in kama: the same on every native leg. That rung is
      brought forward from AUD-23 into AUD-29.
    - **On the web the browser converts,** as Web Audio's `sampleRate` option asks it to.
    - **Why:** it is the browsers' quality with no new dependency. At 32 zero crossings the rung measured 108 dB of
      SINAD and cost 6.0 ms of one core per second for one channel natively, so about 1.2% of a core for stereo, under
      load (RESEARCH.md § 9.4). miniaudio's converter is linear interpolation with a low-pass filter, which images and
      dulls the top octave, and the device's rate alone would make a native program refuse a rate the same program
      plays on the web.
55. **Decided on 2026-12-03: decision 9's snapshot crosses by a triple buffer** (AUD-29, the real-time context's audio
    side; decisions 5, 9 and 10). The audio side rewrites the snapshot every quantum (the playhead and its timestamp,
    each parameter's value, later the meters: 8 KiB at the default rows), and the program reads it in `update()`. A read
    that met a rewrite halfway would mix two quanta, and the audio thread must never wait to prevent it. Measured
    natively and on wasm (RESEARCH.md § 16) and offered a triple buffer, a sequence count, or a double buffer shown to
    tear, the owner took the recommendation.
    - **Three copies of the snapshot and one atomic index.** The audio side writes its own copy with plain stores at the
      end of a quantum and swaps it into the middle, marked fresh, with one acq_rel swap, keeping the copy it gets back.
      `update()`, when the middle is fresh, swaps its own copy for it, and every read on the program side until the next
      `update()` is of that copy, in place: `parameterValue`, `currentTime` and, later, the meters.
    - **The copies are drawn at the make from the program's memory** (decision 36), sized from the declared capacities,
      as every other part is.
    - **Why:** it is the only crossing measured that never tore and never waited on either side. Its plain stores
      vectorize and its read copies nothing: at 8 KiB, 117 ns a publish and 8 ns a take natively (255 and 29 on wasm),
      against a sequence count's 278 and 171, whose every element must be its own atomic access since kama has no
      fence, and whose reader starved for 14.8 ms under a writer publishing back to back. It costs one snapshot more
      memory, 8 KiB at the default. A program's reads between two updates see one quantum, as Web Audio's control
      thread sees its attributes stable within a task.
56. **Decided on 2026-12-04: the real-time context holds its device boxed, one `AudioContext` type** (AUD-29, the
    real-time context; decisions 11, 36 and 53). The context calls its device's `open`, `start`, `stop` and `close`.
    Offered (A) a context generic over its device, `AudioContext<D: AudioDevice>`, the device a field of type `D` and
    its calls direct, so that kyoten's audio module would be generic over the device as its `play<W, P: Platform, S>`
    is over the platform; or (B) one `AudioContext` holding the device in an `Owned` box over the contract, drawn from
    the program's memory, as decision 11 holds a program's processor, the owner took (B), the recommendation:
    "(B) Boxed (Recommended)".
    - **One `AudioContext` type serves every device:** miniaudio's natively, the Wasm Audio Worklet's on the web, a
      console's, and a test's `ManualDevice`. The device is chosen where the context is made, as Web Audio has one
      `AudioContext` type. kyoten's audio module holds that one type.
    - **The box is in the program's memory** (decision 36). Building it showed that kama has no generic ctor and boxes a
      value into a contract's handle only from the global heap (KAMA_GAPS.md KAUD-15), so `boxDevice(memory:,
      device:)` boxes any implementation in one step before `AudioContext.make(options:, device:)` (settled above).
    - **Why:** the device calls the render through a function pointer either way, so the render costs the same; only
      `start`, `stop` and `close` go through the contract's table, a few times in a program's life. A type parameter
      would reach every holder of a context, kyoten's world among them, for no gain.
57. **Decided on 2026-12-04: a real-time context's `suspend()` and `resume()` answer at the call, and its state is
    polled** (AUD-29, the real-time context; decisions 9, 10 and 16). On the web, stopping and starting sound is not
    immediate: the browser's `suspend()` and `resume()` return a promise that settles later, and `resume()` can wait for
    a user gesture; natively, miniaudio's `ma_device_stop` and `ma_device_start` finish before they return. kama has no
    promise, and the engine never calls back into the program. Offered (A) the calls answered at once and the context's
    state polled at `update()`, or (B) a request per call, polled to pending, done or refused, as `startRendering()`'s
    `RenderRequest` is (decision 37), the owner took (A), the recommendation: "(A) State polled (Recommended)".
    - **`suspend()` and `resume()` answer `Result<Unit, AudioError>` at once,** refusing only what is known then: every
      call after `close()` is `InvalidState`, and a device's own refusal is its name.
    - **`state()` is `Running`, `Suspended` or `Closed`, as the device last reported it at an `update()`,** Web Audio's
      `state` attribute. The one state shows every change, asked for or not: a browser interrupting the page's audio, or
      a device lost, which Web Audio reports through `state` and `statechange`.
    - **Why:** a change nobody asked for needs a polled state anyway, so a request per call would be a second way to
      learn the same thing; and the program already polls once a frame (decision 10).
58. **Decided on 2026-12-04: a real-time context's output timestamp and latencies are Web Audio's** (AUD-29, the
    real-time context; decisions 3, 9 and 15). A game schedules a sound against its own frames, such as a footstep when
    the foot lands at frame time T. But a frame is heard 9 to 20 ms after it is rendered: 8.7 ms on CoreAudio at 128
    frames, and 17 ms in Chrome at `interactive`. The audio clock also drifts from the program's, by −6.1 ppm in Chrome
    over 20 s. So a sound scheduled at the context's "now" lands late, and later still as the clocks part, unless the
    context says which of its frames is heard at which moment on the program's clock. The owner was offered two forms:
    (A) Web Audio's, `getOutputTimestamp()`'s `contextTime` in seconds and `performanceTime` in milliseconds, with
    `outputLatency` and `baseLatency`; or (B) integers, the context's frame heard and the `std::time` instant it is
    heard at. The owner took (A), the recommendation: "Web Audio's form (Recommended)".
    - **`getOutputTimestamp()` answers an `AudioTimestamp`** with two fields:
      - `contextTime`: the frame being heard, on the context's own clock, in `currentTime`'s seconds;
      - `performanceTime`: when that frame is heard, in milliseconds on kama's monotonic clock (`std::time`'s
        `monotonicNow`). That clock is `performance.now()` on the web and the OS's monotonic clock natively, and it is
        the clock kyoten's `Platform.now()` reads.

      Both are 0 until a frame of the context has been heard, Web Audio's rule.
    - **`outputLatency()` and `baseLatency()` answer seconds:**
      - `outputLatency()` is the device's latency, from a callback to its first frame heard;
      - `baseLatency()` is the latency the context adds between a render and the device.
    - **Why:**
      - These are decision 3's names and units.
      - On the web, the browser's own answer passes straight through. It was measured to a 1.4 µs residual in Chrome
        and 1.4 ms in Firefox (RESEARCH.md § 7.2).
      - A float64 count of milliseconds spaces its values under a nanosecond apart until the clock reads 2^33 ms,
        99 days, so it carries the monotonic clock's nanoseconds.
59. **Decided on 2026-12-04: a device's timestamp and underruns are polled from it at `update()`** (AUD-29, the
    real-time context; decisions 9, 15, 17, 53 and 57). Only the device knows when a frame is heard, and it learns that
    on different threads:
    - natively, CoreAudio hands each render callback an `AudioTimeStamp` whose `mHostTime` is when its first frame
      plays, but miniaudio 0.11.25 discards it (`(void)pTimeStamp` in `ma_on_output__coreaudio`);
    - on the web, the AudioWorklet's scope has no clock at all (it has no `performance.now()`, as P4 found). Only the
      page's `AudioContext.getOutputTimestamp()` and Chrome's `playbackStats` know.

    The owner was offered two paths: (A) the device's timestamp and underrun counts polled from it at `update()`, as
    its state is; or (B) both handed to the render callback and carried in the snapshot. The owner took (A), the
    recommendation: "Polled from the device (Recommended)".
    - **`AudioDevice` answers two calls:**
      - `timestamp()`: a frame of its own heard at a moment on kama's monotonic clock, in nanoseconds, with its output
        latency;
      - `underruns()`: the events and frames it missed, or unknown where it cannot count them (Firefox has no
        `playbackStats`).

      The context reads both at each `update()`, after `state()`.
    - **Each device answers from where it learns:**
      - the web's device reads the page's `getOutputTimestamp()` and `playbackStats`;
      - a native device records each callback's pair behind a latest-value crossing of its own;
      - a test's `ManualDevice` is told.
    - **The context maps the device's frame to its own** from what its audio side says it served, carried in the
      snapshot: the device frame its first frame went out at, and the two rates. The converter's positions are exact
      (`RateConverter`), so the map is linear and never drifts.
    - **Why:**
      - It is one path on every leg. Handed to the callback, the web's device would answer unknown, since its worklet
        has no clock, and would poll anyway: two ways to learn one thing.
      - It is decision 57's shape, so the program learns the device's time where it learns its state.
60. **Decided on 2026-12-04: a native device learns its timestamp and underruns from the OS's own output clock**
    (AUD-29, `MiniaudioDevice`; decisions 17, 58 and 59). A game lands a footstep on the frame it schedules it for only
    if the device says when its frames are heard. miniaudio says nothing: it discards CoreAudio's `AudioTimeStamp`
    (`(void)pTimeStamp`), and it counts no underruns. The owner was offered two sources, measured on this Mac
    (RESEARCH.md § 17):
    - **(A) the callback's entry:** kama's clock read as miniaudio's callback starts, plus the latency the OS reports at
      the open, on every backend;
    - **(B) the OS's own output clock,** through a small seam per OS, with (A) only where a backend has none.

    The owner asked "Is option B what other engines do?", and was told what their sources show (RESEARCH.md § 17, *What
    the peers do*):
    - on macOS, Chromium, cubeb, PortAudio and cpal read `mHostTime` plus the device's and the stream's latency;
    - on Windows, Chromium and cpal read `IAudioClock::GetPosition` with its QPC time;
    - Firefox's page and Godot use (A);
    - Unity, FMOD, miniaudio and Bevy give a count of samples only.

    The owner took (B), the recommendation: "(B) OS clock (Recommended)".
    - **On CoreAudio, a render notify on miniaudio's `AudioUnit` reads the `AudioTimeStamp`.** It is
      `AudioUnitAddRenderNotify` on `ma_device.coreaudio.audioUnitPlayback`, with no change to miniaudio. A frame is
      heard at `mHostTime` plus the device's and the stream's latency, read at the open. `mHostTime` is
      `mach_absolute_time`, the clock kama's monotonic clock reads on Apple, so it converts by the timebase alone.
    - **Its underruns are the OS's count:**
      - the sample time's jumps past the frames rendered are the frames missed;
      - `kAudioDeviceProcessorOverload`'s listener counts the events.

      So `playbackStats()` is known natively on the Mac.
    - **Every other backend answers (A) until its own seam is built and measured on its machine:**
      - WASAPI's `IAudioClock::GetPosition`, through `GetService` on miniaudio's `pAudioClientPlayback`, on the Windows
        box;
      - PulseAudio's `pa_stream_get_timing_info` or ALSA's `snd_pcm_status`, on Linux.

      Under (A), its underruns are unknown, as Firefox's are.
    - **The latency is read once, at the open,** as Chromium reads it. Reading it again on a reroute comes with decision
      17's device-change seams.
    - **Why:** it is the production answer.
      - Measured here, the OS's clock was 0.3 to 0.9 µs off its line at the median and 1.2 to 2.8 µs at the worst. The
        callback's entry was 3.0 to 3.9 µs and 195 to 541 µs.
      - It counts an underrun's frames. After each stall, the callback's entry falls behind the speaker by the frames
        missed, a step that smoothing cannot tell from jitter.
      - It is how Chrome's page measured 1.4 µs where Firefox's measured 1.4 ms (§ 7.2).
61. **Decided on 2026-12-04: the gate opens the machine's real output, silently** (AUD-29, `MiniaudioDevice`; decision
    17's tests). miniaudio's null device plays to nothing on a timer, so a gate that ran it alone would never reach a
    CoreAudio call. A break in the frameworks' linking, the render notify, the latency reads or the overload listener
    would pass it. The owner was offered a short silent leg on the default output, or the null device alone with § 17's
    probe run by hand at each bump, and took the recommendation: "Short silent leg (Recommended)".
    - **The gate runs the real-output cases natively, debug and release.** They write zeros to the default output for
      about a second, so nothing is heard, and an output takes no focus.
    - **A guard fails the run if the leg is skipped where an output exists.** A machine with none, such as CI, skips
      the leg and says so.
    - **Samples are still tested offline** (decision 17), and the null device stays the seam's smoke test on every
      machine.
    - **Revised on 2026-12-09, at the owner's word: CI's Linux runner is given a virtual output, and runs the leg.**
      The first CI runs found Linux's runner listing an output that did not open ("the default output's open answered
      NotSupported"): with no sound server, miniaudio's PulseAudio backend does not start, and its ALSA backend lists a
      PCM there is no card behind, so the guard held the leg to run and it failed. The owner was asked whether CI's
      Linux runner gets a virtual output, a skip by a named switch, or a skip whenever the default output does not open,
      and took the recommendation: "Virtual output (Recommended)". A skip on a failed open was rejected, since a real
      break on a machine with an output would then read as a skip, which is what the guard is for.
      - **CI's Linux job starts PipeWire with a null sink as its default output** before the gate, so miniaudio's
        PulseAudio backend lists and opens it through `pipewire-pulse`, and every push runs Linux's open and timestamps.
        PulseAudio's own null sink was tried first (`748e0e4`) and set aside, measured in a podman container on the Mac
        (decision 78): it keeps its sink at 2 s of latency whatever a stream asks (726 µs asked, 1.99 s kept) and
        renders in blocks that long, so the stream ran 14 callbacks of 544 frames in 2 s, never playing. PipeWire's
        played 144,512 frames in 3 s, steadily, as Ubuntu's desktops run.
      - **On Linux the guard also asks the sound server** (`pactl list short sinks`), as it asks `system_profiler` on
        macOS: where it reports a sink, the leg must run.
      - **What it costs:** an install and a daemon in CI's Linux job, and a null sink's clock is a timer, not a card's,
        so its timing is measured there before any bound is set for it.

62. **Decided on 2026-12-05: AUD-30 is built in two parts, the fps's sounds first** (decision 28's order; asked at the
    session's start, once the owner saw how many sessions stood between kyoten's fps example and its sound). The owner:
    "Assuming nothing is dropped and we are only changing priority order that is probably fine with me... I do NOT want
    to sacrifice quality or features. I'm just excited to get the FPS example as soon as I can." Then: "if there is a
    good reason for the current audio order I'm fine keeping it." No reason was found, so the split stands.
    - **The first part is what an fps's sounds need:** sounds and their variations, voices with limits and stealing,
      buses, and an emitter and a listener with equal-power panning and distance attenuation, on AUD-29's WAV and
      buffer player. Its check is `examples/sfx` in a first form: one-shots with variations, voices limited and stolen
      on buses, placed around a listener. kyoten's audio module (KYR-15) binds it for the fps (KYR-65).
    - **The second part is the rest of the slice, unchanged:**
      - HRTF (AUD-15 to AUD-18);
      - the reverbs (AUD-28);
      - streams (AUD-25, AUD-27);
      - Vorbis and Opus (AUD-21);
      - the ladder's other rungs (AUD-23, AUD-24);
      - Doppler, cones, occlusion, sends, ducking, game parameters and the rest of AUD-30's list.

      AUD-30's Done stays `examples/sfx` with 64 voices placed and a bed streamed.
    - **Nothing is dropped:** every row keeps its rungs, its test and its budget. Decisions 20 to 26 already shape the
      first part's API, so each later rung joins as an option on the same sound, voice or emitter. What kyoten binds
      grows rather than changes.
    - **Why:**
      - decision 28's order is by example, and the first part has one;
      - nothing in the second part changes what the first builds;
      - kyoten's binding comes sooner, with its question 3 (which phase calls `update()`) and whatever the join finds.

      Which part each feature falls in, row by row, is settled with AUD-30's layout.

63. **Decided on 2026-12-05: on the web, the page publishes what only it can read, and the device reads it without
    waiting** (AUD-29, the web's device; decisions 15, 55, 57 and 59; RESEARCH.md § 18).
    - **The problem.** Only the page's thread can read the context's state, its output timestamp, its latencies and
      its `playbackStats`, since an `AudioContext` lives only there (#2423, open). The worklet has no clock of kama's:
      there is no `performance.now()` in either pinned browser, and Firefox 163's comes without a `timeOrigin` (#2715).
      A program's `main` may run in a worker, as kyoten's does. So the context's `update()` needs them from another
      thread at every frame.
    - **The owner** asked "Is option 1 the production no hack answer? what do others do?". Told what the peers do
      (§ 18.1), the owner took it: "Page publishes (Recommended)".
    - **The answer:**
      - **where `main` runs on the page,** the device reads them directly at `update()`: 0 to 20 µs measured;
      - **where it runs in a worker,** the package's page JS reads them once each animation frame, and once a second
        while the page is hidden. It publishes them into the program's memory through an `audio::rt::TripleBuffer`
        (decision 55), and `update()` takes the latest without waiting;
      - **`open`, `start`, `stop` and `close` go to the page's thread through emscripten's synchronous proxy,** as the
        peers' setup and control calls do. They are rare, and a program waits for them anyway;
      - **a published pair a frame old is still exact:** it says when a past frame was heard. `performanceTime` is put
        on kama's clock with the page's `emscripten_get_now()` at the read, which is one clock on the page and in its
        workers (§ 18);
      - **the device's audio-thread code never reads kama's clock:** it is `Date.now` there in the pinned browsers,
        and NaN in Firefox 163's pthreads build.
    - **Why:**
      - **measured:** a read through the proxy took 60 to 80 µs at the median and up to 1.8 ms on an idle page, and it
        waits for as long as a long task holds a busy page;
      - **the peers:** Godot's web build and cpal publish from the page's thread into shared memory on a timer. Neither
        they nor SDL 3 nor emscripten's OpenAL reads timing through a proxy every frame; they proxy only setup and
        control. Construct's message bridge is the one its author calls bug-prone.
64. **Decided on 2026-12-05: the gate's browser leg runs only the web device's cases** (AUD-29, the web's device;
    decisions 17 and 61's shape; RESEARCH.md § 18 and § 18.1). The owner asked "what do others do?". Told (§ 18.1), the
    owner took it: "Device cases only (Recommended)".
    - **The leg:** `kama run tests/kama.json --target WASM --headless -- web-device`, in each browser
      `tools/browsers.mjs` names, debug and release. The cases are asynchronous, on std::app's loop, since a browser
      starts the worklet, as it starts a Wasm Worker, only once the page's thread is idle.
    - **A guard fails the leg** if a case is skipped, or the leg does not say it ran, as the real-output leg's guard does.
    - **Every other case stays native and under node.** A flake is reproduced and fixed, never retried: emscripten turned
      its headless-Firefox audio tests off as flaky (#24205), but the four Firefox runs here were clean.
    - **Why:**
      - **measured:** `kama run` ran a Wasm Audio Worklet program in both pinned browsers, isolated, with no gesture,
        and returned its status. The whole tests program hung on a page, its harness spinning on the page's thread for
        a Wasm Worker;
      - **the peers:** emscripten tests its worklet in small programs whose page never blocks, and its Wasm Workers
        under node. WPT runs most webaudio tests offline. Only Tone.js, a JS library with no other runtime, runs
        everything in a browser, and none moves its suite into a worker to get it onto a page.

65. **Decided on 2026-12-05: a callback the OS gives no moment for is placed by its frames, from the earliest entry**
    (AUD-29, `MiniaudioDevice`; decisions 59 and 60; RESEARCH.md § 17.1).
    - **The problem.** The Windows box found this package's real-output case failing about one run in three at
      kyoten's pin, 0.9.1068: frames heard about a WASAPI period (10 ms) off their rate. Its readying handed the cause
      to the Mac, "with a case that reproduces it before any fix, and never by loosening its bound".
    - **The cause.** Off CoreAudio, decision 60's stopgap placed a callback at its entry plus the open's buffer. But
      miniaudio's read/write loop (WASAPI, ALSA, PulseAudio, its null device) writes while the OS's buffer has room and
      waits once it is full. So its callbacks come in bursts, each entered up to a period early against its frames.
      The Mac reproduced it on the null device, which runs the same loop: a sawtooth about 12 ms wide, and 6 of 20
      trials past the ±1 ms bound.
    - **The owner** was offered three answers:
      - smoothing the fold now, with AUD-40 later;
      - AUD-40 now on Windows;
      - both, AUD-40 sooner.

      The owner took "Smooth now, AUD-40 later (Recommended)".
    - **The rule:**
      - each callback's phase is its entry less its first frame's place on the frame grid;
      - the earliest phase over the last quarter of a second (four blocks of 62.5 ms) places every callback: heard at
        its place, plus that phase, plus the open's latency, which is also the latency reported;
      - the burst's last callback, entered with the buffer full, is the earliest, so the open's buffer is assumed for
        that one callback only;
      - a run that ran dry, or a device drifting from kama's clock, is followed within the window;
      - a device's start (`OutputClock.restart()`, which `MiniaudioDevice` calls when it starts a stopped device) and
        a stamped callback begin a new run.
    - **Why:**
      - **measured:** the same 20 null-device trials were −15 to +366 µs from their rate, against −1.8 to +2.3 ms
        before;
      - **a delay-locked loop, as JACK's,** follows the sawtooth's mean, which moves with the load. The earliest phase
        follows the moment the buffer is full, which the scheduler can only delay;
      - **a gap rule was tried first and dropped:** restarting the run when a callback came later than the reported
        buffer allowed. The null device reports 8 ms but waits 10 to 13 ms, so it restarted at every burst.
    - **What replaces it:** AUD-40, the OS's own output clock on Windows (`IAudioClock::GetPosition` with its QPC time)
      and Linux, in its scheduled place. The rule stays for a backend with no clock: the null device, and a console's
      package without one.
66. **Decided on 2026-12-06: on the web, a close stops the render at once, and the worklet's stack goes back once the
    page's close has resolved** (AUD-29 step 2.1, `WebAudioDevice`; decisions 36, 53 and 56).
    - **The problem.** On the web, a close cannot wait for the audio thread. `AudioContext.close()` resolves later, and
      until then the browser may call the worklet again. Each call, emscripten's processor (`audio_worklet.js`) first
      writes that quantum's output frames and their structs onto the worklet thread's stack (`stackAlloc`), which the
      device draws from the program's memory. Then it calls the device's callback, which renders through the `Feed` the
      `AudioContext` owns. Freeing either while a call can still come would let that call write into, or read,
      someone else's memory. Natively, `ma_device_uninit` blocks until its thread stops, so the question never arose.
    - **The peers:**
      - miniaudio 0.11.26 keeps its 128 KiB worklet stack forever: "Web Audio teardown does not wait for all stack
        users to stop. Retain this allocation after handing it to Emscripten";
      - cpal hands the user's callback to the worklet and never frees it, with no guard; its drop calls `close()`
        without awaiting it, and never disconnects the node;
      - emscripten's own `emscripten_destroy_audio_context` only suspends.
    - **The owner** was offered three answers, each with the same guard: the stack back once closed, the stack kept, or
      stacks from a pool in the C seam's static memory. The owner took "Guard, back once closed (Recommended)".
    - **The rule:**
      - **`close()` raises a flag the worklet's callback reads, and waits for a callback already running,** at most one
        render, spinning on the calling thread;
      - **a later call writes silence and never calls the render,** so the `Feed`, the audio side and everything else
        the callback names may go as soon as `close()` returns, as natively;
      - **the stack and the flag live in one block of the program's memory,** given back at the device's drop once the
        page's close has resolved (`state()` is `Closed`), as a Web Audio program awaits `close()`;
      - **a device dropped before that keeps its block**, so no late call can ever write into memory given back;
      - **in a build with pthreads it keeps its block always** (decision 69, 2026-12-06), since emscripten links the
        worklet's thread record from it into the program's thread list for good.
    - **Why:** it is the only answer that gives the memory back and never lets a late call touch it. The guard costs
      one atomic load a quantum. The block kept by a hasty drop is what miniaudio keeps always.
67. **Decided on 2026-12-06: `latencyHint` is a member of `AudioContextOptions`, as in Web Audio** (AUD-29 step 2.1;
    decision 15; RESEARCH.md § 7.2).
    - **The problem.** A web `AudioContext` takes a `latencyHint` (`"interactive"`, `"balanced"`, `"playback"`, or
      seconds). In Chrome it moves output latency from about 17 to 33 ms, and Firefox ignores it. Nothing in the
      package carried it: `AudioContextOptions` had no such field, and the `DeviceRequest` a context hands its device
      carries only a rate, channels and a period.
    - **The owner** was offered two answers: Web Audio's name in Web Audio's place, or a field of the web device's own
      options. The owner took "On AudioContextOptions (Recommended)".
    - **The rule:**
      - `AudioContextOptions.latencyHint`, `"interactive"` by default, carried to the device in `DeviceRequest`;
      - the web device hands it to the page's `AudioContext`;
      - `MiniaudioDevice` keeps the period it asks for, as Firefox ignores the hint; a native mapping (miniaudio's
        conservative profile for `"playback"`, say) is a later row, measured when built.
    - **Why:** one setting reaches every platform, under the name and in the place a Web Audio program already uses.
68. **Decided on 2026-12-06: the worklet's stack is sized at the open** (AUD-29 step 2.1; decisions 36 and 66;
    RESEARCH.md § 18.2).
    - **The problem.** Each quantum, the worklet thread's stack holds two things:
      - emscripten's copy of the output frames: channels × quantum × 4 bytes, 1 KiB for stereo at 128 frames and 64 KiB
        for 32 channels at 512;
      - the engine's render, measured on wasm at about 3.3 KB debug and 0.5 KB release for the first slice's graph, the
        converter included (`.scratch/aud29-stack/`).

      A program's own processors (decision 11) will add theirs. emscripten gives any thread 64 KiB by default, and
      miniaudio gives its worklet 128 KiB.
    - **The owner** was offered three answers: sized at the open, one fixed 128 KiB, or one fixed 64 KiB. The owner
      took "Sized at open (Recommended)".
    - **The rule:**
      - the open sizes it once the context's quantum is known: channels × quantum × 4 for emscripten's frames and
        their structs;
      - plus a reserve for the render, a field of the web device's options, 64 KiB by default, about 20 times today's
        debug depth.
    - **Why:** the frames' share grows with channels and the quantum, so a fixed size is either wasted on stereo or
      short at 32 channels; the render's share is the program's to raise when its own DSP needs more.
    - **Measured again on 2026-12-06, at step 2.2** (RESEARCH.md § 18.3): emscripten also keeps the worker's TLS at the
      stack's low end, and in a build with pthreads the worklet thread's record and its TSD slots (656 bytes on emsdk
      7.0.0), and the seam's own callback takes a frame. So the render had 48 to 800 bytes less than its reserve. The
      open now sizes for them too, and a case holds the stack left below the first callback to the whole reserve.
69. **Decided on 2026-12-06: in a build with pthreads, the worklet's stack is the program's for good** (AUD-29 step 2.2,
    `main` in a worker; amends decision 66; RESEARCH.md § 18.3).
    - **The problem.** In a build with pthreads, as a program whose `main` runs in a worker is, emscripten's worklet
      start (`_emscripten_init_pthread`) puts a thread record of about 700 bytes at the low end of the stack the device
      hands it, inside the device's block, and links it into the program's thread list. Nothing unlinks it: musl does
      so only when a thread exits or its create fails, and a worklet does neither, the context's close included. So a
      block given back once the page's close resolved (decision 66) is still in the list, and the next worklet's start
      writes a list pointer into whatever reused it. A test saw 4 bytes written into a block given back, in both
      browsers, and an `AudioContext` field over it was overwritten with an address. Reusing a kept block for the next
      context links its record in twice, which loops the list.
    - **The peers:** emscripten's own Wasm Audio Worklet tests and examples start the worklet on a static array, which
      lives as long as the program; miniaudio keeps its 128 KiB stack forever on every build; cpal never frees its
      worklet callback.
    - **The owner** asked "is option 1 the production answer?". Told that, with emscripten as it is, nobody frees the
      stack and in a pthreads build it cannot be freed without splicing the record out through emscripten's private
      internals, the owner took "Keep + report (Recommended)".
    - **The rule:**
      - **in a build with pthreads, a device whose worklet's start was asked for keeps its block for the program's
        life:** its drop never gives it back. It costs one block per context the program opens, about 66 KiB at the
        defaults; a game opens one, and Web Audio's `setSinkId` moves the output with no new context;
      - **a build without pthreads gives it back as decision 66 says;**
      - **a feature request goes to emscripten** (a way to retire a worklet's thread record once its context is
        closed, or a note that in a `-pthread` build its stack must outlive the program), filed by the owner from a draft
        kept outside the repository (RESEARCH.md § 18.3). Once emscripten gives that way, the device gives the block back
        there too.
    - **Why:** it is what emscripten's own model assumes, and the only answer that relies on nothing private. Splicing
      the record out would hold only until an emscripten upgrade moved its fields.

70. **Decided on 2026-12-07: the unlock resumes only a device the program has started** (AUD-29 step 2.3, AUD-10;
    decisions 16 and 57; RESEARCH.md § 7.2).
    - **The problem.** A browser keeps a page's sound suspended until the user's first click, key or touch. Measured in
      Chrome for Testing 157 and Firefox 160 under `kama run` with the rule put back and a trusted click, a `resume()`
      the device asked for before that click stays pending after it. Only a `resume()` called inside the click's own
      handler starts the sound, and once one has, a later `resume()` runs too (sticky activation). So the page JS
      adds a one-shot listener to the document (`pointerdown`, `keydown`, `touchend`) that calls `resume()` inside the
      handler. Such a `resume()` runs any context, whether the program started its device or not.
    - **The owner** took "Only started ones (Rec.)".
    - **The rule:**
      - **the listener resumes only the devices the program has started.** `start()` records the wish in the device's
        control block, and `stop()` clears it; the listener reads it at the gesture;
      - **a device opened and not started stays `Stopped` and silent through the click,** and calls nothing back, as
        the device promises before any gesture;
      - **`state()` shows `Running` once the gesture lands,** polled as decision 57 says.
    - **Why:** it is Web Audio's meaning: the gesture only lets a start the page asked for happen. Resuming every open
      device would start calling the render of one the program never started.
    - **The worker placement's gesture cases wait for KAUD-16** (the owner, the same day: "Page now, worker later"):
      kama's runner makes no trusted input for `main` in a worker. The unlock is the same in both placements, since its
      listener is on the page either way.
71. **Decided on 2026-12-08: one `AudioContext`, its link to its audio side either in place or by message** (AUD-29
    step 2.4, AUD-7; decisions 7, 12, 53 and 56; RESEARCH.md § 18.4 and § 18.5).
    - **The problem.** A browser gives a page shared memory only when its server sends COOP and COEP. Without them, as
      on cosmic-forge's page and every single-threaded web build (friendly-fire-department's today), the audio thread
      cannot see the program's memory, where the audio side lives (`ContextState`, reached by the device through one
      pointer). So the engine runs as its own instance in the worklet, and the program's calls, the way back and a
      buffer's samples must cross the node's `MessagePort`.
    - **The owner,** asked in plain terms after "I don't really understand the problem or solution", and told the
      peers read at their source: "It sounds like your recommendations are the best bet" (decisions 71 to 74), having
      checked the shape first: a program ships the shared build, the unshared one, or both with a loader that picks.
    - **The answer:** the context drives its audio side through one seam with two ends:
      - **in place,** today's `AudioSide` in the state's block: natively, on the shared route and offline;
      - **by message,** on the page route: a flush's staged commands become one byte buffer the device posts, and the
        far side's drained count, its events and its snapshot come back as bytes read in `update()`. The room a flush
        sees is the ring's capacity less what was sent and not yet drained, so decision 8 holds: nothing is dropped and
        nothing blocks.
      - **The device says at the open which end it carries.** A fake port drives a far `AudioSide` in the same
        process, so the route is tested natively and under node.
    - **Why:** a program's code is the same on every page (decision 56). WAM 2, Csound's worker mode and Superpowered
      each keep one API over a shared ring where the page allows it and the port where it does not; Elementary, Faust
      and Csound's default mode run their engine as its own instance in the worklet over the port alone. Rejected: a
      context type for the page route, which every program would pick by where it runs, and no peer has.
72. **Decided on 2026-12-08: on the page route, the far side posts after every quantum its events, its header and the
    rows that changed, in buffers the page hands back** (AUD-29 step 2.4, AUD-3; decisions 9 and 55; RESEARCH.md
    § 18.4 and § 18.5).
    - **Measured** unisolated in both pinned browsers, a 1,024-row snapshot (16 KB): a post after every quantum costs the
      worklet 2.5 to 3.5 µs with the changed rows alone and 6 to 8 µs whole, about 0.3 % of a quantum, with no underrun
      idle or with a busy page. The snapshot is 1 quantum old at the program's frame on an idle page (5 on a busy
      Chrome page), against 6 when the far side answers once a flush.
    - **The answer:** after each quantum, one transferred buffer: the events the quantum reported, the snapshot's
      header and each row that changed since the last post. The page keeps the whole snapshot and applies the
      changes, as a `MessagePort` delivers every message, in order. The page hands each buffer back with its next
      flush, so the worklet makes a new one only when none has come back (about 10 against 375 a second, measured).
      - **The event ring's guarantee holds:** the far side drains its ring into every post, and the page side keeps
        what arrives until `update()` polls it, which a slot's freeing bounds as on the shared route (decision 9).
    - **Why:** 84 KB a second with 8 parameters moving, against 6.2 MB whole, and it grows with what changes rather than
      the capacity: a DAW's 16,384 rows would be about 100 MB a second whole. The peers push at a block cadence (Faust
      every 6 quanta; Godot's no-threads build and WAM's parameter manager every quantum) or poll every 16 ms
      (Elementary), full values each time, and none hands buffers back. Rejected: the whole snapshot each quantum, and
      once a flush on request, 6 quanta stale.
73. **Decided on 2026-12-08: on the page route, a buffer's samples ride in the flush, their copy into the far side is
    paced, and the flush lands whole once they have** (AUD-29 step 2.4, AUD-2; decisions 33, 44 and 45; RESEARCH.md
    § 18.4 and § 18.5).
    - **Measured:** a copy into the worklet's instance of 10 MB in one message took 1 to 4 ms with no underrun; 100 MB
      took 34 ms and Chrome counted 5 underruns; 200 MB, 3 to 7 (heap growth included).
    - **The answer:**
      - an install's samples travel in the flush's one transferred buffer, at an offset in place of the address;
      - the far side copies at most a declared budget each quantum, 1 MiB by default (0.1 to 0.4 ms measured), before
        the quantum's render, and applies the flush whole once its copies have landed, so decision 33 holds: a large
        buffer delays its own flush, never a quantum, and a later flush waits behind it, in order;
      - a copy the instance cannot make is refused, and the refusal comes back on the way back;
      - a write that goes to a copy (decision 45) sends the new copy, and a buffer let go is freed there (`Forget`).
    - **Why:** the peers copy a whole buffer at once on the audio thread (Elementary twice, Superpowered and Faust once)
      and say nothing of glitches; the measurement shows the glitch they leave. Rejected: a copy whole on arrival.
74. **Decided on 2026-12-08: the worklet's instance is the program built again, its page code kept out, from a
    template the package documents until KAUD-5** (AUD-29 step 2.4, AUD-7; decisions 12 and 13; RESEARCH.md § 18.4).
    - **Measured** (`.scratch/aud-page/serve/`): a library exports its own entry points to the worklet's instance under
      fixed names (`@linkName` and its own `EXPORTED_FUNCTIONS`, which unions with the program's), so the template
      lists no mangled name. Two things the program must keep:
      - the package's list names `_main`, or the consumer's `main` never runs on the web, the build only warning
        (KAUD-17, filed: on the pin and on kama's `dev`);
      - the worklet's build carries none of the program's page code: emscripten's HTML5 library, which `std::app`
        brings, names `document` as it loads, and the instance throws.
    - **The owner,** asked "So there is a kama gap and we need to work around it?", was told yes: KAUD-5, kama building
      no second artifact, and KAUD-17; then decision 71's answer.
    - **The answer:** the program's own second build, a `select.TARGET` with six `emSettings` scalars (`ENVIRONMENT`
      `worklet`, `SINGLE_FILE`, `MODULARIZE`, `EXPORT_ES6`, `EXPORT_NAME`, `INVOKE_RUN` 0) and a flag of the program's
      own that keeps its `main` and page code out. The package's processor source is appended to the instance's at load.
      The template goes when kama builds the second artifact (KAUD-5's ask).
    - **Why:** decision 13 holds: a program's own processors are built in the worklet from their options, as Elementary,
      Faust and Csound ship their own code into it. Rejected: a worklet the package builds, with none of the program's
      code, where a program's processors could never run.
    - **Revised on 2026-12-09, at the owner's word: the far side behind the package's own flag, and no `emSettings` in
      the package.** Built as first decided, the package's `EXPORTED_FUNCTIONS` list put the far side into every web
      build of every consumer, since kama gates no `emSettings` (KAUD-5): a minimal consumer on the shared route grew
      5,242 B with brotli, and needed `_main` named (KAUD-17). The owner asked: "My main concern is keeping settings
      where they belong in packages. The package knows what settings make sense to run with the package correct? ...
      Can't those be behind options? ... As with everything in kama I like to try and make things easy to use correctly
      and hard to use incorrectly." The answer:
      - **the six settings stay the program's:** each says what one whole build is, and a package's `emSettings` would
        apply to every build of every consumer;
      - **the entry points stay the package's, behind its own flag, `AUDIO_WORKLET_INSTANCE`:** an `expose fn` is
        `EMSCRIPTEN_KEEPALIVE` on the web (probed in `.scratch/aud-page/keepalive/`: exported with no list, Closure
        keeping the name, and `main` still exported), so the package lists nothing, and its entry file and C seam are
        compiled only with the flag. The program declares the flag too, which makes it one switch it gates its own page
        code on, and defines it on its instance's build;
      - **the instance's memory is the package's JS's to reach,** inside the instance, so the program exports neither
        its heap nor an allocator; the far side draws its own output block;
      - **a slip is loud:** an instance built without the flag has no far side, and the processor names the flag in the
        console and reports the open lost, so the device reads `Closed` (a `web page` case holds it).

      The owner took it: "yes, build it with the package flag". A target that switched the flag on itself would make the
      instance one word, `--target WEB_WORKLET`; kama has none (KAUD-18).
    - **Revised again the same day, at the owner's word: the instance is the package's own target, adopted by name.**
      kyoten's pin moved to 0.9.1103 that day, past kama's adopted targets (0.9.1094, `from`), and a probe on it
      (`.scratch/aud-page/adopt/`, KAUD-18) showed that a package's `select.TARGET` entry carries the instance's whole
      build, that its consumer adopts it with one line and builds it with `--target` alone, and that the package and the
      program each gate on its name. Asked whether to switch, with the cost that a program tunes that build only through
      its root settings, which every build of it takes, the owner took "Package's target (Recommended)". So:
      - **the package declares `AUDIO_WORKLET_INSTANCE`** under `select.TARGET`: wasm32, the six settings, memory growth,
        and `WASM_WORKERS` and `AUDIO_WORKLET` 0, which win over a program's root ones for its shared build;
      - **its far side is gated on the target's name,** its entry file and its C seam, and the flag is gone;
      - **a program writes `"AUDIO_WORKLET_INSTANCE": { "from": "@kama/audio" }`** and gates its page code on the same
        name; a setting of its own beside `from` is refused, so the tests cap the instance's memory in their root and
        raise it again in `WEB_PAGE`.
75. **Decided on 2026-12-08: the gate runs the page route under `kama run`, the worklet's instance packed as an asset of
    the page's build** (AUD-29 step 2.4; decision 64; RESEARCH.md § 18.4). The owner took "Under kama run (Rec.)".
    - **Measured:** the instance built first, packed as an asset of the page's build, read from the build's files as
      bytes, the processor's source appended, and handed to `addModule` as a Blob URL ran under
      `kama run --target WEB_PAGE --headless` in Firefox 160 and Chrome for Testing 157, debug and release, unisolated
      (`kama run` serves a build without shared memory unisolated). Read as bytes, since emsdk 7's `SINGLE_FILE` embeds
      the wasm as a raw byte string, NULs included, and a UTF-8 read stops at the first.
    - **The answer:** the device takes its worklet module's URL as an option: a player's page gives a file beside it,
      and the tests the packed copy. The leg's runs, flags, bound and guards are decision 64's.
    - **Why:** one runner for every browser case. Rejected: a server and launcher of the gate's own, the driver pattern
      retired for `@kama/gpu`. It goes when kama serves a second file (KAUD-5's ask).
76. **Decided on 2026-12-08: on the page route, a buffer whose block the far side has no room for is refused at its
    landing, as a floor, and a report of it per buffer follows** (AUD-29 step 2.4, AUD-42; decisions 6, 34 and 73).
    - **The problem.** The far side draws a block for each install's samples as its flush arrives (decision 73), from
      the worklet instance's own memory, which can be out of room.
    - **The floor, built:** the install is refused at its landing, as the engine refuses any command it cannot apply
      (decision 34), and counted with the snapshot's refusals on the way back. Each later command naming that buffer is
      refused there too, so its sources play silence. Nothing else is held back, and nothing is left drawn.
    - **The owner,** asked "Is option 1 the production answer?", was told not alone: a program cannot see the refusal,
      whose count only a test reads, while engines such as FMOD and Wwise report a load that failed to the program, per
      sound or bank. They took "Floor now, report next (Rec.)": AUD-42 names the buffer on the way back and gives the
      program a read, its shape decided once those engines' error surfaces and Web Audio's are read at their source.
    - **Rejected:** the device lost, the context reading `Closed`, which stops every sound for one buffer.

77. **Decided on 2026-12-10: the context never lets its output timestamp pass what it has rendered** (AUD-29; decisions
    58 and 59; asked when CI's macOS runner found the page route's `contextTime` 0.26635 s ahead of `currentTime`'s
    0.264 s).
    - **The problem.** `currentTime` is how far the context has rendered, and `getOutputTimestamp()` which frame is being
      heard and when. A frame is rendered before it is heard, so Web Audio's spec has `currentTime` "always exceeds" the
      timestamp's `contextTime`. `update()` read the device before the snapshot so that held (decision 59), but on the
      page route the two come from different moments: the timestamp is the browser's own, read live on the page, and
      the snapshot reaches the page by a port message, a quantum old on an idle page (decision 73). On this Mac the
      output's 22 ms latency hides that lag (the timestamp trailed by 804 to 1,060 frames over 179 updates, and by
      none of 20 runs alone and loaded, at loads up to 62); a device reporting almost no latency, as the runner's
      virtual one, passes it (113 frames ahead).
    - **What others do, read at their source:** Chromium stores the device's output position each quantum on the audio
      thread capped at `currentTime` ("The timestamp of what is currently being played ... cannot be later than what
      is being rendered"), leaving `performanceTime` as it was; Firefox reads no position, answering `currentTime`
      minus `outputLatency`, and `performance.now()` minus it; the Rust `web-audio-api` crate has no output timestamp.
    - **The owner** ("I'm not sure I understand the solution here... What do other libraries do here?", then, told the
      above) took "Cap in the context (Rec.)" over holding the page route's device to the frames delivered, which only
      a browser run could hold and which nothing here reproduces.
    - **The rule:** at `update()`, a frame the device says is heard past the last frame the snapshot has rendered is
      moved back to that frame, for every device, and its moment moves back with it by the same frames at the
      context's rate, so `contextTime` and `performanceTime` still name one frame, where Chromium's pair can part. A
      native case holds it, a `ManualDevice` that hears a frame ahead of the render.
    - **Its cost:** a device that reported a frame from the future would be capped rather than shown; a device's own
      cases hold its timestamps.

78. **Decided on 2026-12-10: AUD-40's Linux half is built now, PulseAudio's own clock in place of the callback's entry**
    (AUD-40; decisions 60, 61 and 65). CI's Linux runner, given a virtual output (decision 61, revised), ran the
    real-output leg, and its first frame past 0.1 s was heard about 2 s before it was read ("a frame read at ... was
    heard -1978021696 ns from then"). Reproduced in a podman container on this Mac (kama-dev's Ubuntu 24.04, PulseAudio
    16.1, its null sink as CI's), 3 runs of 3, −1.95 to −1.98 s.
    - **The cause.** Off CoreAudio a callback is placed by decision 65's stopgap: its earliest entry plus the buffer
      miniaudio reports at the open, `internalPeriodSizeInFrames` times `internalPeriods`, which is PulseAudio's
      stream buffer (`pactl`: a buffer latency of 2,176 µs). PulseAudio keeps the sink's own buffer behind it, which
      miniaudio never reports: 0.76 to 0.98 s on the null sink while it played (configured at 2 s), tens of
      milliseconds on a desktop's sink. So every frame was placed early by it, on any Linux machine.
    - **The owner** was offered AUD-40's Linux half now, or the leg's "heard near now" check skipped by name where the
      OS gives no moment until AUD-40 came in its order: "I want the production grade fix if that is option 1 lets do
      it".
    - **Built** (SPEC.md § `audio::MiniaudioDevice`): PulseAudio's timing info for the stream, which miniaudio does
      not keep fresh (it connects with `ADJUST_LATENCY` alone, not `AUTO_TIMING_UPDATE` or `INTERPOLATE_TIMING`), so
      the seam asks for it itself, at most every 10 ms, and stamps each callback from the latest reply as
      `pa_stream_get_time` reckons a position: the stream's read index, plus the transport's latency, less the sink's,
      is heard at the reply's arrival, and the callback's first frame, at the stream's write index, the frames between
      later. Read at PulseAudio 16.1's source: its `timestamp` is the wall clock's, and without interpolation its
      position is frozen at each reply, so the reply is stamped on kama's clock as it arrives; a fit of 267 replies
      against the arrival and against the server's own timestamp left the same scatter, so the arrival, which is
      `pa_stream_get_time`'s own reckoning, stands. PipeWire's desktops answer the same calls through
      `pipewire-pulse`. ALSA with no server keeps the stopgap until its own seam, `snd_pcm_status`, and PulseAudio's
      underruns their own.
    - **What holds it:** the arithmetic as 7 cases on every platform, red against a stub, 6 of 7 mutations caught
      (the guard against no bytes a frame equivalent on arm64, where a division by zero yields 0, and a trap on
      x86-64); the real-output leg, which now asks that on CoreAudio and PulseAudio the OS's clock stamped its
      callbacks, since on PipeWire's null sink, whose sink latency is 0, the stopgap passed it too: in the container,
      the stamp passed 10 runs of 10 (about 3,300 callbacks stamped a run), and the wiring removed failed 3 of 3.
      A sink with a device's latency behind it, where the stopgap is wrong by that latency, waits for the Linux box's
      full suite on its hardware.

79. **Decided on 2026-12-10: CI's runners leave out the real-output leg's 1 ms rate bound by name; hardware holds it**
    (decisions 61 and 78). The leg holds that frames are heard at the device's nominal rate to 1 ms over half a second,
    which hardware keeps: a crystal-clocked device and the system clock agree to parts per million (this Mac: within
    9 µs). A hosted runner's output is virtual, its clock no crystal's: the macOS runner's device ran 0.35 to 0.65 %
    slow (+3.5 and +5.9 ms), and PipeWire's null sink in a VM here 1.7 % slow (47,164 frames a second for 48,000), its
    read index scattered −41 to +25 ms about a line. CoreAudio and PulseAudio report that truthfully; no stamp can
    make it read as 48 kHz.
    - **The owner** asked "Is option 1 the production answer?", and was told yes, for that one bound: a test asserts
      what its environment can guarantee, and the rest of the leg still runs on every push; with its gap named, that
      the hardware's rate is then held at a machine's full suite, not per push, as no machine of the owner's is a CI
      runner (kyoten's web-and-native.md § Decided, 2026-12-08). They took "Named switch on CI (Rec.)" over a
      consistency check against the device's own fitted rate beside it, whose bound the virtual sink's scatter would
      make wide, and over keeping the bound everywhere.
    - **The rule:** `KAMA_AUDIO_OUTPUT_VIRTUAL=1`, which `ci.yml` sets on every runner, leaves the rate bound out, the
      case saying so and printing the rate it measured, and the gate printing the skip and failing if the program never
      said it heard the switch; 0 or unset holds it; any other value fails the leg, so a typo never reads as unset.
      Everything else in the leg runs on every runner with an output: the open, the latency, heard near now, a stop and
      a start, the stalls where counted, and the OS's clock stamping its callbacks.

80. **Decided on 2026-12-10: on the web, a device closed while its worklet starts has its page's close made once the start
    has ended** (AUD-29; decision 66). CI's macOS runner found the stack-sizing case's two devices, opened and closed at
    once, not reading `Closed` within 8 s in 2 of its last 3 runs (Chrome for Testing, `main` in a worker), and the Mac
    reproduced it beside kama's session's iOS sweep and beside a build of kama, 1 run of 12.
    - **The cause, marked in the case's words:** the device's start is a chain of the browser's steps (the worklet's
      module, then its processor registered, which the worklet's thread answers, then its node), and the device reads
      `Closed` only once the page's close has resolved and the chain has ended, since its block, the worklet's stack,
      must not go back while a late step could touch it (decision 66). A close made while the processor was being
      registered left Chrome's worklet never answering: the start stood at "its processor asked" for good, and the
      device stayed `Stopped`.
    - **The owner** asked "what is the production answer? opion 1?", and was told yes: it removes the race rather than
      containing it, leaks nothing and needs no timer, resting on what every device opened and not started shows, that
      an open context answers its worklet; a start that hung with its context open would hold its close as today. They
      took "Close after the start (Rec.)" over reading `Closed` at the page's close and keeping the block for good
      whenever the start had not ended, a stack-sized block leaked each time the race hit.
    - **The rule:** `close()` raises the guard at the call, so nothing renders after it (decision 66 unchanged); the
      page's `AudioContext.close()` is made at once if the start has ended, and otherwise by the start's last step, the
      two sides settling it with one atomic word, so whichever comes second makes the close. Its resolution then gives
      the block back, as before.

81. **Decided on 2026-12-11: on the page route, the far side posts only with a buffer in hand, from a fixed pool, and the
    page hands back every buffer it read once a read** (AUD-29 step 2.4, AUD-3; decisions 9, 55 and 72, which it
    revises).
    - **Measured** on the Mac, the page's reads stalled as a long frame or a hidden tab stalls them, the event loop
      free: 100 ms made no buffer past the pool, 250 ms made 98 for 380 posts (106 waiting at the next read), 1 s 380
      (388), 5 s 1,872 (1,882). The far side posts every quantum, about 375 a second, and keeps at most 32 buffers
      handed back; the page hands them back only as the program reads, so a stall past about 32 quanta makes the audio
      thread allocate, and the posts waiting grow with the stall, without bound: about 375 KB a second while a tab is
      hidden and its audio plays. CI's macOS runner, made 54 for 380 (`df5b139`), had one stall of about 200 ms.
    - **The owner** took "Post only with a buffer (Rec.)" over handing each buffer back on arrival, which keeps the
      audio thread from allocating while the page's event loop runs but still piles the copied posts up while the
      program does not read, unless the page merged them in JS, a second reader of the post's format; and over keeping
      every buffer handed back, a stopgap that allocates again at a longer stall and bounds nothing.
    - **The rule:**
      - the far side holds a fixed pool, 32 buffers made with it, never in a quantum; a post that outgrows its buffer
        replaces it with a larger one, a power of two up to the largest post (`postBytes`), which is the only buffer the
        audio thread makes after that;
      - before each post it asks its port whether a buffer is in hand. A quantum with none posts nothing, and loses
        nothing: its reports wait in the far side's own event ring, which a slot's freeing bounds as on the shared route
        (decision 9), and its rows stay changed against the last post, so the next post carries both, as the shared
        route's ring and triple buffer do (decision 55);
      - the page hands back every buffer it read in one message at the end of each read, rather than with its next
        flush or once 8 wait;
      - so a page that stops reading holds at most the pool's 32 posts, and its first read after a stall is as old as
        the stall, the fresh state coming at the read after.

82. **Decided on 2026-12-11: the null device's live case holds its clock's wiring exactly, and judges no rate** (AUD-29,
    `MiniaudioDevice`; decisions 61, 65 and 79, which it leaves as they are).
    - **The problem.** "The null device's frames are heard at its rate within 1 ms" failed on loaded machines: CI's
      macOS and Windows runners (−2.2 and −1.0 ms) and the Mac once at a load of about 100 (−1.04 ms).
    - **Measured** on the Mac, 20 trials of two half-second spans: idle, every span within ±0.6 ms; beside 14 busy
      loops, ±0.4 ms, the device's thread outranking them; with the test at background priority beside them, as a
      hosted runner's vCPU is taken away whatever the thread's priority, 4 of 40 spans past 1 ms, to 1.56 ms, in both
      spans and of both signs. A null device has no clock but its own thread's timer, so a starved thread plays its
      frames late: its rate measures the machine. With decision 65's bug put back (each callback placed by its own
      phase), idle, 13 of 40 spans past 1 ms, at most 2.16 ms. The two overlap, so no bound on this case tells the bug
      from a loaded runner; and the six `clock` cases on crafted entries, which keep their 1 ms, fail on the bug every
      time, one with frames 8.9 ms apart.
    - **The owner** asked "what do others do? what is the production no hack answer? is this only tests?", and was told:
      only the test changes, the library's timestamps the same in every option; timing precision is asserted against an
      injected clock (Chromium's media code takes its tick clock as a parameter, and its tests a fake one; kyoten's own
      rule hands code its time), and a live device on a shared machine only what such a machine guarantees, real
      hardware's timing checked on real machines. They took "Exact wiring, no bound (Rec.)" over a 5 ms bound, a tolerance
      chosen to pass, over leaving 1 ms out on CI by name, and over keeping it everywhere. At decision 65 they had said
      that bug was to be fixed "never by loosening its bound": its bound stays, in the `clock` cases.
    - **The rule:**
      - the placement's precision, 1 ms, is the `clock` cases', on crafted entries;
      - the live null-device case asserts what holds under any load: every callback noted with the frames its render
        is handed, so after each stop the frame heard and its callback's frames are all the render had; and each frame
        heard, its latency taken off, placed between kama's clock read before its run's start and the read after it,
        since the earliest phase it is placed by is an entry of the run's own and never later than its own callback's;
      - its rate over half a second is printed, measured and not judged;
      - hardware's rate stays held to 1 ms by the real-output leg on a machine's own device (decision 79).

83. **Decided on 2026-12-12: each codec is a flag of the package, off by default, which only a program turns on**
    (AUD-21; decision 23's "each codec is a module a program opts into", its mechanism; RESEARCH.md § 19.1).
    - **The problem.** kama compiles every C file a package lists into every program that uses the package, so a
      program that plays only WAVs would compile and carry the FLAC, MP3, Vorbis and Opus decoders too.
    - **Measured:** a release build drops a decoder nothing calls (dr_wav compiled in and never called: 0 bytes,
      natively and on the web), but a debug build keeps it (+105 KB for dr_wav alone), every program compiles it
      (0.57 s for dr_wav; libopus is a library), and a loader that recognises a file's format from its bytes, as Web
      Audio's `decodeAudioData` does, calls every decoder compiled in, so the linker can drop none. dr_wav called is
      +8.2 KB on the web after brotli and +35 KB natively.
    - **The owner** asked "What is the production answer? what do others do? it sounds like we treeshake already?", and
      was told: yes in a release build, and the peers still give each codec a build switch for the reasons above
      (symphonia's and Bevy's Cargo features, Bevy's audio crate turning none on; miniaudio's `MA_NO_WAV` and the
      rest; SDL3_mixer leaving Ogg and Opus out for their size), kama's `flags` being Cargo's features. They took "A
      flag each, all off (Rec.)" over WAV on by default and over every codec on.
    - **The rule:**
      - each codec is a flag in the package's manifest, off by default (`AUDIO_WAV` first, then one per codec as its
        row lands), and a program turns on those it plays, in its manifest (`"flags": { "AUDIO_WAV": { "default":
        true } }`) or with `--define`;
      - a codec's kama files are gated `file @compileFor(<flag>)`, and its C, if it has any, is a `csources` entry
        gated on the same flag, so a program compiles and links only the codecs it turned on;
      - the decode that recognises a format tries only the codecs turned on (decision 85);
      - the tests program turns every codec on, and the package's own `kama check` analyses each gated file, an error
        there tagged with the flag;
      - a program that calls a codec it did not turn on is refused at `kama check`, kama's words naming the flag's
        gate since 0.9.1150 (KAMA_GAPS.md KAUD-20, fixed; before it, for a package named with a scope, they named none).
84. **Decided on 2026-12-12: WAV is read by kama code, with no C, its loops at C's speed** (AUD-21; revises decision
    23 for WAV, which named dr_wav; RESEARCH.md § 19.2).
    - **Measured:** a reader in kama of about 120 lines (RIFF and RF64; PCM at 8, 16, 24 and 32 bits, float at 32 and
      64, `WAVE_FORMAT_EXTENSIBLE` over either) gave every sample of twelve fixtures bit for bit as dr_wav's, natively
      and in wasm, at 2.3 KB on the web and 17 KB natively against dr_wav's 8.2 and 35. As first written it took 3.7 ms
      a stereo minute against dr_wav's 0.8.
    - **The owner:** "I would prefer kama if possible... Kama SHOULD be able to make optimal speed and size applications
      so if we are slower than the C counterpart we need to understand why."
    - **Why it was slower, and the fix.** Its loop was bounded by the header's sample count, and a view's index check
      stays in a release build, so clang could neither hoist the checks nor vectorize: three checks a sample. With the
      range checked once and the loop over raw pointers, the C kama emits is the C a person writes, and natively it
      beat dr_wav (16-bit 0.38 to 0.73 ms against 0.85 to 1.17; 24-bit equal). In node the same C loop's time varies by
      about 3 with where its buffers lie (0.47 to 1.40 ms), which is what separated the two there. Safe kama reaches C's
      speed over typed elements, its loop bounded by the views' lengths, but not over bytes: kama has no safe view of a
      byte buffer's little-endian integers, and `b[3 * i + k]` keeps its checks (KAMA_GAPS.md KAUD-19).
    - **The rule:**
      - the package reads WAV in kama: RIFF and RF64, PCM at 8 to 32 bits, float at 32 and 64, and EXTENSIBLE over
        either, writing each channel of the planar buffer in its one pass;
      - its loops check their range once, in an `unsafe fn`, and read through raw pointers, 16-bit samples as aligned
        `int16` loads on a little-endian target, until KAUD-19 gives safe code the same;
      - the tests hold it to dr_wav's samples, dr_wav compiled into the tests program alone, as the reference;
      - what dr_wav reads beyond that (MS and IMA ADPCM, A-law, µ-law, Wave64, RIFX, AIFF and AIFC, and the `smpl`
        chunk's loop points, `cue` and `bext`) comes in kama, each as a row when a user needs it.
    - **Why:** no C to vendor or replace, the same samples on every leg, a quarter of dr_wav's size on the web, at C's
      speed natively, and the loops kama's own, so a slow one is kama's to fix and the gap goes to kama.
85. **Decided on 2026-12-12: a decode is a request the program polls** (AUD-21; decision 37's shape; decisions 23 and
    25).
    - **The problem.** Web Audio's `decodeAudioData` answers a promise the browser fulfils off the main thread; kama has
      no promises, and decision 23 keeps a decode off the audio thread. A WAV decodes in about 4 ms a stereo minute,
      but the codecs after it do not (10 minutes of Opus: 848 ms in wasm, § 9.3), and neither does a conversion of
      rate (§ 19.3).
    - **The owner** took "A polled request (Rec.)" over one call answering the buffer.
    - **The rule:** `decodeAudioData(bytes:, options:)` answers a `DecodeRequest`; each `poll()` decodes up to a
      declared number of frames and answers pending with the frames so far, ready with the `AudioBuffer`, or failed with
      the error; a budget of the whole length decodes in one poll, for a tool or a test; and decision 25's decode thread
      can later run the same request with no change to the program's code. Its names, its options and where the bytes
      live while it runs are SPEC.md's when it is built.
86. **Decided on 2026-12-12: a decoded buffer keeps its file's rate, and the player converts it as it plays; converting
    to a chosen rate is an author's choice, made at authoring** (AUD-21; decisions 24 and 46; RESEARCH.md § 19.3).
    - **The problem.** A WAV recorded at 44,100 Hz, played by a context at 48,000 Hz, is stretched by 48/44.1 somewhere:
      once, at its decode, as Web Audio's `decodeAudioData` does, or as it plays, by the reader the buffer player
      already has for pitch and Doppler.
    - **Measured:** libsamplerate's best, decision 24's tool for a whole buffer, is 1.0 MB of brotli on the web and
      1.4 MB natively, and converts 10 s of stereo in 117 ms natively and 728 ms in wasm at `-Oz` (412 at `-O3`). The
      player already plays a buffer at its own rate (linear, decision 46; AUD-23's band-limited rungs measured -115 dB
      on a Doppler sweep, against libsamplerate's -101).
    - **The owner** first asked "Are you proposing a stopgap until another feature lands? is that what option 1 is?
      I'm not sure I understand the pros and cons of your suggestion." Told that converting as it plays is what game
      engines do (FMOD, Unity, Godot and miniaudio's engine keep a sound at its own rate), that only the reader's
      quality is temporary, linear until AUD-23, and that converting at load stays for later, they said: "It sounds like
      option 1 is good. I would think that the editor probably should have the ability to convert audio to a specific
      rate as well so it doesn't need to happen at runtime if the author so chooses."
    - **The rule:**
      - a decode never converts: the `AudioBuffer` carries the file's own rate, and nothing is refused for its rate;
      - the buffer player reads it at the buffer's rate over the context's, through the rung it has (linear until
        AUD-23's voices);
      - converting a whole buffer (AUD-24, libsamplerate's best behind the seam) is an option a program or a tool asks
        for;
      - an author converts a sound to a chosen rate at authoring: the editor converts it with AUD-24's converter and
        writes it at that rate (FEATURES.md's *Writing WAV*), so the game plays it at ratio 1 with no conversion at
        run time. In kyoten that is the content pipeline's (its KYR-29);
      - the docs say where this departs from Web Audio, whose `decodeAudioData` always converts.
    - **Why:** nothing refused and nothing shipped that a program did not ask for, a load that costs only the decode,
      the voice's one pass serving rate, pitch and Doppler together, and the author choosing when a conversion is paid.

87. **Decided on 2026-12-12: the real-output leg holds the longest of its 21 latency readings to the open's, not their
    median** (AUD-29; decisions 60, 61 and 79; RESEARCH.md § 20.1). CI's macOS runner failed the leg about 2 runs in 7,
    its median 0.85 and 0.88 ms short of the open's 228 frames (4.75 ms), against 0.5 ms, every other check passing.
    - **The cause.** A reading runs from a callback's entry, on kama's clock, to its first frame heard, CoreAudio's
      `mHostTime` plus the device's and the stream's latency. The OS's moment does not move when the callback starts
      late, so a late start shortens a reading and never lengthens it: the median measured the runner's scheduler.
    - **Measured on this Mac:** at rest, beside 14 busy loops, and clamped to utility QoS, every reading was within
      −11 to +16 µs of the open's, since CoreAudio's I/O thread is real-time. With the leg at background priority
      beside the loops, the median fell 23 to 176 ms short, and the longest stayed within −135 to +6 µs.
    - **The owner** took "Longest reading (Rec.)", told it checks what the case means rather than the scheduler and is
      no stopgap. It was chosen over three others: the bound left out on CI by name, as decision 79 left out the rate;
      a wider bound, which a busier runner could pass and which could not see a lost safety offset of 1 ms; and
      leaving it.
    - **The rule:**
      - the leg reads its latency 21 times 10 ms apart, and holds the longest to the open's buffer, safety offset,
        device's and stream's latency, to 0.5 ms, on every runner;
      - it prints the longest, and the median and the shortest beside it, so a runner's lateness reads in its log.
    - **Why:** the case holds what the package promises, that the OS's stamp and the open's figures agree, and not how
      soon a busy machine runs a thread.
      - Each latency mutation on record that a stamped device can show is still caught by the check, 5 of 5.
      - The 2 on the unstamped path are caught by the clock's and the null device's cases, as before.

88. **Decided on 2026-12-12: `examples/loop` ships a WAV generated once from the first golden's seeded noise, committed
    as its asset** (AUD-29's *Done*; decisions 47 and 83 to 86). The example stands for a program that loads a sound
    file, decodes it with `decodeAudioData`, and loops it exactly through a gain: cosmic-forge's CF-24 without its page.
    - **The owner** took "Generated, committed (Rec.)", over two others: the example writing the WAV's bytes in memory
      at its start, which loads no file; and a recorded CC0 loop, which adds a licence record and a larger file, and
      whose seam is harder to hold exactly.
    - **The rule:**
      - a script in the example writes it once: 1 s of seeded noise, stereo, 16-bit PCM, 48 kHz, about 192 KB;
      - it is committed as the example's asset and loaded through `std::asset`, packed for the web as a game's sounds
        are;
      - it is rewritten only on purpose, and every frame differs from its neighbours, which the script checks.
    - **Why:** it is deterministic, licence-free and takes the file's path a real program takes, and a wrong seam
      shows in noise.

89. **Decided on 2026-12-12: `examples/loop` holds its live output equal to its offline render, frame for frame**
    (AUD-29's *Done*; decisions 47, 53 and 75). Its offline golden holds the samples; the live legs hold that a device
    plays those same samples, the seam exact in real time.
    - **The owner** took "Live equals offline (Rec.)" over a live leg that only holds that it plays (`currentTime`
      moving, no underruns, the source played to its end).
    - **The rule:**
      - the example starts its source at a fixed context time, plays about two loops live, and holds every frame it
        reads of the live output equal to its offline render's;
      - **natively,** on the null device, which makes no sound. The example's harness hands the context a recording
        device wrapped around it, through the `AudioDevice` contract (decision 53), so the package gains no hook;
      - **on the web,** on both routes, in the pinned Chrome for Testing and Firefox, muted (on each browser's fake
        output since decision 92). It reads an
        `AnalyserNode` on the worklet's node, as the page route's cases read exact values, and finds each window it
        reads at its one place in the offline render, which noise makes unique.
    - **Why:** a seam exact offline but not live is the failure CF-24 is about, and the device and the far side are
      what an offline render does not run.

90. **Decided on 2026-12-12: the rows `examples/loop` first builds share its measurement, as `@kama/graphics`' cube's
    do, and a feature behind a flag is measured as what it adds** (AUD-29's *Done*; decision 27; kyoten's
    `rendering.md` § Decided, 2026-11-20).
    - **The owner** took "Shared, as the cube's (Rec.)" over measuring each row alone with a probe program, which would
      split parts no loop can leave out, and which the compiler inlines together.
    - **The rule:**
      - the rows no loop can leave out read `<n> KB, the loop's`: the example's player build, its wasm plus its JS at
        brotli quality 11, kept in `examples/loop/web-size.json` as a ratchet;
      - beside it go its graph's render cost, in ms of one core per second of audio, natively and in wasm under node,
        and its context's memory at its options;
      - a feature behind a flag, WAV under `AUDIO_WAV`, is measured as what it adds: the player built with the flag and
        without it, and its decode's time per second of audio.
    - **Why:** one number the gate holds says what the slice costs, a split between inlined parts would be false, and
      what a program turns on by name is what it pays for by name.

91. **Decided on 2026-12-13: CI's macOS runner runs the browser leg on each browser's fake output, and this Mac's full
    suite holds real output** (AUD-29; decisions 75 and 79; RESEARCH.md § 20.2 and § 20.3). The browser leg runs on
    that runner alone, and failed there on five runs since `ef6372c`. In each, the browser's own render stalled above
    the runner's audio output, and the package's far side was never found at fault. The Mac failed it in none of 58
    runs. Each browser can render Web Audio on its own timer with no device below it, and on the Mac every case passed
    so but one, Firefox's latency.
    - **The owner** took "Fake outputs on that runner (Rec.)" over three others:
      - retrying a named stall once, which keeps the device and its stall;
      - leaving the browser cases out on that runner, which runs no browser per push;
      - leaving it as it is, a red that says nothing of the change under it.
    - **The rule:**
      - `KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1`, which `ci.yml` sets where the browser leg runs, hands each pinned browser
        its fake output: Chrome for Testing `--disable-audio-output`, Firefox `media.cubeb.force_mock_context=true`;
      - a case a fake output cannot answer, Firefox's latency on the isolated route (its mock reports 0), is left out by
        name, the case saying so, and the gate prints the skip and fails if the run never said it heard the switch;
      - 0 or unset runs real output, and any other value fails the leg, as with decision 79's switch;
      - real output in the browsers is held at this Mac's full suite, as decision 79 holds the hardware's rate;
      - built on 2026-12-13, with one check added: on Firefox's mock the latency is held to the mock's 0, which says
        the fake output reached the browser (its real output reads 11.4 ms). Chrome for Testing reads 16 ms on either,
        so the one line that hands every browser its options is held through Firefox's.
    - **Why:** a test asserts what its environment can give. A hosted runner's virtual output stalls under the browser,
      which nothing in the package can change, and everything of the package's still runs per push: the page route, the
      worklet, the far side and its posts.

92. **Decided on 2026-12-13: `examples/loop`'s web legs run on each browser's fake output, everywhere** (AUD-29's
    *Done*; revises decision 89's "muted"; decision 91).
    - **The owner** took "Fake outputs everywhere (Rec.)" over real output muted (Chrome's `--mute-audio`, a Firefox
      volume pref). That plays through the device at no volume and carries the runner's stall, and was not measured.
    - **The rule:** the loop's live legs in the browsers, on both routes, debug and release, on this Mac and on CI
      alike, always take decision 91's switches. Their check reads the analyser on the worklet's node, which hears the
      render whatever output is below it.
    - **Why:** the loop's check is of samples, not of a device's timing, which the package's own web device cases hold
      on real output. A fake output makes no sound while suites run beside the owner's work, still advances the
      context's clock, and cannot stall.

93. **Decided on 2026-12-13: on a virtual output, the real-output leg leaves out its stalls' 3,000-frame ceiling; this
    Mac's real output holds it** (AUD-29; decisions 60, 61, 79 and 87). The leg stalls three callbacks for 6 ms each
    and holds that CoreAudio counted them: at least one underrun, and 1 to 3,000 frames. This Mac's speakers count 3
    underruns of 876 to 888 every run. CI's macOS runner, whose output is a virtual device in a VM, counted 7 underruns
    of 3,444 frames on `45b2b9b`. Its device dropped frames of its own beside the stalls, as its clock runs slow
    (decision 79) and its scheduler runs late (decision 87). The case was green there on the two runs before.
    - **The owner** took "Ceiling off on virtual (Rec.)" over three others:
      - a wider ceiling under the switch, about 10,000 frames, which is arbitrary since a VM's own drops have no upper
        bound, so a busier runner goes red again, and which proves little that wide;
      - subtracting a baseline, the device's own underruns over a stall-free stretch first, which keeps a ceiling on CI
        but stays noisy, since a VM's drops do not come at a steady rate;
      - leaving it, a red that says nothing of the change under it, as decision 91 found for the browser leg.
    - **The rule:**
      - `KAMA_AUDIO_OUTPUT_VIRTUAL=1`, decision 79's switch, also leaves out the 3,000-frame ceiling. At least one
        underrun of at least one frame, and `played − missed = asked`, which catches a count in the wrong units on any
        device, still run on every push;
      - under the switch, where the OS counts underruns, the case prints the count and says the ceiling was left out.
        The gate prints the skip, and fails if a case that passed never said so;
      - a refusal names the device's rate and period and what the stop before the stalls missed, so CI's annotation
        reads alone, without the job's whole log, which needs a signed-in request;
      - the rule is held on every native leg by a case on crafted counts, and the gate's guard on crafted logs;
      - the ceiling is held on this Mac's real output at its full suite.
    - **Why:** a test asserts what its environment can guarantee. It is the production answer for this one bound, not a
      stopgap: the count's ceiling is a property of a real device's clock, which no virtual output in a VM has.

94. **Decided on 2026-12-13: on Firefox's mock output, the page route leaves out its two checks that take the page's
    seconds as the audio's** (AUD-29; decisions 81 and 91; RESEARCH.md § 20.4). Decision 91's first two runs on CI,
    `f49f836` and `a11d65c`, were red on the macOS runner in Firefox's page route on its mock, debug and release:
    - the stalled case's catch-up within a second, in 4 runs of 4, the browser's own clock 0.42 to 0.53 s after the
      case's two seconds;
    - the handed-back case's 100 posts a second, in 1 of 4;
    - the close case after them, "kept -2000 more of its audio objects", in 3 of 4, not yet explained.

    Firefox's mock renders 10 ms, then sleeps a fixed 10 ms, and never reads the wall clock (its `MockCubeb.cpp`), so
    its clock runs at what the machine leaves of real time: 0.64 to 0.81 on this Mac, about 0.2 to 0.3 on the runner.
    Chrome's fake output schedules each read against the wall clock, and passed every case on the runner.
    - **The owner** took "Skip 2 checks on mock (Rec.)" over three others:
      - both checks rewritten on the browser's own clock, as the Web Platform Tests' Web Audio cases avoid the wall
        clock on a live context: more work, each new check red first, and the mock's 10 ms bursts may ask more;
      - Firefox back on real output on CI, whose virtual device stalled its render in 3 of the 5 reds before
        decision 91;
      - Firefox's page route off CI, a stopgap that drops more than the two checks.
    - **The rule:**
      - under `KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1`, in Firefox, the handed-back case's 100 posts a second and the stalled
        case's catch-up within a second are left out by name, each case saying so, as decision 91 leaves the latency
        out. Every other check of both cases still runs;
      - on the mock the stalled case holds instead that, reading again, the page's `currentTime` moves past the one
        before the second unread: the page read what waited;
      - the gate prints each skip, and fails a Firefox run whose case passed and never said so, or a run that left one
        out on real output or in another browser (`mockSkip`, held to crafted logs);
      - Chrome's fake output holds both checks on every push, and this Mac's full suite holds them in Firefox on real
        output;
      - the close case's failure names the page's count of audio objects when it began and after, so the next red
        says what the -2000 is.
    - **Why:** decision 91's rule, a check a fake output cannot answer is left out by name, holds here: the mock's
      clock is not real time, and these two checks take a second of the page's as a second of audio. It is the
      production answer for these two checks, as decision 91's is for the latency.
95. **Decided on 2026-12-13: a worklet's instance carries none of the program's files; kama is asked to leave them out
    (KAUD-21), and until then the program names its files by group, the gate refuses an instance that carries them,
    and the processor reports an instance that waits at its start** (AUD-29's step 5; decisions 74 and 75;
    RESEARCH.md § 21). `examples/loop` on the page route played in debug and was silent in release, its context
    running and its far side never made. kama packs a build's files (the root's `assets`, a chosen value's, every
    dependency's `preloadFiles`) into its worklet build too, with emscripten's data loader, which fetches
    `<name>.data` before the module may start. A worklet has no `fetch`:
    - in release the loader's run dependency is never removed, so the instance's factory never settles, without a word;
    - in debug, emcc's assertions-only pre-js, which kama copies, empties `Module.preRun` in a worklet, the loader's
      task with it, so the instance starts with none of the files.

    The program cannot keep them out: an adopting entry refuses `assets`, and a dependency's `preloadFiles` join every
    build (kyoten's engine packs its content so).
    - **The owner** took "Gap + guards (Rec.)" over two others:
      - the gap filed and the page route's loop parked until kama's fix, a release instance still hanging silently
        meanwhile;
      - the processor handing the factory an empty preloaded package (`getPreloadedPackage`), working today for every
        program, kyoten's engine included, but leaning on the shape of emscripten's loader, and leaving each packed
        file present and empty where it should be absent: a stopgap.
    - **The rule:**
      - KAUD-21 asks kama to leave every packed file out of a worklet build, or to let a target say its builds ship
        none; kama chooses. *It leaves them out since 0.9.1186 (KR-528), and with the pin at 0.9.1232 (2026-12-28) the
        next point's groups are gone;*
      - until then `examples/loop` names its WAV in a `FILES` group (`LOOP_FILES`, the default, and `LOOP_NO_FILES`),
        none at its root, and the gate builds its instance as the player with none (`--select PART=LOOP_PLAYER --select
        FILES=LOOP_NO_FILES`); the tests already name theirs by target;
      - the gate fails any worklet instance it builds that carries emscripten's data loader (`packsNone`);
      - the processor passes the factory `monitorRunDependencies`: an instance that adds a run dependency waits on what
        a worklet cannot give it, and the open is lost as 6 at once, said in the console, so a program that hits this
        hears it rather than silence. An instance must start from its own bytes, as SINGLE_FILE builds it (decision 75);
      - `loop live` fails as soon as its context closes, its device lost, rather than at its patience.
    - **Why:** the root cause is kama's, and a program cannot work around a dependency's files, so the fix is asked of
      kama; the guards keep the package's own builds right and make the failure loud for every program meanwhile.
      Nothing changes in kyoten now: its page-route binding comes after kama's fix.

96. **Decided on 2026-12-13: `examples/loop`'s player is measured on both web routes, each held to its own record,
    and the page route's is the loop's headline** (AUD-29's step 6; decision 90; kyoten's web-and-native.md § Decided,
    items 1 and 5). Decision 90 measured "the example's player build" when the loop had one web build; since step 5 it
    has two, and both reach players:
    - the isolated route (`--target WASM`): one wasm and one JS, the worklet running the same module on shared memory,
      which needs the page served cross-origin isolated (COOP and COEP);
    - the page route (`--target WEB_PAGE`): no headers, the page's wasm and JS plus a second build of the render side,
      the worklet's instance, the two linked by messages and a buffer's samples copied across, so held on both sides.
    - **The owner** took "measure both, page route as the headline" (the owner: "Yes, measure both, page route as the
      headline"), over measuring either route alone: the page route alone leaves what a threaded program ships
      unwatched, and the isolated route alone gives a smaller number than most players download. On what a record is,
      the owner: "these 'limits' we use are typically just a way to detect when we grow and make sure we understand why
      and if it is a good trade off".
    - **The rule:**
      - `examples/loop/web-size.json` holds one record a route, each with its own history: the page route's measures
        the page's wasm and JS and the worklet's instance, which ships inside the page build's packed files and so is
        counted by name, and the isolated route's measures its wasm and JS; each file at brotli quality 11, without
        the page shell or the WAV;
      - the rows read `<n> KB, the loop's` from the page route's record, the isolated route's beside it, as what a
        threaded program ships instead;
      - a build above its record fails the gate, saying by how much, until the record is raised with its written reason,
        which is never refused; a build below it passes and asks for the record to be lowered, so the record keeps
        telling growth;
      - the player plays, as the cube's player draws: step 6 gives it a run that decodes the WAV, wires the loop and
        plays it on the platform's device, with no harness and no check. Until then the player refused both runs and
        its build carried none of the package's code: 15.3 KB on the isolated route and 13.5 KB on the page route,
        the worklet's instance alone 33.9 KB (release, emcc 7.0.4, measured on 2026-12-13);
      - the context's memory row says that the page route holds a buffer's samples twice.
    - **Why:** every kyoten game ships the page route, as its default single-threaded build and as a threaded game's
      fallback, so it is what a player downloads; the isolated route ships beside it in a threaded program and can grow
      on its own; and a record exists to tell growth, so each build a player gets has one.

97. **Decided on 2026-12-13: the loop's player takes `--volume`, and the gate runs it natively at volume 0 on every
    machine** (AUD-29's step 6; decisions 61, 79 and 96). Since decision 96 the player plays the loop on the platform's
    default output, which natively is the machine's speakers: 2.5 s of noise at the loop's gain. A browser has a fake
    output and the OS has none.
    - **The owner** first took running it only where the output is virtual, CI's runners, this Mac's suite saying it
      left the run out, then asked why it could not play silence, as the real-output leg does ("playing a silent sound
      vs playing ambient is still playing something right?"), and took that: "yes, add --volume and run it at 0
      everywhere". Turned down besides: playing it everywhere at its gain, noise while the owner works; building it and
      never running it, its native path untested; and an option playing to the null device, which the harness's live
      run already does, the player's own open of the default output then never run.
    - **The rule:**
      - `loop play [--volume <0 to 100>]`: the loop at its gain times the volume over 100, 100 by default, counted as
        mpv's `--volume` and ffplay's `-volume` are; any other value, or a `--volume` with none, is refused by name;
      - the run prints the gain its node holds, read back from the node, which the gate holds;
      - the gate runs the native player at volume 0 on every machine: the default output opened, the loop played to its
        end in silence, and closed, as the real-output leg writes silence (decision 61). A machine with no output skips
        it, saying so, only where the OS reports none, as that leg does;
      - on the web it runs once a route in each browser, at `--release` as a player gets it, on the fake outputs
        (decision 92), at volume 0 as well;
      - what the loop sounds like is held by the harness's live runs, frame for frame.
    - **Why:** the player's own path, the default output opened, played and closed, runs on every machine and is never
      heard, and a volume is a player's ordinary setting, not a test's.
98. **Decided on 2026-12-14: the loop's memory is held as a ratchet on every leg, and its times on each machine
    that has a record** (AUD-29's step 6; decisions 6, 90 and 96; FEATURES.md § Budget).
    - **What is measured:** `loop cost`, the harness's run, renders the loop offline 3 times for 20 s each, after 2
      untimed renders that let wasm's code tier up, and prints:
      - the render's median in ms of one core per second of audio;
      - the decode's, timed the same way;
      - the memory the context at the loop's options and the decoded buffer draw from a counted `AudioMemory`.
      Measured on the Mac (M4) at release: natively the render is 1.457 ms and the decode 0.025; on wasm under node at
      `-O3`, 2.06 and 0.03; at `-Oz`, a size-first program's level, the render is 5.44. The context draws 2,394,428 B
      natively and 2,340,496 B on wasm, beside the buffer's 384 KB.
    - **The owner** took "Memory held, times per machine (Rec.)" over holding memory and only printing times, and over
      holding nothing beyond the web code.
    - **The rule:**
      - memory is the same bytes on every run at a pointer width, so it is held as the web code is: one record a width,
        native and wasm32, written only by a tool with its reason. Above the record fails; below it passes and asks
        for the record to be lowered;
      - times are printed on every leg, and recorded for each reference machine, this Mac first. On a machine with a
        record, a median beyond a tolerance taken from the recorded runs' own spread fails; elsewhere, CI's shared
        runners among them, the times are printed only.
    - **Why:** a change in memory is growth to understand, which is what a record is for (the owner, decision 96:
      these limits "are typically just a way to detect when we grow and make sure we understand why"). A time differs
      from machine to machine and with load, so one number cannot hold everywhere. Chromium's and Firefox's
      performance systems keep a baseline per machine, with a threshold taken from that machine's noise.
    - **Amended on 2026-12-14: times are compared and warn, never fail.** While kama's suite ran beside the gate in a
      6-CPU container, the native render measured 1.57 to 1.84 ms against a recorded 1.466, and wasm 2.36 against
      2.07, over the record on every retry with nothing wrong in the code. Real time equalled user time: the thread was
      not waiting but ran slower on the M4's performance cores it shared, so timing CPU time would not help. Offered
      compare and warn, holding only when quiet, or holding as decided, the owner asked: "This is just an informational
      type gate correct? not something that we want to fail anything. It is an arbitrary gate? Is that what option 1
      fixes?" Yes. On a machine with a record a time is compared with its band; over it prints `warn` with the machine's
      load and passes, so a slower render shows in every run's output. A named machine the record lacks warns, and an
      unnamed one is noted. Memory stays held, and a broken measurement still fails: a run that never said its times, a
      time of nothing, or a record that cannot be read. Turned down: holding times only when the machine is quiet, which
      needs a calibration timed in the same run, new work with its own noise (a build's load of 8 left the times as they
      were, where a suite's load of 7 slowed them 20 %); and holding them as decided, which leaves this Mac's gate red
      whenever kama's suite runs. Peers hold times only on dedicated, quiet benchmark machines.
    - **Made precise on building AUD-45 (2026-12-16): the render's CPU work held as the instructions it executes,**
      which no load moves, so a rise fails until it is written down, as memory's does, where a time only warns:
      - **What is counted:** the harness's `loop count <seconds>` renders the loop once, untimed, and the gate runs it
        under Valgrind's cachegrind (`--cache-sim=no`) at 2 s and at 4 s, three times each. Each run's difference over
        the 2 s between them is the render's instructions a second of audio, so what a run costs once (the program's
        start, the WAV's decode, the context's make) falls out, and no function's name is needed to find the render.
        Measured in a Linux container on the Mac: 12,268,552 a second, the same to the instruction on every run, and a
        single count more a quantum, 1,125 a second, failed it.
      - **A count is a toolchain's:** the processor's architecture, clang's version, glibc's version and Valgrind's,
        since another compiler or C library makes another program. It is held to the record's last entry on its own
        toolchain, as a web build is to its emcc's: the median of the entry's 3 runs give or take three times their
        spread, which is none where the count is exact. The versions leave out Ubuntu's package revision, so an image's
        security update that moves no count fails nothing, and one that moves it fails as a rise.
      - **Why CI's runners agree:** on x86-64, Valgrind answers the guest's CPUID with one processor's, Intel's Core
        i7-4910MQ with AVX2, on any host that has AVX2, so glibc's `memcpy` and `memset` are the same routines on an AMD
        runner as on an Intel one (read at source, Valgrind 3.22.0's `VEX/priv/guest_amd64_helpers.c`,
        `amd64g_dirtyhelper_CPUID_avx2`).
      - **Where:** Valgrind runs on Linux, not on macOS on Apple silicon or on Windows, whose gates skip the leg, saying
        so. CI's Linux job sets `KAMA_AUDIO_INSTRUCTIONS=1`, so a missing Valgrind or a toolchain the record lacks fails
        there; elsewhere each warns. Its first count is recorded from that job's own run, its gate printing the
        toolchain and the count.
      - **Turned down:** callgrind's `--toggle-collect` on the render's function, which needs the C's mangled name and
        loses the function to inlining at `-O3`; counting the commit before in the same job, as `iai-callgrind` can,
        which keeps no record and so can ask for no written reason; and a tolerance in percent, since the count is
        exact and any rise is the code's.
      - **Peers:** the Rust compiler's performance suite holds instructions as its primary measure, and `iai-callgrind`
        gives Rust benchmarks the same count in CI.
99. **Decided on 2026-12-14: AUD-29 records the loop's costs as measured, with their causes, and two rows fix them**
    (AUD-29's step 6; decisions 6, 9, 37 and 98).
    - **What the profile found** (sampled natively at release over renders of 200 s), of the render's 1.46 ms a
      second:
      - 31 % is two walks every quantum over all 1,024 declared node slots, though the loop holds 2 nodes: one stages
        the snapshot (20 %) and one settles automation (11 %);
      - 28 % is the offline render copying each sample into its output through two checked calls, `blockAt` and
        `write`. A real-time device already reads the destination's block through one pointer;
      - 28 % is the buffer player, and the rest the mix and the gain.
      With 8 slots instead of 1,024 the render is 1.02 ms and the context draws 414 KB instead of 2.39 MB. Its tables
      are sized to the declared capacities, as decision 6 has them.
    - **The owner,** asked whether to fix them first: "I assume option 1 is to record rows to fix this? it does sound
      like we need to address it". Yes: AUD-43 and AUD-44 fix them, first in NEXT. Turned down: fixing both inside
      AUD-29 first, which holds its *Done* on engine work outside the slice, and noting them with nothing scheduled.
    - **Why:** AUD-29's *Done* is that its costs are measured. Once each fix lands, the ratchets show the drop and ask
      for it to be recorded.
    - **Made precise on building AUD-43's walks (2026-12-16):**
      - `SlotArray` lists what it holds, in its slots' own block, so it is still drawn once: each slot keeps its place
        in the list and each place the slot listed there, two 32-bit fields, 8 bytes a slot. A put lists its slot last
        and a removal moves the last into the place it empties, as EnTT's sparse set and Rust's `slotmap`'s dense map
        do. `idHeldAt(position:)` walks it. Every slot array pays the 8 bytes, the buffers' views among them, where
        nothing walks them yet: one type, not a second for the walked.
      - The engine's two walks a quantum, automation settled and the snapshot staged, walk that list, and so does the
        far side's post for the rows that changed, on the page route.
      - **A freed slot's snapshot row is no longer rewritten.** It keeps its last node's row, whose id no node has
        again, since a slot comes back at the next generation (decision 34). Every reader already reads a row only
        for the node it names, so it reads as none, in place and on the page. Rejected: clearing the row in each of
        the triple buffer's three copies as that copy comes round, a per-copy record of pending rows that no reader
        needs.
      - The walks are counted, the engine's through the offline context's test seam and the far side's through
        `ManualDevice.farWalked()`, and the cases hold the counts exactly, so a walk over the declared slots or one left
        out shows.
      - **Not walked by the list yet:** the lifetime walk and the order's search still pass over the declared slots,
        each only in a quantum that changes the graph (a release, a released source's end, a make, a connection),
        never in a quantum that does not. Moving them changes the order freed nodes are reported in and the order
        independent branches render, so it is its own change, measured first.
    - **Made precise on building AUD-44 (2026-12-16):** the offline render reads the destination's block once a
      quantum through `outputBlock()`, as a device does, which clears a silent or muted destination's block first, and
      copies each channel's run with kama's `copyElements`, one `memcpy` in debug as in release, with its range checked
      once a channel. The state copies it (`copyBlockInto`), so the raw pointer stays in an `unsafe fn` and `update()`
      stays the program's safe call. The sample-at-a-time read, `blockAt`, is gone, its only reader this copy. Peers,
      read at their source: Chromium's offline destination copies each channel's quantum as one span copy
      (`OfflineAudioDestinationHandler::DoOfflineRendering`), and Firefox's as one `PodCopy`, or a scaled copy when the
      block carries a volume (`OfflineDestinationNodeEngine::ProcessBlock`).
100. **Decided on 2026-12-14: the loader that picks a web route is built in AUD-29, before its *Done*** (AUD-29; AUD-7;
     decision 12; kyoten's web-and-native.md § Decided, item 5).
     - **What was found:** AUD-29 lists "both web routes and the loader", and decision 12 has the loader pick a route at
       start by `crossOriginIsolated`. Both routes are built (steps 4 and 5), but each plays only when a page loads its
       build by name, and no page picks. A page served without the headers that loads the isolated build plays nothing.
     - **The owner** took "Build it in AUD-29 (Rec.)". Turned down: closing AUD-29 with a new row for the loader, to be
       built when a program first ships both builds (kyoten's KYR-15).
     - **The rule:**
       - `examples/loop`'s page checks `crossOriginIsolated` at start, and loads the isolated build
         (`--target WASM`) or the page build (`--target WEB_PAGE`);
       - the gate serves the same folder twice, with COOP and COEP and without them, in Firefox and Chrome for Testing,
         and holds that each served page picked its route and played;
       - the package ships that page as what a program copies until kama builds both artifacts (KAUD-5), as decision
         12 has it.
     - **Why:**
       - decision 12 decided it, and nothing since moved it;
       - kyoten's loader does the same for a whole game, picking a threaded build or its single-threaded one, so the
         package's page is the same pattern for a program on its own;
       - Godot 4, by contrast, ships a threaded and a `_nothreads` template, an export takes one, and a threaded
         export's page refuses to start where the page is not isolated, with nothing to fall back on (RESEARCH.md
         § 22).
     - **Made precise on building it (2026-12-14):**
       - the page is `examples/loop/site/index.html`, served beside its two builds' folders, `isolated/` and `page/`;
       - every file a build fetches is located in its route's folder (`Module.locateFile`), since emscripten fetches a
         build's packed files relative to the page and not to its script;
       - the program's arguments are the page's query, as `kama run` passes them, and `play` with none;
       - the gate serves it with a tool of the package's own, `tools/route-page.mjs`, in `kama run`'s runner's shape,
         since `kama run` serves only its own build's folder and isolates it by its memory alone.
101. **Decided on 2026-12-14: a device's errors are reported on the context with their cause, built in AUD-29 before
     its *Done*** (AUD-29; decisions 15 and 57).
     - **What was found:** when the output device fails (a Bluetooth device drops, headphones are unplugged with
       nowhere to fall back, the OS's audio service restarts), the context's `state()` reads `Suspended` or `Closed`
       at the next update, on every leg, so the program sees that it stopped and never why. Two sources of the cause
       are not wired:
       - on the web, Web Audio 1.1's `AudioContext.onerror`, in Chrome since 128 and not in Firefox
         (RESEARCH.md § 7.2's table);
       - natively, miniaudio's notification callback, which tells of a stop, a reroute to a new default device and an
         interruption; the package's seam does not hook it.

       Wwise's `RegisterAudioDeviceStatusCallback` and FMOD's device and error system callbacks each report a device's
       status with its cause.
     - **The owner** took "Build it in AUD-29 (Rec.)". Turned down: closing AUD-29 with a lost device shown in
       `state()` alone, and a new row adding the cause before AUD-30's first part.
     - **The rule:**
       - the web device listens for `onerror` where the browser has it;
       - the native device hooks miniaudio's notifications;
       - the context reports each with its cause, as events in order, the shape asked on the way (below);
       - it is tested natively with a fake device and in Chrome with a dispatched `error` event.
     - **Why:** AUD-29 lists device errors "reported where the platform has it", and decision 15 has `onerror` used
       where present and reported on the context.
     - **The report's shape, asked on the way** (RESEARCH.md § 22, each read at its source):
       - **What the platforms give:**
         - Web Audio 1.1's `error` is a plain `Event` with no cause, and leaves the context suspended. Chromium, which
           alone has it, fires it also when the default device is lost, then plays on the new default, still running.
         - miniaudio tells of `stopped`, `rerouted` (to a new default, still playing) and interruptions.
         - Peers: FMOD calls its device and error callbacks from its own `System::update`; Wwise calls one on its
           audio thread with the device, `Initialization`, `Removal` or `SystemRemoval`, and a result.
       - **The owner** took "Events in order (Rec.)". Turned down: the latest error alone with a count, read like
         `state()`, where a reroute and a loss in one frame would read as the loss.
       - **The rule** (decision 9 already puts errors on the way back, polled in `update()`, with no call into the
         program):
         - each device event is kept in order with its kind and its time on kama's monotonic clock:
           - `Failed`: the web's `error` that leaves the context suspended, or a device that would not start;
           - `Lost`: the device stopped, the program not having asked (miniaudio's `stopped`);
           - `Rerouted`: moved to a new default output and still playing (miniaudio's `rerouted`, and the web's
             `error` that leaves the context running);
         - the events are held in a declared ring, `deviceEventCapacity`, 8 by default; one past it is counted as
           dropped, and never waits;
         - `update()` reads them, and the context answers those it read, oldest first, as it reads a source's end;
         - `state()` reads `Suspended` or `Closed` as it does today;
         - an interruption is not an error: it shows in the state, as Web Audio's `"interrupted"` does.
     - **Made precise on building it (2026-12-14):** a reroute or an `error` on a device the program has stopped, or
       not yet started, is `Rerouted`, not `Failed`: nothing it asked to play has stopped, and the device plays at its
       next start. `Failed` is a device the program started left stopped. On the web the state an `error` left is read
       once the task that fired it has ended, since Chromium sets it after the event's dispatch. A device started
       before the page's first gesture is held stopped by the browser, so an `error` then reads `Failed`, though the
       gesture would run it; no page can tell the two apart.
102. **Decided on 2026-12-14: a second thread's start is held to its own bound, and the 5 s window counts from it**
     (the gate; `tests/src/crossing.kama`).
     - **What was found:** the command ring's crossing, a million commands to a second thread, gives up when the other
       thread's count stays still for 5 s, so a broken ring fails instead of hanging the gate. Twice on GitHub's
       Windows runner (on `513ff44`, 2026-12-13, and `a4db3d5`) the other thread had reported 0 seen when the 5 s ran
       out, while the producer checked every 82 ms or less: the thread was made and not yet run. A late start read as
       a ring that never delivers.
     - **The owner** took "Separate start bound (Rec.)". Turned down: a 30 s window for everything, where a real stall
       takes 30 s to fail and a start past it still reads as one; and leaving it, with a red of these words taken as
       the runner's.
     - **The rule:**
       - the consumer says it has started at its first call; the window, 5 s, counts from when the producer sees that,
         and holds a started ring exactly as before;
       - the start has its own bound, 60 s, failing in its own words: "the second thread never started in 60000 ms";
       - a stall's words say how long the start took.
     - **Why:** a late start and a stall are two causes, and each fails in its own words; neither bound is loosened
       for the other. The triple buffer's and the real-time context's second-thread cases hold their whole run to
       20 s, which a late start eats into; neither has gone red, and each moves to the same bound if one does.
103. **Decided on 2026-12-16: the upper tier's voice is a value id safe when stale, a limit steals the lowest priority
     then the quietest, a context holds 64 voices, and a sound's variations never repeat the last** (AUD-30's first
     part; decisions 2, 3, 4, 6, 10 and 62; RESEARCH.md § 23).
     - **What was asked:** AUD-30's questions that its first part cannot be laid out without (ROADMAP_DETAIL.md §
       AUD-30): what a program holds for a playing voice, which voice goes at a limit, how many voices by default, and
       how a sound picks among its variations. Each was put with how it works and what FMOD, Unreal, Unity, Godot and
       miniaudio do, read at their pages and source (§ 23). Wwise's could not be read: audiokinetic.com refused every
       fetch.
     - **The owner took each recommendation:**
       - **"A value id, safe when stale":** `play` returns a `Voice`, a slot index and a generation, as Godot's
         `play_stream` id is. A program copies it or ignores it, and dropping it never stops the sound, so a one-shot
         asks nothing more of the program, as Unreal's `PlaySoundAtLocation` and Unity's `PlayOneShot` return nothing
         and FMOD's instance may be released as soon as it starts. A call on a voice that ended or was stolen returns
         an error and never reaches another voice, as FMOD's `ERR_INVALID_HANDLE` does. It is plain data, so kyoten
         keeps it in a component. A voice's own nodes stay the lower tier's counted resources (decision 4), held by the
         context's voices, not by the program. Turned down: a `Voice` that is itself a counted resource, which adds a
         count a voice, is not plain data, and still needs a generation once its voice is stolen; and no handle, fire
         and forget only, where a looping or moving sound could not be stopped or moved.
       - **"Lowest priority, then quietest":** each sound has a priority, 0 the most important to 256, 128 by default,
         as FMOD's Core API and Unity have. At a limit the voice of the lowest priority goes, and among equals the
         quietest as heard, its gain times its bus's times its distance attenuation, which `update()` computes
         (decision 10). A sound may choose oldest, farthest, quietest or refusing the new voice instead. So the
         Priority row joins this part. Turned down as the default: farthest then oldest (Unreal 5.0's), which ignores
         loudness; oldest (Godot's player), which can cut a loud near sound for a faint one; and refusing the new
         voice (Godot's polyphonic stream, FMOD's None), which leaves every refusal to the game.
       - **"64 voices, no per-sound limit":** the context's declared voice capacity is 64 by default (decision 6), FMOD
         Core's real voices and AUD-30's Done, and a sound limits itself only when the program says so, as FMOD's buses
         allow any number by default. Turned down: 16 a sound (Unreal 5.0's), which cuts a sound the program never
         meant to limit; and 32 voices (Unity's), half the Done's.
       - **"Random, never the last twice":** a weighted random pick that leaves out the variation played last, Godot's
         default and FMOD's shuffle. Shuffle, every variation before any repeats (Unreal's and Unity's), and sequential
         are the other modes. A sound's random pitch, in cents, and volume, in dB, default to none. Turned down as the
         default: shuffle, which waits for every variation before any repeats, so a sound of two alternates them
         strictly; and plain random, which can play one footstep twice running.
     - **Why:** where the peers agree each takes their shipped default, and where they differ the choice that leaves
       the game least to handle; none limits what a later rung adds, since virtual voices, cooldown, sends and the rest
       of AUD-30's second part join as options on the same sound and voice.
     - **Made precise the same day (decision 104):** a `Voice` is a value id for the general reason above, a voice
       ending or stolen without the program, so a handle to it must answer "gone" safely wherever it is kept. That kyoten
       keeps one in a component is kyoten's binding, not the reason.
     - **Amended on 2026-12-26 by the owner: a voice is weighed through its bus's sends, the sum of every path** ("Sum
       of the paths (Recommended)"). It came up at AUD-30 step 6a (decision 133): its pre-fader send's case was red, a
       voice on a bus at 0 sending before its level into a reverb's return weighed 0 by the dry path alone, under the
       −57 dB a voice is made real from, so it was never rendered and never heard through the send, the usual setup for
       a sound heard only wet; and a post-fader send into a return louder than the bus's parents ranked its voices too
       quiet. Put with what the peers do at run time (`.scratch/aud30-mix/peers/<peer>/audibility-*.txt`): FMOD's Core
       counts "the effect of any DSP sends and returns, including the send volume" in a channel's audibility, through
       its channel groups, and an effect reports "linear_gain" for its direct path and "linear_gain_additive … for
       parallel signal paths" for virtualization, so parallel paths add; Unity and Unreal document a product of gain
       stages and say nothing of sends; Wwise's pages refused the fetch. So a bus's weight is the sum of every path from
       it to the destination: its level times its parent's weight, the master's its level alone, plus each send's level
       times its return's weight, and times the bus's level for a send after it, pre-fader and after-an-effect sends
       taken before the level. Each is read as last set, and worked once for each change of the mixer's mix (a bus's or
       a send's level set, a send added or removed), so a walk through a bus many paths reach works it once and a voice
       read between changes reads it; with no sends it is the dry path's figure, bit for bit. A sum never weighs a voice
       too quiet, so one heard only through a send is never lost; a reverb's output adds to the dry path by power, so it
       weighs two equal paths up to 3 dB high, erring toward keeping a voice real. Turned down: the loudest path, which
       weighs two paths heard at once up to 6 dB low; and the dry path alone, which never renders a voice heard only
       through a send.
     - **Amended on 2026-12-27 by the owner, at AUD-30 step 6b: a voice is weighed at no less than what its bus's keys
       lower** ("Keep it (Recommended)", asked once built). A key (decision 133) is never heard, so it adds nothing to the sum above. But a
       voice heard nowhere, on a bus at 0 keying the music before its level, then weighs nothing, is under the −57 dB a
       voice is made real from, is never rendered, and the music is never lowered: the trigger a sidechain is set up
       with when the trigger itself is not wanted. So a bus's weight is the larger of what it is heard at and the
       loudest of its keys, each the weight of the bus it lowers times the key's level, and times the bus's level for a
       key after it; those two count up to 1, since they are how hard a compressor is driven, not how loud anything is.
       A bus heard as loud as what it lowers weighs what it did. Turned down: a key adding nothing at all, which breaks
       the case above; and a key summed as a send is, which would rank a voice's bus at 1 keying music at 1 6 dB over an
       equal sound.
104. **Decided on 2026-12-16: a `Mixer` owns its context and runs the upper tier in its one `update()`, an emitter is a
     counted resource, a voice stopped or stolen fades over 10 ms, and levels are linear gains with dB beside them**
     (AUD-30's first part; decisions 2, 4, 6, 10 and 103; RESEARCH.md § 23).
     - **What was asked:** laying out the first part found four questions of the API decision 103 left open: what holds
       the voices, buses and emitters and runs them each frame; how a program holds an emitter; how a voice cut short
       ends; and what unit a level is in. Each was put with how it works and what the peers do, read at their source:
       Godot's audio server at `ca637b8` (`servers/audio/audio_server.cpp`), miniaudio 0.11.26, FMOD Core's manual,
       Wwise's 2017.2 SDK headers, and Unreal 5.0's `SoundConcurrencySettings`.
     - **"A Mixer owning its context":** `audio::sound::Mixer.make(context:, options:)` takes either context by `give`.
       Its `update()` runs the context's, reads which voices ended, then steals, places and turns the frame's plays into
       commands stamped from that update (decision 10). `context()` reaches the graph for a program that also wires
       nodes. So a frame is one call, as FMOD Studio's system owns its Core system and takes one `update()`, and
       miniaudio's `ma_engine` owns its node graph and, by default, its device. Turned down: a `Mixer` handed the context
       at each update, which owns nothing but asks two calls in order, a missed or reversed one playing the frame's
       sounds a frame late.
     - **"Counted resource" for an emitter, asked twice.** First proposed as a value id removed explicitly, as Wwise's
       game objects are, for kyoten's components' sake. The owner: "I assume option 1 is the production grade solution?
       This is also a kyoten question and not just a general audio question right? We always want to lean on the general
       purpose library being general enough for other engiens and kyoten can be specific for it's purpose." Asked again
       on decision 4's own reasons, the owner took the counted resource:
       - an `Emitter` is made from a mixer and owned by the program, as a node is; copies share it and the last drop frees
         its slot, so it cannot leak and needs no remove call. A voice still playing on it holds where it last was;
       - its table is a declared capacity, and a make past it returns an error (decision 6);
       - turned down: a value id removed explicitly, which holds a forgotten emitter's slot until the mixer drops; and
         no emitter, FMOD's 3D attributes on each instance, which leaves a moving thing's every voice to the program and
         drops decision 3's word;
       - **by the same reasons a `Bus` and a `Sound` are counted resources:** each is long-lived, made and owned by the
         program, and a `Sound` holds its variations' `AudioBuffer`s. The master bus is the mixer's own;
       - how kyoten binds an emitter, a component holding it or kyoten's own table, is kyoten's (KYR-15).
     - **"10 ms fade, per sound":** a voice the program stops or a limit steals ramps its gain linearly to 0 over 10 ms,
       then its source stops, so its output never steps to silence, a click. A sound may set its own fade, 0 included.
       Its slot is free at once for the voice that took it; its nodes play out the fade, so a context's node capacity
       covers the voices fading as well as the playing. Godot fades a stopped voice over one 512-frame mix step, 10.7 ms
       at 48 kHz, and FMOD Core ramps a volume change "to avoid a pop" by default. Turned down: a cut, with a fade on
       request, Unreal's `voice_steal_release_time` of 0 and miniaudio's `ma_sound_stop`.
     - **"Linear gain, with dB helpers":** a sound's and a bus's level is `gain`, linear, 1 unchanged and 0 silence, as
       the graph's `GainNode` is, with conversions from dB and back beside it; the random spread stays ±dB (decision
       103). FMOD Core's `setVolume` is "Units: Linear… Default: 1", Wwise's API takes "a multiplier where 0 means
       silence and 1 means no change", and miniaudio's `ma_sound_set_volume` is linear with `ma_volume_db_to_linear`
       beside it; dB is the authoring tools' unit, and Godot's. Turned down: dB throughout the upper tier, where a
       program using both tiers converts between them.
     - **Why:** each is the general answer for any program, the package's own rules applied: one call a frame owns what
       it drives, as the peers' upper tiers own their lower; what a program makes and owns is a counted resource
       (decision 4), a voice excepted because it ends without the program; a cut is a defect, not a choice; and one
       unit runs through both tiers.
105. **Decided on 2026-12-16: a node's parameters past its own two come from a pool the context declares, two at a
     time in chunks a node chains** (AUD-30's first part, building `PannerNode`; decisions 6, 34, 40 and 41).
     - **The problem.** Every node slot has room for exactly two parameters (`PARAMETERS`, a gain's one and a buffer
       source's two), drawn with the context. A `PannerNode` has six, its position and orientation, and the listener
       nine; later a biquad has four, a compressor five, and a program's own worklet node any number (decision 11).
       Measured at `586cd5a` with the stride raised: each parameter's room is 48 bytes a slot, a list head and a state
       on each side, so a node row is 1,733 bytes at six, up from 1,541, and 1,877 at nine, before the snapshot carries
       the values. At the default 1,024 rows that is 197 KB (8 %) or 344 KB (14 %) more in every context, gains and
       sources included.
     - **The peers:** Chromium and WebKit allocate each node's parameters on the heap at its make. Game middleware
       declares its memory up front: FMOD's `Memory_Initialize` takes "a user supplied memory buffer with a fixed size",
       and Wwise 2017.2's init settings carry `uDefaultPoolSize`, "Size of the default memory pool, in bytes".
     - **The owner** asked, of the pool: "can that be calculated up front at build time? Is that the production answer?"
       Told yes, with one correction (below), the owner took "Declared pool, chunks of two". Turned down: every slot
       widened to six, where every node row pays for a panner's parameters and a worklet node still needs a pool; and a
       table of panners, where each later kind with more than two adds a table and a capacity of its own.
     - **The rule:**
       - a node's first two parameters stay in its own row, as now, so no gain or source changes;
       - the rest come from `parameterCapacity`, a declared capacity of both contexts' options, 512 by default (a
         panner's four for each of 128 panners; 1,280 since decision 106), drawn once at the make and never grown
         (decision 6);
       - the pool hands them out in chunks of two, a node's chunks chained from its row, so any free chunk serves any
         node and the pool never fragments: N nodes of a kind need N × ⌈(count − 2) / 2⌉ chunks, always enough. That is
         the correction: nodes taking runs of different lengths from one pool would fragment it, and a program's
         computed number could be refused;
       - the program side picks a node's chunks at its make, as it picks its slot, and sends them with the make; they
         go back with its row, when the way back reports it freed (decisions 9 and 34);
       - a make the pool has no room for is `TooManyParameters`, changing nothing;
       - the listener's nine are the context's own, past the pool, as the destination's slot is past the table's rows;
       - the `Mixer` checks its context's capacities against what its voices need at its make (decision 104).
     - **Why:** a footprint calculated up front holds for every node kind to come, a program's own among them, and a
       program pays for the parameters it uses, not for the widest node's in every row.
     - **Made precise the same day (decision 106):** a node's attributes are parameters from the pool too, so the
       default is 1,280, a panner's nine past its two for each of 128 panners, the reason kept.
106. **Decided on 2026-12-16: a node's attributes are parameters past its public ones, from decision 105's pool, the
     program setting them and never automating them** (AUD-30's first part, building `PannerNode`).
     - **The problem.** Besides its six parameters, Web Audio's panner has attributes a program sets and cannot
       automate: `panningModel`, `distanceModel`, `refDistance`, `maxDistance` and `rolloffFactor` (the cones come with
       their row), the distances doubles in the spec. Kept a row each, as the buffer source's loop attributes are (48
       bytes a row), every node row pays about 64 bytes more (4 %), the cost decision 105 turned down for parameters.
     - **The peers:** FMOD treats every DSP setting as a parameter (`DSP::setParameterFloat`, `Int`, `Bool` and `Data`)
       and takes its distances as floats (`ChannelControl::set3DMinMaxDistance(float mindistance, float maxdistance)`);
       Chromium keeps the spec's doubles.
     - **The owner** took "Parameters from the pool". Turned down: a row each, exact doubles on both sides, every node
       row 64 bytes more and more again with each later kind's attributes; and typed records in the pool, a chunk
       holding two parameters or one attribute record, every chunk 32 bytes to 40 and the automation's one array of
       parameters split in two.
     - **The rule:**
       - a node's attributes are parameters past its public ones, in the same pool, reset to their defaults at its make,
         set by a command of their own and never by a timeline, and no `AudioParam` answers them;
       - a getter answers the exact double the program set, which the program side keeps (a `[[current value]]` holds a
         float64 in the 16 bytes its float32 took with its padding), and the render computes with it rounded to a
         float32, as FMOD's are, the same on every leg;
       - a panner takes eleven parameters, two in its row and nine from the pool, so `parameterCapacity`'s default is
         1,280, 128 panners, as decision 105 had it for their four.
     - **Why:** what a node of one kind needs is paid by that kind alone, and every later kind's attributes fit the same
       pool with no new mechanism.
107. **Decided on 2026-12-16: a source stops with a fade that starts where its command lands, `stopWithFade(when:,
     fade:)`, and a voice's stop is it** (AUD-30's first part, step 2c; decisions 3, amended, 32, 33 and 104). Settled
     here under decision 3's amendment, for the owner to object to.
     - **The problem.** Decision 104 fades a stopped voice over 10 ms. Web Audio's way, a gain ramped to 0 from
       `currentTime` and a stop at the ramp's end, does not survive decision 33: calls wait for the next `update()`,
       and `currentTime` is the playhead the last update read, so the ramp reaches the audio side up to a program's
       frame and a callback after its time, and decision 32 takes a time already past at once. Measured on a copy of
       the package at 60 fps, three 256-frame callbacks a frame: a ramp from `currentTime` was due at frame 7,680 over
       480 and landed at 8,448, the gain stepping from 1 to 0 in one frame, a click; the same from `currentTime` plus
       1,024 frames faded smoothly, its biggest step 0.002. A margin measured from the playhead's movement would work
       until a frame stalled past it, and would hear every stop two frames late: a stopgap.
     - **The peers:** miniaudio's `ma_sound_stop_with_fade_in_pcm_frames` schedules the stop at the engine's current
       frame plus the fade and the fade before it (`third_party/miniaudio/miniaudio.h`, line 79060), the engine's time
       the audio thread's, read at the call. FMOD sends its calls through a command buffer (RESEARCH.md § 12), and its
       Studio API's stop that allows a fade-out starts the fade when its update processes the stop, from its
       documentation as generally known, not read at source here.
     - **The rule:**
       - a source's `stopWithFade(when:, fade:)`, beside Web Audio's `stop(when:)`, ramps its output, every channel,
         linearly to 0 over `fade` seconds from `when`, frame k of n at level × (n − k) / n worked in float64 and rounded
         once, then stops it, the `Stop` command carrying the fade's frames so both land in one quantum;
       - a fade already past when it lands starts at the quantum it lands in, whole, counted late unless at 0, "now";
         a stop at 0 is "now" too, never counted late, as a start at 0 is since 9588d07;
       - a fade landing on one under way takes over where it lands, from the level that one has reached, ramping to 0
         at its own end, so no stop ever steps up, even one called ahead of its time; one landing before an earlier
         fade has begun replaces it whole, from full level; a later stop replaces a fade's end as it replaces a stop,
         the fade's frames past it silent; a fade of 0 is a stop; its refusals are a stop's, and `Range` for a fade
         negative, not finite, past 2^51 frames or ending at or past them;
       - `Mixer.stop(voice:)` is its source's `stopWithFade(when: 0, fade:)` at its sound's fade. The voice is freed at
         once, its slot serving a new voice at its next generation, and its nodes, dropped, play out the fade on the
         audio side, as decision 104 has a stolen voice's do. A voice that ended, was stopped or names none answers
         the new `AudioError::VoiceGone`, never reaching the voice that took its slot (decision 103).
     - **Turned down, for a fade called ahead of its time while one is under way:** keeping the earlier fade beside the
       new one until the new one begins, which costs every node row 24 bytes more, and, where the earlier fade reaches
       0 first, still silences the sound where the earlier stop would have, which the later stop was to replace.
     - **Its cost:** a node row's record on the audio side takes three fields, 24 bytes, of which moving its two flags
       together gave 8 back, so a row is 16 bytes more, 1,573 natively and 1,545 on wasm32, and a context at the
       defaults 16,400 more.
     - **Why:** a fade the library starts where it lands is heard whole on every leg however late the program's frame,
       and it is the one call a voice system needs, the fade and the stop crossing together.

108. **Decided on 2026-12-18: a parameter's change from now starts where its command lands and replaces the parameter's
     later events, each parameter keeps a smoothing time for its sets, 0 by default, and Web Audio's timed calls keep
     Web Audio's rule** (AUD-47; decisions 3, amended, 32, 33, 42 and 107). The owner chose each, the first once
     answered whether it was the production answer ("is that the production answer?").
     - **The problem.** Decision 33 holds every call until the next `update()`, and `currentTime()` is the playhead the
       last update read, so a time worked from it lands about a program's frame and a callback late, 768 frames in
       decision 107's measurement; decision 32 renders a late event as if it had landed on time. So a ramp from now
       steps to its end, `setTargetAtTime(v, currentTime, 0.005)` renders about 96 % of its step at once at 16.7 ms
       late, `cancelAndHoldAtTime(currentTime)` holds a value already rendered past, and a value set each frame steps at
       the frame rate. Decision 107 fixed this for a source's stop alone.
     - **The peers** (RESEARCH.md § 12.3): Unreal's `AdjustVolume` and `FadeOut` take a duration and interpolate from
       the volume the sound has; miniaudio's fades start at "now" as its mixing thread reads it, from the volume the
       sound has; FMOD Studio's stop with a fade-out and its parameters' seek speed start where its update takes them,
       FMOD Core ramps a volume change by default and keeps `addFadePoint` at absolute DSP-clock times for a
       sample-exact fade; Tone.js's `now()` is `currentTime` plus a 0.1 s lookAhead, and each of its ramps from a time
       first holds there and cuts every later event (`setRampPoint`).
     - **The rule:**
       - **a change from now takes a duration, never a time,** and the audio side starts it at the quantum its command
         lands in, from the value the parameter has there: a ramp, linear or exponential, to a value over a duration; a
         target approached with a time constant; and a hold. Their names are settled at the build, beside Web Audio's
         methods (decision 3, amended);
       - **it replaces the parameter's later events:** a hold at its landing frame cuts them, as Web Audio's
         `cancelAndHoldAtTime`, then its own event follows, so nothing is left for it to overlap, and it is refused only
         where any call is (a value out of range, a full backlog, a full pool);
       - **each parameter keeps a smoothing time,** in seconds, 0 by default so the lower tier is Web Audio's until a
         program sets it: `setValue`, Web Audio's value setter, then ramps linearly from the value where it lands to its
         value over that time, a change from now replacing the one before, so a level or a position set each frame
         glides without a step and without overshooting. The upper tier sets it on its gains and its panners' positions.
         A timed `setValueAtTime` keeps its time;
       - **Web Audio's timed calls keep Web Audio's rule** (decision 32): a call at a time means that time, and one that
         lands late renders as if it had landed on time, as the tests hold. So the one rule for a late event reads: a
         call carrying its own duration from now starts whole where it lands, decision 107's fade among them, and a call
         at a time is heard as at that time. What must land on an exact sample uses the timed calls;
       - **the landing frame comes back.** Decision 42 has both sides change a timeline by the same calls with the same
         frames, and a change from now's frame is the audio side's. A flush lands whole in one quantum (decision 33), so
         the audio side reports each flush's landing frame on the way back, and the program side places that flush's
         changes from now there once it reads it, until then counting them, and each later event of their parameters,
         as not yet begun, so it never counts fewer events than the audio side holds. Decision 32 planned the report for
         replay, and AUD-49's start frame reads it too.
     - **Turned down:** a fixed margin, "now" as `currentTime()` plus a lookAhead, as Tone.js's: nothing new on the audio
       side, but every change heard a margin late, and a frame that stalls past it steps again, the stopgap decision 107
       turned down; a change from now kept beside the later events, inserted by frame as Web Audio's own calls are,
       which the program side could not check against them at the call, its frame not yet known; and a late timed call
       shifted whole by its lateness, or moved to its landing time as Chromium's is, which changes Web Audio's result for
       a timed call, Chromium's form still stepping a ramp whose end has passed.
     - **Its cost** is measured at the build: a smoothing time on each side for each parameter, the report on the way
       back, and the program side's count of the changes not yet placed.
     - **Why:** a game's reaction is a target and a duration from where the audio thread takes it, as every engine read
       gives one, heard whole on every leg however late the program's frame; it lands, like theirs, up to a frame and a
       callback after its call, and the timed calls stay for what must land on an exact sample.
109. **Decided on 2026-12-18: a bus's level, the master's included, glides over a smoothing time of 10 ms by default,
     each bus able to set its own, 0 included** (AUD-30's step 5; decisions 103, 104 and 108; RESEARCH.md § 23.6).
     - **The problem.** A bus's level set while its voices play steps every voice on it at once, which clicks; decision
       108 gave each parameter a smoothing time, over which a set ramps from where its command lands, and left the
       lower tier's at 0, Web Audio's. The upper tier sets its own levels' default.
     - **The peers,** read at source: Godot ramps a player's volume over its 512-frame mix step, about 11 ms, but steps a
       bus's; Wwise ramps every voice and bus input across its audio frame, 1,024 samples, 21 ms; FMOD Core ramps a
       channel's and a group's volume, on by default, over 64 samples by an FMOD forum answer; miniaudio smooths nothing
       by default.
     - **The rule:** a bus's gain, the master's among them, takes a smoothing time of 10 ms at its make, the length of a
       stopped voice's fade (decision 104) and near Godot's step, so a 1 to 0 change does not tick and a change is
       heard whole within 10 ms. Sets every 16.7 ms, a frame at 60 fps, each finish their glide and hold until the
       next, a staircase with no step. A bus may set its own, 0 a step, for a deliberate cut.
     - **Turned down:** 21 ms, Wwise's frame, longer than a frame at 60 fps so a level moved each frame never holds,
       but every change, a duck among them, late by about 21 ms; and 0, miniaudio's and Godot's for a bus, a step heard
       at once, which leaves every glide to the game and clicks a fader moved each frame.
     - **Why:** a level changed while voices play is a fader, a duck or a mix moving, never meant as a click, and the
       peers that guard it take about one mix step; 10 ms is the package's one declick length, a stop's.
110. **Decided on 2026-12-18: the mixer moves the listener, each move applied at its next update and gliding over 10
     ms by default, and a steal weighs a voice's distance from where the listener was set** (AUD-30's step 6;
     decisions 2, 10, 103, 104, 108 and 109; RESEARCH.md § 23.7). The owner took the recommendation once asked whether
     it was the production answer and what the others do.
     - **The problem.** Every placed voice is heard from the context's one `AudioListener`. A listener moved each frame,
       a camera, steps every placed sound's pan and distance at the frame rate unless its moves glide (decision 108),
       and a full mixer's steal weighs each voice by its distance from it (decision 103), so whatever moves the listener
       must give both.
     - **The peers,** read at source: FMOD Studio's `setListenerAttributes`, called once a frame before its update,
       passes the listener to FMOD Core, whose `set3DListenerAttributes` tells Studio's users to call Studio's instead;
       miniaudio's engine moves its own (`ma_engine_listener_set_position`), its spatial gains smoothed over 8 ms; Wwise's
       listener is a game object, placed by the `SetPosition` an emitter takes; Unity's, Godot's and Unreal's hear from
       the camera unless a program says otherwise. None leaves the listener to its lower tier.
     - **The rule:**
       - **the mixer's own calls set the listener's position and its orientation,** forward and up, their names settled
         at the build: each records the move, refusing only a value not finite, and the next `update()` applies it to
         the context's `AudioListener`, before the context's update, so it lands in the flush that carries the frame's
         emitters' moves, as FMOD asks every orientation set before its update;
       - **its moves glide over a smoothing time of 10 ms by default,** decision 109's, which the mixer may set, 0 a
         step, for a cut;
       - **a steal weighs each voice's distance from the listener where it was set,** as it weighs a bus's level as set
         (step 5's second part);
       - **the context's `AudioListener` stays the lower tier's,** for a program's own panners, and its text says a
         program with a mixer moves the listener through the mixer, as FMOD Core's says of Studio: a program that moves
         it there directly moves what is heard, and the steal still weighs the mixer's record.
     - **Turned down:** the program moving the context's `AudioListener` itself, Web Audio's one way, the mixer giving
       its nine parameters a smoothing time at its make and the steal reading them as the last update rendered them: no
       new API, but the mixer setting the lower tier's state at its make, a steal weighing the listener a frame and its
       glide late, and no peer working so.
     - **Why:** what a game says is where its sounds are and where it hears from, and the tier that places the sounds
       places the listener, as every peer's upper tier does; it also leaves room for what grows past Web Audio's
       listener, such as FMOD's separate position for attenuation, a third-person camera panning from the camera and
       weighing distance from the character.

111. **Decided on 2026-12-18: the audio side reports the frame each source started on, and the mixer answers it for
     each voice** (AUD-30's step 7; decisions 10, 27, 32, 42, 89 and 104; RESEARCH.md § 23.8). The owner took the
     recommendation.
     - **The problem.** A play starts "now", at 0 (decision 32's call with no time of its own), in the first frame of
       the quantum its command lands in, which a device's run decides: nothing tells the program which frame that was.
       `examples/sfx`'s live runs, natively and on the web, must be held to its offline render as the loop's are
       (decision 89), and the loop's are held only because its one start is scheduled at a fixed frame; a scene of
       plays made "now" lands each a little differently each run, so nothing exact is there to hold.
     - **The peers,** read at source, each let a game read where a playing sound is: Unity's `AudioSource.timeSamples`,
       "to read current playback time … in samples"; FMOD Core's `Channel::getPosition`, "the current playback
       position", beside `ChannelControl::setDelay`'s sample-accurate start on the DSP clock; Wwise's
       `GetSourcePlayPosition`, its position "updated at every audio frame"; and miniaudio's
       `ma_sound_get_cursor_in_pcm_frames`. Web Audio has none: its sources say only that they ended.
     - **The rule:**
       - **the audio side sends a started event back,** beside `Ended`, carrying the frame the source began on, for a
         start at any time, so a program reads where each source started once the event is read, its name and form
         settled at the build;
       - **the mixer answers it for each voice,** none until the event is read;
       - **`examples/sfx`'s live runs rebuild their render offline from where each play started** and hold the live
         render to it bit-exact, natively and on the web, and its offline render, its plays at fixed updates, is held
         to its golden on every leg;
       - **the same frames measure how far ahead of the update's playhead each route lands a play,** the question
         AUD-30's layout left to be measured.
     - **Turned down:** plays scheduled at a time, Web Audio's `start(when)`, Unity's `PlayScheduled`, FMOD's `setDelay`
       and miniaudio's start time, which music's quantized starts (AUD-31) will need, but which would leave the plays a
       game makes "now" unexercised live and unmeasured; and a search of the live render for each update's quantum, a
       stopgap in the tests alone, ambiguous where plays overlap, which measures nothing a game can use.
     - **Why:** a game can read where its sounds are, which syncing a subtitle, a line or a beat to one needs, as every
       peer's can; and the example then holds, frame for frame, the plays a game makes.

112. **Decided on 2026-12-19: a hitched run holds its hitch on the wall clock and each play's lateness on the context's
     own** (AUD-30's step 7; decisions 89, 94 and 111; RESEARCH.md § 20.5). The owner took the recommendation, asking
     "what is the production grade answer? is that option 1?"; it is.
     - **The problem.** CI's macOS job on `df61a08` failed `sfx live --hitch 200` in Firefox, on the isolated route at
       release: "its latest play landed 4736 frames late, under the 4800 its frames that far apart make". The guard
       held the latest play to half the hitch, `hitch × 24` frames, which takes 200 ms of the wall clock as 9,600 of the
       context's frames. Firefox's mock output runs at what the machine leaves of real time (decision 94): about 0.25 on
       the runner, so a hitch of 200 ms is about 2,000 to 3,000 of its frames. Reproduced here at the runner's pace,
       under the utility QoS clamp, in 2 runs of 8, with the same words.
     - **What the hitch guarantees, read from the code and held on every run measured.** A cue is made once the
       playhead the update before settled has passed its scripted frame, and its play starts at or after the playhead
       its own update settles, so every play lands at least that update's step late: the frames the context's clock
       moved between the two updates, whatever its pace. 13 runs, every leg, each play of each.
     - **The rule:**
       - on the wall clock, the clock a game's frames run on: the frames that could make cues at least the hitch apart;
       - on the context's own clock: each play landed at least its update's step after its scripted frame;
       - the guard held first, in every live run, on crafted runs: one at a quarter of real time, its latest play
         4,736 frames late, taken; the same with every frame 10 ms apart, with its first two or its last two 199 ms
         apart, with none recorded, and with its first or last cue made a quantum before the playhead reached it, each
         refused.
     - **Turned down:** half the hitch kept, in frames at the context's measured pace, a smaller change that holds the
       latest play alone with a floor no derivation gives; and the floor left out on Firefox's mock by name, as
       decision 94 left two checks out, which holds nothing of the hitch in Firefox's leg.
     - **Why:** the guard then holds what the code guarantees on any output whatever its clock's pace, every play and
       not the latest alone, and refuses a hitch that did not take on the clock it is a hitch of. On Chrome's fake
       output and natively, at real time, each play is then held at least about 9,600 frames late, where the latest
       alone was held at 4,800.

113. **Decided on 2026-12-19: a source's playhead is read in seconds of its buffer from the snapshot, and a pause and a
     resume fade as a stop does, on the context's one clock** (AUD-49; decisions 3, 32, 33, 55, 104, 107 and 111;
     ROADMAP_DETAIL.md § AUD-49). The owner took the three recommendations, asking of the second and the third whether
     each is the production answer; each is.
     - **The problem.** The way back reports `Freed`, `Started`, `Ended` and `CurveDone`, and the snapshot no playhead.
       With loops, a rate's changes, its clamp and the loop's wrap, only the audio side knows where a source reads, and
       there is no pause. So virtual voices, a pause menu, a clip's playhead under varispeed and a progress bar cannot
       be built on the public API. A source's start frame is reported since decision 111, AUD-49's first item.
     - **The peers,** as generally known: miniaudio's `ma_sound_get_cursor_in_pcm_frames` and `_in_seconds`, and a
       stopped sound started again resuming from its cursor; FMOD's `Channel::getPosition`, in a unit the caller
       picks, and `setPaused`; Unity's `AudioSource.time` and `timeSamples`, and `Pause`; Godot's
       `get_playback_position` and `stream_paused`; Wwise's pause and resume actions, each with a fade time. Web Audio
       has neither: a page tracks `currentTime − when`, and pauses by stopping and making a source anew.
     - **The rule:**
       - **the playhead:** each buffer source's read position, as the audio side keeps it in its buffer's frames,
         published in its snapshot row at the quantum's first frame, the instant `currentTime()` names. A program reads
         it as `AudioBufferSourceNode.playbackPosition()` and `Mixer.position(voice:)`, in seconds of the buffer's time,
         the unit of `start`'s `offset`, `loopStart` and `duration`. It costs 8 bytes a row, 24 across the snapshot's
         three copies, and 8 more a row in each snapshot the page route posts;
       - **a pause:** `pause(when:, fade:)` and `resume(when:, fade:)` on a buffer source, built as `stopWithFade`. From
         where its command lands, or at `when`, 0 being now, its output ramps linearly to 0 over `fade`, the playhead
         moving through the fade. Then it holds: silent, its playhead still, its node kept, reporting no `Ended`. A
         resume ramps up from where the fade ended, so nothing is heard twice. The mixer's `pause(voice:)` and
         `resume(voice:)` take the sound's fade;
       - **one clock:** a stop at T ends a source at T, paused or not, reporting `Ended`. A `duration` given to `start`
         counts the buffer's audio played, so a pause holds it. A pause before `start` is `InvalidState`, as Web Audio
         refuses a `stop` before a `start`;
       - **later,** as ROADMAP_DETAIL has it: a node paused so it pulls no input, a bus, when a pause menu or the music
         slice asks.
     - **Turned down:** the playhead in buffer frames, exact with no rounding rule but the one frame-unit time a source
       would have; both units, two ways to read one thing; an instant pause, which clicks on a loud sound and leaves
       the fade to the program, whose fade lands late (decision 107); a faded pause for now only, unlike
       `stopWithFade` beside it, which a music slice pausing on a beat would need added; and a source's own clock, on
       which a stop scheduled before a pause moves later by its length, so every time on a source has two meanings,
       where a DAW's paused timeline is a transport's, a layer above (AUD-31).
     - **Why:** every peer lets a game read where a sound plays and pause it. Web Audio's way loses the place under
       loops and rate changes and clicks at a page's pause, and one clock keeps every scheduled time one meaning.
     - **Left to the build, for the owner to object to:** a resume of a source not paused, a second pause, a pause
       landing inside a stop's fade or a stop inside a pause's, and whether a paused voice counts against its sound's
       limit and can be stolen, which AUD-30's virtual voices settle.
     - **Settled in step 2's build** (2026-12-19), each as a stop's rules already have it, for the owner to object to:
       - **one ramp, the latest call's:** a pause or a resume landing on one under way takes over where it lands, from
         the level reached, to its own target at its own end; one landing before the last has begun replaces it whole,
         from the level held before it, as a later stop replaces an earlier one (decision 107). So a resume of a source
         not paused and a second pause of one held change nothing, and a pause and a resume called together, the
         resume later, leave it playing: the program meant the last thing it said. A pause queue was turned down, a
         second timeline beside the parameters' with nothing asking for it;
       - **a frame at level 0 reads nothing:** the playhead moves on every frame heard, so a pause's fade plays on
         through it and a resume's first frame, at 0, is held, and the frame after reads where it stopped. One rule
         gives "nothing heard twice" and a `duration` held by a pause;
       - **a stop and a pause are two levels, multiplied:** a pause inside a stop's fade cannot delay its end, and a
         stop inside a pause's fade ends it at its own frame;
       - **a pause before its start's frame holds it from there:** its start is still reported, and it is found held at
         its offset, the start's fraction of a frame dropped with the quantum it is held through;
       - **a released source held for good ends:** paused, its fade done, it can sound no more, so it ends in that
         quantum and is freed, where it would otherwise hold its row forever. Released with a resume still due, it
         plays on;
       - the mixer's voice and its sound's limit stay with step 3.
     - **Settled in step 3's build** (2026-12-19), for the owner to object to:
       - **a paused voice keeps its place:** it holds its slot and its nodes, so it counts against its sound's limit and
         the mixer's voices. Not counting it would let a sound of four play four more over four paused, and eight sound
         at the resume;
       - **a steal weighs it as heard, silent** (decisions 103 and 110), from its pause's call to its resume's, started
         or not, so among its priority it goes before a voice heard, and its resume is then `VoiceGone`. Weighing it at
         its level before the pause was turned down: it would cut a sound the player hears to keep one nobody hears.
         AUD-30's virtual voices, next, keep a paused voice taken, so its resume plays on from where it held;
       - **one paused before its start waits:** not started until its resume, then started as a play is, from its
         variation's start at its full level, so a pause and a play in one frame never fade a sound's attack in, and
         one resumed before that update starts as if never paused. A source paused before its start's frame holds at
         its offset instead (step 2), as a source has no update to wait for;
       - **a refused call changes nothing,** the voice weighed as before, as a refused stop leaves it playing.
114. **Decided on 2026-12-19: AUD-30's second part is built voices first** (AUD-30; decisions 62, 103 and 104;
     ROADMAP_DETAIL.md § AUD-30). The owner took the recommendation.
     - **What was asked:** the order of the second part, the rest of AUD-30's list, which decision 62 left to its
       layout, about thirty FEATURES rows.
     - **The order:**
       1. a source that starts again (AUD-50, decision 115);
       2. the mixer's voice pool, each real voice's chain wired once;
       3. virtual voices (decision 116), which close AUD-49;
       4. cooldown, and sound definitions as data;
       5. the lower tier's biquad filter, stereo panner and compressor in Web Audio's names, and meters;
       6. sends and returns, ducking, and game and built-in parameters;
       7. the rest of spatial sound: cones, air absorption, Doppler, head-relative sounds and the 2D-to-3D blend,
          occlusion, the distance models held at `maxDistance` and a curve, and several listeners;
       8. Vorbis and Opus (AUD-21), the voices' resampling ladder (AUD-23), and a whole buffer's conversion (AUD-24);
       9. streams (AUD-25, AUD-27), the bed;
       10. the reverbs (AUD-28 and the algorithmic one), with reverb sends and zones;
       11. HRTF (AUD-15 to AUD-18);
       12. the channel rules, and choosing the device and following it;
       13. `examples/sfx`'s second form, AUD-30's Done.
     - **Turned down:** codecs and streams first, for a web game's download, which comes at step 8 with nothing before
       it needing it; and spatial sound and the reverbs first.
     - **Why:** AUD-49 and AUD-50 lead straight into the voices, and virtual voices change what the mixer's voices
       mean, which every later row plays on. kyoten's audio module has not begun binding the first part (KYR-15), so no
       row waits on it.
     - **Asked when its step comes up,** each with what it measures: how a voice's chain, wired once, reaches its
       sound's bus, placed or not (step 2, measured on `examples/sfx`'s scene); and the four ROADMAP_DETAIL already
       held, a `Sound`'s record (step 4), each sound's default resampling rung and 16-bit samples (step 8), and the
       algorithmic reverb's design (step 10).
115. **Decided on 2026-12-19: a buffer source starts again in place, each start named on the way back** (AUD-50;
     decisions 3, 4, 32, 111 and 113; RESEARCH.md § 24.2). The owner took the recommendation.
     - **The problem.** A source starts once and takes its buffer once, as Web Audio's: a second `start` or a second
       `buffer` is `InvalidState`. So each play makes a source and a gain, connects, sets, cues and starts them, and
       releases both at their end, and each make, connection or free has the order searched in the next quantum over
       every declared slot: on a full graph 27 to 50 µs at 1,024 nodes and 172 to 244 µs at 4,096, 1 to 9 % of a
       2.67 ms quantum, in every quantum a play lands in or a voice ends. And `nodeCapacity` must hold every voice
       fading or ended and not yet freed.
     - **The peers:** miniaudio's `ma_sound_start` plays a sound at its end again from its start; FMOD Core plays on a
       pool of channels made at its `init`; Godot's polyphonic stream reuses its slots. Web Audio's one start is a
       browser's: a node is a cheap object its collector frees.
     - **The rule:**
       - `AudioBufferSourceNode.start(when:, offset:, duration:)` may be called again once the source has ended, its
         `Ended` read, whether it played out or was stopped; while it plays, a second start is `InvalidState`, as Web
         Audio's;
       - `setBuffer` may be called whenever the source is not playing: before its first start and after its end;
       - each start is counted, and its `Started` and its `Ended` on the way back name the start they belong to, so an
         end left over from an earlier start is never read as the new one's;
       - a start begins afresh: its playhead, its pause's level and its stop are the new start's. The program's
         settings stay as set: the loop, its points, the parameters.
     - **A program written for Web Audio is unaffected:** it never starts a source twice, which would have thrown.
     - **Turned down:** Web Audio's one start kept, the mixer remaking its nodes, whose cost and capacity stay; and a
       restartable source beside `AudioBufferSourceNode`, two nodes for one job.
     - **Why:** decision 3 takes Web Audio as the lower tier's model, never its limit, and its reason for one start is
       a browser's, not this engine's, where a node is a declared row and a change to the graph a search. A source
       that starts again lets the mixer wire its voices once (step 2), as every peer's pool does.
     - **Left to the build, for the owner to object to:** a start called while a stop's fade plays, before its `Ended`
       is read; and how the page route's posts carry the start's count.
     - **Settled in step 1's build (2026-12-19), for the owner to object to:**
       - **only the snapshot's row names its start, and the events carry no count.** The rule's own gate makes a count
         in `Started` and `Ended` redundant: a start again is sent only once the last `Ended` is read, and the way back
         is in order, so no end left over from an earlier start is ever read after the new one is sent. The snapshot is
         another matter: an update takes the latest copy whatever it holds, so a row read after a start again was sent
         and before its cue lands still holds the last start's playhead. The row carries the count of the cues the
         audio side has placed, the program side counts the starts it sends, and a position is read only from a row
         whose count is the program's. That costs 40 bytes a node row (24 in the snapshot's three copies, 8 on each
         side), where counts in the events would have added them to the way back too, which every node row carries;
       - **a start called while a stop's fade plays, before its `Ended` is read, is `InvalidState`,** as every start
         before its end is read: the fade is part of what the source still plays;
       - **the page route posts a row whose start changed,** though its playhead did not, so a source started again at
         its end, whose playhead reads the same, reads its new start there as in place;
       - **on the audio side the cue makes an ended source anew,** unstarted, with no end, no stop and no fade of its
         last start, beside its new playback, so the start after it is a first start, and the start's rule is Web
         Audio's one start, unchanged. The step's first engine took a start of any ended source and cleared those in
         the start instead, so a start forged with no cue, which no call sends, would have replayed the last start's
         playback from where it ended. Reading the audio side's gates for the mutation pass found it: the tests' seam
         forges a start, and a case now holds that one refused and counted.
116. **Decided on 2026-12-19: past its real voices and below −60 dB a voice goes virtual, 512 voices in all, and comes
     back from its elapsed time** (AUD-30's step 3; decisions 10, 103, 104, 111 and 113; RESEARCH.md § 24.1). The owner
     took both recommendations.
     - **The problem.** With every voice playing, a play steals the least important (decision 103), which fades out
       and is gone for good, a looping ambience only far away among them. A voice distance has made silent still costs
       its whole render, and a paused voice its place (decision 113). Virtual voices keep such a voice without rendering
       it: the mixer keeps its row and counts where it would be, and gives it nodes again once it matters.
     - **The peers:** FMOD Core virtualizes past its real channels, the lowest priority then the least audible, and
       below a threshold its manual recommends at 0.001, a virtual channel's time ticked so it resumes "as if it had
       been playing properly"; Unity keeps 32 real voices of 512, chosen each frame by priority and volume; Wwise sends
       a sound below its threshold to a virtual voice that returns from its start or its elapsed time; Unreal
       virtualizes a sound stopped by a limit or priority, its seek to the right place experimental. Godot and
       miniaudio have none.
     - **The rule:**
       - **the real voices:** the mixer's `voiceCapacity`, 64 (decision 103), counts the voices rendered. A second
         count, all its voices real and virtual, is 512 by default (Unity's; FMOD's manual calls 256 to 1,024
         reasonable);
       - **what goes virtual,** at each update (decision 10): past the real voices, the least important, weighed as
         decision 103 weighs a steal, priority then the quietest as heard, the new play among them, goes virtual where
         it was stolen; and a voice heard below −60 dB, 0.001, goes virtual at any count. A paused voice is heard
         silent (decision 113), so it goes virtual too and keeps its place, closing AUD-49;
       - **past all 512** the least important is stolen, as now (decisions 103 and 104). A sound's own limit steals as
         decision 103 has it;
       - **a virtual voice** renders nothing and holds no nodes, only its row. Its `Voice` stays valid: `playing`
         answers true and `position` where it would be;
       - **it comes back from its elapsed time** by default: where it would be had it played on, counted on the
         context's clock through its rate, its detune and its loop, and a one-shot whose end passed while virtual ends.
         A sound may choose instead from its start, resumed where it went virtual, or killed.
     - **Turned down:** past the real voices only, a silent voice rendering until a play needs its place; virtual only
       for a sound that asks, where every other is stolen as now; and, as the default, coming back from the start,
       which restarts a bed each time the player returns, or from where it went virtual, which leaves an ambience out
       of step with the world.
     - **Why:** each is the peers' shipped default where they agree. A game's voice budget then bounds what it
       renders, not what it hears, and a sound nobody hears costs a row, not a render.
     - **Left to the build, for the owner to object to:** the second count's name; a voice going virtual and coming
       back over its sound's fade, so neither clicks; a margin about −60 dB, so a voice there does not flip each
       update; and how its elapsed time is counted under a rate changed while it is virtual.
117. **Decided on 2026-12-20: the engine keeps its render order between quanta, and a change costs only where it
     lands** (AUD-30's step 2, AUD-50; decisions 4, 6 and 37; SPEC.md § The render's order; RESEARCH.md § 24.3). The
     owner took the recommendation once asked whether it was the state of the art: its cost is, its mechanism is not.
     - **The problem.** Every make, connection, disconnect and free searches the whole order, Tarjan's over every
       declared slot, in the quantum it lands in: 26 of sfx's 1,125 quanta. A play adds 8.0 µs to its quantum natively
       and 8.3 µs on wasm, and the search alone is 2 to 3 µs at sfx's density, 42 µs in a full graph of 1,024 nodes
       and about 300 µs at 4,096, growing with the slots declared. A voice pool moves a voice to its play's bus, so
       every such move would search.
     - **The peers:** Chromium's Web Audio, FMOD and miniaudio pull from the output each quantum, each node processed
       once by a timestamp (Chromium's `AudioHandler::ProcessIfNecessary`), so they keep no order and a change costs
       itself. Godot and Unreal route a voice by a field and run their buses as a tree, children first. Gecko sorts
       again on a change, as the engine does now.
     - **The rule:** the order is kept, and changed only where a command breaks it (Pearce and Kelly's dynamic
       topological order, 2006). A make goes at the order's end; a free leaves a gap the render skips; a disconnect
       breaks nothing; a connection from a node earlier in the order to a later one breaks nothing; and one the other
       way moves only the nodes between its two ends that it reaches or that reach it. A connection that closes a
       cycle, or a disconnect inside a muted one, runs the whole search, which mutes cycles as now. The render's path
       and the API are unchanged, as SPEC said of this replacement.
     - **Turned down:** a pull render as Chromium's, the mainstream mechanism, which walks the graph every quantum,
       recursing on the audio thread or keeping its own stack, where the flat order neither recurses nor allocates
       (SPEC.md § The render's order; decision 68's worklet stack); and the pool's moves on today's order, a stopgap.
     - **Why:** a play, a voice moved to another bus and a DAW's edit while it plays each cost what they change, as in
       every peer, and the render keeps its flat order.
     - **Settled in the build on 2026-12-20, for the owner to object to** (`src/graph/engine.kama`'s `keep`, `append`
       and `compact`; SPEC.md § The render's order):
       - **Marchetti-Spaccamela, Nanni and Rohnert's order (1996), not Pearce and Kelly's.** Pearce and Kelly search
         back from the feeder along its inputs as well as on from the node fed, and the engine's connections list
         only each node's outputs: listing the inputs too would cost 8 bytes a slot and 8 a connection, about 41 KB
         at the defaults, and their upkeep in every connect and cut. The forward search alone moves the node fed and
         every node it reaches before the feeder after the rest of the span between the two, each kept in its turn,
         so it pays a pass over that span as well as the search: at sfx's density a span of up to about 200 nodes,
         a pass of loads with no search in it.
       - **A free leaves no gap.** The walk that frees a node passes over every slot already, so the order closes up
         in the same quantum, the rest kept in turn, and the render never meets a hole or a slot taken again.
       - **While a node is muted, every connection, cut and cut from all runs the whole search,** and so does a muted
         node's free: a muted node is out of the order, so its place cannot say where a connection to it goes, and
         a muted cycle is a mistake a program makes and fixes, not a steady state. A make never searches.
       - **The cases** (`tests/src/order_tests.kama`, 7): a make, a connection that fits and a cut search nothing; a
         connection against the order moves what the rule says, a node at a time; a cycle closed searches and mutes,
         and while muted a connection and a cut search; a cut from all searches only while a node is muted; a muted
         cycle's free searches; a node freed and its slot taken again search nothing and are fed once; and 40 random
         graphs, half their gains made after the first quantum, on the tests' poisoning allocator, changed at random
         for 60 quanta each, held after each to the whole search's rule. The poison found the build's one defect:
         a slot no search had reached kept the garbage its marks were drawn with, which the order read as found, so a
         make now clears its slot's mark, as the whole search leaves every node's.
118. **Decided on 2026-12-20: whether a voice is placed is a 2D-to-3D level inside it, never a route** (AUD-30's step
     2, bringing step 7's 2D-to-3D blend forward; decisions 104, 110 and 119; RESEARCH.md § 24.3). The owner took the
     recommendation once asked whether rewiring around the panner was the state of the art; it was not.
     - **The problem.** A pooled voice is wired once, but its sound is placed or not. Web Audio's panner cannot pass a
       sound through unchanged: at the listener its equal-power law puts a mono sound at 0.707 a side, where an
       unplaced one is heard at 1.
     - **The peers:** Unity's `spatialBlend`, "0.0 makes the sound full 2D, 1.0 makes it full 3D", "useful to morph
       between the two modes"; FMOD's `set3DLevel`, from "solely 2D" to "solely 3D"; miniaudio's spatialization flag;
       Godot's panning, the per-channel volumes a playback mixes with, computed by its 3D player or set flat by its 2D
       one.
     - **The rule:** a voice's panning takes a level from 0 to 1. At 0 it is heard as an unpanned sound is, through
       the speakers' up-mix, its distance settings unheard; at 1 as the panner's equal-power law and distance models
       place it; and between, the two blended. A play of an unplaced sound sets 0 and of a placed one 1, and a sound
       may set a level between. Placement changes no connection.
     - **Turned down:** rewiring an unplaced voice around its panner, a connection change for what every peer keeps
       inside the voice.
     - **Settled in the build on 2026-12-20, for the owner to object to:**
       - **the level is `spatialBlend`,** Unity's name: an a-rate `AudioParam` of the voice node, 0 by default, with a
         nominal range of [0, 1], to which the render clamps the value it uses. It is the first parameter with a
         narrower range, so `minValue()` and `maxValue()` became each parameter's own;
       - **the blend is linear in gain, channel by channel, in the destination's layout.** Each of the destination's
         channels is the unpanned frame mixed to them by the speaker rules, times 1 − blend, plus the placed frame
         mixed to them, times blend, worked in float64 and rounded once. FMOD's and Unity's pan matrices blend in the
         output speakers' layout. In the voice's own layout, Web Audio's speaker rules would make the blend wrong
         wherever a buffer is wider than the destination: a quad's fronts are halved when mixed into stereo, where
         stereo's are kept, so the placed part's level would hang on the buffer's channels. And a mono voice into 5.1
         would jump from the centre at 0 to the fronts just above it. The cases hold the blend to the two chains'
         renders blended so, steady and ramped, on 30 random scenes;
       - **a change glides as any parameter's does:** a program ramps it, or gives it a smoothing time (decision 108).
         A play sets it before the voice sounds, so it takes effect at once. A quantum in which the blend holds at 0
         or at 1 costs nothing past the unpanned or the placed render, and one held at 0 reads no place; only a
         quantum between pays for the blend.
119. **Decided on 2026-12-20: a real voice is one node, past Web Audio's, its buffer's playback levelled and panned in
     one pass** (AUD-30's step 2, AUD-50's Done; decisions 2, 3, 103 to 106, 113, 115, 117 and 118; RESEARCH.md
     § 24.3). The owner took the recommendation.
     - **The problem.** A voice is three Web Audio nodes, a buffer source into a gain into a panner, each with its own
       block and its own hop. With 64 voices rendering, the gain nodes cost 0.24 to 0.45 µs a voice a quantum
       natively, 15 to 24 % of the chain's render, and the panners 0.6 to 0.7 µs; and a pool of them holds 192 node
       rows.
     - **The peers:** every game engine read runs a voice as one unit that reads, levels and pans in one pass:
       miniaudio's sound is one node with its own pitch, gain, panner and spatializer; FMOD's channel a wavetable unit
       into its fader, which levels and pans; Godot mixes each playback into its buses in one pass, with per-channel
       volumes.
     - **The rule:**
       - **the lower tier gains a voice node** past Web Audio's (decision 3, Web Audio the model and not the limit):
         a buffer source's playback, all that AUD-29, AUD-49 and AUD-50 built (the loop, rate and detune, the stop's
         fade, the playhead and pause, a start again), with its own level and its panning, the panner's equal-power
         law, distance models and position, and the 2D-to-3D level (decision 118), in one pass into its one output.
         Its render is held sample for sample to the three nodes it replaces. The three stay, for a program that
         builds its own graph;
       - **the mixer makes one for each real voice at its make**, into the master. A play takes a free one whose
         output is already its sound's bus, else any free one, its output moved to that bus (decision 117); sets its
         buffer, level, pitch, place and 2D-to-3D level; and starts it again (decision 115).
     - **Turned down:** keeping three Web Audio nodes a voice; and measuring a fused voice first, the pool waiting.
     - **Why:** each voice's render loses its gain node and the blocks between its parts, the pool holds 64 node rows
       where it would hold 192, and a play is a few sets and a start on a node already there, as in every peer.
     - **Settled in the build on 2026-12-20, for the owner to object to:**
       - **`VoiceNode`, made with `VoiceOptions`:** a buffer source's options (`source`), its `gain`, its
         `spatialBlend` and a panner's options (`panner`). Each existing type is reused, so their defaults and checks
         are written once. Its calls are the buffer source's and the panner's, under their names, and `gain()` is a
         gain node's. It has 15 parameters: its rate and detune in its own row, as a buffer source's; then its gain
         and its blend; then the panner's eleven, each at the panner's index plus 4. It takes seven chunks of the
         pool, so the default 1,280 holds 91 voices;
       - **each law is written once.** The render plays a buffer source's buffer and a voice's at one place, where it
         played a buffer source's before, as a call of its own would cost each source about 25 instructions a quantum
         (KAUD-24: kama gives every function external linkage, so clang does not inline one called once). `applyGain` takes the
         parameter it reads, a gain node's or a voice's. `pan`, which was `renderPanner`'s body,
         takes the parameters that place a node from where its own begin, and a voice's blend. The panner's checks,
         its make's values and its attributes moved to `audio::graph`'s placing, which both nodes call. The kind's
         `plays()` replaced three matches;
       - **its snapshot row is a buffer source's:** its rate and detune, its playhead and the start it belongs to.
         Its other parameters' values are in its chunks' rows, as a panner's are;
       - **its cases hold it to the chain it stands for, to the bit,** on 60 random scenes each at a blend of 1 and
         of 0: its calls' answers, its end, its playhead and its context's counts the chain's too.
120. **Decided on 2026-12-20: the work of a quantum and of an update follows what changed** (AUD-30's step 2, a part
     of its own before the pool; decisions 9, 42, 55, 105, 117 and 119; RESEARCH.md § 24.4). The owner asked "is option
     1 the production answer or a guess? I need the best solution rec"; it was prototyped and measured, and the owner
     then took it.
     - **The problem.** The pool's build measured what a voice node at rest costs: 1,330 to 1,375 instructions and about
       52 ns a quantum, since each quantum ends every held node's every parameter, stages every held node's snapshot
       rows and visits it in the render, whatever it plays; and each update places and drops every parameter the
       context declares, 135,000 instructions an update, 71 % of sfx's count. The pool's 64 voices at rest would cost
       1.2 ms a second of audio, 35 times what sfx's plays cost to make.
     - **The peers:** Chromium's source at rest takes a silence path, its finished source leaves the render, its
       parameter is read only when its node renders, and its per-quantum tasks walk dirty sets; miniaudio's stopped
       node returns at once. Neither walks every node or parameter.
     - **The rule:** each walk over what is held or declared becomes a list of what has work, joined where a command
       or a call lands and left when the work is done:
       - the audio side ends the quantum for the parameters with something to do alone, and one leaves once it holds
         its value: no event, or one alone that has passed and holds after it;
       - a snapshot row is staged where it changed: each of the triple buffer's copies records the quantum it is whole
         as of, each owner the quantum its rows last changed in, and a stage writes the owners changed since;
       - the render passes a source at rest, not started or ended;
       - the program side's update places and drops the parameters with a call waiting or events to drop alone.
       Each is held to the whole walk it replaces, to the bit, by cases on random graphs changed at random.
     - **Turned down:** the pool made as plays need it, which pays the rest cost for the most voices ever played at
       once, a stopgap; and no pool, which leaves virtual voices (decision 116) no fixed set of real voices.
     - **Why:** measured in a scratch tree before it was taken, a voice at rest costs 39 instructions a quantum, a bare
       context 3,505 where it took 138,106, 64 playing voices 9 to 13 % fewer, the loop's render 4.3 % fewer and sfx's
       74 % fewer, with every behaviour case and golden holding natively and on wasm, at about 3 % more memory. Every
       program gains, a page holding nodes at rest and a game alike; and it is what each peer read does.
121. **Decided on 2026-12-20: voices fading out play on spare voice nodes, declared** (AUD-30's step 2, the mixer's
     pool; decisions 6, 36, 104, 107, 113, 115 and 119; RESEARCH.md § 24.4). The owner took the recommendation.
     - **The problem.** A stopped or stolen voice fades over its sound's fade, 10 ms by default, on its node, and a
       node starts again only once an update has read its end (decision 115): one or two updates after its slot serves
       the next play. With a node a voice, a steal at a full pool has no node to play on.
     - **The peers:** Godot keeps a fading playback outside its player's limit and allocates one a play; miniaudio
       makes a sound when none has ended; FMOD declares at its init more channels than real voices. None makes a play
       wait.
     - **The rule:** `MixerOptions` declares the voices that may fade out at once past those playing, 16 by default,
       and the mixer makes that many voice nodes more at its make. A play takes any node free. In a burst past them a
       play waits, unheard, for the next update with a node free, as a voice paused before its start waits (decision
       113), and nothing is cut.
     - **Turned down:** a node made when none is free and kept, whose count nothing declares and whose play the
       graph's room can refuse; and no spare, every steal at a full pool one or two updates late.
     - **Why:** every budget here is declared and drawn at a make (decisions 6 and 36), so a play neither makes a node
       nor fails for the graph's room, and a steal starts on time unless more fade at once than were declared.
     - **Settled in the pool's build on 2026-12-20, for the owner to object to** (decisions 119 and 121; SPEC.md
       § `audio::sound::Mixer`, § Voices):
       - **a play takes its slot at `play()` and its node at the update.** `play()` picks, weighs and steals as
         before and sends nothing but a stolen voice's fade. `update()` gives the frame's plays their nodes, the most
         important first (priority, then how loud it is heard, then the earlier played), sets each and starts it at
         0, so its commands land in the flush that follows, as they did. The node a stolen voice leaves is at rest
         only once an update has read its end, so the choice belongs where ends are read. With no node at rest a
         voice waits, unheard, as one paused before its start waits, and takes the first an update finds at rest;
         one stopped while it waits is dropped unheard;
       - **which node:** of those at rest, the first already wired into the play's bus; else one wired into none;
         else one wired into a bus since dropped; else the first, cut from the bus it fed and wired into the play's.
         The nodes name a bus by a serial the mixer gives at the bus's make and never gives twice, so a bus made in
         a dropped bus's row is another. A node wired into a dropped bus is cut once it is at rest, and the bus's
         row comes back then;
       - **`fadeCapacity`** is the option's name, 16 by default, from 0;
       - **a play sets only what differs** from what its node was last set to, which the mixer keeps for each node:
         the same sound again on its node is three commands, its buffer's install, its cue and its start;
       - **a make sends nine commands a voice node,** its make's eight and its connection, and the master's two: 722
         at the defaults, of a backlog of 4,096 by default, which holds a mixer of about 450 voice nodes. A smaller
         ring hands them over across updates, a play waiting behind them;
       - **a voice at an emitter starts where the emitter was last set at the update that starts it,** where it took
         the emitter's place at its `play()`;
       - **open:** the default `parameterCapacity`, 1,280, leaves 160 beside a default mixer's 1,120, eleven panners'
         worth. A program that adds its own nodes with pooled parameters to a default mixer's context declares more.
     - **Settled in the engine by the pool's build, for the owner to object to: a node that plays a buffer takes, at
       each start, the place in the render's order of a node just made and connected** (SPEC.md § The render's
       order).
       - **What went wrong without it:** a node sums its inputs in the render's order, and a float32 sum of three or
         more depends on that order. With a node made for each play, voices summed in the order they were played.
         On nodes made once they summed in the order the mixer made them, whichever was played first: sfx's golden
         hashed `3ae0159b…` where its record is `dd574d19…`, and its live run failed at frame 57,985.
       - **The rule:** at a start, a buffer source or a voice node moves to the order's end, then each of its
         connections is kept, oldest first, as a connection just made is (decision 117). It is passed over while the
         order is to be searched whole. A start is then a move and its node's few connections, inside the 0.55 µs a
         play measures.
       - **Turned down:** recording sfx's golden again and loosening its live run to a tolerance, which gives up a
         mix held to the bit for an accident of which node a play landed on.
       - **What is left:** within one update the mixer starts its plays most important first, so two plays made at
         different updates of a live run that land in one quantum can sum in another order than a rebuild that
         makes them at one update. No run has shown it; the live run's hold would.

122. **Decided on 2026-12-21: the real-output leg reads its latency on past 21 until a callback is on time, 2 s more
     at most, and holds the longest to the open's on both sides** (AUD-29; decision 87 made precise; decisions 60, 61,
     79 and 93). The owner took "Read on until on time (Rec.)".
     - **The problem.** Decision 87 holds the longest of 21 readings within 0.5 ms of the open's, which needs one of
       the 21 callbacks to have started on time. CI's hosted Mac starts them about 0.85 ms late at the median, on a
       run that passes as on one that fails: 871,875 and 846,917 ns on `6188cb9`, which passed, its longest 60,958
       and 22,542 ns under; 938,042 and 946,666 on the two that failed, on `2db960f` (2026-12-16) and `75d0ce8`
       (2026-12-21), with none of the 21 within the bound, the longest 525,833 and 557,458 ns under. About 2 of the 50
       macOS jobs that ran to their end since 2026-12-12, with no code of the device's changed.
     - **The rule:** where the longest is held, on CoreAudio, the leg reads on past its 21 readings, 10 ms apart,
       while the longest is more than 0.5 ms under the open's, 221 in all at most: 2 s more. A reading too long ends
       it at once, since waiting cannot shorten the longest, and the bound holds on both sides on every runner. The
       median and the shortest are of the first 21, as before, and the leg's line says how many it took.
     - **Why:** a reading is a delay that a late start only shortens, so its best estimate is the least-delayed sample,
       the one already held; reading on lengthens the window it is taken in, as NTP's clock filter keeps the sample of
       least delay among those it has (RFC 5905). A green run takes no reading more. Every latency mutation on record
       moves every reading 2.7 to 5.1 ms (RESEARCH.md § 20.1), which no number of readings brings within 0.5 ms, so CI's
       macOS job still catches a lost latency term. One reading in seven on time, which 2 failed runs in 50 suggest,
       leaves 200 more readings all late at under one run in 10^13, if the readings are independent; a runner late for
       two seconds on end is still refused, and says so.
     - **Turned down:** the bound on one side on an output marked virtual, which ends the failures for certain but
       leaves CI's macOS job blind to a lost latency term, every one of which shortens the readings; and keeping it,
       a false red on about 1 macOS run in 25, each a 55-minute re-run read to tell it from a real failure.
     - **Held by:** the `miniaudio` case of the reading's rule, on every native leg on crafted readings (one on time
       at the 6th, the 22nd and the 151st; the bound's edges on both sides; a reading too long among the first 21
       and past them; none on time in 221 refused in words that read alone; 21 readings where none is held), red
       first on decision 87's rule.
123. **Decided on 2026-12-21: a context finds the buffers it holds through a hash index of their samples' address**
     (AUD-53's third part; decision 44's table, decision 120). The owner took "(a) Hash index (Recommended)".
     - **The problem.** A start that plays a buffer, and a curve, asks whether the context holds its samples already
       (`ContextState.holding`), then takes a hold on them (`acquire`), each a pass over every declared buffer slot
       comparing the samples' address. Measured with `.scratch/aud53/lookup-*`, a source's `start` on a buffer held
       late in the table and on one no context holds, after a warm-up, 2026-12-21, the M4: 83 ns at 8 buffers, 6.5 µs at
       1,024 and 26.4 µs at 4,096 natively, a hit and a miss alike; 84 to 125 ns, 5.3 µs and 21.1 µs on wasm under node.
     - **The shape:** beside the table, 2^k places, at least twice the declared buffers so at most half are taken, each
       a buffer's id or none. A buffer's place is the top k bits of its samples' address times 2^64 over the golden
       ratio (Fibonacci hashing), so addresses a block apart land far apart; a lookup reads on from there until an id
       held at that address or an empty place; a hold taken writes its id at the first empty place from its own; a
       hold let go takes its id out and moves each id after it back into the hole when its own place is not between
       the hole and it, so no marker is left and a lookup stays short however many come and go. The address is the
       key since the table's hold keeps the samples alive, so no other block can have it while the id is there.
     - **Why:** constant in every case, a buffer several contexts play at once included, as Web Audio allows and
       decision 44 keeps (an offline bounce beside the live context); each context's index is its own, so nothing
       crosses contexts and a buffer still belongs to none. The prototype's start: 42 ns natively and 83 to 125 ns on
       wasm at 8, 1,024 and 4,096 buffers, hit or miss.
     - **What it costs:** 8 bytes a place, so 16 a declared buffer at a power of two and up to 32 just past one, 16 KiB
       at the default 1,024 buffers; one more part drawn at the make; and in the prototype 1,075 B of the loop's
       isolated wasm after brotli, which the build measures again.
     - **Turned down:** the id kept in the buffer's own shared block, the newest context to hold it and the id it
       holds it at: 41 ns and 42 to 83 ns, 8 bytes a declared buffer, 16 in each buffer and 132 B of web code, but a
       buffer two contexts hold at once falls back to the pass in the one that is not the newest, and making that
       constant needs a list of holders in each buffer, linked through the contexts' rows by raw pointers across
       contexts, so a buffer would know its contexts.
     - **The peers** (read at source, 2026-12-21): Chromium's `AudioBufferSourceHandler::SetBuffer` hands each source
       a `SharedAudioBuffer` of its own, and Gecko's `AudioBufferSourceNodeEngine` holds the buffer's `AudioChunk`
       moved in by a message, so neither has a table and a start finds nothing; decision 44 chose a table, so the
       audio side is handed each buffer once by id and its capacity is declared. miniaudio's resource manager keeps its
       data buffers in an unbalanced binary tree keyed by a 32-bit MurmurHash3 of the file name, searched when a
       sound's data is loaded, not at its start.

124. **Decided on 2026-12-21: a live run is held to its rebuild update for update** (AUD-54; decisions 111, 112 and
     33; RESEARCH.md § 20.6). The owner took "Replay each update (Recommended)", asked with the problem, each option's
     path and the peers' practice.
     - **The problem.** sfx's live run is held bit for bit to the scene rendered again offline from where each play
       landed (decision 111). The mixer chooses a steal (`victimFor`) and a voice node (`freeSeat`) from what its last
       update read. The live mixer reads ends only at its updates, which fall where the game's frames and the device's
       periods put them, and the rebuild every quantum; and a live play is chosen ahead of where it lands (decision
       112), from older knowledge than the rebuild's. So the two choose differently from the same plays wherever an
       end falls between: on CI's macOS job, hitched by 1,000 ms on the web, the live mixer stole two shots already
       silent and the rebuild none, and the check holding one outcome failed though the render held.
     - **The shape:**
       - the live run records the playhead each update settled, as it keeps each cue's `madeIn`, `madeAt` and
         `started`;
       - the rebuild runs one offline update for each live one: it renders to that update's playhead and settles
         there, makes the cues the live run made before it, and lands their commands where the live ones landed;
       - the one new mechanism is the lower tier's, an offline update whose commands are held until a frame it is
         given, since a live play is chosen ahead of where it lands. Every change in a cue lands with its flush
         (decision 33), so nothing in the mixer takes a time of its own;
       - the steal check holds the rule against what the mixer had read, in both runs: at each shot past the limit
         of 3, the voice stolen is the oldest shot the mixer still held;
       - the rebuild holds each play's choices to the live run's before its bits, where the public API reads them
         (each voice playing or stolen, each start), so a red of choices is told apart from a red of the route.
     - **Why:** the rebuild's mixer then makes the live mixer's steals and node choices, so the hold covers the whole
       program under any timing, and a red left is the route's.
     - **The held flush's shape,** asked the same day once the offline render was read, the owner taking
       "holdUntil(time:) (Recommended)": `OfflineAudioContext.holdUntil(time:)`, the calls made from now landing no
       earlier than that time's quantum, rounded up as a suspend's is. It sends a `LandAt` command before them, and the
       engine, draining the ring at each quantum's top, stops at one whose frame is past its quantum until a quantum
       begins there, so holds stack in the ring's order. The rebuild renders between the live updates with plain
       updates, so nothing else is new. Turned down: deferring the offline render's flush on the program side, no
       engine change, but a second hold made before the first lands, which the page route's lead of a quantum makes
       common, needs a list of call counts and frames there, and calls made before a hold flushed first.
     - **Turned down:**
       - **the check alone:** the reproduced red goes, but the hold then passes only while no choice the rebuild makes
         differently is heard, and a steal by priority or `Quietest` can be heard. A stopgap;
       - **a live leg in lockstep, the peers' way:** deterministic by taking out the device's timing, which is what
         the live legs are for; the offline golden already holds that case;
       - **steals decided on the audio side where a play lands:** the render would depend on the landings alone, but
         it moves decisions 103, 104, 120 and 121's choices into the render, and `play` could no longer answer at once
         which voice it replaced. A product question, not the test's fix;
       - **scheduled plays on the mixer** (AUD-31's `when`, Unity's `PlayScheduled`): each change in a cue would need
         a time of its own, and the rebuild would exercise scheduled plays rather than the "now" plays a game makes.
     - **The peers** (RESEARCH.md § 20.6): none holds a run on a real-time device to an offline render. Each takes the
       device's clock out for a deterministic one (FMOD's NRT outputs, Wwise's offline rendering, Unity's
       `AudioRenderer`, Godot's Movie Maker, Unreal's non-realtime renderer, kira's `MockBackend`). FMOD Studio's
       command capture, replayed at each command's frame and time, is the nearest to this replay.
125. **Decided on 2026-12-22: the web device places its frames by the greatest offset it reads, at every quantum, and
     its timestamp is known from the first** (AUD-52; decisions 58, 63 and 77; RESEARCH.md § 18.6). The owner took
     "Every quantum, greatest kept (Recommended)" and "Known at once, corrected (Recommended)", asked first with the
     measurements, then again with the peers' practice once the owner asked whether that was the production answer.
     - **The problem.** The web device puts the frames it renders on the context's clock by the worklet's
       `currentFrame`, read once at its first callback on each route, and the output timestamp is the context's frame
       less that. Chromium sets the worklet's frame at a quantum's end only when its try at the graph's lock succeeds,
       and a page making nodes holds that lock. So at a context's start, Chrome for Testing 157's first read was 256
       frames behind in 36 of 60 contexts with the page idle and 42 of 60 with a recorder made at the start, and every
       output timestamp after it 5.3 ms ahead for the context's life. While the page changes the graph, reads lag
       later too, up to 8 quanta in a row. Firefox 160's never lagged.
     - **The shape:**
       - each route reads `currentFrame` in every callback and keeps the greatest of it less the frames its node
         rendered before the call: the worklet route in the seam's `process`, the page route in its processor, which
         posts the greatest to the page only when it rises;
       - the output timestamp is known from the first callback, as before, and moves back by the lag when a truer read
         comes: in the starts measured, by the 2nd callback with the page idle or recording, by the 8th under churn.
     - **Why:** a read is only ever behind, so the greatest is the true offset once one read is true, and no later lag
       moves it. A read costs 62 ns in Chrome's worklet route at the most, 0.002% of a quantum. It is not a stopgap:
       once Chromium sets the frame at every quantum, the first read is already the greatest, and nothing is removed.
     - **Turned down:**
       - **the first 32 quanta only:** it saves 62 ns a quantum after 85 ms, and a page that changes the graph through
         its whole start can lag every read in the window;
       - **the timestamp unknown for 8 quanta:** a counter more, and no guarantee, since a correction after the window
         is still possible;
       - **a `ConstantSourceNode` started at a known time into an input of the worklet node,** placing the frames
         without `currentFrame`: more graph work at the start, which is what makes Chrome's read lag, and no
         timestamp until it starts.
     - **The peers** (RESEARCH.md § 18.6): Faust's worklet and Web Audio Modules 2 read `currentFrame` or
       `currentTime` at every quantum and take it as true, so under Chrome's lag their events land late; Elementary and
       Tone.js never map their frames. Natively the OS hands the device's position with every callback, and the
       libraries whose work is timing read it at every callback (§ 17). Keeping the greatest is a clock filter's rule
       for an error on one side, as NTP keeps the sample of least delay (RFC 5905 § 10).
126. **Decided on 2026-12-22: a sound loops before a voice goes virtual, a voice fades both ways, a 3 dB margin keeps
     one from flipping, and the count of all voices is `virtualCapacity`** (AUD-30's step 3; decisions 103, 107, 113,
     116 and 121; RESEARCH.md § 24.1). Decision 116 left four points to the build and the code raised a fifth; the owner
     took the four recommendations asked, with the peers read for each.
     - **The problem.** Virtual voices are for a bed far away, a loop, and the mixer's sounds cannot loop: only the lower
       tier's voice node has `loop`, `loopStart` and `loopEnd`. A voice going virtual or coming back mid-sound clicks
       unless it fades, and one at a threshold, −60 dB or the 64th loudest beside the 65th, would fade out and in at
       each update.
     - **The rule:**
       - **a sound's loop first:** `SoundOptions` gains `loop`, `loopStart` and `loopEnd`, Web Audio's names, which
         each play's voice node takes; a looping play sounds until it is stopped or stolen;
       - **fades both ways:** a voice going virtual fades out over its sound's fade, played out on a spare voice node as
         a stop is (decisions 107 and 121), and one coming back fades in over the same fade from where it would be;
       - **a 3 dB margin:** a voice goes virtual below −60 dB and comes back only above −57 dB; at the real voices'
         count a virtual voice takes a real one's place only when it is heard 3 dB louder or has a higher priority;
       - **`MixerOptions.virtualCapacity`,** 512, counts every voice the mixer keeps, real and virtual, as Unity's Max
         Virtual Voices and FMOD's `maxchannels` do; `voiceCapacity` stays the real voices;
       - **settled in the layout, for the owner to object to:** a virtual voice's time is counted at each update, the
         context frames since the last times the rate set then, wrapped by its loop, and a one-shot whose end passes
         while virtual ends; and decision 124's stale view's steal is answered, since past the real voices a play makes
         the least important virtual rather than ending it, so a voice counted though it just ended goes virtual for
         one update and comes back at the next.
     - **Named by the owner on 2026-12-22, asked while building step 3b:** the return rule is
       `SoundOptions.virtualReturn`, a `VirtualReturn` of `Elapsed`, the default, `FromStart`, `Resume` and `Kill`, and
       the query `Mixer.isVirtual(voice:)`, Unity's name. `virtual` is a kama modifier, so neither can be called that.
     - **Settled in building step 3b, for the owner to object to:**
       - a paused voice keeps its voice node, chosen and counted among the real voices, until an update hears its
         pause, its playhead read where the last update read it with the context's frame moved on, so its fade is heard
         as a pause's and not cut short by a fade out; then it goes virtual, its clock held;
       - a voice comes back fading in on its voice's gain, `setValue(0)` then `linearRampToValue` to its level over its
         sound's fade, landing with its start, so the voice node's own envelope stays the stop's and the pause's alone;
       - a play weighed short of the real voices is virtual from its first frame, its clock running from its play, and
         one chosen with no voice node free waits at its start, its clock held there (decision 121), so it is heard
         whole; `isVirtual` is true for both, as both are kept with no node, and false before the first update weighs a
         play;
       - the frame's starts take the voices the ranking chose on no node alone, put in order by insertion, so an update
         with nothing to start costs nothing there; and a virtual voice stolen past `virtualCapacity` is freed with no
         fade;
       - a fade out the graph refuses, with the backlog full, leaves the voice real on its node, to go virtual at the
         next update, as a move the graph refuses is tried again;
       - a real voice not chosen whose start no update has read yet stays real on its node until an update has read
         its playhead, so its clock is always set from a playhead read and counts from where its start landed. In a
         live run a play lands after its update's playhead, by a whole update in a hitch, and a voice outranked at the
         update after its start counted its clock from the frame it was started at, ahead by that much: sfx's bed
         found it in its replay of a run hitched by 610 ms, its clock 29,440 frames ahead. Re-basing the clock once the
         start's frame is read was turned down: it must undo each hold and run made on the clock before that read;
       - `FromStart` comes back with no fade in, as a play starts, its clock still counted while it is virtual, so a
         one-shot of it ends as one of `Elapsed` does;
       - `Resume` is held where its fade out leaves its playhead, as a pause is, so nothing is heard twice, and comes
         back fading in, as a resume does; a play of it past the real voices is held at its start and comes back as a
         play, and a one-shot of it never ends while it is virtual, kept until it comes back, is stolen or stopped;
       - `Kill` ends a real voice not chosen as a steal does, fading out, and frees a play past the real voices unheard
         at the update that weighs it, while a play chosen with no node free waits, as any play does;
       - a paused voice keeps its place whatever its rule, as a pause is the program's: it goes virtual held and comes
         back where it held, and its rule applies from its resume, so one resumed and not chosen is virtual by its rule
         from then, one of `Kill` freed;
       - sfx's bed, the scene's virtual voice, is sent far off rather than outnumbered: an emitter of its own moved 2 km
         away, where it is heard 66 dB down, under the threshold whatever the count, so it goes virtual alone and the
         steals the scene holds are unchanged. It plays on the master, fading over 0.1 s, so its fade out and its fade
         in each span 37.5 quanta of the golden. Every render, replay and live run reads it after each update, its clock
         to the frame, so a route that counts it otherwise fails at the update where it does. A frame a second late can
         make two of its cues before one update, which weighs it as the second leaves it, the cues being 50,176, 45,824
         and 38,400 frames apart, and the rule follows: the bed played where the first shot's cue has sent it off is
         virtual from its first frame and first starts where it comes back; one brought back before the update due to
         make it virtual is never virtual; and one stopped by the update that brings it back never comes back. The
         gate's runs on the web hitched by 1000 ms found the second, on the isolated route in Firefox and Chrome for
         Testing, and the third, on the page route in Chrome for Testing, and a crafted landing holds each of the three
         offline, each red against the rule before it.
     - **Turned down:** virtual voices on one-shots only, the loop waiting for sound definitions as data (step 4); a
       fade out alone, as Wwise documents, and no fades, as SoLoud has, each clicking when a loud voice comes back; a
       minimum time virtual, which can bring an important voice back late, and a sort at each update with no margin, as
       FMOD and Unity, which fades voices at a threshold out and in 60 times a second; and `keptCapacity` or
       `totalVoiceCapacity`, a word of our own and one that reads as counting the fading voices.
     - **The peers** (RESEARCH.md § 24.1): Wwise alone documents a fade when a voice goes virtual, one audio frame, and
       none a fade back in; none documents a margin, Unreal re-checking a virtual loop every 0.1 to 3 s by distance;
       SoLoud steps a ticking inaudible voice by its play speed each mix block, wrapping a loop and stopping a one-shot
       at its end, and Unreal's experimental seek factors in pitch.
127. **Decided on 2026-12-23: a sound's cooldown runs from its last play taken and refuses a play inside it, and a
     sound's definition is a record any std backend reads, its buffers and bus named and resolved by the program**
     (AUD-30's step 4; decisions 2, 36, 103, 104 and 126; RESEARCH.md § 24.5). The owner took both recommendations, then
     the FMOD-style names.
     - **The problem.** A sound triggered many times at once, twenty bullet impacts in one frame, stacks copies of one
       sample that phase and clip; a voice limit keeps the count down but still plays them together. And a sound is
       made only in code today, so an editor's file or a game's content records cannot define one without each program
       writing its own mapping onto `SoundOptions`.
     - **The cooldown, FMOD's rule:** `SoundOptions.cooldown`, seconds, 0, none, by default, the least time between two
       plays of one sound, every copy of it sharing it. It is measured on the mixer's clock, the frame each play is
       stamped at, from the last play taken, so of the plays one frame makes the first is taken and the rest refused. A
       play inside it is `AudioError::TooSoon`, checked once the sound is known to be the mixer's and before anything is
       picked or drawn, so it steals no voice and moves no pick, round or random draw, and nothing changes. FMOD
       Studio's event Cooldown is the same rule, per event, from "has started to play", the instance not starting.
     - **The record, read by any std backend:** `audio::sound::SoundRecord`, `@generate(Serializable, Deserializable)`,
       each field `@field(default)` with `SoundOptions`' default and name, `voiceLimit` an `int64` on the wire, as kama
       gives an `isize` no wire form; `bus`, a name, empty for the master; and `variations`, a list of
       `VariationRecord`s, each a buffer's `name` and its `weight`, 1 by default, as Godot's randomizer's streams are.
       `Sound.fromRecord(mixer:, record:, assets:)` makes the sound, resolving each name through `SoundAssets`, a
       contract the program implements, `bufferNamed(name:)` and `busNamed(name:)`; a name it cannot resolve is
       `AudioError::NotFound`, Web Audio 1.1's `NotFoundError`; and a value out of its range answers as
       `Sound.make` does. The package names no format: JSON, KBIN or a tool's own is the program's, and a layer of
       data merges into a record through std's `merge…` reads. Godot saves its randomizer by its engine's serializer,
       naming each stream by reference, and FMOD looks an event up by path once its bank is loaded.
     - **Named by the owner the same day:** `cooldown`, `TooSoon`, `SoundRecord`, `VariationRecord`, `SoundAssets` with
       `bufferNamed(name:)` and `busNamed(name:)`, `NotFound`, and `Sound.fromRecord`, FMOD's names where it has them.
       Unreal's `retriggerTime` and `SoundDefinition` were the other set.
     - **Settled in the layout, for the owner to object to:**
       - the cooldown is time on the context's clock, in seconds, finite and from 0, else `Range`, as a fade is: it is
         weighed in float64 against the frames since the last play taken, never turned into a frame, so no length
         overflows; a play is refused while those frames are less than the cooldown's, so one at its end is taken;
       - a play taken is one answered with a voice, virtual from its first frame or waiting for a node among them; a
         play refused for any reason does not move the cooldown;
       - a record is the program's data, not the package's state: what std draws for it is the program's, and
         `fromRecord` copies what it needs into the sound's state, drawn from the mixer's memory as `make` draws it;
       - the record's enums cross by their names, `StealRule`, `PickRule`, `VirtualReturn` and the lower tier's
         `DistanceModelType`, each marked to.
       - `fromRecord` checks every value as `make` does before it asks any name, so a value out of range answers the
         same from code and from data, then resolves each variation's buffer as it fills the sound's variations, and the
         bus last: a name not resolved gives back what was drawn, as every refusal changes nothing (built 2026-12-23);
       - `examples/sfx` defines its three sounds in data, `assets/sounds.json` read with its WAVs, so the record is held
         by a golden as well as by its cases; its web code then carries std's JSON reader of them, about 11.8 KB after
         brotli, the example's choice of format, not the package's (built 2026-12-23).
     - **Turned down:** per sound and per emitter, Unreal's Limit to Owner, a table of last plays for each emitter, for
       a case a game meets by setting no cooldown on its footsteps; from the last play's end, which no peer does and
       which a looping sound could never pass; a play queued until the cooldown passes, which no peer does and which
       plays a hit's sound after the hit; `SoundOptions` itself serializable, which changes `voiceLimit`'s type in the
       API and leaves the variations and the bus in code; the package reading a JSON file of its own, which imposes a
       format on every program; and no record in the package, which leaves every program to write the same mapping.
128. **Decided on 2026-12-23 and 24: a bus carries an effect chain, a node's DSP state is drawn at its make from the
     program's memory, and a filter's tail runs until its state is silent** (AUD-30's step 5; decisions 2, 4, 6, 36, 44,
     73, 104, 105 and 120; RESEARCH.md § 24.6). The owner took the first and third recommendations as asked. Of the
     second, a pool declared for each kind, the owner asked "is option 1 the production answer? what do peers do?": it
     was not, and the answer drawn at the make, offered next with the peers read, was taken.
     - **The problem.** Step 5's nodes are FEATURES rows whose example is `examples/sfx`, and a built row takes its
       example's measured costs, but sfx plays only through the upper tier, its voices into a bus and a bus a `GainNode`
       into its parent's, with no place for a lower-tier node on that path. A biquad keeps 4 float64 a channel between
       quanta and a compressor a 6 ms delay line a channel, where a node's make drew nothing and its slot held no state of
       its kind. And a filter rings after its input stops, where the render passed a node with silent input and the
       lifetime walk freed a released node nothing fed, so its ring-out would be cut.
     - **A bus's effect chain:** `audio::sound::Bus` holds an ordered chain of lower-tier nodes the program makes on the
       mixer's context, wired between the bus's level and its parent, the bus rewiring its neighbours as one is added or
       removed, so the mixer still knows its whole path. It is the peers' shape: FMOD's `ChannelGroup::addDSP`, Godot's
       `AudioServer.add_bus_effect`, and Wwise's and Unity's effects on a bus. Its names are asked when its part comes.
       Step 6's sends and its sidechain compressor build on it.
     - **A node's state drawn at its make, as a buffer's samples are (decision 44):** a node of a kind with state draws
       it at its make through its context's `AudioMemory`, sized by its kind, its options and the context's declared
       channels, so a change of the input's channels never draws again; with no room the make is `OutOfMemory` and
       nothing changes. Its address crosses to the audio side in the command, as an `Install`'s samples do; on the page
       route the far side draws its own block for it as the flush arrives, as it draws an install's (decision 73), a
       make whose block could not be drawn refused and counted at its landing. The program side gives the state back
       once the way back reports the node freed, never the audio thread. A context declares its node slots, and the
       bytes are the allocator's, as kyoten's Budget sizes an `Arena`. A node of a kind with no state still draws
       nothing. Every peer read draws a node's state when the node is made, from the allocator it was handed:
       miniaudio's `ma_biquad_node_init` and `ma_delay_init` through the program's callbacks, a delay's buffer sized by
       its config; Chromium's handler and Firefox's engine with the node, and again on the audio thread when the input's
       channels change (`CheckNumberOfChannelsForInput`, `mBiquads.SetLength`), which sizing at the context's channels
       avoids; Godot's `AudioEffect.instantiate()`; and, from their APIs, unread at source, FMOD's DSPs from the memory
       `Memory_Initialize` was handed, a Wwise plug-in's `Init` through the allocator it is given, and JUCE's
       `prepareToPlay`.
     - **A filter's tail runs until its state is silent, Firefox's rule (`Biquad::hasTail`):** a node with a tail
       renders on silent input while any of its state is not 0, its block cleared first, and is kept by the lifetime walk
       while it does (decision 4's "a tail not yet silent"); its state below float32's least normal is flushed to 0 at
       each quantum's end, as both browsers flush, so its tail ends exactly where its output would be all zeros: nothing
       is cut, nothing is computed, and the render is the same bits as a filter that never stops. A compressor's tail is
       its delay line's, until every sample in it is 0.
     - **Turned down:**
       - for the effects, the program wiring a bus's `GainNode` itself, raw Web Audio, which a bus's drop or a voice
         node's rewiring (decision 119) can cut; and the lower tier alone until step 6, which leaves built nodes in
         FEATURES rows marked planned with no budget;
       - for the state, a pool declared for each kind (`filterCapacity`, `compressorCapacity`), which no peer has, which
         refuses a filter while compressor slots sit idle, and which every later kind sized by its options (a
         `DelayNode` by its `maxDelayTime`, an `AnalyserNode` by its `fftSize`, a `ConvolverNode` by its impulse
         response) would either hold at its largest or build on a sub-allocator; one pool shared by every kind, whose
         chunks fit a biquad's 8 doubles or a delay line, not both; and every slot paying for the widest state, about
         2.4 MB a context for the compressor's delay lines alone, which decision 105 turned down for parameters;
       - for the tail, Chromium's tail time, computed from the coefficients at each change (the impulse response below
         1/32768, a root finder for a repeated pole), capped at 30 s, after which the state is cleared: it frees a filter
         sooner, but cuts its ring below 16-bit resolution rather than at silence, and costs a computation at each change.
     - **Applied in step 5b (2026-12-24),** two rules the decision left to its part, each forced by what it decided:
       - **A make the far side has no room for** is refused and counted at its landing, as decided, and so is every
         command naming that node but its release, which the far side answers itself, reporting the node freed at its
         next post. Without it the program side's row would stay held for the context's life: the audio side never
         held the node, so it never reports it freed, and the program side frees a row only on that report.
       - **A filter muted in a cycle ends its tail there:** a muted node is passed over by the render, so its state
         would never fall silent and the walk would keep it, released, for good. Its state is cleared where the search
         mutes it, so it starts from silence should the cycle open, and the walk is due if it is released. The random
         graphs of the lifetime walk's oracle found it, a released filter still held 120 quanta after everything was
         let go.

129. **Decided on 2026-12-24: a bus's effects sit before its level, behind an input every bus is made with; its chain
     is changed by node, in Godot's word; it takes no count of its own; and a bus's drop cuts its effects from it**
     (AUD-30's step 5c; decisions 6, 8, 44, 104, 119 and 128). The owner took each recommendation as asked, and of the
     input first asked "what is the production answer and what do others do?": the input at every bus's make was, and
     it was taken with the peers read.
     - **The problem.** Decision 128 put a bus's chain between its level and its parent, so a compressor on a bus
       would see it after its level, and turning a bus down would make it compress less. Before the level, whatever
       feeds a bus must feed the chain's head, where every voice node and child bus connects into the level itself:
       the master's 64 voice nodes wired at the mixer's make (decision 119), each seat keeping a copy of the level to be
       cut from it later.
     - **Before the level, reversing that part of decision 128:** a bus's children feed its input, then its effects in
       order, then its level, then its parent. It is Godot's order (`audio_server.cpp`'s `_mix_step` runs a bus's
       effects, then its `volume_db`, then adds it into its send bus) and a DAW insert's: a compressor sees the bus's
       mix whatever its level. The option as asked said only a bus with effects would pay a node, which holds only for
       an input made at the first effect; the next question weighed that.
     - **An input made with every bus, the master too:** a `GainNode` at 1, which a voice node and a child bus feed and
       a seat keeps a copy of, so an add or a remove rewires only that effect's two neighbours, three commands, and no
       voice node is touched. Every peer read has a bus's entry from its make: Godot's bus is a buffer its children mix
       into before its effects; Tone.js's `Channel` makes its `input` (a `Solo`) and its `output` (a `PanVol`) in its
       constructor, and a `connect` into any of its composites lands on `.input`, Web Audio's idiom of a fixed entry
       node (`Channel.ts`, `ToneAudioNode.ts`); and, from its API, FMOD's channel group's DSP chain always exists, its
       fader one DSP in it. None moves a bus's children when an effect comes or goes. It costs each bus one of the
       context's declared node rows and one connection (sfx: 3 rows), and a gain of 1 over its channels a quantum while
       it sounds, which sfx's records measure.
     - **Named by node, Godot's word:** `addEffect(node:)` appends; `insertEffect(node:, at:)` inserts at `at`, an
       index at the end or past it appending, as Godot's `add_bus_effect` does at `p_at_pos >= size`;
       `removeEffect(node:)` takes the node itself, as FMOD's `removeDSP` takes its DSP, so a removal never shifts what
       another index means; `effectCount()`.
     - **No count of its own:** an effect is a node, its row counted by the context's declared node slots (decision 6),
       so a chain adds no limit. Each effect's place is drawn from the mixer's memory at its add, `OutOfMemory` with no
       room and nothing changed, and given back at its removal, as a node's state is (decision 128) and a buffer's
       samples (decision 44). Godot's bus effects are a `Vector` with no limit.
     - **Cut at a bus's drop:** at its last copy's drop nothing can play into it (a voice holds its bus while it plays,
       its fade included, as amended below),
       and it cuts the connections it made around each effect and drops its handles to them, so each is free for
       another chain at once. A tail still ringing is cut there, as `removeEffect` cuts one. Godot's `remove_bus`
       deletes its bus under its lock, the effects with it (read at source).
     - **Applied, each forced by the above:**
       - **A bus holds each of its effects,** a counted handle to the node, as Godot's `Bus::Effect` holds its
         `Ref<AudioEffect>`, so a node the program drops stays in the chain until its removal or the bus's drop; the
         program keeps its own handle to set its parameters.
       - **A node is in one chain at most,** a second refusing it as `InvalidState`, as FMOD answers
         `FMOD_ERR_DSP_INUSE` (from its API): a node is its own instance, where Godot's effect is a resource its bus
         instantiates for each channel (`_update_bus_effects`). The context marks a node's row while a chain holds it.
       - **A chain holds the backlog's room for its own cut:** a drop cannot be refused, and its cut is one command for
         each connection the bus made around its effects, N + 1 for N effects, so the chain keeps that room back from
         the context's declared commands (decision 8) while it holds them, and a drop sends its cut at once, behind
         every command before it. A cut put off to the mixer's next update, as decision 119 cuts a voice node at rest,
         would keep an effect in use until then; and one sent at a flush behind later commands, as a release is, would
         cut a connection made again since.
       - **Each refusal changes nothing:** a node of another context, and the destination, which ends every mix,
         `InvalidAccess`; a node with no input, a source, `IndexSize`, as `connect` refuses one; `insertEffect` at an
         index below 0, `IndexSize`; a node in a chain already, `InvalidState`; `removeEffect` of a node the bus's chain
         does not hold, `InvalidAccess`, as `disconnectFrom` refuses a connection not held; then, each checked before
         anything is sent, the backlog's room, `TooManyCommands`, a connection's, `TooManyConnections`, and the
         mixer's memory, `OutOfMemory`.
       - **An effect's other connections are the program's:** the bus makes and cuts only the connections around it in
         its chain, so an effect may also feed a tap of the program's, and a program that cuts one of the chain's
         connections itself breaks its bus's path.
       - **Each effect keeps its state through its neighbours' changes,** where Godot's `_update_bus_effects`
         instantiates every effect of a bus again at each add or remove, restarting their state.
     - **Turned down:**
       - for the placement, the chain after the level, as decided, where a bus's level moves what a compressor on it
         sees, FMOD's `addDSP` at its head among them (from its API); and either side for each effect, FMOD's offsets
         around its fader, the largest API, with both wirings to hold;
       - for the input, one made at the first effect: that add moves every child wired into the level (on the master,
         64 voice nodes and its child buses, about 130 commands at once, refused whole without room), the mixer
         re-pointing each seat, and the last removal moves them back: two wirings to hold, and an add whose cost is the
         bus's children's, which no peer has;
       - for the names, Godot's by index (`remove_bus_effect(bus, index)`, `swap_bus_effects`), where a program tracks
         how its indices shift, and FMOD's (`addDSP(index, dsp)`, `getNumDSPs`), "DSP" naming what the package calls a
         node;
       - for the count, a declared `effectCapacity` with `TooManyEffects`, a second limit on what the node slots
         already limit;
       - for the drop, the chain rung out first, which keeps an effect the program still holds in use for a time it
         cannot know.
     - **Amended the same day: the chain is the lower tier's, a public `audio::EffectChain`,** which a bus holds from its
       input to its level. Built as first recorded, the chain reached into the lower tier's internals (a node's handle
       of any kind, a row's mark, the backlog's room held back), where decision 2 builds the upper tier on the lower
       tier's public API alone, so that nothing it does is out of a graph program's reach. Found while building it and
       asked, the owner took a public chain over keeping it internal with decision 2 amended, and its name `EffectChain`
       over `InsertChain` and `NodeChain`. It is FMOD's shape, whose Core API carries `ChannelControl::addDSP` under
       its Studio's buses, and a DAW track's inserts (decision 2) need the same chain.
       - `EffectChain.make(from:, to:)` connects `from` to `to`, its path with no effects, and holds both ends;
         `add(node:)`, `insert(node:, at:)`, `remove(node:)` and `count()` are the bus's words without "Effect", and a
         bus's `addEffect`, `insertEffect`, `removeEffect` and `effectCount` pass through to it.
       - Its drop cuts its whole path, from its make: with no effect, its ends' connection. So it holds back N + 1
         commands for N effects from 0, one from its make, and a bus's input and level are cut apart at its drop, with
         nothing left to play into it.
       - Each effect's place is drawn from the context's memory, not the mixer's: the lower tier draws from its context's
         (decision 36), the program's memory as a mixer's is.
       - Its refusals gain one: one of its own ends as an effect, `InvalidAccess`. Of its make: ends of two contexts,
         `InvalidAccess`; a `to` with no input, `IndexSize`; and the backlog's and the connections' room for its connect
         and the command it holds back.
       - The destination's handle answers a hold that counts nothing, as the listener's does, so a chain may end at
         it, as a graph program's master chain would.
     - **Amended on 2026-12-25: a voice stopped or stolen holds its bus until its fade's end is read,** which amends
       decision 104's "a voice holds its bus while it plays" to count the fade as playing. Found while building the
       chain: a stop frees its voice at once (decision 121), and the voice's row held its bus, so a bus the program had
       dropped went with its last voice's stop, its chain cutting its input from its level mid-fade, a click where
       decision 119 hears a fade through a dropped bus out; the pool's `droppedBusComesBack` caught it. The owner asked
       whether keeping the bus for the fade was the production answer and what the peers do, then took it ("yes, record
       option 1 and build it").
       - **The rule:** the voice node's seat keeps a copy of its voice's bus from the stop or the steal that frees the
         voice to the update that reads the node's end, which drops it. So a dropped bus's place, its effects and its
         rows come back one fade later, a bus made in that fade at a full `busCapacity` refused as `TooManyBuses`, and an
         effect it held refused by another chain as `InvalidState` until then, as decision 121 already gives a dropped
         bus's rows back only once its voice nodes are at rest. A voice freed at its node's end holds nothing past that
         update.
       - **The peers:** FMOD Studio makes a bus's channel group on demand, and it "only exists if at least one event
         instance routes into the bus" (its 1.05 notes; `Bus::lockChannelGroup` keeps one longer), while
         `FMOD_STUDIO_STOP_ALLOWFADEOUT` "Allows AHDSR modulators to complete their release, and DSP effect tails to
         play out" (its header, as the fmod-oxide binding quotes it): an instance fading holds its buses, this rule. Godot
         sends a player whose bus is gone to Master (`AudioStreamPlayer.bus`), heard without that bus's effects and
         level. FMOD's own pages gave no text to the fetch, so its stopping state and `ChannelGroup::release` are unread.
       - **Turned down:** the mixer keeping a dropped bus's chain until nothing fades through it, which gives the bus's
         place back at once but adds a second lifetime to the mixer beside the bus's own; and cutting at once, a click.
       - **What it leaves:** an effect still ringing after the last fade through its bus is cut at the bus's drop, as a
         removal cuts one, where FMOD lets a tail play out too. A biquad's tail is a few milliseconds; a long-tailed
         effect (a delay, a reverb) would need the chain kept until its level is silent, proposed when one is built.
       - **Settled in its build, for the owner to object to: a bus is one counted handle to its state,** which holds
         its input and its level beside its chain, where a bus held its node beside that handle (step 5's first part).
         Measured in sfx's record: a whole handle held by each seat, its two nodes' handles with it, cost 168 bytes a
         seat natively and 96 on wasm32, 13,440 and 7,680 at the mixer's 80 voice nodes, and each voice's row had grown
         by the input's handle. One pointer costs 8 and 4, and sfx's mixer and scene draw 23,264 bytes less natively and
         13,872 less on wasm32 than before the chain, the effects included. Its nodes are declared after its chain and
         its parent, so they drop in the order they did when the handle held them.

130. **Decided on 2026-12-25: `DynamicsCompressorNode` runs WebKit's kernel, as Chromium has it** (AUD-30's step 5d;
     decisions 3, 14, 118 and 128; RESEARCH.md § 24.7). The owner took the recommendation as asked, with the
     measurements below.
     - **The problem.** The spec fixes the compressor's frame: a 6 ms look-ahead, its `[[detector average]]` and
       `[[compressor gain]]`, and a makeup gain of (1 / curve(1))^0.6. It leaves the knee's shape, the envelope's rate
       and the detector's curve to the user agent. Its definitions of attack and release, "The amount of time (in
       seconds) to reduce the gain by 10dB" and to increase it, are not what either browser does, and both browsers run
       one kernel. So a kernel had to be chosen, and with it how the node sounds.
     - **WebKit's kernel, as Chromium's `dynamics_compressor.cc` has it:** an exponential knee whose constant
       `KAtSlope` finds in 15 steps of bisection; the detector's saturating release of 2.5 ms; the envelope's rate
       computed once a division of 32 frames, an attack from the largest difference seen and a release from a
       polynomial over the compression in 5 dB zones; the asin and sin warps; the makeup gain; and the louder channel
       detecting for both, in float. Ported line for line into a C probe (`.scratch/aud30-step5d/kernels.c`), it holds
       Chrome 157's own samples to −146 dB of their power, its largest difference 1.2e-7, and their timing to 0.01 ms.
       So a program written for Web Audio's node hears on every platform what Chrome and Edge render. Firefox wraps the
       same kernel in pre-emphasis and de-emphasis filters: the same on DC, and −2.7 dB of Chrome's power on noise.
       Chromium dropped those filters, and they are not ported.
     - **What it costs:**
       - Its times are not the spec's definitions, as in both browsers. At an attack of 0.003 its gain falls 10 dB in
         1.56 ms on a step of 47.5 dB, and at a release of 0.25 it rises 10 dB in 45.7 ms.
       - Its knee bends a curve of ratio 1 by up to 0.4 dB, where the spec's third part, x / ratio, is the identity.
       - It took 0.70 ms of an M4 core a second of audio in the probe, against the textbook's 0.38.
       - It is code derived from WebKit's, under its BSD licence ("Copyright (C) 2011 Google Inc."), whose second
         clause has every program built with it reproduce the notice. That makes the package's first
         `THIRD-PARTY-NOTICES.md`, and a line in every game's.
     - **The peers:** both browsers run this kernel. Godot's compressor is a hard knee and a one-pole in dB on the
       louder channel, its attack and release time constants (`exp(-1 / (t * sample_rate))`). JUCE's is a power law
       above a hard threshold, after a one-pole on the linear level whose constant is `exp(-2π · 1000 / (fs · ms))`.
       Faust's `compressors.lib` builds the design of Giannoulis, Massberg and Reiss (JAES 2012): a quadratic knee in
       dB and a one-pole switching between attack and release. FMOD's, Wwise's and Unity's are closed.
     - **Turned down:**
       - the textbook design, the paper's as Wright and Välimäki restate it (DAFx 2022) and Faust builds it: a
         quadratic knee placed from the threshold, as the spec places the knee, and a branching one-pole on the gain in
         dB, its attack and release time constants, 63 % of a move in exactly each. It sits on its curve exactly and
         cost about half, but sounds unlike either browser's node, −16 dB of Chrome's power on noise;
       - the spec's definitions taken literally, the gain slewing 10 dB per attack or release. It is the only kernel
         that meets them, but it is slow on deep moves, 63 % of a 47.5 dB attack in 9 ms at an attack of 3 ms, and it
         distorts most: a 100 Hz sine's harmonics at −46.2 dB of its fundamental, against WebKit's −53.6 and the
         textbook's −54.5.
     - **What it leaves:**
       - Step 6's sidechain compressor is the mix's own, since the spec's node has none ("Side-chaining is not
         supported"). Its design is asked then, and the textbook's is the one measured here.
       - The tail: decision 128 ends a compressor's with its delay line, but WebKit's gain goes on releasing on silent
         input after that, which Chromium renders for 1.625 s. Where the tail ends is laid out first in 5d's build.
       - Its arithmetic: Chromium's float, which the probe holds to Chrome's samples, or float64 rounded once, as the
         package's other DSP is worked (decision 118's voice, step 5's filter and panner). Each is measured against
         Chrome's samples in the build before one is taken.
       - The rest of the node's shape is laid out in that build too, each part as Web Audio's draft and Chromium have
         it: `makeupGain` and its automatic value, `reduction`'s metering, and its channels.
131. **Decided on 2026-12-25: the compressor runs until its state rests, in float, on all its input's channels**
     (AUD-30's step 5d; decisions 1, 38, 118, 120, 128 and 130; RESEARCH.md § 24.8). These are the three parts decision
     130 left to the build. The owner took each recommendation. First the owner asked of the tail "is option 1 the
     production answer?", of the arithmetic "is this ONLY when runing on web in chrome? is that the production answer?
     is it cross platform?", and of the channels "what is the production answer? what do others do?". Each was
     answered with the measurements and sources below.
     - **The tail: a compressor whose input is silent is rendered until a quantum leaves its whole state as it found
       it, bit for bit.** That state is its delay line, detector, compressor gain, the largest attack difference and
       its meter. Its output is silent 6 ms after its input is, but WebKit's gain goes on releasing, and a node the
       render stops keeps its state frozen, so the next sound would start from it. Measured in the port:
       - the gain settles 0.13 to 2.4 s into the silence, and the meter after 5 to 8 s;
       - every case at a release up to 0.5 s, and at 1 up to 47.5 dB of reduction, has its gain settled by
         Chromium's 1.625 s, so its samples are Chrome's;
       - at a release of 1 from 76 to 95 dB of reduction, the next sound after a pause is 43 to 50 dB from Chrome's,
         since Chrome freezes a gain still releasing and ducks that sound by 0.3 to 0.4 dB in its first 10 ms;
       - `reduction` reads its rest, −0.00013 dB, where Chrome's freezes at −0.04 to −22 dB.

       It is decision 120's rule for any skipped work, held by the rest oracle bit for bit. It is also decision 128's
       for the filter in one form: a tail ends once silence no longer changes the node's state, which for a filter is
       its state at zero. A node never fed keeps its make's state, as both browsers' do, so its first sound starts from
       the spec's `[[detector average]]` of 0. Its cost is the kernel's 0.70 ms of a core a second of audio for those
       5 to 8 s, then nothing.

       Every peer stops a silent effect after a fixed time, because none sees inside the effect:
       - Chromium at 1.625 s, five of its meter's release constants, which its comment calls "a tradeoff";
       - Godot once a bus has stayed under −60 dB for 2 s (its project's `audio/buses/channel_disable_threshold_db`
         and `channel_disable_time`), unless the effect's `process_silence()` says otherwise, and its compressor's
         does not;
       - plug-in hosts at the tail length a plug-in reports (VST3's `getTailSamples`, Audio Units' `TailTime`, JUCE's
         `getTailLengthSeconds`);
       - Firefox at once, when nothing plays into it, cutting even its delay line's 6 ms.

       Here the engine runs the kernel itself, so it can stop exactly where stopping changes nothing. Turned down:
       - Chromium's 1.625 s: Chrome's `reduction` too, but a gain still releasing is frozen, a meter is stuck while
         nothing plays, and the rest oracle would need an exception;
       - the draft's 6 ms, its look-ahead alone: a quiet sound after a pause starts ducked by the frozen gain, up to
         2.8 dB in its first 10 ms at the defaults and up to 28 dB at deep settings.
     - **The arithmetic: the kernel's own float, as WebKit wrote it and Chromium runs it,** departing from decision
       118's float64 rounded once for this kernel alone. Float's rounding is part of how the kernel sounds:
       - its detector stalls 260 ulps under 1, where a release step falls under half an ulp, and the asin warp makes
         that a resting gain of 0.99646, −0.00013 dB, where in float64 it climbs to 0.9999998;
       - in float64 the kernel is −50 dB of Chrome's samples at worst, its largest difference 0.05, on slow attacks;
       - on musl's libm it is −128 dB or better in 28 of the 29 cases, and −77 dB at a threshold of −60 (2.6e-5),
         where the knee's 15 steps of bisection turn on `log10f`'s last bit: its constant is 122.197 on Apple's libm
         and 122.253 on musl's, the knee's end 0.003 dB apart.

       It is the same on every platform: the package never uses the browser's node, its one engine running the kernel
       natively and in its Wasm Audio Worklet in every browser (decision 1). `reproducible-float` gives every `sin`,
       `exp`, `pow`, `log10` and `asin` from musl compiled into the program, so the node's golden is one hash on every
       leg. Chromium calls its bundled fdlibm's `powf`, `asinf` and `exp` but the platform's `powf`, `log10f`, `exp` and
       `sin`, the knee's bisection among them, so Chrome itself may differ by OS at a setting like that one. Production
       DSP runs in float32, as Godot's and both browsers' compressors do. Decision 118's float64 serves DSP whose
       reference is a formula, and this kernel's reference is its own float code. Turned down: float64 rounded once,
       a node unlike the one Web Audio's programs are written against.
     - **The channels: every channel of its input, up to the most a node carries, one gain for all, set by the loudest**
       (WebKit's detection over any count, as Firefox runs it on its input's). Its output has its input's channels, so
       mono stays mono. This grows past Web Audio's cap of two, whose `NotSupported` the package does not raise, since
       a context carries 1 to 32 channels and a capped compressor would down-mix a 5.1 bus. The peers:
       - Chromium always outputs two, a mono input copied into both;
       - Firefox keeps its input's channels, at most two by the node's cap, the loudest driving one gain;
       - Godot compresses a bus's stereo pairs apart, each its own effect instance, so a surround bus's image can move;
       - JUCE's `dsp::Compressor` gives each channel its own envelope.

       FMOD's and Wwise's pages refused the fetch again. Turned down: at most two, the draft's, and always stereo,
       Chromium's, each down-mixing a wider bus.
     - **Applied, not asked:** `makeupGain` is the draft's k-rate `AudioParam` with its `"automatic"` default, which is
       (1 / curve(1))^0.6 on WebKit's curve, as Chromium's post gain is, and is refused as `InvalidState` while
       automatic. `reduction` is Chromium's meter, read on the program side as a parameter's value is (decision 3).
       The package's first `THIRD-PARTY-NOTICES.md` carries WebKit's notice (decision 130).
     - **sfx's use, asked once it was built** (the owner, 2026-12-25: "On the master (Recommended)"): `examples/sfx`
       puts one compressor at Web Audio's defaults on its master's effect chain, before the destination, where a game
       puts its master compressor or limiter, as FMOD's and Wwise's master buses and Unity's mixer do. It was asked with
       its cost: in the Linux container on aarch64, two passes of sfx's scene went from 169,514,651 instructions to
       290,652,898, 71 % more, about 20.2 million a second of audio. That is WebKit's kernel itself, five libm calls a
       frame, and the C reference costs as much on the same toolchain. Turned down: one on the shots' bus alone, which
       costs the same, since a compressor runs while its bus sounds and for its 5 to 8 s settle after; and none until
       step 6's ducking, which would leave the node built and no example to hold its budget.
132. **Decided on 2026-12-25: a meter is a node that passes its input through, its ballistics run on the audio side,
     and it gives a peak and an RMS a channel and the loudest across them** (AUD-30's step 5e; decisions 3, 9, 120 and
     129; RESEARCH.md § 24.9). Three questions, asked once FMOD's, Wwise's, Godot's, Unity's and Unreal's meters and
     Web Audio's `AnalyserNode` were read. The owner took the second and third recommendations, and of the first asked
     "I'm not sure what the issue and solution is... I assume option 1 is the production grade solution and the one
     chosen by some of th peers?". It was answered as below, and the owner took it: "I will take your rec".
     - **A reading is the meter's ballistics, run on the audio side over every sample.** The program reads once a
       frame, in `update()` (decision 9), and about six quanta pass between two reads at 60 frames a second. A meter
       that kept the last quantum alone would let a sound shorter than a frame come and go unseen, a shot's crack
       never moving a level bar, and no smoothing on the program side recovers what it never received. So the peak
       rises at once to the loudest sample and then falls at a release, with a hold, and the RMS is the square root of
       an exponential average of the squares over a time constant. The snapshot carries the values each quantum's end
       leaves, so a read sees a shot fired since the last one, fallen at most one frame's release. A release of 0 is
       the raw quantum. This is Wwise's Meter effect (attack 0 s, hold 0 s, a release of 10 dB in 0.1 s by default)
       and Unreal's Synesthesia meter (attack, release and peak hold), as a desk's peak meter moves.
       Turned down:
       - the last quantum, raw, which Godot's bus peak and FMOD's metering give. A peak in a step not read is lost,
         and Godot's own editor adds a fall of 60 dB a second on the main thread over what it happened to read;
       - everything since the last read, accumulated until `update()` takes the snapshot. No peer does it with a
         polled read: Wwise hands every frame to a callback and Unreal queues every result. Here
         `TripleBuffer.publish()` learns whether the last copy was taken only from its swap, after the next copy is
         staged, so a quantum could fall in two readings.
     - **Where: a lower-tier node that passes its input through unchanged and meters it,** as Web Audio's
       `AnalyserNode` passes its input through, and Wwise's Meter effect measures "without modifying it". It goes
       anywhere in a graph, in a bus's effect chain before its level (decision 129) or between any two nodes. The upper
       tier's `Bus` takes one after its level when its options ask for it, after the fader and before its parent, where
       Godot and Wwise meter a bus. Only what is metered pays. Turned down:
       - a switch on every node, FMOD's `DSP::setMeteringEnabled(input, output)`: every kind's render gains the check,
         and every node's row the room, whether it meters or not;
       - every bus, always, Godot's: every bus pays whether read or not, and a program on the lower tier alone has no
         meter.
     - **Its values: a peak and an RMS a channel, up to the 32 a node carries, and the loudest across them a reading of
       its own,** for one bar or for a game's own use. FMOD (32), Wwise, Godot (a stereo pair each) and Unreal give a
       value a channel. Turned down: a channel each alone, the program taking the loudest itself; and one value of a
       mono down-mix, `AnalyserNode`'s, where a sound panned hard left reads lower than one in the middle and a surround
       mix's channels cannot be told apart.
     - **Applied, not asked:**
       - readings are linear, 0 for silence, as Web Audio's gains and FMOD's and Wwise's meters are, never −200 dB;
       - they cross as values the render sets, as the compressor's `reduction` does (decision 131), each staged only
         where it changed (decision 120);
       - the node's names, its defaults, its tail once its input is silent and a bus's option are laid out in the
         build, the RMS's time constant read from the meters' standards first.
     - **The names and the release, asked at the build's start** (the owner, 2026-12-25: "IEC's 20 dB in 1.7 s
       (Recommended)" and "MeterNode, bus hands it out (Recommended)"; the standards in RESEARCH.md § 24.9):
       - **`audio::MeterNode`,** made with `MeterOptions` and read directly: `peak(channel:)`, `rms(channel:)`,
         `loudestPeak()`, `loudestRms()` and `channels()`, each from the snapshot the last `update()` took, so a frame's
         readings are of one quantum. `attack`, `hold`, `release` and `rmsTime` are attributes set at any time
         (decision 106). A metered bus hands out its node, `Bus.meter()`, as `inputCopy()` hands out its input, so a
         meter is read one way. `BusOptions.meter` is an `Optional<MeterOptions>`, `None` by default. Turned down: the
         readings copied out as one value, `MeterLevels`, one more type for what the snapshot already holds whole.
       - **The release starts at IEC 60268-18's, 20 dB in 1.7 s,** the digital peak programme meter's, as IEC
         60268-10's Type I's return is: 0.85 s for each 10 dB, the unit Web Audio's compressor gives its `release`
         in. A bar reads as a desk's does, about 0.2 dB a frame at 60 frames a second. A game that drives gameplay from
         a level sets a faster one. Turned down: Wwise's Meter default, 10 dB in 0.1 s, about 1.7 dB a frame, jumpy as
         a bar. Its attack and hold start at 0, as Wwise's do, the digital meter's integration being under 5 ms.
       - **The RMS reads 99 % of a steady level in its `rmsTime`, 0.3 s by default,** the VU meter's rise and fall
         (ANSI C16.5, IEC 60268-17), the one standard read that times an average. BS.1770's 400 ms and 3 s windows are
         the loudness meter's, FEATURES' Loudness row.
     - **sfx uses one in step 6, where a bus's level drives a game parameter,** asked once the meter was built, with its
       cost measured in the Linux container: one on sfx's master, two passes of its scene 6.8 % more instructions,
       about 3.3 million a second of audio, its ballistics a third, the extra mix of the master's level into it two
       fifths, and its readings crossing back a fifth (`.scratch/ci5e/`). I first recommended its master metered and
       held by sfx's harness, never past 1. The owner asked "is that the productin answer? is that what the peers do?
       FMOD and Unity?", and it was not: a harness's check is a test's use. At run time FMOD's metering is off by
       default, enabled per DSP and "Slower", and a Studio bus has none; Unity has no meter at run time, its mixer's VU
       the editor's. A shipped game's meter mostly drives something from a level, as Wwise's Meter effect outputs a
       game parameter (music ducked under dialogue, a noise level for its AI) and Unreal's envelope follower and
       Synesthesia feed visuals and gameplay; a level overlay is a development build's, and a loudness check is
       BS.1770's, not a peak's. The owner took "In step 6 (Recommended)": step 6 builds game parameters and ducking,
       and sfx reads a bus's meter there to drive one, the steps' bus lowered while the shots' is loud, its cost
       measured with it; FEATURES' Meters row turns built then. Turned down: the master's check now, a test's use; and
       none in sfx, until a game uses one.
133. **Decided on 2026-12-25: a send sits in a bus's chain, a compressor takes a key, a snapshot ducks on an event,
     and a local game parameter belongs to an emitter or a voice** (AUD-30's step 6; decisions 2, 3, 104, 108, 129, 131
     and 132; RESEARCH.md § 24.10). Four questions, asked once FMOD's, Unreal's, Unity's and Godot's sends, ducking and
     parameters were read as a shipped game runs them, and Wwise's from the SDK pages saved for § 24.9, audiokinetic.com
     refusing every new page. The owner took the four recommendations.
     - **A send is placed in a bus's chain as an effect is:** between any two of its effects, after the last of them
       and before the level (pre-fader), or after the level (post-fader). A bus's mix goes only to its parent, so an
       effect many buses share, one reverb for a level, has no way in. A send hands a copy of the mix at that place, at
       the send's own level, to another bus, its return. Pre-fader, turning the bus down leaves the send as it was;
       post-fader, the send follows the bus's level, the usual for a reverb. FMOD's send is a DSP at an index of a
       channel group's chain, before or after its fader DSP, and Studio's "duplicates the audio signal at its position
       in the signal chain"; Unity's Send unit goes "anywhere in the signal chain" of a group, against its one
       Attenuation unit. Turned down: two fixed taps, before the level and after it, as Unreal's stages are fixed,
       which leave no send between two effects. A sound's own send, its level following distance (Wwise's game-defined
       aux sends, Unreal's submix sends by distance, Godot's area reverb, Unity's `reverbZoneMix`), comes with step
       10's reverb zones.
     - **A compressor takes a key:** the graph gains Web Audio's input index (`connect`'s `input`), and the compressor
       a second input, whose signal its detector reads, its gain falling on its main input in the same quantum. sfx
       turns its steps' bus down by hand when a shot plays and back up at a scripted quantum, but a game cannot know
       when a shot's sound ends, stolen or ringing out; a compressor keyed by the shots' bus lowers the steps by how
       loud the shots are, sample by sample, and lets them back by its release. FMOD Core's `SIDECHAIN` connection into
       its compressor, Unreal's dynamics processor's `KeySource`, Godot's compressor's `sidechain` bus and Unity's Duck
       Volume fed by a Send all duck at audio rate in the mixer. It goes past Web Audio, whose compressor has one
       input (decision 3, as amended: the model, not the limit), and the input index serves any later node of several
       inputs. Turned down: the meter's route alone, Wwise's Meter effect into a game parameter, heard an update late
       and at the frame rate, which misses a shot's first milliseconds; it stays, through game parameters, for a level
       driving what a compressor cannot.
     - **A duck on an event is a snapshot:** a set of level changes in dB on buses and sends, faded in and out over
       its times, which the program starts and stops, or which a bus's voices start while any of them sounds; several
       at once add in dB. A duck that follows the signal pumps with speech; dialogue lowers the music by a set amount
       while it plays. Unreal's passive sound mix modifier pushes a mix while a sound of its class plays ("Volume
       ducking is achieved using a Passive Mix Modifier"), and FMOD's snapshot is played as an event; FMOD's blending
       snapshots and Unreal's modulation volumes add in dB. AUD-31's snapshots grow the same object, overriding,
       intensity driven by a parameter, more properties and states, so one mechanism serves both. Turned down: a
       bus's duck option, the shape of Wwise's auto-ducking (its page unread), a second mechanism beside AUD-31's; and
       leaving it to the program, as Unity's scripts call `TransitionTo` and sfx sets its level today.
     - **A local game parameter belongs to an emitter or to a voice,** a voice's value over its emitter's, over the
       global one: Wwise's `SetRTPCValue` on a game object and `SetRTPCValueByPlayingID` on one playing sound. A car's
       emitter carries its RPM for every loop played there, and an unplaced voice can still take its own value.
       Turned down: a voice alone, FMOD's event instance, which leaves a value for every voice at an emitter set on
       each; and an emitter alone, which leaves an unplaced voice none.
     - **Applied, not asked:**
       - a send's level is a linear gain, 1 by default, as a bus's is (decision 104) and FMOD Core's send level, set
         and glided as a bus's level is (decision 108);
       - a send into its own bus, or into one whose mix reaches it, under it or sending back, is refused: the graph
         would take it and mute the cycle, as Web Audio's render does, silencing both with no error, where FMOD answers
         `FMOD_ERR_DSP_CONNECTION`;
       - a return is any bus, its input taking sends beside its children, as Unreal's submixes and Godot's buses take
         theirs, with no kind of its own;
       - built-in parameters follow FMOD's definitions, the only peer's read whole, in Web Audio's frame, each a
         voice's, worked at each update from the mixer's records: distance to the listener; direction, −180° to 180° on
         the listener's horizontal plane from its forward, 90 to its right; elevation, −90° to 90° from that plane, 90
         above; speed, the relative velocity's magnitude;
       - game parameters are worked on the program side at each update, before the voices are weighed, so a level they
         set counts in which are real, and sent by the lower tier's smoothed sets (decision 108); a meter drives one
         from the update before, as Wwise's Meter effect reads the frame before;
       - asked at their parts: how an emitter and the listener get a velocity, for speed (6e); a parameter's curves
         and its discrete and labelled kinds, with 6d's layout; and sfx's uses (6f), decision 132's steps lowered while
         the shots are loud now the key's to do, and its meter's game parameter asked again.
     - **A send's names, and its place by default, asked at 6a's start** (the owner, 2026-12-26: "Post-fader
       (Recommended)"): `Bus.addSend(to:, options:)` answers an `audio::sound::Send` (its level, its smoothing time and
       its return), post-fader unless `SendOptions.preFader` takes it after every effect and before the level;
       `insertSend(to:, after:, options:)` taps after one of the bus's effects; `removeSend(send:)` and `sendCount()`
       mirror the effects' calls. The lower tier's `EffectChain` gains taps, `addTap`, `insertTap` and `removeTap`: a
       node the chain feeds from a place without putting it in its path, fed by its last effect for a tap at its end
       whatever effects come and go, and by the effect before for one after an effect, re-pointed when that effect is
       removed. Post-fader by default because a send most often carries a shared effect, a reverb above all, which
       should follow its bus down, as a desk's effect sends are post-fader. Turned down: pre-fader by default, a desk's
       monitor send's; and a place named at every send, one more argument for the usual case.
     - **A key's wiring, and what turns it on, asked at 6b's start** (the owner, 2026-12-27: "A send into the compressor
       (Recommended)", and "Its key, chosen when made (Recommended)"):
       - *a bus feeds another bus's compressor through a send:* `Bus.addKey(effect:, on:, options:)` answers 6a's
         `Send`, at its own level, before or after the sending bus's fader, into the key of `effect`, a compressor in
         the chain of the bus `on`; several may feed one key, and one that would close a loop is refused. FMOD Studio's
         sidechain effect "creates a duplicate signal" with its own level, and Unity's Duck Volume "must have signal
         sent to them from at least one Send to be useful". Turned down: the compressor's bus naming its source, Godot's
         `sidechain` bus name, which gives a key one source, no level and a fixed place after the fader, so turning the
         shots down weakens the duck.
       - *a compressor is keyed at its make:* `DynamicsCompressorOptions.key`, false by default, gives it a second
         input, input 1, and its detector reads that alone, silence with nothing connected, lowering nothing; without
         it the node is Web Audio's, one input, and draws no more memory. FMOD Core's `USESIDECHAIN`, Unreal's
         `KeySource` and Godot's `sidechain` are settings on the compressor. Turned down: whatever is connected, which
         has the compressor work on its own input again, unasked, once its key's last source goes, and has every
         compressor hold a second input's block, 1 KB in stereo.
       - *what building it settled* (2026-12-27), each inside those two answers: the calls that name an output and an input
         are `AudioNode.connectAt` and `disconnectAt`, Web Audio's `connect` and `disconnect` with them, since kama has no
         overloading; a key's quantum is in its compressor's own state, drawn at its make, so no other node grows; and a
         keyed compressor starts settled, its detector and gain at 1, where WebKit's start, its detector at 0, lowers a
         node's first quarter second by up to 14 dB, which with a silent key would lower what nothing keys.
       - *what building `addKey` settled* (2026-12-27), each confirmed by the owner the same day ("Refuse until unfed
         (Recommended)", "Keep it (Recommended)"): an effect a key feeds stays in its chain, `removeEffect` of it `InvalidState` until its last key goes, since taken out it could be wired
         where its key closes a loop no check would see, a cycle the render mutes, both buses silent with no error; and
         a voice is weighed at no less than what its bus's keys lower (decision 103, as amended the same day).
         Turned down: a removal taking the keys with it, which ends sends another part of the program holds, unasked.
     - **A snapshot's starts are counted, asked at 6c's start** (the owner, 2026-12-27: "I would imagine option 1...
       especially if FMOD does this... it MAY be good to include a force as well to clean up if needed."):
       `Snapshot.start()` may be called by several parts of a game, two enemies each starting the combat mix, and it stays
       on until `stop()` has been called as often, so the first to end never takes the other's mix away. FMOD's starts
       are instances, the mix going back "when all instances of a snapshot end", and Unreal's a push and a pop.
       `stopAll()` is the force, every start ended at once and the snapshot faded out, FMOD Studio's stop-event command,
       which "causes all instances of the target event or snapshot to enter the stopping event state". Turned down: one
       switch, Unity's nearest, where a second start does nothing and the first stop ends it for both.
     - **What 6c's layout settles** (2026-12-27), each inside those answers:
       - *a fade is a straight line in dB,* since changes add in dB: however many overlap, the sum is straight between
         any two of their ends, an exponential ramp of the gain exactly, which the audio side runs whole from where it
         lands. A peer's fades run on its update, FMOD Studio's each 20 ms, so a game frame that stalls holds them;
       - *a fade takes its whole time from where it has reached,* decision 108's rule, FMOD's release the same;
       - *a bus's or a send's change is a second gain of its own node,* the program's level the first. One gain would have
         two writers: a level set during a fade would cut it, and a bus at 0 could never fade, an exponential from 0
         holding there. A node each, or one wired in when first named, was turned down: a row and a connection a bus and a
         send for what most never use, or the path rewired while it plays;
       - *`Bus.gain()` and `Send.level()` stay what the program set,* and a voice is weighed by both, the change as far as
         it has faded by the last update, not where it is going: a bus on its way down over 5 s would else have its
         voices cut at the fade's start;
       - *a trigger is a bus, and hears the voices the mixer renders:* one real, started and not paused on it or on a bus
         under it. A voice too far or too quiet to be real turns nothing on, Unreal's volume threshold's use, "to prevent
         a far-away sound that has attenuated to an inaudibly quiet volume from triggering a Sound Mix Modifier"; a hold
         keeps it on through the gaps between lines;
       - *a snapshot names its buses and sends and keeps none:* a game's one combat mix outlives each level's buses, and
         would else hold every one of them, and its place among the mixer's, for good;
       - *its last handle dropped, it fades out,* as nothing could ever stop it again, and the mixer lets it go once it
         has.
     - **What 6d's layout settles** (2026-12-27), each inside those answers and RESEARCH.md § 24.11's peers:
       - *a curve lives on what it changes,* a bus, a send, a sound or an effect's parameter, one a parameter there, as
         FMOD's automation and Wwise's curves do, and it holds the parameter it reads. A level's is in dB, as a
         snapshot's change is, a pitch's in cents, as `SoundOptions.randomPitch` is, and an effect's parameter's in that
         parameter's own unit. Several on one level add in dB, Unreal's rule, and on one pitch in cents;
       - *a bus's and a send's curves go into the gain their snapshots' changes do,* summed in dB, so `Bus.gain()` stays
         what the program set and one gain has one writer. A change of it glides 10 ms, as a snapshot's does, and a bus
         or a send made since the last update is heard there from its first frame. The program's own level times the
         curves' was turned down: a level the program glides would be cut by each frame's value;
       - *a value set is clamped to its range,* FMOD's rule, and moves there at a seek speed in units a second, one up
         and one down, 0 for at once by default; `jumpTo` passes it, FMOD's `ignoreseekspeed`. It is a straight line
         from where the value had reached, worked at each update from the context's frame, so it is the same however the
         updates fall;
       - *a voice's value over its emitter's over the mixer's,* each moving at the parameter's speeds; the first set on
         an emitter or a voice is taken at once, there being nothing of its own to move from;
       - *a discrete parameter's value is a whole number, and a labelled one's has names,* which a record sets it by; a
         program sets either by number, as its own enum casts to one;
       - *what joins two points,* asked 2026-12-27 and answered 2026-12-28 ("I will take your recs on both"): straight,
         or bent by an amount a stretch, near FMOD Studio's; straight alone and a fixed list of shapes, Wwise's, were
         turned down. Straight stretches were built first, since each of the three has them.
     - **What 6d2's layout settles** (2026-12-27), a sound's curves and the values an emitter and a voice hold:
       - *a sound's curves are its state's,* so every copy shares them and every voice of it follows them, those playing
         and those played later, as an FMOD event's automation does its instances;
       - *an emitter's value* is `Emitter.setParameter(parameter:, value:)`, and *a voice's*
         `Mixer.setParameter(voice:, parameter:, value:)`, as a voice's pause is the mixer's call; `clearParameter` of
         either takes it out, and the voice reads the next one out, its emitter's, then the mixer's. So a pooled emitter
         given to another enemy is cleared and set, and is there at once, with no second call that passes the speed;
       - *an unplaced sound played at an emitter reads its values too:* it is heard at the listener, and it is still
         that emitter's sound;
       - *an own value keeps its line and its parameter's speeds, and holds no parameter,* so one dropped by the program
         and by every curve is let go though an emitter once set it;
       - *a voice's level and pitch glide 10 ms* on its voice node as they move, and are there from its first frame at
         its start; one fading in, back from virtual, goes on to the new level over what is left of its fade. Its
         loudness is weighed with its curves, and its clock, which says where a virtual one would be, moves at its
         curves' pitch;
       - *an update reads a voice's curves only when a parameter one of them reads moved,* its own, its emitter's or the
         mixer's, inside the walk that weighs each voice.
     - **What 6d3's layout settles** (2026-12-27), a curve on an effect's parameter:
       - *the call is the mixer's,* `Mixer.setParamCurve(param:, parameter:, points:)`, for any `AudioParam` of its
         context. A bus's effect is a lower-tier node the program makes (decision 129), which knows nothing of a game
         parameter, and a source of the program's own beside the mixer's is driven the same way;
       - *its curves come to the parameter's value itself,* in its own unit, a cutoff in Hz and a threshold in dB, in
         place of what the program set, as FMOD's automation of an effect's property does. Several parameters' curves
         on one add in that unit, as a level's do; two that move a filter have the second on its `detune`, in cents. A
         bus's level is changed and not set because the program has a level of its own there;
       - *the next update sets it there, and it glides after:* the first update after its first curve sets it as
         `setValue` does, over the parameter's own smoothing time, 0 by default, so a filter made and driven in one
         frame starts where that frame's values have it. Each move after glides over 10 ms, or over that smoothing time
         where it is longer. A curve's sum past the parameter's range is the end it is past;
       - *the mixer keeps no node:* a curve names its node's row by its id, whose generation tells a row taken again, so
         an effect removed and dropped is let go and its curves with it, looked for when the context gives a row back;
       - *no points give the parameter back to the program,* left where the curve had it; a parameter its node sets is
         `InvalidState`, as every other set of one is, and one of another context `InvalidAccess`.
     - **What 6d4's layout settles** (2026-12-27), whole numbers, labels and records:
       - *`GameParameterOptions.discrete`, false by default, holds a parameter to whole numbers:* a value set is the
         whole number nearest to it, a half the one above, then within its range, whose ends and `initial` must each be
         whole, else `Range`. FMOD's discrete parameter "can be set to any integer value within that range";
       - *one with a seek speed steps through them:* its way there is the same straight line, read at the nearest whole
         number, so a fight's intensity of 3 falls a step at a time and each curve moves only at a step, as FMOD's
         automation "change[s] at integer values". Refusing it a speed was turned down: it would take from a game what
         one rounding gives;
       - *labels are given in data alone,* `GameParameterRecord.labels`: a parameter made from a record with labels is
         discrete, from 0 to its last label, FMOD's range, whatever range the record says. A program sets it by number,
         as its own enum casts to one, and asks `GameParameter.valueNamed(label:)` for a label its own data names. No
         label may be empty or stand twice, `NotSupported`, since neither could be named;
       - *wherever a record holds a value of a parameter it may name a label in its place:* `initialLabel` beside
         `initial`, and a point's `label` beside its `at`, so a label put in or moved by a later layer of data moves no
         curve. A label its parameter has not is `NotFound`, FMOD's `FMOD_ERR_EVENT_NOTFOUND`, its case counted as
         FMOD's lookup counts it. One field that is a number or a string was turned down: a binary backend addresses a
         field by its one type;
       - *`GameParameterRecord` holds `GameParameterOptions`' every field under its name and default,* and
         `GameParameter.fromRecord(mixer:, record:)` makes it, as decision 127's record does a sound. Its name is the
         program's to keep, as a buffer's and a bus's are;
       - *`SoundRecord` gains `gainCurves` and `pitchCurves`,* after `variations` so no field's place on a binary wire
         moves, each a list of `CurveRecord`s: its `parameter`, by name, and its `points`. `SoundAssets` gains
         `parameterNamed(name:)`. `Sound.fromRecord` sets each once the sound is made, as `setGainCurve` and
         `setPitchCurve` would in turn, and a refusal of one drops the sound, so it changes nothing;
       - *what joins two points,* the question open above, is one more optional field of a point, so no record written
         before its answer reads differently after.
     - **What 6e's layout settles** (2026-12-27), the parameters the mixer works out itself, each FMOD's definition
       (RESEARCH.md § 24.10) in Web Audio's frame; two parts, 6e1's three, which need no velocity, then 6e2's speed:
       - *one is a game parameter of another type,* `GameParameterOptions.type`, FMOD's `FMOD_STUDIO_PARAMETER_TYPE`:
         `GameControlled` by default, `Distance`, `Direction` or `Elevation`. A sound's curves read it as they read any
         other, so nothing else is new to learn. A second way to make one was turned down: a record needs the field
         either way;
       - *it is each voice's alone,* FMOD's "always local in scope", worked from where the voice's place and the
         listener were last set, at its play and at each update where either moved, so its first frame has it and a
         voice is weighed by it. `Mixer.parameterValue(voice:, parameter:)` answers it;
       - *distance* is in the program's own units; *direction* is −180° to 180° on the plane of the listener's forward
         and right, 0 ahead and 90 on the right, which is the panner's own azimuth, so a sound's curve and its pan never
         differ; *elevation* is −90° to 90° from that plane, 90 above. Each is 0 where it is undefined, as the azimuth
         is: a voice at the listener, and one straight above or below for the direction;
       - *a voice of a sound that is not placed reads it too,* from its emitter or the position it was played at, FMOD's
         event with a built-in parameter and no spatializer: music that fades as the player walks away and is never
         panned. One played nowhere is heard at the listener and reads 0;
       - *it has no range to give,* no initial value, no speed and no whole numbers, each `NotSupported` where given. A
         curve holds what its ends come to past them, so a range changes nothing it reads, and a distance left at the 0
         to 1 every other one starts with would hold a curve drawn to 100 m at its first. FMOD's range for a distance
         is its editor's dial, and its velocity is a user parameter's alone;
       - *a program sets none:* `setValue`, `jumpTo` and an emitter's or a voice's `setParameter` are `InvalidState`,
         FMOD's `FMOD_ERR_INVALID_PARAM` for "an automatic parameter" (`studio-api-eventinstance`,
         `setParameterByID`); and so is a curve of one on a bus, a send or an effect's parameter, which no one voice
         feeds. Its own `value()` and `reached()` are 0, as FMOD's `value` of one always is;
       - *speed waits for its question,* where a velocity comes from, asked 2026-12-28 and answered the same day ("I
         will take your recs on both"): set by the program each frame, as FMOD, miniaudio and OpenAL take it, kyoten's
         audio module filling it from its physics, so it is exact and a teleport is no burst of speed. Worked from the
         moves, as Godot and Unity do, and set or else worked, were turned down. FMOD's cone angle and its two
         orientations come with step 7's facing of an emitter, and its normalized distance once a sound asks for one.
     - **What 6d5's layout settles** (2026-12-28), a stretch's bend:
       - *a point says the bend of the stretch after it,* `CurvePoint.bend`, as Wwise's points name the shape after
         them; 0, straight, by default, so every curve and record written before reads the same;
       - *it is from -1 to 1, and says where the middle is:* halfway along the stretch the curve has come (1 + bend) / 2
         of its way, a hyperbola, `t (1 + b) / (1 - b (1 - 2 t))` at `t` of the way along. So above 0 it moves most at
         first and below 0 most at its end; at 1 it is there just past its point, and at -1 it holds until the next,
         Wwise's constant. FMOD's own shape is on no page read;
       - *an exponential was turned down.* Measured by the worst miss of eight shapes one stretch may stand for
         (`.scratch/bend-families.py`): a hyperbola misses a level falling 6 dB a doubling by 2.0 % of the stretch from
         1 to 10 m and 6.8 % to 100, where an exponential misses by 3.9 and 12.3 %; the exponential is nearer to a
         square, a cube and an exponential, 3.3, 3.3 and 0 against 4.7, 6.4 and 6.3 %. A falloff is what a game's curve
         is most often, and the hyperbola needs no exponential to work, meets both ends exactly and has a middle a
         person can say.
     - **What 6e2's layout settles** (2026-12-28), a voice's speed:
       - *a velocity is set where a place is,* `Emitter.setVelocity(x:, y:, z:)` and `Mixer.setListenerVelocity(x:, y:,
         z:)`, in the program's units a second, 0 until set and held until set again, so one that stops is set to 0;
         `Range` for one not finite. It moves nothing: the place is still what `setPosition` says;
       - *two kinds, FMOD's:* `ParameterType::Speed` is the length of the voice's velocity less the listener's, how fast
         they pass one another, and `SpeedAbsolute` the voice's own, a car's whichever way the listener goes. Each is 0
         or more, in the same units, the most a float32 holds past it;
       - *a voice played at a position stands still,* so its `Speed` is the listener's; and one played nowhere goes with
         the listener, `Speed` 0 and `SpeedAbsolute` the listener's: wind in the ears of whoever runs. An emitter
         dropped leaves its voice the velocity last set, as it does its place;
       - *Doppler, step 7's,* reads the same velocities, so a program sets them once.
     - **sfx's uses** (2026-12-28, the owner: "yes, build all five into the sound-effects example"), asked with a
       prototype played live and measured:
       - *a key,* the shots' bus into a compressor on the steps', so each shot lowers the steps 8 to 10 dB by itself and
         its release lets them back, where the script set their level by hand, 8.5 dB, and set it back at a quantum no
         game knows;
       - *a send,* some of the shots into a bus that squeezes them hard, mixed back under them so a shot is bigger. Most
         games' sends carry a reverb, which is step 10's and may take this one's place then;
       - *a snapshot,* the fight, from the first shot to the step after the last: the steps 4 dB down and the squeezed
         shots 6 dB up;
       - *two game parameters the program sets:* the shots' loudness, their bus's meter read at each cue, which closes
         the steps' lowpass from 3 kHz towards 900 Hz, as ears are after gunfire (decision 132's use of a meter); and
         the surface underfoot, the walker's own, by its label in the step's record, concrete then gravel;
       - *a built-in one,* the walker's own speed, the step louder as it runs;
       - *each is changed in a cue with a play,* as the scene's changes are (decision 111), so a live run replays to the
         bit. A meter's reading is the audio side's, taken whenever the update came, so the run keeps what each cue read
         and its replay reads that;
       - *each is held by what it does:* the scene rendered without one use must first differ from the scene at the cue
         that use is first heard at, on the side it is for, so a golden recorded again is not all that says it works.

134. **Decided on 2026-12-30: a mixer's placed sound narrows as it nears the listener and as it rises or falls from the
     ears, by default, and a listening bench is built right after it** (AUD-30's step 7, AUD-60 and AUD-61; decisions 3,
     28, 105, 106, 118 and 119; RESEARCH.md § 24.12). Two questions, asked once step 7 was laid out from the peers. The
     owner took both recommendations.
     - **The problem.** Equal power pans by the azimuth alone, so a footstep 1.6 m below the listener and 20 cm to the
       right is heard in the right ear alone, as one across a street is. A game's own footsteps, a voice at one's
       shoulder and anything overhead are heard so, and a sound passing close by flips from one ear to the other in a
       frame.
     - **The rule:** a pan is narrowed toward the middle by two things, each a sound's setting:
       - *nearness,* from none at twice the sound's `refDistance` to the middle at the listener, FMOD Studio's default;
       - *height,* by the square of the sine of the sound's elevation, Wwise's runtime's default, so one straight above or
         below is in the middle whatever its distance.

       Both are on by default for a mixer's placed sounds, and a sound sets or turns off either. The level by distance is
       unchanged. AUD-60 was filed for nearness alone, which leaves that footstep 16 dB to the right.
     - **`PannerNode` stays Web Audio's exactly** (decision 3): the rules are a voice node's, off unless its options ask,
       so its render is still held to the bit to the three nodes it stands for.
     - **Turned down:** both rules off until a sound asks, Unreal's way, where every game meets the hard-panned footstep
       first; and nearness alone.
     - **The bench comes next,** a small first form: a page with the listener seen from above, a few sources dragged as they
       sound, and these two settings. Each later part of step 7 adds its own, so a default taken from a peer or a formula
       is heard before goldens are built on it. Turned down: at the step's end, and later than it.
     - **Built 2026-12-30, the first of the two** (SPEC.md § A voice in one node, How near and height narrow it):
       - *the names* are `nearSpread`, in `refDistance`s, 2 for a sound, and `heightSpread`, 0 to 1, 1 for a sound: what
         each narrows by, 0 off. They are a `VoiceNode`'s, a `SoundOptions`' and a `SoundRecord`'s, open to the owner;
       - *how the two meet:* what each leaves of the bearing is multiplied, so neither hides the other. No peer read says
         how it combines them;
       - *where they are kept:* in the pool, as a panner's attributes, so a voice takes eight chunks, where it took seven,
         and one place of them is spare. A default mixer's 80 voice nodes then fill the 1,280 the pool had by default, so
         the default is 1,440, which leaves a program's own nodes the 160 they had, for 19,520 B. Turned down: the two kept
         outside the pool, in fields every node row would carry, 8 B for each of the 1,024 whether it is a voice or not
         and a command of their own; and an attribute kept in half a place. Steps 7d to 7f add to a voice again, and
         measure this again;
       - *what it costs:* sfx's scene 60,965,164 instructions a second of audio, where it was 60,826,832, 0.2 % more, in a
         container on aarch64; the loop, with no voice, the same to the instruction. A placed voice works out its width
         with its bearing, once a quantum at rest;
       - *sfx's golden* is recorded again, for its last step: the others are played 2 m or more from the listener, past
         the nearness's reach, and level with it, and that one is 1.47 m off once the listener has moved. With both
         spreads at 0 the scene renders its golden of before, to the bit.
     - **Built 2026-12-30, the bench** (SPEC.md § `examples/bench`), and what it asked of the package first:
       - *a sound's placing settings are set as it plays* (§ `audio::sound::Sound`). They were its make's alone, so a
         slider would have been heard from the next play on, and a loop's never. Every engine's are live. They are the
         sound's, shared by its copies as its curves are; one voice's own is not asked for yet, and would be an override
         beside `setVoicePitch`;
       - *its levels are its buses' meters',* so what it says is what was rendered, and a line from the head draws the
         angle the two ears give;
       - *it makes its own sounds,* sfx's recipe, since kama takes no `assets` from outside a project and a second copy of
         the WAVs would be a second thing to hold;
       - *an ear has not judged 7a's defaults yet:* nothing here plays aloud until the owner says.
     - **Built 2026-12-30, a voice held at its `maxDistance`** (step 7c; SPEC.md § A voice in one node, Held at its
       `maxDistance`), as the audit of 2026-12-16 had it:
       - *a voice's alone,* as its spreads are: `PannerNode` goes on down, and the case that holds a voice to a panner by
         the bit now draws no scene past the `maxDistance` that would part them;
       - *always, with no setting to ask for it:* a sound sets a `maxDistance` for this and nothing else, since "inverse"
         and "exponential" make no other use of it, and the default, 10,000, is past any level. Turned down: a switch
         beside it, which every sound that sets one would have to set too;
       - *`heldDistanceGain`* is a function of its own beside `distanceGain`, which stays Web Audio's formula, so neither
         answers for the other's node;
       - *a curve by distance* is 6e1's gain curve by a `Distance` parameter with a `rolloffFactor` of 0, held by a case and
         from a record. Turned down: a fourth `DistanceModelType` with its points beside it, the same thing said twice, and
         Web Audio's enum with a name the browsers lack.
135. **Decided on 2026-12-30: a far sound loses its highs as air takes them, a sound opts into it, and a panner's and a
     voice's attributes are the node's own** (AUD-30's step 7, 7d and 7e; decisions 3, 98, 105, 106, 128 and 134). Two
     questions were asked before 7d was begun, and the owner answered both; where an attribute lives was the measurement
     decision 134 owed.
     - **The bench waits for the owner's ear** (the owner: "I plan on testing that after this session wraps"). So 7d and
       7e are built on a `nearSpread` of 2 and a `heightSpread` of 1, and their controls go on the bench beside them.
     - **Air absorption is a setting, off until a sound asks** (the owner: "we want to support it and it would be a
       setting? opt-in? kyoten supporting it for sure is good if it is realistic... but each game can adjust"). At 1 it is
       real air's. kyoten asks for it, in its own binding, and a game changes it there.
     - **Where an attribute lives, measured.** An attribute is never automated, yet each took a place of the pool:
       122 B, a timeline on each side, and a place of the snapshot's row. A cone is three more and a voice had one place
       spare.

       | | a ninth chunk | the node's own block |
       |---|---:|---:|
       | a voice's place in the pool, with cones | 18 | 8 |
       | the default `parameterCapacity` | 1,600 | 800 |
       | a default context | 2,969,692 B | 2,872,092 B |
       | a default mixer's 80 voice nodes, beside it | 0 | 80 blocks, 168 B each with the cones, 360 with 7e's filter |

       The node's own block is built: a voice's and a panner's attributes are first in the state decision 128 gave a node,
       the program side's exact and the audio side's rounded, 8 B a side of the nodes that have it. It also ends the
       quantum end of the seven a voice had: sfx's scene is 60,596,225 instructions a second of audio where it was
       60,973,525, 0.6 % fewer, and the loop, with no voice, 1,236,900 where it was 1,234,650, 0.2 % more, in a container
       on aarch64. A filter's `type` and a meter's times stay in the pool, in places their chunks have spare.
     - **The cones, 7d, built** as Web Audio's three on `PannerNode`, on a voice and on a sound, with four choices where the
       spec or the peers leave one:
       - *An emitter faces no way until it is told,* where Web Audio's panner faces 1, 0, 0. A sound given a cone whose
         emitter nobody turned is then heard whole, by the spec's own rule for an orientation of 0, 0, 0, and not by a way
         nobody chose; and so is one played at a bare position.
       - *A voice's cone never steps:* its gain goes at most from 1 to 0 in 10 ms. Web Audio's steps, so a sprite turned
         about in one frame, a cone set as it plays, or a glide of its orientation through 0, 0, 0, which a half turn's is,
         clicks. Turned down: gliding the orientation alone, which still steps where the listener or the setting does.
         `PannerNode` is Web Audio's, and steps.
       - *At the listener's own place the angle is 90°,* Chromium's, where the spec's normalizing is undefined.
       - *FMOD's `Listener Orientation` is measured from −Z,* forward in Web Audio's right-handed space, where FMOD measures it
         from +Z, forward in its left-handed one.
       A voice's node is turned only where its sound has a cone, so one with none sends nothing more. Turned down: a cone
       that cuts a voice's highs too, as Godot's does, off by default there, and Web Audio's, FMOD's and miniaudio's do not
       (RESEARCH.md § 24.12); a level alone is what the three share.

       What they cost a scene with none: sfx's 60,702,941 instructions a second of audio where it was 60,596,225, 0.2 % more,
       and the loop's the same; 31,064 B of a default mixer, 48 of them each of its 512 voices'; and 2.4 KB of sfx's web code.
     - **What muffles a voice, 7e, built** as one low-pass and a level in the voice node, with these choices:
       - *Real air's cutoff is where it has taken 3 dB,* by ISO 9613-1 at 20 °C and 50 %, and the filter is two equal poles. From 7
         to 300 m and 1 to 16 kHz, where the air takes 12 dB or less, the two are 0.5 dB apart by their root mean square and
         3.0 at most, which a test holds. Turned down, each measured the same way: a Butterworth, built first, 1.5 dB and 8.7,
         since it stays flat and then falls too fast; one pole, 0.65 and 3.4, which far off leaves twice as much, 13 dB down
         at 8 kHz and 300 m where the air takes 32 and two poles 19; and more poles, for highs that are gone by then. A
         curve by distance that a game draws, as Unity's low-pass has, says nothing about air (AUD-62 is that curve).
       - *An occlusion is a level and a cutoff the program sets on an emitter,* and finding the wall is the program's. Turned
         down: one number from 0 to 1 with the package's own curve to a cutoff, since how much a wall takes is what the
         wall is made of, which the game knows.
       - *One filter, at the lower of the two cutoffs,* not two in a row: a wall between far places takes highs the air has
         taken already.
       - *It is before the voice's bus,* so it muffles what the bus sends to a reverb too. An obstruction of the direct sound
         alone needs a send a voice, and is AUD-63.
       - *A cone stays a level alone,* as decided for 7d. A curve over the cutoff by a parameter, the cone's angle among
         them, was looked at: it is one more target of a sound's curves with a base of its own, not the few lines a row of
         this step could hold, so it is AUD-62.
       - *`unitsPerMetre` is the mixer's,* FMOD's distance factor, since the units are the program's and not a sound's.

       What it costs: sfx's scene, whose sounds ask for nothing, 60,891,924 instructions a second of audio where it was
       60,702,941, 0.3 % more, and the loop 1,241,025 where it was 1,236,900; with every sound of sfx's asking for real air,
       within the distance where there is no filter, 0.2 % more than that, and with each 50 times as far, all of them
       filtered, 1.7 % more. In a container on aarch64. 20,168 B of a default mixer, 192 each of its 80 voice nodes' and 8 each
       of its 512 voices' most of it; and 5.4 KB of sfx's web code on the page route, whose program and worklet each hold
       it, and 2.8 on the isolated.
136. **Decided on 2026-12-30: a placed sound at a side is never in one ear alone, and it narrows from half its `refDistance`
     and not from two** (AUD-30's step 7, 7a's defaults; decisions 134 and 135; RESEARCH.md § 24.12). The owner heard the
     bench that night on a headset, each test played by a script (`.scratch/bench/drive.mjs`) with one plain question beside it,
     which was which said only after the answer; then "yes, make both changes and play me the circling hum".
     - **What the owner heard,** a source at the ears' height unless said:

       | heard | by | the owner's answer |
       |---|---|---|
       | their own footstep, 0.2 to the right and 1.6 below | narrowed, and not | "one is quieter and mostly on my right... two is louder and on both ears"; both ears wanted |
       | a hum past the face, 0.25 off | a `nearSpread` of 2, and 0 | "both are fairly smooth... I think one may be smoother", the 2; 0.5 against 0, both fine |
       | a step 1 m to the right | a `nearSpread` of 4, 0 and 2 | 0 "the most obvious that someone is on my right side... the other two are louder and hard to tell" |
       | a step 0.5 m to the right | 1, 2 and 0.5 | 0.5 alone obvious |
       | a hum circling 1.5 m off | the far ear silent at a side | "a discomforting pressure in my left ear when the sound is at my right" |
       | a hum held at the right | the far ear 14 dB under, silent, 22 dB under | 14 fine and less obvious; silent has "some of that discomfort"; 22 obvious, and "feels pretty good" |
       | the hum circling again, as built | the far ear silent, and 22 dB under | the pressure in the first alone, and the second more comfortable |
       | the step 1 m to the right again, as built | as it was by default, and as it is | the second easier to tell, and the first "a bit harsh and louder" |
       | a cone turned away and back, 100 m of air, a wall at 0.3 and 800 Hz | | a smooth fade; farther, and good; convincing |

     - **The pressure is the pan's, not a fault in the render:** the pan of the circling hum, read at each frame, moves 0.76° of
       its 90 at most in one, and its level no more than a still one's. Equal power leaves the far ear nothing at a side. Over
       loudspeakers both ears hear both of them; over headphones it is a silence no real sound makes.
     - **`sideSpread`,** a third spread beside the two, narrows a sound wherever it is: 0.1 for a mixer's sound, 22.08 dB at a
       side, and 0 for a `VoiceNode`, whose render is still held to Web Audio's. Turned down: the pan's angle held short of the
       side, which leaves a stretch of bearings that all sound the same; and a crossfeed, the near ear's sound low-passed
       and delayed into the far one, which is half of what HRTF does and would be thrown away with it.
     - **`nearSpread` 0.5 for a sound, where it was 2,** FMOD Studio's. Alone it would have put more sounds in one ear, so the
       two came together. At 1 m the near ear is now 22 dB over the far one where it was 7.7.
     - **A stopgap, and it says so:** a head leaves the far ear a low sound almost whole and later, and the high ones shadowed.
       HRTF (AUD-15) is that, and tells ahead from behind too, which the owner heard no pan do. Its rung takes a bearing
       whole, so what these two leave of it is judged again there, by an ear.
     - **Not acted on:** a sound in both ears was heard as louder than the same power in one, twice. Equal power is a room's
       law; what level a headset wants in the middle is HRTF's to answer.
     - **What it costs:** 8 B a side of each voice node's own block, 376 B where it was 360, 8 more of each voice, and one
       product a voice's width is worked by.

137. **Decided on 2026-12-31: Doppler, off until a sound asks for it** (step 7f, asked as the roadmap has it). The owner's
     answer: off in the package, and in kyoten on at real air's strength, a game changing it for all its sounds or for one.
     - **What it is.** A sound's `dopplerFactor`, the name Web Audio's listener once had: 0 by default, 1 as much as air
       bends a pitch, any finite number from 0, on `SoundOptions`, `SoundRecord` and `Sound.setDopplerFactor`, live as its
       other placing settings are. A placed voice's alone. Its pitch is times (c − k·vl) / (c − k·vs), as OpenAL's and
       miniaudio's: `vs` and `vl` are the parts of its velocity and of the listener's along the line from it to the
       listener, `k` its factor, and `c` 343.3 m/s, Web Audio's and OpenAL's, times the mixer's `unitsPerMetre`. Held
       from an eighth to eight, Godot's, so at or past the speed of sound nothing is divided by 0. At the listener's own
       place there is no line and no shift, and a voice and a listener that move alike have none, to the bit.
     - **No speed of sound of its own:** only `k / c` is ever read, so under water is a factor of 0.23. FMOD and Wwise have
       a factor and a scale of units; OpenAL's second number says nothing the first cannot.
     - **From velocities, as the program sets them** (decision 133's 6e2), never from how far a place moved: a teleport
       would be a shriek, and a place set late a wobble. A program that sets none hears none.
     - **`playbackRate` and `detune` stay read once a quantum,** Web Audio's rule, against the roadmap's plan of both read
       at every sample. Modelled before building, a source at 30 m/s passing 3 m off, the phase error of a 1 kHz tone in
       dB: a glide of 10 ms to where the source is, as a curve's pitch moves, −41 at 60 fps and −20 at an uneven 30; the
       same read at every sample, −40, no better. The roughness is the staircase of the frames, not of the quanta.
     - **So each update aims the pitch at where the two will be,** one update on and then two, from their velocities, by two
       ramps that meet (`rampNow`, `rampAfter`, decision 133): −56 and −32 in the model, and about 15 ms less behind. The
       second holds a frame that comes late. Nothing is sent where nothing changed, and one that stops being moved comes to
       rest at the shift of where it is.
     - **An update lands late by as much as the device renders at once,** and by another much each time, which the model above
       left out: with bursts of 512 frames the aimed pitch is −33 against the glide's −29, and with bursts of 1,024, −26
       against −24. Aimed from when it lands, by a clock smoothed over the updates, −51 and −44. So on a real output each
       aim is moved by how late it lands, against the usual; an offline render has no such clock and lands where it is.
     - **Built so on 2026-12-31** (SPEC.md § Emitters and the listener, How a pitch bends, and § Proved by mutation, the same).
       Heard through the package: offline at 60 updates a second the phase of a 1 kHz tone is −53.9 dB rough where a glide to
       where the source is leaves −28.9, and at an uneven 30, −31.6 against −12.0.
       - *When a change lands* is a context's `landing()`: the frame, which its audio side has rendered up to by now and not by
         the last update, and how late that is against the average over 0.3 s, by the device's own clock. A device says its
         clock, `nanosNow()`, the contract's new call, so a program with a device of its own adds one. In bursts of 512 frames
         at 60 updates a second it takes the roughness from −33.0 dB to −49.7, and at 1,024 and uneven from −28.2 to −50.3.
       - *Asking takes nothing.* Built first by reading the newest snapshot, which made every source's position newer than the
         current time for the rest of the mixer's update, and a virtual bed handed over at the wrong place: sfx's live run
         said so, and the tests did not. So the frames rendered are kept beside the snapshot in place, and by message they are
         looked up in the newest post where it waits, a `PagePort`'s third function.
       - *0.3 s was measured against 1 and 3:* the three are as smooth as one another, and the shortest comes right soonest
         after a stall.
       - *Written for anything that moves,* not Doppler alone: a program that schedules by `currentTime()` can read where its
         changes land too.
138. **Decided on 2027-01-01: several listeners heard as FMOD Studio's are, and a sound fixed to the head** (step 7g, asked as
     the roadmap has it). The owner's answer for two players on one pair of speakers: the blend, as the production answer;
     and a headset for each player later, a feature on top (AUD-65).
     - **What was wrong.** Two players share one screen and one pair of speakers, and a footstep 4 m to the left of one is 5 m
       to the right of the other. Heard by the nearer alone it is hard left, and as the enemy runs between the two it jumps
       from one speaker to the other. And a radio in a helmet, or the player's own gun, put in the world, slides round the
       head as the head turns.
     - **The rule, FMOD Studio's** (its manual's 14.6 to 14.9). A placed voice's level, cone, air, Doppler shift, its built-in
       parameters and which voice a steal takes are by the nearest listener; its left and right are by every one within range,
       the nearer counting more, at constant power. Each listener has a weight, 0 to 1: what the nearest leaves of 1 is the
       next's, so 60 %, 60 % and 60 % are heard as 60, 40 and 0. Each emitter says which listeners hear it
       (`EmitterOptions.listenerMask`, a bit each, all by default).
     - **How near counts, which FMOD does not publish:** each listener's pan counts by its weight times the square of how far
       its gain is above what its model leaves at `maxDistance`. So one going out of range fades out of the average before it
       leaves it, a model's own curve says how near is near, and nothing jumps as an enemy crosses or a weight does. Where
       that says nothing, all of them out of range or a `rolloffFactor` of 0, they count by the inverse square of how far
       each is, blended in, so neither end is a step.
     - **What is averaged is each coefficient's power,** and the whole scaled by the nearest's gain: a footstep between the
       two is at 0.195 and 0.156, as loud as at 4 m and 1.9 dB more on that side. FMOD blends matrices; Wwise renders each
       listener's mix apart, which is what a headset each needs, and costs a voice's render for each.
     - **One listener is what it was, to the bit,** and so is a voice that one of several hears, at a weight of 1: `panOf`'s
       own formula, taken where one alone counts.
     - **On the head** (`EmitterOptions.headRelative`, a voice's `headRelative`): position, orientation and velocity are
       measured from the head, +x its right, +y up, −z ahead, as a listener at 0 facing ahead has them. So it is the same
       to the bit wherever the head goes, its Doppler its own way alone, and as loud as the listeners it is heard by weigh in
       all, 1 at the most. It is the emitter's, not the sound's, so one gunshot is played in the world and in the hands.
     - **As many as the program declares,** `listenerCapacity` on a context, 1 by default and at most 8, an emitter's mask being
       a byte: 14 KB each of the engine's memory. `context.listenerAt(index:)` and `mixer.listenerAt(index:)` answer them,
       the first being Web Audio's `listener` and what `setListenerPosition` sets; each has a `weight`, a ranged
       `AudioParam`, 1 for the first and 0 for the rest, which the mixer glides over its smoothing time. What the mixer works
       itself follows the glide, and a voice is weighed by where it is or where it goes, whichever is more: sent to 0 over a
       second, a weight took its voices virtual at once until a case heard it.
     - **Kept as it was:** `PannerNode` is heard by the context's first listener alone, whole, Web Audio's having no other.
       A wall's muffling stays one setting for each emitter, even where it hides the sound from one player only. A voice
       played nowhere, or of a sound not placed, is at the head and heard by no one's weight or mask. The mask and the
       fixing to the head are the emitter's from its make.
     - **Each listener's place is worked once a quantum for every voice,** not once by each voice: a table of each one's
       place and head axes, filled when the first placed node asks, at one frame where it stands and at 128 where it moves.
       A voice reads its own three coordinates and no listener's nine, so one listener costs sfx 0.2 % less than it did on
       arm64 and 0.4 % on x86_64, in instructions. The law of a stereo voice among several is a loop of its own: as a
       third case of the one every placed voice runs it cost them 2.4 %, clang then lifting none of the cases out of the loop.

## Where the truth is

- **This repository's documents, each to one purpose:**
  - [FEATURES.md](FEATURES.md) is every feature and where it stands;
  - [ROADMAP.md](ROADMAP.md) is the order of work, with [ROADMAP_DETAIL.md](ROADMAP_DETAIL.md) its reasoning;
  - [SPEC.md](SPEC.md) is what is built;
  - [RESEARCH.md](RESEARCH.md) is the design pass's evidence;
  - this file is the brief and the record of decisions.
- **kyoten's decisions on it:** `../kyoten/docs/design/audio.md` § Decided, and `architecture.md` § Decided
  (the library pattern and the `@kama/<noun>` name).
- **The sibling packages show the shape to follow:** `../kama-gpu` and `../kama-window` (a `SPEC.md` of what is built,
  a `ROADMAP.md` of the order of work, `ROADMAP_DETAIL.md`, this file's record of decisions, `tests/` as one program,
  `tools/test.sh` as the gate on every leg, and `tools/browsers.mjs` for the browser legs).
- kama's own guidance: `AGENTS.md` and `AGENTS.package.md`, and <https://kama-lang.org/llms.txt>.

## Rules

- **Web first, native at parity, and lean on the web:** the web build uses Web Audio, and a native library stays
  native-only, adding nothing to the web build. A proposal for a native library says what the web uses instead.
- **The bar is the state of the art,** and a budget is a measurement, never a cap (kyoten's `AGENTS.kyoten.md`
  § Rules). A recommendation is the production answer, or says plainly that it is a stopgap and names what replaces it.
- **Test-driven, with one full suite** (`tools/test.sh`, once there is code): a change starts with a test that fails
  without it, and a case green on its first run is proved by mutation.
- **A test or a probe makes no sound the owner hears, and never takes the focus.** The owner works while suites run:
  render offline (an `OfflineAudioContext`, a null device) and compare samples. Anything audible waits for the owner
  and says so first.
- **Name no engine.** Nothing here names kyoten or a game.
- **Never edit `../kama` from here.** A compiler or std gap goes in [KAMA_GAPS.md](KAMA_GAPS.md), with a minimal repro
  and the kama version.
- **Verify, don't trust.** Compile the snippet, run it, read the emitted C. A doc is not evidence, including this one.
- **Commit on `main`, and push after each commit** (§ Three machines).

## Three machines

This repository is the Mac's row. kyoten's work is split three ways since 2026-12-08 (kyoten's FIRST-SLICE, "Three
machines work the slice"): the Windows box keeps the FPS path, CI and `.siblings`, the Linux box takes Linux drawing,
and the Mac this package and macOS drawing. Pull before work, commit as each step lands, and push after each commit
(kyoten's FIRST-SLICE, 2026-12-08, which replaces the owner's word of 2026-11-13, "typically you will push at the
end"). Audio's records live here. kyoten's docs get only what binds kyoten: a
decision recorded in `audio.md`, and the KYR-15 row. kyoten's hot spots, `FIRST-SLICE.md` § Where it stands and each
`ROADMAP.md`'s next id, are where two machines collide, so change them in a commit of their own, pulled first.

**The Mac may take another package's Mac-only task when it is needed, even a GPU one,** such as a Metal-only
`@kama/gpu` failure (the owner, 2026-11-13: "we can take mac tasks if needed... even if they are GPU specific. for now
I think we focus on the audio tickets"). Offer one when it blocks something; audio's work stays the focus.

## Build

    kama check kama.json
    tools/check-features.sh   # FEATURES.md stays complete: statuses, examples, tests and budgets
    tools/check-roadmap.sh    # ROADMAP.md stays short, its ids valid and every detail section scheduled

kyoten builds with its own pinned kama (`../kyoten/.kama-version` names the commit, and its `AGENTS.kyoten.md` § Build
says how to make the pin from a clean clone, with the Mac's steps). Run it as `../kyoten/tools/kama`. A web build needs
emscripten's `emcc`. The probes in `.scratch/aud-probe-*/` each run with their `run.sh`, headless and muted, in the
pinned browsers in `~/browsers`.

**CI runs the gate** (`.github/workflows/ci.yml`) on GitHub's hosted runners, Linux, Windows and macOS, on `main`'s
newest commit, a newer push cancelling the run before it, and a change to docs alone, but the roadmap and `FEATURES.md`,
running nothing. It builds the kama `.kama-version` pins, and no other, cached by its commit: kyoten's pin today, moved
with it. The pinned browsers are fetched by `tools/fetch-browsers.sh` (kyoten's), and Edge and Chrome as installed are
left out (`KAMA_BROWSERS_INSTALLED=0`), since a hosted runner runs no browser as a player's. A runner with no audio
output skips the real-output leg, and says so (decision 61). Each FAIL line is an annotation carrying the output after
it (`.github/annotate.awk`, kyoten's). A bump is a commit of its own, made with the gate green on the new compiler, that
moves the pin and raises every manifest's `"kama"` minimum to it (kyoten's web-and-native.md § Decided, 2026-12-08).
