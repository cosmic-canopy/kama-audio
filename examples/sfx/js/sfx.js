// examples/sfx's page side for `sfx live` on the web (AGENTS.audio.md decisions 89, 92 and 111): the scene's output read
// through an AnalyserNode on the newest worklet node the package registered, as @kama/audio's page cases read theirs.
// The package gains no hook: this reads its node table, `$kamaAudioTable`, from its own page JS. It is examples/loop's
// js/loop.js, its names its own, a stopgap until the examples' harness is one library (src/golden.kama).
//
// - `sfx_tap` puts the analyser on, its window the largest, 32,768 frames (0.68 s at 48 kHz), both channels mixed as
//   the analyser mixes them, (L + R) / 2. 1 once tapped, 0 while there is no node to tap.
// - `sfx_window` copies the analyser's newest window into `samples`, `capacity` floats, writes its context's
//   currentTime at `time`, and answers the frames copied, 0 when not tapped.
// - `sfx_url` makes a Blob URL of a packed file, once, and answers its length, -1 when nothing is packed there: the page
//   route's worklet instance is loaded from it, as the package's tests load theirs (decision 75).
addToLibrary({
  $sfxUrls: {},
  sfx_url__deps: ['$sfxUrls', '$UTF8ToString', '$stringToUTF8', '$lengthBytesUTF8', '$FS'],
  sfx_url: (path, out, capacity) => {
    var source = UTF8ToString(path);
    var url = sfxUrls[source];
    if (!url) {
      var bytes;
      try { bytes = FS.readFile(source); } catch (e) { return -1; }
      url = URL['createObjectURL'](new Blob([bytes], {'type': 'text/javascript'}));
      sfxUrls[source] = url;
    }
    if (capacity > 0) stringToUTF8(url, out, capacity);
    return lengthBytesUTF8(url);
  },
  $sfxTap: [null],
  sfx_tap__deps: ['$kamaAudioTable', '$sfxTap'],
  sfx_tap: () => {
    var table = kamaAudioTable();
    var newest = null;
    var at = -1;
    for (var k in table) {
      if (table[k] instanceof AudioWorkletNode && +k > at) { newest = table[k]; at = +k; }
    }
    if (!newest) return 0;
    var a = new AnalyserNode(newest['context'], {'fftSize': 32768});
    newest['connect'](a);
    sfxTap[0] = a;
    return 1;
  },
  sfx_window__deps: ['$sfxTap', '$HEAPF32', '$HEAPF64'],
  sfx_window: (samples, capacity, time) => {
    var a = sfxTap[0];
    if (!a) return 0;
    var n = Math.min(a['fftSize'], capacity);
    var d = new Float32Array(a['fftSize']);
    a['getFloatTimeDomainData'](d);
    HEAPF64[time >> 3] = a['context']['currentTime'];
    HEAPF32.set(d.subarray(d.length - n), samples >> 2);
    return n;
  },
});
