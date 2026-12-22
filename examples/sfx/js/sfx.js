// examples/sfx's page side for `sfx live` on the web (AGENTS.audio.md decisions 89, 92 and 111): the scene's output
// recorded by an AudioWorkletNode of the page's own, fed by the newest worklet node the package registered. The package
// gains no hook: this reads its node table, `$kamaAudioTable`, from its own page JS. A stopgap until the examples'
// harness is one library (src/golden.kama).
//
// - `sfx_tap` puts the recorder on: a processor of the page's own, `sfx-recorder`, its module a Blob URL, which posts
//   each quantum it is fed, both channels, with its own count of the frames it was fed before. So every frame the
//   package's node renders is read once, in the order the browser rendered them, however long the page's own thread
//   stalls and however long the silence; an AnalyserNode's window, 32,768 frames at the most, is placed by what it
//   holds, and one that holds only silence where it overlaps the last cannot be. 1 once its first quantum has come, 0
//   before, -1 when the browser refused it.
//   - The count is the processor's own, not the worklet's `currentFrame`: Chromium sets that at each quantum's end
//     only when it takes the graph's lock at a try (BaseAudioContext::UpdateWorkletGlobalScopeOnRenderingThread), so
//     a quantum rendered while the page's thread holds the lock is labelled as the one before.
//   - Each post also carries how many quanta would have been labelled early (AUD-52, decision 125): those whose
//     `currentFrame` less the recorder's count fell below the greatest that difference reached before them, the quanta
//     fed, and how far the first fell below the greatest at the end. `sfx_lagged` reads them, as of the newest post.
//   - The recorder has an output, silent, connected to the destination, so the destination pulls it with the graph
//     each quantum. A node with no output connected is one of Chromium's automatic pull nodes, processed after the
//     graph only when their list's lock is taken at a try (DeferredTaskHandler::ProcessAutomaticPullNodes), so a
//     quantum can pass it by.
// - `sfx_read` copies the oldest quantum that came into `left` and `right`, `capacity` floats each, writes the
//   recorder's count of the frames before it at `frame`, and answers its frames, 0 when none came.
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
  $sfxTap: {'state': 0, 'queue': []},
  sfx_tap__deps: ['$kamaAudioTable', '$sfxTap'],
  sfx_tap: () => {
    if (sfxTap['state'] === 3) return 1;
    if (sfxTap['state'] < 0) return -1;
    if (sfxTap['state'] !== 0) return 0;
    var table = kamaAudioTable();
    var newest = null;
    var at = -1;
    for (var k in table) {
      if (table[k] instanceof AudioWorkletNode && +k > at) { newest = table[k]; at = +k; }
    }
    if (!newest) return 0;
    var context = newest['context'];
    // The processor runs in the worklet's scope, so it is text here, as it is written: Closure reads none of it.
    var code = "registerProcessor('sfx-recorder', class extends AudioWorkletProcessor {" +
      " constructor() { super(); this.fed = 0; this.quanta = 0; this.behind = 0; this.most = 0; this.first = 0; }" +
      " process(inputs) {" +
      " var i = inputs[0];" +
      " var n = i.length > 0 ? i[0].length : 128;" +
      " var l = new Float32Array(n);" +
      " var r = new Float32Array(n);" +
      " if (i.length > 0) { l.set(i[0]); r.set(i.length > 1 ? i[1] : i[0]); }" +
      " var at = currentFrame - this.fed;" +
      " if (this.quanta === 0) { this.first = at; this.most = at; } else if (at < this.most) this.behind++; else this.most = at;" +
      " this.quanta++;" +
      " this.port.postMessage({f: this.fed, l: l, r: r, b: this.behind, q: this.quanta, g: this.most - this.first}," +
      " [l.buffer, r.buffer]);" +
      " this.fed += n;" +
      " return true;" +
      " } });";
    var url = URL['createObjectURL'](new Blob([code], {'type': 'text/javascript'}));
    sfxTap['state'] = 1;
    context['audioWorklet']['addModule'](url)['then'](() => {
      var node = new AudioWorkletNode(context, 'sfx-recorder', {
        'numberOfInputs': 1, 'numberOfOutputs': 1, 'outputChannelCount': [1],
        'channelCount': 2, 'channelCountMode': 'explicit', 'channelInterpretation': 'speakers',
      });
      node['port']['onmessage'] = (e) => {
        var d = e['data'];
        sfxTap['lag'] = [d['b'], d['q'], d['g']];
        sfxTap['queue'].push(d);
        if (sfxTap['state'] === 2) sfxTap['state'] = 3;
      };
      newest['connect'](node);
      node['connect'](context['destination']);
      sfxTap['node'] = node;
      sfxTap['state'] = 2;
    }, () => { sfxTap['state'] = -1; });
    return 0;
  },
  // The recorder's labels that would have lagged, as of its newest post: the quanta whose `currentFrame` fell behind its
  // count, the quanta fed, and the frames its first read fell behind the greatest, as three doubles at `out`.
  sfx_lagged__deps: ['$sfxTap', '$HEAPF64'],
  sfx_lagged: (out) => {
    var l = sfxTap['lag'] || [0, 0, 0];
    for (var i = 0; i < 3; i++) HEAPF64[(out >> 3) + i] = l[i];
  },
  sfx_read__deps: ['$sfxTap', '$HEAPF32', '$HEAPF64'],
  sfx_read: (left, right, capacity, frame) => {
    var q = sfxTap['queue'];
    if (!q.length || q[0]['l'].length > capacity) return 0;
    var m = q.shift();
    HEAPF32.set(m['l'], left >> 2);
    HEAPF32.set(m['r'], right >> 2);
    HEAPF64[frame >> 3] = m['f'];
    return m['l'].length;
  },
});
