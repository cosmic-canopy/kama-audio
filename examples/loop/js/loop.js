// examples/loop's page side for `loop live` on the web (AGENTS.audio.md decisions 89 and 92): the loop's output read
// through an AnalyserNode on the newest worklet node the package registered, as @kama/audio's page cases read theirs.
// The package gains no hook: this reads its node table, `$kamaAudioTable`, from its own page JS.
//
// - `loop_tap` puts the analyser on, its window the largest, 32,768 frames (0.68 s at 48 kHz), both channels mixed as
//   the analyser mixes them, (L + R) / 2. 1 once tapped, 0 while there is no node to tap.
// - `loop_window` copies the analyser's newest window into `samples`, `capacity` floats, writes its context's
//   currentTime at `time`, and answers the frames copied, 0 when not tapped.
addToLibrary({
  $loopTap: [null],
  loop_tap__deps: ['$kamaAudioTable', '$loopTap'],
  loop_tap: () => {
    var table = kamaAudioTable();
    var newest = null;
    var at = -1;
    for (var k in table) {
      if (table[k] instanceof AudioWorkletNode && +k > at) { newest = table[k]; at = +k; }
    }
    if (!newest) return 0;
    var a = new AnalyserNode(newest['context'], {'fftSize': 32768});
    newest['connect'](a);
    loopTap[0] = a;
    return 1;
  },
  loop_window__deps: ['$loopTap', '$HEAPF32', '$HEAPF64'],
  loop_window: (samples, capacity, time) => {
    var a = loopTap[0];
    if (!a) return 0;
    var n = Math.min(a['fftSize'], capacity);
    var d = new Float32Array(a['fftSize']);
    a['getFloatTimeDomainData'](d);
    HEAPF64[time >> 3] = a['context']['currentTime'];
    HEAPF32.set(d.subarray(d.length - n), samples >> 2);
    return n;
  },
});
