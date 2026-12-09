// js/kama_audio_page.js — @kama/audio's page route (decisions 71 to 75; AUD-29 step 2.4's third part), the half of the
// web device a build without -sAUDIO_WORKLET runs, on a page that cannot be isolated: the program's worklet instance
// loaded with the package's processor appended, its node, and the page port's two calls. A file of its own beside
// js/kama_audio_web.js, so each is held to the release build that carries it (tools/closure-names.mjs): the shared
// route's build has none of this, and this file's calls are stubs there.
//
// - **The worklet's instance is the program built again** (decision 74; tests/kama.json's WEB_WORKLET is the template):
//   the page fetches it as bytes, since a SINGLE_FILE build embeds its wasm raw, NULs and all, appends the processor
//   below and loads the two from a Blob URL (decision 75).
// - **One buffer a flush, transferred** (decision 73), the install's samples appended; **one a post** from the far side,
//   handed back with the next flush (decision 72), or on its own once 8 wait.
// - **Every browser name is quoted,** and so is every key of a message the processor reads, since the processor is text
//   Closure never sees.
//
// The page's own record of a device's route, which nothing outside the program reads, and Closure may rename:
// closure-own: outbox posts farMade

addToLibrary({
#if AUDIO_WORKLET
  // The page route's calls, which a build for the shared route never makes.
  kama_audio_webjs_page_begin: (context, module, channels, event, block) => {},
  kama_audio_webjs_page_post: (context, head, bytes, segments, count) => {},
  kama_audio_webjs_page_receive: (context, into, capacity) => 0,
  kama_audio_webjs_page_count: (which) => 0,
#else
  // The page route (decision 71): 2 on a page that has AudioWorklet, 0 on one that has not.
  kama_audio_webjs_supported: () => (typeof AudioWorkletNode != 'undefined' ? 2 : 0),

  // What the page has had from the far sides, every device's alike, for the tests: 0 its posts, 1 the buffers the far
  // sides made for them, the rest being ones the page handed back (decision 72).
  $kamaAudioPageCounts: [0, 0],
  kama_audio_webjs_page_count__deps: ['$kamaAudioPageCounts'],
  kama_audio_webjs_page_count: (which) => kamaAudioPageCounts[which] || 0,

  // The page route's start, on a context made by `make` (decisions 74 and 75): the program's worklet instance fetched
  // from `module` as bytes, the processor appended, loaded from a Blob URL, then the processor's node of `channels`
  // channels to the destination. It calls `event(block, kind, value)` on this thread: 1 once the start has ended, `value`
  // the node's handle, 0 when the context was closed meanwhile; 2 when it failed, the module not loaded or the node not
  // made; 3 with the far side's first rendered frame, the worklet's currentFrame then; 4 when the far side's open was
  // lost. What the page posts before the node is up waits for it, in order, and the processor holds what arrives before
  // its instance is ready (RESEARCH.md § 18.4), so the open is never lost to a race.
  kama_audio_webjs_page_begin__deps: ['$kamaAudioTable', '$kamaAudioRegister', '$kamaAudioProcessor', '$kamaAudioPageCounts',
                                      '$UTF8ToString'],
  kama_audio_webjs_page_begin: (context, module, channels, event, block) => {
    var c = kamaAudioTable()[context];
    var tell = (kind, value) => { {{{ makeDynCall('vpid', 'event') }}}(block, kind, value); };
    var page = {node: null, outbox: [], posts: [], back: [], farMade: 0};
    c['kamaAudioPage'] = page;
    var url = UTF8ToString(module);
    (async () => {
      var answer = await fetch(url);
      if (!answer['ok']) throw new Error(url + ' answered ' + answer['status']);
      var bytes = await answer['arrayBuffer']();
      var src = URL['createObjectURL'](new Blob([bytes, '\n', kamaAudioProcessor()], {'type': 'text/javascript'}));
      try {
        await c['audioWorklet']['addModule'](src);
      } finally {
        URL['revokeObjectURL'](src);
      }
      if (c['kamaAudioClosed']) { tell(1, 0); return; }
      var node = new AudioWorkletNode(c, 'kama-audio-far',
                                      {'numberOfInputs': 0, 'numberOfOutputs': 1, 'outputChannelCount': [channels]});
      node['port']['onmessage'] = (e) => {
        var d = e['data'];
        if (d['p']) {
          page.posts.push(d);
          kamaAudioPageCounts[0]++;
          kamaAudioPageCounts[1] += d['made'] - page.farMade;
          page.farMade = d['made'];
        }
        if (d['first'] !== undefined) tell(3, d['first']);
        if (d['lost']) tell(4, 0);
      };
      node['connect'](c['destination']);
      page.node = node;
      page.outbox.forEach((o) => node['port']['postMessage'](o[0], o[1]));
      page.outbox = [];
      tell(1, kamaAudioRegister(node));
    })()['catch'](() => tell(2, 0));
  },

  // A flush to the far side (decision 73): `bytes` bytes at `head`, then each of the `count` segments' floats at
  // `segments` (audio::PageSegment: a pointer, then an int64), appended, in one buffer transferred, the post buffers the
  // page holds handed back with it (decision 72).
  kama_audio_webjs_page_post__deps: ['$kamaAudioTable', '$readI53FromI64', '$HEAPU8', '$HEAPU32', '$HEAPF32'],
  kama_audio_webjs_page_post: (context, head, bytes, segments, count) => {
    var c = kamaAudioTable()[context];
    var page = c && c['kamaAudioPage'];
    if (!page || c['kamaAudioClosed']) return;
    var floats = 0;
    for (var k = 0; k < count; k++) floats += readI53FromI64(segments + k * 16 + 8);
    var b = new ArrayBuffer(bytes + floats * 4);
    new Uint8Array(b).set(HEAPU8.subarray(head, head + bytes));
    var into = new Float32Array(b, bytes, floats);
    var at = 0;
    for (var k = 0; k < count; k++) {
      var from = HEAPU32[(segments + k * 16) >> 2] >> 2;
      var n = readI53FromI64(segments + k * 16 + 8);
      into.set(HEAPF32.subarray(from, from + n), at);
      at += n;
    }
    var back = page.back;
    page.back = [];
    var message = [{'m': b, 'n': bytes, 'back': back}, [b].concat(back)];
    if (page.node) page.node['port']['postMessage'](message[0], message[1]);
    else page.outbox.push(message);
  },

  // The next post the far side made, copied to `into`, at most `capacity` bytes: its bytes, or 0 when none has come. Its
  // buffer goes back to the far side with the next flush (decision 72), or on its own once 8 wait, so a program that
  // flushes nothing for a while still hands them back.
  kama_audio_webjs_page_receive__deps: ['$kamaAudioTable', '$HEAPU8'],
  kama_audio_webjs_page_receive: (context, into, capacity) => {
    var c = kamaAudioTable()[context];
    var page = c && c['kamaAudioPage'];
    if (!page || !page.posts.length) return 0;
    var d = page.posts.shift();
    var n = Math.min(d['n'], capacity);
    HEAPU8.set(new Uint8Array(d['p'], 0, n), into);
    page.back.push(d['p']);
    if (page.back.length >= 8 && page.node && !c['kamaAudioClosed']) {
      page.node['port']['postMessage']({'back': page.back}, page.back);
      page.back = [];
    }
    return n;
  },

  // The processor, appended to the program's worklet instance at its load (decision 74), which ends
  // `export default createEngine;`, so it calls the factory by that name. One instance a processor, and one host in it,
  // reached by the entry points the package exports (src/farentry.kama); its port is the instance's
  // `Module['kamaAudioFar']`. Lines of a string, which Closure leaves whole: nothing in it is the page's.
  // - A message arrives as {m: a buffer, n: its head's bytes, back: post buffers handed back}; its head is copied into
  //   the host's inbox and delivered by its number, and a flush the far side took is kept by it until released.
  // - A post is copied into a buffer the page handed back, or a new one, and transferred as {p, n, made}.
  // - Each quantum fills the instance's planar block, then the output, once the far side renders; before, the browser's
  //   own silence. The first quantum it renders posts {first: currentFrame}, which places its frames (decision 58).
  // A function answering the text, since emscripten takes a library entry that is a string as code.
  $kamaAudioProcessor: () => [
    "registerProcessor('kama-audio-far', class extends AudioWorkletProcessor {",
    "  constructor() {",
    "    super();",
    "    this.m = null; this.h = 0; this.q = []; this.seq = 0; this.kept = new Map(); this.spare = []; this.made = 0;",
    "    this.out = 0; this.room = 0; this.first = false;",
    "    this.port.onmessage = (e) => { if (this.m) this.take(e.data); else this.q.push(e.data); };",
    "    const lost = () => { this.port.postMessage({lost: 1}); };",
    "    const port = {",
    "      copy: (n, at, into, floats) => {",
    "        const k = this.kept.get(n);",
    "        if (k) this.m.HEAPF32.set(new Float32Array(k.b, k.n + at * 4, floats), into >> 2);",
    "      },",
    "      release: (n) => { this.kept.delete(n); },",
    "      post: (bytes, count) => { this.post(bytes, count); },",
    "    };",
    "    let made;",
    "    try { made = createEngine({kamaAudioFar: port}); } catch (e) { lost(); return; }",
    "    Promise.resolve(made).then((m) => {",
    "      this.m = m;",
    "      this.h = m._kamaaudio_far_make();",
    "      if (!this.h) { lost(); return; }",
    "      const waiting = this.q;",
    "      this.q = [];",
    "      for (const d of waiting) this.take(d);",
    "    }, lost);",
    "  }",
    "  take(d) {",
    "    if (!this.h) return;",
    "    if (d.back) for (const b of d.back) if (this.spare.length < 32) this.spare.push(b);",
    "    const b = d.m;",
    "    if (!b) return;",
    "    const m = this.m, n = d.n;",
    "    const inbox = m._kamaaudio_far_inbox(this.h), room = m._kamaaudio_far_inbox_bytes(this.h);",
    "    m.HEAPU8.set(new Uint8Array(b, 0, Math.min(n, room)), inbox);",
    "    const seq = ++this.seq;",
    "    const r = m._kamaaudio_far_deliver(this.h, seq, n);",
    "    if (r == 2) this.kept.set(seq, {b: b, n: n});",
    "    else if (r == 1) this.port.postMessage({lost: 1});",
    "  }",
    "  post(bytes, count) {",
    "    let b = null;",
    "    for (let i = 0; i < this.spare.length; i++) {",
    "      if (this.spare[i].byteLength >= count) { b = this.spare.splice(i, 1)[0]; break; }",
    "    }",
    "    if (!b) {",
    "      let size = 1024;",
    "      while (size < count) size *= 2;",
    "      b = new ArrayBuffer(size);",
    "      this.made++;",
    "    }",
    "    new Uint8Array(b, 0, count).set(this.m.HEAPU8.subarray(bytes, bytes + count));",
    "    this.port.postMessage({p: b, n: count, made: this.made}, [b]);",
    "  }",
    "  process(inputs, outputs) {",
    "    const o = outputs[0], ch = o.length;",
    "    if (!this.h || !ch) return true;",
    "    const m = this.m, fr = o[0].length, want = ch * fr * 4;",
    "    if (this.room < want) {",
    "      if (this.out) m._free(this.out);",
    "      this.out = m._malloc(want);",
    "      this.room = this.out ? want : 0;",
    "      if (!this.out) return true;",
    "    }",
    "    if (m._kamaaudio_far_fill(this.h, this.out, ch, fr)) {",
    "      if (!this.first) { this.first = true; this.port.postMessage({first: currentFrame}); }",
    "      const f = m.HEAPF32, at = this.out >> 2;",
    "      for (let c = 0; c < ch; c++) o[c].set(f.subarray(at + c * fr, at + (c + 1) * fr));",
    "    }",
    "    return true;",
    "  }",
    "});",
  ].join('\n'),
#endif
});
