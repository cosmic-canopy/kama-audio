// js/kama_audio_page.js — @kama/audio's page route (decisions 71 to 75; AUD-29 step 2.4's third part), the half of the
// web device a build without -sAUDIO_WORKLET runs, on a page that cannot be isolated: the program's worklet instance
// loaded with the package's processor appended, its node, and the page port's two calls. A file of its own beside
// js/kama_audio_web.js, so each is held to the release build that carries it (tools/closure-names.mjs): the shared
// route's build has none of this, and this file's calls are stubs there.
//
// - **The worklet's instance is the program built again** (decision 74), for the package's own target,
//   AUDIO_WORKLET_INSTANCE, which the program adopts (tests/kama.json does):
//   the page fetches it as bytes, since a SINGLE_FILE build embeds its wasm raw, NULs and all, appends the processor
//   below and loads the two from a Blob URL (decision 75).
// - **One buffer a flush, transferred** (decision 73), the install's samples appended; **one a post** from the far side,
//   in a buffer of the processor's pool, handed back at the end of the read that read it (decisions 72 and 81).
// - **Every browser name is quoted,** and so is every key of a message the processor reads, since the processor is text
//   Closure never sees.
//
// The page's own record of a device's route, which nothing outside the program reads, and Closure may rename:
// closure-own: outbox posts farMade readAt

addToLibrary({
  // The far side's port in the worklet's instance (decisions 73 and 74), linked only into a build for the package's
  // target AUDIO_WORKLET_INSTANCE, the one that carries src/farentry.kama: the processor's, which it hands the instance it
  // makes as `Module['kamaAudioFar']`. The instance's memory is read and written here alone, so the program exports
  // neither its heap nor an allocator: the processor answers views of its messages, and is handed views of the
  // instance's memory, each good for the call. Each argument is an int32, a double or a pointer, the C seam
  // (csrc/kama_audio_far.c) having converted every int64.
  kama_audio_farjs_head__deps: ['$HEAPU8'],
  kama_audio_farjs_head: (message, into, bytes) => {
    var head = Module['kamaAudioFar']['head'](message);
    if (head) HEAPU8.set(head.subarray(0, bytes), into);
  },
  kama_audio_farjs_copy__deps: ['$HEAPF32'],
  kama_audio_farjs_copy: (message, at, into, floats) => {
    var samples = Module['kamaAudioFar']['samples'](message, at, floats);
    if (samples) HEAPF32.set(samples, into >> 2);
  },
  kama_audio_farjs_release: (message) => Module['kamaAudioFar']['release'](message),
  kama_audio_farjs_post__deps: ['$HEAPU8'],
  kama_audio_farjs_post: (bytes, count) => Module['kamaAudioFar']['post'](HEAPU8.subarray(bytes, bytes + count)),
  kama_audio_farjs_ready: () => (Module['kamaAudioFar']['ready']() ? 1 : 0),
  kama_audio_farjs_out__deps: ['$HEAPF32'],
  kama_audio_farjs_out: (block, channels, frames) => {
    var far = Module['kamaAudioFar'], at = block >> 2;
    for (var c = 0; c < channels; c++) far['out'](c, HEAPF32.subarray(at + c * frames, at + (c + 1) * frames));
  },

#if AUDIO_WORKLET
  // The page route's calls, which a build for the shared route never makes.
  kama_audio_webjs_page_begin: (context, module, channels, event, block) => {},
  kama_audio_webjs_page_post: (context, head, bytes, segments, count) => {},
  kama_audio_webjs_page_receive: (context, into, capacity) => 0,
  kama_audio_webjs_page_newest: (context, at) => -1,
  kama_audio_webjs_page_count: (which) => 0,
#else
  // The page route (decision 71): 2 on a page that has AudioWorklet, 0 on one that has not.
  kama_audio_webjs_supported: () => (typeof AudioWorkletNode != 'undefined' ? 2 : 0),

  // What the page has had from the far sides, every device's alike, for the tests: 0 its posts, 1 the buffers the far
  // sides made for them, the rest being ones the page handed back (decision 72); and of the device begun last, 2 the
  // longest the page went between two reads of its posts, in milliseconds, 3 the most posts waiting at a read, and 4
  // how it was lost: 0 not, 1 its processor threw (the node's processorerror), and as the processor posts it, 2 its
  // instance was not made, 3 its instance has no far side, 4 its far side was not made, 5 its open found no room, 6 its
  // instance waited at its start (decision 95). So a case that finds the far side's clock stopped says whether it was
  // lost, and how (RESEARCH.md § 20.2).
  $kamaAudioPageCounts: [0, 0, 0, 0, 0],
  kama_audio_webjs_page_count__deps: ['$kamaAudioPageCounts'],
  kama_audio_webjs_page_count: (which) => kamaAudioPageCounts[which] || 0,

  // The page route's start, on a context made by `make` (decisions 74 and 75): the program's worklet instance fetched
  // from `module` as bytes, the processor appended, loaded from a Blob URL, then the processor's node of `channels`
  // channels to the destination. It calls `event(block, kind, value)` on this thread: 1 once the start has ended, `value`
  // the node's handle, which the seam lets go with the context, a close having come meanwhile or not; 2 when it failed,
  // the module not loaded, which a page that is not JS is not either, or the node not made; 3 with the far side's first
  // rendered frame, the worklet's currentFrame then; 4 when the far side was lost: its open, or its processor threw,
  // which the browser reports as the node's processorerror and after which the node renders only silence. What the page
  // posts before the node is up waits for it, in order, and the processor holds what arrives before its instance is
  // ready (RESEARCH.md § 18.4), so the open is never lost to a race.
  kama_audio_webjs_page_begin__deps: ['$kamaAudioTable', '$kamaAudioRegister', '$kamaAudioProcessor', '$kamaAudioPageCounts',
                                      '$UTF8ToString'],
  kama_audio_webjs_page_begin: (context, module, channels, event, block) => {
    var c = kamaAudioTable()[context];
    var tell = (kind, value) => { {{{ makeDynCall('vpid', 'event') }}}(block, kind, value); };
    var page = {node: null, outbox: [], posts: [], back: [], farMade: 0, readAt: -1};
    c['kamaAudioPage'] = page;
    kamaAudioPageCounts[2] = 0;
    kamaAudioPageCounts[3] = 0;
    kamaAudioPageCounts[4] = 0;
    var url = UTF8ToString(module);
    (async () => {
      var answer = await fetch(url);
      var bytes = await answer['arrayBuffer']();
      var src = URL['createObjectURL'](new Blob([bytes, '\n', kamaAudioProcessor()], {'type': 'text/javascript'}));
      try {
        await c['audioWorklet']['addModule'](src);
      } finally {
        URL['revokeObjectURL'](src);
      }
      var node = new AudioWorkletNode(c, 'kama-audio-far',
                                      {'numberOfInputs': 0, 'numberOfOutputs': 1, 'outputChannelCount': [channels],
                                       'processorOptions': {'frames': c['renderQuantumSize'] || 128}});
      node['port']['onmessage'] = (e) => {
        var d = e['data'];
        if (d['p']) {
          page.posts.push(d);
          kamaAudioPageCounts[0]++;
          kamaAudioPageCounts[1] += d['made'] - page.farMade;
          page.farMade = d['made'];
        }
        if (d['placed'] !== undefined) tell(3, d['placed']);
        if (d['lost']) {
          kamaAudioPageCounts[4] = d['lost'];
          tell(4, 0);
        }
      };
      node['onprocessorerror'] = () => {
        kamaAudioPageCounts[4] = 1;
        tell(4, 0);
      };
      node['connect'](c['destination']);
      page.node = node;
      page.outbox.forEach((o) => node['port']['postMessage'](o[0], o[1]));
      page.outbox = [];
      tell(1, kamaAudioRegister(node));
    })()['catch'](() => tell(2, 0));
  },

  // A flush to the far side (decision 73): `bytes` bytes at `head`, then each of the `count` segments' floats at
  // `segments` (audio::PageSegment: a pointer, then an int64), appended, in one buffer transferred.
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
    var message = [{'m': b, 'n': bytes}, [b]];
    if (page.node) page.node['port']['postMessage'](message[0], message[1]);
    else page.outbox.push(message);
  },

  // The next post the far side made, copied to `into`, at most `capacity` bytes: its bytes, or 0 when none is left. The
  // program reads until 0, and that call ends the read: every buffer it read goes back to the far side in one message
  // (decision 81), the processor holding its posts while its pool is all at the page.
  kama_audio_webjs_page_receive__deps: ['$kamaAudioTable', '$HEAPU8'],
  kama_audio_webjs_page_receive: (context, into, capacity) => {
    var c = kamaAudioTable()[context];
    var page = c && c['kamaAudioPage'];
    if (!page) return 0;
    var now = performance['now']();
    if (page.readAt >= 0) kamaAudioPageCounts[2] = Math.max(kamaAudioPageCounts[2], now - page.readAt);
    page.readAt = now;
    kamaAudioPageCounts[3] = Math.max(kamaAudioPageCounts[3], page.posts.length);
    if (!page.posts.length) {
      if (page.back.length && page.node && !c['kamaAudioClosed']) {
        page.node['port']['postMessage']({'back': page.back}, page.back);
        page.back = [];
      }
      return 0;
    }
    var d = page.posts.shift();
    var n = Math.min(d['n'], capacity);
    HEAPU8.set(new Uint8Array(d['p'], 0, n), into);
    page.back.push(d['p']);
    return n;
  },

  // The count at byte `at` of the newest post not yet read, or -1 when none waits (decision 137): a look, so the post
  // waits on for the next read, and no buffer goes back.
  kama_audio_webjs_page_newest__deps: ['$kamaAudioTable'],
  kama_audio_webjs_page_newest: (context, at) => {
    var c = kamaAudioTable()[context];
    var page = c && c['kamaAudioPage'];
    if (!page || !page.posts.length) return -1;
    return Number(new DataView(page.posts[page.posts.length - 1]['p'])['getBigInt64'](at, true));
  },

  // The processor, appended to the program's worklet instance at its load (decision 74), which ends
  // `export default createEngine;`, so it calls the factory by that name. One instance a processor, and one far side in
  // it, reached by the entry points the package's target AUDIO_WORKLET_INSTANCE builds into it (src/farentry.kama); its port is
  // the instance's `Module['kamaAudioFar']`, and the instance's memory is the far port's to reach, never the processor's.
  // Lines of a string, which Closure leaves whole: nothing in it is the page's.
  // - An instance built without the flag has no far side: the processor says so in the console and reports the open
  //   lost, so the device closes rather than waiting on a far side that cannot come.
  // - An instance that waits at its start, adding a run dependency, waits on what a worklet cannot give it: an instance
  //   packing the program's files does, emscripten's data loader waiting on a file a worklet cannot fetch, and in a
  //   release build never starts (KAUD-21). The processor says so in the console and reports the open lost at once
  //   (decision 95): an instance must start from its own bytes, as SINGLE_FILE builds it (decision 75).
  // - A message arrives as a flush, {m: a buffer, n: its head's bytes}, kept by its number while it is delivered, and
  //   after, until released, when the far side took it; or as the post buffers a read handed back, {back}.
  // - A post goes into a buffer of its pool, 32 made with the processor, never in a quantum, and is transferred as
  //   {p, n, made}; the far side asks first whether one is in hand, and holds its post when none is (decision 81). A post
  //   larger than every buffer in hand replaces one with a new one, a power of two from 1 KiB, the only buffer made after.
  // - Each quantum is filled once the far side renders, into the far side's block, then the output; before, the
  //   browser's own silence. The block is made for the node's channels and the context's quantum, which the page
  //   passes as the device sizes its own (renderQuantumSize where the browser gives one, else 128). Each quantum it
  //   renders reads currentFrame, and posts {placed}, the greatest of it less the frames rendered before, each time that
  //   rises: it places the far side's frames on the context's clock (decisions 58 and 125), and a read Chromium left
  //   behind only lowers it.
  // A function answering the text, since emscripten takes a library entry that is a string as code.
  $kamaAudioProcessor: () => [
    "registerProcessor('kama-audio-far', class extends AudioWorkletProcessor {",
    "  constructor(options) {",
    "    super();",
    "    this.m = null; this.h = 0; this.q = []; this.seq = 0; this.kept = new Map(); this.spare = []; this.made = 0;",
    "    while (this.made < 32) { this.spare.push(new ArrayBuffer(1024)); this.made++; }",
    "    this.o = null; this.placed = -1; this.rendered = 0;",
    "    const channels = options.outputChannelCount[0], frames = options.processorOptions.frames;",
    "    this.port.onmessage = (e) => { if (this.m) this.take(e.data); else this.q.push(e.data); };",
    "    const lost = (why) => { this.port.postMessage({lost: why}); };",
    "    const port = {",
    "      head: (n) => { const k = this.kept.get(n); return k ? new Uint8Array(k.b, 0, k.n) : null; },",
    "      samples: (n, at, floats) => {",
    "        const k = this.kept.get(n);",
    "        return k ? new Float32Array(k.b, k.n + at * 4, floats) : null;",
    "      },",
    "      release: (n) => { this.kept.delete(n); },",
    "      post: (bytes) => { this.post(bytes); },",
    "      ready: () => this.spare.length > 0,",
    "      out: (c, frames) => { this.o[c].set(frames); },",
    "    };",
    "    let stuck = false;",
    "    const waits = (n) => {",
    "      if (n < 1 || stuck) return;",
    "      stuck = true;",
    "      console.error('@kama/audio: the worklet instance waits at its start, as one packing the program files does, which a worklet cannot fetch; build it with none');",
    "      lost(6);",
    "    };",
    "    new Promise((ok) => ok(createEngine({kamaAudioFar: port, monitorRunDependencies: waits}))).then((m) => {",
    "      if (stuck) return;",
    "      if (typeof m._kamaaudio_far_make != 'function') {",
    "        console.error('@kama/audio: the worklet instance has no far side; build it with --target AUDIO_WORKLET_INSTANCE, adopted from @kama/audio');",
    "        lost(3);",
    "        return;",
    "      }",
    "      this.m = m;",
    "      this.h = m._kamaaudio_far_make(channels, frames);",
    "      if (!this.h) { lost(4); return; }",
    "      const waiting = this.q;",
    "      this.q = [];",
    "      for (const d of waiting) this.take(d);",
    "    }, () => lost(2));",
    "  }",
    "  take(d) {",
    "    if (!this.h) return;",
    "    if (d.back) for (const b of d.back) this.spare.push(b);",
    "    if (!d.m) return;",
    "    const seq = ++this.seq;",
    "    this.kept.set(seq, {b: d.m, n: d.n});",
    "    const r = this.m._kamaaudio_far_deliver(this.h, seq, d.n);",
    "    if (r != 2) this.kept.delete(seq);",
    "    if (r == 1) this.port.postMessage({lost: 5});",
    "  }",
    "  post(bytes) {",
    "    const count = bytes.length;",
    "    let b = null;",
    "    for (let i = 0; i < this.spare.length; i++) {",
    "      if (this.spare[i].byteLength >= count) { b = this.spare.splice(i, 1)[0]; break; }",
    "    }",
    "    if (!b) {",
    "      this.spare.pop();",
    "      let size = 1024;",
    "      while (size < count) size *= 2;",
    "      b = new ArrayBuffer(size);",
    "      this.made++;",
    "    }",
    "    new Uint8Array(b, 0, count).set(bytes);",
    "    this.port.postMessage({p: b, n: count, made: this.made}, [b]);",
    "  }",
    "  process(inputs, outputs) {",
    "    const o = outputs[0];",
    "    if (!this.h || !o.length) return true;",
    "    this.o = o;",
    "    if (this.m._kamaaudio_far_fill(this.h, o.length, o[0].length)) {",
    "      const seen = currentFrame - this.rendered;",
    "      if (seen > this.placed) { this.placed = seen; this.port.postMessage({placed: seen}); }",
    "      this.rendered += o[0].length;",
    "    }",
    "    return true;",
    "  }",
    "});",
  ].join('\n'),
#endif
});
