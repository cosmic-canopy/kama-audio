// tests/js/page.js — the tests' own page JS: what a case asks of the page that is not the package's, linked into every
// web build and used by the page route's cases alone (webpage_tests.kama). Every browser name is quoted, for Closure.
addToLibrary({
  // A URL a case opens a device on, written as UTF-8 at `out`, `capacity` bytes at most; answers its length, which may
  // be more than `capacity`, or -1 when there is none. `kind` 0: a Blob URL of packed file `text` (its path in the
  // program's files, `/assets/...`), read as bytes, since a SINGLE_FILE instance embeds its wasm raw, NULs and all
  // (decision 75). `kind` 1: a Blob URL of the JS `text` itself. Each made once.
  $audiotestsUrls: {},
  audiotests_url__deps: ['$FS', '$UTF8ToString', '$stringToUTF8', '$lengthBytesUTF8', '$audiotestsUrls'],
  audiotests_url: (kind, text, out, capacity) => {
    var source = UTF8ToString(text);
    var key = kind + ':' + source;
    var url = audiotestsUrls[key];
    if (!url) {
      var bytes = source;
      if (kind == 0) {
        try { bytes = FS.readFile(source); } catch (e) { return -1; }
      }
      url = URL['createObjectURL'](new Blob([bytes], {'type': 'text/javascript'}));
      audiotestsUrls[key] = url;
    }
    if (capacity > 0) stringToUTF8(url, out, capacity);
    return lengthBytesUTF8(url);
  },

  // The gesture cases' own handler (decision 70): a pointerdown listener on the document's body that stops the event's
  // propagation, as a game's input handler may. Run on the page's thread, where the document is, whether `main` runs
  // there or in a worker (`__proxy`), as emscripten_run_script, which runs where `main` does, could not.
  audiotests_stop_gesture__proxy: 'sync',
  audiotests_stop_gesture: () => {
    document['body']['addEventListener']('pointerdown', (e) => { e['stopPropagation'](); });
  },

  // 1 when the page is cross-origin isolated, so shares its memory, 0 when it is not.
  audiotests_isolated: () => (globalThis['crossOriginIsolated'] ? 1 : 0),

  // The placement cases' scripted clock (decision 125): the next context's first module is preceded by one that replaces
  // its worklet's `currentFrame` with a count of its reads, `placedAt` plus `quantum` frames a read, the first read a quantum
  // behind and every read from the tenth on two quanta behind, as Chromium's lags leave it. A device that reads it once a
  // quantum and keeps the greatest of it less the frames rendered places its frames at `placedAt`. Made once, by the next
  // `addModule` of any context, which puts the browser's own back; `audiotests_unshadow` puts it back unused. Run on the
  // page's thread, where the contexts are, whether `main` runs there or in a worker.
  $audiotestsShadow: [null],
  audiotests_shadow__deps: ['$audiotestsShadow'],
  audiotests_shadow__proxy: 'sync',
  audiotests_shadow: (placedAt, quantum) => {
    var was = audiotestsShadow[0];
    if (was) globalThis['AudioWorklet']['prototype']['addModule'] = was;
    var text = "(() => { var g = globalThis, k = 0; Object.defineProperty(g, 'currentFrame', {configurable: true, " +
               "get() { var n = k++; return " + placedAt + " + " + quantum + " * n - (n === 0 ? " + quantum +
               " : n >= 10 ? " + (2 * quantum) + " : 0); }}); })();";
    var url = URL['createObjectURL'](new Blob([text], {'type': 'text/javascript'}));
    var proto = globalThis['AudioWorklet']['prototype'];
    var real = proto['addModule'];
    audiotestsShadow[0] = real;
    proto['addModule'] = function(src, options) {
      proto['addModule'] = real;
      audiotestsShadow[0] = null;
      var w = this;
      return real.call(w, url).then(() => real.call(w, src, options));
    };
  },
  audiotests_unshadow__deps: ['$audiotestsShadow'],
  audiotests_unshadow__proxy: 'sync',
  audiotests_unshadow: () => {
    var real = audiotestsShadow[0];
    if (real) globalThis['AudioWorklet']['prototype']['addModule'] = real;
    audiotestsShadow[0] = null;
  },

  // What the page's AudioContext refuses from here on: every one (`kind` 1), as a browser that finds no output refuses it;
  // one asked for a sample rate alone (2); none, but each context's destination takes no channel (3), as Firefox's does with
  // no audio backend; or none, the browser's own put back (0). Run on the page's thread, where the contexts are made,
  // whether `main` runs there or in a worker.
  $audiotestsContext: [null],
  audiotests_refuse_contexts__deps: ['$audiotestsContext'],
  audiotests_refuse_contexts__proxy: 'sync',
  audiotests_refuse_contexts: (kind) => {
    if (audiotestsContext[0]) globalThis['AudioContext'] = audiotestsContext[0];
    audiotestsContext[0] = null;
    if (kind == 0) return;
    var real = globalThis['AudioContext'];
    audiotestsContext[0] = real;
    globalThis['AudioContext'] = function(options) {
      if (kind == 1 || (options && options['sampleRate'])) throw new DOMException('refused', 'NotSupportedError');
      var made = new real(options);
      if (kind == 3) Object.defineProperty(made['destination'], 'maxChannelCount', {'value': 0});
      return made;
    };
  },

  // The page route's output, read for a case: an AnalyserNode on the newest worklet node the package registered, both
  // channels mixed as the analyser mixes them, keeping its largest window, 32,768 frames (0.68 s at 48 kHz), so a read
  // sees what played since the last one on a page whose frames come up to half a second apart. `audiotests_tapped`
  // reads its newest frame, and `audiotests_scan` which of four values any frame of it holds. 1 once tapped, 0 while
  // there is no node to tap.
  $audiotestsTap: [null],
  audiotests_tap__deps: ['$kamaAudioTable', '$audiotestsTap'],
  audiotests_tap: () => {
    var table = kamaAudioTable();
    var newest = null;
    var at = -1;
    for (var k in table) {
      if (table[k] instanceof AudioWorkletNode && +k > at) { newest = table[k]; at = +k; }
    }
    if (!newest) return 0;
    var a = new AnalyserNode(newest['context'], {'fftSize': 32768});
    newest['connect'](a);
    audiotestsTap[0] = a;
    return 1;
  },
  audiotests_tapped__deps: ['$audiotestsTap'],
  audiotests_tapped: () => {
    var a = audiotestsTap[0];
    if (!a) return NaN;
    var d = new Float32Array(a['fftSize']);
    a['getFloatTimeDomainData'](d);
    return d[d.length - 1];
  },
  // The browser's own clock, for a case's words when the far side's clock stops: the newest worklet node the package
  // registered, its context's state (0 suspended, 1 running, 2 closed, 3 another), its currentTime, its own output
  // timestamp's contextTime and performanceTime, performance.now(), and its baseLatency and outputLatency, as doubles at
  // `out`; -1 first when there is no node. So a red says whose clock stopped: the browser's render, or the far side's
  // posts (RESEARCH.md § 20.2).
  audiotests_browser_clock__deps: ['$kamaAudioTable', '$HEAPF64'],
  audiotests_browser_clock: (out) => {
    var o = out >> 3;
    for (var i = 0; i < 7; i++) HEAPF64[o + i] = 0;
    HEAPF64[o] = -1;
    var table = kamaAudioTable();
    var newest = null;
    var at = -1;
    for (var k in table) {
      if (table[k] instanceof AudioWorkletNode && +k > at) { newest = table[k]; at = +k; }
    }
    if (!newest) return;
    var c = newest['context'];
    var s = c['state'];
    HEAPF64[o] = s == 'suspended' ? 0 : s == 'running' ? 1 : s == 'closed' ? 2 : 3;
    HEAPF64[o + 1] = c['currentTime'];
    var t = c['getOutputTimestamp']();
    HEAPF64[o + 2] = t['contextTime'] || 0;
    HEAPF64[o + 3] = t['performanceTime'] || 0;
    HEAPF64[o + 4] = performance['now']();
    HEAPF64[o + 5] = c['baseLatency'] || 0;
    HEAPF64[o + 6] = c['outputLatency'] || 0;
  },
  audiotests_scan__deps: ['$audiotestsTap'],
  audiotests_scan: (v0, v1, v2, v3) => {
    var a = audiotestsTap[0];
    if (!a) return 0;
    var d = new Float32Array(a['fftSize']);
    a['getFloatTimeDomainData'](d);
    var held = 0;
    for (var i = 0; i < d.length; i++) {
      var x = d[i];
      if (x == v0) held |= 1; else if (x == v1) held |= 2; else if (x == v2) held |= 4; else if (x == v3) held |= 8;
    }
    return held;
  },
});
