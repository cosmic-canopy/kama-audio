# Changelog

All notable changes to `@kama/audio`. The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
package follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

0.2.0, not yet published.

- **It needs kama 0.9.1523 or later,** for kama's `const` rules (its KR-532; AUD-64, 2027-01-01): `UnsafeConstPtr<T>` is
  spelled `UnsafePtr<const T>` there and `ConstView<T>` `View<const T>`, and no compiler reads both spellings. The types
  are the ones they were, so a program that names none of them changes nothing but its compiler.
  - `audio::rt`'s `Backlog.at(position:)` lends the item, a `const ref T`, in place of a copy of it.
  - A sound's variations and the graph's buffers are kept as they are, with no type of the package's own around each.
  - A page's web code is 4 to 10 KB larger, nearly all of it the checks kama now makes as an element is read through state that
    handles share (KAMA_GAPS.md KAUD-33; AUD-66). A mix costs what it did; a graph of a few nodes about 3 % more
    (KAUD-34), its memory unchanged.
- Two players are heard on one pair of speakers, a camera fades to another, and a sound stays put on the head (decision 138,
  2027-01-01). One listener is heard as it was, to the bit.
  - **`listenerCapacity`** on `OfflineAudioContextOptions` and `AudioContextOptions`, 1 by default and at most 8, and
    `listenerAt(index:)` on a context and on a mixer, whose answer is a `Listener`: its place, its turn, its velocity, its
    smoothing time and its **`weight`**, 0 to 1. A placed sound is as loud as for the nearest listener and panned for every one
    within range, as FMOD Studio's is.
  - **`EmitterOptions.listenerMask`** says which listeners hear what is placed at an emitter, and **`headRelative`** fixes an
    emitter to the head. A `VoiceNode` has both, and an `AudioListener` a `weight()`.
  - **Changed: a `BaseAudioContext` has one method more,** `listenerAt(index:)`.
  - A context takes 14 KB more of its memory, a table of where its listeners are, and 14 KB for each listener past the first;
    and a page's web code is 7 KB larger, 11 KB with the mixer.
- A placed sound's pitch bends as it and the listener move, the Doppler effect (decision 137, 2026-12-31). Off until asked for.
  - **`dopplerFactor`** on `SoundOptions` and `SoundRecord`, with `Sound.setDopplerFactor`: 0 by default, and 1 as much as in
    air, by the velocities `Emitter.setVelocity` and `Mixer.setListenerVelocity` set. A program that sets none hears none.
  - It moves along the bend at any frame rate, and on a device that plays in bursts, without a step a frame.
  - **`landing()`** on `BaseAudioContext` says where a change sent from now lands and how far past its even place, for a program
    that moves a parameter of its own each frame.
  - **Changed: an `AudioDevice` has one method more,** `nanosNow()`, the moment on its timestamps' clock. A program's own device
    answers `std::time`'s `monotonicNow()`. A `ManualDevice` is told it by `clockTo(nanos:)`.
  - **Changed: a `PagePort` takes one function more,** `newest`, a count read from the newest post waiting, which stays waiting.

- A placed sound at a side is never in one ear alone, and one near is as plainly on its side (decision 136, 2026-12-30). Over
  headphones a far ear left silent was felt as a pressure in it, and a sound 1 m off was hard to tell the side of.
  - **`sideSpread`** on `VoiceOptions`, `SoundOptions` and `SoundRecord`, with setters: how far a sound narrows toward the
    middle wherever it is, from 0 to 1. **Changed: 0.1 by default for a sound,** which leaves the far ear 22 dB under the near
    one at a side; 0 for a `VoiceNode`.
  - **Changed: a sound's `nearSpread` is 0.5 by default,** where it was 2.

- A far sound loses its highs as the air takes them, and a sound behind something is dulled by it (decision 135, 2026-12-30),
  one low-pass a voice. Both are off until asked for.
  - **`airAbsorption`** on `VoiceOptions`, `SoundOptions` and `SoundRecord`, with setters: 0 by default, and 1 as much as air at
    20 °C and 50 % humidity takes (ISO 9613-1), a cutoff of 7.8 kHz at 30 m and 4.0 at 100. `MixerOptions.unitsPerMetre`, 1
    by default, says how many of the program's units a metre is.
  - **`Emitter.setOcclusion(gain:, frequency:)`** says what stands between an emitter and the listener, a level and a low-pass's
    cutoff, which the program finds; both glide over `occlusionTime`, 0.1 s by default. A voice behind something is weighed
    by that level in a steal. A `VoiceNode` has the same: `occlusionGain`, `occlusionFrequency` and `occlusionTime`.
  - A voice node takes 192 B more of a context's memory for it.

- Sound cones, a sound heard by which way it faces (decision 135, 2026-12-30): Web Audio's `coneInnerAngle`,
  `coneOuterAngle` and `coneOuterGain`, 360, 360 and 0 by default, no cone.
  - `PannerNode` has them as Web Audio's, by its orientation, which until now changed nothing.
  - A `VoiceNode` has them, and its gain by them never steps: from 1 to 0 in 10 ms at the fastest.
  - `SoundOptions`, `SoundRecord` and `Sound`'s setters have them, and **`Emitter.setOrientation(x:, y:, z:)`** says which
    way an emitter faces, no way until it is set. A voice facing away is weighed as quieter in a steal.
  - `ParameterType` has three more, FMOD's: `ConeAngle`, `Orientation` and `ListenerOrientation`. A match over it that
    names every case names three more.

- A panner's and a voice's attributes take nothing of a context's parameter pool (decision 135, 2026-12-30): its distance
  settings and a voice's two spreads are in the node's own block.
  - A voice node takes four chunks of the pool, where it took eight, and a panner two, where it took five. So a default
    mixer takes 640 parameters, and `parameterCapacity` is 800 by default, where it was 1,440: 78,080 B less. A program
    that sets its own may ask for 8 fewer a voice node and 6 fewer a panner.
  - Each make draws that block from the context's memory, `OutOfMemory` with no room.

- A placed sound past its `maxDistance` is no quieter by any distance model (decision 134, 2026-12-30).
  - **Changed: "inverse" and "exponential" hold there,** for a `VoiceNode` and for a mixer's placed sounds, which are
    weighed so too. They ignored it, as Web Audio's do. At the default `maxDistance`, 10,000, nothing nearer changes.
    `PannerNode` is Web Audio's, unchanged.
  - `heldDistanceGain(model:, distance:, refDistance:, maxDistance:, rolloffFactor:)` answers a voice's gain at a
    distance, beside `distanceGain`, a panner's.
  - A curve by distance in a model's place is a gain curve by a `Distance` parameter with a `rolloffFactor` of 0.

- A sound's placing settings may be set as it plays (2026-12-30): `Sound.setDistanceModel`, `setRefDistance`,
  `setMaxDistance`, `setRolloffFactor`, `setNearSpread` and `setHeightSpread`, each `Range` where its make refuses the
  value. Every copy shares what was set, and its voices playing at a place are set to it by the mixer's next update.
  - `examples/bench` is a page to hear them by: sources dragged around the listener as they sound, with these settings
    and each source's level in each ear.

- A placed sound is heard in both ears near the listener and above or below it (AUD-60, decision 134, 2026-12-30). It was
  panned by its bearing alone, so a footstep 20 cm to the right and 1.6 m below played in the right ear only.
  - **Changed: every placed sound narrows by default,** toward the middle within two of its `refDistance`s, and by the
    square of its elevation's sine. Its level by distance is as it was. `SoundOptions` and `SoundRecord` say how far, by
    `nearSpread`, 2 then and 0.5 since (above), and `heightSpread`, 1; 0 for each is the pan as it was.
  - A `VoiceNode` has the two as well, 0 unless its options or `setNearSpread` and `setHeightSpread` say others.
    `PannerNode` is Web Audio's, unchanged.

- A bus's definition as data, as a sound's is (2026-12-28): `BusRecord`, its level, its smoothing time, its meter and the
  name of the bus it goes into, read and written by any std backend, and `Bus.fromRecord(mixer:, record:, assets:)`, which
  makes it. A program's `SoundAssets` resolves its parent's name.

- A sound decoded on one thread and played from another (2026-12-28): `decodeSamples(audioData:)` answers `AudioSamples`,
  owned outright and `Sendable`, and `AudioBuffer.fromSamples(samples:, memory:)` makes the buffer over them without a copy.
  `AudioSamples.make` takes a program's own samples the same way.
  - A buffer's shared block is 16 bytes larger, 8 on wasm32, for what it holds its samples by.

- A machine with no sound output is answered by name, `DeviceError::NoOutput` and a context's `AudioError::NoOutput`, where
  it was `NotSupported`, a wrong option's (AUD-56, 2026-12-28): so a program can go on without sound. Natively it is the
  make's or the open's, and on the web a page's that gives no context, or one whose destination takes no channel, as Firefox's does with no
  audio backend. A match over either enum that names every case names one more.

- A page that shares no memory, on which the program handed `WebAudioDevice` no worklet instance, is answered by name,
  `DeviceError::NoWorkletInstance` and a context's `AudioError::NoWorkletInstance`, where it was `NotSupported`, a wrong
  option's (AUD-58, 2026-12-29). A match over either enum that names every case names one more.
  - SPEC.md says how the worklet instance is built as a project of its own, for a program whose tool builds it.

## [0.1.0] — 2026-12-28

The first release: Web Audio's graph under Web Audio's names, offline and in real time, and on it a mixer of a game's
sounds, voices and buses, natively and on the web, each held to the same renders. README.md says how a program uses it.
What follows is how it was built, the newest first.

- Builds on kama 0.9.1232, kyoten's, and on kama's newest, 0.9.1377 (2026-12-28). It built on none from 0.9.1156 until
  now.
  - Changed: `Sound.make`'s `variations` is a `View<Variation>`, where it was a `ConstView<Variation>`, so a program
    hands it `list.viewMut()` in place of `list.view()`. The sound copies each buffer to share its samples, which can be
    written, and kama refuses such a copy out of a read-only view. The list itself is only read.
  - Changed: a node is connected to itself through a second handle on it, `copy node`, since kama now refuses one name
    as both a call's receiver and an argument it may write through.
  - A program's `assets`, and a dependency's `preloadFiles`, no longer reach a worklet's instance: kama leaves them out,
    so a program that plays on the page route names its files as it likes, where it had to keep them out by hand.
  - A sound's variations and the graph's buffers are each held in a type of the package's own that cannot be copied, for
    kama 0.9.1232 (KAMA_GAPS.md KAUD-22).

- `examples/sfx`'s scene uses the mix (AUD-30's second part, step 6f, decision 133, 2026-12-28): the shots' bus keys a
  compressor that lowers the steps, a send squeezes some of the shots under them, a snapshot is on for the fight, the
  shots' meter dulls the steps through a game parameter, and the step's sound follows the surface and the walker's
  speed.
  - `sfx offline` renders the scene without each and holds what it does; its golden is recorded again, and a live run
    keeps the level each cue read of the meter, so its replay is still the run to the bit.
  - Its costs: 16,000 B more of web code after brotli on its page build and 17,327 isolated, 11,774 B more of its
    mixer's memory natively and 9,718 on wasm32; and 2.45 times the instructions a second of its audio, most of them the
    two compressors' (counted in a Linux container). The loop's are unchanged.

- Fixed: a mixer with a parameter set by `Mixer.setParamCurve` was never freed, nor was its context, however both were
  dropped, so a program that made such a mixer again and again ran out of memory (2026-12-28). Held by two `mixer drop`
  cases, over all that a mixer can be wired with.

- A voice's speed as a game parameter (AUD-30's second part, step 6e's second part, decision 133, 2026-12-28):
  `Emitter.setVelocity(x:, y:, z:)`, `Mixer.setListenerVelocity(x:, y:, z:)`, what each was set to, and
  `ParameterType`'s `Speed` and `SpeedAbsolute`, new.
  - `Speed` is how fast a voice and the listener pass one another, and `SpeedAbsolute` how fast the voice goes itself,
    worked out by the mixer for each voice and read by a sound's curves as its distance is.
  - A velocity is what the program sets, 0 until set and held until set again; it moves nothing, and moving nothing else
    sets it. A voice played at a position stands still, and one played nowhere goes with the listener.
  - Changed: `ParameterType` has two cases more, so a `match` of a program's over it needs both.
  - Held by five `speed-params` cases, forty voices at random to the bit as by hand among them, a scene and the golden
    `speed-params`.
  - Its costs: 12 B an emitter and 12 a mixer; after brotli 198 B of web code on sfx's page build and 81 isolated,
    which uses none yet, and none of the loop's.

- A curve's bent stretches (AUD-30's second part, step 6d's fifth part, decision 133, 2026-12-28): `CurvePoint.bend`,
  `CurvePoint.bent(at:, to:, bend:)`, `CurvePointRecord`'s `bend` and `CurveRecord.bendAt(index:, bend:)`, new.
  - The stretch of a curve after a point bends by its `bend`, from -1 to 1, 0 a straight line: halfway along it the
    curve has come (1 + `bend`) / 2 of its way. So one stretch is a falloff, a swell, or at -1 a value held to the next
    point.
  - Every curve and record written before reads the same. A `CurvePointRecord` writes its `bend` last.
  - Held by six `bent-curves` cases, forty voices at random to the bit as by hand among them, and the golden
    `bent-curves`.
  - Its costs: 4 B a point of a curve; after brotli 190 B more of web code on sfx's isolated build and 89 fewer on its
    page, which uses none yet, and none of the loop's.

- A voice's distance, direction and elevation as game parameters (AUD-30's second part, step 6e's first part, decision
  133, 2026-12-28): `GameParameterOptions.type` and `GameParameterRecord.type`, a `ParameterType`, and
  `GameParameter.type()`, new.
  - One of type `Distance`, `Direction` or `Elevation` is worked out by the mixer for each voice, from where it and the
    listener are, and a sound's curves read it as any other: a roar that deepens with distance, or a jet quieter from
    behind. A sound that is not placed reads it too, so music fades as the player walks away and is never panned.
  - `Mixer.parameterValue(voice:, parameter:)` answers a voice's. A program sets none, gives it no range, and puts it on
    no bus, send or effect.
  - Held by thirteen `builtin-params` cases, forty voices at random to the bit as wired by hand among them, and the
    golden `builtin-params`.
  - Its costs: 8 B an emitter and 16 a sound; after brotli 960 B of web code on sfx's page build and 938 isolated,
    though it uses none yet, and the loop's 96 and 180.

- Fixed: a source straight above or below a tilted listener was panned to whichever side rounding left it, up to nearly
  hard left or right, and is now in the middle, as one above a level listener was (2026-12-27).

- Game parameters of whole numbers, their labels, and a parameter and a sound's curves as data (AUD-30's second part,
  step 6d's last part, decision 133, 2026-12-27): `GameParameterOptions.discrete`, `GameParameterRecord`, `CurveRecord`,
  `CurvePointRecord`, `GameParameter.fromRecord`, `GameParameter.valueNamed` and `GameParameter.discrete`, new.
  - A discrete parameter is the whole number nearest to what it is set to, and steps through them at its seek speed.
  - `GameParameterRecord` is a parameter as data, any std backend's. With `labels` it is discrete, from 0 to the last of
    them, and a sound's record names a surface `mud` rather than 1; `valueNamed(label:)` answers a label's number.
  - `SoundRecord` holds a sound's curves, `gainCurves` and `pitchCurves`, each by its parameter's name, its points at a
    number or at a label. `Sound.fromRecord` sets them.
  - Changed: `SoundAssets`, which a program implements for `Sound.fromRecord`, asks for one more function,
    `parameterNamed(name:)`; one with no parameters answers `Optional::None`. A `SoundRecord` writes the two lists of
    curves last, after `variations`.
  - Held by nine `param-data` cases, forty scenes at random to the bit as put at each whole number by hand among them.
  - Its costs: no memory unless used; and after brotli 3,068 B of web code on sfx's page build and 3,546 isolated, which
    reads its sounds from records, the loop's none.

- An effect's parameter by a game parameter (AUD-30's second part, step 6d's third part, decision 133, 2026-12-27):
  `Mixer.setParamCurve(param:, parameter:, points:)`, new.
  - It sets any `AudioParam` of the mixer's context, a filter's cutoff or a compressor's threshold, in its own unit: a
    lowpass that closes as a storm nears. Several curves add, within the parameter's range.
  - The next update sets it there, and it glides after, over 10 ms or over its own smoothing time where that is longer.
  - The mixer keeps no handle of the effect, so one removed and dropped is let go with its curves.
  - Held by eight `param-curves` cases, forty scenes at random to the bit as sent by hand among them, and the golden
    `param-curves`.
  - Its costs: 8 bytes of a context's memory and 72 of a mixer's, 40 on wasm32; and after brotli 693 B of web code on
    sfx's page build and 542 isolated, the loop's 8 more isolated and 64 fewer on its page.

- A sound's level and pitch by a game parameter, and a parameter's value of an emitter's or a voice's own (AUD-30's
  second part, step 6d's second part, decision 133, 2026-12-27): `Sound.setGainCurve` and `Sound.setPitchCurve`;
  `Emitter.setParameter`, `clearParameter` and `parameterValue`; and the same three of `Mixer`, for a voice, new.
  - Every voice of a sound follows its curves from its first frame, its level in dB and its pitch in cents: an engine's
    pitch by its speed. A voice reads its own value of the parameter, else its emitter's, else the mixer's, so each car
    has its own speed.
  - Its level and pitch glide over 10 ms, its loudness and a virtual voice's place are worked with them, and `gain()`
    stays as made.
  - Fixed: a voice given the node of one that ended inside its fade in, back from virtual, went on with that fade: it
    began at the level the last had reached and rose to its own. It is at its own from its first frame.
  - Held by twenty-three `voice-params` cases, forty voices at random to the bit as wired by hand among them, and the
    golden `voice-params`.
  - Its costs: about 41 bytes of the mixer's memory for each voice it may keep, 21,056 of sfx's at 512 and 21,440 on
    wasm32; and 1,965 B of web code after brotli on sfx's page build and 2,290 isolated, the loop's none.

- Game parameters, and a bus's and a send's level by one (AUD-30's second part, step 6d's first part, decision 133,
  2026-12-27): `GameParameter`, `GameParameterOptions`, `CurvePoint`, `Bus.setGainCurve` and `Send.setLevelCurve`, new.
  - A `GameParameter` is a value a game sets, an engine's speed or a player's health, within the range its options say.
    `setValue(value:)` has it move there at its `riseSpeed` and `fallSpeed`, in units a second, 0 for at once;
    `jumpTo(value:)` passes them; `value()` answers what was set and `reached()` where the last update found it.
  - `Bus.setGainCurve(parameter:, points:)` and `Send.setLevelCurve(parameter:, points:)` change a level by a curve of
    it in dB, through `CurvePoint.of(at:, to:)`s in straight lines, a key's too; no points take it out. The level the
    program set stays its own, and several curves and a snapshot's changes add.
  - A change glides over 10 ms, and a voice is weighed by it in the update that reads it.
  - Changed: a snapshot's change on a bus or a send made since the last update is heard from its first frame, where it
    glided there.
  - Held by twenty-one `game-params` cases, most of them each frame of a scene against its curves worked apart in
    float64, and the golden `game-params`.
  - Its costs: a mixer 216 bytes more with three buses, 136 on wasm32, and a parameter's and a curve's own blocks as
    they are made, none drawn in an update. sfx, which makes none yet, is 2,369 bytes more of web code on the page build
    after brotli and 2,353 isolated, since a mixer's update moves whatever parameters it has; the loop nothing.

- Snapshots, and a duck on an event (AUD-30's second part, step 6c, decision 133, 2026-12-27): `Snapshot` and
  `SnapshotOptions`, new.
  - A `Snapshot` is a set of level changes on buses and sends, in dB, faded in and out together: the music down while
    someone speaks, everything but the menu down in a pause. `setBus(bus:, decibels:)` and `setSend(send:, decibels:)`
    say what it changes, a key's too; `SnapshotOptions` its `fadeIn`, `fadeOut` and `hold`.
  - `start()` turns it on until `stop()` has been called as often, and `stopAll()` ends every start; `setTrigger(bus:)`
    has a bus turn it on while a voice sounds on it or on a bus under it, and `clearTrigger()` takes that away.
    `starts()`, `isOn()` and `intensity()` answer how it stands.
  - Each change is a gain after the level the program set, which stays its own; changes of one level by several add in
    dB; and a fade is a straight line in dB that the audio side runs whole, whatever the program's frame does.
  - A voice is weighed by its buses' and sends' changes as far as they have faded, so music faded below −57 dB gives its
    voice nodes back.
  - Held by thirty-two `snapshot` cases, most of them each frame of a scene against its lines worked apart in float64,
    and the golden `snapshots`; and three more `landing` cases.
  - Its costs: a mixer 168 bytes more with three buses, 96 on wasm32, and a snapshot's own state as it is made and names
    its levels, none drawn in an update. sfx, which makes none yet, is 5,036 bytes more of web code on the page build
    after brotli and 5,341 isolated, since a mixer's update turns whatever snapshots it has, and the loop 468 and 394, a
    gain's second parameter and a ramp after the last. A gain no snapshot changes costs its render one test a
    quantum.

- A buffer, a gain and the panners rendered faster, to the same bits (AUD-55, 2026-12-27). Each read its block through
  the engine's table at every sample, which the C compiler could not vectorize; each reads plain pointers now, and a
  buffer's frames are read in runs, up to its next end or wrap. A second of audio takes 85 % fewer instructions on the
  loop's render and 33 % on sfx's (aarch64, counted in a container). No golden moved, and four hundred playbacks at
  random are held to their frames worked one at a time. It costs 1.1 to 1.3 KB of the engine's web code after brotli, and
  the page build carries the engine twice.

- Fixed: a source read a sample before its buffer's first (2026-12-27). One going backwards from its buffer's start,
  started between two frames while a pause held it, stands a part of a frame before its buffer; turned forwards before
  its resume, its next frame was worked from the memory before the buffer. It is silent there now, as Web Audio's
  playback is outside its buffer.

- A bus's compressor keyed by another bus (AUD-30's second part, step 6b's second half, decision 133, 2026-12-27):
  `Bus.addKey`, new.
  - `Bus.addKey(effect:, on:, options:)` sends a bus's mix into the key of `effect`, a compressor made with
    `DynamicsCompressorOptions.key` among the effects of the bus `on`, so a voice's bus lowers the music's. It answers a
    `Send`, at its own level, after the bus's level by default or before it with `SendOptions.preFader`, and is one of
    its bus's sends: counted by `sendCount`, taken out by `removeSend`. Several buses may key one compressor.
  - An `effect` that is not one of `on`'s is `InvalidAccess`, one of one input `IndexSize`, and a key that would close a
    loop `InvalidAccess`, as is a send that would close one through a key.
  - Changed: `removeEffect` of a compressor a key feeds is `InvalidState` until its last key is removed or the bus that
    sent it dropped.
  - Changed: a voice is weighed at no less than what its bus's keys lower (decision 103, as amended on 2026-12-27), so a
    voice on a bus at 0 keying the music before its level is made real and lowers it. A key adds nothing to what is
    heard.
  - Held by eleven `bus key` cases, each render held to the bit to the same nodes wired by hand, each refusal in order.
  - Its costs: a key's are a send's, a row and two connections. Each effect's place in a bus's chain is 8 bytes more, 24
    of sfx's mixer. sfx, which keys nothing yet, is 678 bytes more of web code on the page build after brotli and 918
    isolated, and the loop 166 and 216, the errors' messages alone.

- A node's input past its first, and a compressor's key (AUD-30's second part, step 6b's first half, decision 133,
  2026-12-27): `AudioNode.connectAt` and `disconnectAt`, new; `DynamicsCompressorOptions.key`, new.
  - `connectAt(destination:, output:, input:)` and `disconnectAt(destination:, output:, input:)` are Web Audio's
    `connect` and `disconnect` with an output and an input named, on every node. A connection is from one output to one
    input, so two nodes may hold one for each of the second's inputs; `connect(destination:)` is still output 0 to
    input 0, and `disconnectFrom(destination:)` cuts every one between the two. An output or an input out of bounds is
    `IndexSize`, and a refusal changes nothing.
  - `DynamicsCompressorOptions.key` gives a compressor a second input, its key, input 1, and has its detector hear that
    alone, its gain applied to its input in the same quantum: a sidechain, a bed lowered by a voice. False by default,
    when the node is Web Audio's, one input and the same state. With nothing into its key it lowers nothing, from its
    first sound; it runs while its key sounds, its input silent or not, and rests once neither does.
  - Changed: the render's mix of what feeds an input works through plain pointers, one mix for a node's input and for a
    key, so clang vectorizes it: about 23 % fewer instructions a second of audio in the loop's scene and in sfx's,
    natively, every golden unchanged.
  - Changed: a context's `connectionCapacity` is at most 2,147,483,647, more being `OutOfMemory`, since a connection
    names the one after it in 32 bits and its input in the 32 beside them.
  - Held by twenty-one `key` cases, each render held to the bit to the C reference, WebKit's kernel hearing the key in
    its input's place, and to the `compressor-key` golden; one more of the compressor's, its look-ahead shorter than a
    quantum at 8 kHz and 3 kHz; one of the connections'; and one by message. Half the compressors of the rest oracle's
    random graphs have a key.
  - Its costs: a keyed compressor's state is 1,032 bytes more in stereo, 3,528 at 48 kHz against 2,496, its key's
    quantum; one with none, and a connection, 16 bytes, are as they were. The
    engine's web code is about 1.2 to 1.5 KB more after brotli, the mix's two vectorized functions, shipped twice on the
    page route: the loop's page build 2,579 B and its isolated one 1,178 B, sfx's 2,831 and 1,382 B.

- A bus's sends, and the lower tier's taps (AUD-30's second part, step 6a, decision 133, 2026-12-26):
  `audio::sound::Send` and `SendOptions`, new; `Bus.addSend`, `insertSend`, `removeSend` and `sendCount`, new;
  `EffectChain.addTap`, `insertTap`, `removeTap` and `tapCount`, new.
  - `Bus.addSend(to:, options:)` sends a copy of the bus's mix into another bus of its mixer, its return, through a
    `GainNode` at the send's level: after the bus's level by default, post-fader, so a reverb follows its bus down;
    after every effect and before the level with `SendOptions.preFader`, whatever effects come after; or after one of
    its effects by `insertSend(to:, after:, options:)`, moved to the place before it once that effect is removed.
    `removeSend(send:)` cuts it. A send's level is a linear gain, 1 by default, gliding over its smoothing time, 10 ms
    by default, as a bus's level does; `Send` answers its level, its smoothing time and its return.
  - A send is a counted resource its bus holds, and it holds its return. A send into a bus whose mix reaches the
    sender, through its parents and their sends, is `InvalidAccess`, so no send closes a loop the render would mute;
    so is a return of another mixer, and an `after` that is not one of the bus's effects.
  - A tap feeds a node from a place along a chain without putting it in the chain's path: `addTap(node:)` from the
    chain's end whatever effects come and go, `insertTap(node:, after:)` from its `from` or an effect, and from the
    place before that effect once it is removed. An effect's add or removal moves the taps it feeds in the same call,
    their commands and connections counted in its room first. A chain holds back one command a tap for its drop's cut.
  - Changed: a voice is weighed through its bus's sends when a mixer steals or makes voices real (decision 103, as
    amended on 2026-12-26 at the owner's word): a bus's weight is the sum of every path from it to the destination,
    its dry path plus each send's level times its return's weight, and times the bus's level for a send after it, so a
    voice on a bus at 0 heard only through a send is made real and heard. Each bus's weight is worked once for each
    change of its mixer's mix and read from there until the next; with no sends it is the dry path's figure, bit for
    bit.
  - Held by twenty-two `sends` cases, each render held to the bit to the same nodes wired by hand, and every refusal's
    boundary: nine of the taps, ten of the sends and three of the weighing.
  - Its costs: a send is a row and two connections of the mixer's context and one block of its memory, and one in its
    bus's chain holds one command of the backlog back; a bus's state is 136 bytes more natively and 80 on wasm32, its
    sends' list, the stamp of the walk that refuses a loop, its weight's cache and its chain's taps, and a mixer's 8 on
    each, the count of its mix's changes: sfx's mixer 416 and 248 more, its three buses' and its own; sfx makes no send
    until step 6f.

- A level meter, and a bus's (AUD-30's second part, step 5e, decision 132, 2026-12-25): `audio::MeterNode` and
  `MeterOptions`, new; `BusOptions.meter`, `Bus.meter()` and `MixerOptions.master`, new.
  - `MeterNode.make(context:, options:)` passes its input through unchanged and meters every channel of it, up to the
    most a node carries, its ballistics run on the audio side a quantum at a time: the peak rises at once, or by
    10 dB each `attack` seconds, holds for `hold` seconds, then falls 10 dB each `release` seconds, 0.85 by default,
    IEC 60268-18's 20 dB in 1.7 s; the RMS is the square root of an exponential average of each quantum's mean square,
    99 % of a steady level in `rmsTime` seconds, 0.3 by default, the VU meter's. A release or an RMS time of 0 reads
    the raw quantum, and a level under 2^-24 reads 0, so a meter left in silence rests.
  - `peak(channel:)`, `rms(channel:)`, `loudestPeak()`, `loudestRms()` and `channels()` are linear, read from the
    snapshot the last update took. Its four times are attributes, `Range` below 0 or not finite.
  - Its state, 120 bytes in stereo, drawn from the context's memory at its make; its parameters past its row's two
    from the pool, five chunks in stereo.
  - `BusOptions.meter` puts one after a bus's level, before its parent, and `Bus.meter()` hands it out.
    `MixerOptions.master` is the master's `BusOptions`: its level from its first frame, its smoothing time and its
    meter, the mixer's `NotSupported` when out of range.
  - Fixed: a parameter the render sets (the compressor's `reduction` and its automatic `makeupGain`, and now a meter's
    readings) is set where it differs from the value it holds, which the quantum's end reports, not from the last
    snapshot. A make puts a parameter back at its kind's value, while its snapshot still holds what the row or the pool
    chunk last reported for another node, or, where no quantum has yet ended a parameter there, whatever the context's
    memory held, which its store leaves unwritten; so a node whose first reading matched that read its kind's value
    instead, until the reading moved. A meter's `channels()` were the first to show it.
  - Held by twenty-one `meter` cases, each run held bit for bit at every quantum to a reference of the decision's
    formulas in float64 and to the standards' own figures, and the `meter` golden; five `bus meter` cases, the bus's
    and the master's meter read as one wired by hand; two on the page route; and meters in the rest oracle's random
    graphs.
  - Its costs:
    - a context is 8 bytes more natively and on wasm32, the count of the meters whose ballistics ran, which the tests
      read;
    - a bus's state is 64 bytes more natively and 40 on wasm32, the place of the meter its options may ask for: sfx's
      mixer 192 and 120 more, its three buses';
    - the engine's render carries the meter whatever a program makes: the loop's web code is 2,441 bytes more after
      brotli on its page build, 2,393 without WAV and 1,495 isolated, about 1.1 to 1.5 KB in each copy of the engine;
      sfx's 3,364 and 1,955, the program side's meter that a bus's options may ask for among it.

- Web Audio's `DynamicsCompressorNode` (AUD-30's second part, step 5d, decisions 130 and 131, 2026-12-25):
  `DynamicsCompressorNode`, `DynamicsCompressorOptions` and `MakeupGainOptions`, new.
  - `DynamicsCompressorNode.make(context:, options:)`, Web Audio's defaults, `Range` for an option not finite;
    `threshold()`, `knee()`, `ratio()`, `attack()` and `release()` k-rate `AudioParam`s at the spec's ranges;
    `makeupGain()` the editor's draft's, k-rate in dB, `MakeupGainOptions::Automatic` by default, where it reads the
    makeup gain the curve gives and refuses every change, or `Value(decibels:)`; and `reduction()`, Chromium's meter,
    read as a parameter's value is.
  - WebKit's kernel as Chromium's `dynamics_compressor.cc` has it, in float, on musl's libm under `reproducible-float`,
    so it is one kernel on every leg: its exponential knee, its detector, its envelope's attack and release zones, its
    6 ms look-ahead. Held to Chrome 157's own samples, bit for bit, for its first 100 ms of noise.
  - Every channel of its input up to the most a node carries, past Web Audio's two, one gain for all set by the loudest,
    as many channels out.
  - Its state, 2,496 bytes in stereo at 48 kHz, drawn from the context's memory at its make, as a filter's is; its tail
    rendered until a quantum of silence leaves its whole state as it found it, then passed until it is fed or a
    parameter changes; one never fed passed from its make.
  - A parameter its node sets refuses every change as `InvalidState`: each of the thirteen calls that set, schedule,
    cancel or smooth it, the copies of the handle too.
  - The package's first `THIRD-PARTY-NOTICES.md`: WebKit's BSD notice, which every program built on the package carries,
    and miniaudio's licence, which asks for none.
  - Held by twenty `compressor` cases, each render held to a C port of Chromium's kernel compiled beside the tests,
    bit for bit, sample and meter, and the `compressor` golden; two on the page route; and compressors in the rest
    oracle's random graphs.
  - Its costs:
    - a context is 8 bytes more natively and on wasm32, the count of the compressors whose kernel ran, which the tests
      read;
    - the engine's render carries the compressor whatever a program makes: the loop's web code is 8,059 bytes more
      after brotli on its page build, 8,178 without WAV and 3,799 isolated, of which the render is 7,739 on the page
      build, about 3.8 KB in each of its two copies of the engine, and 3,816 isolated, measured by taking it out;
      sfx's is 8,524 and 4,127 more;
    - the loop's render is one instruction a quantum more, the count's reset at each quantum's start.
  - `examples/sfx`'s master carries a compressor at Web Audio's defaults, so its whole mix is heard through it, and its
    golden is recorded again for that (decision 131, the owner's choice). Its mixer draws 2,600 bytes more natively and
    2,552 on wasm32, the compressor's state among them; its web code is 503 bytes more on its page build and 775
    isolated; and two passes of its scene take 71 % more instructions, counted in a Linux container, WebKit's kernel's
    five libm calls a frame, no more than the C reference takes.

- A gain held at exactly 1 through a quantum leaves its block as it is, the same bits its multiply would write (step
  5c's cost): every bus's input, and a level or a voice at 1. It took back 26.5 million of the 178.8 million
  instructions two passes of sfx's scene took once every bus had its input, counted in a Linux container, so the
  input now costs 0.7 % of a pass where it cost 18 %. Held by a `param` case of gains held at 0, either side of 1 and
  at 1, to the bit.

- A bus's effects, on the lower tier's effect chain (AUD-30's second part, step 5c, decision 129, 2026-12-24 and 25):
  `audio::EffectChain`, new, and `Bus.addEffect(node:)`, `insertEffect(node:, at:)`, `removeEffect(node:)` and
  `effectCount()`, new.
  - `EffectChain.make(from:, to:)` connects `from` to `to` and holds both; `add(node:)`, `insert(node:, at:)`,
    `remove(node:)` and `count()` put a node of the same context into the path or take it out, rewiring only its two
    neighbours, so each effect keeps its state. It holds each of its nodes, and a node is in one chain at most. Its drop
    cuts its whole path at once, with room in the backlog it held back for that cut, one command a connection. Each
    effect's place is one block of the context's memory.
  - Refused, changing nothing: the destination, a node of another context and one of the chain's own ends,
    `InvalidAccess`; a source or an index below 0, `IndexSize`; a node a chain holds, `InvalidState`; a removal of a node
    it does not hold, `InvalidAccess`; and the backlog's room, the connections' and the context's memory, as
    `TooManyCommands`, `TooManyConnections` and `OutOfMemory`.
  - Every bus, the master too, is now its input, a `GainNode` at 1, into its level, its effects between them: two node
    rows and two connections, where it took one of each. A mixer at the defaults takes 82 rows and 82 connections. A
    mixer's make sends 725 commands, and its master's chain holds one back. Voices play into a bus's input.
  - The backlog's room a context reports, and the room `TooManyCommands` counts, is what its effect chains do not hold.
  - A voice stopped, stolen or gone virtual leaves its bus held by the voice node it played on until an update reads
    that node's end, so a fade through a bus the program dropped is heard out. Until then the bus keeps its place and
    its effects: a bus made at a full `busCapacity` in that fade is `TooManyBuses`, and an effect it held is
    `InvalidState` to another chain.
  - A `Bus` is one counted handle to its state, which holds its two nodes: 8 bytes natively, 4 on wasm32.
  - `examples/sfx`'s steps' bus carries a lowpass at 3 kHz and a stereo panner at -0.25, and its golden is recorded
    again for that.
  - Its costs:
    - a context is 8 bytes more natively and the same on wasm32;
    - sfx's mixer and scene draw 23,264 bytes less natively and 13,872 less on wasm32, since each voice's copy of its
      bus is now one pointer;
    - the loop's web code is 98 bytes more after brotli on its page build, 200 without WAV and 345 isolated, most of
      it the context's send checking the room the chains hold back;
    - sfx's web code is 3,361 bytes more on its page build, 1,706 of them every bus's chain and 1,655 its two
      effects, and 3,462 more isolated.
  - Held by fifteen `effects` cases, each render held to the bit against the lower tier wired by hand or the same mix
    with the program's handles kept, and a `pool` case of a start the graph refuses, its voice node holding no bus.

- Web Audio's `BiquadFilterNode`, and a node's state and tail (AUD-30's second part, step 5b, decision 128,
  2026-12-24): `BiquadFilterNode`, `BiquadFilterOptions` and `BiquadFilterType`, new.
  - `BiquadFilterNode.make(context:, options:)`, Web Audio's defaults, `Range` for an option not finite;
    `frequency()`, `detune()`, `Q()` and `gain()` a-rate `AudioParam`s at the spec's ranges, `type()` and
    `setType(type:)` its attribute, and `getFrequencyResponse(frequencyHz:, magResponse:, phaseResponse:)`,
    `InvalidAccess` for views of unequal lengths.
  - The eight types by the spec's coefficients in float64, with both browsers' limits at 0, at Nyquist and at a Q of
    0, computed once a quantum when no parameter moves and at every frame otherwise, only on a change; direct form I in
    float64, each output rounded once; as many channels out as in.
  - A node's state is drawn from the context's memory at its make, 144 bytes for a filter in stereo, `OutOfMemory` with
    no room, and given back at the update that reads the node freed; on the page route the far side draws its own
    where the make lands, a make it has no room for refused and counted there and its release answered, so its row
    comes back. A node with no state draws nothing.
  - Its tail renders while its state is not silent, denormals flushed at each quantum's end, and the lifetime walk keeps
    a released filter until its tail ends; a filter muted in a cycle ends its tail there.
  - A context costs 64 bytes more a node row natively, 48 on wasm32, and 64 (40) besides: 2,930,604 bytes at the
    defaults, 2,860,104 on wasm32, and one more part, forty-eight offline and forty-five or forty-nine real-time.
  - The engine's render carries the filter whatever a program makes, as it does the stereo panner: the loop's web code
    is 5,895 bytes more after brotli on its page build, 5,926 without WAV and 2,879 isolated, of which the filter's
    render is 1,736 and the program side's draw of a node's state 81, each measured by taking it out; sfx's 6,152 and
    3,252.
  - Held by eighteen cases and the `biquad` golden, each against a float64 reference of the spec's formulas, the
    page route's two, and the random graphs of the rest oracle and the lifetime walk.

- A make's options not finite are refused (2026-12-24), as Web Audio's IDL refuses a `float` with a `TypeError`:
  `ConstantSourceNode.make`'s `offset`, `AudioBufferSourceNode.make`'s `playbackRate` and `detune`, and
  `VoiceNode.make`'s source's two, its `gain` and its `spatialBlend` are each `Range` when not finite, before anything
  is taken, as the panner's and the stereo panner's options already were; until now they were taken.
  `examples/sfx`'s web code is 41 bytes less after brotli on its page build and 45 isolated; the loop's is
  unchanged to the byte.

- Web Audio's `StereoPannerNode` (AUD-30's second part, step 5a, decision 128, 2026-12-24): `StereoPannerNode` and
  `StereoPannerOptions`, new, the first of the lower tier's effects.
  - `StereoPannerNode.make(context:, options:)`, its `pan` 0 by default, `Range` for one not finite. `pan()` is an
    a-rate `AudioParam` of range [−1, 1], which the render clamps the value it uses to, at every frame.
  - Its input takes at most two channels, a wider one down-mixed to stereo first; its output is stereo, by the spec's
    equal-power law worked in float64 and rounded once, the panner's law written once for both. It holds no state and
    has no tail.
  - Held by ten cases and the `stereo-panner` golden, each against a float64 reference of the spec's formulas.
  - The engine's render carries it whatever a program makes. `examples/loop`'s web code is 160,869 bytes after brotli on
    its page build, 159,248 without the WAV decoder and 109,554 isolated, 1,235, 1,023 and 570 more; `examples/sfx`'s is
    196,712 on its page build and 145,341 isolated, 1,273 and 351 more. Of the loop's isolated 570, the render is 313,
    the pan law written once 87, and the new kind's arms the rest. What the WAV decoder adds measures 1.6 KB, 212 bytes
    more with the decoder unchanged, since the page build's wasm grew 591 bytes with it and 355 without.

- A sound's definition as data (AUD-30's second part, step 4b, decision 127, 2026-12-23): `audio::sound::SoundRecord`,
  new, a sound's options, the name of its bus and its variations, each a `VariationRecord`, new, of a buffer's name
  and its weight, read and written by any std backend through `@generate`. The package names no format and reads no
  file.
  - Every field is optional on the wire, under `SoundOptions`' names and defaults, but a variation's name; the enums
    cross by their names, `StealRule`, `PickRule`, `VirtualReturn` and `DistanceModelType` each marked to, and
    `voiceLimit` as an `int64`. A layer of data merges into a record through std's `merge…` reads.
  - `SoundRecord.make()`, `SoundRecord.of(options:, bus:)` and `addVariation(name:, weight:)` make one in code, and
    `options()`, `bus()`, `variations()`, `variationName(index:)` and `variationWeight(index:)` read it, `options()`
    `Range` for a voice limit `isize` cannot hold.
  - `Sound.fromRecord(mixer:, record:, assets:)`, new, makes the sound a record defines, as `Sound.make` makes one of
    the same options and buffers on the same bus, each name resolved through `SoundAssets`, a new contract the program
    implements, `bufferNamed(name:)` and `busNamed(name:)`. A name it does not resolve is `AudioError::NotFound`, new,
    and a bus of another mixer `InvalidAccess`; every refusal changes nothing.
  - `examples/sfx`'s three sounds are defined in its `assets/sounds.json`, read strictly with the WAVs and made by
    `Sound.fromRecord`, and its golden is unchanged. Its player build ships the file with the WAVs. Its web code is
    195,439 bytes after brotli on its page build and 144,990 on its isolated build, 11,836 and 11,929 more, std's JSON
    reader of its records and `fromRecord`; `examples/loop`'s is 126 bytes less on its page build, 90 more without the
    WAV decoder and 46 more isolated, the new error's message, so what the WAV decoder adds is 1.4 KB.

- A sound's cooldown (AUD-30's second part, step 4a, decision 127, 2026-12-23): `SoundOptions.cooldown`, new, the
  least seconds from a sound's last play taken to its next, 0 by default for none, which `Sound.cooldown()` answers.
  FMOD Studio's event Cooldown is the same rule.
  - A play inside it is `AudioError::TooSoon`, new, by `play`, `playAt` and `playAtPosition` alike. It is checked once
    the sound is known to be the mixer's and before anything is picked or drawn, so it steals no voice and moves no
    pick, round or random draw.
  - It is measured on the mixer's clock, the frame each play is stamped at, from the last play taken, so of the plays
    one frame makes the first is taken and the rest refused. Every copy of a sound shares it, and a play refused for
    any reason does not move it.
  - A cooldown below 0 or not finite is `Range` at the sound's make.
  - A sound's state is 24 bytes more of the mixer's memory. `examples/sfx`'s bed is played twice with the first step,
    its cooldown of 1 s refusing the second, and its golden is unchanged; its web code is 183,603 bytes after brotli on
    its page build and 133,061 on its isolated build, 564 and 47 more. `examples/loop`'s is 178 bytes more on its page
    build, 157 on its build without the WAV decoder and 26 on its isolated build, the new error's message. A play is
    one comparison more: sfx's render 121 instructions a second of audio more on CI's Linux, 0.00036 %.

- `examples/sfx`'s scene plays a bed that goes virtual and comes back (AUD-30's second part, step 3b, decisions 116
  and 126, 2026-12-23). The bed is its seventh sound, `bed.wav`, a loop of 0.5 s. It is played with the first step at
  an emitter 4 m behind the listener and moved 2 km off with the first shot, where it is heard 66 dB down and goes
  virtual. It is moved back with the step that restores the steps' bus, and comes back where its clock says, through
  its loop.
  - Every render, replay and live run reads the bed after each update and holds it at the end: the update it went
    virtual at and the one it came back at, and its clock while virtual, to the frame. A frame a second late can make
    two of its cues before one update, and the rule follows: played where it was already sent off, it is virtual from
    its first frame; brought back before it was due to go, it is never virtual; and stopped by the update that brings it
    back, it never comes back.
  - Its golden is new. Its web code is 183,039 bytes after brotli on its page build and 133,014 on its isolated build,
    the bed 1,671 and 1,847 of them. The bed's buffer draws 96,200 bytes natively, and its sound and emitter 592.

- Each sound chooses where its voices come back once virtual (AUD-30's second part, step 3b, decision 126,
  2026-12-22): `SoundOptions.virtualReturn`, a `VirtualReturn`, new, which `Sound.virtualReturn()` answers.
  - `Elapsed`, the default, where the voice would be had it played on, as the virtual voices came back.
  - `FromStart`, from its buffer's start, as a play starts, with no fade in; its clock still counts while it is
    virtual, so a one-shot whose end passes ends.
  - `Resume`, from where it went virtual, held where its fade out left its playhead, so nothing is heard twice, and
    faded in; a one-shot of it does not end while it is virtual.
  - `Kill`, never kept virtual: a real voice the ranking does not choose is ended as a steal ends it, and a play past
    the real voices is freed unheard at the update that weighs it.
  - A paused voice keeps its place whatever its rule, its rule applying from its resume.
  - sfx's web code is 358 bytes larger after brotli on its page build, 181,468, and 520 on its isolated build,
    131,367; a default mixer's own state is 16 bytes more, its two sounds' options 8 each. Each virtual voice reads
    its rule at each update, 26 instructions: with 512 voices, 448 of them virtual, an update executes 0.66 % more.

- A mixer keeps more voices than it renders: virtual voices (AUD-30's second part, step 3b, decisions 116 and 126,
  2026-12-22). Past its real voices, and below −60 dB, a voice goes virtual: it keeps its slot, its row and a clock,
  renders nothing, and comes back where it would be had it played on.
  - `MixerOptions.virtualCapacity`, new, 512 by default and at least `voiceCapacity`: the voices kept, real and
    virtual. `voiceCapacity` is the voices rendered. A play past `voiceCapacity` now goes virtual where it stole, and
    one past `virtualCapacity` steals as before; a mixer with `virtualCapacity = voiceCapacity` steals at the count.
  - Each update weighs every voice once, as a steal weighs it, a real voice 3 dB louder than it is heard, and renders
    the `voiceCapacity` most important weighed at −57 dB or more. A voice going virtual fades out over its sound's
    fade; one coming back starts where its clock says, through its loop, its rate and its detune, and fades in over
    the same. A one-shot whose end passes while it is virtual ends. A voice whose start no update has read yet stays
    real until one has, so its clock always counts from where its start landed, which in a live run is after the
    frame it was started at.
  - A paused voice goes virtual once its pause is heard, keeping its place, and comes back on its resume from where it
    held, fading in on its gain: it reads on a frame further than a voice resumed on its node did.
  - `Mixer.isVirtual(voice:)`, new. `position(voice:)` answers a virtual voice's clock, and 0 s for a play waiting for
    a voice node, where it answered none.
  - A default mixer's own state is 407,680 bytes natively (291,496 on wasm32) where it was 57,472 (39,848), each voice
    kept 760 bytes. With 64 voices, all real, an update executes 1.0 % more instructions, and each virtual voice about
    1,038, a nineteenth of a real one.
  - sfx's web code is 1,828 bytes larger after brotli on its page build, 181,110, and 2,495 on its isolated build,
    130,847.

- The mixer's voices play on voice nodes it makes once, at its make (AUD-30's second part, step 2's fourth part,
  decisions 119 and 121, 2026-12-20). A mixer makes `voiceCapacity + fadeCapacity` voice nodes, each into its master,
  and wires a play's node into its sound's bus only where that differs from the node's last play. So a play makes no
  node and its end frees none, the render's order is never searched for one, and no play is refused for a node row, a
  connection or a parameter of the context's.
  - `MixerOptions.fadeCapacity`, new, 16 by default: the voices that may fade out at once past those playing, each a
    voice node more. A voice with no node free, its sound's voices all fading, waits unheard and plays from the
    update that frees one.
  - A default mixer now takes 81 node rows, 81 connections and 1,120 of the default 1,280 pool parameters of its
    context, and sends 722 commands at its make. Its own state is 52,560 bytes (36,600 on wasm32) where it was 37,240
    (23,604).
  - `play()` sends nothing but a stolen voice's fade. `update()` gives the frame's plays their nodes, most important
    first, and sets on each only what differs from what it holds: the same sound again on its node is three commands.
    A voice at an emitter starts where the emitter was last set at that update.
  - In the engine, a node that plays a buffer takes at each start the place in the render's order of a node just
    made and connected. So a mix of three or more voices sums in the order they started, to the bit what it was with
    a node made for each play, and `examples/sfx`'s golden is unchanged.
  - A play adds about 0.55 µs to its update natively with 8 buffers declared, and 6.7 to 6.8 µs at the defaults (7.1
    to 7.3 before), the rest a start's two walks of the declared buffers, which are older than this change.
  - The loop's page is 926 bytes larger and sfx's 2,716.

- The work of a quantum and of an update follows what changed (AUD-30's second part, step 2's third part, decision
  120, 2026-12-20). A node at rest, a source not started or ended or a node nothing is scheduled on, costs a quantum
  and an update next to nothing. The audio side ends a quantum for the parameters with something to do alone, stages
  the snapshot's rows of the nodes that changed, and passes a source at rest. `update()` visits only the parameters a
  call scheduled on, and the page route's far side posts from the nodes that changed. The samples, the reports and
  every value read are unchanged. A voice at rest costs 39 instructions a quantum where it cost 1,375, the loop's
  render takes 4.2 % fewer instructions, and sfx's 74.5 % fewer. `TripleBuffer` gains `staging()`, the copy its writer
  holds, for a writer that stages only what changed. A node row costs 1,765 bytes in stereo (1,737 on wasm32), a chunk
  of the pool 244, and a context 2,806,908 bytes at the defaults (2,752,864), the render's output apart. A make now
  answers `OutOfMemory` for capacities that give a context 2^31 parameters or more, or an `eventCapacity` of 2^31 or
  more.

- A parameter with nothing scheduled costs nothing at a quantum's end: the render keeps its value as it is, where it
  walked its empty timeline twice (2026-12-20). The loop's render takes 4.5 % fewer instructions, and sfx's 1.5 %
  fewer.

- `VoiceNode`, a voice in one node, past Web Audio's: a buffer's playback levelled and panned in one pass (AUD-30's
  second part, step 2's second part, decisions 118 and 119, 2026-12-20). It is made from `VoiceOptions`, which holds a
  buffer source's options, a `gain`, a `spatialBlend` and a panner's options. Its calls are a buffer source's and a
  panner's, under their names, and `gain()` is a gain node's. `spatialBlend()` takes it from heard unpanned at 0 to
  placed at 1, blended in gain between them in the destination's channels. At 0 and at 1 it renders, to the bit, what a
  buffer source into a gain renders, and what that gain into a panner renders. It takes a node row and seven chunks of
  the parameter pool, so the default pool holds 91 voices. `AudioParam`'s `minValue()` and `maxValue()` are now each
  parameter's own: `spatialBlend()`'s are 0 and 1, which the render clamps it to, and every other parameter's are
  still the finite float32s.

- The render's order is kept between quanta, and a change pays only where it lands (AUD-30's second part, step 2's
  first part, decision 117, 2026-12-20). A make, a cut, a free and a connection whose feeder already runs first change
  it in place and search nothing. A connection the other way moves only the span between its two ends. The whole
  search runs only for a connection that closes a cycle, and while a node is muted. The render and the API are
  unchanged, and a graph whose plays come and go no longer searches every declared slot at each one. Each slot keeps
  its node's place in the order: a node row costs 1,749 bytes in stereo (1,721 on wasm32), and a context 2,787,740
  bytes at the defaults (2,733,728), the render's output apart.

- An `AudioBufferSourceNode` starts again once an update has read its end, played out or stopped: `start(when:,
  offset:, duration:)` is taken again and plays afresh, its own frame, offset, duration and stop, its buffer held for
  the audio side again, and no fade or pause of the last start kept, its loop and its parameters kept; until the update
  after it lands, `ended()` is false and `startFrame()` and `playbackPosition()` none. `setBuffer(buffer:)` is taken
  whenever it is not playing, each set replacing the last (AUD-50's step 1, decision 115, 2026-12-19). Not Web Audio's,
  whose source starts once and takes one buffer: a start or a set while it plays is still `InvalidState`, so a program
  written for Web Audio is unaffected. The snapshot's row names the start its playhead belongs to, and each side counts
  the starts: a node row costs 1,741 bytes in stereo (1,713 on wasm32), a chunk of the parameter pool 240, and a context
  2,779,524 bytes at the defaults (2,725,512), the render's output apart.

- `Mixer.pause(voice:)` and `resume(voice:)`: a voice's source paused and resumed over its sound's fade from the
  quantum the call lands in, its playhead held while it is paused, so nothing is heard twice (AUD-49's step 3, decision
  113, 2026-12-19). A paused voice keeps its slot and its nodes, so it counts against its sound's limit and the mixer's
  voices, and a steal weighs it as heard, silent, taking it before a voice heard of its priority. One paused before the
  update that starts it is started only by its resume, from its variation's start at its full level.

- `AudioBufferSourceNode.pause(when:, fade:)` and `resume(when:, fade:)`: a source's output ramps linearly to 0 over
  the fade from `when`, its playhead moving through it, then holds, silent, its playhead and its `duration` still, its
  node kept and no end reported; a resume ramps it back up from where it held, so nothing is heard twice. The latest
  call wins, as a later stop does; a stop still ends it at its time, paused or not; and released while held for good it
  ends and is freed (AUD-49's step 2, decision 113, 2026-12-19). Not Web Audio's, whose sources have neither. Each
  slot's player keeps the ramp, 24 bytes: a node row costs 1,701 bytes in stereo (1,673 on wasm32), and a context
  2,723,052 bytes at the defaults (2,669,040), the render's output apart.

- `AudioBufferSourceNode.playbackPosition()` and `Mixer.position(voice:)`: where a source reads in its buffer, in
  seconds of its buffer's time, from the snapshot the last `update()` took, so at the instant `currentTime()` names;
  its start's offset until its first frame, then where its rate, its loop and their changes have taken it, its end once
  played to it, and where a stop left it; `None` until the audio side has placed it in its buffer (AUD-49's step 1,
  decision 113, 2026-12-19). Not Web Audio's, whose sources have no position. Each snapshot row carries it, 8 bytes in
  each of its three copies: a node row costs 1,677 bytes in stereo (1,649 on wasm32), a chunk of the parameter pool
  216, and a context 2,698,452 bytes at the defaults (2,644,440), the render's output apart. On the page route a
  playing source's row is posted each quantum it moves.

- An ended `AudioBufferSourceNode` is silent from the quantum after the one it ends in, held or not, as Chromium's
  finished source, so it adds nothing to what it fed. It rendered zeros on every quantum a program still held it, which
  a mix it fed added, turning a −0 there into +0 until the program dropped it (AUD-30's step 7, 2026-12-19, CI's macOS
  job on 1b74075). A constant source was already silent after its stop.

- `AudioBufferSourceNode.startFrame()` and `ConstantSourceNode.startFrame()`: the frame a source started on, on the
  context's clock, its start's own frame, or, for a start at 0 or one already past, the first frame of the quantum its
  command landed in; read on the way back by the update after that quantum, `None` before (AUD-30's step 7, decision
  111, 2026-12-18). Not Web Audio's, whose sources report only their end. The way back holds three reports a row, a
  start, an end and a freeing, each 24 bytes where it was 16, and a row keeps its frame: a node row costs 48 bytes more,
  1,653 in stereo (1,625 on wasm32), a buffer's place 8 more, 200 (176), and a context 2,658,372 bytes at the defaults
  (2,604,360), the render's output apart.
- `distanceGain(model:, distance:, refDistance:, maxDistance:, rolloffFactor:)`: the gain a panner's distance model
  gives at a distance from the listener, the render's own formula worked in float64, "linear"'s rolloffFactor clamped,
  for a program that weighs a sound by how it will be heard before a panner renders it (AUD-30's step 6, its second
  part, 2026-12-18). It takes any value; the panner's setters keep their refusals. Not Web Audio's, whose panner
  computes the gain inside alone.
- `AudioParam.smoothingTime()` and `setSmoothingTime(smoothingTime:)`: a parameter's smoothing time in seconds, 0 until
  a program sets it. Above 0, `setValue` is `linearRampToValue(value, smoothingTime())`, a ramp from now, so a level or a
  position set each frame glides from where the last glide had reached, never stepping and never overshooting; 0 keeps
  Web Audio's set. Kept on the program side alone: setting it sends nothing. A parameter takes 8 bytes more, so a node
  row 16 and a chunk of the pool 16 (AUD-47's third part, decision 108, 2026-12-18).
- `AudioParam.linearRampToValue(value:, duration:)`, `exponentialRampToValue(value:, duration:)` and
  `setTarget(target:, timeConstant:)`: a ramp or a target from now, each Web Audio's call without "AtTime", taking a
  duration where it took a time. Each holds where its command lands, cutting the parameter's later events, then runs
  from the value there, so a change made each frame runs its whole duration from where the parameter is, however far
  the device has played past the program's playhead (AUD-47's second part, decision 108, 2026-12-18).
- `AudioParam.cancelAndHold()`, with no time, holds a parameter from now: at the first frame of the quantum its command
  lands in, not at the playhead the program last read, which a device's run leaves behind it; the program side's copy
  of the timeline follows once the snapshot says where it landed, and calls on that parameter after it wait their turn
  (AUD-47's first part, decision 108, 2026-12-18). Until it lands, a curve on its parameter, or an event on one holding
  a curve, is `InvalidState`. A node row costs 16 bytes more, 1,589 in stereo (1,561 on wasm32), a chunk of the
  parameter pool 176 (16 more), and a context 416 more.
- `examples/loop`'s render is held as the instructions it executes, which no load moves (AUD-45, 2026-12-16): the
  harness's `loop count <seconds>` renders it once, and the gate counts it under Valgrind's cachegrind at two lengths
  and holds the count a second of audio to `examples/loop/cost.json`, a toolchain's count to the instruction, where
  Valgrind runs, Linux; `tools/update-loop-cost.sh instructions` writes it. CI's Linux job requires it: 16,238,874
  instructions a second of audio on its toolchain.
- An offline render copies each quantum's block into its output a channel at a time, one `memcpy` a channel, where a
  sample at a time went through two checked calls: the loop's offline render on the Mac fell from 1.034 to 0.627 ms
  of one core a second of audio natively (AUD-44, decision 99, 2026-12-16).
- A render quantum walks the nodes a context holds, never every slot it declared (AUD-43, decision 99): settling
  automation, staging the snapshot and, on the page route, finding the rows that changed, so a render costs what its
  graph does. `SlotArray.idHeldAt(position:)` lists the values held, `ManualDevice.farWalked()` counts what the far
  side's post walked. A freed slot's snapshot row is no longer rewritten each quantum: it keeps its last node's id,
  which no node has again, and reads as none. A node row costs 8 bytes more, 1,541 in stereo (1,513 on wasm32), and a
  buffer's place 192 (168), for that list (2026-12-16).
- What each row a context declares costs, against the defaults: SPEC.md's table under `audio::OfflineAudioContext`, each
  row's bytes on a 64-bit target and on wasm32 and its share of the context at the defaults, the node rows 65.5 % of
  it, and the tests hold each row and the sum (AUD-43, 2026-12-16).
- **Breaking:** `GainNode.gain()`, `ConstantSourceNode.offset()`, `AudioBufferSourceNode.playbackRate()` and `detune()`
  are no longer `const fn`. Each hands back an `AudioParam` whose calls change the context, and since kama 0.9.1156
  (KR-531) a `const fn` hands back nothing writable, so a `const` node no longer reaches its parameters. Built on kama
  0.9.1136 and on 0.9.1165 alike (2026-12-15).
- The first slice, a sample-exact loop (`examples/loop`), has shipped: a WAV decoded in kama looped exactly through a
  gain, offline and in real time, natively and on either web route, the same samples on every leg (2026-12-15).
- `examples/loop/site/index.html`, the page a program copies to ship both web routes: it picks one at start by
  `crossOriginIsolated`, and loads that route's build from the folder beside it, `isolated/` or `page/` (decisions 12
  and 100), until kama builds both as one artifact (KAUD-5) (2026-12-14).
- A device's events, with their cause (decision 101): `DeviceEvent`, its `kind` and its `nanos` on kama's monotonic
  clock, and `DeviceEventKind`, `Failed`, `Lost` or `Rerouted`. `AudioContextOptions.deviceEventCapacity`, 8 by default,
  is handed to the device as `DeviceRequest.eventCapacity`, and the context reads them at each `update()`:
  `deviceEventCount()`, `deviceEvent(index:)` and `deviceEventsDropped()`. `AudioDevice` gains `takeEvent()` and
  `eventsDropped()`, which a program's own device implements. `ManualDevice` is told one by `happens(kind:, at:)`,
  `MiniaudioDevice` keeps miniaudio's notifications, and `WebAudioDevice` its page's context's `error`, where the
  browser fires one (2026-12-14).
- kama 0.9.1136 is the floor (2026-12-13).
- `decodeAudioData`, `DecodeRequest`, `DecodeStatus` and `DecodeOptions`, Web Audio's `decodeAudioData` as a request
  the program polls (decisions 83 to 86): the bytes taken in, the header read and the buffer's samples drawn from the
  program's memory at the call, then up to `framesPerPoll` frames decoded at each `poll()`, which answers `Pending`, then
  `Ready` with the `AudioBuffer`. A decode never converts the rate: the buffer keeps the file's. `AudioError::Encoding`,
  Web Audio's `EncodingError`, for bytes in no format a codec the program turned on reads (2026-12-12).
- WAV, the first codec, read in kama, behind the package flag `AUDIO_WAV`, off by default, which a program turns on in
  its own manifest (decisions 83 and 84): RIFF and RF64, integers of 8 to 32 bits and float of 32 and 64, plain or under
  WAVE_FORMAT_EXTENSIBLE, every sample dr_wav's (2026-12-12).
- `WebAudioDevice` and `WebAudioDeviceOptions`, the package's device on the web (decisions 12, 53 and 63 to 68): the
  page's `AudioContext` and the Wasm Audio Worklet on the shared route, `main` on the page, its worklet's stack drawn
  from the program's memory and sized at the open, a close that stops the render at once, the block given back once
  the page's close and the worklet's start have ended, and the output timestamp and `playbackStats` read on the page. A
  program asks for the shared route with `AUDIO_WORKLET` and `WASM_WORKERS` in its own manifest; without them it links,
  and every open is `NotSupported` (2026-12-06).
- `AudioContext.update()` reads the device before the audio side's snapshot, so the output timestamp never runs ahead
  of `currentTime` when the program's thread pauses between the two reads (2026-12-06).
- `AudioContextOptions.latencyHint`, Web Audio's, and `LatencyHint` (decision 67): `Interactive` by default,
  `Balanced`, `Playback`, or `Seconds(seconds:)`, handed to the device in `DeviceRequest.latencyHint`; a latency in
  seconds that is not finite is `NotSupported`. `ManualDevice.openedWith()` answers the request it was opened with
  (2026-12-06).
- `boxDevice` is no longer `unsafe`: it boxes the device with `try new(allocator:) give`, as `AudioContext.make` now
  boxes its converter, kama 0.9.1073 being the floor (2026-12-06).
- `MiniaudioDevice` and `MiniaudioDeviceOptions`, the package's device natively (decisions 17 and 53): miniaudio
  0.11.26's device layer, vendored pristine in `third_party/miniaudio/` and compiled through the package's one C seam,
  its symbols kept out of the link. It plays at the device's own rate on the platform's own backends, or miniaudio's
  null device when asked, from the program's memory. On CoreAudio its `timestamp()` and `underruns()` come from the OS's
  own output clock (decision 60): the `AudioTimeStamp`, read by a render notify, and the overload listener. Every other
  backend answers from its callbacks' entries, with its underruns unknown. Not on the web (2026-12-04).
- `audio::rt::OutputClock`, a native device's output clock folded on its callback's thread: which frame is heard and
  when, and the frames the OS skipped (2026-12-04).
- `AudioDevice.timestamp()` and `underruns()`, `DeviceTimestamp` and `DeviceUnderruns` (decisions 58 and 59), and the
  real-time context's `getOutputTimestamp()`, `outputLatency()`, `baseLatency()`, `playbackStats()` and
  `resetLatency()`, Web Audio's. `ManualDevice` is told when a frame is heard and what it missed (2026-12-04).

- `AudioContext.state()`, `suspend()`, `resume()` and `close()` (decision 57): the calls stop, start and close the device
  at once, and `state()`, `AudioContextState`'s `Running`, `Suspended` or `Closed`, is what the device last reported at
  an `update()`, read through `AudioDevice`'s new `state()` member (2026-12-04).
- `OfflineAudioContext.currentTime()` after a last quantum the output holds only part of is the whole quanta rendered,
  Web Audio's time of the frame after the last block processed, where it was the frames the output holds: a render of
  200 frames ends at 256 frames' time. Both contexts take their playhead from the snapshot (2026-12-04).
- `AudioContext` and `AudioContextOptions`, the real-time context, natively first (decisions 53 to 56): made on a
  device boxed in the program's memory by `boxDevice(memory:, device:)`, which it opens at its channels, a quantum's
  period and the rate asked or the device's own, and starts. Its audio side renders on the device's thread, serving a
  callback of any count from the last quantum's rest, and through `audio::dsp::RateConverter` when the device keeps
  another rate; `update()` flushes, reads the way back and takes the snapshot the audio side publishes each quantum,
  whose playhead is `currentTime()`. Its drop closes the device (2026-12-04).
- A parameter's `value()` reads the snapshot the last update took, on either context, so a node row costs 48 bytes
  more, three copies of its row, and an `OfflineAudioContext` draws thirty-seven parts (2026-12-04).
- An `OfflineAudioContext` draws thirty-five parts: its output and suspends are now the offline render's own, drawn
  after the context's state with the block that holds them, so dropping the context and its `RenderRequest` gives them
  back while a node still holds the state, and a real-time context's state will draw none. The audio side, the engine
  and the rings' far ends, is one resource inside the state, which the program side reaches only through its rings'
  near ends (2026-12-04).
- `audio::rt::TripleBuffer<H, R, A>`, the latest value crossing from one thread to another (decision 55): three copies
  of a header and rows and one atomic index, the writer staging its own copy and publishing it with one swap, the
  reader taking the freshest with another and reading it in place, never torn and neither side waiting (2026-12-04).
- `AudioDevice`, the contract of the device a real-time context is handed (decision 53), with `DeviceRequest`,
  `DeviceFormat`, `DeviceRender`, `DeviceError` and `DeviceState`; and `ManualDevice`, a device whose callback a program
  runs with `render(frames:)`, at any count of frames, so a context is tested without hardware (2026-12-03).
- `AudioParam.setValueCurveAtTime(values:, startTime:, duration:)`, Web Audio's (decisions 43, 44 and 51): its values
  copied at the call into a block of the context's memory, which the audio side reports it is done with, so `update()`
  gives it back. A curve takes one of the context's `bufferCapacity` places, now 184 bytes each (160 on wasm32), and an
  automation event 72 bytes, where they were 128 (104) and 64; a context draws thirty-four parts. An event inside a
  curve, and a curve over an event, is `NotSupported` (2026-12-02).
- An `AudioBufferSourceNode` whose buffer has more channels than a node carries plays it down-mixed to them by the
  speaker rules (decision 38), where it played the first ones, and the audio side counts each quantum it does
  (2026-11-27).
- The render mixes channels by Web Audio's speaker rules, up and down, between mono, stereo, quad and 5.1, where it
  kept a larger input's first channels, and put quad's surrounds on 5.1's C and LFE. A sum mixed up in place writes
  silence where nothing goes, where it wrote 0 times its block's stale samples, NaN where they were never written or
  infinite (2026-11-27).
- `AudioBufferSourceNode` going backwards: a playhead below `loopStart` enters at it, one past `loopEnd` plays its tail
  down into the loop where it jumped to `loopEnd`, and a start at or past the buffer's end, its offset clamped to it,
  plays a silent frame and then the buffer down, where it ended at once (2026-11-27).
- `AudioBufferSourceNode`'s step longer than its loop wraps by whole loops (decision 50), where one loop was taken off
  and, going backwards, the playhead could read before the buffer's first sample (2026-11-27).
- `AudioBufferSourceNode`'s loop points are read as Web Audio defines each one (decision 49): a `loopStart` below 0
  loops from 0, and a `loopEnd` of 0 or below loops to the buffer's end, where both looped the whole buffer
  (2026-11-27).
- `AudioBufferSourceNode` reads between frames linearly (decision 46): `playbackRate` and `detune`, k-rate, a buffer
  at another rate than the context's, a start or an offset between frames, a negative rate, and the clamp at 1,024. A
  `Start` command carries its fraction (2026-11-25).
- `AudioBufferSourceNode`'s loop: `loop()`, `loopStart()`, `loopEnd()` and their setters, Web Audio's attributes,
  the seam spliced at `loopEnd`, Web Audio's actual loop points, and a start past `loopEnd` entering at `loopStart`. A
  context draws thirty-three parts (2026-11-24).
- `AudioBuffer.channelsMut()`, Web Audio's `getChannelData` for writing as a guarded window (decision 48):
  `borrow b.channelsMut() as w { borrow w.viewMut() as v { … } }` writes every channel in place, copying first when a
  playing source holds the samples; while it is open, a start or a set of the buffer is `InvalidState`. And
  `AudioBuffer.writing()` (2026-11-24).
- A write into an `AudioBuffer` a source is playing goes to a copy (decision 45): the source plays what it took, later
  starts and every handle of the buffer the write; with no room for the copy, `copyToChannel` is `OutOfMemory`. A
  buffer draws three blocks, and a context thirty-two parts (2026-11-24).
- `AudioBufferSourceNode.start(when:, offset:, duration:)`, `stop(when:)` and `ended()`: a buffer source plays its
  buffer from its start, frame for frame, and ends at its end, its duration or its stop. A context holds each buffer
  its sources play once, `OfflineAudioContextOptions.bufferCapacity` (1,024 by default), its samples until the last
  source playing them is done; a full table is the new `AudioError::TooManyBuffers`. A context draws thirty-one parts
  (2026-11-24).
- `audio::AudioBufferSourceNode`, Web Audio's, with `AudioBufferSourceOptions` (no buffer, which a value cannot hold):
  its make, its `playbackRate` and `detune` parameters, and its `buffer`, set once with `setBuffer(buffer:)`. A node
  slot has two parameters, and a context draws twenty-six parts, the rows' buffers among them (2026-11-24).
- `AudioBuffer.make(options:)`, Web Audio's constructor, with `AudioBufferOptions` (`numberOfChannels`, 1 by default,
  `length`, `sampleRate` and `memory`, the global heap by default): a buffer the program makes, its samples drawn from
  its options' memory and belonging to no context (decision 44), each 0. And `copyToChannel`, Web Audio's
  (2026-11-24).
- Fixed: an `OfflineAudioContext` with a NaN sample rate was made, the range check's two comparisons each false for
  NaN. It is `NotSupported` now, as is an infinite rate, both Web Audio's IDL `TypeError` (2026-11-24).
- `ConstantSourceNode.start(when:)` and `stop(when:)`, Web Audio's names, where they were `start(startTime:)` and
  `stop(stopTime:)` while kama reserved `when` (KAMA_GAPS.md KAUD-11, fixed in kama 0.9.1015). The package and its
  tests need kama 0.9.1015 (2026-11-24).

- `audio::AudioParam`, Web Audio's, as `GainNode.gain()` and `ConstantSourceNode.offset()`: `value()`,
  `setValue(value:)`, `setValueAtTime`, `linearRampToValueAtTime`, `exponentialRampToValueAtTime`, `setTargetAtTime`,
  `cancelScheduledValues` and `cancelAndHoldAtTime`, computed at every frame (a-rate). A gain multiplies its input by its
  gain, and a constant's output is its offset's value. The events live in one pool per context,
  `OfflineAudioContextOptions.eventCapacity` (4,096 by default), and an event leaves once the event after it has begun;
  a full pool is the new `AudioError::TooManyEvents`. A context draws twenty-five parts (2026-11-20).

- `ConstantSourceNode.stop(stopTime:)`, Web Audio's `stop(when)`, and `ended()`, Web Audio's `ended` event polled: a
  source renders up to its stop's frame, reports its end on the way back, and, released, is freed once it ends. The way
  back holds two reports a row (2026-11-19).
- `AudioNode.numberOfInputs()` and `numberOfOutputs()`, Web Audio's. Fixed: a connect to a source was taken, so a
  `ConstantSourceNode` that was not playing passed its input on; it is `AudioError::IndexSize` now, Web Audio's
  `IndexSizeError`, checked after another context's `InvalidAccess` (2026-11-19).
- `audio::ConstantSourceNode`, Web Audio's, with `ConstantSourceOptions` (`offset`, 1 by default) and
  `start(startTime:)`, Web Audio's `start(when)` under the name of its other times, since kama reserves `when`: the
  render's first samples (decision 39). A start's refusals are `InvalidState` and the new `AudioError::Range`; a start
  already past begins at once, counted late (2026-11-19).
- The render runs the order over a block per node (decision 38): each node's output is added into the nodes it feeds,
  the destination's sum is the output, one channel reaches the destination's by Web Audio's speaker rules, and a
  silent node costs a flag. `OfflineAudioContextOptions.channelCapacity` (2 by default, at least the context's
  channels) declares the channels a node carries; a context draws eighteen parts (2026-11-19).
- `audio::AudioDestinationNode`, Web Audio's, and `destination()` on `BaseAudioContext` and `OfflineAudioContext`: the
  context's own node, made with it, whose channel count is the context's (`channelCount()`, `maxChannelCount()`). A
  node connects to it and it connects onward; nothing releases it, and it takes no node row, so `nodeCapacity` counts
  the nodes a program makes (2026-11-19).
- The render's order, Web Audio's ordered node list: every node after every node that feeds it, found by one search
  (Tarjan's components) in a quantum that changed the graph. A node in a cycle is muted and left out, as Web Audio
  mutes a cycle with no `DelayNode`. A context draws sixteen parts at a make, and a `nodeCapacity` of 2^32 or more is
  `OutOfMemory` (2026-11-19).
- Faster: a part's index already in range skips the store's division, over half of the order's search (2026-11-19).
- An offline render suspends at a frame and resumes (decision 37): `OfflineAudioContext.suspend(suspendTime:)`, Web
  Audio's, its four refusals `AudioError::InvalidState` and every declared suspend held the new `TooManySuspends`
  against `OfflineAudioContextOptions.suspendCapacity` (64 by default); `resume()`; `currentTime()`; and
  `RenderStatus::Suspended`. A time becomes a frame by decision 3's one rule: the first frame whose own time is at or
  after it (2026-11-19).
- An offline render is a request the program polls, advanced by `update()` (decision 37):
  `OfflineAudioContext.startRendering()` answers an `audio::RenderRequest` and renders nothing; `update()` flushes,
  renders whole quanta up to the new `OfflineAudioContextOptions.framesPerUpdate` (8,192 by default) and reads the way
  back; `RenderRequest.poll()` answers `audio::RenderStatus`, `Pending(framesRendered)` or `Ready(buffer)`. A second
  start is the new `AudioError::InvalidState` (2026-11-19).
- `audio::AudioBuffer`, Web Audio's, a counted resource that outlives its context: `sampleRate()`, `length()`,
  `duration()`, `numberOfChannels()` and `copyFromChannel(destination:, channelNumber:, bufferOffset:)`, a channel or
  offset out of range being the new `AudioError::IndexSize`. So far a render makes one, silence until a node renders
  (2026-11-19).
- A context draws its render's output and the engine's block from the program's memory: fourteen allocations at a make
  (2026-11-19).
- Fixed: a declared capacity whose bytes overflow a `usize` was made over a wrapped size (a ring of 2^62 over 0 bytes);
  it is `OutOfMemory` now, before the allocator is asked (2026-11-19).
- `audio::AudioNode`, the contract every node implements, and `connect(destination:)`, Web Audio's
  `connect(destinationNode)` (decisions 3, 4, 6 and 8): a connection made twice is one, a node of another context is
  `AudioError::InvalidAccess`, a full backlog `TooManyCommands`, and every declared connection held the new
  `TooManyConnections`, against `OfflineAudioContextOptions.connectionCapacity` (4,096 by default). The audio side keeps
  a released node while a node that can sound feeds it, through any chain of connections, and frees a released cycle
  that nothing feeds; a freed node's connections go with it on both sides (2026-11-18).
- `audio::rt::SlotArray.set(id:, value:)`, which replaces a value at the generation it was put at, and `idAt(slot:)`,
  the id a slot holds, for a walk over every value (2026-11-18).
- A context draws its connections, on each side, and the lifetime walk's marks from the program's memory: eleven
  allocations at a make (2026-11-18).
- The audio side applies a context's commands, and the way back returns a released node's row (AUD-1, AUD-2 and AUD-3,
  decisions 4, 5, 9, 32, 34 and 35): a render quantum drains the command ring at its top and applies every command
  published before it, in order; a released gain, having no input, is freed at once and reported on the way back, a
  ring of the node capacity that always has room for a report; and the program side's read of it frees the row in the
  table for reuse at the next generation. A command the audio side cannot apply (a make into a held slot, a release of a
  node it does not hold at that generation) is refused and counted, never a trap. The renders' public callers come with
  their rows (2026-11-18).
- A context draws the way back and the audio side's array from the program's memory too: six allocations at a make,
  every part taken before a refusal given back (2026-11-18).
- `audio::rt::SlotArray<T, A>`, the audio side's array of slots: a value put at the slot an id names, at the id's
  generation, only into an empty slot, and read or removed only at the generation it was put at; a declared capacity of
  at most 2^32 slots, its storage from an injected allocator, and every id that names no value refused (decisions 4, 5
  and 34) (2026-11-18).
- A call's command reaches the audio side (AUD-1 over AUD-2's handle, decisions 7, 8, 33 and 35): `GainNode.make`
  adds its make to the context's backlog, and the context's flush moves the backlog into the command ring, then the
  due releases once the backlog has drained, all published with one store. A release is never refused and never
  overtakes a command naming its node; a full ring keeps it due (2026-11-18).
- `OfflineAudioContextOptions` declares `ringCapacity` (1,024) and `backlogCapacity` (4,096), each at least one, and a
  context draws both from the program's memory beside its slot table: four allocations at a make, every part taken
  before a refusal given back (2026-11-18).
- `AudioError::TooManyCommands`: a make with the context's backlog full, answered before a row is taken, so nothing
  changes (decision 8) (2026-11-18).
- `audio::rt::Ring.room()`, the producer's room counting what is staged and not yet popped, and
  `audio::rt::Backlog.stageInto(ring:)`, a move that stages without publishing, so a caller can stage more behind it
  and publish once; `flushInto` is the two together (2026-11-18).
- `audio::AudioMemory`, the program's memory handed to a context as a user pointer and three callbacks (decision 36):
  `global()`, `inArena(arena:)`, or `make(user:, allocate:, reallocate:, deallocate:)` for a program's own allocator;
  every byte the package allocates is drawn through it (2026-11-18).
- `audio::OfflineAudioContext` and its `OfflineAudioContextOptions` (Web Audio's, with `nodeCapacity` and `memory`),
  the `audio::BaseAudioContext` contract, and `audio::AudioError` (`NotSupported`, `OutOfMemory`, `TooManyNodes`): a
  make that answers every limit and leaves nothing allocated when it refuses (2026-11-18).
- `audio::GainNode`, the first node: a counted resource whose row in its context's slot table is counted up by `copy`
  and down at each drop, the last drop marking it for release (AUD-2, decisions 4, 34 and 35) (2026-11-18).
- The internal module `audio::graph`, which holds what a context and its nodes share and which no program can import
  (2026-11-18).
- The seed's placeholder `answer()` is gone (2026-11-18).
- `audio::rt::SlotTable<A>`, the program side's table of slots with generations that a command names a node by (AUD-2,
  decisions 4, 34 and 35): a declared capacity of at most 2^32 rows, its storage from an injected allocator, an id of
  a 32-bit slot and a 32-bit generation in one `int64` (`audio::rt::slotOf`, `generationOf`), a row counted up and
  down, its last drop marking it, releases in the order marked, reuse in the order freed at the next generation, a
  slot retired before its generation wraps, and every id that names no row refused (2026-11-17).
- The gate's wasm leg runs debug and release, the release held to Closure (2026-11-17).
- `audio::rt::Backlog<T, A>`, the backlog in front of the command ring (AUD-1, decisions 8 and 33): a declared capacity,
  its storage from an injected allocator, a refused add when full, a flush that moves what the ring has room for and
  publishes it with one store, and its two high-water marks (2026-11-15).
- `audio::rt::Ring` publishes a batch: `stage(item:)` and `publish()`, with `push` the two together (decision 33)
  (2026-11-15).
- `RingError` is now `audio::rt::CapacityError`, the refusal of every declared capacity (2026-11-15).
- `audio::rt::Ring<T, A>`, the single-producer, single-consumer ring the command protocol runs on (AUD-1): a declared
  capacity, its storage from an injected allocator, a refused push when full, and a `@noheap` pop (2026-11-15).
- The tests program (`tests/`) and the gate (`tools/test.sh`): the guards, `kama check`, and the tests natively in
  debug and release and on wasm under node (2026-11-15).
- The design pass's documents: FEATURES.md, ROADMAP.md by example, ROADMAP_DETAIL.md and SPEC.md, with their guards
  (2026-11-15).
- Seeded with `kama seed` on kama 0.9.938 (2026-11-13).
