# @kama/audio

An audio library for [kama](https://kama-lang.org), on the browser's Web Audio and the same API natively: playback,
mixing, effects and spatial sound. It names no engine, so a tool, an editor, a product or a game can use it.

**Status (0.2.0):** two tiers.
- **`audio`, Web Audio's graph under Web Audio's names:** an `AudioContext` on a device and an `OfflineAudioContext`
  that renders to a buffer; gain, constant, buffer-source, panner, stereo-panner, biquad-filter and
  dynamics-compressor nodes, and a meter; and automated parameters.
- **`audio::sound`, what a game plays sounds through:** a `Mixer` of sounds, voices and buses, with voice limits and
  virtual voices, effects, sends and ducking on a bus, snapshots, game parameters that drive levels and pitch, and
  emitters placed around a listener. A sound can be made from a record, in JSON or any format kama's std reads.

The render is the package's own, in kama, so the same program makes the same samples natively and in a browser, each
held to golden renders. It draws all its memory from an allocator the program chooses, at capacities the program
declares, and nothing on the audio thread allocates. A refusal is an answer, a `Result`, never a trap.

It plays natively through miniaudio 0.11, vendored, and on the web through an `AudioWorklet`, in Chrome, Edge and
Firefox; Safari is not yet measured. WAV is the first codec. [SPEC.md](SPEC.md) is exactly what is built,
[FEATURES.md](FEATURES.md) every feature it will have with its status, and [ROADMAP.md](ROADMAP.md) what comes next.

## Using it

It needs kama 0.9.1523 or later. A program names it, and turns on each codec it plays in its own `kama.json`:

```json
"dependencies": { "@kama/audio": { "version": "^0.2.0" } },
"flags": { "AUDIO_WAV": { "default": true } }
```

A sound is made once from a decoded buffer, then played as often as it is needed, and the mixer updated once a frame:

```kama
// A sound of one recording, made once and played as often as it is needed.
unsafe fn Result<Sound, AudioError> soundOf(SoundMixer mixer, AudioBuffer buffer) {
    DynamicArray<Variation> takes = DynamicArray::<Variation>.empty();
    takes.add(item: Variation.make(buffer: give buffer, weight: 1));
    SoundOptions options = SoundOptions.make();
    options.gain = 0.5;
    return Sound.make(mixer: mixer, variations: takes.viewMut(), options: options);
}

// One frame of the program: what it plays, then the mixer's own work, once.
unsafe fn void frame(ref Mixer<AudioContext> mixer, ref Sound shot, bool fired) {
    if (fired) {
        Result<Voice, AudioError> voice = mixer.play(sound: shot);
        match (voice) {
            case Ok(value: v): {}
            case Err(error: e): println(s: "the shot was not played: " + e.message());
        };
    }
    mixer.update();
}
```

[examples/loop](examples/loop) is a whole program on the graph alone, a WAV loaded, decoded and looped, and
[examples/sfx](examples/sfx) one on the mixer, with its device, its files and its sounds' records.
[examples/bench](examples/bench) is a page to listen by: sounds dragged around you as they play, with a placed sound's
settings beside them.

**On the web a program picks one of two builds,** by whether its page is cross-origin isolated:
- **isolated,** one build whose memory is shared with the audio thread, with `"WASM_WORKERS": 1` and
  `"AUDIO_WORKLET": 1` in its `emSettings`;
- **any other page,** the program's build and a second one for the audio thread, `--target AUDIO_WORKLET_INSTANCE`,
  which its manifest adopts with `"AUDIO_WORKLET_INSTANCE": { "from": "@kama/audio" }`. The second may be a small
  project of its own. A program handed none is told so by name, `NoWorkletInstance`.

Both examples build both ways, and [SPEC.md](SPEC.md) says what each needs.

Licensed under either of [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option. A program built on it
carries the notices in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
