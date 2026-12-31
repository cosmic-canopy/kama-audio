// examples/bench's page bridge (csrc/bench.h): the program's half of the page web/shell.html draws. The page's own
// script is no part of the program's JS, so Closure never reads it: it is `window.benchPage`, each of its functions
// named in quotes here.
//
// - `bench_url` makes a Blob URL of a packed file, once, and answers its length, -1 when nothing is packed there: the
//   page route's worklet instance is loaded from it, as the package's tests load theirs (decision 75).
addToLibrary({
  bench_name__deps: ['$UTF8ToString'],
  bench_name: (name) => { window['benchPage']['name'](UTF8ToString(name)); },
  bench_next__deps: ['$HEAPF64'],
  bench_next: (out) => {
    var act = window['benchPage']['next']();
    if (!act) return 0;
    for (var i = 0; i < 4; i++) HEAPF64[(out >> 3) + i] = act[i];
    return 1;
  },
  bench_show__deps: ['$HEAPF64'],
  bench_show: (state, count) => {
    window['benchPage']['show'](Array.from(HEAPF64.subarray(state >> 3, (state >> 3) + count)));
  },
  bench_act: (kind, index, a, b) => window['benchPage']['act'](kind, index, a, b) ? 1 : 0,
  bench_shown__deps: ['$HEAPF64'],
  bench_shown: (index, out) => {
    var said = window['benchPage']['shown'](index);
    if (!said) return 0;
    for (var i = 0; i < 6; i++) HEAPF64[(out >> 3) + i] = said[i];
    return window['benchPage']['wrote']() ? 1 : 2;
  },
  bench_say__deps: ['$UTF8ToString'],
  bench_say: (text) => { window['benchPage']['say'](UTF8ToString(text)); },
  $benchUrls: {},
  bench_url__deps: ['$benchUrls', '$UTF8ToString', '$stringToUTF8', '$lengthBytesUTF8', '$FS'],
  bench_url: (path, out, capacity) => {
    var source = UTF8ToString(path);
    var url = benchUrls[source];
    if (!url) {
      var bytes;
      try { bytes = FS.readFile(source); } catch (e) { return -1; }
      url = URL['createObjectURL'](new Blob([bytes], {'type': 'text/javascript'}));
      benchUrls[source] = url;
    }
    if (capacity > 0) stringToUTF8(url, out, capacity);
    return lengthBytesUTF8(url);
  },
});
