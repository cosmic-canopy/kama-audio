# @kama/audio roadmap, the detail

Each row's reasoning: what drives it, what it builds, what it needs, what is open, and what done means.
- A row's questions are asked when it comes up. Their answers are recorded in [AGENTS.audio.md](AGENTS.audio.md)
  § Decided, and kyoten's `docs/design/audio.md` gets what binds kyoten.
- When a row ships, its section goes. What was built is the [SPEC](SPEC.md), its features turn `built` in
  [FEATURES.md](FEATURES.md), and how it was decided is the git log.
- `tools/check-roadmap.sh` holds every section to a row.

**Every row keeps the decided design** (AGENTS.audio.md § Decided, 1 to 54): one engine in kama on both legs, the two
tiers, Web Audio's names, the real-time model, the two legs, the ladders, the module cut, the commands' timing, the
slots, the program's memory as callbacks, the offline render as a request the program polls, a block for each node's
samples, `AudioParam`'s pool of events, a buffer's samples from the program's memory, and its linear reader.
- **Every row is test-first.** Every feature it builds gets golden samples: an offline render whose hash is the same in
  native debug, native release and wasm (FEATURES.md § How to read a row).
- **A test makes no sound the owner hears and never takes the focus:** it renders offline. A real device runs only
  muted, or as the null device.

**A budget never limits what is built** (kyoten's rule, the owner, 2026-11-11). Each feature's wasm size and render
cost are set by its first measurement. A ratchet fails only when something built gets costlier without a written
reason.

<a id="sfx"></a>
## AUD-30: a game's sounds

**What drives it:** a game's first sound: footsteps, shots and impacts with variations, placed around a listener,
mixed on buses with a voice limit, and an ambience bed streamed. It is what kyoten's audio module (KYR-15) binds, for
kyoten's fps example (KYR-65).

- **It is built in two parts** (decision 62, the owner, 2026-12-05):
  - **first, what an fps's sounds need,** which kyoten's audio module binds for KYR-65:
    - sounds and their variations;
    - voices with limits and stealing;
    - buses;
    - an emitter and a listener, with equal-power panning and distance attenuation.

    They play on the loop's WAV and buffer player (SPEC.md).
  - **then the rest of the list below,** unchanged.

  Nothing is dropped, and the Done below is the second part's.
- **The first part, laid out** (decisions 103 and 104, 2026-12-16):
  - **its rows** (FEATURES.md), each `built`, or `partial` with its first-part rungs ✓; every other row of the list
    below is the second part's:
    - Listener, its one listener (several, later);
    - Emitter;
    - Panning, equal power (HRTF with AUD-15 to AUD-18);
    - Distance attenuation, linear, inverse and exponential (a curve, later);
    - Playback rate and detune at the voices' linear rung, which a sound's random pitch rides;
    - Sounds and their variations, Voices, Voice limits and stealing, Priority, and Buses.
  - **the lower tier first, in Web Audio's names** (decision 3), each held by goldens checked against the spec's
    formulas in float64:
    - the pool of parameters past a node's own two, `parameterCapacity`, in chunks of two a node chains (decision 105);
    - `PannerNode`: the `"equalpower"` model and the three distance models at Web Audio's defaults (inverse,
      `refDistance` 1, `maxDistance` 10,000, `rolloffFactor` 1), its position and orientation as `AudioParam`s, mono and
      stereo inputs as the spec's equal-power algorithm takes them. Its cone attributes come with Cones' row;
    - `AudioListener`, the context's one: `listener()` joins `BaseAudioContext`, beside `currentTime()` and `update()`,
      since the mixer drives either context through it;
    - a start at 0, Web Audio's "now", applied in the quantum it lands in and never counted late, which the upper
      tier's plays use (decision 32's call with no time of its own).
  - **then the upper tier, the public module `audio::sound`,** on the lower tier's public API alone (decision 2):
    - `Mixer`, owning its context (decision 104). Its options declare the voices (64), emitters, buses and sounds, and
      the seed its random picks draw from, so one seed picks the same on every leg;
    - `Sound`: its variations, weighted, and how it picks (random never the last twice, shuffle, sequential, random);
      its priority (128), `gain`, random pitch in cents and volume in ±dB, limit and steal rule, fade (10 ms) and bus;
      and whether it is placed, with its panner's distance settings;
    - `play`, returning a `Voice` (decision 103): at an emitter, at a fixed place, or unplaced. A voice's stop and
      setters return an error once it ended or was stolen;
    - `Bus`, the master the mixer's own and the rest under it, and `Emitter`, its voices following it as it moves;
    - the conversions between dB and `gain`.
  - **its check, `examples/sfx`'s first form:** a scripted scene, footsteps with variations around a listener and shots
    past a limit stolen, on two buses under the master. It is rendered offline to its golden on every leg, and played
    live natively and on both web routes, muted, as the loop is, its costs recorded as the loop's are.
  - **asked on the way:** over how long a level changed while a voice plays ramps, decided for the buses when their
    row came up: 10 ms by default, each bus able to set its own (decision 109); how a program moves the listener,
    decided for the emitters: through the mixer, its moves gliding as an emitter's (decision 110); and how far
    ahead of the update's playhead a frame's plays are stamped on each route, measured by the frame each start is
    reported on, which `examples/sfx`'s live runs are held by (decision 111).
- **The second part, laid out** (decisions 114 to 116, 2026-12-19), voices first. Each step is test-first, proved by
  mutation and held by goldens on every leg, and each row it builds turns `built` with its rungs, or `partial` with
  those it reached:
  1. **A source that starts again** (AUD-50, decision 115): the lower tier's buffer source started again once its
     `Ended` is read, and given a new buffer while stopped, each `Started` and `Ended` naming its start. FEATURES: A
     source that starts again. *Built 2026-12-19*, its start named in the snapshot's row (AUD-50's step 1).
  2. **The voice pool:** each real voice's chain wired once, at the mixer's make, so a play is a cue, a start and a
     set, and in a full graph searches no order (AUD-50's Done). **Asked first,** with what `examples/sfx`'s scene
     measures: how a chain wired once reaches its sound's bus, placed or not.
     - **Laid out on 2026-12-20** (RESEARCH.md § 24.3, the peers read and the costs measured):
       - **The problem.** A chain wired once at the mixer's make, a source into a gain into a panner, feeds one bus,
         but each play names its sound's bus, and its sound is placed or not. Today every play makes its three nodes
         and connects them, and every end frees them, so the engine searches its whole order, Tarjan's over every
         declared slot, in each quantum either lands in: 26 of sfx's 1,125 quanta. A play adds 8.0 µs to its quantum
         natively and 8.3 µs on wasm, about 2 to 3 µs of it the search at sfx's density, and the search alone is 42 µs
         in a full graph of 1,024 nodes and about 300 µs at 4,096. Pooled, emulated on the lower tier, a play adds 0.0
         and 0.3 µs.
       - **The peers:** FMOD connects each play's fader and wavetable unit, and `setChannelGroup` moves a channel's
         output; miniaudio attaches a node to a group; each pays only for the connection changed, since its graph is
         pulled and keeps no order. Both keep placed or not inside the voice: FMOD's `set3DLevel`, miniaudio's
         spatialization flag.
       - **How the chain reaches its bus:**
         - **(a) Its tail rewired as a play needs, on an order the engine keeps between quanta.** A play takes a free
           chain last wired as it needs, its bus and its placement, and connects nothing; with none, any free chain,
           its tail cut from its last bus and connected to the play's, two commands. The engine then changes its
           order only where a command breaks it (Pearce and Kelly's dynamic topological order, 2006): a make goes at
           the order's end, a free leaves a gap the render skips, a disconnect breaks nothing, a connection from a
           node earlier in the order to a later one breaks nothing, and one the other way moves only the nodes
           between its two ends that it reaches or that reach it. A connection closing a cycle, or a disconnect inside
           a muted one, runs today's search, which mutes cycles as Web Audio does. The render's path is unchanged.
           Every program on the lower tier gains it: a DAW's graph changed as it plays, and a page that makes a node a
           play, as Web Audio's model has it. SPEC names it as the search's replacement, with no change to the API.
           Its cost: an order position a slot, and a second path, held by cases to the full search's result on random
           graphs changed at random. Not a stopgap.
         - **(b) The same rewiring on today's order:** every rewire searches the whole order, 2 to 3 µs at sfx's
           density, 42 µs in a full graph of 1,024 and about 300 µs at 4,096. Taking the chain already wired first
           makes a rewire rare once each chain settles on a bus, never absent. A stopgap: (a) later.
         - **(c) A pool per bus and placement,** each declared: no chain is ever rewired, so nothing searches; but the
           voices are split, a bus with every chain busy stealing while another's sit idle, and a program declares a
           count for each bus. No peer read does this.
         - (A send gain for each voice and bus, each 0 or 1, rewires nothing, but renders 64 gains a bus every
           quantum: left out.)
       - **Placed or not:**
         - **(i) Rewired around the panner:** an unplaced play's gain feeds its bus, a placed one's gain the panner
           and the panner the bus, by the same means as the bus, and not at all when the chain taken was last wired
           so. Nothing more renders, and the lower tier stays Web Audio's.
         - **(ii) A panner that passes its input through,** a mode past Web Audio, as miniaudio's flag and FMOD's 3D
           level are: no connection changes, but a panner renders for every unplaced voice. Web Audio's own panner
           cannot pass a sound through unchanged: at the listener its equal-power law puts a mono sound at 0.707 a
           side, where an unplaced one is heard at 1, so it is a new mode.
       - **Recommended at first:** (a) with (i).
       - **The owner asked whether each was the state of the art,** and the engines read after it (RESEARCH.md § 24.3)
         answered: (a)'s cost is, its mechanism is not, Chromium's, FMOD's and miniaudio's graphs pulling from the
         output and keeping no order; (i) is not, every peer keeping placement inside the voice, a blend or a flag;
         and every game engine read runs a voice as one unit, which the layout had not offered. Asked again: (a), a
         pull render or (b); a 2D-to-3D level or (i); a voice in one node, three nodes, or one measured first.
       - **Decided** (the owner, 2026-12-20, each recommendation): (a), the engine's order kept between quanta
         (decision 117); a 2D-to-3D level inside the voice (decision 118); and a real voice in one node past Web
         Audio's, the mixer making one for each at its make (decision 119).
       - **Its parts,** each test-first, proved by mutation and held by goldens on every leg:
         1. **the kept order** (decision 117): the engine's order changed only where a command breaks it, the whole
            search for a cycle, held on random graphs changed at random to the whole search's rule; and a connection
            that fits, a make, a free and a disconnect searching nothing. FEATURES: Connections and fan-in, its
            second rung. *Built 2026-12-20* (SPEC.md § The render's order, § Proved by mutation; decision 117's
            build: Marchetti-Spaccamela, Nanni and Rohnert's order along the outputs, a free closing the order up);
         2. **the voice node** (decisions 118 and 119): a buffer's playback, levelled and panned in one pass, with
            its 2D-to-3D level, held sample for sample to a buffer source into a gain into a panner at 1 and to the
            source into the gain at 0. FEATURES: A voice in one node, A 2D-to-3D blend. *Built 2026-12-20*
            (SPEC.md § A voice in one node, § Proved by mutation; decisions 118's and 119's build: `spatialBlend`,
            blended in the destination's layout, and `VoiceNode`, each law written once);
         3. **the mixer's pool:** one voice node for each real voice at the mixer's make; a play moving one only when
            its bus differs; `examples/sfx`'s golden held, or recorded again with its reason where only a sum's order
            moved; and a play in a full graph searching no order, AUD-50's Done. FEATURES: Voices.
            - **Laid out on 2026-12-20, two questions its build raised** (RESEARCH.md § 24.4, the peers read and the
              costs measured):
              - **A voice at rest is not free here.** A voice node never started, or played out, costs 1,330 to 1,375
                instructions and about 52 ns natively a quantum: its fifteen parameters' quantum end (850), its
                snapshot row staged (415) and the render's visit (121), every quantum, whatever it plays. The pool's 64
                at rest would cost 3.3 µs a quantum, 1.2 ms a second of audio, where the makes and connections they
                replace cost sfx's plays about 35 µs a second, and a game's 50 plays a second 0.4 ms. Beside it, each
                update places and drops every parameter the context declares, 135,000 instructions an update whatever
                plays, 71 % of sfx's count, which updates every quantum. In Chromium a source at rest takes a silence
                path, a finished one leaves the render, and a parameter is read only when its node renders; in
                miniaudio a stopped node returns at once; and neither walks every node or parameter.
                - **(a) The work of a quantum and of an update follows what changed, first** (a part of its own before
                  the pool): the audio side ends the quantum for the parameters with something to do alone, a ramp
                  or a call not yet passed, kept in a list as commands land and as each finishes; a node's snapshot
                  row is staged when it changed; the render passes a source at rest, not started or ended, in a few
                  instructions, as Chromium's silence path does; and the program side's update places and drops the
                  parameters with a timeline or a call waiting alone. Every program gains, a page holding nodes at
                  rest and sfx's offline count alike, and the pool then costs about nothing at rest. Its cost: the
                  lists kept on both sides, each held by cases to today's results on random graphs. Not a stopgap.
                  **Prototyped and measured** after the owner asked whether it was the production answer or a guess
                  (RESEARCH.md § 24.4, `.scratch/aud30-pool/rest/`, never committed): a voice at rest 39 instructions
                  a quantum where it was 1,375, 64 of them 0.13 µs natively where they were 3.4; a bare context 3,505
                  where it was 138,106; 64 playing voices 9 to 13 % fewer; the loop's render 4.3 % fewer and sfx's
                  74 % fewer; every behaviour case and golden held natively and on wasm, at about 3 % more memory.
                - **(b) The pool made as plays need it:** a voice node made only when a play finds none free, and
                  kept, so the pool grows to the most voices playing at once, about 6 in sfx's scene (0.3 µs a
                  quantum at rest); but a game that once played 64 pays for 64 from then on. A stopgap ahead of (a).
                - **(c) No pool:** each play makes, wires and frees its voice node as today, parts 1 and 2 having
                  taken the search and the gain node; a play keeps its 7.1 to 7.3 µs and its end the release's walk,
                  and AUD-50's Done says a play searches no order, which is already so.
              - **A voice fading after its slot is freed.** A stopped or stolen voice fades over its sound's fade, 10
                ms by default, and its end is read by the next update or the one after (decision 115's start again
                waits for it), so its node is busy for one or two updates after its slot serves the next play. With a
                node a voice, a steal at a full pool has no node to play on. Godot keeps a fading playback outside its
                player's limit and allocates one a play; miniaudio makes a sound when none has ended; FMOD declares at
                its init more channels than real voices. None makes a play wait.
                - **(i) Spare voice nodes for fades, declared:** `MixerOptions` gains the voices that may fade out at
                  once past those playing, 16 by default, made at the make with the rest, as decisions 6 and 36 have
                  every budget; a play that finds none free in a burst past them waits, unheard, for the next update
                  with one free, as a voice paused before its start waits (decision 113), never cut. FMOD's shape.
                - **(ii) A voice node made when none is free, and kept:** never late; the pool grows past the voices
                  to the most ever busy at once, within the context's declared rows, and a play can be refused by the
                  graph's room, as today. Godot's and miniaudio's shape.
                - **(iii) No spare:** a steal at a full pool waits for its victim's node, one or two updates late, 17
                  to 33 ms at 60 frames a second.
              - **Recommended:** (a) as a part of its own before the pool, with (i).
              - **Decided** (the owner, 2026-12-20): (a), once measured (decision 120), and (i) (decision 121). So
                this part is two:
                - **3a. the work follows what changed** (decision 120), each list test-first, held to the whole walk it
                  replaces on random graphs changed at random, and proved by mutation: the parameters with something
                  to do; the snapshot's rows staged where they changed; the render passing a source at rest; and the
                  update's own list. The memory's records and the case counting the slots a quantum's walks visit are
                  re-recorded with their reasons, and what a voice at rest costs becomes a record the gate holds. FEATURES: a row of
                  its own. *Built 2026-12-20* (SPEC.md § The work that follows what changed, § Proved by mutation;
                  decision 120's build: the owners kept by when their rows last changed, each snapshot copy with the
                  quantum it is whole as of; the links 32 bits wide; the record of a voice at rest its counts of work,
                  no parameter ended, no row staged and no voice rendered, held by the `rest` cases on every leg;
                  82 mutations, 78 caught and four shown equivalent, two of those removed with their code);
                - **3b. the mixer's pool** (decisions 119 and 121), as above, its voices and its spares made at the
                  make. *Built 2026-12-20* (SPEC.md § `audio::sound::Mixer`, § Voices, § The render's order; what
                  the build settled is under decisions 119 and 121: a play given its node at the update, most
                  important first; `fadeCapacity`, 16 by default; a play setting only what differs from what its
                  node holds; and, in the engine, a node that plays a buffer taking at each start the place in the
                  order of a node just made, so a mix sums as it did with a node a play and sfx's golden is
                  unchanged. The 13 `pool` cases and three `order` cases hold it on every leg).
  3. **Virtual voices** (decision 116): past the real voices and below −60 dB a voice goes virtual, 512 in all, and
     comes back from its elapsed time, or as its sound chooses from its start, resumed, or killed. It closes AUD-49.
     FEATURES: Virtual voices.
  4. **Cooldown, and sound definitions as data,** a `Sound`'s record past the first part's asked first. FEATURES:
     Cooldown, Sound definitions as data.
  5. **The lower tier's effects in Web Audio's names,** each held by goldens checked against the spec's formulas in
     float64: `BiquadFilterNode`'s eight types, `StereoPannerNode` and `DynamicsCompressorNode`; and meters, peak and RMS
     as snapshots. FEATURES: Biquad filters, Stereo panner, Compressor, Meters.
  6. **The mix:** sends and returns, before the fader and after it; ducking, a snapshot on an event and a sidechain
     compressor on a bus; game parameters and built-in parameters (distance, direction, elevation, speed). FEATURES:
     Sends and returns, Ducking, Game parameters, Built-in parameters.
  7. **The rest of spatial sound:** cones; air absorption, a low-pass by distance on step 5's biquad; Doppler, with
     `playbackRate` and `detune` a-rate; head-relative sounds (the 2D-to-3D blend is step 2's, decision 118);
     occlusion and transmission as filters the program sets; the inverse and exponential models held at
     `maxDistance`, and a curve; several listeners, each sound heard by the nearest. FEATURES: Cones, Air absorption,
     Doppler, Head-relative sounds, Occlusion and transmission, Distance attenuation, Listener.
  8. **Codecs and resampling:** Vorbis and Opus in Ogg (AUD-21); the voices' resampling ladder, cubic and band-limited
     (AUD-23), each sound's default rung asked first; a whole buffer's conversion (AUD-24); and whether a buffer holds
     16-bit samples, asked once the fps's samples' memory is measured. FEATURES: Vorbis, Opus in Ogg, Playback rate and
     detune, Resampling a voice, Converting a whole buffer.
  9. **Streams,** their bytes read in chunks (AUD-25, AUD-27): the bed. FEATURES: Streams.
  10. **The reverbs:** the algorithmic reverb, its design asked first, and the convolution reverb (AUD-28); reverb sends
      and zones. FEATURES: Algorithmic reverb, Convolution reverb, Reverb sends and zones.
  11. **HRTF:** pffft (AUD-16), the converter (AUD-17), the default set (AUD-18), and the panner's `"HRTF"` (AUD-15).
      FEATURES: Panning, HRTF data.
  12. **The channel rules, and the device:** channel count, mode and interpretation; choosing the device and following
      it. FEATURES: Channel count, mode and interpretation; Choosing the device, and following it.
  13. **`examples/sfx`'s second form,** AUD-30's Done below.
- **What it builds:**
  - the upper tier: sounds and their variations, sound definitions as data, voices, limits and stealing, virtual voices,
    priority, cooldown, buses, sends, ducking, game parameters and built-in parameters;
  - spatial sound: the listener, emitters, equal-power and HRTF panning (AUD-15), distance, cones, air absorption,
    Doppler, head-relative sounds, occlusion and reverb sends as the program sets them. Two of them go past Web
    Audio (the audit of 2026-12-16): Doppler's read ratio a frame needs `playbackRate` and `detune` a-rate, which
    Web Audio fixes k-rate, and the distance settings add the inverse and exponential models held at
    `maxDistance`, which Web Audio's ignore past it, as miniaudio clamps every model's distance (line 51863);
  - pffft (AUD-16), the HRTF converter and the default set (AUD-17, AUD-18);
  - Vorbis and Opus (AUD-21), the voices' resampling ladder (AUD-23) and a whole buffer's conversion (AUD-24);
  - streams with their bytes read in chunks (AUD-25, AUD-27);
  - the convolution reverb (AUD-28), and an algorithmic reverb;
  - biquads, the compressor and the stereo panner;
  - meters, the channel rules, and choosing the device and following it.
- **Questions for when it comes up** (decision 114 places each at its step):
  - how a voice's chain, wired once, reaches its sound's bus, placed or not (step 2);
  - a `Sound`'s record past the first part's (decisions 103 and 104 shaped the first);
  - each sound's default resampling rung;
  - the algorithmic reverb's design: a feedback delay network, and which reference.
  - whether a buffer holds 16-bit samples, read as float as it plays, once the fps's samples' memory is measured: a
    stereo minute at 48 kHz is 11.5 MB as float32 and 5.8 MB as 16-bit (the audit of 2026-12-16; miniaudio's
    buffers take a format).
- **Done:**
  - `examples/sfx` runs natively and on the web, with 64 voices placed and a bed streamed;
  - every row's golden passes, and each rung's cost is measured on both legs.

<a id="landing"></a>
## AUD-47: a change heard from where it lands

From the audit of 2026-12-16, which the owner asked for once decision 3 was amended (Web Audio the lower tier's model,
never its limit), of where the lower tier copies a limit of Web Audio's. Its record is AGENTS.audio.md § Where things
stand.
- **The problem.** Decision 33 holds every call until the next `update()`, and `currentTime()` is the playhead the last
  update read, so a time worked from it lands about a program's frame and a callback late: 768 frames in decision
  107's measurement. Decision 32 renders a late event as if it had landed in time (SPEC.md § Parameters), so:
  - a ramp to 0 from `currentTime()` over 10 ms steps to its end, the click decision 107 fixed for a stop alone, and
    every bus fade, duck, crossfade and voice's fade-in meets it;
  - `setTargetAtTime(v, currentTime, 0.005)`, the usual smoothing, renders about 96 % of its step at once at 16.7 ms
    late (1 − e^(−16.7/5));
  - `cancelAndHoldAtTime(currentTime)` mid-ramp holds the value at a frame already rendered past, and the level jumps
    back;
  - an emitter or the listener moved each frame steps its distance gain and pan at the frame rate with a set, or
    overshoots with a ramp a frame;
  - on the page route the snapshot comes by message, so `currentTime()` is staler still.

  Web Audio's absolute times assume a window of a quantum or two: in a browser `currentTime` moves every quantum and
  a message reaches the render thread at its next one (as generally known). Decision 33's batching is this library's
  own, so that assumption does not hold here. The upper tier cannot work round it, holding to the public API
  (decision 2).
- **The peers:** miniaudio's fade-in passes a start of `~0`, which its mixing thread reads as now, and its fade-out
  begins at volume `-1`, the volume the sound has (`third_party/miniaudio/miniaudio.h`, lines 79505 to 79512 and
  79609); its sounds take a `volumeSmoothTimeInPCMFrames` (line 11169), applied where the mixing thread sees the
  change. Godot interpolates every volume change across its mix step, and FMOD Core ramps one by default (RESEARCH.md
  § 23.5); FMOD Studio moves a parameter toward its target at a seek speed (RESEARCH.md § 12.2). Unreal's
  `AdjustVolume` and `FadeOut` take a duration from the volume the sound has, and Tone.js's `now()` adds a 0.1 s
  lookAhead to `currentTime` (RESEARCH.md § 12.3).
- **What it builds,** decision 108 (the owner, 2026-12-18), decision 107's rule for every `AudioParam`, beside Web
  Audio's methods:
  - each flush's landing frame reported on the way back, and placed on the program side;
  - a ramp, linear or exponential, or a target, to a value over a duration, and a hold, each from the quantum its
    command lands in and the value the parameter has there, replacing the parameter's later events;
  - a smoothing time each parameter keeps for `setValue`, 0 by default, over which a set ramps from where it lands,
    answering AUD-30's question of whether a level changed while a voice plays ramps, for the whole graph.
- **What is hard:** decision 42 has the program side count each event by its frame, never fewer than the audio side
  holds, and a landing frame is the audio side's. The frame each flush landed in comes back (decision 32 already
  plans it for replay), and until it is read the program side counts such an event as not yet begun.
- **One rule for a late event** (decision 108): a call carrying its own duration from now starts whole where it
  lands, decision 107's fade among them, and Web Audio's timed calls keep decision 32's rule, heard as at their time.
  Chromium moves a late event to its landing time, which keeps a target continuous but still steps a ramp whose end has
  passed; it was turned down with a shift of a late timed call by its lateness.
- **Done:** AUD-30's bus levels, ducking and emitters change through it, each held by a golden on every leg.

<a id="playhead"></a>
## AUD-49: where a source plays, and a pause

From the audit of 2026-12-16 (AUD-47's section).
- **What a program cannot do.** The way back reports `Freed`, `Ended` and `CurveDone` alone (SPEC.md § The audio side
  and the way back), and the snapshot no playhead. A start at 0, or a late one, begins at the quantum it lands in, which
  nothing reports, and with loops, a rate's changes, the rate's clamp and the loop's wrap, only the audio side knows
  where a source reads. There is no pause. So none of these can be built on the public API:
  - virtual voices, paused or played on silently and resumed from the elapsed time (FEATURES.md, Virtual voices);
  - a layer started in time with music started now, or a sound chained gaplessly after another;
  - a pause menu that pauses the world's sounds and not the interface's;
  - a clip's playhead under varispeed, or a progress bar.
- **Web Audio** has no position and no pause on a source (as generally known): a page tracks `currentTime − when`,
  which a browser keeps within a quantum and decision 33 does not, and pauses by stopping and making a source anew.
- **The peers:** miniaudio's `ma_sound_get_cursor_in_pcm_frames` and `ma_sound_seek_to_pcm_frame`, and a stopped sound
  started again resuming from its cursor (`ma_sound_start`, line 79020); Wwise's virtual voices returning from the
  start or the elapsed time (RESEARCH.md § 10.1); FMOD's `Channel::getPosition`, `setPosition` and `setPaused`, Godot's
  `get_playback_position`, `seek` and `stream_paused`, and Unity's `AudioSource.time` and `Pause` (as generally known).
- **What it builds** (decision 113, 2026-12-19):
  - the frame a source began, reported on the way back: built with decision 111 (2026-12-18);
  - its playhead in its buffer, in the snapshot, read in seconds of the buffer's time, about 24 bytes a node row across
    the snapshot's three copies;
  - pause and resume, faded as a stop is, the playhead held, on the context's one clock;
  - later, a node paused so it pulls no input, a bus, as miniaudio's stopped node does, when a pause menu or the music
    slice asks.
- **Its steps, each test-first and proved by mutation:**
  1. the playhead: each buffer source's position in its snapshot row, natively, on the isolated route and in the page
     route's posts; `AudioBufferSourceNode.playbackPosition()` and `Mixer.position(voice:)`, held under loops, a rate
     changed and its clamp. *Built 2026-12-19* (SPEC.md § `audio::AudioBufferSourceNode`, § Proved by mutation);
  2. `pause(when:, fade:)` and `resume(when:, fade:)` on a buffer source, with the rules decision 113 leaves to the
     build: the latest call wins, as a later stop does, and a frame at level 0 reads nothing; a stop ends it paused or
     not; a released source held for good ends and is freed. *Built 2026-12-19* (SPEC.md §
     `audio::AudioBufferSourceNode`, § Proved by mutation);
  3. the mixer's `pause(voice:)` and `resume(voice:)`, at the sound's fade, with the rules decision 113 leaves to the
     build: a paused voice keeps its slot and its nodes, so it counts against its sound's limit and the mixer's voices,
     and a steal weighs it as heard, silent; one paused before its start waits for its resume to start. *Built
     2026-12-19* (SPEC.md § `audio::sound::Mixer`, § Proved by mutation).
- **Done:** AUD-30's virtual voices built on it (decision 116, AUD-30's second part, step 3): a paused voice a steal
  takes goes virtual and keeps its place.

<a id="restart"></a>
## AUD-50: a source that starts again

From the audit of 2026-12-16 (AUD-47's section).
- **What it costs now.** A source starts once and takes its buffer once, as Web Audio's: a second start or a second
  `buffer` is `InvalidState`. So each play makes a source and a gain, connects, sets, cues and starts them, and releases
  both at their end, and each make, connection or free has the order searched in the next quantum over every declared
  slot: on a full graph 27 to 50 µs at 1,024 nodes and 172 to 244 µs at 4,096 (SPEC.md § The render's order), 1 to 2 %
  and 6 to 9 % of a 2.67 ms quantum, in every quantum a play lands in or a voice ends. And `nodeCapacity` must hold
  every voice playing, fading, or ended and not yet freed.
- **Web Audio's reason** is a browser's (as generally known): a node is a cheap object its collector frees, and a new
  one never races the render thread's view of an old one. Here a node is a declared row of 1,573 bytes and a change
  to the graph is a search.
- **The peers:** miniaudio's `ma_sound_start` plays a sound again from its end (lines 79020 to 79040); FMOD Core plays
  on channels from a pool sized at its `init` (as generally known); Godot's polyphonic stream reuses its slots
  (RESEARCH.md § 23.2).
- **What it builds** (decision 115, 2026-12-19): a source that may start again once it has ended or stopped, and take a
  new buffer while stopped. Its `Ended` names the start it ends, so a stale end is never read as the new play's. A
  mixer then wires its voices' chains once, at its make, and a play is a cue, a start and a set.
- **Its steps, each test-first and proved by mutation:**
  1. the lower tier (AUD-30's second part, step 1): `start(when:, offset:, duration:)` again once the source's `Ended`
     is read, `InvalidState` while it plays; `setBuffer` while it is not playing; each start counted, and its `Started`
     and `Ended` naming it, natively, on the isolated route and in the page route's posts; a start's playhead, pause
     level and stop its own, the loop and the parameters kept. *Built 2026-12-19*, the start named in the snapshot's
     row alone, as decision 115's gate leaves the events no stale end to name (decision 115, Settled in step 1's build;
     SPEC.md § `audio::AudioBufferSourceNode`, § Proved by mutation);
  2. the mixer's pool (AUD-30's second part, step 2), its question asked first: asked and decided on 2026-12-20
     (decisions 117 to 121), a real voice one node the mixer makes at its make, on an order the engine keeps, once
     the work of a quantum follows what changed, its voices fading out on spare nodes, declared. *Built 2026-12-20*
     (AUD-30's step 2, parts 1 to 3b).
- **Done:** AUD-30's voice pool plays on voices made once, and a play in a full graph searches no order: the `pool`
  cases' first holds forty plays on a mixer to no node made and no search of the order, and its last 96 plays
  against the lower tier's own render.
- **What it found** (SPEC.md § The render's order, What a play costs on the mixer's voice nodes): with the order
  never searched and no node made, a play is about 0.55 µs natively, and the defaults' 6.7 to 6.8 µs is two walks
  older than the pool, a start's of the declared buffers and an end's of the declared rows. They are
  [AUD-53](#start-cost).

<a id="start-cost"></a>
## AUD-53: a start and an end that cost what they change

Found by the probe of a play's cost on the mixer's voice nodes (`.scratch/aud30-pool/play`, 2026-12-20; SPEC.md § The
render's order). Decision 120 has a quantum's and an update's work follow what changed; these two walks still follow
what is declared.
- **A start walks the declared buffers twice,** on the program's side: a start that plays a buffer asks whether the
  context already holds its samples (`ContextState.holding`, `src/graph/graph.kama`), then takes a hold on them
  (`acquire`), each a pass over every declared buffer slot, about 6 ns a slot for the two. At the default 1,024
  buffers that is 6.2 µs of a play's 6.7 to 6.8 µs natively, and at 4,096 buffers a play is 26.3 to 26.9 µs; with 8
  declared it is 0.53 to 0.58 µs.
- **An end makes the lifetime walk due,** on the audio side: every buffer source's end sets the walk due whether or
  not its node was released (`src/graph/engine.kama`, where a source ends), as a release and a cut from all do, and
  the walk is three passes over every declared row (`Engine.collect`). An end is 2.2 to 2.3 µs natively at 1,024
  rows, 1.7 µs at 96 and 7.9 to 8.0 µs at 4,096. A mixer's voice nodes are never released while it lives, so none of
  their ends can free anything.
- **The mixer's update walks what is declared too,** on the program's side: every voice slot to follow its emitter,
  every voice slot once for each of the frame's starts and once more, every voice slot for the starts read and the
  ends, and every voice node to see whether it came to rest. Counted while the pool's mutations were sharpened
  (2026-12-21, cachegrind, aarch64): one more check a voice node an update, for a node wired into a dropped bus,
  cost 325,478 instructions a second of sfx's audio, 1.8 % of its render, about 11 a node at sfx's 80 nodes and 375
  updates a second, so that walk stayed behind a flag. Each of the update's own walks is of that size.
- **What it builds,** each test-first, held to the walk it replaces on random graphs and proved by mutation:
  - the buffers a context holds found by their samples without a pass over the table, its shape asked first (a
    hash of the samples' address beside the table, or the slot kept in the buffer's own shared state);
  - the lifetime walk due only when a node that could be freed was released, ended or cut, and then over the nodes
    released, not every row;
  - the mixer's update over the voices that play, wait or follow an emitter that moved, and the voice nodes that
    play, each listed as it becomes so, as the lower tier lists its parameters with something to do (decision 120).
- **The peers,** to read at source when it comes up: miniaudio's resource manager keeps its data buffers in a binary
  tree keyed by a hash of the name, and its nodes are freed by the caller, with no walk (as generally known).
- **Done:** a play and an end at 4,096 buffers and 4,096 rows cost what they cost at 8 and 96, within the probe's
  noise, on both legs; a mixer's update with every voice at rest costs the same at 8 voices and at 512; and a record
  the gate holds says each in counts of work.

<a id="first-frame"></a>
## AUD-52: the worklet's first frame, from more than one quantum

Found by `examples/sfx`'s live web run (2026-12-20; AGENTS.audio.md, step 7's second part, its reader).
- **What goes wrong.** The web device places its frames on the context's clock by the worklet's `currentFrame` at
  its first callback, read once on each route (`csrc/kama_audio_web.c`'s `process`, `js/kama_audio_page.js`'s
  processor), and the output timestamp (decision 58) is the context's frame less that. Chromium sets `currentFrame`
  at each quantum's end only when it takes the graph's lock at a try
  (`BaseAudioContext::UpdateWorkletGlobalScopeOnRenderingThread`, read at 157.0.8103.50), so a quantum rendered
  while the page's thread holds that lock reads the frame of the one before. A first callback that reads so leaves
  every output timestamp a quantum, 128 frames, ahead for the context's life.
- **How often:** in the sfx run's recorder, 1 quantum of 11,680 over 10 runs on the page route in Chrome for
  Testing 157 on the Mac at a load of 7 to 9, its own count unbroken; the first callback's own odds are not
  measured, and a context's start is when the page's thread most often holds that lock.
- **What it builds,** test-first on a faked read: the offset between the context's frames and the device's is
  constant, and a read that lags only lowers it, so it is the greatest `currentFrame` less the frames rendered seen
  over the device's first quanta, how many decided by what the read costs in the callback on each route.
- **Upstream:** a report to Chromium, drafted in `.scratch/chromium/` with the recorder as its repro, since Web
  Audio has `currentFrame` the frame of the block being processed.
- **Done:** a faked first read a quantum behind leaves the output timestamp where a true one does, on both routes,
  and the recorder's count of lagging labels is said by a case.

<a id="music"></a>
## AUD-31: adaptive music

**What drives it:** a game's music, which follows play: sections joined on the bar, layers brought in by intensity,
stingers on the beat, and the music ducked under dialogue. The game middleware has all of it (RESEARCH.md § 10.1).

- **What it builds:**
  - a tempo and bar clock, and quantized starts;
  - events on beats and markers, and sync points;
  - music transitions, horizontal sequences, vertical layers and stingers;
  - exact seeks and loops in streams (AUD-26), and gapless hand-offs;
  - snapshots, and states and switches.
- **Questions for when it comes up:**
  - the tempo map's shape as a function from beats to frames, which this clock reads and a DAW engine edits
    (decision 29);
  - how a section's grid is authored (in the sound's record, or read from the file's markers).
- **Done:** `examples/music` moves between three sections and two layers on the bar, with no gap, on both legs, and its
  golden passes.

<a id="voice"></a>
## AUD-32: voice chat

**What drives it:** players talking. The microphone is captured and cleaned of the game's own sound, encoded and handed
to the program's network, and the remote voices come back to be decoded, placed and mixed. Captions read the same
frames. kyoten's networked play (KYR-18) and its accessibility (KYR-76) both need it.

- **What it builds:**
  - input (AUD-12): the microphone, the platform's echo cancellation, noise suppression and gain control, and duplex;
  - frames tapped to the program, and a source the program feeds;
  - the engine's output as a media stream on the web;
  - Opus encoding, voice activity detection, and an expander as a gate.
- **The network is the program's.** On the web, WebRTC has its own Opus, jitter buffer and echo canceller, so a remote
  WebRTC track may enter as a media-stream source instead.
- **Questions for when it comes up:**
  - WebRTC's media path against our own Opus over a data channel, on the web;
  - the jitter buffer and loss concealment: Opus's own, or ours;
  - echo cancellation natively where the OS has none (Linux).
- **Needs the owner:** a real microphone, on the owner's hardware with the owner's OK (decision 18).
- **Done:**
  - `examples/voice` loops a recorded voice through encode and decode on both legs;
  - its echo cancellation is measured with the owner's microphone;
  - its taps carry the frames a recognizer needs: the tap, the fed source and the media-stream output are speech's
    half here (decision 30).

<a id="headset"></a>
## AUD-33: spatial sound on a standalone headset

**What drives it:** a headset's sound must follow the head: an Ambisonics field turned by the head's pose every frame,
decoded binaurally once, with low latency. kyoten's VR example (kyoten-example-vr) runs on Meta Quest.

- **What it builds:**
  - Ambisonics at first and third order, rotated by the head's pose (AUD-15);
  - the head pose from OpenXR natively and WebXR on the web;
  - miniaudio's AAudio backend on Android.
- **It needs** kama's Android app (kyoten's KY-2) and an XR package (kyoten's KYR-31). It moves earlier as soon as
  those land, since its audio needs are small.
- **Done:** `examples/headset` turns a field with a pose read from the runtime, natively on Quest and on WebXR, and its
  golden (a recorded pose path rendered offline) passes.

<a id="synth"></a>
## AUD-34: a synth on MIDI

**What drives it:** an instrument played live: a key pressed on a MIDI keyboard sounds within a few milliseconds,
polyphonic, shaped by envelopes and filters, with a program's own oscillator as a processor.

- **What it builds:**
  - oscillators, `PeriodicWave`, the constant source and noise;
  - a-rate parameters, parameters driven by nodes, and modulators;
  - the waveshaper, and chorus, flanger, phaser and tremolo;
  - polyphony and voice allocation;
  - MIDI in, its timestamps as stamped frames;
  - processors registered by name (AUD-8).
- **Questions for when it comes up:**
  - MIDI 2.0 natively, where Web MIDI has only 1.0;
  - Safari, which has no Web MIDI.
- **Done:** `examples/synth` plays a recorded MIDI file offline into its golden on both legs, and live from Web MIDI and
  the OS's MIDI.

<a id="session"></a>
## AUD-35: a multitrack session

**What drives it:** a DAW's engine and a game's cinematic mix need the same graph: tracks of clip players, each with
inserts, a fader and sends, automation lanes as parameters' curves, every path's latency compensated, and the mix
bounced offline faster than real time to a file that equals its playback. Decision 2 already put this in the lower
tier.

- **What it builds:**
  - latency reported and compensated, sidechain inputs, and a bounce;
  - delay, parametric EQ, the limiter, the channel splitter and merger, bypass, and dither;
  - the analyser, loudness and true peak;
  - recording to a file, and input latency;
  - FLAC, and writing WAV;
  - command capture and replay;
  - render workers (AUD-13).
- **What is not built here** (decision 29): the transport, editing the tempo map, tracks, clips, takes and plugin hosting
  (CLAP natively, WebCLAP on the web) are a DAW engine's, a package of its own on this one's public API. This slice
  proves the graph carries it.
- **Done:**
  - `examples/session` mixes 16 tracks with automation and sidechains, and bounces;
  - the bounce equals its real-time playback, sample for sample, on every leg;
  - its loudness matches libebur128's reference.

<a id="objects"></a>
## AUD-36: audio objects and height beds

**When:** a program asks for 7.1.4 or object output. Each platform's object API, and the web's lack of one, are
measured first.

<a id="haptics"></a>
## AUD-37: haptics from sound

**When:** a program asks. A haptics bus feeds a controller's or a headset's vibration from sound, through the
platform's haptics API. On the web that is the Gamepad API's vibration.

<a id="kama-native"></a>
## AUD-38: kama in place of the vendored C

**When each measures equal.** Each vendored C library sits behind the package's own seam so kama can replace it, and the
owner foresees that it will (decision 17):
- a kama FFT for pffft, measured against it at `-O3`: a wasm release is `-O3` since KR-332, and a size-first program
  keeps the package at speed with `release.speed` (KAMA_GAPS.md KAUD-6, retired 2026-11-17);
- kama device backends for miniaudio;
- a kama rung for libsamplerate, at 140 dB or better.

No program sees the change.

<a id="lost-stream"></a>
## AUD-41: a page whose first stream Firefox lost

The owner, 2026-12-07, "Roadmap row: measure (Recommended)", once the armed browser leg caught the fault (RESEARCH.md
§ 18.3, the end).
- **What a player meets.** Firefox renders all of a page's contexts at one rate through one stream from the AudioIPC
  server in its main process. Once in a few hundred runs, the server starts the page's first stream and stops it, and
  the page hears neither. No context in the page ever runs, and `WebAudioDevice.state()` stays `Stopped` for the page's
  life: silence, with nothing reported.
- **Measure first:**
  - **How to make it happen on purpose,** since it came 3 times in about 310 runs. For example, ending the server's
    stream under the page.
  - **Whether making the page's contexts anew recovers it.** Firefox keeps one graph per window, rate and output device,
    and retires it only once the page holds no track on it (`MediaTrackGraphImpl::RemoveTrack`), so every context the
    page holds may have to go first, a closed one whose worklet still holds it among them.
  - **How soon a start that never runs can be told** from a page still waiting for its first gesture (AUD-10), which
    looks the same from the program's side: started, `suspended`, no callback.
- **Then decide:** whether the device detects it and remakes its context, or reports it as an error the program sees.
  Either way it binds kyoten's audio module, which a game in Firefox reaches through this device.

<a id="publish"></a>
## AUD-39: the first publish

**What drives it:** the library's first users take it from the registry, not from a path.
- **What it needs:**
  - `tests/` green on every target the library claims;
  - the notices complete (pffft's FFTPACK notice, SADIE II's citation, each vendored decoder's);
  - the README and the description written for the registry.
- **Done:** a program outside the repository builds the loop example from the registry, natively and on the web.
