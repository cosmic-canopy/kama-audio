// js/kama_audio_web.js — @kama/audio's page half of the web device, audio::WebAudioDevice (decisions 12, 15, 53, 63, 66
// to 68 and 71 to 75): the page's AudioContext, and on the shared route the Wasm Audio Worklet's thread, processor and
// node; the page route's own calls are js/kama_audio_page.js's. The C seam (csrc/kama_audio_web.c) calls these, and the
// worklet instance's entry points the far side's port; nothing else does.
//
// - **The build chooses the route** (decision 71), by -sAUDIO_WORKLET, which the program sets, never the package
//   (decision 12, KAUD-5: emSettings take no gate): with it the shared route, emscripten's worklet functions, which exist
//   only with it; without it the page route, on a page that has AudioWorklet, the processor loaded from the program's
//   instance (decision 74). The calls of the route a build has not are stubs.
// - **The page's audio objects** are emscripten's table on the shared route, whose worklet functions take its handles,
//   and a table of the package's own on the page route, where emscripten's Web Audio library is not linked.
// - **Every argument is an int32, a double or a pointer:** an int64 reaches JS as a BigInt, so the seam converts.
// - **Every browser name is quoted,** so Closure keeps it in a release build (tools/closure-names.mjs holds it).
// - **Where `main` runs in a worker** (step 2.2, decision 63), every call that acts on the page goes there through
//   emscripten's synchronous proxy (`__proxy: 'sync'`): a call made on the page runs there at once, and one made from
//   `main`'s worker waits for it. The reads (`state`, `timestamp`, `stats`) are never proxied: there, the page publishes
//   them once each animation frame through `watch`, and the program's thread reads the latest without waiting.

addToLibrary({
  // The far side's port in the worklet's instance (decisions 73 and 74), in every build, since the package exports its
  // entry points into each: the processor's, which it hands the instance it makes as `Module['kamaAudioFar']`
  // (`$kamaAudioProcessor`). Each is a double or a pointer, the seam having converted every int64.
  kama_audio_farjs_copy: (message, at, into, floats) => Module['kamaAudioFar']['copy'](message, at, into, floats),
  kama_audio_farjs_release: (message) => Module['kamaAudioFar']['release'](message),
  kama_audio_farjs_post: (bytes, count) => Module['kamaAudioFar']['post'](bytes, count),

  // The page's audio objects, by handle: emscripten's table on the shared route, whose worklet functions take its handles,
  // and the package's own on the page route.
#if AUDIO_WORKLET
  $kamaAudioTable__deps: ['$emAudio'],
  $kamaAudioTable: () => emAudio,
  $kamaAudioRegister__deps: ['$emscriptenRegisterAudioObject'],
  $kamaAudioRegister: (object) => emscriptenRegisterAudioObject(object),
#else
  $kamaAudioObjects: {},
  $kamaAudioCounter: 0,
  $kamaAudioTable__deps: ['$kamaAudioObjects'],
  $kamaAudioTable: () => kamaAudioObjects,
  $kamaAudioRegister__deps: ['$kamaAudioObjects', '$kamaAudioCounter'],
  $kamaAudioRegister: (object) => {
    kamaAudioObjects[++kamaAudioCounter] = object;
    return kamaAudioCounter;
  },
#endif

  // Makes the page's AudioContext, suspended at once, and registers it: `rate` 0 for the page's own, `hint` 0 to 2 for
  // Web Audio's latency categories and 3 for `seconds`, `period` as its renderSizeHint (a request only: a browser that
  // refuses it is asked again without it), and `channels` set on its destination. Writes its rate, its quantum
  // (renderQuantumSize where the browser gives one, else 128) and its destination's most channels as doubles at `out`.
  // Answers its handle, 0 when the page refuses the rate or the hint, or -1 when the destination has fewer channels.
  kama_audio_webjs_make__proxy: 'sync',
  kama_audio_webjs_make__deps: ['$kamaAudioRegister', '$HEAPF64', '$kamaAudioContexts'],
  kama_audio_webjs_make: (rate, hint, seconds, period, channels, out) => {
    var categories = ['interactive', 'balanced', 'playback'];
    var options = {'latencyHint': categories[hint]};
    if (hint == 3) options['latencyHint'] = seconds;
    if (rate > 0) options['sampleRate'] = rate;
    var context;
    try {
      context = new AudioContext(Object.assign({'renderSizeHint': period}, options));
    } catch (e) {
      try { context = new AudioContext(options); } catch (e2) { return 0; }
    }
    var o = out >> 3;
    var most = context['destination']['maxChannelCount'];
    HEAPF64[o] = context['sampleRate'];
    HEAPF64[o + 1] = context['renderQuantumSize'] || 128;
    HEAPF64[o + 2] = most;
    if (channels > most) {
      context['close']()['catch'](() => {});
      return -1;
    }
    context['destination']['channelCount'] = channels;
    context['suspend']()['catch'](() => {});
    context['kamaAudioHint'] = options['latencyHint'];
    kamaAudioContexts.push(context);
    return kamaAudioRegister(context);
  },

  // The latencyHint a context was made with, for the tests: its category's index (0 to 2), or 3 and the seconds, as
  // doubles at `out`; -1 for no context.
  kama_audio_webjs_hint__proxy: 'sync',
  kama_audio_webjs_hint__deps: ['$kamaAudioTable', '$HEAPF64'],
  kama_audio_webjs_hint: (context, out) => {
    var c = kamaAudioTable()[context];
    var o = out >> 3;
    HEAPF64[o] = -1;
    HEAPF64[o + 1] = 0;
    if (!c) return;
    var h = c['kamaAudioHint'];
    if (typeof h == 'number') {
      HEAPF64[o] = 3;
      HEAPF64[o + 1] = h;
    } else {
      HEAPF64[o] = ['interactive', 'balanced', 'playback'].indexOf(h);
    }
  },

  // Closes and forgets a context that never ran: an open refused after the context was made.
  kama_audio_webjs_forget__proxy: 'sync',
  kama_audio_webjs_forget__deps: ['$kamaAudioTable'],
  kama_audio_webjs_forget: (context) => {
    var c = kamaAudioTable()[context];
    if (!c) return;
    delete kamaAudioTable()[context];
    c['kamaAudioClosed'] = true;
    c['close']()['catch'](() => {});
  },

  kama_audio_webjs_resume__proxy: 'sync',
  kama_audio_webjs_resume__deps: ['$kamaAudioTable'],
  kama_audio_webjs_resume: (context) => {
    var c = kamaAudioTable()[context];
    if (c) c['resume']()['catch'](() => {});
  },
  // The first gesture's unlock (decision 70): a one-shot listener on the document, in the capture phase, for the first
  // pointerdown, keydown or touchend. A resume() asked for before the page's first gesture stays pending after it in
  // Chrome and Firefox (RESEARCH.md § 7.2); one called inside the gesture's handler starts the context, and after it a
  // later resume() does too. So the handler resumes the context if its device is started then, as the control block's
  // `wanted` (its address) says. A close removes the listener, in the same synchronous call that marks it closed, so it
  // never runs for a closed context. It is in the capture phase, so a page that stops a gesture's propagation (a game's
  // own input) still unlocks.
  kama_audio_webjs_unlock__proxy: 'sync',
  kama_audio_webjs_unlock__deps: ['$kamaAudioTable', '$HEAP32'],
  kama_audio_webjs_unlock: (context, wanted) => {
    var c = kamaAudioTable()[context];
    if (!c) return;
    var types = ['pointerdown', 'keydown', 'touchend'];
    var off = () => types.forEach((t) => document['removeEventListener'](t, on, true));
    var on = () => {
      off();
      if (Atomics.load(HEAP32, wanted >> 2)) c['resume']()['catch'](() => {});
    };
    types.forEach((t) => document['addEventListener'](t, on, true));
    c['kamaAudioUnlock'] = off;
  },

  kama_audio_webjs_suspend__proxy: 'sync',
  kama_audio_webjs_suspend__deps: ['$kamaAudioTable'],
  kama_audio_webjs_suspend: (context) => {
    var c = kamaAudioTable()[context];
    if (c) c['suspend']()['catch'](() => {});
  },

  // Closes the context and calls `settle(block)` once the page has (decision 66). The context stays registered: the start's
  // steps reach it through emscripten's table until they end, and the seam releases it then.
  kama_audio_webjs_close__proxy: 'sync',
  kama_audio_webjs_close__deps: ['$kamaAudioTable'],
  kama_audio_webjs_close: (context, settle, block) => {
    var c = kamaAudioTable()[context];
    var done = () => { {{{ makeDynCall('vp', 'settle') }}}(block); };
    if (!c) { done(); return; }
    c['kamaAudioClosed'] = true;
    if (c['kamaAudioUnlock']) c['kamaAudioUnlock']();
    c['close']().then(done, done);
  },

  // Forgets a closed context and its node, once its start has ended too.
  kama_audio_webjs_release__proxy: 'sync',
  kama_audio_webjs_release__deps: ['$kamaAudioTable'],
  kama_audio_webjs_release: (context, node) => {
    delete kamaAudioTable()[context];
    if (node) delete kamaAudioTable()[node];
  },

  // The context's state: 0 suspended or interrupted, 1 running, 2 closed or gone.
  kama_audio_webjs_state__deps: ['$kamaAudioTable'],
  kama_audio_webjs_state: (context) => {
    var c = kamaAudioTable()[context];
    if (!c) return 2;
    var s = c['state'];
    return s == 'running' ? 1 : s == 'closed' ? 2 : 0;
  },

  // What only the page can read of when a frame is heard (decision 63), as doubles at `out`: the output timestamp's
  // contextTime and performanceTime, the page's performance.now() and emscripten_get_now() read with it, outputLatency,
  // and the sample rate; the rate -1 for no context.
  kama_audio_webjs_timestamp__deps: ['$kamaAudioTable', '$HEAPF64', 'emscripten_get_now'],
  kama_audio_webjs_timestamp: (context, out) => {
    var c = kamaAudioTable()[context];
    var o = out >> 3;
    for (var i = 0; i < 6; i++) HEAPF64[o + i] = 0;
    HEAPF64[o + 5] = -1;
    if (!c) return;
    var t = c['getOutputTimestamp']();
    HEAPF64[o] = t['contextTime'] || 0;
    HEAPF64[o + 1] = t['performanceTime'] || 0;
    HEAPF64[o + 2] = performance['now']();
    HEAPF64[o + 3] = _emscripten_get_now();
    HEAPF64[o + 4] = c['outputLatency'] || 0;
    HEAPF64[o + 5] = c['sampleRate'];
  },

  // Web Audio 1.1's playbackStats where the page has them (decision 15), as doubles at `out`: 1 when it has them, then
  // underrunEvents, underrunDuration and totalDuration in seconds, and the sample rate.
  kama_audio_webjs_stats__deps: ['$kamaAudioTable', '$HEAPF64'],
  kama_audio_webjs_stats: (context, out) => {
    var c = kamaAudioTable()[context];
    var o = out >> 3;
    for (var i = 0; i < 5; i++) HEAPF64[o + i] = 0;
    if (!c) return;
    var s = c['playbackStats'];
    if (!s) return;
    HEAPF64[o] = 1;
    HEAPF64[o + 1] = s['underrunEvents'];
    HEAPF64[o + 2] = s['underrunDuration'];
    HEAPF64[o + 3] = s['totalDuration'];
    HEAPF64[o + 4] = c['sampleRate'];
  },

  // For the tests: the audio objects the page has registered, contexts and nodes, so a case sees each go once its device
  // is done with it.
  kama_audio_webjs_objects__proxy: 'sync',
  kama_audio_webjs_objects__deps: ['$kamaAudioTable'],
  kama_audio_webjs_objects: () => Object.keys(kamaAudioTable()).length,

  // For the tests: the page's contexts this package made whose close was never asked of the page. emscripten's table
  // forgets a context at its release, which runs once the device's close settled even where that close never reached
  // the page's own context, so this is what shows a close or a forget that did not reach it.
  $kamaAudioContexts: [],
  kama_audio_webjs_contexts__proxy: 'sync',
  kama_audio_webjs_contexts__deps: ['$kamaAudioContexts'],
  kama_audio_webjs_contexts: () => {
    for (var i = kamaAudioContexts.length - 1; i >= 0; i--) {
      if (kamaAudioContexts[i]['kamaAudioClosed']) kamaAudioContexts.splice(i, 1);
    }
    return kamaAudioContexts.length;
  },

  // `main` in a worker (decision 63): the page reads what only it can, once each animation frame and once a second while
  // the page is hidden, and hands it to `tick(block)`, the seam's entry, which publishes it for the program's thread.
  // `tick` answers 0 once the page's close has resolved, having published its last reading, and the watch ends. Its
  // stop is kept by block, for `kama_audio_webjs_unwatch`, so the device's drop ends it before the copy goes.
  $kamaAudioWatches: {},
  kama_audio_webjs_watch__proxy: 'sync',
  kama_audio_webjs_watch__deps: ['$kamaAudioWatches'],
  kama_audio_webjs_watch: (tick, block) => {
    var on = true, frame = 0, timer = 0;
    var cancel = () => {
      if (frame) cancelAnimationFrame(frame);
      if (timer) clearTimeout(timer);
      frame = 0;
      timer = 0;
    };
    var schedule = () => {
      cancel();
      if (document['hidden']) timer = setTimeout(run, 1000);
      else frame = requestAnimationFrame(run);
    };
    var stop = () => {
      if (!on) return;
      on = false;
      cancel();
      document['removeEventListener']('visibilitychange', schedule);
      delete kamaAudioWatches[block];
    };
    var run = () => {
      frame = 0;
      timer = 0;
      if (!on) return;
      if (!{{{ makeDynCall('ip', 'tick') }}}(block)) { stop(); return; }
      schedule();
    };
    kamaAudioWatches[block] = stop;
    document['addEventListener']('visibilitychange', schedule);
    run();
  },

  // Ends a watch: once this returns, `tick` is not called for `block` again.
  kama_audio_webjs_unwatch__proxy: 'sync',
  kama_audio_webjs_unwatch__deps: ['$kamaAudioWatches'],
  kama_audio_webjs_unwatch: (block) => {
    var stop = kamaAudioWatches[block];
    if (stop) stop();
  },

#if AUDIO_WORKLET
  // The shared route: 1.
  kama_audio_webjs_supported: () => 1,

  // The worklet's thread on its stack, then its processor and node: emscripten's, each asynchronous, each calling back
  // on this thread.
  kama_audio_webjs_begin__proxy: 'sync',
  kama_audio_webjs_begin__deps: ['emscripten_start_wasm_audio_worklet_thread_async'],
  kama_audio_webjs_begin: (context, stack, bytes, started, block) => {
    _emscripten_start_wasm_audio_worklet_thread_async(context, stack, bytes, started, block);
  },
  kama_audio_webjs_processor__proxy: 'sync',
  kama_audio_webjs_processor__deps: ['emscripten_create_wasm_audio_worklet_processor_async'],
  kama_audio_webjs_processor: (context, options, created, block) => {
    _emscripten_create_wasm_audio_worklet_processor_async(context, options, created, block);
  },
  kama_audio_webjs_node__proxy: 'sync',
  kama_audio_webjs_node__deps: ['emscripten_create_wasm_audio_worklet_node', 'emscripten_audio_node_connect'],
  kama_audio_webjs_node: (context, name, options, process, block) => {
    var node = _emscripten_create_wasm_audio_worklet_node(context, name, options, process, block);
    _emscripten_audio_node_connect(node, context, 0, 0);
    return node;
  },

#else
  // The shared route's calls, which a build for the page route never makes.
  kama_audio_webjs_begin: (context, stack, bytes, started, block) => {},
  kama_audio_webjs_processor: (context, options, created, block) => {},
  kama_audio_webjs_node: (context, name, options, process, block) => 0,
#endif
});
