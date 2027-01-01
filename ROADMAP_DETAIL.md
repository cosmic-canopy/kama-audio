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
  1. **A source that starts again** (decision 115): the lower tier's buffer source started again once its
     `Ended` is read, and given a new buffer while stopped, each `Started` and `Ended` naming its start. FEATURES: A
     source that starts again. *Built 2026-12-19*, its start named in the snapshot's row.
  2. **The voice pool:** each real voice's chain wired once, at the mixer's make, so a play is a cue, a start and a
     set, and in a full graph searches no order. **Asked first,** with what `examples/sfx`'s scene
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
            moved; and a play in a full graph searching no order. FEATURES: Voices.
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
                  and a play already searches no order.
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
                  unchanged. The `pool` cases, 15, and four `order` cases hold it on every leg; 80 mutations on
                  `75d0ce8` left 16 uncaught, and on `4afb0c3`, its code and cases sharpened for them, 76 of 80
                  are caught, three shown equivalent and one a cost alone: SPEC.md § Proved by mutation).
  3. **Virtual voices** (decision 116): past the real voices and below −60 dB a voice goes virtual, 512 in all, and
     comes back from its elapsed time, or as its sound chooses from its start, resumed, or killed. It closed the row of
     where a source plays and a pause (decision 113), whose three steps it builds on.
     Laid out and decided on 2026-12-22 (decision 126), in two parts, each test-first and proved by mutation:
     - **3a. a sound's loop:** `SoundOptions`' `loop`, `loopStart` and `loopEnd`, Web Audio's names, which each play's
       voice node is set to where they differ from what it last played with; a looping play sounds until it is stopped
       or stolen. Held by goldens on every leg. FEATURES: Looping sounds.
     - **3b. the virtual voices:** `MixerOptions.virtualCapacity`, 512, the voices kept, real and virtual; at each
       update the voices weighed as a steal weighs them, the first `voiceCapacity` heard above −60 dB real and the
       rest virtual, a 3 dB margin at the threshold and at the count; a voice going virtual faded out on a spare voice
       node and its time counted at each update through its rate and its loop, a one-shot whose end passes ending; one
       coming back started where it would be and faded in over its sound's fade; a paused voice virtual; past
       `virtualCapacity` a play stealing as now. A sound chooses its return. `examples/sfx`'s scene gains a bed far
       away that goes virtual and comes back, held offline and live. FEATURES: Virtual voices. *Built 2026-12-22 and
       2026-12-23: the virtual voices, each sound's return, `SoundOptions.virtualReturn` (the owner's name, decision
       126), a voice going virtual only once an update has read its playhead, which sfx's bed found, and the bed, held
       offline to its golden and live on every leg (SPEC.md § Virtual voices, § `examples/sfx`).*
  4. **Cooldown, and sound definitions as data,** a `Sound`'s record past the first part's asked first. FEATURES:
     Cooldown, Sound definitions as data.
     Laid out and decided on 2026-12-23 (decision 127; RESEARCH.md § 24.5), in two parts, each test-first and proved
     by mutation:
     - **4a. the cooldown:** `SoundOptions.cooldown`, seconds, from the last play taken on the mixer's clock, a play
       inside it `AudioError::TooSoon` with nothing drawn or changed; `examples/sfx`'s scene gains a play its cooldown
       refuses, its golden held. FEATURES: Cooldown. *Built 2026-12-23: the bed played twice with the first step, its
       cooldown of 1 s refusing the second (SPEC.md § Cooldown, § `examples/sfx`).*
     - **4b. the record:** `SoundRecord` and `VariationRecord`, read and written by any std backend, and
       `Sound.fromRecord(mixer:, record:, assets:)` through the program's `SoundAssets`, a name it cannot resolve
       `AudioError::NotFound`; held on every leg by cases reading records from JSON, a layer merged. FEATURES: Sound
       definitions as data. *Built 2026-12-23: the record and `Sound.fromRecord`, and `examples/sfx`'s three sounds
       defined in its `assets/sounds.json`, its golden unchanged (SPEC.md § Sound records, § `examples/sfx`).*
  5. **The lower tier's effects in Web Audio's names,** each held by goldens checked against the spec's formulas in
     float64: `BiquadFilterNode`'s eight types, `StereoPannerNode` and `DynamicsCompressorNode`; and meters, peak and RMS
     as snapshots. FEATURES: Biquad filters, Stereo panner, Compressor, Meters.
     Laid out and decided on 2026-12-23 and 24 (decision 128; RESEARCH.md § 24.6), in five parts, each test-first and
     proved by mutation:
     - **5a. `StereoPannerNode`:** `pan` a-rate in [−1, 1], 0 by default; at most two channels in, stereo out; the
       spec's law in float64, the panner's equal power written once; no state and no tail. *Built 2026-12-24: held to
       its golden on every leg (SPEC.md § The lower tier's effects).*
     - **5b. a node's state, then `BiquadFilterNode` and its tail:** a stateful node's state drawn from the program's
       memory at its make, its address crossing in its command, the page route's far side drawing its own, given back
       once the node is freed; the filter's eight types, its four a-rate parameters and `getFrequencyResponse`, direct
       form I in float64, coefficients recomputed only on a change; its tail rendered while its state is not silent,
       denormals flushed at each quantum's end, the lifetime walk freeing it once it ends. *Built 2026-12-24: held to
       its golden on every leg, the far side answering a make it refuses for its state's room, a muted filter's tail
       ended (SPEC.md § A node's state, § `audio::BiquadFilterNode`, § The filter's render).*
     - **5c. a bus's effect chain, and sfx's use** (decision 129): every `audio::sound::Bus` made with an input, a
       `GainNode` at 1 its children feed, and carrying an ordered chain of lower-tier nodes between its input and its
       level, `addEffect(node:)`, `insertEffect(node:, at:)`, `removeEffect(node:)` and `effectCount()`, on the lower
       tier's public `audio::EffectChain` (decision 2); each place drawn from the context's memory at its add; a node in
       one chain at most; the chain holding the backlog's room for its cut, which its drop sends; a voice stopped,
       stolen or gone virtual holding its bus on its voice node until its fade's end is read (decision 129, as amended
       on 2026-12-25). `examples/sfx`'s steps' bus carries a lowpass and the stereo panner, its golden recorded again
       and its records raised, each with its reason. FEATURES: Effects on a bus, Biquad filters and Stereo panner
       built, with sfx's budget. *Built 2026-12-25: held to sfx's golden on every leg (SPEC.md § `audio::EffectChain`,
       § Buses).*
     - **5d. `DynamicsCompressorNode`:** the spec's look-ahead and parameters, on WebKit's kernel as Chromium has it
       (decision 130, 2026-12-25; RESEARCH.md § 24.7): a program written for Web Audio's node hears what Chrome renders,
       held to Chrome's samples. Its layout is decision 131's (RESEARCH.md § 24.8):
       - its tail ends once a quantum of silence leaves its whole state as it found it;
       - the kernel runs in its own float, on musl's libm;
       - it takes every channel of its input up to the most a node carries, one gain for all set by the loudest;
       - `makeupGain` is the draft's, `"automatic"` by default;
       - `reduction` is Chromium's meter, read as a parameter's value is.

       Its cases are held to Chrome 157's own samples, and its golden is one hash on every leg. The package's first
       `THIRD-PARTY-NOTICES.md` comes with it, WebKit's notice. *Built 2026-12-25: held to Chrome 157's samples and its
       golden on every leg, a parameter its node sets refusing every change (SPEC.md § `audio::DynamicsCompressorNode`,
       § The compressor's render). `examples/sfx`'s master carries one at Web Audio's defaults, the owner's choice
       (decision 131), its golden recorded again; FEATURES' Compressor row partial, Web Audio's parameters built.*
     - **5e. meters, peak and RMS as snapshots** (decision 132, 2026-12-25; RESEARCH.md § 24.9): `audio::MeterNode`, a
       lower-tier node that passes its input through unchanged and meters every channel of it, up to the most a node
       in its context carries. Its ballistics run on the audio side, a quantum at a time:
       - the peak rises to the quantum's loudest sample at once, or by 10 dB each `attack` seconds, then holds for
         `hold` seconds, then falls 10 dB each `release` seconds (0.85, IEC 60268-18's 20 dB in 1.7 s), and a
         release of 0 reads the raw quantum;
       - the RMS is the square root of an exponential average of each quantum's mean square, reading 99 % of a steady
         level in `rmsTime` (0.3 s, the VU meter's), and 0 reads the raw quantum;
       - the work is float64 and each reading is rounded once.

       `peak(channel:)`, `rms(channel:)`, `loudestPeak()`, `loudestRms()` and `channels()` are linear, read from the
       snapshot the last update took. They cross as values the render sets, as `reduction`'s do (decision 131), the
       meter's kind carrying its context's channels so its readings fit them. The four times are attributes set at any
       time (decision 106), `Range` below 0 or not finite. Its state is drawn at its make (decision 128). Its tail
       runs while a reading is above 0, a level under 2^−24 (−144.5 dB) reading 0, so a meter left in silence rests.
       `BusOptions.meter` puts one after a bus's level and `Bus.meter()` hands it out; `MixerOptions.master` is the
       master's `BusOptions`. Its cases are held to the decision's formulas, IEC's fall and the VU's rise, a golden of
       its readings one hash on every leg, the rest oracle's random graphs and the page route. sfx's use is asked once
       it is built. *Built 2026-12-25: its readings held bit for bit at every quantum to the decision's formulas and to
       IEC's fall and the VU's rise, its golden on every leg, a bus's and the master's read as a meter wired by hand
       (SPEC.md § `audio::MeterNode`, § Buses). A parameter the render sets is compared with the value it holds, which
       a make had left stale. sfx uses one in 6f.*
  6. **The mix:** sends and returns, before the fader and after it; ducking, a snapshot on an event and a sidechain
     compressor on a bus; game parameters and built-in parameters (distance, direction, elevation, speed). FEATURES:
     Sends and returns, Ducking, Game parameters, Built-in parameters.
     Laid out and decided on 2026-12-25 (decision 133; RESEARCH.md § 24.10), in six parts, each test-first and proved
     by mutation:
     - **6a. a bus's sends:** a send placed in a bus's chain as an effect is, between two of its effects, after the
       last of them (pre-fader) or after its level (post-fader), hands a copy of the mix there, at its own linear
       level, 1 by default and glided as a bus's level is, to another bus of the mixer, its return, whose input takes
       it beside its children; a send into its own bus, or into one whose mix reaches it, is refused, since the graph
       would mute the cycle. A sound's own send, by distance, is step 10's. FEATURES: Sends and returns. *Built
       2026-12-26 (SPEC.md § Sends, § `audio::EffectChain`): each render held to the bit to the same nodes wired by
       hand, and a voice weighed through its bus's sends, decision 103 amended. sfx uses one in 6f.*
     - **6b. the graph's input index, and the compressor's key:** Web Audio's `connect` `input` on the lower tier, each
       of a node's inputs mixed into its own block, which the order, the far side and the rest oracle know; then
       `DynamicsCompressorNode`'s second input, its key, which its detector reads in place of its input, its gain on its
       input in the same quantum, past Web Audio's one input (decision 3, as amended); and a bus's compressor keyed by
       another bus's mix. The unkeyed kernel stays held to Chrome 157's samples. FEATURES: Ducking, its sidechain. *Its
       first half built 2026-12-27 (SPEC.md §§ `connectAt`, `audio::DynamicsCompressorNode`): `connectAt` and
       `disconnectAt` on every node, and `DynamicsCompressorOptions.key`; the mix, one for an input and a key, reads
       plain pointers, about 23 % off the render's instructions, as the gain's, a buffer's and the panners'
       loops do since the same day, 85 % off what was left of the loop's and 33 % off sfx's. Its second
       half built the same day (SPEC.md § Keys): `Bus.addKey`, a compressor a key feeds staying in its chain, and a
       voice weighed at no less than what its bus's keys lower, decision 103 amended. sfx uses one in 6f.*
     - **6c. snapshots, and the duck on an event:** `audio::sound::Snapshot`, level changes in dB on buses and sends
       with a fade in and a fade out, started and stopped by the program or by a bus's voices while any sounds,
       several at once adding in dB, each change sent by the lower tier's ramps from where it lands (decision 108).
       AUD-31's snapshots grow the same object. FEATURES: Ducking, its snapshot.
       *Built 2026-12-27 (SPEC.md § Snapshots, § A change from now): a change is a gain's second parameter, after the
       level the program sets, and a fade is sent whole, a ramp from now and others after it, each corner where a
       fade ends, so the audio side runs it though the program stalls. A snapshot's starts are counted, `stopAll`
       ending them all, and a voice is weighed by it as far as it has faded. sfx uses one in 6f.*
     - **6d. game parameters:** a named value, the mixer's, an emitter's or a voice's, a voice's over its emitter's
       over the mixer's; curves mapping it to a bus's level, a send's level, a sound's level and pitch and an effect's
       parameter, worked at each update before the voices are weighed, with a seek speed; continuous, discrete and
       labelled. FEATURES: Game parameters. *Laid out 2026-12-27* (decision 133), in five parts, each test-first; what
       joins two points of a curve was asked, and the first four hold straight stretches, which every answer keeps:
       - **6d1. a mixer's parameter, and a bus's and a send's level by it:** `audio::sound::GameParameter`, its range,
         its value and its seek speeds; `Bus.setGainCurve` and `Send.setLevelCurve`, their dB added to the snapshots'
         in the same gain, worked before the voices are weighed.
         *Built 2026-12-27 (SPEC.md § Game parameters): a value set moves to its goal on a straight line of the audio
         side's clock at its seek speeds, `jumpTo` passing them; an update visits the parameters on their way and reads
         the curves of those that moved alone; and a bus or a send made since the last update is there from its first
         frame.*
       - **6d2. a sound's level and pitch, and an emitter's and a voice's values:** `Sound.setGainCurve` and
         `setPitchCurve`, each voice read at its own value, else its emitter's, else the mixer's, from its first frame,
         and a virtual voice's clock at the pitch it would have; `Emitter.setParameter` and `Mixer.setParameter`, each
         with a `clearParameter` (decision 133, *What 6d2's layout settles*). *Built 2026-12-27 (SPEC.md § Game
         parameters). With it a voice given the node of one that ended inside its fade in no longer goes on with that
         fade, a defect since step 3.*
       - **6d3. an effect's parameter:** a curve on any `AudioParam` of the mixer's context, in the parameter's own
         unit.
         *Built 2026-12-27 (SPEC.md § Game parameters): `Mixer.setParamCurve`.*
       - **6d4. kinds and records:** whole numbers, labels, and a sound's curves and a parameter as data.
         *Built 2026-12-27 (SPEC.md §§ Game parameters, Sound records): `GameParameterOptions.discrete`,
         `GameParameterRecord` and its labels, `SoundRecord.gainCurves` and `pitchCurves`.*
       - **6d5. a bent stretch:** `CurvePoint.bend` and the record's, -1 to 1, of the stretch after its point, the
         owner's answer of 2026-12-28 (decision 133, *What 6d5's layout settles*). *Built 2026-12-28 (SPEC.md § Game
         parameters).*
     - **6e. built-in parameters:** distance, direction, elevation and speed, each a voice's, worked at each update by
       FMOD's definitions in Web Audio's frame and read by a sound's curves. FEATURES: Built-in parameters. *Laid out
       2026-12-27* (decision 133, *What 6e's layout settles*), in two parts, each test-first:
       - **6e1. distance, direction and elevation:** `GameParameterOptions.type` and the record's, a voice's own worked
         from where it and the listener were last set, and what refuses to set one. *Built 2026-12-28 (SPEC.md § Game
         parameters).*
       - **6e2. speed:** `Emitter.setVelocity` and `Mixer.setListenerVelocity`, set by the program, the owner's answer
         of 2026-12-28, and `ParameterType`'s `Speed` and `SpeedAbsolute` (decision 133, *What 6e2's layout settles*).
         *Built 2026-12-28 (SPEC.md §§ Game parameters, Emitters and the listener).*
     - **6f. sfx's uses, asked:** a send, the steps lowered by the shots through a key, a snapshot, a game parameter a
       bus's meter drives (decision 132) and a built-in one; its golden recorded again and its records raised, each with
       its reason. FEATURES: those four rows and Meters built, with sfx's budget. *Built 2026-12-28, and step 6 with it
       (SPEC.md § `examples/sfx`): five of the owner's choosing, six by the harness's count, which renders the scene
       without each and holds what it does.*
  7. **The rest of spatial sound.** FEATURES: Spread and size, Distance attenuation, Cones, Air absorption, Occlusion and
     transmission, Doppler, Head-relative sounds, Listener. The 2D-to-3D blend is step 2's (decision 118).
     Laid out on 2026-12-30 (decision 134; RESEARCH.md § 24.12), in eight parts, each test-first and proved by mutation;
     what is the owner's to choose is asked as each part comes:
     - **7a. a near sound's width:** a voice's pan narrowed toward the middle by its nearness, from twice its
       `refDistance`, and by its height, by the sine of its elevation squared, both on by default for a mixer's placed
       sounds, `PannerNode` unchanged. FEATURES: Spread and size, its first rungs. *Built 2026-12-30 (SPEC.md § A voice in
       one node, How near and height narrow it). Heard by the owner that night, on headphones: the nearness now from half
       its `refDistance`, and the far ear left a trace wherever a sound is, `sideSpread` (decision 136).*
     - **7b. the listening bench:** `examples/bench`, a page with the listener from above and a few sources dragged as they
       sound, 7a's settings beside them and what each does read back, held by scripted drags on fake outputs. Each part
       after it adds its own setting. *Built 2026-12-30 (SPEC.md § `examples/bench`), and with it a sound's placing
       settings set as it plays (§ `audio::sound::Sound`).*
     - **7c. the distance models held at `maxDistance`,** the inverse and the exponential ones, for a voice, Web Audio's
       ignoring it; and a curve by distance, which 6e1's built-in distance gives a sound's level already, held by a case
       and a record. FEATURES: Distance attenuation. *Built 2026-12-30 (SPEC.md § A voice in one node, Held at its
       `maxDistance`).*
     - **7d. cones:** Web Audio's three on `PannerNode` and on a voice, an emitter's facing, and FMOD's cone angle and
       orientations as built-in parameters (decision 133). FEATURES: Cones. *Built 2026-12-30 (SPEC.md § Space: the panner
       and the listener, The panner's render; § A voice in one node, Which way it faces; § Emitters and the listener;
       decision 135).*
     - **7e. a voice's filter:** one low-pass a voice carries, its cutoff the lower of what air absorption asks by distance
       and what the program sets for an occluded sound, with occlusion's level. Asked: whether air absorption is on by
       default. FEATURES: Air absorption, Occlusion and transmission. *Built 2026-12-30, off by default (SPEC.md § A voice in
       one node, What muffles it; § Emitters and the listener; decision 135). Left to rows of their own: a curve over the
       filter's cutoff (AUD-62), and an occlusion of the direct sound alone (AUD-63).*
     - **7f. Doppler,** from the velocities 6e2 set, a virtual voice's clock at the pitch it would have. Asked: its default
       strength. FEATURES: Doppler. *Built 2026-12-31, off by default (SPEC.md § Emitters and the listener, How a pitch bends;
       decision 137). Planned with `playbackRate` and `detune` a-rate, and built without: the roughness is the program's
       frames', not the quanta's, so each update aims the pitch ahead instead, and both stay Web Audio's k-rate.*
     - **7g. head-relative sounds, and several listeners.** Asked: a sound heard by the nearest listener alone, or FMOD
       Studio's gain of the nearest and pan of all in range. FEATURES: Head-relative sounds, Listener. *Built 2027-01-01, FMOD
       Studio's, the owner's answer (SPEC.md § A voice in one node, Who hears it; § Emitters and the listener, Several
       listeners; decision 138). Left to a row of its own: an output for each listener (AUD-65).*
     - **7h. sfx's uses, asked,** as 6f's were: its golden recorded again and its records raised, each with its reason.
       Every row above built then.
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
    Doppler, head-relative sounds, occlusion and reverb sends as the program sets them. One of them goes past Web
    Audio (the audit of 2026-12-16, which had Doppler for a second, needing `playbackRate` and `detune` a-rate: it does not,
    decision 137): the distance settings add the inverse and exponential models held at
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
