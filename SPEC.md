# @kama/audio — the specification

What this library **is**, written after each piece lands. Never speculative: what is described here exists and is
tested.
- What comes next is [ROADMAP.md](ROADMAP.md), and every feature it will have is [FEATURES.md](FEATURES.md).
- The decided design and the library's departures from kama's are [AGENTS.audio.md](AGENTS.audio.md).
- Its history is the git log and [CHANGELOG.md](CHANGELOG.md).

**Where it stands** (2027-01-01, kama 0.9.1523): the first slice, a sample-exact loop (`examples/loop`), has shipped. A
WAV decoded in kama loops exactly through a gain, rendered offline and played by a real-time context, natively on
miniaudio's device and on the web on either route, its page picking the route; every leg makes the same samples, held to
the loop's golden. Under it: the command ring and its backlog, the slot table, the way back, every capacity declared
over the program's memory, `update()`, the engine's declared block, the start on the first gesture, a device's events
with their cause, and natively the band-limited conversion to the device's rate. On it, the upper tier, `audio::sound`,
plays a game's sounds (`examples/sfx`): voices with limits and virtual voices, buses with effects, sends and keys,
snapshots, game parameters, and emitters around a listener. What each is, exactly, follows.

## The modules

Decision 31 sets the first cut:

| Module | What it holds |
|---|---|
| `audio` | the lower tier, Web Audio's graph under Web Audio's names, Web Audio the model and never the limit (decision 3): `AudioMemory`, with the callbacks a program's allocator is handed over as (`AllocateFn`, `ReallocateFn`, `DeallocateFn`), `BaseAudioContext`, `OfflineAudioContext`, `OfflineAudioContextOptions`, `AudioError`, `AudioNode`, `AudioDestinationNode`, `AudioParam`, `GainNode`, `ConstantSourceNode`, `ConstantSourceOptions`, `AudioBufferSourceNode`, `AudioBufferSourceOptions`, `PannerNode`, `PannerOptions`, `PanningModelType`, `DistanceModelType`, `distanceGain`, `AudioListener`, `StereoPannerNode`, `StereoPannerOptions`, `AudioBuffer`, `AudioBufferOptions`, its write window (`SamplesWritable`, `ChannelsMut`), `AudioSamples`, `RenderRequest`, `RenderStatus`; the decode, `decodeAudioData`, `DecodeRequest`, `DecodeStatus`, `DecodeOptions` and `decodeSamples`; the real-time context, `AudioContext`, `AudioContextOptions`, `AudioContextState`, `AudioTimestamp` and `AudioPlaybackStats`; and the device it is handed (decisions 53 and 56), `AudioDevice`, `boxDevice`, `DeviceRender`, `DeviceRequest`, `LatencyHint`, `DeviceFormat`, `DeviceError`, `DeviceState`, `DeviceTimestamp`, `DeviceUnderruns`, `DeviceEvent`, `DeviceEventKind`, `ManualDevice`, `ManualDeviceOptions`, the page route's port (`PagePort`, `PageSegment`, `PagePostFn`, `PageReceiveFn`), natively `MiniaudioDevice` and `MiniaudioDeviceOptions`, and on the web `WebAudioDevice` and `WebAudioDeviceOptions` |
| `audio::sound` | the upper tier (decisions 103 and 104), on the lower tier's public API alone (decision 2): `Mixer`, `MixerOptions`, `Refusal`, `Voice`, `SoundMixer`, `Sound`, `SoundOptions`, `StealRule`, `PickRule`, `VirtualReturn`, `Variation`, `SoundRecord`, `VariationRecord`, `SoundAssets`, `BusRecord`, `MeterRecord`, `Bus`, `BusOptions`, `Send`, `SendOptions`, `Snapshot`, `SnapshotOptions`, `GameParameter`, `GameParameterOptions`, `CurvePoint`, `GameParameterRecord`, `CurveRecord`, `CurvePointRecord`, `Emitter`, `EmitterOptions`, `gainOf` and `decibelsOf` |
| `audio::mix` | **internal**: what a mixer and the sounds, buses, emitters and snapshots made from it share, `MixerState`; where an emitter is, `EmitterPlace`, which its voices share past it; a mixer's snapshots, `SnapshotState` and `Snapshots`, and a bus's or a send's level as they reach it, `MixLevel` (§ Snapshots); its game parameters, `ParameterState` and `Parameters`, a labelled one's `Labels`, the `Curve`s that read them, and `DrivenParam`, a node's parameter they set, and the `Vantage` a voice's place is read from (§ Game parameters); `MixerKey`, which `SoundMixer`'s members ask for, so only the package reaches that state; and the upper tier's range checks, `inRange` and `MOST_FLOAT`, `finite` and `countable` |
| `audio::rt` | the real-time primitives that the engine and a program's own DSP share: `Ring`, `Backlog`, `SlotTable`, `SlotArray`, `TripleBuffer`, `OutputClock`, `CapacityError`, `slotOf`, `generationOf` |
| `audio::dsp` | the DSP that the engine and a program's own share, public for `audio::rt`'s reasons (the tests program, and the DAW and speech packages, reach only public modules): `RateConverter` and `RateError` |
| `audio::store` | **internal**: `Slots`, the storage under every declared capacity, taken once from the allocator a part is handed and never grown. std's collections cannot serve, since each traps when its allocator has no room (KAMA_GAPS.md KAUD-7). Its indexer masks a ring's counter at the array, and an index already in the array, as every part kept by slot uses, skips the division |
| `audio::codec` | **internal**: what the decode reads with, each codec behind the package flag a program turns on (decision 83): `PcmLayout`, what a header says of its samples, and WAV's `wavLayout` and `wavFrames`, from `codec/wav.kama` under `AUDIO_WAV` and from `codec/wav_off.kama`, which reads nothing, without it |
| `audio::graph` | **internal**: what a context and its nodes share, `ContextState`, `NodeHold`, `NodeLink`, the commands (`Command` and `NodeKind`), `Connections` and `Samples`; an offline render's own parts, `OfflineRender`; `Link`, how a context's state reaches its audio side (decision 71), whose one end so far is `InPlace`, the audio side in the state's own block; and the audio side, `AudioSide`, which holds the `Engine`, the rings' far ends and the snapshot's writing side, with the `Snapshot` and its `SnapshotRow`s it publishes, the `Feed` a real-time context's device is handed, `EngineNode`, a slot's `Output`, the marks of the lifetime walk and the order's search (`Mark`) and the way back's `Event`. The package's own modules import it, and no program can |

## The command protocol's two halves

**Every call's command goes into the backlog on the program's side. A flush moves it into the ring, and the audio side
drains the ring at the top of each quantum** (decisions 7, 8, 32 and 33). The context's `update()` will be the flush.
- **Both halves take an element that is a `value`:** flat bytes with no destructor, so the side that pops never drops
  anything.
- **Both take an `Allocator` `A`,** `GlobalAllocator` by default. A backlog flushes into a ring of the same `A`, since
  one allocator handed to the context serves both (decision 6).
- **Both take their storage the same way:**
  - once, at the make, as `capacity` elements;
  - never grown;
  - given back to the same allocator at the drop.
  
  std's collections are not used for it, since each traps when its allocator has no room (KAMA_GAPS.md KAUD-7).
- **Both refuse a make the same way,** with `audio::rt::CapacityError`, and then nothing is made:
  - a capacity below one is `BadCapacity`;
  - an allocator with no room is `OutOfMemory`.

### `audio::rt::Ring<T, A>`

**One producer, one consumer, and nothing between them that waits.** The program's side flushes into it; the audio
side pops.

- **Making one:**
  - `Ring::<T>.withCapacity(capacity:)` takes its storage from the global heap;
  - `Ring::<T, A>.withCapacityAndAllocator(allocator:, capacity:)` takes it from `allocator`;
  - each returns `Result<Ring<T, A>, CapacityError>`.
- **The producer's side:**
  - `stage(item:)` writes an item where the consumer cannot see it yet. It answers `false` when the ring is full,
    counting what is already staged, and then writes nothing;
  - `publish()` makes everything staged visible at once, with one release store. So the consumer sees a batch whole or
    not at all;
  - `push(item:)` is one item staged and published, together with anything staged before it. A refused push publishes
    nothing.
- **`pop()` is the consumer's side.** It answers `None` on an empty ring. It is `@noheap`, so it never allocates, and
  it never waits.
- **`room()`** is the producer's room: the capacity, less what is published and not yet popped, less what is staged.
  The consumer only adds to it, so a stage it allows is never refused.
- **`capacity()`** is the capacity it was made with.
- **The counters:**
  - they are monotonic int64s, masked only at the array, so any capacity works, not only a power of two;
  - each sits on its own 128-byte line, and so does the producer's count of what it has staged;
  - each side publishes its counter with a release store, and reads the other's with an acquire load.
- **Tested** (`tests/src/ring_tests.kama`, the `command-ring` cases, 13 of them):
  - a fresh ring is empty at its declared capacity;
  - what is pushed comes out in order;
  - a full ring refuses a push and keeps what it holds;
  - the counters go a thousand times round a capacity of 3, in order;
  - both refusals;
  - the storage comes from an injected allocator exactly once, and goes back at the drop;
  - a staged item cannot be popped until it is published, then comes out in order;
  - what is staged counts against the capacity;
  - a push publishes what was staged before it;
  - its room counts what is staged and what is not popped, grows only as items are popped, and a stage it allows is
    taken;
  - a million commands cross to a second thread (a pthread natively, a Wasm Worker on wasm) whole and in order;
  - a million staged in batches of 5 cross with each batch seen whole: whenever the consumer finds the ring empty, it
    has seen a whole number of batches;
  - each fails when nothing more arrives in 5 s, counted from the moment the producer sees the second thread has
    started, saying how long the start took, what the consumer had reported when the producer gave up and the
    producer's own longest gap between two of its checks: a gap past 5 s is the producer not running either, as when
    the machine paused;
  - the second thread's start has its own bound, 60 s, and fails in its own words, "the second thread never started
    in 60000 ms" (decision 102). Three cases hold the bounds, each on a crossing of its own `Plan`:
    - a consumer started 3 s late is waited for under a 2 s window;
    - one held 400 ms past a start bound of 200 ms fails in the start's words;
    - one that pauses 600 ms at seq 1024 and again at 2048, then stops draining at 3500, under a 1 s window, fails at
      3500 in a stall's words, having taken both pauses; the producer gives up no sooner than both pauses and the
      window, 2.2 s after it asked for the start, and at most its longest gap between two checks past the window.

### `audio::rt::Backlog<T, A>`

**The program's side's alone,** in front of the ring.

- **Making one:**
  - `Backlog::<T>.withCapacity(capacity:)` takes its storage from the global heap;
  - `Backlog::<T, A>.withCapacityAndAllocator(allocator:, capacity:)` takes it from `allocator`;
  - each returns `Result<Backlog<T, A>, CapacityError>`.
- **`add(item:)`** puts an item behind what the backlog holds. It answers `false` when the backlog is full, and then
  writes nothing. So the call that made the command can return an error, and nothing is lost (decision 8).
- **`flushInto(ring:)`** moves items from the front, in order, as many as the ring has room for. One release store
  publishes them (decision 33). It answers how many moved. What is left waits, in order, ahead of anything added later,
  and goes first on the next flush.
- **`stageInto(ring:)`** is the same move, staged and not published, so the caller can stage more behind it and
  publish everything with one store. `flushInto` is `stageInto` and the ring's `publish()`. **`stageSome(ring:, most:)`**
  moves at most `most`: a flush stops before its first change from now while four are unplaced (§ Parameters, A change
  from now).
- **`length()`** is how many it holds now, and **`capacity()`** the capacity it was made with. **`at(position:)`** reads
  the item `position` from the front, in place.
- **Its two high-water marks:**
  - `highWater()` is the most it has held at once, which its declared capacity must allow;
  - `mostLeft()` is the most a flush has left behind, which says by how much the ring was too small.
- **Tested** (`tests/src/backlog_tests.kama`, the `backlog` cases, 13 of them, the last two green on their first run and
  proved by mutation, § Proved by mutation, A change from now):
  - a fresh backlog is empty at its declared capacity, with both marks at zero;
  - what is added reaches the ring only at a flush, in order;
  - a flush moves what the ring has room for, and what is left goes first on the next one, ahead of what was added
    since;
  - a full backlog refuses an add and keeps what it holds;
  - a flush into a full ring moves nothing and keeps the order;
  - a move stages what the ring has room for without publishing it, counts what it leaves behind, and what is left
    goes first on the next;
  - both marks, and that neither falls when less follows;
  - both refusals;
  - the storage comes from an injected allocator exactly once, and goes back at the drop;
  - a million commands flushed in batches of 5, each flush made when the ring surely has room for all of it, cross to a
    second thread: every such flush moves the whole batch, and the consumer sees each one whole;
  - a move of at most n stages n, or the ring's room when less, none at 0, and what is left goes first;
  - an item is read in place by its position from the front, after the front has wrapped past the slots' end.

## The slots

**A node's handle names its row in the program side's table, and only the row's id crosses to the audio side, never a
pointer** (decisions 4, 34 and 35). The audio side keeps the node at the id's slot in an array of its own. Each half is
built and tested on its own, before what uses it.

### `audio::rt::SlotTable<A>`

- **Making one:**
  - `SlotTable::<A>.withCapacity(capacity:)` takes its storage from `A`'s default, the global heap;
  - `SlotTable::<A>.withCapacityAndAllocator(allocator:, capacity:)` takes it from `allocator`;
  - each returns `Result<SlotTable<A>, CapacityError>`, and takes its storage as the ring does: once, never grown, and
    given back at the drop. Nothing is allocated per row;
  - a capacity below one is `BadCapacity`, and so is one above 2^32, which a 32-bit slot cannot name. That bound is
    checked before the allocator is asked.
- **An id is one `int64`:** the slot in its low 32 bits, the generation in its high 32. Generations start at 1, so no
  live id is 0. `audio::rt::slotOf(id:)` and `audio::rt::generationOf(id:)` read its halves.
- **A row's life:**
  - **`take()`** answers the id of the row freed longest ago, counted once. A fresh table's rows count as freed at the
    make, in slot order. It answers `None` when every row is held or retired, and then nothing changes;
  - **`countUp(id:)`** is a copy of the handle, and **`countDown(id:)`** a drop. The last drop marks the row, behind
    every row marked before it. The row is still held;
  - **`nextRelease()`** answers the id of the row marked longest ago, whose release the flush sends now, or `None`
    (decision 35). The row is still held, since the audio side keeps a node while it can still sound;
  - **`free(id:)`** is the audio side's report. The row waits behind every row freed before it, at the next
    generation. A row whose generation is the last, 2^32 − 1, is retired instead and never handed out again.
- **An id that names no row in the state a call needs is refused,** never trapped: `countUp`, `countDown` and `free`
  answer `false`, and `countOf` answers 0. That covers an id of a row's earlier generation, a slot past the table, a
  free slot, 0 and −1, a row freed before its release was sent, and a row freed twice. Nothing a program passes ends it.
- **What it answers:** `countOf(id:)` is the copies held; `length()` is the rows held (taken, marked, or released and
  not yet freed); `highWater()` is the most it has held at once, what its declared capacity must allow (AUD-48);
  `capacity()` is the rows it was made with; `retired()` is the slots whose generations are spent.
- **The test seam.** The table grants one function of the tests program, `audiotests::ageSlot`, a free row's
  generation (`friend audiotests::ageSlot[ageTo];`), so the wrap case need not free a slot four billion times. It is
  the package's only seam, named in its source.
- **Tested** (`tests/src/slots_tests.kama`, the `slots` cases, 16 of them):
  - a fresh table is empty at its declared capacity, with nothing retired and no release due;
  - both refusals, and more slots than 32 bits can name refused as `BadCapacity` before the allocator is asked. On a
    32-bit target no `isize` can pass the bound, so the case holds there by construction;
  - the storage comes from an injected allocator exactly once, and goes back at the drop;
  - a fresh table hands out its slots in order, at generation 1, each counted once, and refuses a take when full,
    changing nothing;
  - a row's count goes up with each copy and down with each drop, and the last drop marks it. A marked row is still
    held: neither a take nor its release hands its slot out again before the report frees it;
  - releases come out in the order the rows were marked;
  - the most rows held at once: two taken, one freed and one taken again leave it at two, and a third taken beside a
    marked row raises it to three; a fresh table's is 0;
  - a freed slot is reused at the next generation, after every slot freed before it, in the order the reports freed
    them, whatever the order of the takes and releases, and a full table is full again once they are retaken;
  - a slot whose generation would wrap is retired, never handed out again, and its last id is refused;
  - an id of a row's earlier generation is refused and changes nothing, and so is every id no take answered: the slot
    just past the table, which the storage's index would otherwise wrap onto slot 0, and a freed row's next generation
    before a take answers it.

### `audio::rt::SlotArray<T, A>`

**The audio side's half** (decisions 4, 5 and 34): it holds a value of a `value` type `T` at the slot an id names, for
each node the program side's table names. The DAW and speech packages keep their own objects' audio-side state the same
way.
- **Making one:** `SlotArray::<T, A>.withCapacity(capacity:)` and `withCapacityAndAllocator(allocator:, capacity:)`,
  each returning `Result<SlotArray<T, A>, CapacityError>`, with the table's refusals: below one, or above 2^32 before
  the allocator is asked, is `BadCapacity`. Its storage is taken as the ring's is, once, never grown and given back at
  the drop. Each slot holds its value and the generation it was put at, and nothing is allocated per value, so the
  audio thread never allocates (decision 5).
- **`put(id:, value:)`** puts `value` at the id's slot, at the id's generation, only into an empty slot. It answers
  `false`, changing nothing, when the slot holds a value at any generation.
- **`at(id:)`** answers the value when the slot holds one at the id's generation, and otherwise `None`.
- **`set(id:, value:)`** replaces the value when the slot holds one at the id's generation, and otherwise answers
  `false`, changing nothing.
- **`remove(id:)`** empties the slot when it holds a value at the id's generation, and otherwise answers `false`.
- **`idAt(slot:)`** answers the id of the value a slot holds, its slot and the generation the value was put at, or 0
  for an empty slot or one that is not the array's. A walk over the slots visits every value this way.
- **`idHeldAt(position:)`** answers the id of the value at each place from 0 below `length()`, in no set order, and 0
  outside them, so a walk visits the values held and never the declared slots (AUD-43). A put lists its slot last and
  a removal moves the last into the place it empties, each in constant time. The list lives in the slots' own block,
  two 32-bit places a slot, so the array is still drawn once.
- **So a command naming a node the audio side no longer holds never reaches the node now in its slot.** An id of any
  other generation is refused, as is a slot past the array, generation 0 (which marks an empty slot, and no live id
  has) and −1. Every refusal is an answer, never a trap.
- **What it answers:** `length()`, the slots holding a value, and `capacity()`, the slots it was made with.
- **Tested** (`tests/src/slot_array_tests.kama`, the `slot array` cases, 16 of them, each seen red against a stub first
  but the no-room case, which the mutations prove):
  - a fresh array is empty at its declared capacity;
  - both refusals, and more slots than 32 bits can name refused as `BadCapacity` before the allocator is asked;
  - the storage comes from an injected allocator exactly once, at least 16 bytes a slot for an `int64`, and goes back
    at the drop; an allocator with no room is `OutOfMemory`;
  - a value put at an id is read back there and only there, and every slot can hold one at once;
  - a held slot refuses a put at its own generation or another, and keeps what it holds;
  - a read and a removal name the generation the value was put at, up to the last a 32-bit field holds; a removed slot
    holds nothing, refuses a second removal, and takes a put again at the next generation, which the earlier
    generation's id cannot reach;
  - an id past the array, of generation 0, or −1 is refused by every call, with slot 0 held, since the storage's index
    would wrap the slot just past the array onto it;
  - a set replaces the value at the generation it was put at, and only there: another generation, an empty slot and a
    stranger are refused, changing nothing;
  - each slot names the id it holds a value at, or 0, and a slot past the array or below 0 names 0, with slot 0 held,
    onto which the storage's index would wrap slots 3 and −3 of an array of 3;
  - a walk over the held positions visits each value held once, in any order, through puts into slots 4, 0 and 2, a
    removal from the middle, puts into a freed slot and a fresh one, and removals down to none; a position past the
    last, −1 and −5, which the storage's index would wrap onto the first place, answer 0 (AUD-43);
  - a refused put into a held slot, and refused removals of another generation's id and of an empty slot, leave the
    walk as it was.

## The latest value

**What the audio side rewrites every quantum and the program reads in `update()`** (decisions 9 and 55): a context's
snapshot first, its playhead and each parameter's value, and later the meters. A read must never mix two quanta, and
the audio thread must never wait to prevent it.

### `audio::rt::TripleBuffer<H, R, A>`

**Three copies and one atomic index** (decision 55), public for decision 31's reasons for `audio::rt`: a program's own
DSP, and the packages built on this one's public API, report levels the same way.
- **A copy is one header, a `value` of type `H`, and `count()` rows of a `value` type `R`.** So one type serves a
  snapshot of anything: a context's is its playhead and counters, then a row a node.
- **Making one:** `TripleBuffer::<H, R, A>.withCapacity(rows:, header:, row:)` and
  `withCapacityAndAllocator(allocator:, rows:, header:, row:)`, each returning `Result<TripleBuffer<H, R, A>,
  CapacityError>`. Fewer than one row is `BadCapacity`; an allocator with no room is `OutOfMemory`, giving back what it
  drew, and so are rows whose three copies no `isize` can count, before the allocator is asked. It draws two blocks, the
  three headers and then the three copies' rows, once, never grown, given back at the drop. Every copy starts as
  `header` and `rows` copies of `row`, so a read before any publish reads them.
- **The writer's side, which allocates nothing and never waits:** `stageHeader(header:)` and `stageRow(index:, row:)`
  write its own copy with plain stores, the row refused with `false` outside the count; `publish()` swaps its copy into
  the middle, marked fresh, with one acq_rel swap, and keeps the copy it gets back to stage next.
- **A publish is of the whole copy:** the copy the writer gets back is one the reader let go, or one it published
  before, so the writer stages every row it means to publish, each time, or keeps what it last staged in each copy and
  stages what changed since: `staging()` names the copy it holds, 0, 1 or 2, which a publish changes and nothing else
  does. A context's snapshot is staged so (§ The work that follows what changed).
- **The reader's side:** `take()` answers whether a copy was published since the last take, and when one was, swaps its
  own copy for it with one acq_rel swap. Every read until the next take is of the copy it holds, in place:
  `header()`, and `row(index:)`, `None` outside the count. Of several publishes before a take, the take sees the last.
- **Never torn, and neither side waits:** no copy is written while the other side reads it, and each side's call is one
  swap. The writer's index, the reader's and the middle's each sit on their own 128-byte line, as the ring's counters
  do. Measured against a sequence count and a double buffer in RESEARCH.md § 16.
- **Tested** (`tests/src/triple_tests.kama`, the `triple` cases, 12 of them, each seen red against a stub first but the
  unstaged copies' and the named copy's, written for the mutations):
  - a fresh buffer reads the header and the rows it was made with, with nothing to take;
  - a publish is seen only once taken, and a take answers true once a publish, then false;
  - of five publishes before a take, the take sees the last;
  - over thirty rounds, the reader taking every third, what the writer stages and publishes never changes the copy the
    reader holds, so every copy passes through every place;
  - over sixty rounds, one row changing a round and the reader taking on two rounds of five, a writer that keeps the
    round each named copy was last staged for and stages only the rows changed since leaves every take whole, every
    row as last changed, a copy the reader let go coming back rounds old, and stages in all three copies;
  - a row outside the count is refused on both sides, and a whole publish is then taken;
  - fewer than one row is `BadCapacity`, before the allocator is asked;
  - a copy published with nothing staged is the header and rows it was made with, every copy in turn, from memory that
    hands out NaNs;
  - the copies come from an injected allocator, two blocks, once, the headers' and the rows' bytes exactly, and go back at
    the drop, never reallocated;
  - memory with no room is `OutOfMemory` at every budget short of it, leaving nothing out, the headers drawn before the
    rows that did not fit included;
  - rows whose copies no `isize` can count, 2^62 natively and 2^30 on wasm32, are `OutOfMemory` before the allocator is
    asked;
  - a hundred thousand snapshots of 256 rows published back to back on another thread (a pthread natively, a Wasm
    Worker on wasm) are each read whole, each take moving forward, the last take reading the last publish.

## The program's memory

### `audio::AudioMemory`

**The program's memory, handed over as a user pointer and three callbacks** (decision 36), as miniaudio, FMOD and Wwise
take theirs. It is a `type value` that implements kama's `Allocator`, so it is the allocator of every type in the
package, and no type names the program's allocator.
- **Making one:**
  - `AudioMemory.global()` is the global heap;
  - `AudioMemory.inArena(arena:)` is an std `Arena`, which must outlive every context made from it;
  - `AudioMemory.make(user:, allocate:, reallocate:, deallocate:)` is a program's own allocator: three free functions
    of the types `AllocateFn`, `ReallocateFn` and `DeallocateFn`, each handed `user` first, then `Allocator`'s own
    arguments.
- **Every byte the package allocates is drawn through it,** the context's state included: nothing is boxed, and
  nothing goes to the global heap behind the program's back. An allocation happens only at a make, on the program's
  side, never on the audio thread (decision 5).
- **Tested** (`tests/src/nodes_tests.kama`, the `nodes` cases):
  - the ready-made callbacks draw from the global heap, which keeps a block's bytes when it grows, and from an arena,
    which runs out where the heap would not, has room again after its reset, and grows a block in place;
  - nothing is drawn from the global heap behind the program's back. While a context is made from the program's own
    memory, and a node, a copy and their drops, every block the global heap gives is one the program's allocator asked
    for; `global()` gives back every byte it takes; and an arena's block, taken and given back, never reaches the heap.

  The tests program is itself a program with an allocator of its own, three free functions over a few counters. It
  also counts its global heap, its own choice through kama's `@globalAllocator` (`tests/src/heap.kama`, the blocks
  from the platform's allocator as kama's runtime takes them, `tests/csrc/heap.c`).

## Contexts and nodes

**A context is a resource, and every node made from it holds its state** (decision 4). The state lives until the
last of them is dropped, the context's own handle included.

### `audio::BaseAudioContext`

**A contract,** as Web Audio's `BaseAudioContext` is the base of its two contexts. kama's inheritance cannot carry
it: a derived type may add no public member, and each context adds its own. A node is made from any context through
it. Its members:
- `sampleRate()`, in Hz;
- `destination()`, Web Audio's `destination` (§ The destination and the render's order);
- `listener()`, Web Audio's `listener` (§ Space: the panner and the listener);
- `currentTime()`, Web Audio's `currentTime`, as the context's last update read it;
- `landing()`, where a change sent from now lands, not Web Audio's (decision 137): a **`Landing`**, its `frame` the frames
  rendered by now, which the last update need not have read, and `late`, the seconds past its even place that is, below 0
  for sooner. A device asks for its frames in bursts, and a change waits for the next, so changes sent at even moments
  land unevenly; a program that moves a parameter at each of its frames aims it where it will be `late` seconds on, and what
  it moves is heard as even as the frames are. Read once an update, before what is sent, and it leaves `currentTime()` as
  it was. An offline context's is its next frame, never late (§ `audio::AudioContext`, for a real-time one's);
- `update()`, the context's work for a frame of the program's (decision 10), by which the upper tier's mixer drives
  either context (decision 104);
- `stateFor(key:)`, the state a node holds. Its key's type is in `audio::graph`, which no program can import, so only
  the package can call it.

### `audio::AudioEngineStats`

**The engine's own counts since the context's make, on both contexts** (AUD-48), not Web Audio's: Web Audio 1.1's
`playbackStats` are the device's (§ The output timestamp and the playback statistics), and the engine's are what a
program sizes its declared capacities and its calls' lead from (decision 10). A value, read by `engineStats()` on
each context, not through `BaseAudioContext`: a contract's member is linked into every program whose context goes
through the contract, called or not, and there it cost the loop's page 1,047 bytes of its wasm before compression
that it never calls. A program on either context, the upper tier's mixer among them, reads it from the context it
made:
- **the audio side's, as the snapshot the context's last update took says** (decision 55), so they read the same in
  place, through the shared copies and by message:
  - `lateCalls`, the starts, stops and parameters' events applied after their frame (decision 32). A start or a stop
    at 0 is "now", never late; a parameter's time before `currentTime()` is that time, as Web Audio clamps it, so an
    event is late only when its command lands after the playhead the call read;
  - `maximumLateness`, the most seconds one of them was applied after its frame: the frames from its frame to the
    quantum it landed in, over the sample rate;
  - `refusedCommands`, the commands the audio side refused, a fault of the package's and never a call's;
  - `downMixes`, the quanta a node played down-mixed to `channelCapacity` (decision 38);
- **the most held at once, the program side's own** as its tables keep them, each a high water a drop never lowers:
  - `maximumNodes`, node rows: the program's nodes, and those dropped whose rows the audio side has not freed;
  - `maximumConnections`, `maximumEvents` (automation events), `maximumBuffers` (held for the audio side, from a
    source's start, decision 44) and `maximumParameters` (past a node's own two, two a chunk of the pool, decision 105);
  - `maximumBacklog`, the calls waiting for a flush, and `maximumLeftBehind`, the most a flush left in the backlog for
    want of room in the ring: the backlog's two high-water marks.
- **Not reset:** each counts from the make. A program that wants a window keeps the last read and subtracts, for
  every count but the high waters and the most lateness, whose reset comes when a program asks for one.
- **Its cost:** 96 bytes of a context's state on either pointer width, eight for each count: a high water in the node
  and buffer slot tables and in each side's connections, timelines and pool of chunks, the engine's most lateness, and
  the snapshot header's, in its three copies; and a comparison where each count rises. No row costs more.
- **Tested** (`tests/src/engine_stats_tests.kama`, the `playback-stats` cases of the engine, 10 of them; eight seen
  red against a stub that counted nothing, `lateEventCounted` written once the cases showed a past event is clamped to
  `currentTime()`, and the fresh context's, green on the stub, proved by mutation (§ Proved by mutation, The engine's
  counts)):
  - a fresh context counts nothing, before and after its first update;
  - a start at frame 48 landing at 256 is late by 208 frames, read only after the update that sent it, then a stop at
    300 landing at 512 by 212, the most; a start and a stop at 0 are not late;
  - with a ring of one, an event at frame 310 waiting behind one at 300 lands at 512, 202 frames late, and the one at
    300, landing at 256, is not;
  - a call 12 frames late after one 208 frames late leaves the most at 208;
  - two releases of nodes the audio side never held are two refused commands;
  - a buffer of six channels and 300 frames in nodes of two is three down-mixes;
  - nine nodes, five connections, three events, two started sources' buffers and three panners' thirty parameters are
    the most held; five nodes dropped and freed with two of the connections, the render past two events and the
    dropped source's buffer let go at its end, the kept one's still playing, leave four rows, one event and one buffer
    held and every most as it was; a gain, connected and given an event, and a panner made after them, each table then
    holding less than its most, leave every most as it was, and four gains more raise the nodes' to ten;
  - ten makes before a flush into a ring of four are the most waiting, ten, and leave six behind, the most, which the
    next flush leaving two does not lower;
  - a real-time context on a manual device counts a start at 48 landing at 256 late, in place and by message.

### `audio::OfflineAudioContext`

- **Making one:** `OfflineAudioContext.make(options:)` returns `Result<OfflineAudioContext, AudioError>`.
  `OfflineAudioContextOptions.make(length:, sampleRate:)` holds Web Audio's options, then the package's:
  - `numberOfChannels`, 1 by default;
  - `length`, in sample frames;
  - `sampleRate`, in Hz;
  - `nodeCapacity`, the nodes a program can hold at once, 1,024 by default: the rows of its slot table (decisions 6,
    34). The destination is the context's own, besides;
  - `ringCapacity`, the commands that can cross to the audio side at once, 1,024 by default: its command ring
    (decision 7);
  - `backlogCapacity`, the commands that can wait for a flush, 4,096 by default: its backlog (decisions 8, 33);
  - `connectionCapacity`, the connections between its nodes at once, 4,096 by default, four for each node row
    (decision 6);
  - `framesPerUpdate`, the frames an `update()` renders at least, in whole quanta, 8,192 by default (decision 37);
  - `suspendCapacity`, the suspends its render can have scheduled at once, 64 by default (decisions 6 and 37);
  - `channelCapacity`, the most channels a node carries, 2 by default; the context uses its `numberOfChannels` when
    that is more (decision 38);
  - `eventCapacity`, the automation events every parameter of the context holds at once, 4,096 by default, four for
    each node row (decision 40);
  - `bufferCapacity`, 1,024 by default, the buffers its sources play and the curves its parameters hold at once, held for
    its audio side (decisions 44 and 51): 200 bytes each on a 64-bit target, 176 on wasm32, and their index's places,
    8 bytes each, a power of two at least twice the capacity (decision 123): 16 bytes a buffer at the default, and
    under 32 at any;
  - `parameterCapacity`, 800 by default, the parameters past a node's own two that its nodes hold at once, an even
    count, taken two at a time (§ Parameters, The pool of a node's parameters; decisions 105 and 135): the 640 a
    default mixer's voice nodes take, and 160 for a program's own nodes, forty panners' or twenty voices';
  - `memory`, `AudioMemory.global()` by default.
- **What a make takes:** forty-nine parts, drawn from `options.memory` once each and in this order: the slot table,
  the command ring, the backlog, the way back, the program side's connections (the connections, and a list head and a
  count of inputs for each slot, three allocations, AUD-53), the audio side (the chains of the pool, a head for each
  owner and a link for each chunk, two allocations, decision 105, its array of nodes, its connections, three
  allocations, the marks of the
  lifetime walk and the order's search, the render's order, the slots' states, their blocks, a quantum for each of the
  channels a node carries, decision 38, and its parameters: their timelines, the events and a list head for each
  parameter, two allocations, the events' values, the parameters' states and the curves, then the buffers it holds and
  each slot's playback, the owners by when their rows of the snapshot last changed and each chunk's owner, decision
  120, where its listeners are through the quantum, decision 138, and the snapshot's three copies, decision 55: their headers, then their rows, one a slot), the
  rows' source states, a byte each, the frames the rows' sources started on, 8 bytes each (decision 111), the rows'
  buffers, a buffer source's
  each (an `Optional<AudioBuffer>`, seven pointers wide: 56 bytes on a 64-bit target, 28 on wasm32), the buffer each
  row's source plays, the rows' loop attributes, the buffers' table and their samples' holds (decision 44), their
  index (decision 123), the
  program side's copy of the
  timelines (two allocations), the parameters' current values and its own chains of the pool (two), the nodes' states
  it holds until the audio side frees each node (decision 128), then the state;
  then the offline render's own
  (`audio::graph::OfflineRender`): its output (its samples, the box that counts them and the box its handles share),
  its suspends, then the block that holds them. The way back has three places a
  row and one a buffer (decision 111); the source states, their start frames, the rows' buffers, the buffer each
  plays and the nodes' states have `nodeCapacity` places, and
  the buffers' parts and the curves `bufferCapacity`; the array, the list heads, the marks, the order, the states and
  the blocks have one more, the destination's slot. The parameters' parts and the snapshot's rows have a row for each
  slot, the destination's, the listener's, then one for each chunk of the pool and the listener's four (decision 105),
  two parameters a row; the chains' heads and the owners' changes one for each slot, the destination's and the
  listener's, and the chains' links and the chunks' owners one for each chunk. The blocks are the render's sample memory: 1 MiB at 1,024
  rows in stereo, 16 MiB at 32 channels. An event takes 72 bytes across both sides, a point of 24 on each and its values'
  24 on the audio side (288 KiB at the default 4,096), and the parameters 96 bytes a slot, two of 48 (96 KiB at 1,024
  rows). The
  state is one `Shared`, made by `try new(allocator:)`, that holds the rest, and the offline render another, that
  holds the state and its own parts, shared by the context and its `RenderRequest`. So a real-time context's state
  draws no output it would never write. The state's go back with its last hold, the context's or a node's, and the
  render's with the context's and the request's, but the output's, which an `AudioBuffer` may still hold.
- **What each declared row costs** (AUD-43; decisions 6 and 99). Every part is sized from the capacities a context
  declares, so each row costs the same bytes at any capacity, and a program sizes its context by them. Against the
  defaults, in stereo, the render's output apart (its `length` × `numberOfChannels` × 4 bytes):

  | Capacity | Default | A row | wasm32 | At the default | wasm32 | Share |
  |---|---:|---:|---:|---:|---:|---:|
  | `nodeCapacity` | 1,024 | 1,869 | 1,825 | 1,913,856 | 1,868,800 | 66.3 % |
  | `eventCapacity` | 4,096 | 72 | 72 | 294,912 | 294,912 | 10.2 % |
  | `bufferCapacity` | 1,024 | 216 | 192 | 221,184 | 196,608 | 7.7 % |
  | `backlogCapacity` | 4,096 | 40 | 40 | 163,840 | 163,840 | 5.7 % |
  | `connectionCapacity` | 4,096 | 32 | 32 | 131,072 | 131,072 | 4.5 % |
  | `parameterCapacity` | 800 | 122 | 122 | 97,600 | 97,600 | 3.4 % |
  | `ringCapacity` | 1,024 | 40 | 40 | 40,960 | 40,960 | 1.4 % |
  | `suspendCapacity` | 64 | 8 | 8 | 512 | 512 | 0.02 % |
  | the rest | | | | 22,724 | 21,824 | 0.8 % |
  | **the context** | | | | **2,886,660** | **2,816,128** | |

  - **A node row** is its slot in every part sized for the nodes (§ Parameters, Tested): its blocks, a quantum of
    float32s for each channel a node carries, 1,024 of its bytes in stereo and 35.3 % of the context, then its
    parameters, the way back's three reports, 24 bytes each since a start's carries its frame, and the frame its source
    started on with the count of its starts sent, 16 (decisions 111 and 115), its snapshot's three copies, 96 bytes with
    a buffer source's playhead and the start it belongs to (decisions 113 and 115),
    its place in the held list and in the render's order (decision 117), its place among the owners by when their
    rows last changed, 16 bytes (decision 120), the head of its
    chain of the pool's chunks on each side (decision 105), its record on the audio side, 56 bytes with a source's
    fade (decision 107), a buffer source's playback, 88 bytes with its pause's ramp and its count of starts placed
    (decisions 113 and 115), and the lifetime walk's, 40 bytes (AUD-53): its place among the released nodes, the slot
    at that place in their list and its count of inputs from them, 24, and its count of inputs on each side, 16; and
    its node's state, 64 bytes, 48 on wasm32 (decision 128): the program side's hold of a filter's state until the
    audio side frees the node, an `Optional<Slots<float64, AudioMemory>>` of 56 (40), and the audio side's pointer to
    it in its record, 8 with its padding. The rest took 64 more for it (40): the destination's record's pointer, the
    array of the states' own fields and the most channels a node carries, which sizes a state.
  - **`parameterCapacity`** is counted in parameters, two a chunk, so a chunk's 244 bytes are 122 a parameter: on each
    side its two parameters' list heads and their states or current values and its link in its chain, its owner on
    the audio side, 4 bytes (decision 120), and its snapshot's row, whose playhead and its start a chunk's row holds
    none of (§ Parameters, The pool of a node's parameters). A parameter's places in the lists that follow change are
    in its state on each side, and take no more.
  - **`channelCapacity`** sizes the blocks: each channel more takes 512 bytes in every node slot, the destination's
    among them, so 524,800 at the defaults. It is the one capacity whose cost grows with another's.
  - **A command,** in the ring or the backlog, is 40 bytes: its widest kinds, a buffer's install, a source's cue and
    its loop, carry 32, and its tag is padded to 8. **A connection** is its edge on each side, the node it reaches and
    the next connection out of the same node, 16 each. **An event** is a point on each side and its values on the
    audio side (§ Parameters, Tested), and **a buffer** its places on each side (§ `audio::AudioBufferSourceNode`)
    and its index's, a power of two of 8-byte places at least twice `bufferCapacity`, 16 bytes a buffer at the default
    1,024 and from 16 to under 32 at others (decision 123).
    **A suspend** is its frame.
  - **The rest** is the destination's slot in each part sized for it, the listener's parameters, its own row and its
    four chunks past the pool (decision 105), and the parts' and the state's own fields, the render's count of its
    copies among them (AUD-44), the audio side's counts of the order's whole searches and of the nodes muted
    (decision 117), and the heads and counts of the lists that follow change, each snapshot copy's quantum among
    them, with the two parts that hold the owners' order and the chunks' owners (decision 120), and the buffers'
    index's own, its shift and the places its last lookup read (decision 123): 64 bytes, 48 on wasm32; and the room its
    effect chains hold back from the backlog for their cuts (decision 129), 8 bytes, none on wasm32, where it fills the
    padding after the index's shift; and the audio side's count of the compressors whose kernel ran in the last
    quantum, which the tests read (decision 131), 8 bytes on both, and its count of the meters whose ballistics ran
    (decision 132), 8 more; and where its listeners are through the quantum, 112 bytes a frame for each and 224 of its own
    (208), 14,560 for the one it has by default (14,544; decision 138).
  - **`listenerCapacity`,** 1 by default, takes 14,336 bytes more for each listener past the first, and a node row's parts
    sized by the slots for it and its four chunks.
  - The context column is the loop's memory record (`examples/loop/cost.json`), to the byte.
- **What a make answers instead** (`audio::AudioError`), with nothing left allocated:
  - `NotSupported` for an option outside Web Audio's ranges, as Web Audio's `NotSupportedError`: 1 to 32 channels, a
    length of at least one frame, a sample rate from 3,000 to 768,000 Hz, NaN and infinity among those outside it
    (Web Audio's IDL refuses both as a `TypeError`, `sampleRate` being a restricted `float`). A node, ring, backlog or
    connection capacity below one is the same, and so is a `framesPerUpdate`, a `suspendCapacity` or an
    `eventCapacity` below one, a `channelCapacity` outside 1 to 32, and a `parameterCapacity` below zero or odd;
  - `OutOfMemory` when the memory has no room for a part. Every part taken before it goes back. A capacity whose bytes
    no `usize` can hold, and an output whose samples no `isize` can count, are `OutOfMemory` too, before the allocator
    is asked: never a size that overflowed. So is a `nodeCapacity` of 2^32 or more, which would leave the destination's
    slot no id, a `parameterCapacity` of 2^32 or more, a snapshot's rows whose parameters, two a row, are 2^31 or more,
    and an `eventCapacity` or a `connectionCapacity` of 2^31 or more: the lists that follow change name a parameter, an
    owner and an event in 31 bits (decision 120), and a connection the one after it (decision 133), as an `isize` of 32
    bits bounds each already. Both are refused once the rows are counted, after the slot table, the ring, the backlog
    and the way back, which go back.
- **What it answers:** `sampleRate()`, `length()` and `numberOfChannels()`, as it was made, `destination()` and
  `listener()` (§ `audio::AudioListener`).
- **Its render:** `startRendering()`, `update()`, `suspend(suspendTime:)`, `resume()`, `holdUntil(time:)` and
  `currentTime()` (§ The offline render).
- **The test seam:** `friend` grants to the tests program, among them:
  - `audiotests::rowsHeldIn` reads its rows held;
  - `audiotests::releaseDueIn` takes its next release due straight from the table;
  - `audiotests::flushIn` flushes it;
  - `audiotests::sentIn` takes the next command from its ring, as the audio side would, as text;
  - `audiotests::quantumIn` renders one quantum on its audio side;
  - `audiotests::pollIn` reads its way back;
  - `audiotests::audioHeldIn` reads the nodes its audio side holds, and `audiotests::refusedIn` the commands it refused;
  - `audiotests::forgeIn` adds a command no call would send, a make or a release of any id, to its backlog,
    `audiotests::forgeConnectIn` a connection between any ids, `audiotests::forgeConnectAtIn` one to any input, and
    `audiotests::forgeDisconnectIn` and
    `audiotests::forgeDisconnectAllIn` a disconnection of any ids, one or all; `audiotests::forgePannerIn` a panner's
    make of any id, which sends no chunk, `audiotests::forgeChainIn` a chunk of any number chained to any id, and
    `audiotests::forgeAssignIn` an attribute's value to any id and parameter (decisions 105 and 106), and
    `audiotests::forgeStartIn` a start of any id at any frame (decision 111);
  - `audiotests::markIn` writes a value into its render's output at a channel and frame in range, where silence could
    not show a render's overrun or a read of the wrong channel or frame;
  - `audiotests::orderAtIn` reads the node at a position in its render's order, `audiotests::mutedIn` whether a
    node is muted, and `audiotests::searchedIn` the whole searches of the order its audio side has run (decision 117);
  - `audiotests::downMixedIn` reads how many times its audio side down-mixed a node's channels (decision 38), between
    updates too, where `engineStats()` reads the count as the last update took it, as `audiotests::refusedIn` reads the
    commands refused between the quanta a case runs by hand. The late calls have no seam: every case reads them after
    an update, so through `engineStats()` (AUD-48);
  - `audiotests::workedIn` reads what its audio side's last quantum's work came to, the parameters whose quantum it
    ended, the owners whose rows it staged or the nodes it rendered, `audiotests::settledIn` the parameters its last
    update placed and dropped, and `audiotests::restBrokenIn` whether what its lists leave out is as the whole walks
    would have left it, 0, or which list is not (decision 120; § The work that follows what changed);
  - `audiotests::copiesIn` reads the copies its render made into its output (AUD-44);
  - `audiotests::eventsHeldIn` reads the automation events its program side counts, and `audiotests::audioEventsIn`
    those its audio side holds (decision 42);
  - `audiotests::buffersHeldIn` reads the buffers its program side holds for the audio side, and
    `audiotests::audioBuffersIn` those the audio side holds (decision 44).

### `audio::GainNode`

**The first node, and the pattern every node follows** (decisions 4, 34 and 35). It implements `AudioNode`.
- **Making one:** `GainNode.make(context:)` takes a row in the context's table, adds its make to the context's
  backlog, and returns `Result<GainNode, AudioError>`. Making a node allocates nothing. It refuses, and nothing
  changes:
  - with the backlog full, as `TooManyCommands`. The backlog is checked first, before a row is taken;
  - with every row held, as `TooManyNodes`.
- **A counted resource,** `Copyable` with a bare hand-off that moves, as `@kama/gpu`'s handles are: `copy g` counts its
  row up, a `give` moves the handle without counting, and each drop counts it down.
- **It has a second parameter no public call names, its change** (decision 133), 1 at its make and multiplied after its
  `gain`: what the mixer's snapshots change a bus's or a send's level by (§ Snapshots), so the level the program sets
  stays its own, to glide as it will. It is heard to the bit as a second gain node after the first, and takes nothing
  more of the context, a node row holding two parameters; at rest at 1, as every gain no snapshot names is, a quantum
  reads that alone.
- **The last drop marks the row,** and releases come out in the order the last drops were made. The row stays held
  until the program side reads the audio side's report that the node is freed, so a context whose rows are all held
  refuses a make even after a drop.
- **Tested** (the `nodes` cases, 16 of them, the first 11 each seen red against a stub or a mutation first, and the last
  5, green on their first run, proved by mutation, § Proved by mutation):
  - a context takes its eleven parts from the program's memory once, and making a node takes nothing; its state
    outlives the context's handle while a node holds it, and everything goes back at the last drop;
  - it answers the channels, length and sample rate it was made with;
  - each of Web Audio's ranges, and each capacity below one, refused as `NotSupported`, each bound made, and nothing
    allocated;
  - `OutOfMemory` at every budget short of the context, leaving nothing out, each part in turn the one refused;
  - a make takes a row, the first at slot 0, held after the last drop, its release due once;
  - a copy counts the row up, a give moves it, and the last drop releases it once;
  - releases in the order of the last drops;
  - a full table refuses a make, before and after a drop, and changes nothing;
  - a thousand copies and their drops balance;
  - what each declared row costs, read as the bytes one more row draws over a context of 4 of each: a command 40 in
    the ring and 40 in the backlog, a connection 32, a suspend 8, and a channel more 512 in every node slot, at 4
    nodes and at 5; and a context drawing each row's cost times its capacity and 5,460 bytes besides at 128 frames
    of one channel, 4,776 on wasm32, so the defaults draw 2,411,348 bytes, 2,357,416 on wasm32, and no two capacities
    grow it at once but the channels with the nodes (the node row's and the event's cost are the `param` case's, and
    the buffer's the `buffer-source` case's);
  - and the memory's two cases above.

## The commands

**A call's command waits in the context's backlog, and a flush sends it into the ring the audio side reads**
(decisions 7, 8, 32, 33 and 35). The flush's public callers come with their rows: a real-time context's `update()`
(AUD-5) and an offline render's start (AUD-9).

- **A command is flat and typed:** `audio::graph::Command`, a kama enum whose variants carry only numbers. So it
  crosses a ring, or a transferred buffer, as its bytes, and the audio side applies each kind by name. It names its
  node by the row's id, never by a pointer (decision 34). The first two kinds:
  - `Made(node, kind)`, sent by a node's make. `NodeKind` names what to make;
  - `Release(node)`, sent for a node whose last handle was dropped (decision 35).

  Each later kind arrived with the call that sends it: § Connections, § The render and the first source and
  § Parameters. `describe()` gives a command as text, `made gain 0:1` for a gain
  made at slot 0, generation 1. Tests read it that way, since they cannot import the internal module.
- **What a flush sends,** all published with one store (decision 33):
  - first, the backlog's commands, in the order the calls were made, as many as the ring has room for, stopping before
    the first change from now while four flushes holding one have not been placed (§ Parameters, A change from now);
  - then, only once the backlog has drained, the due releases, in the order the last drops were made, while the ring
    has room.
- **So a release is never refused, and never overtakes a command naming its node.** Every such command was added
  before the node's last drop.
  - A release is taken from the table only when the ring has room, so a ring with no room keeps it due. The row stays
    marked, and the release goes on a later flush, once.
  - The drained backlog is checked, not inferred from the ring's room, because the audio side can free room on
    another thread between the move and the releases.
- **Tested** (`tests/src/commands_tests.kama`, the `commands` cases, 8 of them, each red against a stub first but the
  defaults', which the mutations prove):
  - the options declare a ring of 1,024 and a backlog of 4,096 by default, beside the table's 1,024 rows;
  - a make adds its command to the backlog, and only a flush sends it, once;
  - a flush sends the backlog's commands in the order the calls were made;
  - a copy's drop sends nothing, and releases follow the backlog in the order of the last drops;
  - a release waits behind the commands the backlog still holds;
  - a ring with no room keeps a release due, sent on a later flush once;
  - a full backlog refuses a make with `TooManyCommands`, and nothing changes;
  - with the backlog and the table full, the backlog answers first.

  The `nodes` cases cover the context's new parts: their allocations, each new capacity's range, every part in turn
  refused with what came before it given back, and nothing taken from the global heap behind the program's back.

## The audio side and the way back

**A render quantum applies what the flushes published before it, and the audio side reports on the way back what the
program side must act on** (decisions 4, 5, 9, 32, 34 and 35). Its public callers come with their rows: a real-time
context's device (AUD-11) and an offline render (AUD-9). An offline context's audio side runs on the program's thread,
so a quantum is a call.
- **The engine,** `audio::graph::Engine`, keeps each node it is told of in its own `SlotArray` of `EngineNode`s, of the
  context's node capacity, and the connections between them in `Connections` of its own. It owns only those and the
  lifetime walk's marks. Each quantum it is handed the command ring and the way back, so the same engine runs on a
  real-time context's audio thread or an offline render's.
- **A quantum** drains the command ring at its top and applies every command published before it, in order, then
  publishes its snapshot (§ The real-time context), and then the reports it made on the way back with one store:
  - `Made` puts the node at its id's slot;
  - `Connect` adds the connection;
  - `Release` marks the node released, and makes the lifetime walk due (§ Connections).
- **A command it cannot apply is refused and counted,** never applied to another node and never a trap: a make into a
  slot that holds a node; a connection naming a node it does not hold at that generation, one it holds already, or one
  past its declared connections; and a release of a node it does not hold at that generation, or has released. No
  call can send one, so each would be the package's bug, and the count is how it is seen.
- **The way back** is a `Ring` of `audio::graph::Event`: `Freed(node)`, a source's `Started(node, frame)` and
  `Ended(node)` (§ The render and the first source; decision 111), and `CurveDone(buffer)`, a curve the audio side reads
  no more (§ Parameters; decision 51). Each later kind arrives with what sends it (decision 9): an error, a block handed
  back. **It always has room for a report:** its capacity is three times the node capacity and once the buffer capacity
  (`reportsFor`), on the far side as on the shared route. A node reports its start at most once, its end at most once
  and its freeing at most once, and a curve at most once, before the program side reads the reports, since only that
  read lets its slot, or its buffer's place, be taken again. A refused command reports nothing, but a refused curve, which still gives its
  place back.
- **The program side's read,** `ContextState.poll()`, takes each report in the order the audio side made them, and a
  node freed gives its row back to the table at the next generation. Its public caller is `update()` (AUD-5). Until the
  read, the row stays held, so a context whose rows are all released refuses a make.
- **Tested** (`tests/src/audio_side_tests.kama`, the `audio side` cases, 11 of them: the first seven seen red against a
  stub first, the next two against the mutation each was written for, and AUD-43's two, the walks' against the walks
  over every slot, and again against the walks over every node held (decision 120), and the last against the mutation
  it was written for):
  - a quantum applies what a flush published before it, each command once, and nothing still in the backlog; the ring
    it empties takes the next flush;
  - a gain released is freed at once, its report read only after the quantum, and its row back only after the read;
  - a node released in a later quantum is freed in that quantum;
  - a copy's drop sends nothing, and the audio side keeps the node;
  - every row released in one quantum is reported, the way back holding a report for each, and every row comes back;
  - a freed slot's next node takes the next generation, and a release of the earlier one is refused and cannot reach it;
  - a release of a node never made, a release at a later generation and a make into a held slot are each refused and
    counted, and change nothing;
  - a refused release reports nothing, so with one row the node's own report still fits beside it;
  - the way back holds a report for every row whatever the command ring's size: with a ring of 1, four releases in four
    quanta wait, unread, until one read frees all four rows;
  - a quantum walks what changed, never the declared slots (AUD-43) nor every node held (decision 120): the quantum
    after three gains' makes ends no parameter and stages four owners' rows, theirs and the listener's in the
    snapshot's other copy, at 1,024 declared nodes as at 8, and the one after it walks nothing; once two of the gains
    are freed, two and then nothing (its two walks visited 8 slots a quantum until then, and 2,049 and 17 before
    AUD-43);
  - a node in a slot past as many as are held settles its automation: once two of three gains are freed, a new one
    takes slot 3 while three nodes are held, and its first set leaves once its second has begun.

  The `nodes` cases cover the state's two new parts, six allocations in all, each in turn refused with what came before
  it given back.

### The work that follows what changed

**A quantum and an update visit what has something to do, never every node held nor every parameter declared**
(decision 120). Four lists, each threaded through state its side keeps already, stand for four walks, and none changes
a sample, a report or a value read: what a list leaves out is what its walk would have left as it is.
- **The parameters with something to do** (the audio side, `audio::graph::Automation`). A parameter joins their list
  when a command gives it work: its node's make, which resets it, a value assigned, or an event added, a set, a ramp,
  a target, a curve or what a hold adds. A cancel or a hold changes nothing in a parameter at rest, and lists none:
  such a parameter has at most one event, whose value it holds, and either call keeps it, cuts it, or, a ramp, ends
  it sooner at that value. A quantum's end keeps the value of each parameter listed and drops the events the rule has passed
  (§ Parameters, The pool and the one rule), and a parameter it then finds **at rest** leaves the list: one with no
  event, or with one alone, at or before the quantum's first frame, that is a set, a ramp's end or a curve's end, so
  nothing more changes its value. A target never rests, its value still moving. A parameter off the list keeps the
  value and the snapshot's value its last quantum's end left.
- **The owners by when their rows last changed** (the audio side, `audio::graph::Engine`). An owner is a node or the
  listener: its rows of the snapshot are its own and its chunks'. It goes to the head of the list, stamped with the
  quantum, when it is made, when a chunk is chained to it, when a quantum's end changes the bits of one of its
  parameters' values in the snapshot, and when its playback's buffer, its playhead or its count of starts changes; a
  freed node leaves it. Each of the snapshot's three copies has the quantum it holds every row as of. A stage writes
  the header, then walks the list from the latest change back to the staged copy's quantum, writes those owners'
  rows, and stops (`TripleBuffer.staging()` names the copy). So a copy however old, one the program's take let go
  many quanta before, is whole once staged, and no stage visits a node at rest once its rows are in all three copies.
- **A source at rest is passed by the render** (the audio side). A constant source, a buffer source or a voice not
  started, or ended, reads no input and makes silence, so the render passes it once its output is silent: its node is
  not read, its parameters are not computed, and it feeds nothing. A source at rest that a connection feeds, which no
  call can make, is rendered all the same, its output then not silent. Every other node is rendered as before.
- **The update's list** (the program side, `ContextState`). A parameter joins it when a call schedules on it, and an
  update places the calls waiting behind a change from now, and drops the events passed, for the parameters listed
  alone; one leaves when it has no call waiting and its timeline holds at most the one event the rule keeps.
- **The far side's post walks the owners changed since its last post** (§ The far side, `audio::graph::Far`), and
  still sends only the rows that differ from those it last posted.
- **What it costs:** 16 bytes a node row, its stamp and its two links among the owners, and 4 a chunk, its owner; a
  parameter's link on each side is in its state, which grew by none, the audio side's where the frame of its
  snapshot was, which nothing read. The links are 32 bits wide, so a context names at most 2^31 − 1 parameters and
  events (§ `audio::OfflineAudioContext`, What a make answers instead). A wasm build is 6.2 to 6.3 KB larger before
  compression (`examples/loop/web-size.json`).
- **What it saves,** counted under cachegrind, the release build on the pin, aarch64 Linux, a quantum:

  | Holding | Before | After |
  |---|---:|---:|
  | one gain | 138,106 | 3,527 |
  | one gain and 64 voices never started | 226,106 | 6,023 |
  | one gain and 64 voices played out | 223,098 | 6,023 |
  | 64 voices playing, placed | 2,016,713 | 1,836,181 |
  | 64 voices playing, unplaced | 1,440,523 | 1,259,991 |
  | 64 buffer sources into gains into panners | 2,297,801 | 2,070,933 |

  A voice at rest costs 39 instructions a quantum, the render's two passes over its slot, where it cost 1,375: its
  fifteen parameters' quantum end, its rows staged and the render's visit. Most of a bare context's count was its
  update's, every declared parameter placed and dropped at each. `examples/loop`'s render is 4.2 % fewer instructions
  a second of audio and `examples/sfx`'s 74.5 % fewer, sfx updating every quantum (the peers read and the prototype
  measured are RESEARCH.md § 24.4).
- **What stays:** a parameter a `setTargetAtTime` drives is ended every quantum for as long as the target is its last
  event, as Web Audio's target never arrives; a source paused is rendered each quantum, though its rows are staged
  only when its playhead moves; and a node that is not a source is rendered whether or not anything feeds it.
- **Tested** (`tests/src/rest_tests.kama`, the `rest` cases, 14 of them: four seen red by their counts against the
  walks over every node held, and ten written for the mutations (§ Proved by mutation), the four of a playback's rows
  past the first, the one of two owners, the two of what no call sends and the three of what the lists leave out;
  the counts are read through `workedIn` and `settledIn`, and the oracle through `restBrokenIn`):
  - holding three gains and four voices never started, the quantum their makes land in ends each parameter made once
    and stages the eight owners' rows, the listener's among them; the next stages them in the snapshot's other copy;
    and from then on a quantum ends no parameter, stages no row and renders the gains and the destination alone. The
    copy an update lets go is staged, once, in the quantum it comes back in;
  - a parameter is ended while it has something to do: a set for one quantum; a set four quanta on for five, its
    rows staged only in the quantum from its frame and the one after, the other copy; a ramp five quanta long for
    six; a curve three quanta long for four; and a target at each of forty;
  - a playing buffer source's rows are staged each quantum, then once more for its end in the other copy, then never;
  - a source paused with no fade is still rendered each quantum, and its rows staged in none once its playhead
    holds, then each quantum again once it is resumed;
  - a source playing at a rate of 0 is rendered each quantum, its playhead still, and its rows staged in none;
  - a start with no buffer, for a time yet to come, changes its source's rows, the start they publish counted, and so
    does the buffer then set on it, its playhead published, though no playhead moved; each is staged once a copy;
  - a source stopped before its start and started again once its end is read has its rows staged for the cue;
  - an owner changed in the quantum a copy was last staged in is not staged into that copy again: of two gains set
    two quanta apart, the second's stage writes the second's rows alone;
  - a source at rest that a forged connection feeds is rendered all the same, and counted so: a started constant of
    0.75 forged into a constant never started is heard at the destination as it is, and forged into a voice never
    started whose level is 0.5, at 0.375, as before the render passed a source at rest;
  - a chunk chained in a later quantum than its node's make changes its owner's rows though no value in them did: a
    panner forged with no chunk, then given the chunks a freed panner left, has every row its own;
  - an update places and drops for the parameters with work alone, and for none with nothing scheduled;
  - a copy of the snapshot however old is whole once staged, so an update made late reads every value as last set;
  - over 40 seeds of 160 rounds each, gains, constants, buffer sources, panners and voices made into the destination
    and let go, their parameters and the listener's set, scheduled with an event of each kind, cancelled, held and
    changed from now, a voice's and a panner's attributes set, and their sources started, stopped with a fade or
    none, paused, resumed and looped, all at random, one to three quanta between updates, in the tests' poisoned
    memory: after every update the oracle finds
    each list whole and nothing left out that its walk would have changed: every parameter off the audio side's list
    at rest, its value and its snapshot's the one its timeline gives, every node the render passes a source at rest
    and no other, every row of the copy the update took the row a whole stage would write, and every parameter off
    the update's list with no call waiting and nothing to drop;
  - so too in a render under way, a quantum an update.

  The `capacities` cases hold the links' bounds: a pool of 2^31 parameters, one whose rows hold 2^31 with the 20 a
  context of 4 nodes holds before it, and 2^31 events are each `OutOfMemory` with only the four parts drawn before
  the rows are counted taken, and given back, while the largest the links name, rows of 2^31 − 2 parameters and
  2^31 − 1 events, go on to ask for their memory. The `triple` cases hold the named copy
  (§ `audio::rt::TripleBuffer<H, R, A>`), and the `by message` cases the far side's walk (§ The page route by message).

## Connections

**A node's output connected to another node's input, cut again, and the lifetime rule it brings** (decisions 3, 4, 6,
8, 34, 52 and 133; Web Audio's `connect(destinationNode)` and `connect(destinationNode, output, input)`, `disconnect()`,
`disconnect(destinationNode)` and `disconnect(destinationNode, output, input)`).

### `audio::AudioNode`

**A contract every node implements,** as Web Audio's `AudioNode` is the base of every node. kama's inheritance cannot
carry it, since a derived type may add no public member and each node adds its own. Its members:
- `connect(destination:)`, which takes any node with an input;
- `disconnect()` and `disconnectFrom(destination:)`, which cut every connection out of the node, or the one to
  `destination`;
- `connectAt(destination:, output:, input:)` and `disconnectAt(destination:, output:, input:)`, which name the output
  and the input a connection runs between;
- `numberOfInputs()` and `numberOfOutputs()`, Web Audio's: a gain and the destination have one of each, a source no
  input and one output, and a compressor made with a key two inputs and one output;
- `linkFor(key:)`, the node's context and id. Its key's type is in `audio::graph`, so only the package can call it.

### `connect(destination:)`

- **It connects the node's output to `destination`'s input,** as Web Audio's `connect(destinationNode)` does with its
  `output` and `input` both 0. kama has no default arguments and no overloading, so the form that names them is
  `connectAt`.
- **It answers `Result<Unit, AudioError>`** where Web Audio returns the destination: a refusal is an answer, never a
  trap, so there is no chaining.
- **It is recorded on the program side, and its command added to the backlog;** a flush sends it, and the audio side
  adds the connection in the quantum it lands in (decision 32).
- **A connection made twice is one,** and the second connect is taken and sends nothing, as Web Audio ignores "multiple
  connections with the same termini". The reverse is another connection, and a node may connect to itself, or into a
  cycle. A node is connected to itself through a second handle on it (`GainNode again = copy node;
  node.connect(destination: again)`): kama lends one name to be written through once in a call. The render will mute a
  cycle with no delay in it, as Web Audio's rendering algorithm does.
- **What it refuses, changing nothing,** checked in this order:
  - a node of another context, as `InvalidAccess`, Web Audio's `InvalidAccessError`. Contexts are told apart by their
    state's address;
  - a node with no input, a source, as `IndexSize`, Web Audio's `IndexSizeError` for an input out of bounds;
  - a full backlog, as `TooManyCommands` (decision 8);
  - every declared connection held, as `TooManyConnections` (decision 6). A connection already held is taken even then,
    since it adds none.

### `connectAt(destination:, output:, input:)` and `disconnectAt(destination:, output:, input:)`

**Web Audio's `connect(destinationNode, output, input)` and `disconnect(destinationNode, output, input)`** (decision
133), for a node with more than one input: so far, a compressor made with a key, whose input 1 is its key.
- **`connect(destination:)` is `connectAt` at output 0 and input 0,** and each does what the other does at those: the
  same connection, held once.
- **A connection is from one output to one input,** so two nodes may hold one to each of the second's inputs, each made
  and cut apart, each one of the declared connections.
- **An input is a node's own,** mixed apart from its others: what feeds one never sounds in another. Every input mixes
  what feeds it by the same rule, Web Audio's up- and down-mixing.
- **Each refuses, changing nothing,** what `connect` and `disconnectFrom` do in their order, and an output or an input
  out of bounds, below 0 among them, as `IndexSize`, Web Audio's `IndexSizeError`: after a node of another context, and
  before everything else. Every node has one output, so an output past 0 is always out of bounds. `disconnectAt` answers
  `InvalidAccess` for a connection not held, though another of the node's inputs is fed by the same node.

### `disconnect()` and `disconnectFrom(destination:)`

- **`disconnect()` cuts every connection out of the node,** Web Audio's `disconnect()`, and
  **`disconnectFrom(destination:)` every one to `destination`,** whichever of its inputs each goes to, Web Audio's
  `disconnect(destinationNode)` (decision 52: kama has no overloading, and `disconnect()` is the form programs write
  most). The form naming an output and an input is `disconnectAt`, above; the forms naming an output alone or a
  parameter come with the first node or connection that needs them.
- **Each answers `Result<Unit, AudioError>`,** as `connect` does.
- **A cut is taken out of the program side's record at the call,** so its declared connection is free at once, and its
  command, `Disconnect(from, to, input)` or `DisconnectAll(from)`, is added to the backlog, one command however many
  connections it cuts, `disconnectFrom`'s naming every input at once. A connect behind it lands behind
  it, so the audio side never holds more than it declared. The audio side cuts in the quantum the command lands in
  (decision 32), at once, with no fade, as every browser does.
- **`disconnect()` refuses nothing Web Audio's refuses,** so with nothing to cut it is taken and sends nothing, the
  backlog full or not. With something to cut, a full backlog is `TooManyCommands`, changing nothing.
- **What `disconnectFrom` refuses, changing nothing,** checked in this order:
  - a node of another context, as `InvalidAccess`. Contexts are told apart before the connections, since the other
    context's node may carry the slot and generation of the node this one's connection goes to;
  - a node this one's output does not go to, a source among them, as `InvalidAccess`, Web Audio's InvalidAccessError
    (Chromium's and WebKit's find no input to cut, so a source is not `connect`'s `IndexSize`);
  - a full backlog, as `TooManyCommands` (decision 8), after Web Audio's refusals.
- **What a cut does on the audio side:** the order's search is due, so a cycle cut is unmuted and back in the order,
  and a node's channels are its remaining inputs' from that quantum. A cut from all also makes the lifetime walk due,
  since a released node it fed may be fed by nothing that can sound any more. A cut naming a destination does not:
  the program held that node at the call, and its release, if any, comes after the cut, so the node can still sound
  and keeps what it feeds.
- **The audio side refuses and counts a cut it cannot make,** which no call sends: one naming a node at another
  generation, one of a connection it does not hold, and one from all of a node with no connection. So it does a
  connection to an input its node does not have, since an input past the first is memory of its node's.

### The connections on each side

`audio::graph::Connections` is a fixed pool of `connectionCapacity` connections, with a list of each node slot's
outputs, drawn from the program's memory at the make. Each side holds one:
- **the program side's** answers at the call whether a connection is held already and whether a declared one is free.
  A cut gives its connection back at the call, and a freed node takes its connections with it when the way back is
  read, so they come back then;
- **the audio side's** is what the lifetime walk follows, and a node it frees takes its connections with it at once.

**A connection is 16 bytes:** its destination's id, the connection after it in its list, and its destination's input,
the last two in 32 bits each, so a context declares at most 2,147,483,647 connections, and more is `OutOfMemory` at its
make.

**A slot's list is the connections of the node in it, and they leave with it.** Only outputs are listed, and a
connection records only where it goes, its destination's id and input. Each slot counts the connections into it, 8 bytes
a slot on each side (AUD-53), so the lifetime walk tells a released node fed from outside the released ones without a
list of inputs. Freeing a node takes its slot's whole list out before the slot can be taken again, and a node is freed
only once nothing that can sound feeds it, so every node connected into it is freed in the same walk and takes its own
list out. Every caller names a node it holds.

### The lifetime rule

**The audio side keeps a released node while a node that can sound feeds it, through any chain of connections**
(decision 4; Web Audio's normative "actively processing" and its non-normative dynamic lifetime, where a node is
deleted once nothing references it and then disconnects its outputs).
- **What can sound, of itself:** so far, a node the program holds. A playing source and a tail still ringing join it
  when they come.
- **A node's own outputs keep nothing alive,** so a released node feeding a held one is freed at once.
- **A released cycle that nothing feeds is freed whole,** though each of its nodes feeds another. A count of live
  inputs alone would keep it forever, which is why the rule is a walk.
- **The walk:** in a quantum that applied a release or a cut from all, or after one in which a released source ended,
  the engine walks the released nodes it holds, which it lists as each is released and takes off the list as each is
  freed, so a walk passes over no node the program holds (AUD-53). Every node the program holds can sound, so a chain
  from a node that can sound into a released one enters the released ones at one that can sound of itself, a source
  started and not ended, or at one fed from outside them: its count of inputs is more than the connections into it
  from released nodes, which the walk counts along their outputs. The walk marks those, then every released node they
  reach along the outputs, with an explicit stack in its marks' storage, so it neither recurses nor allocates; then it
  frees every released node it did not reach, taking its connections out and reporting it on the way back, in the
  order of its list. Any other quantum does not walk. The end of a source the program
  still holds walks nothing: a source held can start again (decision 115), so it can still sound, and its end changes
  nothing the walk decides (AUD-53). A mixer's voice nodes are never released while it lives, so none of their ends
  walks.
- **What it costs:** three passes over the released nodes and their outputs (count, mark, free), and none over a row
  the program holds or an empty one; its list, its marks and the input counts are the node row's 40 bytes for it, and the
  destination's slot holds its input counts too. Measured as the whole update of the quantum that applies a released
  source's release, then of the one after its end (`.scratch/aud53/released-*`, release builds, the commit before
  AUD-53's second part and after it, alternated twice, each figure a median of 1,500 after 5,000 repetitions, since
  for about the first 3,000 quanta of a program V8 runs both builds' render in its baseline code at about twice the
  time; the M4, 2026-12-21):
  - a release's update: natively 0.88 µs at 96 rows and 0.88 to 1.25 at 4,096, from 0.96 to 1.04 and 7.6; on wasm
    under node 1.00 to 1.04 µs and 0.96, from 1.17 to 1.25 and 8.5;
  - an end's update: natively 0.21 to 0.33 µs at 96 rows and 0.21 to 0.29 at 4,096, from 0.29 to 0.33 and 6.9; on
    wasm 0.29 to 0.33 µs at both, from 0.46 to 0.50 and 7.8.
- **Tested** (`tests/src/connect_tests.kama`, the `connect` cases, 17 of them, each seen red against a stub first, or,
  for the last two of the calls' and the first here, against the mutations they were written for):
  - 2^31 connections are `OutOfMemory` before their memory is asked for, where 2^31 - 1 are asked for, 16 bytes each;
  - the options declare 4,096 connections by default;
  - a connect adds its command behind the makes, and only a flush sends it;
  - a connection made twice is one, also when repeated after a later connection from the same node, and the reverse
    and a node's loop to itself are others;
  - a node of another context is refused as `InvalidAccess`, both ways, and nothing is sent in either context;
  - with every declared connection held, a new one is `TooManyConnections` and a held one taken;
  - a full backlog is `TooManyCommands`, checked first, and the refusal takes no connection; with the backlog and the
    connections full at once, the backlog answers, and once a flush empties it, the connections do;
  - a released node fed by a held one is kept, and freed with its feeder;
  - a chain of released nodes is kept while its head is held, and freed whole after it;
  - a node's own outputs keep nothing alive;
  - a released cycle nothing feeds is freed whole, and one fed by a held node is kept, then freed whole with its
    feeder;
  - a released node connected only to itself is freed;
  - a freed node's connections go with it on both sides: the program side counts them until the way back is read, and
    the audio side has room for the next;
  - the audio side refuses and counts a connection naming a node at another generation, one it holds while it has room
    for more, and one past its declared, keeping what it holds, and a second release of a node it has released and
    still keeps;
  - a held node feeding two released nodes keeps both, and every declared connection comes back on both sides once all
    three are freed;
  - a freed node's slot, taken again, starts with no connections.
- **Tested** (`tests/src/walk_tests.kama`, the `walk` cases, 5 of them; through the tests' seam, the rows the last
  quantum's lifetime walk passed over, each released node once and each it reached along an output once more,
  `worked(what: 3)`, and the tests' oracle, which runs the walk as it was, over every row, before each quantum's walk on
  the same graph and counts the slots where the two free differently, and each row marked listed that is not the one
  at its place in the list of released nodes; before its first comparison it answers -1. The oracle is built only under the package's flag `AUDIO_TEST_ORACLES`, which the tests' manifest
  turns on, so nothing in a program's build calls it and its code is not linked; without it the seam answers -1 and
  the random case fails):
  - a source still held walks nothing at its end, a buffer source's or a constant's (red against an end that made the
    walk due whether or not its source was released);
  - a released source's end walks in the quantum after, over the two released nodes, and frees it and the released gain
    it fed; the releases' walk passes over the two and reaches the gain from the playing source (red against the walk
    over every row);
  - a released gain a held source feeds is kept past the source's end, and freed at the source's release (red against
    both);
  - a walk passes over the released nodes alone, at 96 rows and at 4,096: two released, one fed by a held node and
    feeding the destination, which the walk does not follow into, the other freed; then the held one cut from all, the
    fed one freed (red against the walk over every row);
  - random graphs of gains and constants made, connected, cut, cut from all, ended and released at random, the
    destination's own connections among them, free in each quantum what the walk over every row frees, from each of 40
    seeds, and, once the destination is cut and every node let go, everything (green on the walk as it was, which it
    holds to itself, so proved by mutation).
- **Tested** (`tests/src/disconnect_tests.kama`, the `disconnect` cases, 12 of them, each seen red against a stub
  first):
  - every node's two forms, a gain's, a constant's, a buffer source's and the destination's, send their commands in
    order, and only a flush sends them;
  - with nothing to cut, `disconnect()` is taken and sends nothing, with the backlog full too, on the destination, and
    once a node's last connection is cut;
  - a destination not connected is `InvalidAccess`: one never connected, one that only feeds the node, a source, and a
    connection cut already; nothing is sent, and the connection the other way is still held;
  - a node of another context is `InvalidAccess` both ways, though it carries the slot and generation of the node
    this context's connection goes to, which is still held;
  - a full backlog is `TooManyCommands` after Web Audio's refusals, for both forms, and cuts nothing;
  - a cut gives its connection back at the call, so a connect behind it is taken before any flush, and the audio side
    holds them all and refuses none;
  - a cut from all frees, in the quantum it lands in, a released chain nothing that can sound feeds any more, and keeps
    a released node another held node still feeds;
  - a cut into a held node frees nothing, the cut of a node's newest connection keeps its older one on both sides, and
    the held node's own release then frees what it fed;
  - a cycle cut, and a node's loop to itself cut from all, are each unmuted and back in the order, each in a quantum of
    its own;
  - the destination's cut from a cycle unmutes it from the quantum the cut lands in, heard in the render;
  - a node's channels are its remaining inputs' after a cut, heard in a 5.1 render: a stereo feed in the front, then a
    mono one in the centre alone;
  - the audio side refuses and counts a cut naming another generation either way, of a connection it does not hold,
    and from all of another generation or of a node with no connection, and keeps the connection it holds.

  The `nodes` cases cover the context's eleven parts, each in turn refused with what came before it given back, and a
  connection capacity's range.

## The offline render

**An offline render is a request the program polls, advanced by `update()`** (decision 37, with decisions 6, 9, 10 and
32), as `@kama/gpu`'s requests are polled: kama has no promises, and the package starts no thread.
- **`OfflineAudioContext.startRendering()`** starts the render and renders nothing. It answers
  `Result<RenderRequest, AudioError>`; a second start is `InvalidState`, Web Audio's `InvalidStateError`.
- **`OfflineAudioContext.update()`,** the program's call once a frame:
  - flushes the calls made since the last one (decision 33);
  - once the render has started, renders whole quanta on the calling thread, each applying the commands that landed
    (decision 32) and copied into the output a channel at a time, until this update has rendered at least
    `framesPerUpdate` frames or the end. The last quantum stops at the length. Before the start it renders nothing, and the flushed commands wait in
    the ring for the render's first quantum;
  - reads the way back (decision 9).
- **`RenderRequest.poll()`** answers `RenderStatus`: `Pending(framesRendered)`; `Suspended(framesRendered)`, stopped at
  a suspend's frame until `resume()`; or `Ready(buffer)` with the `AudioBuffer`, again at every poll after.
- **What the render makes:** each quantum the render runs the order over a block per node (§ The render and the first
  source), and the destination's block is copied into the output: its sum, or silence, written, when nothing reaches
  it (the tests' allocator poisons every block it hands out). The block is read once a quantum, as a device reads it,
  and each channel's run copied whole, one `copyElements`, a `memcpy` (AUD-44): a sample at a time through two checked
  calls was 39 % of the loop's offline render on the Mac. A quantum is Web Audio's 128 frames until the engine's
  declared block (decision 15, AUD-51).
- **`suspend(suspendTime:)`,** Web Audio's `suspend(suspendTime)`, schedules a stop at the time's frame, quantized up
  to a quantum. It answers `Result<Unit, AudioError>`:
  - Web Audio's four refusals are `InvalidState`: a frame negative (or a time NaN, infinite, or past 2^51 frames), at
    or before the current time, at or past the end, or held by another suspend. They are checked first;
  - every declared suspend held is `TooManySuspends` (decision 6). A suspend reached gives its place back.
- **The render stops on reaching the frame,** after the quantum before it, whatever the update's declared frames:
  `poll()` answers `Suspended` at once, and updates flush and read the way back but render nothing. The calls made
  until `resume()` land in the quantum at that frame. Suspends scheduled out of order stop in order.
- **`resume()`,** Web Audio's, goes on rendering. It is `InvalidState` before the start, and taken, changing nothing,
  while the render runs.
- **`holdUntil(time:)`,** the package's own (AUD-54; decision 124), holds the calls made from now until the render
  reaches the time's frame, rounded up to a quantum as a suspend's is: they land there together, in the order they were
  made, however many updates render before it, as a live run's landed where its device next rendered. `examples/sfx`'s
  replay of a live run lands each update's calls where the live one's did with it. It answers `Result<Unit, AudioError>`:
  - `InvalidState` for a time negative, NaN, infinite or past 2^51 frames, or a quantum before the frames rendered, at
    the end or past it; `TooManyCommands` with the backlog full. A refusal holds nothing;
  - a hold at the frames rendered holds nothing, and calls made before a hold land as they would;
  - the render is not held: an update renders its declared frames and reads the way back at its own playhead;
  - holds stack: each lands its calls at its own frame behind the earlier's, and a hold behind an earlier one's frame
    lands its calls with the earlier one's, since calls land in the order they were made.
  
  It sends a `LandAt` at the frame before the calls it holds, and the audio side, draining the ring at a quantum's
  top, takes nothing behind one whose frame is past that quantum's until a quantum begins there: the engine keeps
  that frame, 8 bytes. A real-time context has none; its device's clock places its calls.
- **`currentTime()`,** Web Audio's `currentTime`, is the frames of the quanta rendered over the sample rate, in seconds:
  the time of the frame after the last block the graph processed, so after a last quantum the output holds only part
  of, the whole quantum. It is the snapshot's playhead, taken at the end of each update, as a real-time context's is.
- **A time becomes a frame by decision 3's one rule,** settled here, its first use: the first frame whose own time, the
  frame divided by the rate in float64, is at or after the time (`audio::graph::frameAt`). A time made from a frame,
  `frame / rate`, lands on that frame, though about one frame in six at 48 kHz multiplies back off by a little (322,579
  of the first 2,000,000), which a plain round-up of `time × rate` would put a frame late, a quantum late on a quantum's
  edge. A time between two frames' times lands on the later. The search steps only up from the floor of the product,
  which a float64 cannot overshoot by a frame below 2^51 frames, about 1,500 years at 48 kHz; past that a time is
  refused. Every later timed call, a source's start and a parameter's events, uses the same rule.

### `audio::AudioBuffer`

**Web Audio's `AudioBuffer`:** samples in channels of a length at a sample rate.
- **A counted resource** (decision 4), `Copyable` with a bare hand-off that moves. `copy b` shares its samples,
  channel-planar `float32` drawn from the program's memory, and they go back at its last drop. It outlives the context
  that made it.
- **A program makes one with `AudioBuffer.make(options:)`, Web Audio's constructor** (decision 44), from
  `AudioBufferOptions.make(length:, sampleRate:)`, whose `numberOfChannels` is Web Audio's 1 and whose `memory` is the
  global heap by default. Its samples, the block that counts them and the box its handles share are drawn from that
  memory, never a context's, so it belongs to no context; every sample is 0, as Web Audio's are. Its shape takes the context's ranges
  (`shapeSupported`): outside them it is `NotSupported`, drawing nothing; with no room for the samples or their block
  it is `OutOfMemory`, the samples given back if only the block had no room, and so is a length whose samples no
  `isize` can count, before the memory is asked. An offline render makes one too, its output.
- **What it answers:** `sampleRate()`, in Hz; `length()`, the frames each channel holds; `duration()`, in seconds, a
  `float64`; and `numberOfChannels()`.
- **`copyToChannel(source:, channelNumber:, bufferOffset:)`** is Web Audio's: it copies as many frames of `source`, a
  `View<const float32>`, as fit from `bufferOffset`, and leaves the rest of the channel, and every other, untouched;
  an offset at or past the end copies nothing. Its refusals are `copyFromChannel`'s, `IndexSize`, writing nothing.
- **A write into samples a context holds for a playing source goes to a copy** (decision 45): a new block drawn from
  the buffer's memory, its samples copied, and every handle of the buffer turned to it, while the source plays the
  block it took and lets it go when it is done. Later starts take the copy. With no room for the copy the write is
  `OutOfMemory`, and nothing changes. A buffer no source holds is written in place, drawing nothing. So a buffer's
  handles share a box, `Samples`, over the block they see now, `SampleData`, which the contexts holding it count.
- **Web Audio's `getChannelData` for writing is a guarded window** (decision 48): `borrow b.channelsMut() as w {
  borrow w.viewMut() as v { … } }`, `v` a `View<float32>` of every channel's frames, one channel after another, a
  channel a `.slice` of it, written in place with no copy. Its mint, through the package's `@viewable` contract
  `SamplesWritable`, returns a guard, `ChannelsMut`, a `type view` whose destructor closes it once on every path out
  (kama's KR-124). Opening it makes the samples the buffer's own, a copy when a context holds them for a playing source
  (decision 45); with no room for the copy it opens over no samples and its `opened()` answers `OutOfMemory`. While it
  is open, `writing()` is true through every handle, and a source's start on the buffer, or a set of it as a source's
  buffer, is `InvalidState`, changing nothing; after it closes both are taken. Web Audio would take the buffer and drop
  the window's later writes unseen. Two nested windows, since kama mints a view with no argument, and only from the
  type it views.
- **`copyFromChannel(destination:, channelNumber:, bufferOffset:)`** is Web Audio's: it copies as many frames as fit
  from `bufferOffset` into `destination`, a `View<float32>`, and leaves the rest of it untouched. An offset at or past
  the end copies nothing. A channel the buffer does not have is `IndexSize`, Web Audio's `IndexSizeError`, and so is an
  offset below 0, which Web Audio's unsigned argument cannot be. kama has no default arguments, so the offset is always
  named.
- **Tested** (`tests/src/render_tests.kama`, the `render` cases, 13 of them, each seen red against a stub first but the
  start's, which the mutations prove, or, for three before the last, against the mutations they were written for, and
  the last against the copies of a sample at a time):
  - the options declare 8,192 frames an update by default;
  - a start renders nothing, and the request is pending at 0;
  - updates before the start render nothing; after it, each update renders whole quanta up to its declared frames, and
    the last stops at the length: 1,000 frames at 256 an update are pending at 256, 512 and 768, then ready;
  - 200 frames an update render two quanta;
  - the ready buffer holds the context's channels, length and rate, its duration their quotient, and every sample of
    every channel is silence; it answers again at the next poll, and an update after the end renders nothing;
  - a second start is `InvalidState`, and the first request still renders;
  - an update flushes, renders and reads the way back: a make before the start is applied, and a drop is freed and its
    row back after the next update;
  - `copyFromChannel` copies what fits from its offset, leaves the rest untouched, copies nothing from the end, and
    refuses channel 2 of 2, channel −1 and frame −1 as `IndexSize`, writing nothing. Each channel's last frames are
    marked apart first, so a copy from the wrong channel or frame shows;
  - the buffer outlives its context and request: its two blocks are all that is still out, a copy keeps them out after
    the original's drop and reads as before, and they go back at its last drop;
  - the last quantum stops at the length: a mark at each channel's frame 0, where channel 0's overrun and the last
    channel's wrapped overrun would land, is still there when the render is ready;
  - with less than a quantum left the render is still pending: 300 frames at 128 an update are pending at 256;
  - each channel adds its length to the output, and each channel a node carries a quantum to every slot: two channels
    of 1,000 frames take 4,000 bytes more than one, every node carrying two by default, and three 6,560 more than two,
    their length and a quantum for each of the 5 slots;
  - an update copies each quantum's block into the output a channel at a time: three channels of 300 frames, three
    quanta, are nine copies, none before the start and none once the render is done (AUD-44).

  The `nodes` cases cover the fifteen parts (sixteen since the render's order), a `framesPerUpdate` or `suspendCapacity` below one, and an output of 32
  channels of 2^62 frames, `OutOfMemory`. A `command-ring` case covers a capacity whose bytes no `usize` can hold.
- **The program's buffers, tested** (`tests/src/buffer_tests.kama`, the `buffer` cases, 8 of them, each seen red
  against a stub first, the two copies' against the make built and the copy stubbed):
  - the options take Web Audio's one channel, and a make with them is made, from the global heap;
  - a make holds its channels, length and rate, its duration their quotient, and every sample is 0, the tests'
    allocator poisoning every block;
  - Web Audio's ranges, each refusal `NotSupported` and drawing nothing, each bound made: 0 and 33 channels, a length
    of 0 and −1, 2,999 and 768,001 Hz, NaN and both infinities;
  - the samples and their block are two blocks of the options' memory, a second channel 1,200 bytes more at 300
    frames; a copy shares them past the original's drop, and they go back at the last;
  - at every budget below the make's need it is `OutOfMemory` with nothing left out, and at the need it is made;
  - 32 channels of 2^62 frames are `OutOfMemory` before the memory is asked;
  - `copyToChannel` copies what fits into channel 1's last three frames and channel 0's first eight, each other frame
    and channel still 0, and nothing at or past the end;
  - its refusals, channel 2 of 2, channel −1 and frame −1, are `IndexSize`, the buffer still silent.
- **Suspending, tested** (`tests/src/suspend_tests.kama`, the `suspend` cases, 12 of them, each seen red against a
  stub first, or, for the two at each quantum's first frame after its start, against the rule they were written for):
  - the options declare 64 suspends by default;
  - the render stops at the frame though the update's declared frames would take it to the end, renders nothing while
    suspended, and goes on once resumed;
  - a make while suspended is not applied before the resume, and is in the first quantum after it;
  - frames 100 and 128 stop at 128, frame 129 at 256, and a time between frames, 1,024.4, at 1,152; frame 128 is
    refused once frame 100's suspend holds its quantum; suspends scheduled out of order stop in order;
  - every quantum's own time, `k × 128 / rate`, stops the render at that quantum, and every quantum's first frame after
    its start, `k × 128 + 1`, at the next: 255 suspends each, at 48 and 44.1 kHz;
  - Web Audio's refusals, each `InvalidState` and changing nothing: a negative time, NaN, 10^300 s, infinity, frame 0
    before the start, the end and a frame quantized to it, a frame another suspend holds, and, once rendered to 256,
    frames 128 and 256;
  - a resume before the start is `InvalidState`, and one while running changes nothing;
  - with every declared suspend held, one more is `TooManySuspends`, and a reached one frees its place;
  - the current time is the frames rendered over the rate, and after a last quantum of which a render of 200 frames
    keeps only 72, the whole quanta's, 256 frames.

## The destination and the render's order

**Every context has a destination, and its render runs its nodes in Web Audio's order** (decisions 3, 4, 6 and 37; Web
Audio's `AudioDestinationNode`, its `destination` attribute, and its rendering algorithm's ordered node list).

### `audio::AudioDestinationNode`

- **The context's own node, made with it.** A program reaches it as Web Audio's `destination` attribute,
  `context.destination()` (`BaseAudioContext`'s member), and never makes or releases one. So it takes no row in the
  program side's table: `nodeCapacity` counts the nodes a program makes. The audio side holds it from the make, at the
  slot past the table's rows (its id that slot at generation 1), and no command makes it.
- **A handle holds the context's state,** as a node's does, `Copyable` with a bare hand-off that moves. Dropping every
  handle releases nothing, so the destination is never freed, and it can always sound (§ The lifetime rule): a
  released node it feeds is kept, and a released node feeding it is freed, since a node's outputs keep nothing alive.
- **One input and one output,** Web Audio's: a node connects to it, and it connects onward, through `AudioNode`'s
  `connect(destination:)` with its refusals. Its output is its input's sum (with the render's samples, to come).
- **Its channels are the context's:** `channelCount()` and `maxChannelCount()` both answer `numberOfChannels`, Web
  Audio's for an offline context, whose mode is `explicit` and interpretation `speakers` and cannot change. The mode,
  the interpretation and a setter come with the channel rules and the real-time context.

### The render's order

- **Every node the audio side holds, each after every node that feeds it,** whether or not it reaches the destination:
  Web Audio's processing happens "regardless of whether these outputs ultimately reach an AudioContext's
  AudioDestinationNode" (§1.5).
- **A node in a cycle is muted and left out of the order,** as Web Audio's rendering algorithm mutes a cycle with no
  `DelayNode`, and no `DelayNode` exists yet: a node connected to itself, and every node of a cycle of any length, the
  destination included. A node feeding a cycle, and one a cycle feeds, are not.
- **One search finds both,** Tarjan's strongly connected components along the outputs, as Gecko's graph orders its
  tracks (Pearce's variant). A component closes only after every component it feeds, so the order is the closing order
  reversed, and a component of more than one node, or a node connected to itself, is a cycle. Its stacks are in the
  marks' storage, one a slot, so it neither recurses nor allocates; the order is a declared part, one a slot, and each
  slot's mark keeps its node's place in it.
- **The order is kept between quanta, and a change pays where it lands** (decision 117), each command applied to it in
  turn:
  - a make puts its node at the order's end, since it feeds nothing and nothing feeds it;
  - a connection whose feeder already comes before the node it feeds moves nothing;
  - a connection the other way searches along the outputs from the node fed for every node it reaches that lies before
    the feeder, and moves those found after the rest of the span between the two, each kept in its turn
    (Marchetti-Spaccamela, Nanni and Rohnert's order, kept along the outputs alone, as the connections list them);
  - a cut, and a cut from all, break no order and move nothing;
  - a free, in the lifetime walk, takes its node out, and the order closes up in that quantum, the rest kept in turn;
  - a start of a node that plays a buffer, a buffer source or a voice node, puts it where a node just made and
    connected would be (decision 119): it leaves its place for the order's end, the nodes after it closing up in
    turn, then each of its connections is kept as one just made is, the oldest first, so each node it feeds, and each
    that one reaches, goes after it. A constant, which starts once, keeps its make's place. While the whole search is
    due, or a node is muted, a start moves nothing, the order being the search's.
- **A node sums what it is fed in the render's order,** each feeder's block added as the feeder renders, and a float32
  sum of three or more can differ in its last bit by the order it is taken in. So the nodes that play into a node are
  summed in the order their starts landed, whichever nodes they play on, and nodes played again and again
  (decision 115) render, to the bit, as a graph that makes a node for each play: what is heard depends on what was
  played and when, never on which of a pool's nodes played it (§ Voices).
- **The whole search runs only where a change may close or open a cycle,** after the quantum's commands and the walk: a
  connection whose search reaches its feeder, a node connected to itself among them; while a node is muted, every
  connection, cut and cut from all, and a muted node's free, since a muted node has no place in the order. It runs in a
  context's first quantum too. A quantum that changes nothing searches nothing.
- **What it costs** (`.scratch/aud29-order/`, the real engine through the public API: an update with one new
  connection less an update with none, release builds, 2026-11-19, load average about 4): at 1,024 nodes and 4,096
  connections, 27 µs natively on the M4 for a DAG and 39 µs for a random graph, and 40 µs and 50 µs on wasm under node,
  1 to 2% of a 128-frame quantum at 48 kHz; at 4,096 nodes and 16,384 connections, 172 µs and 203 µs natively, 199 µs
  and 244 µs on wasm. Half of the first measurement was the store's division on every access, which an index in range
  now skips (§ The modules, `audio::store`). That is the whole search's; since decision 117 it runs only for a cycle,
  and a make, a cut, a free and a connection cost what they change.
- **What the kept order costs** (`.scratch/aud30-pool/`, release builds, 2026-12-20, a load average of 5 to 8):
  - a connection timed as above, now mostly one that fits once its node has moved: below the probe's noise, under
    0.5 µs natively and 1.4 µs on wasm at every size, where the whole search was 42 to 47 µs at 1,024 nodes and 297 to
    398 µs at 4,096;
  - its worst case, a connection whose span is the whole order (gains with no connections, each timed connection from
    the last gain to the one then second): 0.26 to 0.39 µs natively at 1,024 nodes and 3.7 to 4.4 µs at 4,096, 0.47 to
    1.0 µs and 5.7 to 6.7 µs on wasm;
  - `examples/sfx`'s scene, counted at `--release`: the whole order searched in its first quantum alone, where it was
    searched in 26 of its 1,125 quanta, at each play and end, and once played twice and four times over, where it was
    51 and 102;
  - a play through the mixer, each play then making its nodes, added 7.1 to 7.3 µs to its quantum natively and 7.4
    to 7.7 µs on wasm (8.0 to 8.1 and 8.3 to 8.8 when decision 117 was taken, at a load of 13 to 15), and an end 2.9 to
    3.0 µs and 4.5 to 4.7 µs (3.1 and 4.8 to 5.6).
- **What a play costs on the mixer's voice nodes** (`.scratch/aud30-pool/play`, release builds, 1,500 plays a figure,
  the play's update less the one after it, 2026-12-20, a load average of 4 to 7):
  - at the context's defaults, 1,024 buffers and 1,024 node rows: a play 6.7 to 6.8 µs natively and 7.3 µs on wasm
    under node, an end 2.2 to 2.3 µs and 4.0 to 4.3 µs;
  - with 8 buffers declared: a play 0.53 to 0.58 µs natively and 1.09 to 1.11 µs on wasm; with 96 node rows as well,
    an end 1.7 µs and 2.1 to 2.2 µs;
  - at 4,096 buffers and 4,096 rows: a play 26.3 to 26.9 µs natively and 21.5 µs on wasm, an end 7.9 to 8.0 µs and
    8.6 to 8.7 µs;
  - the same whether the mixer has 4 voice nodes or 80, the play is placed or not, and its buffer is 2,048 frames or
    48,000.

  So the play itself is about half a microsecond, and what the defaults add is two walks over what is declared, not
  over what changed (decision 120). Both are older than the voice nodes, and neither is the order's:
  - a start that plays a buffer walked every declared buffer slot twice on the program's side, `ContextState.holding`
    and then `acquire`, about 6 ns a slot for the two. Since AUD-53's third part it reads the buffers' index once
    (decision 123), and a start, timed alone on a buffer held already and on one not yet held, is 41 to 42 ns natively,
    one tick of the M4's clock, and 83 to 84 ns on wasm, at 8, 1,024 and 4,096 buffers alike, from 83 ns, 6.8 µs and
    27 to 28 µs natively and 125 ns, 5.5 µs and 22 µs on wasm (`.scratch/aud53/lookup-{base,tree}`, release builds,
    1,500 starts a figure after 1,000 not counted, the medians of the quieter runs, 2026-12-21, a load of 4 to 9, which
    spread a run's medians natively to 0.1 to 0.9 µs at 1,024 and 4,096 buffers, the prototype's and the scan's alike);
  - every source's end made the engine's lifetime walk due, three passes over every declared row
    (`Engine.collect`), whether or not its node was released. Since AUD-53's first part only a released source's end
    does, so a voice node's end walks nothing: an end at 4,096 rows is 1.62 µs natively and 2.10 to 2.13 µs on wasm,
    from 7.24 to 7.31 and 8.34 to 8.41, what it is at 96 rows, 1.59 to 1.61 and 2.09 to 2.15 (the same probe built at
    the commit before and after, alternated, three runs natively and two on wasm, 2026-12-21, a load of 2.4 to 2.6).
- **Tested** (`tests/src/destination_tests.kama`, the `destination` cases, 11 of them, each seen red against a stub
  first, or, for the cycles the search reaches through their feeder, against the mutation it was written for):
  - its channel count, and the most it can be set to, is the context's, at 1, 6 and 32 channels;
  - a gain connects to it and it to a gain, sent as connections to and from the slot past the table's rows, the same
    connection sent once;
  - another context's node, or its destination, is refused as `InvalidAccess` both ways, and nothing is sent;
  - it takes no row: a context of one node row makes one gain, refuses a second as `TooManyNodes`, and the
    connections to and from the destination land on the audio side, which refuses none;
  - nothing releases it: with every handle dropped no row is held and no release is due or sent, and the audio side
    keeps it in the order;
  - it can sound: a released gain it feeds is kept, and one feeding it is freed;
  - the order puts every node after the nodes that feed it: a chain fed from the highest slot to the lowest and into
    the destination, a node feeding two of them, and a node that reaches nothing, in the order too;
  - a node connected to itself, a cycle of two and a cycle of three are muted and left out, and a node feeding a
    cycle and one a cycle feeds are not;
  - cycles the search reaches through the node that feeds them, not from their own lowest slot, are muted too;
  - the destination in a cycle is muted like any node;
  - a make, a connect and a free each re-order the graph, and a slot taken again holds a node that is not muted.

  The `nodes` cases cover the sixteenth part.
- **The kept order is tested** (`tests/src/order_tests.kama`, the `order` cases, 10 of them, six seen red against the
  whole search in every changed quantum, the cut from all proved by mutation, and the three of a start's place seen
  red against the engine before it had the rule), each counting the whole searches through `audiotests::searchedIn`:
  - a make, a connection that fits and a cut search nothing;
  - a connection against the order moves the node fed, and every node it reaches before the feeder, after the rest of
    the span, read a node at a time over six connections, and searches nothing;
  - a connection that closes a cycle searches and mutes it; while it is muted a make searches nothing, but a
    connection and a cut each search, and once the cycle is open a connection against the order searches nothing;
  - a cut from all searches while a node is muted, unmuting the cycle it opens, and not once nothing is;
  - a muted cycle's free searches, and its muting goes with it;
  - a node cut off, freed and its slot taken again, by a gain of a half fed by the same constant, searches nothing, and
    the render is 1, then 0, then a half, the new gain fed once;
  - 40 random graphs of up to ten gains and the destination, half the gains made after the first quantum, on the tests'
    poisoning allocator so no part of a slot the order never wrote reads as zero, changed at random a few changes a
    quantum for 60 quanta, each kept after every quantum to the whole search's rule: muted exactly the nodes that
    reach themselves, the order holding every other node, each after every node not muted that feeds it;
  - a master, two buses into it, three buffer sources and a constant into the buses: each buffer source's start puts
    it after every other node, and its bus, the master and the destination after it, read a node at a time over three
    starts, so its bus sums it last and the master sums its bus last; the constant's start moves nothing; none
    searches; and with a gain connected to itself muted, a fourth buffer source's start leaves the search's order as
    it was and asks for no search;
  - three buffer sources into one gain, one playing 1 and two playing 2^-24, half the float32 step above 1: the
    render is the float32 above 1 where the 1 was started last, the two halves summed first, and 1 otherwise, in six
    orders of making and starting, the nodes made before the context's first quantum and after it;
  - three into one gain, started as made, the first playing 256 frames of the half step: the float32 above 1 while
    all three play and 1 once the first has ended; started again once its end is read, it is summed last, so the
    render is still 1, and its start is reported at frame 512.

## The render and the first source

**The render runs the order over a block per node, and `ConstantSourceNode` makes its first samples** (decisions 3, 4,
32, 38 and 39; Web Audio's rendering algorithm, its channel up-mixing, and its `ConstantSourceNode`).

### The render

- **A block per node** (decision 38): each slot has `capacity` channels of 128 frames, drawn with the context at the
  make, where `capacity` is `channelCapacity`, or the context's channels when more; and a state: the channels its
  block holds this quantum, the channels its input is fixed to, the most its input takes when it is not fixed, whether
  it is silent, and whether it is muted. The most is a byte, a count being at most 32, and fits beside the two flags in
  the room the state already pads to, so a node row costs no more for it.
- **Each quantum, every node in the order starts silent;** then each in turn renders into its block (a source), or
  leaves its input there (a gain, which multiplies it by its `gain` at each frame, and the destination), and adds
  its output into the block of every node it feeds that is not muted. So when a node's turn comes, its block holds the
  sum of its inputs, and the destination's is the quantum's output.
- **A silent node writes nothing and adds nothing,** Chromium's silent flag, so silence costs a flag. A muted node, out
  of the order, renders nothing and is fed nothing.
- **Channels, Web Audio's way:** a node's input carries the most channels of its inputs (Web Audio's `max`), a
  panner's at most 2 (`clamped-max`), the destination's the context's (`explicit`), at most `capacity`. Each node's
  mode is set at its make, so a slot keeps no other node's. **An input reaches them by Web Audio's speaker rules**
  (its § Up Mixing and § Down Mixing Speaker Layouts) between mono, stereo, quad (L, R, SL, SR) and 5.1 (L, R, C,
  LFE, SL, SR), each output channel the sum, in the input's channel order, of each input channel times its weight:
  - equal counts channel by channel;
  - up: one channel left and right in stereo and quad, and in 5.1's centre; stereo and quad keeping their fronts, the
    rest silence, and quad's surrounds on 5.1's;
  - down: stereo to mono half of each; quad to mono a quarter of each; 5.1 to mono sqrt(0.5) of L and R, all of C and
    half of SL and SR; quad to stereo half of each side's front and surround; 5.1 to stereo each side plus sqrt(0.5)
    of C and of its surround; 5.1 to quad each front plus sqrt(0.5) of C, the surrounds as they are. 5.1's LFE goes
    into no down-mix;
  - any other count discretely, as Web Audio falls back: the first channels in order, the rest silence or dropped.

  sqrt(0.5) is its `float32`, and every leg sums in the same order, so the same bits. A sum that must carry more
  channels than it held is first mixed up to them in place, the same as mixing each input up before summing, since
  every rule is linear; a channel nothing goes to is written as silence.
- **A buffer of more channels than a node carries plays down-mixed to them** (decision 38), by the same rules, in its
  render: each frame reads every channel, and each output channel is their sum in order, each times its weight,
  starting from its first part as a mix into a node does, so the bits are a mix's, a zero's sign with them. It is
  counted once a quantum it plays, read between updates through the tests' seam (`audiotests::downMixedIn`), and public
  as `engineStats()`' `downMixes`. Only a buffer, and a panner's stereo output in nodes of one channel, can carry more
  channels than a node: a sum carries at most its inputs' most, so the mix's own bound at the capacity only guards the
  slot's block.
- **Tested with more than one channel** (`tests/src/mix_tests.kama`, the `mix` cases, 21 of them: the first 3 written
  for the render's mutations that waited for a node of more than one channel besides the destination, § Proved by
  mutation, the rest for the speaker rules and the capacity's down-mix, each seen red first but the two discrete ones,
  the uncounted stereo buffer and the zero's sign, which mutations proved):
  a stereo buffer of 1 to 100 and 1,000 to 1,099 through a gain plays each channel apart, and through one held at 0.5, or
  moved from 0.5 to 0.25 at frame 64, each channel times it (2026-12-27); a mono constant of 0.5, then
  that buffer, into one gain sum to 1.5 to 100.5 and 1,000.5 to 1,099.5, the constant's one channel mixed up first;
  and in a context of one row, a constant of 0.25 made in the slot a stereo source played in and left plays 0.25 on
  both channels, though the slot's right channel still holds the source's;
  - a buffer of 2, 4 or 6 channels, each channel 16 apart, into a destination of fewer: stereo, quad and 5.1 to mono,
    quad and 5.1 to stereo, 5.1 to quad, each output frame the rule's own sum bit for bit (the build kept the first
    channels); quad into 5.1, its surrounds on 5.1's and C and LFE silent (the build put them on C and LFE); three
    channels into two and two into three, discretely;
  - a quad sum mixed up to 5.1 when a 5.1 node joins it, and a stereo sum mixed up to quad, its surrounds the quad's
    alone: the build's in-place mix-up kept quad's surrounds on C and LFE, and wrote a stereo sum's surrounds as 0
    times what the block held, NaN where it was never written;
  - a gain whose surrounds held infinity a quantum before, a stereo sum then mixed up to quad over them: silence plus
    the quad's, never 0 times infinity; and with the stereo's right channel infinite too, the same;
  - a 5.1 buffer in nodes that carry 2 plays 5.1 to stereo's rule, and is counted once (the build played its first
    two channels); a quad buffer of 300 frames playing three quanta is counted 3 times, where an ended source still
    rendered makes no fourth, and a stereo buffer none; a 5.1 buffer of −0 plays −0, its sign kept.

### `audio::ConstantSourceNode`

- **Web Audio's `ConstantSourceNode`,** made like every node (decisions 4, 34 and 35):
  `ConstantSourceNode.make(context:, options:)`, with `ConstantSourceOptions.make()`, whose `offset` is 1 by default.
  The offset travels in the make's command (`NodeKind::Constant(offset)`) as its `offset()` parameter's value at the
  make (§ Parameters). An offset not finite is `Range`, Web Audio's IDL's `TypeError` for a float not finite, before
  anything is taken, changing nothing. It connects as every node does.
- **Its output is one channel of its offset's value at each frame, from its start's frame;** before it, and never
  started, silence.
- **`start(when:)` is Web Audio's `start(when)`:** seconds on the context's clock, made a frame once by decision 3's rule
  (`frameAt`) and sent in a `Start` command (decision 32), and the source keeps it: its output begins at that frame,
  inside a quantum or at its edge, and a time between two frames' times lands on the later. A start already past when
  its command lands begins at once, at the quantum it lands in, and the audio side counts it late (decision 32). A
  start at 0 is Web Audio's "now", a call with no time of its own (decision 32): it begins at the quantum it lands in
  too, and is never counted late. Only a time of 0 makes frame 0, the least time past it landing on frame 1, so the
  audio side reads "now" from the frame; it is what the upper tier's plays send.
- **Its refusals, in Web Audio's order, change nothing:** a second start is `InvalidState`; a time negative, NaN,
  infinite or past 2^51 frames is the new `AudioError::Range`, Web Audio's `RangeError`; a full backlog is
  `TooManyCommands`. The program side keeps whether a row's source has started, a byte a row, cleared when the row is
  taken.
- **`stop(when:)` is Web Audio's `stop(when)`:** a `Stop` command carries its frame, and the source renders from its
  start's frame up to its stop's. A stop at or before the start renders nothing, and a later stop replaces an earlier
  one while the source plays. Its refusals, in Web Audio's order, change nothing: before a start, `InvalidState`; a
  bad time, `Range`; a full backlog, `TooManyCommands`. A stop already past when it lands stops the source at the
  quantum it lands in, counted late, but a stop at 0, Web Audio's "now" as a start at 0 is, never late.
- **`stopWithFade(when:, fade:)` is not Web Audio's** (decision 3, amended, and decision 107): the source's output, every
  channel it renders, ramps linearly to 0 over `fade` seconds from `when`, then it stops, so a stop never steps to
  silence, a click. The fade's frame k of n is its sample times the float32 of level × (n − k) / n, worked in float64.
  - **It crosses as its stop:** the `Stop` command carries the fade's frames beside its first frame, both by decision
    3's rule (`stop 0:1 at 1500, fading over 480`), so the fade and the stop land in the same quantum.
  - **A fade already past when its command lands fades from the quantum it lands in,** whole, however late the update
    that flushes it; it is counted late, unless at 0, "now".
  - **A fade landing on one under way takes over where it lands,** from the level that one has reached, ramping to 0
    at its own end, even one called ahead of its time, so the output never steps up; one landing before an earlier
    fade has begun replaces it whole, from full level. A later stop replaces a fade's end as it replaces a stop, the
    fade's frames past it silent. A fade of 0 is `stop(when:)`.
  - **Its refusals are a stop's,** in its order, a fade negative, NaN, infinite or past 2^51 frames, or one ending at
    or past 2^51 frames, `Range` after the time's.
  - **Why it is the library's own:** Web Audio's idiom, a gain ramped from `currentTime` then a stop, lands up to a
    program's frame late under decision 33's batching, and a ramp already past takes effect at once (decision 32), so
    the fade is lost. miniaudio's `ma_sound_stop_with_fade_in_pcm_frames` fades from the engine's current frame, as
    this fades from the frame it lands in.
- **Its start is reported, not Web Audio's** (decision 111): in the quantum its `Start` command lands in, the source
  reports `Event::Started` on the way back with the frame its start takes effect on, its own frame, or, for a start at 0
  or one already past, the first frame of that quantum. `startFrame()` answers that frame once an `update()` has read
  it, `None` before and for a source never started, kept in its row beside its source state, 8 bytes a row, cleared
  when the row is taken. A start ahead is reported when it lands, so it is known before the source plays; a refused
  start reports nothing. It is how a program reads where a play made "now" began, as Unity's `timeSamples`, FMOD's
  `Channel::getPosition` and miniaudio's `ma_sound_get_cursor_in_pcm_frames` let a game read where its sound is
  (RESEARCH.md § 23.8).
- **Its end is Web Audio's `ended` event, polled:** in the quantum that renders up to its stop, the source reports
  `Event::Ended` on the way back (decision 9), and `ended()` answers true once an `update()` has read it, kept in its
  row's source state. A source with no stop never ends.
- **A started source can sound until it ends** (decision 4): released, it is kept and goes on sounding; once it ends,
  the walk is due and frees it. Released before its start, it is freed.
- **The way back holds three reports a row,** three times `nodeCapacity` (and one a buffer, § Parameters): a node
  reports its start at most once, its end at most once and its freeing at most once before the program reads them, and
  an update may render many quanta before it does, or the far side hold its posts through several (decision 81).
- **Tested** (`tests/src/constant_tests.kama`, the `constant` cases, 15 of them, each seen red against a stub first,
  or, for the last three, against the mutations they were written for, and the start at 0 against the rule before it,
  which counted it late; then an offset not finite, seen red first, 2026-12-24):
  - the offset is 1 by default;
  - an offset of NaN, infinity or −infinity at the make is `Range`, no row held and nothing sent, and the largest
    finite float32 is taken;
  - a started constant renders its offset into the destination through every quantum and the last partial one;
  - inputs sum, at the destination and at a gain that passes them (0.25 + 0.5 + 2 + 4);
  - one channel reaches the destination's by the speaker rules: stereo both, quad left and right, 5.1 its centre, and
    three channels its first;
  - a start begins at its frame: 1,000, inside a quantum; 256, at an edge; and 300.4 frames' time, at frame 301;
  - a constant never started, one connected to nothing, and one feeding a cycle that feeds the destination are silence;
  - start's refusals change nothing: a full backlog is `TooManyCommands` and the source is not started; −1 s, NaN and
    infinity are `Range`; a second start, also at −1 s, is `InvalidState`, and the first still plays;
  - a start already past begins at the quantum it lands in, counted late, and one ahead begins at its frame;
  - a start at 0 landing after the first quantum begins at the quantum it lands in, beside a start at frame 1 landing
    with it, and only frame 1's is counted late;
  - a released constant that started is kept and sounds on; one never started is freed;
  - a source has no input: a constant answers 0 inputs and 1 output, a gain and the destination 1 and 1, and a
    connect to a constant, from a gain or the destination, is `IndexSize` and sends nothing, another context's node
    being `InvalidAccess` first;
  - a node feeding two feeds both: a constant into the destination and into a gain that feeds it sums to twice its
    offset;
  - a destination that a cycle takes in mid-render falls silent from the quantum the cycle lands in;
  - a make sends its kind and a start its frame: `made constant 0:1`, then `start 0:1 at 1000`.

- **Stopping, tested** (`tests/src/stop_tests.kama`, the `stop` cases, 9 of them, each seen red against a stub first,
  or, for the seventh and eighth, against the mutations they were written for):
  - a source renders up to its stop's frame (from 100 to 1,000), a stop at its start renders nothing, and a second stop
    (800) replaces the first (500);
  - its refusals change nothing: before a start `InvalidState`, also at −1 s, checked first; a full backlog
    `TooManyCommands`; and −1 s, NaN and infinity `Range`;
  - a stop already past stops the source at the quantum it lands in, counted late;
  - `ended()` is false before the render and through the update before its stop, true once the update that renders
    its stop has read the way back, a stop on a quantum's edge ending in the quantum it closes, and never true for a
    source with no stop;
  - a released source is kept while it plays and freed once it ends, its row back;
  - four released sources that start, end and are freed within one update, in a context of four rows and one
    buffer's place, all come back: the way back held their twelve reports (eight, and no buffer's place declared
    smaller, until a start's report, decision 111);
  - a stop after the end changes nothing;
  - a source reports its end once: a held source that ended early does not fill the way back through sixteen more
    quanta, so a released source ending at the last of them is freed;
  - a stop at 0, called once frames 0 to 256 are rendered, stops the source at frame 256 and is not counted late.
- **A start's report, tested** (`tests/src/started_tests.kama`, the `started` cases, 4 of them, three seen red against
  a stub answering none and the fourth written for a mutation that went uncaught, each proved by mutation (§ Proved by
  mutation, A start's report)), one quantum an update:
  - a constant never started reads none, and none after its start at 0 before an update; one started at 0 before the
    render reads 0 after the first update, and one started at 0 after three quanta reads none until the update that
    renders the quantum it lands in, then 384; a second start is `InvalidState` and leaves it 384;
  - a constant started at frame 1,000 and one at 128, a quantum's edge, read 1,000 and 128 at the first update, before
    either plays, and a buffer source started at frame 1,000.5 reads 1,001, the first frame it renders;
  - a constant started at frame 100, its command landing after two quanta, reads 256;
  - a second start of a constant that started at 0, forged as no call sends one, is refused and counted on the audio
    side, and the constant still reads 0.
- **A stop's fade, tested** (the same file's `stop-fade` cases, 7 of them; six seen red against a stub that stopped
  with no fade, the fade of 0 green on it and proved by mutation, as the fifth case's last part, written before the
  mutations ran, was (§ Proved by mutation, A stop's fade)):
  - a stereo buffer source of 0.5 and 0.25 faded from frame 300 over 480: its samples before, frame 300 + k each times
    the float32 of (480 − k) / 480 on both channels, silence from 780, and ended;
  - a constant's fade at 0 or at frame 100, called once frames 0 to 256 are rendered, 256 an update: from frame 256
    over 480, the one at 100 counted late and the one at 0 not, and ended;
  - a fade over 256 landing at frame 128, then one over 512 landing at 256: 1 to 128, (256 − k) / 256 for 128 frames,
    then 0.5 (512 − k) / 512 to 768, silence after, and ended; and a fade over 512 landing at 128, then one from frame
    384 over 256 landing at 256: (512 − k) / 512 to 256, then 0.75 (384 − k) / 384 to 640, silence after, and ended;
  - a fade from frame 128 over 256 with a stop at 200 is faded to 200 and silent after; with a stop at 500 it is whole,
    silent from 384; a stop at 100 then the fade is 1 to 128, then the fade; a fade from 600 then one from 300, both
    over 256, is the second from full level, silent from 556; each ended;
  - a fade of 0 at frame 300 is 1 before it, silent from it, and ended;
  - its refusals change nothing: before a start `InvalidState`, also at −1 s over −1 s; with the backlog full, a time
    and a fade of −1 s `Range`, then `TooManyCommands`; NaN and infinity as a time or a fade, a fade of 2^52 frames,
    and over 480 frames one from 100 and one from 480 frames before 2^51, `Range`, one from 481 before it taken; the
    source plays on to the end, not ended;
  - a fade crosses as `stop 0:1 at 1500, fading over 480`, after `made constant 0:1` and `start 0:1 at 1000`.

  The `nodes` cases cover the eighteen parts, `channelCapacity`'s default and range, and, with every part refused in
  turn, a budget that steps by 4 bytes, the rows' source states being a byte a row. A `render` case covers the bytes:
  two channels take 4,000 more than one, the output's, and three 6,560 more than two, a quantum more for each of 5
  slots. A `destination` case declares 4 node rows, where 32 channels at the default 1,024 would draw 16 MiB.

## Parameters

**A node's parameters are Web Audio's `AudioParam`, computed at every frame from an automation timeline** (decisions 3,
32 and 40 to 43; Web Audio's § AudioParam and § Computation of Value, read from its editor's draft at `afa7542e`,
RESEARCH.md § 12).

### `audio::AudioParam`

- **A node answers its parameters:** `GainNode.gain()` and `ConstantSourceNode.offset()`, each a fresh `AudioParam`
  holding a counted copy of its node's row (decision 34), so a parameter kept outlives a node dropped and its timeline
  is never another node's. It is `Copyable`, as a node is. Both parameters are a-rate (decision 41), their
  `defaultValue()` 1, their `minValue()` and `maxValue()` the finite float32s, ±3.4028235e38. A voice's
  `spatialBlend()` is the first parameter with a narrower range, [0, 1] (decision 118). A value outside it is taken,
  and the render clamps the value it uses, as Web Audio's computed value is clamped to its nominal range.
- **`value()` is Web Audio's `[[current value]]`:** a gain's 1 or a constant's options' `offset` at the make; what
  `setValue(value:)` set, at once; and, once an update has rendered a quantum since, the value the audio side computed
  at that quantum's first frame, read from the snapshot the update took (decision 55). A node the snapshot's row does
  not hold, since the audio side does not hold it yet or the row was taken again since, reads its own. A smoothed
  `setValue` sets none, so it reads the glide as the audio side rendered it, never its end before it is reached (§ A
  change from now).
- **Its calls, each answering `Result<Unit, AudioError>`,** under Web Audio's names (MDN documents them):
  - `setValue(value:)`, Web Audio's `value` setter: `setValueAtTime(value, currentTime)`, and `[[current value]]` set
    once it is taken; with a smoothing time above 0, `linearRampToValue(value, smoothingTime())` instead;
  - `setValueAtTime(value:, startTime:)`;
  - `linearRampToValueAtTime(value:, endTime:)` and `exponentialRampToValueAtTime(value:, endTime:)`;
  - `setTargetAtTime(target:, startTime:, timeConstant:)`, the time constant in seconds;
  - `setValueCurveAtTime(values:, startTime:, duration:)`, the values a `View<const float32>`, the call `unsafe`, as
    `copyToChannel` is;
  - `cancelScheduledValues(cancelTime:)` and `cancelAndHoldAtTime(cancelTime:)`;
  - the changes from now (decision 108), each Web Audio's name without "AtTime", taking a duration where it took a time
    (§ A change from now): `cancelAndHold()`, `cancelAndHoldAtTime` at the first frame of the quantum its command lands
    in; and `linearRampToValue(value:, duration:)`, `exponentialRampToValue(value:, duration:)` and
    `setTarget(target:, timeConstant:)`, each held there first, then from the value there;
  - `smoothingTime()` and `setSmoothingTime(smoothingTime:)`, the parameter's smoothing time in seconds (decision 108),
    0 until a program sets it, which changes no event and sends nothing.

  `automationRate` comes with the synth (decision 41).
- **A time is Web Audio's float64 seconds,** made a frame by decision 3's rule (`frameAt`), and a time before
  `currentTime` is clamped to the current frame, as Web Audio's text says. The frame travels in the call's command.
- **Its refusals change nothing,** in Web Audio's order:
  - `InvalidState` for a curve of fewer than two values; and, while a change from now on its parameter has not landed,
    for a curve, and for an event on a parameter that holds a curve (§ A change from now);
  - `Range`, Web Audio's `RangeError`, and its IDL's `TypeError` folded in: a time negative, not finite or past 2^51
    frames; a value or a target not finite; an exponential ramp to 0; a time constant below 0 or not finite; a curve's
    value not finite, its duration not above 0 or not finite, or its end past 2^51 frames; a ramp from now's duration
    below 0 or not finite, or ending past 2^51 frames from the frame the program last read, a smoothed `setValue`'s
    among them; a smoothing time below 0, not finite or of 2^51 frames;
  - `NotSupported` for an event, a `setValue` included, at a frame inside a curve's `[T, T + D)`, and for a curve with an
    event strictly between its first frame and its end's. A cancel and a hold are not events;
  - `TooManyCommands` with the backlog full: a ramp that must send its start first needs room for two commands;
  - `TooManyEvents` with the context's pool of events full (decision 40): such a ramp needs room for two events, and a
    hold that adds a set needs room for it once the events it cuts are counted out. Behind a change from now every call
    waits as an event of the pool, a cancel and a hold among them, and a change from now holds one, a ramp or a target
    from now two, a smoothed `setValue` among them. A curve needs three commands, two
    events, a place among the context's buffers (`TooManyBuffers`) and a block of its memory (`OutOfMemory`), in that
    order.
- **A parameter its node sets refuses every change** (decision 131): a compressor's automatic `makeupGain`. Each of the
  thirteen calls above that would change it, `setSmoothingTime` among them, is `InvalidState` before any other refusal,
  as Web Audio's draft's `makeupGain` throws an `InvalidStateError` while it is automatic, and sends nothing; a copy
  refuses as it does. Its `value()` reads what its node set, as any parameter's does.

### The timeline and its value

- **A parameter's events are kept sorted by frame,** and an event added at a frame that holds events goes after them,
  so the later wins: Web Audio has no rule that replaces an earlier event.
- **The value at a frame comes from the events around it:** the last at or before it, and the first after it.
  - Inside a ramp, the frame runs from the event before the ramp, its frame and value, to the ramp's own:
    `V0 + (V1 − V0)(f − T0)/(T1 − T0)` for a linear ramp, `V0 (V1/V0)^((f − T0)/(T1 − T0))` for an exponential one,
    which holds V0 when V0 is 0 or of the other sign.
  - Otherwise the last event says: a set's value, or a ramp's end, holds; a target approaches its value,
    `V1 + (V0 − V1) e^(−(f − T0)/(τ × rate))`, from V0, the value before it, and jumps with a τ of 0.
  - Before every event, the parameter's held value: its value at the make, then the value the last quantum computed,
    so cutting every event leaves the value where it was.
- **A ramp with no event before it,** or after a target that has started, starts from the value at the current frame:
  the call sends an anchor first, a set of the value the audio side's timeline has at that frame (Web Audio's implicit
  `setValueAtTime`). **A ramp after a target that has not started takes its place,** running from the target's frame
  and the value before it, as Web Audio's text says.
- **A target's start is the value before it,** computed from the event before it while that event is in the timeline,
  and kept in the target once it leaves; with no event ever before it, the held value at the first frame it is
  computed for.
- **`cancelScheduledValues` cuts every event at or after its frame,** a ramp running then included, and the events left
  compute the value. **`cancelAndHoldAtTime`** follows Web Audio's steps: with E1 the last event at or before its
  frame and E2 the first after it, a curve E1 is cut to end there; otherwise a ramp E2 is cut to end there at the value it
  has there; otherwise a target E1 stops there, a set added at its value; then every event after the frame is cut.
- **Computed in float64 from int64 frames,** with std's `exp` and `pow`, and given to the node as float32. Under the
  program's `reproducible-float`, the same bits on every leg: a constant's offset through a set, an exponential ramp, a
  target, a hold and a linear ramp, under a gain's exponential ramp, 8,192 frames at 44.1 kHz, hashes the same natively
  and on wasm, debug and release (`.scratch/aud29-param/hash/`, `18433848700149987868`). Both parameters are unbounded
  and have no input yet, so nothing can leave their range or be NaN: the clamp to `[minValue, maxValue]` and the NaN
  rule come with the first parameter that has a narrower range or an input.
- **a-rate** (decision 41): a gain multiplies every channel of its input by its value at each frame, and a constant's
  output is its value at each frame it plays. A quantum the timeline does not change, with no event beginning inside
  it, no ramp or curve running through it and no target approaching, computes one value, as Chromium's
  `HasSampleAccurateValues` does. A gain held at exactly 1 through a quantum leaves its block as it is, the bits its
  multiply would write, so every bus's input (§ Buses) and a level or a voice at 1 cost no multiply.
- **A command that lands after its frame keeps it,** counted late (decision 32): its event is in effect at once, and
  from the quantum it lands in the render is what it would have been had it landed in time. Chromium moves a late
  event to its landing time instead, which can reorder it after an event that began meanwhile.

### The pool and the one rule

- **One pool of events per context** (decision 40), `eventCapacity`, drawn at the make on each side: the program side's
  copy of every timeline, each event's frame and kind (`audio::graph::Timelines`), and the audio side's, the same lists
  with each event's values beside them (`audio::graph::Automation`). A parameter with no events costs nothing.
- **The one rule** (decision 42): **an event leaves once the event after it has begun,** its frame at or before the
  next frame to render. The last event that has begun stays, since a ramp starts from it and a target decays from it.
- **Each side applies it to a parameter whenever it changes it,** the program side at the call by its current frame,
  the audio side when the command lands by its clock, never behind; and to every parameter as time passes, the program
  side after each update by the frames rendered, and the audio side at the end of each quantum, a node muted or silent
  included. Each side visits only the parameters with something to do (decision 120; § The work that follows what
  changed): a parameter with nothing scheduled holds its value and is on neither list, as most of a node's
  parameters, a panner's place among them, are set by an `Assign` or not at all. So at every command the audio side holds no more events than the program side counted when it made the
  call: calls that each pass the one before take one place, even landing in one quantum. A cancel the program side has
  applied is still on its way until it lands, and lands before any call that uses the room it made.
- **A freed node's events leave on both sides,** the audio side's when it frees the node, the program side's when the
  way back reports it, before the row can be taken again.
- **Its cost:** an event takes 72 bytes, a point of 24 on each side and its values' 24 on the audio side; each row's
  two parameters 112: on each side a list head of 8 and a state of 16 bytes each, and on the program side 8 more each,
  the first of its calls waiting behind a change from now (decision 108).

### The pool of a node's parameters

Decisions 105 and 106: a node's parameters past its own two come from one pool a context declares.
- **Every slot holds two parameters,** a gain's, a constant's, a buffer source's, in its own row. **The rest come from
  `parameterCapacity`,** in chunks of two, each chunk a row of its own past the slots', chained to its node in the
  order of its parameters: parameter `i` past the first two is in the node's chunk `(i − 2) / 2`, at `i % 2`. A chunk
  is always two places, so the pool never fragments: any free chunk serves any node.
- **The two sides keep the chains apart, each its own,** as they keep the timelines (decision 40). The program side
  takes a node's chunks from its free list at the make, the chunks a node's kind needs (`chunksFor`), and sends a
  `Chain` for each after its `Made`; the audio side appends each to the node's chain as it lands. The program side
  gives a freed node's chunks back when the way back reports it freed, the audio side as it frees it, so a chunk is
  never chained to two nodes. A chunk the audio side holds chained, or one past the pool, or one a node's kind has no
  parameters left for, is refused and counted, never a trap.
- **A make the pool cannot serve is `TooManyParameters`,** changing nothing, after `TooManyCommands` and before
  `TooManyNodes`: a make needs room in the backlog for its `Made`, a `Chain` for each chunk and an `Assign` for each
  option it sets.
- **Each listener's ten parameters are the context's own,** its own row's two and four chunks past the pool
  (`LISTENER_CHUNKS`), so it takes nothing from `parameterCapacity`. The first's row is the one past the destination's, and its
  id the one past the destination's, which no node holds; each after it has the next (decision 138).
- **An attribute is a value no `AudioParam` answers** (decision 106), set by an `Assign` command, never automated, its
  index past the node's parameters. A panner's and a voice's are in the node's own block and take nothing of the pool
  (decision 135; § A node's state): a panner's `panningModel`, `distanceModel`, `refDistance`, `maxDistance` and
  `rolloffFactor` and its cone's three are its 6 to 13, and a voice's its 10 to 17, with its two spreads its 18 and 19 (decision
  134), what muffles it its 20 to 23, and its `sideSpread`, whether it is on the head and who hears it its 24 to 26. The
  program side keeps the exact float64 set, which its getter answers; `Assign` carries it as a float32, the value the
  render uses: a cast that rounds to the nearest, and goes to infinity past the largest finite float32, which the
  setters' ranges leave nothing to reach. A filter's `type` and a meter's times are parameters of the pool still, in
  places their chunks have spare.
- **Its cost:** 244 bytes a chunk, 122 a parameter, on each side its two parameters' list heads and their states or
  current values, each current value with the first of its calls waiting behind a change from now and its smoothing
  time (decision 108), and its link in its chain, its owner on the audio side, 4 bytes (240 until the work followed
  what changed, decision 120), and its snapshot's row, 96 bytes in three copies since a row holds a
  playhead and the start it belongs to (decisions 113 and 115), which a chunk's holds none of
  (§ `audio::OfflineAudioContext`, What each declared row costs). At the default 800, 97,600 bytes. A panner takes
  two chunks, four places, so the default holds 200 panners; a voice takes four, eight places, so it holds 100 voices.

### The curve

`setValueCurveAtTime` is Web Audio's, on its editor's draft at `afa7542e` (decisions 43, 44 and 51).
- **The values run over the duration:** of N values over the D frames from T, frame f is at `(N − 1) (f − T) / D` along
  them, in float64, linear between the two it is between; then the last holds. T is the start's frame, and the end's frame
  is the first at or after the start's time plus the duration. A start and a duration each made from a frame add as
  frames do: 0.1 s and 0.2 s end on frame 14,400 of 48 kHz, though their float64 sum is past it. A curve that begins and
  ends between the same two frames is a set of its last value.
- **It is two events,** itself at T and its end at T + D, Web Audio's implicit `setValueAtTime`, so a ramp or a target
  after it starts from its last value. An event already at T + D comes before its end; a set made there later, after it.
  A curve may touch another, whichever was made first: its end goes before a curve that starts there.
- **Inside it, the curve is what is heard,** whatever ends at its end's frame: a ramp made before it and ending there has
  nothing left to ramp.
- **`cancelScheduledValues` inside it, or at T, takes it out. At T + D it stays,** with its end, and whatever else is at
  that frame or after goes.
- **`cancelAndHoldAtTime` inside it stops it there,** its end moved to that frame with the value it has there, its
  output before the hold unchanged; at T, a set of its first value takes its place. Its interval ends at the hold.
- **Its values are copied at the call** into a block of the context's memory, held in the context's table of buffers
  like a source's (§ The buffer player): an `Install` sends it, and it takes one of `bufferCapacity` places. **The audio
  side reports `CurveDone` when the curve's event leaves,** at the end of that quantum, however it left: past, cancelled,
  held at T, its node freed, or its command refused. `update()` reads it and frees the block; the place is free once the
  next flush has sent its `Forget`. The program side's own drop of the event frees nothing, since its cancel may still be
  on its way.
- **The commands it adds:** `CurveEnd(node, frame, value, param)`, then `Curve(node, frame, buffer, param)`, as text
  `curve end 0:1 param 0 at 0.5 at 384` and `curve 0:1 param 0 on buffer 0:1 at 128`. The end goes first, so the
  curve's duration is the frames up to it, and a command stays 40 bytes. A curve landing past its end is done at once.
- **Tested** (`tests/src/curve_tests.kama`, 37 `param-automation` cases, the first 33 each seen red against a stub
  first, four written for mutations), and held by the golden `param-automation`: every automation method on one offset
  over two seconds, its hash `cff67a47…96a87` on every leg, within 2e-15 of a float64 reference's power (-147 dB; it
  measured -150.0).

### A change from now

Decision 108 (AUD-47's first, second and third parts): a change a game makes "now", moving a fader, a duck or an emitter each
frame, is heard from where its command lands, never from the program's playhead, which lags the audio side's by up to a
device's buffer and so would start the change in the past.

- **`cancelAndHold()`** holds: `cancelAndHoldAtTime` at the first frame of the quantum its command lands in. Its
  command, `HoldNow`, carries no frame.
- **`linearRampToValue(value:, duration:)` and `exponentialRampToValue(value:, duration:)`** hold there too, cutting the
  parameter's later events, then ramp from the value there to `value` at that frame plus the duration's frames, by
  decision 3's rule (AUD-47's second part). The ramp's start is the event the hold left at that frame, a ramp cut to end
  there, a curve's end or a set, or else a set of the value there (`Timelines.startsAt`), so a change from now on a
  parameter already changing starts from where it was. A duration of 0 ends the ramp on its own start, a step to
  `value`. Its command, `RampNow`, carries the frames, the value and its shape.
- **`setTarget(target:, timeConstant:)`** holds there, then approaches `target` from the value there, by
  e^(−t/timeConstant), a time constant of 0 a step. Its command is `TargetNow`.
- **A parameter's smoothing time,** in seconds, 0 until a program sets it (AUD-47's third part), makes its `setValue` a
  linear ramp from now to its value over that time, refused where one is, so a level or a position set each frame
  glides from where the glide before it had reached, a quarter of the way to go at each quantum when the time is four
  quanta, never stepping and never past the value set. 0 keeps Web Audio's set. It lives on the program side alone,
  since the ramp carries its frames: `setSmoothingTime` sends nothing and changes no event, a glide under way keeps its
  own, and a node made in a row starts at 0, as the listener's parameters do. A timed call keeps its time.
- **A ramp may follow the last** (decision 133), which the package sends for its snapshots' fades and no public call
  does: made behind a change from now that has not landed, it runs from the parameter's last event, its frame and its
  value, to `value` its own frames on. So a ramp from now and as many after it, made together, are one path whose every
  corner is where it was asked, counted from wherever the first lands. Its command, `RampAfter`, carries the frames, the
  value and its shape; it takes no frame where it lands, so it is not numbered among the changes from now, and it waits
  as one point of the pool, its own event. It is refused as a ramp from now is, one event of room enough, and is
  `InvalidState` with no change from now waiting; with every event before it cancelled by the time it is applied, each
  side lets it go, the audio side counting it refused.
- Each side applies a change from now alike, so the program side's copy of the timeline stays the audio side's.
- **The audio side says where each landed:** it counts the changes from now it applies, and the snapshot's header
  carries the last four quanta that applied any, each the count through it and its first frame (§ The real-time
  context, The snapshot). The program side numbers its changes from now from 1 in the order it sends them, and change k
  landed at the frame of the first of the four whose count reaches k.
- **The program side places each change where it landed,** so its copy of the timeline stays the audio side's (decision
  42). A change from now on a parameter, and every call on that parameter after it, wait in their order, each as a point
  of the context's pool of events, so what they may add is counted while they wait: a hold from now holds one, for
  the set a hold may add, and a ramp or a target from now two, the set at its frame and its own event; a set, a ramp or
  a target its own event; a ramp's anchor one; a cancel and a timed hold one
  each. At each update every parameter's waiting calls are placed as the audio side applied them, up to its first
  change the snapshot does not say has landed, and the events the program side counts are never fewer than the audio
  side holds.
- **A ramp behind a change from now always sends its anchor,** since nothing yet says what is before it, and each side
  adds the anchor only where the ramp has nothing to start from once the change has landed: no event at or before it,
  or a target begun by the call's frame (`Timelines.bare`). So `Anchor` names the ramp's frame, and the ramp follows Web
  Audio's rule as the timeline stands where the change landed. The program side judges it on a copy holding at least
  the audio side's events, so it adds the anchor wherever the audio side keeps one.
- **Until the change lands, a curve on its parameter is `InvalidState`, and so is an event on a parameter that holds a
  curve,** since what either overlaps depends on where the change lands. Every other call is taken.
- **A flush holds back at its first change from now while four flushes holding one have not been placed,** as a full
  ring holds commands back, so the four landings always say where each unplaced change landed: those four flushes land
  in at most four quanta, in order. With one flush and one read an update, at most two are ever unplaced.
- **A node freed lets its waiting calls go with its events:** the way back is read before the snapshot is taken, and
  each of its changes landed before its release did.
- **Its cost:** 16 bytes a parameter on the program side, the first of its waiting calls and its smoothing time, so 32
  a node row and 32 a chunk; and 512 bytes a context: the snapshot's landings, 64 bytes in each of its three copies,
  the audio side's count and landings, 72, the program side's counts and the last four flushes', 56, and the
  destination's and the listener's twelve parameters', 192. A flush whose backlog holds a change from now reads the commands it may stage once
  more, and an update looks at each parameter's first waiting call.

### The commands

`Command`'s parameter kinds name their node and the parameter's index, and carry the event's frame: `SetValue`,
`LinearRamp` and `ExponentialRamp` their value, `SetTarget` its value and time constant, `Anchor` (a set of the value
the timeline has at its frame, where the ramp at its `ramp` frame has nothing to start from), `Cancel` and `Hold`; and
the changes from now, which carry no frame (decision 108): `HoldNow`, `RampNow` its frames, value and shape, and
`TargetNow` its value and time constant; and `RampAfter`, a ramp from now's (decision 133). As text: `set 0:1 param 0 to
0.5 at 900`, `linear … to 1 at 512`, `exponential …`, `target … to 2 at 800 over 0.5`, `anchor … at 0 for 512`, `cancel
… from 850`, `hold … at 700`, `hold … from now`, `linear … to 0.5 over 512 from now`, `exponential … to 2 over 256 from
now`, `target … to 0.25 over 0.5 from now`, `linear … to 2 over 256 after the last`. A command is 40 bytes, where it was
24. The audio side refuses, and counts, a parameter's command for a node it does not hold or an index the node does not
have.

The pool adds two (decisions 105 and 106): `Chain(node, chunk)`, a chunk of the pool chained to a node, as text
`chain 0:1 chunk 0`, and `Assign(node, value, param)`, an attribute's value set at once, as text
`assign 0:1 param 8 to 3`. An `Assign` reaches the listener as any node, by its id.

### Tested

- **`tests/src/param_tests.kama`, the `param` cases,** 15 of them, each seen red against a stub first, or, for the
  unrendered node's and the gains held, against the mutations they were written for, but the last, which pins measured
  bytes:
  - gain and offset default to 1 over the finite float32s, and a constant's value is its options' offset at the make;
  - a gain multiplies its input at every frame: 1, then 0.25 from frame 1,000, then a ramp from 0 at 1,024 to 1 at
    1,280;
  - a constant of 1.5 through a gain held a quantum each at 0, at the float32 just below 1, at 1 and at the float32 just
    above 1 is 1.5 times each in float32, to the bit: the skip at exactly 1 skips nothing near it, and no mute;
  - a constant's output is its offset: `setValue(4)` read back at once, then 3 from frame 300;
  - `value()` is the make's 0, then frame 128's 0.125 and frame 384's 0.375 on a ramp, `setValue(0.9)` at once, then
    frame 640's 0.925; and after a `setValue` and a later event at the same frame, that event's value once rendered;
  - a time before `currentTime` is clamped to it, and is not late;
  - every `Range` refusal changes nothing: twenty of them across the calls;
  - a full backlog is `TooManyCommands`, after `Range`, for one command or a ramp's two;
  - a full pool is `TooManyEvents`, after `Range`, for one event or a ramp's two;
  - with both full, `TooManyCommands` answers first;
  - an event leaves once the one after it has begun, on both sides alike, and `setValue` every update never fills two
    events;
  - a freed node's events come back, one at frame 0 too;
  - a node the render does not run passes its events all the same;
  - each call sends its frame, a ramp with nothing before it its anchor first, naming the ramp's frame;
  - an event takes 72 bytes (64 until the curve), and a node row 1,869 in stereo on a 64-bit target and 1,825 on wasm32,
    its node's state 64 and 48 of them (1,805 and 1,777 until a node's state, decision 128), the lifetime walk's 40 of them (1,765 and 1,737 until the walk passed over the released nodes alone, AUD-53), its
    place among the owners by when their rows last changed 16 (1,749 and 1,721 until the work followed what changed,
    decision 120),
    its place in the render's order 8 (1,741 and 1,713 until the order was kept between quanta, decision 117),
    a buffer source's playback 88, the snapshot's three copies of its row 96 and its start kept on the program
    side 16 (1,701 and 1,673 until a source's start again, decision 115, which counts its starts in each), the playback
    80 (1,677 and 1,649 until its pause's ramp, decision 113),
    its three reports on the way back 72 of them and the frame its source started on 8 (1,605 and 1,577 until a start's
    report, decision 111, which made every report 24 bytes where it was 16),
    the snapshot's three copies of its row 72 (1,653 and 1,625 until its playhead, decision 113), its place in the audio side's list of the held 8, the heads
    of its chains of the pool's chunks on each side 16, the first of each parameter's calls waiting behind a change
    from now 16, and each parameter's smoothing time 16 (1,589 and 1,561 until the smoothing time, decision 108; 1,573
    and 1,545 until a change from now; 1,541 and 1,513 until the pool, decision 105; 1,533 and
    1,505 until that list, AUD-43; 1,485 and 1,457 until the real-time context; 1,277 on every
    leg until the buffer player's second parameter, the rows' buffers, playback and loops, the buffer the first part a
    row whose size follows the pointer's).
- **`tests/src/automation_tests.kama`, the `param-automation` cases,** 11 of them, each seen red against a stub first,
  or, for the last two, against the mutations they were written for (the program side never dropping after an update;
  the audio side not applying the rule as a command lands):
  - a linear ramp, exact at every 64th frame, and one across a quantum's edge;
  - an exponential ramp, 1 to 4 (√2, 2, 2√2), and ones from 0 and across 0 holding their start;
  - a ramp with no event before it, from the make's value at frame 0 and from the held value at frame 256;
  - targets from a set before them, on after the set has left; a second from the first; from the make's value with
    nothing before; at 44.1 kHz; and a jump;
  - a ramp after a started target, from its value at the call's frame; one after a target still to start, in its
    place, an earlier target approaching until then;
  - events at one frame keep their order, and an event added before every event held goes first;
  - cancels: a ramp mid-way, every event left (the value stays where the render took it), events still to come, an
    event at its own frame;
  - holds: a ramp mid-way, a target, a set before it with a later call in the room it left, nothing before it, and the
    pool's room for the set a hold adds, a target at the hold's own frame not cut;
  - an event landing after its frame keeps it, counted late, with a ring of one;
  - the two sides' counts agree after every update through 28 calls of every kind, and nothing is refused;
  - three `setValue`s at one frame with two events declared take one place, and land together.
- **`tests/src/landing_tests.kama`, the `landing` cases,** 26 of them (decision 108), the program's playhead lagging the
  audio side's as a device's does, by quanta rendered on the audio side alone or on a manual device. AUD-47's first part's
  first four were seen red against a stub that held at the program's playhead, and its other seven, green on their first
  run, were proved by mutation (§ Proved by mutation, A change from now). Its second part's first seven were seen red
  against a stub that held, then made the timed call, at the program's playhead, and its other three, green on their
  first run, were proved by mutation (§ Proved by mutation, The ramps and the target from now). Its third part's first
  four were seen red against a stub that kept no smoothing time, and its fifth, written for the mutations it catches, was
  proved by them (§ Proved by mutation, The smoothing time):
  - a hold from now on a ramp from 0 at frame 0 to 1 at 1,024, made while the program had read frame 128 and the audio
    side had rendered to 896, holds 0.875, the ramp's value where it landed, never 0.125, and the sides count one event;
  - a set at frame 1,408 made after a hold not yet landed renders after it: the program side counts at least the three
    events the audio side holds where it lands, and once it has landed the sides count the same;
  - until a hold lands, a curve on its parameter is `InvalidState`, and so is a set on one holding a curve, while a set
    on one holding none is taken; once it has landed, the curve is taken and the set lands past the curve it cut;
  - four flushes of holds, none landed, and a fifth hold: its flush sends nothing, and once the four have landed the
    next sends it; and with a ring of 2 and ten holds in the backlog, four flushes each followed by a quantum send 2
    each, and the fifth nothing until an update has placed the eight, since a flush counts only the holds it stages;
    and four flushes of ramps and targets from now hold back a fifth as four of holds do;
  - a ramp behind a hold is anchored by what is before it once the hold has landed: from the program's frame 128 where
    the hold cut the set that was before it, at 2/7 of the way at frame 384; from frame 0's set where the hold kept it,
    0.375 there, as Web Audio's rule has it; and from a set at 1,024 waiting behind the hold too, on a parameter holding
    nothing at or before frame 128, neither side adding the anchor, 0.75 at 1,536; the sides counting six events;
  - a target, a timed hold, a set and a cancel behind a hold are placed in their order: the value holds from frame 640,
    the set at 896 cut, and the sides count the same at every update;
  - a node never started, dropped with a hold and a set behind it, is freed in the quantum both land in, and the sides
    count nothing;
  - holds landed in different quanta, at frame 128 before a target at 192 it cuts and at 640, are each placed at its
    own, the first from the older of the four landings;
  - a hold that has not landed waits while the snapshot moves on: held back behind four, it lands at 384 once the audio
    side has run on, and holds the target at 256 with a set there;
  - behind a hold, with the pool full, a second hold from now, a cancel and a timed hold are each `TooManyEvents`, and
    with the backlog full a hold from now is `TooManyCommands` first; nothing changes, and once the hold has landed the
    cancel is taken;
  - a hold from now lands where its command lands on either real-time route, in place and by message: 0.03 on a ramp
    to 1 at frame 12,800, the device having played to 384 while the program last read frame 0, the sides counting one
    event at each update;
  - a linear ramp from now to 1 over 512 frames, landing at 384 on an offset of 0, reads 0 there, 0.25 at 512 and 1 at
    2,048, where the set of 0.9 ahead of it was cut, never the 0.6 of a ramp from the program's frame 128; the sides
    count its start and its end, then its end; and on an offset of 0.5 holding no event it starts from a set of 0.5
    where it lands, which each side counts, 0.625 at 512;
  - an exponential one from 0.25 to 1 over 512 frames reads 0.25 where it landed and 0.5 halfway;
  - a target from now towards 1 with a time constant of 1/256 s reads 0 where it landed and 1 − e^(−128/187.5) at 512,
    and the program side holds it as a target: a hold at 1,024 adds a set to it on each side;
  - on a parameter already changing, a ramp from now starts from the 0.375 a ramp under way had reached, the old ramp
    cut to end there, and a target from now from the value a target under way had reached, held by a set, each side
    then holding the target where it landed, so a hold at 1,024 adds a set to it on each;
  - a ramp from now of no duration, linear or exponential, and a target from now with a time constant of 0 step to
    their values where they land, each parameter then holding one event;
  - a hold from now, a ramp from now and a set at 1,408, made in that order, land together and are applied in it, the
    ramp from now starting from the hold's 0.375 with no start of its own;
  - a ramp or a target from now is refused, changing nothing, as `Range` for a value, a target, a duration or a time
    constant out of range, a duration ending past 2^51 frames from the program's frame among them, `TooManyEvents` with
    one event free, where a hold from now is taken, and `TooManyCommands` with the backlog full, first; a hold from now
    made after the refusals lands as the first change;
  - a ramp and a target from now land where their commands land on either real-time route, each starting from 0.03, the
    value at 384, so holding it;
  - a change from now carries no frame: `hold … from now`, `linear … to 0.5 over 512 from now`,
    `exponential … to 2 over 256 from now`, `target … to 0.25 over 0.5 from now`;
  - with a pool of four events, a target under way on one parameter and a set on another, a ramp from now on the first
    is taken and the audio side refuses none of its events, the set its hold leaves being its start: the sides count
    three, the first reads the target's value where it landed, frame 384, and three quarters of it at 512;
  - an offset of 0 with a smoothing time of 512 frames, set to 1 once the program has read frame 128 and the audio side
    has rendered to 384, reads 0 there, where it landed, 0.25 at 512 and 1 from 896, and 0 at the call, never the 1 it
    glides to, the sides counting its start and its end, then its end; a second offset, its smoothing time 0, set at the
    same moment reads 1 at once and at 384, Web Audio's set rendered as if on time;
  - set to 1 before each of six updates, it reads 1 − 0.75^(k−1) where the kth landed, 0, 0.25, 0.4375 and on to
    0.7626953125, then, set to 0, turns from 0.822021484375 and reads three quarters of it a quantum later, the sides
    counting two events at every update;
  - a smoothing time below 0, NaN, infinite or of 2^51 frames is `Range`, changing nothing, and one of 0.0125 s, or 0,
    is answered as set; a smoothed set of NaN is `Range`, one with one event free `TooManyEvents`, where a set with no
    smoothing time is taken, and one with the backlog full `TooManyCommands`;
  - in a context on the tests' poisoned memory, the listener's parameters start at 0; setting a smoothing time sends no
    command; and a node made in the one row a smoothed node was freed from starts at 0, its set read at once;
  - a panner's positionZ, in a chunk of the pool, smoothed while its positionX and positionY keep 0, glides from where its
    set lands, 0 at 384 and 0.25 at 512, while positionX set at the same moment reads 1 at once;
  - a linear ramp from now to 0.5 over 128 frames, one after it to 2 over 256 and an exponential one after that to 1
    over 256, made together while the audio side has rendered to 896 and the program last read 128, on an offset of 1:
    0.5 at 1,024, 1.25 at 1,152, 2 at 1,280, 2 · 0.5^½ at 1,408 and 1 at 1,536, the sides counting the same events at
    every update;
  - a ramp after the last is `InvalidState` with none waiting, `Range` for its value or its duration, `TooManyEvents`
    with no event free, where one is enough, and `TooManyCommands` with the backlog full, changing nothing;
  - and with every event cancelled between a ramp from now and one after it, each side lets that one go: neither counts
    an event, the value stays as held, and the audio side counts one command refused.

  The `nodes` cases cover the twenty-five parts (thirty-three since the buffer player's buffers and loops, thirty-four
  since the curve) and
  `eventCapacity`'s range.

## The buffer player

**Web Audio's `AudioBufferSourceNode`, a source that plays an `AudioBuffer`** (decisions 3, 4, 32, 41, 44, 46, 48, 49 and 50;
Web Audio's § AudioBufferSourceNode).

### `audio::AudioBufferSourceNode`

- **Made like every node** with `AudioBufferSourceNode.make(context:, options:)`, a counted resource with a bare
  hand-off that moves. `AudioBufferSourceOptions.make()` takes Web Audio's defaults: `loop` false, `loopStart` and
  `loopEnd` 0 (seconds, `float64`), `playbackRate` 1 and `detune` 0 (cents, `float32`). The options are a value, which
  cannot hold a counted resource, so they carry no buffer: `setBuffer(buffer:)` sets it. Any of the four not finite is
  `Range` at the make, Web Audio's IDL `TypeError`, before anything is taken.
- **Its make sends its kind with its two parameters' values,** `NodeKind::BufferSource(playbackRate, detune)`, as text
  `made buffer source 0:1 at rate 2 detune -300`. A kind's parameters each take their make's value: a gain's 1, a
  constant's offset, and a buffer source's `playbackRate` then `detune`.
- **`playbackRate()` and `detune()` are its `AudioParam`s,** indexes 0 and 1 of its slot's two, `defaultValue()` 1 and
  0, unbounded as Web Audio's are, each its own: a value set on one is neither the other's nor another node's. Web
  Audio makes both k-rate and fixed; the render reads them once a quantum, with the render of its buffer.
- **`buffer()` and `setBuffer(buffer:)` are Web Audio's `buffer` attribute:** none until set, then the buffer set,
  shared. It is set whenever the source is not playing with one, each set replacing the last: before its start, and
  once its end is read, so the next start plays it (decision 115; Web Audio's `[[buffer set]]` takes one set only, as
  its source plays once). A set while it plays with a buffer is `InvalidState`, changing nothing, as Web Audio's second
  set; one while it plays with none is taken (below). The row holds it on the program side, so every copy of the node sees the one buffer, and lets it go when the audio side
  frees the node (the way back's `Freed`) or the row is taken again. A buffer set to none, Web Audio's `null`, is not
  offered.
- **A source has no input and one output;** it connects as every node does.
- **`start(when:, offset:, duration:)` is Web Audio's `start(when, offset, duration)`:** `when` in seconds on the
  context's clock, made a frame by decision 3's rule; `offset` seconds into the buffer; `duration` seconds of it, or
  none, `Optional<float64>`, to its end. Its buffer, if set, is held for the audio side (below), then a `Cue` command
  carries the buffer's id, the offset and the duration (−1 for none), and a `Start` its frame and its fraction. Its refusals, in Web
  Audio's order, change nothing: a start while it plays, its end not read, `InvalidState`, Web Audio's second start; a
  `when` negative, not finite or past 2^51 frames, or
  an `offset` or `duration` negative or not finite, `Range`; a backlog without room for its commands (two, three when
  its buffer is new to the context) `TooManyCommands`; and a context holding every buffer it declared
  `TooManyBuffers`.
- **It plays its buffer from its start's frame, frame for frame,** each channel it has, down-mixed by the speaker
  rules to the most a node carries when it has more (decision 38, § The render), `offset` into it, for `duration` of
  it or to its end, then it ends: Web Audio's prose, where its pseudocode ends a source only at its stop
  (RESEARCH.md § 14.1, disagreement 5). An offset and a duration become the buffer's frames as decision 3 makes a time a frame: one a frame
  made (`k / rate`) lands on that frame exactly, so 0.1 s at 48 kHz is frame 4,800 though `0.1 × 48000` is not.
- **Its playhead moves a step a frame** (decision 46): `playbackRate` times 2 to the `detune` over 1,200, each read
  once a quantum at its first frame (Web Audio's k-rate), times the buffer's rate over the context's; clamped to 1,024
  either way, as Chromium's and WebKit's are, and 0 when it is not a number, which holds the frame as a rate of 0 does.
  A negative step plays backwards, and a source not looping ends at its buffer's start. A duration counts what it
  plays at its rate, `|step|` a frame (RESEARCH.md § 14.1, disagreement 4). **An offset past the buffer's end is
  clamped to it,** as Web Audio's `start()` clamps it, and going backwards a playhead at the buffer's end is past its
  last frame: a silent frame, as the playback pseudocode and Chromium's catch-up have it, which counts nothing toward a
  duration (the prose's "buffer content to be output", and Chromium's, where the pseudocode counts it), then the buffer
  down. A playhead before the buffer's first frame going forwards is as silent, until it reaches it: a source going
  backwards from its start, started between frames while its pause holds it, stands there, and its rate may be turned
  before it is resumed.
- **It reads between frames linearly** (decision 46): a whole frame exactly, as Web Audio's text asks; otherwise the
  frame below and the one after it, `loopStart`'s after the loop's last (the seam spliced at `loopEnd`), and past a
  buffer's last frame not looping, the line through its last two (Chromium's, WebKit's and web-audio-api-rs's). A start
  between frames keeps its fraction (disagreement 1): the program side sends how far the start's frame is after its
  time, 0 for a time made from a frame, and the playhead moves by it times the step on the first frame, as Chromium and
  WebKit advance the read index; a late start has none, nor a start at 0, "now", which is never counted late. An offset
  or a loop point between frames is kept, where Chromium rounds the offset to a frame at a rate of 1. The same bits on
  every leg under `reproducible-float`.
- **Its frames are read in runs** (AUD-55): going forwards, every frame up to two before its next end or wrap in one
  loop, copied at a step of 1 from a whole frame and otherwise read on the line between its two, each to the bit what it
  is worked alone; the frames at an end or a wrap, a playback going backwards, one with a duration and one down-mixed
  are worked one at a time.
- **`loop`, `loopStart` and `loopEnd` are Web Audio's attributes,** in seconds: `loop()`, `loopStart()` and
  `loopEnd()`, the options' at the make, then each setter's, `setLoop(loop:)`, `setLoopStart(loopStart:)` and
  `setLoopEnd(loopEnd:)`, kept by the row so every copy of the node sees them. A loop point not finite is `Range`, at a
  setter and at the make, Web Audio's IDL `TypeError`. A start sends a `Loop(node, loop, start, end)` command after its
  cue when it loops, and a setter while it plays sends one, which takes effect from the quantum it lands in; with no
  room for it, `TooManyCommands`.
- **The loop's frames are Web Audio's `actualLoopStart` and `actualLoopEnd`,** its points as the buffer's frames by
  the offset's rule, each as its own definition reads it (decision 49), where the playback pseudocode's condition
  would loop the whole buffer: a `loopStart` below 0 is 0, and a `loopEnd` of 0 or below, or past the buffer's end, is
  the buffer's end. What is left loops when it is a range; a `loopStart` at or after `loopEnd`, or past the buffer's
  end, loops the whole buffer. **Its seam is spliced at `loopEnd`:** the frame after the loop's last is `loopStart`'s,
  never the frame after `loopEnd` (Chromium's and the Looping section's reading, RESEARCH.md § 14.1). **A step longer
  than the loop wraps by whole loops** (decision 50), as the playback pseudocode's `while` loops do, through
  `std::math::fmod`: forwards to `loopStart` plus the overshoot modulo the loop's length, backwards to `loopEnd` less
  it, and onto `loopStart` itself for whole loops, where Chromium and WebKit play silence for any quantum whose step
  passes the loop's length. **A playhead at or past `loopEnd` enters the loop at its start,** a start past `loopEnd`
  (disagreement 2) and a `loopEnd` moved before the playhead alike, as Chromium's read index does. **Going backwards,
  a playhead below `loopStart` enters at it,** a start below it (the pseudocode's first frame) and a `loopStart` moved
  above the playhead alike, as Chromium's and WebKit's clamp does; **one past `loopEnd` plays its tail down into the
  loop,** as all three do, the reader splicing at `loopEnd` only from a frame inside the loop, as Chromium's does
  (RESEARCH.md § 14.1, disagreement 3).
  A looping source plays until its stop or its duration, which counts what the loop plays; turned off while it plays,
  it plays on to its buffer's end and ends.
- **`stop(when:)`, `stopWithFade(when:, fade:)`, `ended()` and `startFrame()` are a constant source's,** a fade taking every channel
  of its buffer alike. It ends in the quantum that plays its buffer's last frame,
  its duration's last, or its stop: a buffer of one quantum from frame 0 ends in that quantum. **From the next quantum
  on it is silent, held or not,** as Chromium's finished source: it writes nothing and adds nothing, so what it fed
  sums the same whenever the program drops it, to the sign of a zero.
- **With no buffer it plays silence, and a buffer set after its start plays from its offset** from the quantum its
  command lands in, as Chromium's does, which leaves its read index where it is while it has no buffer (Web Audio's
  text leaves it to the implementation). The set sends the buffer's install, if new, and an `Attach`.
- **`playbackPosition()` is where it reads in its buffer, in seconds of its buffer's time** (decision 113; not Web
  Audio's, whose source has no position): its playhead as the audio side keeps it, read from the snapshot the last
  `update()` took (§ The snapshot), so at the instant `currentTime()` names, its buffer's frames over its buffer's
  rate. Its start's offset until its first frame, clamped to its buffer's end as the start clamps it; then where its
  step, its loop and their changes have taken it, a playhead moved by a rate of 2 reading 256 frames a quantum and one
  past the loop's end wrapped into it; once played to an end that end, its buffer's duration forwards and 0 backwards,
  never past either; and where its stop left it once stopped. `Optional<float64>`: `None` until the audio side has
  placed it in its buffer, before an update has read its start and its buffer landed, and while it has no buffer; a
  buffer set after its start reads from its start's offset once it lands. It is how a game reads where a sound plays,
  under loops and varispeed, for a progress bar, a clip's playhead or a voice resumed from where it was, as miniaudio's
  `ma_sound_get_cursor_in_seconds`, FMOD's `Channel::getPosition`, Unity's `AudioSource.time` and Godot's
  `get_playback_position` let one. It costs no call to the audio side and 8 bytes in each copy of a row, and the start it belongs to 8 more
  (§ The snapshot).
- **Its playhead, tested** (`tests/src/playhead_tests.kama`, the `playhead` cases, 7 of them, the first six seen red
  against a stub answering none, the seventh written for a mutation, each proved by mutation (§ Proved by mutation, A
  source's playhead)), one quantum an update at 48 kHz:
  - a source never started reads none, with no buffer and with one; one started at 0, 1,200 frames in, reads none
    before an update, then 1,328 frames, 1,584 after three quanta and 2,224 after eight; one started at frame 1,000,
    480 frames in, reads 480 until then and 504 after eight quanta, each its own;
  - one started with no buffer, 480 frames in, reads none after two quanta though its start was read, and 608 once its
    buffer, set after its start, landed in the third;
  - a buffer at 24 kHz reads 64 of its frames, over 24,000, after a quantum and 128 after two;
  - a buffer of 1,000 frames looped whole reads 24 after eight quanta, and one looped from frame 240 to 480, 272 after
    four;
  - a rate of 2 reads 256 after a quantum and 320 after a second at 0.5; a detune of 1,200 cents, 256; and a rate of
    2,000 on a loop of 1,000 frames, clamped to 1,024 frames a frame, 72, where the rate unclamped would read 0;
  - 64 frames played through read 64, their duration, and still three quanta later; at a rate of 1.5, its playhead
    stepping to 64.5, 64; 64 frames started a second in read 64; a stop at frame 200 reads 200; and one played backwards from frame 480 reads 352 after a quantum and 0
    once past its start;
  - in a context of one row, a source made in the slot of one that played through, was held three quanta and was
    freed reads none before an update, the snapshot's row still naming the first and its playhead, and none after its
    make landed, its buffer set and never started; started, it reads 64 frames at the update after, each side counting
    its starts from none again (decision 115, sharpened for its mutation pass).
- **`pause(when:, fade:)` and `resume(when:, fade:)` pause it and resume it with a fade** (decision 113; not Web
  Audio's, whose source has neither: a page stops it and makes another): from `when`'s frame, or the quantum the call
  lands in when that has passed, counted late unless at 0, its output, every channel, ramps linearly over the fade's
  frames to 0 paused or to 1 resumed, at k frames into n from level a to b (a × (n − k) + b × k) / n, worked in float64
  and rounded once to a float32, as a stop's fade. **A frame at level 0 is held:** silent, reading nothing, so its
  playhead and its duration stand still and the frame after reads where it stopped. So a pause's fade plays on through
  its frames and holds at its end, a resume's first frame is held, and nothing is heard twice. The frames a quantum holds
  are one run, at its start or at its end, so the render leaves them out of the frames it reads, found once a quantum
  and only in a quantum a ramp crosses: a held frame changes nothing of its playback, not even a loop's wrap, and a
  source never paused tests nothing a frame. Held, it keeps its node and reports no end, and a quantum it is held
  through writes nothing, as a silent node. **The latest pause or resume
  wins,** as a later stop does (decision 107): one landing on a ramp under way takes over where it lands, from the level
  reached, to its own target at its own end; one landing before the last has begun replaces it whole, from the level
  held before it. So a resume of a source playing and a pause of one held change nothing, and a pause and a resume
  called together, the resume later, leave it playing. **One clock:** a stop ends it at its frame, paused or not, the
  stop's fade times the pause's level; and a pause before its start's frame holds it from there, so its start, still
  reported, finds it held at its offset. Released while held for good, paused and its fade done, it can sound no more,
  so it ends in that quantum and is freed (decision 4). Its refusals are `stopWithFade`'s, and after its end it changes
  nothing. Each crosses as its own command, carrying its frames, so the page route carries it as it is. It costs 24
  bytes a node row, the player's ramp, its flag in the loop's padding.
- **Its pause, tested** (`tests/src/pause_tests.kama`, the `pause` cases, 11 of them, each seen red against stubs that
  took every call and did nothing, and proved by mutation (§ Proved by mutation, A source's pause)), at 48 kHz on a
  counting buffer, frame k holding k + 1:
  - paused at frame 300 with no fade it reads 300 frames at 384 and at 640, is silent from 300 to 700, and resumed at
    700 counts on from 301, reading 624 at 1,024, with no end;
  - paused from 256 over 128 it is (257 + k) (128 − k) / 128 and reads 384 at 384, where its fade ends; resumed then
    from 600 over 256, it holds until 600, frame 600 is silent and reads nothing, then (384 + k) k / 256, then full from
    856, and it reads 807 at 1,024;
  - the latest wins: two resumes of a source playing change nothing; a pause at 300 replaced by a resume at 500 before
    it began never pauses; a pause now over 256 and a pause at 300 over 64, landing together, play on to 300 and fade
    from there, the first having rendered nothing; a pause of a source held changes nothing; a resume at 320 over 64,
    landing at 256 on a pause from 128 over 256, takes it over there from 0.5, to 1 at 384, not holding 0.5 until 320;
    and a pause landing at 384 on a resume from 256 over 256, at 0.5 having read 127 frames, turns it down to 0 at 512;
  - held from 128 and stopped at 600, it has not ended at 512 and has at 640; a pause from 256 over 128 inside a stop's
    fade from 128 over 512 multiplies with it, holds it silent from 384, and it still ends at 640; a stop at 256 inside
    a pause's fade from 128 over 512 ends it there;
  - started for 400 frames, paused at 200 and resumed at 600, it counts to 200, is silent to 600, counts from 201 to 400
    by 800 and ends, reading 400;
  - started at 512.5, so at frame 513 half a frame after its time, 100 frames in, paused at 256 and resumed at 768 once
    384 frames are rendered, it reports its start at 513, reads 100 at 640, its start's fraction dropped with the
    quantum it was held through, and counts on from 101;
  - a pause over 64 frames and a resume at frame 100, landing at 256 and 512, are each counted late and take effect
    there, the pause fading from 256 and the resume counting on from 321; at 0, neither is counted;
  - before a start InvalidState, at −1 s too, and for a resume; Range at −1 s and over −1 s with the backlog full, then
    TooManyCommands; Range at NaN and infinity, over NaN and infinity, for a fade ending at 2^51 frames and a time at
    it; each changing nothing; after its end a pause and a resume are taken and the audio side refuses neither;
  - released while its pause fades from 128 over 128, it is kept while it fades, then freed with its row; a held one
    paused alike is kept, with no end;
  - it sends `pause 0:1 at 1500, fading over 480`, `resume 0:1 at 2000`, `pause 0:1 at 2500` and `resume 0:1 at 3000,
    fading over 240` after its make, its cue and its start;
  - at a rate of −1 from its buffer's start, started at 99.75 with its pause from 50, turned to a rate of 1 at 128 and
    resumed at 200, frame 200 is silent, a quarter of a frame before its buffer, and it reads on from 1.75 (seen red
    reading the sample before the buffer, 2026-12-27);
  - on both routes (`tests/src/bymessage_tests.kama`, the `by-message` cases), a source paused once playing reads 128
    frames at the update after the pause landed and at the next, and 256 at the update after the resume landed.
- **It starts again once its end is read** (decision 115; not Web Audio's, whose source plays once: a page makes
  another for each play). Once an update has read its end, played to its buffer's end or its duration's, or stopped,
  `start(when:, offset:, duration:)` is taken again, with every refusal it has the first time, and plays as a first
  start does: its own frame by decision 3's rule, its own offset and duration, its buffer held for the audio side again
  and let go after its new end (decision 44), its start's frame reported on the way back. **It begins afresh:** on the
  audio side its cue makes it anew, unstarted, with no end, no stop and no stop's fade of the last start, and its
  playback new, so no pause's ramp, no playhead and no start's fraction of the last is kept; what the program set stays, its loop and
  its points, sent with it again, and its parameters. Until the update after it lands, `ended()` is false,
  `startFrame()` none and `playbackPosition()` none, never what the last start left. A start before its end is read,
  while it plays or after its stop was sent, is `InvalidState` and changes nothing: so the way back never holds two
  starts' reports of one source, and the audio side, which takes a cue of a buffer source only before its first start
  or once it has ended, and a start only of a source unstarted, never refuses one. A start no call sends, without its
  cue, is refused there and counted: one of a source playing, and one of a source ended and not cued again. A constant source still starts once. It is what lets a mixer keep a voice's chain wired and start its
  source again for each play, as miniaudio's `ma_sound_start` does for a sound at its end (AUD-50, RESEARCH.md § 24.2).
  **Each start, the first too, gives it the place in the render's order of a node just made and connected**
  (decision 119; § The render's order), so what it feeds sums it as it would a node made for that play.
  It costs 40 bytes a node row: the start the snapshot's row belongs to in its three copies, 24, the audio side's count
  of its cues, 8, and the program side's of its starts, 8.
- **Its start again, tested** (`tests/src/restart_tests.kama`, the `source-restart` cases, 8 of them, the first seven
  seen red against the build before it, which refused every start again as `InvalidState`, and the eighth against the
  step's first engine, which took a start of an ended source with no cue; each proved by mutation (§ Proved by
  mutation, A source that starts again)), at 48 kHz on a counting buffer, frame k holding k + 1:
  - a ramp of 64 frames from 0 ends in the first quantum, reporting frame 0; started again at frame 256 it reads not
    ended and no start's frame until the next update, then plays 1 to 64 from frame 256, silent between, ends again
    and reports 256;
  - stopped at frame 100, then started again at 0, 10 frames in, with its own stop at 200, it lands at 128 and plays 11
    on to 200; its buffer then set to a ramp of 64 and started a third time at 384, it plays 1 to 64 there and ends;
  - started again at 0 after a pause then a stop, after a stop with a fade of 64 frames, and after a stop of one looping
    its first 32 frames, it plays 1 to 32 at full level from frame 128, the loop's twice;
  - a start while it plays, and one after its stop before the update that reads its end, are `InvalidState`, the
    output unchanged; once its end is read a start at 0 plays from frame 256, and the audio side refused nothing;
  - a ramp of 64 set, then one of 32 before the start, plays the 32; a set while it plays is `InvalidState`; set to a
    ramp of 16 once it ended, the next start plays the 16;
  - the context holds one buffer at the first start, none at the flush after the end is read, one at the start again,
    and none at the flush after its second end is read;
  - played through, it reads 64 frames; started again at frame 512, 16 frames in, it reads none before an update, 16
    at the update its start lands in with its start's frame 512, and 64 once it has played through again;
  - a start forged while a ramp of 64 frames plays, and one forged at frame 256 once it has ended, with no cue since,
    are each refused and counted on the audio side, changing nothing; a start again sent after them at frame 384 is
    taken, plays the ramp there, and reports 384;
  - on both routes (`tests/src/bymessage_tests.kama`, the `web-routes` cases), a source of 200 frames played through
    reads 200, then started again at its end, 200 frames in, reads none at the update that sends it, and 200 after a
    quantum with its start's frame 512: its row posted on its new start's count though its playhead never moved.
- **The context holds a buffer once for all the sources that play it** (decision 44): a table of `bufferCapacity`
  ids, each counted by its sources, with its samples held. The first source's start sends an `Install`, the samples'
  address, frames, channels and rate, which the audio side reads in place; another source of the same buffer counts
  it up and sends nothing more. A source's end or freeing, read on the way back, counts it down, and at the last the
  context lets the samples go; the next flush sends `Forget`, after which its id is free, since every later install
  lands behind it. Nothing is added to the way back. So the samples live until the last source playing them is done,
  though the program has dropped every handle, and the audio thread never frees them (decision 5). On the page route
  the worklet's instance will hold its own copy of each, once (AUD-7).
- **A start finds the id its samples are held at through an index of their address** (decision 123), so it costs the
  same at any `bufferCapacity`: the places are a power of two at least twice the capacity, drawn at the make and never
  grown, each holding an id or 0 for none. The samples' first frame's address, times 2^64 over the golden ratio, gives
  its top bits as their place (Fibonacci hashing, so blocks a page apart land far apart), and a lookup reads from it
  to their id or to an empty place, comparing each id's samples with the table's. A new hold writes its id at the empty
  place its lookup stopped at. A let-go takes it out at once, its samples' hold going with it, and moves each id after
  it, up to an empty place, back into the hole when the hole lies between its own place and it, so every id stays
  reachable from its place and no marker is left. At most half the places are taken, so a lookup always stops, and
  reads one place or a few: the table holds what the index finds and nothing else. A buffer the program holds keeps
  its address, which is why its block is never moved while any context holds it (decision 44). Chromium's
  `AudioBufferSourceHandler` holds its buffer's contents counted in the source itself, with no table, and miniaudio's
  resource manager finds a data buffer in a tree by a hash of its name at its make (decision 123).
- **Tested** (`tests/src/lookup_tests.kama`, the `lookup` cases, 3 of them, each read through the package's seams:
  the places the last lookup read, where a buffer's lookup starts and the index's places, and the oracle, what the
  index and the table disagree on. The first was seen red on the scan, a start at 4,096 buffers reading 8,190 places;
  the others were written with the index or for its mutations, and all are proved by mutation, § Proved by mutation):
  - with all but one of 8 buffers held by looping sources, and again of 4,096, a start on the buffer held next to last
    and one on the first each read at most 16 places and take no new hold, and a start on a buffer not yet held reads
    at most 16 and then the context holds every one (on the index each read 1, at both sizes);
  - of a context of 3 buffers, whose index has 8 places, two buffers whose lookups start at the last place and one at
    the first, held in that order, so the second's id is stored past the end and the third's after it: with the second
    let go, the index agrees with the table, and a start on the third takes no new hold;
  - 40 seeded runs of 300 random steps at each of three sizes, 2 buffers in 4 places, 3 in 8 and 6 in 16, of 16 rows
    playing 10 buffers through at most 12 sources at once: sources made on a buffer and started, stopped and dropped,
    curves set on a gain and updates run, each start's lookup reading from 1 to every place, and each step leaving
    every id in the index at a slot that holds it, every buffer held found at its id, and as many ids as buffers held;
    then, with everything let go and 40 updates run, nothing is held and the index agrees.
- **The commands it adds,** each at most 40 bytes: `Install(buffer, samples, frames, channels, rate)`, as text
  `install buffer 0:1 of 1 by 300 frames at 48000 Hz`; `Forget(buffer)`; `Cue(node, buffer, offset, duration)`,
  `cue 0:1 on buffer 0:1 from 0.125 for 0.5`; and `Attach(node, buffer)`, `attach buffer 0:1 to 2:1`. The audio side
  refuses and counts an install at a held id, a forget of none, a cue to a node that is not a buffer source or has
  started and not ended, or naming a buffer it does not hold, and an attach to a source that has one.
- **Tested** (`tests/src/buffer_source_tests.kama`, the `buffer source` cases, 69 of them: the first 41 each seen red
  against a stub first, the defaults' against options stubbed wrong, but the last two, which mutations proved: a wrong
  frame count in the install and a cue without its duration, each caught; then the cases the mutation pass wrote,
  § Proved by mutation, the buffer player; then the loop's edges, each seen red first or proved by mutation; then an
  ended source's silence, seen red first; then a rate or a detune not finite, seen red first, 2026-12-24; then four
  hundred at random, which held before its frames were read in runs and hold after, 2026-12-27):
  - four hundred sources at random, of one to three channels of noise, 1 to 900 frames at 48, 44.1, 24 or 96 kHz, one in
    four holding an infinity, at a rate of 0 or from a sixteenth to forty of either sign, whole or not, looping or not, whole or
    between points, from an offset and a start on a frame or between two, for a duration or to its end: 1,024 frames of
    each to the bit Web Audio's playback worked one frame at a time;
  - the options take Web Audio's defaults;
  - a make sends `made buffer source 0:1 at rate 2 detune -300`, its parameters start at 2 and −300, their defaults
    are 1 and 0, and it has no input and one output;
  - a value set on one source's `playbackRate` and `detune` is neither the other's nor another source's;
  - a `playbackRate` of NaN or infinity, or a `detune` of −infinity or NaN, at the make is `Range`, no row held and
    nothing sent;
  - `buffer()` answers none, then the first set through any copy of the node; a second set before the start, through
    a copy, is taken, and a set once it plays `InvalidState`, the buffer the second, 2 channels by 10 frames: seen red
    first, the second set refused (decision 115);
  - a buffer set on a source dropped before it started is let go once an update reads the node's freeing, its blocks
    back at its own last drop;
  - a ramp's frames play from frame 100 to 399 and then silence, the source ended; from an offset of 50 frames; from
    0.1 s, frame 4,800; for a duration of 100 frames from an offset of 10; up to a stop at frame 150; and a buffer of
    128 frames ends in the quantum it fills;
  - a held source of a 64-frame ramp, started at 0 beside a source of −0 over 512 frames, plays 1 to 64, then 0 to
    frame 128, and has ended; from 128 the destination holds the other's −0 bit for bit to 512: seen red first, frame
    128 holding +0, the ended source's zeros added on every quantum it was held;
  - its refusals in order: −1 s, NaN, an offset of −1 s or infinity, a duration of −1 s or NaN `Range`; a backlog
    with room for two of three commands `TooManyCommands`, holding no buffer; a second start `InvalidState`, also at
    −1 s; a second buffer in a context of one `TooManyBuffers`, while a third source of the held one is taken;
  - with no buffer it plays silence, and a buffer set after the start plays from its offset of 10 frames at frame 256;
  - two sources of one buffer, released while they play, hold one buffer on each side and its samples though every
    handle is dropped; once both have ended, both sides let it go and the samples are freed;
  - a start sends `install`, `cue` and `start`, a second source of the buffer no install, and a set after a start
    `attach`;
  - the options declare 1,024 buffers, none is `NotSupported`, and each takes 200 bytes on a 64-bit target, 176 on
    wasm32, its report on the way back 24 of them (192 and 168 until a start's report, decision 111; 184 and 160 until
    every slot array listed its held, AUD-43);
  - a write into a buffer a source plays goes to a copy: the source plays the ramp it took, every handle reads the
    write, a later source plays it, and the old block is freed once the source is done; with no room for the copy the
    write is `OutOfMemory`, the buffer unchanged, and taken with room; before any start a write draws nothing;
  - a write window views both channels of a 2 × 100 buffer, 200 samples, and its writes at frame 3 and at channel 1's
    slice read back;
  - inside a window a start of a source on the buffer, and a set of it through another handle, are `InvalidState`,
    holding no buffer, and both are taken once it closes;
  - a window on a playing buffer with no room for the copy answers `OutOfMemory` over 0 samples; with room it writes a
    copy, the source playing the ramp it took and the buffer reading the window's 9s;
  - the loop attributes are the options' at the make, set through a copy, a NaN `loopStart` and an infinite `loopEnd`
    `Range`;
  - a whole loop of a 100-frame ramp plays 1 to 100 round and round over 1,000 frames and never ends; with points 20
    and 50 it plays 1 to 50, then 21 to 50 round, every seam frame for frame; a start at frame 70 enters at 21; points
    in the wrong order, and a `loopEnd` past the buffer, loop it whole; a duration of 100 frames plays 1 to 50, 21 to
    50 and 21 to 40, then it ends;
  - while it plays, a `loopEnd` moved to 60 takes effect from the next quantum, and the loop turned off plays on from
    47 to the buffer's end, 100, and ends;
  - a rate of 2, and a detune of 1,200 cents, read every other frame and end at the buffer's end; a rate of 0.5, and a
    24 kHz buffer at 48 kHz, read 1, 1.5, 2 … 300 and then 300.5, extrapolated; a start at frame 100.5 plays 1.5 at
    frame 101; an offset of 10.25 frames reads 11.25; a rate of −1 from frame 50 plays 51 down to 1 and ends; a duration
    of 100 frames at a rate of 2 plays 50; at half speed over the loop 20 to 50, the frame between the loop's last and
    its start is 35.5; a rate of 2 set at frame 64 takes effect at frame 128; a rate of 2,000 reads every 1,024th frame;
    a rate of 0 detuned to infinity holds its frame and never ends;
  - a 24 kHz ramp at a rate of 0.75 detuned by 37 cents hashes `18259665384203582654` natively and on wasm, debug and
    release;
  - going backwards over the loop 20 to 50 from frame 40, it plays 41 down to 21, then 50 down to 21 round again, and
    never ends: green on its first run, as the wrap was built, and proved by three mutations of the wrap (to
    `loopStart`, a frame early, and none), each caught;
  - over the points −10 and 50 frames it plays 1 to 50 round and round; with `loopStart` 20 and `loopEnd` 0, or −10,
    it plays 1 to 100, then 21 to 100 round (decision 49), each seen red first, looping the whole buffer;
  - at a rate of 100 over the loop 20 to 50 from frame 30 it plays 31, 41, 21 round, and at −100, 31, 21, 41, the
    first wrap three whole loops landing on `loopStart` (decision 50): each seen red first, forwards reading 21, and
    backwards 0 from before the buffer's first sample; and three mutations of the wrap (one loop taken off either way,
    and an exact multiple landing on `loopEnd`, as Chromium's arithmetic does), each caught;
  - going backwards over the loop 20 to 50: from frame 10 it begins at 21, then 50 down round; from frame 70 it plays
    71 down to 51, then 50 down round; at −0.5 from frame 70 the tail reads 71, 70.5 … 51, then the seam 35.5; and over
    the loop 10 to 90 from frame 89, a `loopStart` moved to 60 while it plays at 41 takes it to 61, then 90 down round
    the loop 60 to 90. Each seen red first: the build played 11, jumped to `loopEnd`'s 51, and read on below the new
    loop;
  - going backwards from a 100-frame buffer's end, and from an offset of 150 frames, clamped to it, frame 0 is silent,
    then 100 down to 1, and it ends; with a duration of 10 frames, 100 down to 91; looping over 20 to 50 from 150, a
    silent frame, 100 down to 51, then 50 down round; each seen red first, the build ending at once;
  - backwards from a stereo buffer's end in a stereo context, each channel's frame 0 is silent, then each plays its own,
    100 down to 1 and 1,099 down to 1,000, and it ends: green on its first run, and proved by the mutation that reads
    the silent frame (channel 0 read 1,000, channel 1's first frame), and by the buffer player's two that waited for
    stereo buffers (§ Proved by mutation), each caught.

## Space: the panner and the listener

**Web Audio's `PannerNode` and `AudioListener`, the first part of the sounds an fps needs** (AUD-30's first part;
decisions 3, 103, 105 and 106; Web Audio's § PannerNode, § AudioListener and § Spatialization/Panning, read from
its editor's draft at `afa7542e`): their parameters and attributes, and the panner's render, its "equalpower" model
the three distance models and the sound cone (step 7d, decision 135). HRTF comes with its rungs (AUD-15 to AUD-18).

### `audio::PannerNode`

- **Made like every node** (decisions 4, 34 and 35), with `PannerNode.make(context:, options:)`, a counted resource
  with a bare hand-off that moves. `PannerOptions.make()` takes Web Audio's defaults: `panningModel`
  `PanningModelType::EqualPower`, `distanceModel` `DistanceModelType::Inverse`, a position of 0, 0, 0, an orientation
  of 1, 0, 0 (`float32`), `refDistance` 1, `maxDistance` 10,000 and `rolloffFactor` 1, and no cone, `coneInnerAngle` 360,
  `coneOuterAngle` 360 and `coneOuterGain` 0 (`float64`).
- **Its make sends its kind, its two chunks, then each option that is not its default,** in its parameters' order: as
  text `made panner 0:1`, two `chain 0:1 chunk …`, then for example `assign 0:1 param 0 to 2`. Its six parameters are
  its two and its two chunks' four past them (§ Parameters, The pool of a node's parameters).
- **Its position and orientation are its six `AudioParam`s,** `positionX()` to `orientationZ()`, its parameters 0
  to 5, a-rate and unbounded as Web Audio's are, each its own, automated as any parameter, and read back from the
  snapshot as a gain's are, in place and by message.
- **Its attributes, its 6 to 13,** are set by their setters and never automated (decisions 106 and 135):
  `panningModel()` and `setPanningModel(panningModel:)`, `distanceModel()` and `setDistanceModel(distanceModel:)`,
  `refDistance()`, `maxDistance()`, `rolloffFactor()`, `coneInnerAngle()`, `coneOuterAngle()` and `coneOuterGain()`
  with their setters. A getter answers the exact value set, the
  same from every copy of the node; the render uses it rounded to a float32.
- **Its refusals change nothing,** at the make and at a setter, in this order:
  - `Range`, Web Audio's `RangeError` and its IDL's `TypeError` for a float not finite: `refDistance` or
    `rolloffFactor` below 0, `maxDistance` not above 0, or any of them, a cone's angle or its outer gain not finite; at
    the make, a position or an orientation not finite;
  - `InvalidState`, Web Audio's `InvalidStateError`, for a `coneOuterGain` outside 0 to 1. An angle may be any finite number,
    as Web Audio's: past 360 it is undefined there, and here half its size is compared as any is;
  - `NotSupported` for `PanningModelType::HRTF`, until its rungs;
  - then a setter's `TooManyCommands`, with the backlog full; and the make's own, `TooManyCommands` with no room for
    its make, its chunks and its options' values, `TooManyParameters` with the pool
    short of two chunks, `OutOfMemory` with no room in the context's memory for its attributes, then `TooManyNodes`.
- **Its input takes at most two channels,** Web Audio's `channelCount` of 2 at `clamped-max`, a wider sum down-mixed
  to stereo by the speaker rules (§ The render), and **its output is stereo,** in nodes of one channel its down-mix,
  half of each, counted as a buffer's is.

### The panner's render

Web Audio's § Spatialization/Panning, in `audio::graph`'s `spatial.kama` and the engine's `renderPanner`:
- **The azimuth** is the source's around the listener, from the panner's position and the listener's position,
  forward and up, by the spec's steps: the source's direction projected onto the listener's horizontal plane, its
  angle from the right vector, 0 ahead and 90 on the right. The geometry is float64 from the parameters' float32
  values, as Chromium's azimuth and all of Gecko's are.
- **Where the spec's normalizing is undefined, the azimuth is 0:** a source at the listener, straight above or below it,
  or a listener whose forward lies along its up. A vector that cannot be normalized stays zero, as Chromium's does, so
  every dot product with it is 0; and each dot product is clamped to [−1, 1] before `acos`, as Chromium's is, since a
  direction exactly on the right can round to 1.0000000000000002. Straight above a listener that is tilted, what the
  projection leaves is a rounding and not zero, up to 1.2e-15 of a direction of length one over 800,000 turns of whole
  numbers, and it points anywhere: a listener facing (0, 1, −1) with (1, 3, 3) up heard a source at (1, 3, 3) at 76.7°,
  nearly hard right. No longer than 1e-14, it is zero here, so the source is in the middle. Chromium normalizes it.
- **Equal power:** the azimuth folded into [−90, 90], a source behind panned as its mirror in front; a mono input at
  x = (azimuth + 90) / 180 goes out as its value times cos(x π/2) on the left and sin(x π/2) on the right; a stereo one,
  at x = (azimuth + 90) / 90 on the left and azimuth / 90 on the right, keeps the channel on the source's side and adds
  the other times that side's gain, the other channel times its own.
- **The distance gain** multiplies both: "linear" 1 − f (d − d₀) / (d₁ − d₀), the distance clamped between d₀ and d₁,
  the lesser and the greater of `refDistance` and `maxDistance`, and 1 − f where they are equal; "inverse"
  ref / (ref + f (max(d, ref) − ref)); "exponential" (max(d, ref) / ref)^−f; and 0 for the last two at a `refDistance` of
  0. `rolloffFactor` is clamped to its model's nominal range, [0, 1] for "linear", in every case, as the spec says and
  Gecko does (Chromium leaves it unclamped where the two distances are equal).
- **`distanceGain(model:, distance:, refDistance:, maxDistance:, rolloffFactor:)` answers that gain,** a `float64` worked
  from the values given, for a program that weighs a sound by how it will be heard before a panner renders it. It takes
  any value, as the formula's, a panner's setters refusing a setting out of range; the render computes with the panner's
  settings rounded to float32. No browser has it: Web Audio computes the gain inside the panner alone. A voice's is
  `heldDistanceGain` (§ A voice in one node, Held at its `maxDistance`).
- **Every parameter is a-rate:** the pan is computed once for a quantum in which none of the twelve that place the
  source and the listener moves, as Chromium computes once while none has sample-accurate values, and at every frame
  otherwise. The attributes, which only a setter changes, hold through a quantum. Each sample is computed in float64
  and rounded once to a float32.
- **A panner's azimuth is never narrowed.** How near its source is and how high change only its gain and the azimuth
  above, as Web Audio's; a voice's narrowing (§ A voice in one node, How near and height narrow it) is no panner's.
- **The cone's gain multiplies both too** (§ Sound Cones), by the angle between the way the source faces, its orientation, a
  direction of any length, and the way to the listener: 1 within half of `coneInnerAngle`'s size, `coneOuterGain` past half
  of `coneOuterAngle`'s, and between them 1 − x + `coneOuterGain` x, x how far the angle is from the one to the other. A
  source with an orientation of 0, 0, 0 has none, nor one with a `coneInnerAngle` of 360, within which is everywhere. At the listener's own place, in no direction from
  the source, the angle is 90°, as Chromium's dot product with a zero vector makes it. The orientation's three are read, and
  move the pan from once a quantum to every frame, only where there is a cone. It steps where they or the attributes step, as
  Web Audio's does; a voice's does not (§ A voice in one node, Which way it faces).
- **A panner nothing feeds sounds nothing,** and one whose chain is shorter than its parameters, which no make
  leaves, sounds nothing and reads no parameter it does not hold.

### `audio::AudioListener`

- **Every context has one,** its own: `listener()` on `BaseAudioContext`, Web Audio's `listener` attribute, a handle
  that holds the context's state as the destination's does, so `copy` shares it. A program never makes or releases it.
- **Nine `AudioParam`s,** a-rate and unbounded: `positionX()` to `positionZ()`, 0 by default; `forwardX()` to
  `forwardZ()`, 0, 0, −1; and `upX()` to `upZ()`, 0, 1, 0. Each is its own, automated as any parameter, its timeline
  living as long as the context.
- **Its parameters are the context's own,** past the pool (§ Parameters, The pool of a node's parameters), so it takes
  nothing from `parameterCapacity`, and its id is one no node holds.
- **A context has as many as it declares** (decision 138): `listenerCapacity` on each context's options, 1 by default and
  at most 8, `NotSupported` outside it. `listenerAt(index:)` on `BaseAudioContext` answers each as an
  `Optional<AudioListener>`, none past them, the first being `listener()`'s.
- **`weight()`** is a tenth `AudioParam`, past Web Audio's nine, a-rate and from 0 to 1: how much is heard by it, 1 by
  default for the first and 0 for each other. A voice is heard by them as § A voice in one node, Who hears it, says; a
  `PannerNode` by the first alone, whole, whatever its weight, as Web Audio's is by the only one it has.
- **Where each is, is worked once a quantum for all that are heard by it,** in a table of its place, its head's axes and
  its weight, when the first placed node asks: at the quantum's first frame where nothing of it moves, else at every one.
  The table takes 14 KB a listener.

### Tested

`tests/src/panner_tests.kama`, the `emitter`, `panning`, `distance`, `param` and `listener` cases, 14 of them, written
with the code, each green on its first run and so proved by mutation (§ Proved by mutation, The pool, the panner and
the listener):
- a panner's six parameters are 0, 0, 0 and 1, 0, 0 by default or its options', each its own, read back once
  rendered;
- its parameters past the first two follow the render as a gain's do, an orientation's ramp read at frame 256;
- its make sends its kind, its two chunks, then its options' values not the default, in order;
- a position or orientation not finite at the make is `Range`, changing nothing;
- in place and by message, a panner's last parameter and the listener's read the snapshot's value;
- `panningModel` is equal-power by default, and HRTF `NotSupported` at the make and its setter, changing nothing;
- the distance attributes' defaults, an options' values and each setter's, read exactly from every copy;
- each distance attribute's `Range` refusals at its setter and at the make, infinity among them, changing nothing;
- with the pool short, `TooManyParameters`, changing nothing;
- a freed panner's chunks come back, the audio side's events with them, and the next node on them starts from its
  defaults, a later event on its last chunk read back, nothing refused;
- a pool below 0 or odd is `NotSupported`, 0 a context with none, one no memory holds `OutOfMemory`;
- with the backlog short of a make's commands, `TooManyCommands`, changing nothing;
- a forged chunk, chained, past the pool or for a node with none left, and a forged value for a parameter a node does
  not have, are refused and counted, and the chains stay whole;
- the listener's nine parameters at their defaults, each its own, read back once rendered, none from the pool.

`tests/src/spatial_tests.kama`, the `panning`, `distance` and `listener` cases of the render, 14 of them, the last
the golden's reference, and the `panning` golden, each held to a reference written in the test from the spec's
formulas in float64, apart from the engine's code. Eight were seen red against the input passed through; the silent
panner, green with it, the four written with the render (the mono context's down-mix, the short chain, the slot's
bound and the golden), and the sharpenings the mutations asked for were proved by mutation (§ Proved by mutation, The
panner's render):
- a mono constant panned on the left, in front, on the right, behind, and behind on the left, mirrored in front;
- a stereo source of 0.5 and 0.25 at −45 and at 45, by the spec's stereo rule on each side;
- in a quad context, a quad source down-mixed to stereo before it is panned and the output's two surrounds silent,
  and in a mono context the stereo output down-mixed by the destination;
- azimuth 0 for a source at the listener, straight above it, and below and beside a listener facing along its up;
- azimuth 0 for one straight above and straight below a tilted listener (2026-12-27, red at 76.7° before its fix), and
  90 for one to a level listener's right by a third of a billionth of its height, which a wider bound would centre;
- a position ramped inside a quantum, every frame panned by its own position;
- a panner nothing feeds, and one forged with no chunks fed a constant, both silent, nothing refused;
- in nodes of one channel, the stereo output carried down-mixed and counted once a quantum;
- a gain made in a freed panner's slot takes all four channels of a quad source, the panner's bound gone;
- each model's gain within, under and past its range, at a `refDistance` of 0, at the listener with it, at equal
  distances with `rolloffFactor` 0.25 and 3, and with `refDistance` above `maxDistance`; and by "inverse" and by
  "exponential" going on down past a `maxDistance` of 5 and of 8;
- a setter's attribute is the render's from the quantum it lands in;
- `distanceGain`, at 15 of those places, within 10^−12 of the reference and what a panner there renders, written red
  first against a stub answering 1 (§ Proved by mutation, The distance in a steal);
- the listener moved, turned to face +x, upside down, facing (1, 0, −2) with the source exactly on its right, where
  the dot product rounds past 1, and facing −z with its up leaning forward, (0, 1, 1), made square to it;
- the golden: a second of a mono wave going round the listener 3 m out by the "exponential" model and a stereo wave
  standing at (2, 1, −4) by the "linear" one, the listener rising 1.5 m and, over the second half, turning from −z to
  +x. Its error's power is 1.6e-15 of the reference's (−148.0 dB), the float32 samples' own rounding, held within
  2e-15, then to `tests/goldens/panning.hash`, the same on every leg under `reproducible-float`.

## The lower tier's effects

**Web Audio's effect nodes, and the chain that holds them in order** (AUD-30's second part, step 5; decisions 3, 118,
128 and 129; Web Audio's § StereoPannerNode and § BiquadFilterNode, read from its editor's draft of 21 December 2026):
the stereo panner, then the biquad filter, the first node with state and a tail, then `EffectChain`, the effects
between two nodes that a bus's are (§ Buses). The compressor and the meters come next, each with its state drawn at its
make as the filter's is, and its tail (decision 128).

### `audio::StereoPannerNode`

- **Made like every node** (decisions 4, 34 and 35), with `StereoPannerNode.make(context:, options:)`, a counted
  resource with a bare hand-off that moves. `StereoPannerOptions.make()` takes Web Audio's default, a `pan` of 0
  (`float32`). It holds no state and has no tail, so its make draws nothing.
- **Its make sends its kind with its pan,** one command, as text `made stereo panner 0:1 at pan -0.5`. Its one
  parameter is in its row (§ Parameters, The pool of a node's parameters), so it takes nothing from the pool.
- **`pan()` is its `AudioParam`,** its parameter 0: a-rate, 0 by default, its `minValue()` −1 and its `maxValue()` 1,
  automated as any parameter. The render clamps the value it uses to [−1, 1] at every frame; the timeline itself is
  never clamped, so a value outside it is taken and heard at the bound.
- **Its refusals change nothing,** in this order: `Range` for a `pan` not finite at the make, Web Audio's IDL's
  `TypeError` for a float not finite; then the make's own, `TooManyCommands` with the backlog full, then
  `TooManyNodes`.
- **Its input takes at most two channels,** Web Audio's `channelCount` of 2 at `clamped-max`, a wider sum down-mixed
  to stereo by the speaker rules (§ The render), and **its output is stereo,** in nodes of one channel its down-mix,
  half of each, counted as a buffer's is. One input and one output.

### The stereo panner's render

Web Audio's § StereoPannerNode, in `audio::graph`'s `spatial.kama` (`stereoPanOf`) and the engine's
`renderStereoPanner`:
- **The law is the panner's equal power, written once** (`Pan`, which both renders use, and a voice's place with them,
  decision 119): a mono input at a pan of p is at x = (p + 1) / 2, a stereo one at x = p + 1 at or below 0 and at x = p
  above it, each times cos(x π/2) on the left and sin(x π/2) on the right; a stereo input keeps the channel on the side
  it is panned to and adds the other times that side's gain, the other channel times its own. At 0, a stereo input
  passes whole.
- **The pan is a-rate:** computed once for a quantum in which it does not move, and at every frame otherwise, its value
  clamped where it is used. Each sample is computed in float64 and rounded once to a float32, where both browsers work
  in float32 (decision 118).
- **A stereo panner nothing feeds sounds nothing.**

### Tested

`tests/src/stereo_panner_tests.kama`, the `stereo-panner` cases, ten of them, and the `stereo-panner` golden, each
held to a reference written in the test from the spec's formulas in float64, apart from the engine's code. Seven were
seen red against a stub that passed its input through. The make's refusal, green with the stub's own check, the silent
node, and the forged start, written once a mutation went unseen, are proved by mutation (§ Proved by mutation, The
stereo panner):
- a mono constant panned at −1, −0.5, 0, 0.5 and 1, a quantum each;
- a stereo source of 0.5 and 0.25 at −0.6 and at 0.4, by the stereo rule on each side, and whole at 0;
- a pan ramped from −1 to 1 inside a quantum, every frame panned by its own value;
- the pan's range [−1, 1] and default 0; a pan set to 3, then to −2, heard at 1 and −1, then ramped from −3 to 3 over
  two quanta, each frame heard at its value clamped;
- a make at −0.5 sends it, answers it from `value()`, and renders at it from its first frame; the default is 0, with
  one input and one output;
- in a quad context, a quad source down-mixed to stereo before it is panned, the output's two surrounds silent;
- in nodes of one channel, the stereo output carried down-mixed and counted once a quantum;
- a pan of NaN, infinity or −infinity at the make is `Range`, no row held and nothing sent;
- a stereo panner nothing feeds is silent;
- a start no call sends it, forged, is refused and counted, as a gain's: it is no source;
- the golden: a second of a mono wave swept left, right, left and back to a quarter right, a ramp every quarter
  second, and a stereo wave swept from 1.5 to −1.5, held at each bound past it. Its error's power is 1.3e-15 of the
  reference's (−148.7 dB), the float32 samples' own rounding, held within 2e-15, then to
  `tests/goldens/stereo-panner.hash`, the same on every leg under `reproducible-float`.

The rest oracle's random graphs (`tests/src/rest_tests.kama`) hold up to two stereo panners, each fed by a constant at
random, their pans scheduled at random.

### A node's state

A node whose render keeps something from one quantum to the next has state of its own (decision 128), as both browsers
and every peer engine draw it at a node's creation:
- **Drawn at its make,** from the context's `memory`, one block sized by its kind and the most channels a node in its
  context carries (`channelCapacity`, or `numberOfChannels` when more), so a change of its input's channels never
  draws again. With no room the make is `OutOfMemory`, after the make's other refusals and before its row is taken, so
  a refusal changes nothing. A node with no state draws nothing.
- **A panner's and a voice's attributes are in their block** (decision 135), the program side's, exact, first, then the
  audio side's, rounded, first in its state: 128 bytes a panner and 360 a voice, whose cone's last gain and whose filter's sixteen numbers are
  behind them (§ A voice in one node, What muffles it). On the page route the program side
  draws its own alone, and the far side its. So an attribute costs 8 bytes a side of the nodes that have it, where a
  place of the pool is 122, with a timeline and a snapshot's row no attribute uses.
- **Its address crosses in its make's command,** `Command::Made`'s third field, as an install's samples' does (decision
  44); the audio side clears it and works in it, and refuses a make of a kind with state that comes without one.
- **The program side holds it until the audio side is done:** given back at the update that reads the node `Freed`,
  never at the program's drop, since a released node may still render.
- **On the page route the far side draws its own** where the make lands (decision 73), from its own memory, and gives it
  back in the quantum whose post reports the node freed; the program side draws none. With no room there, the make is
  refused at landing and counted with the refusals, and so is every command naming that node but its release, which the
  far side answers by reporting the node freed at its next post, so the program side has its row back as it would.

### `audio::BiquadFilterNode`

- **Made like every node** (decisions 4, 34 and 35), with `BiquadFilterNode.make(context:, options:)`, a counted
  resource with a bare hand-off that moves. `BiquadFilterOptions.make()` takes Web Audio's defaults: `type` "lowpass",
  `frequency` 350, `detune` 0, `Q` 1 and `gain` 0 (`float32` each). Its state is 10 floats and 4 for each channel a
  node carries, in float64: 144 bytes in stereo.
- **Its make sends its kind, then its two chunks,** its parameters past its row's two from the pool (§ Parameters, The
  pool of a node's parameters; decision 105), then an `Assign` for each option not its default, `made biquad filter
  0:1` as text.
- **`frequency()`, `detune()`, `Q()` and `gain()` are its `AudioParam`s,** its parameters 0 to 3, a-rate, each
  automated as any parameter: `frequency` of range [0, Nyquist], `detune` ±1,200 × log2(float32's most) (±153,600),
  `Q` the float32s, `gain` up to 40 × log10(float32's most) (1,541.27). The render clamps each value it uses to its
  range. **`type()` and `setType(type:)`** are its attribute, parameter 4 (decision 106), set from the next quantum.
- **`getFrequencyResponse(frequencyHz:, magResponse:, phaseResponse:)`** writes each frequency's magnitude and phase
  in radians from the parameters' current values and the type, by the render's own coefficients, NaN for one outside
  [0, Nyquist]; three views of unequal lengths are `InvalidAccess`, writing nothing.
- **Its refusals change nothing,** in this order: `Range` for an option not finite at the make, Web Audio's IDL's
  `TypeError` for a float not finite; then the make's own, `TooManyCommands` with the backlog full, then
  `TooManyParameters` with the pool's two chunks not free, `OutOfMemory` with no room for its state, then
  `TooManyNodes`.
- **As many channels out as in,** at most the node's channels, one input and one output.

### The filter's render

Web Audio's § BiquadFilterNode, in `audio::graph`'s `biquad.kama` (`coefficientsOf`, `responseOf`, `biquadStep`) and
the engine's `renderBiquad`:
- **The coefficients are the spec's,** Robert Bristow-Johnson's cookbook's, worked in float64 from the computed
  frequency, `frequency · 2^(detune / 1200)` clamped to [0, Nyquist], its Q and its gain, each a float32's value as a
  parameter's computed value is, normalized by a0. The lowpass and the highpass take their Q in dB, the shelves a slope
  of 1 and no Q, the rest their Q linear and at least 0. At 0, at Nyquist and at a Q of 0 each type is the gain both
  browsers give it: a lowpass passes at Nyquist and silences at 0, a highpass the other way round, a bandpass silences
  at either and passes at a Q of 0, a notch, an allpass and a peaking filter pass at either, and at a Q of 0 a notch
  silences, an allpass inverts and a peaking filter is A²; a shelf is A² past its edge.
- **Computed when they change,** as Chromium computes them: once for a quantum in which no parameter moves, at every
  frame otherwise, and only when the computed frequency, Q, gain or type differs from those the last were computed from,
  which its state keeps with them.
- **Direct form I in float64,** each channel's two inputs and two outputs in its state, each output rounded once to a
  float32, where both browsers work in float32 or keep float64 state (decision 118).
- **Its tail runs until its state is silent** (decision 128, Firefox's rule): with its input silent, a filter whose
  state is not all 0 renders on as if fed zeros, over the channels it last rendered. At each quantum's end its state
  below float32's least normal is flushed to 0, so a tail ends in exact zeros, and a channel it did not render is
  cleared. A filter whose state is silent and whose input is silent sounds nothing and does no work.
- **The lifetime walk keeps a released filter while its tail rings** (§ Connections, The lifetime rule; decision 4),
  and the quantum its tail ends makes the walk due, as a released source's end does. A filter muted in a cycle sounds
  nothing and is passed over, so its tail ends there: its state is cleared, and, released, the walk is due.

### Tested

`tests/src/biquad_tests.kama`, the `biquad` cases, eighteen of them, the golden's reference among them, and the
`biquad` golden, each held to a reference written in the test from the spec's formulas in float64, apart from the
engine's code:
- each of the eight types at a frequency, a Q and a gain of its own, a stereo wave's two channels each the reference's
  within 1e-15 of its power, the worst of the sixteen 8.1e-16;
- at 0, at Nyquist and at a Q of 0, each type the gain both browsers give it from its first frame;
- a frequency ramped from 300 to 3,000 Hz inside a quantum, the coefficients following it at every frame, then held;
  and each of the four parameters ramped alone, then all four, an event of each ending inside a quantum;
- a value past its range heard as the range's end: a gain of 2,000 dB as its most, a frequency of 30 kHz detuned an
  octave down as Nyquist's, and a detune of 200,000 cents as its most;
- the Q, the gain, the frequency and the type each changed alone between quanta, heard from the next;
- the options' defaults, a make's values read back, its five assigns sent behind its make and its two chunks, its type
  set from the next quantum; one input and one output;
- an option not finite at the make is `Range`, nothing changed;
- its state, 144 bytes, drawn at its make where a gain draws none, `OutOfMemory` with no room, nothing changed, and
  given back at the update that reads it freed;
- a mono wave out mono, each of the destination's two channels its filtering, and a stereo one's two each on its own
  state; a stereo input, then a mono one, then a stereo one again, the second channel's state starting again from 0;
- a make forged without its state refused and counted, nothing held;
- its tail: a constant of 1 for 200 frames into a lowpass at 200 Hz, the reference's ring after it, sounding still at
  frame 1,023; and a highpass's tail ending in exact zeros;
- released, kept while its tail rings and freed by the walk at the quantum after its last frame that sounds, every
  frame the held filter's, and the walk as it was agreeing at every quantum;
- muted in a cycle and let go in the same update, the walk its releases make due running before the cycle is found, its
  tail ended there makes the walk due again, which frees it with the gain of its cycle;
- `getFrequencyResponse`: lengths of 6, 6 and 5 `InvalidAccess`, writing nothing; each frequency the reference's at
  the current values, NaN outside [0, Nyquist];
- the golden: a second of a stereo wave through a lowpass at a Q of 6 dB swept from 200 Hz to 8 kHz and back twice, a
  quarter second each, into a peaking filter at 2 kHz, 9 dB and a Q of 2. Its error's power is 5.8e-16 of the
  reference's (−152.3 dB), the float32 samples' own rounding, held within 1e-15, then to `tests/goldens/biquad.hash`,
  the same on every leg under `reproducible-float`.

On the page route (`tests/src/bymessage_tests.kama`): the far side draws a filter's 144 bytes where its make lands and
gives them back in the quantum that frees it; with no room there, the make, its two chunks and its connect are refused
and counted, and its release is answered there, so its row comes back; and a filter plays by message what it plays in
place, bit for bit.

The rest oracle's random graphs (`tests/src/rest_tests.kama`) hold up to two filters, each fed by a voice at random,
their four parameters scheduled and their types set at random; the lifetime walk's (`tests/src/walk_tests.kama`)
filters of three types made, connected, cut and released at random, the walk as it was agreeing at every quantum, and
every node freed once every constant has ended and every tail with it.

### `audio::DynamicsCompressorNode`

- **Made like every node** (decisions 4, 34 and 35), with `DynamicsCompressorNode.make(context:, options:)`, a counted
  resource with a bare hand-off that moves. `DynamicsCompressorOptions.make()` takes Web Audio's defaults: `threshold`
  -24, `knee` 30, `ratio` 12, `attack` 0.003 and `release` 0.25 (`float32` each), and `makeupGain`
  `MakeupGainOptions::Automatic`, or `MakeupGainOptions::Value(decibels:)`; and past Web Audio's, `key` false (below).
  Its state is 24 floats in float64, then a
  delay line of float32s for each channel a node carries, its look-ahead's frames long, `(int)(0.006 · rate)`: 2,496
  bytes in stereo at 48 kHz, 2,304 at 44.1 kHz.
- **Its make sends its kind, then its three chunks,** its parameters past its row's two from the pool (§ Parameters, The
  pool of a node's parameters; decision 105), then an `Assign` for each of its five options other than `makeupGain` not
  at its default. Its make's `makeupGain`, set or automatic, travels in its kind, and so does its `key`: `made dynamics
  compressor 0:1 at makeup 3.6605177` as text, and `, keyed` after it with one.
- **`threshold()`, `knee()`, `ratio()`, `attack()` and `release()` are its `AudioParam`s,** its parameters 0 to 4,
  k-rate, each automated as any parameter, of nominal range [-100, 0] dB, [0, 40] dB, [1, 20], [0, 1] s and [0, 1] s.
  The render reads each at its quantum's first frame and clamps it to its range, as Chromium's parameters clamp theirs.
- **`makeupGain()` is Web Audio's draft's,** parameter 5, k-rate, in dB, its default 0 and its nominal range
  [-FLT_MAX, 20 · log10(FLT_MAX)], 770.64. Set at the make, it is that value, automated as any parameter. Automatic, its
  value is the makeup gain the curve gives, 0.6 · 20 · log10(1 / curve(1)): its make's from its options, 3.66 dB at the
  defaults, then the one each quantum rendered with. It refuses every change as `InvalidState` (§ `audio::AudioParam`).
- **`reduction()` is Chromium's meter,** in dB, parameter 6, which the render sets (decision 131). It is read as a
  parameter's value is, so it is the meter at the end of the last quantum the update rendered, and 0 before its first
  sound.
- **Its refusals change nothing,** in this order: `Range` for an option not finite, a set `makeupGain` among them; then
  the make's own, `TooManyCommands` with the backlog full, `TooManyParameters` with the pool's three chunks not free,
  `OutOfMemory` with no room for its state, then `TooManyNodes`.
- **Every channel of its input, and as many out,** at most the node's channels, past Web Audio's cap of two (decision
  131); one input and one output, or two inputs with a key.
- **`DynamicsCompressorOptions.key` makes it keyed** (decision 133), fixed for its life: a sidechain, a bed lowered by a
  voice, or music by the shots.
  - **Its input 1 is its key,** connected with `connectAt(destination:, output: 0, input: 1)`, by as many nodes as
    feed it, summed as an input's are. Its detector hears its key alone, and its gain is applied to its input 0 alone,
    in the same quantum. The key is never heard, and its channels never count among the node's.
  - **With nothing into its key, or silence, it lowers nothing,** however loud its input: it plays its input 6 ms late
    at its makeup gain. Its key's sources ending, or being cut, is its key going silent, so its gain comes back at its
    release.
  - **It carries its key's quantum in its state:** 1,032 bytes more in stereo, 3,528 at 48 kHz and 3,336 at 44.1 kHz,
    8 bytes and then 512 a channel its context's nodes carry. One without a key draws what it always did.
  - **Peers key it the same way:** FMOD's compressor has `FMOD_DSP_COMPRESSOR_USESIDECHAIN`, Unreal's submix compressor
    its key source and Godot's its `sidechain` bus, each a setting on the compressor. Web Audio's node has one input, so
    a page ducks with a gain it automates, or a worklet.

### The compressor's render

WebKit's `DynamicsCompressorKernel` as Chromium's `dynamics_compressor.cc` has it (decision 130; THIRD-PARTY-NOTICES.md),
in `audio::graph`'s `compressor.kama` (`compressQuantum`, `Knee`) and the engine's `renderCompressor`:
- **Its kernel is WebKit's, line for line, in float** (decision 131):
  - its curve: the identity to its threshold, then an exponential knee, `threshold + (1 - e^(-k (x - threshold))) / k`,
    whose `k` 15 steps of bisection find so that its slope at the knee's end is `1 / ratio`, then the ratio's line in
    dB;
  - its detector: the curve's attenuation of the loudest input, released at a saturating rate over 2.5 ms of at least
    2 dB;
  - its envelope: its rate once a division of 32 frames, an attack from the largest difference the division's attack
    has seen, at least 0.5 dB, over an attack of at least 1 ms, or a release from WebKit's polynomial over its 5 dB
    zones;
  - its gain, warped by asin and sin, then the makeup gain, linear;
  - its meter, down at once and up at its 325 ms release constant;
  - its look-ahead, 6 ms.

  Its `exp`, `pow`, `log10`, `asin` and `sin` are `std::math`'s, musl's under `reproducible-float`, so it is one kernel
  on every leg. Chrome links fdlibm's for some of them and the platform's libm for the rest, so Chrome itself may differ
  in the last bits from one OS to another.
- **The loudest channel detects for all** (decision 131): each frame's largest magnitude across its channels sets one
  gain, applied to every channel. With a key it is the largest across the key's channels, however many each has.
- **Its parameters are read once a quantum,** at its first frame, each clamped to its range, and its curve is computed
  again only when the threshold, the knee or the ratio differs from those it was computed from, which its state keeps
  with it.
- **Its tail runs until its state rests** (decision 131). With its input silent, it renders zeros over the channels it
  last rendered, until a quantum leaves its detector, its gain, its meter and its largest attack difference as it found
  them, bit for bit, with its delay lines empty. Then the render passes it, its state as rendering on would leave it,
  until it is fed or one of its five values differs from those it rested at. Its output sounds while its delay lines
  hold its input's last sound. One never fed is passed and keeps its make's state, so its first sound starts from
  WebKit's own start, wherever that sound falls.
- **A keyed one runs while its key sounds,** its input silent or not, so its gain is where its key has it when its input
  starts, and rests once neither sounds. Its output sounds by its input alone, so what it feeds rests while only its key
  sounds.
- **A keyed one starts settled** (decision 133), its detector and its gain at 1, as WebKit's kernel leaves them after
  silence without end. WebKit's own start has its detector at 0, an unkeyed one's, which lowers a node's first quarter
  second by up to 14 dB; with a silent key that would lower an input nothing keys.
- **A channel its input no longer carries** has its delay line cleared, as a filter's state is (decision 128).
- **The lifetime walk keeps a released compressor while its delay lines sound,** and the quantum they empty makes the
  walk due. A node feeding its key keeps it as one feeding its input does. A compressor muted in a cycle sounds nothing,
  and once it has been fed it is put back as its make left it, so it starts afresh should the cycle open.

### Tested

`tests/src/compressor_tests.kama`, the `compressor` cases, twenty-three of them, the golden's among them, and the
`compressor` golden. Each render is held to the C reference, `tests/csrc/compressor_ref.c`, bit for bit, every sample
and every reading of `reduction` and of `makeupGain`. The reference is WebKit's kernel as Chromium's C++ has it,
compiled into the tests program apart from the engine's code, and it renders every quantum, its silent ones too. It is
itself held to Chrome 157's own samples (RESEARCH.md § 24.7). The cases:
- its parameters' defaults, ranges and values at the make, its automatic `makeupGain` the reference's, 3.66 dB, and
  `reduction` 0; one input and one output;
- its options read back, its automatic `makeupGain` computed from them, a set one that value and taking a call, as a
  copy's does;
- an option not finite at the make is `Range`, each of the six, nothing changed;
- an automatic `makeupGain` refuses each of the thirteen calls as `InvalidState`, and so does a copy, its value and its
  smoothing time unchanged;
- the anchor: a second of Chrome's page's noise at its defaults into a stereo context, its first 4,800 frames Chrome
  157's own, bit for bit;
- the defaults and seven corners, each a stereo input of bursts at 0.9, 0.05 and 1 and one at 0.0002, below the
  kernel's -80 dB floor at times: a hard knee at -50 dB and a ratio of 20; an attack of 0 and a release of 1; an attack
  of 1 and a release of 0; a ratio of 1; the widest knee at -60 dB; a threshold of -100 dB; and a makeup gain of 6 dB
  set;
- every channel: a mono input in a mono context and in a stereo one, both its channels carrying it, and six channels in
  a context of six;
- a stereo input, then a mono one, then a stereo one again, the second channel's delay line starting again from 0;
- k-rate: a threshold set at frame 200 heard from the third quantum; and the knee, the ratio, the attack, the release
  and a set makeup gain each changed between quanta, heard from the next;
- a value past its range heard as the range's end, in three runs of the five k-rate parameters;
- at 44.1 kHz, its look-ahead 264 frames, its meter's constant and its envelope that rate's; and at 8 kHz and 3 kHz,
  its look-ahead of 48 and of 18 frames shorter than a quantum;
- its rest: half a second of noise, ten seconds of silence and half a second again, its kernel resting within 9 s of the
  silence's start and running in no quantum of it after, and the second burst the reference's after ten silent seconds;
- its delay lines heard out where its state rests already: seven seconds of noise at 0.01, below its threshold, which
  settle its whole state while it is fed, then silence, its kernel running through the third silent quantum, the first
  its lines are empty at, and resting from the fourth;
- one never fed: its kernel running in no quantum before its first sound, at frame 48,200, and its sound a reference's
  made then;
- a release changed while it rests wakes it;
- its state, 2,496 bytes, drawn at its make, 2,304 at 44.1 kHz, `OutOfMemory` with no room, nothing changed, and given
  back at the update that reads it freed;
- released, kept while its delay lines sound and freed after, the walk as it was agreeing at every quantum;
- muted in a cycle and opened again, once while its delay lines ring and once after they are empty, its state still
  settling: its quanta before the mute the reference's, the muted quanta silent, its second burst a fresh reference's;
- the golden: three seconds of stereo bursts at 0.9, 0.2, 1 and 0.5 through a compressor at -40 dB, a knee of 6, a
  ratio of 8, an attack of 2 ms and a release of 150 ms, set to 0.4 s a second in, held to the reference bit for bit,
  then to `tests/goldens/compressor.hash`, the same on every leg under `reproducible-float`.

`tests/src/key_tests.kama`, the `key` cases, twenty-one of them, the golden's among them, and the `compressor-key`
golden. Each render is held to the same C reference, bit for bit, whose kernel then hears a key's samples in place of
its input's and starts settled. The cases:
- a compressor made with a key has two inputs, one made without it one, and a copy as what it copies;
- a connection names its input: one into a key is sent beside the one into an input, from the same node, each made twice
  one, `connectAt` at output 0 and input 0 is `connect`, and each is cut by its own `disconnectAt`;
- what `connectAt` and `disconnectAt` refuse, in order, each changing nothing;
- every node's `connectAt` and `disconnectAt` name its output and the input they reach;
- `disconnectFrom` and `disconnect` cut both of a node's inputs with one command, and both connections are free;
- the audio side refuses and counts a forged connection to an input its node does not have;
- the detector hears its key alone, whatever its input plays;
- a key's channels are its own: stereo into the key of one fed mono, and mono, quad and 5.1 into the key of one fed 5.1,
  the loudest setting one gain for every channel of the input;
- with nothing into its key it lowers nothing, however loud its input;
- one source into both of its inputs is the compressor with no key, the reference hearing its input, started settled;
- its key sounds before its input, between its sounds and after them, its kernel running from its key's first sound on;
- it rests once neither sounds, and its key alone wakes it; and its key's end is heard after one so steady that its
  state had settled, its input silent all along;
- its key cut while it sounds is silence from the next quantum, and of one source into both of its inputs, the key's
  connection cut alone, its input is heard on;
- its parameters are k-rate with a key as without;
- sounding by its key alone it is silent, so what it feeds rests;
- what feeds its key is summed as what feeds an input is, mono up to stereo: three sources straight into it render what
  they render through a gain of 1 first;
- its key's block is drawn with its state, `OutOfMemory` with a byte too few, nothing changed;
- muted in a cycle through its key, it is put back as made, and starts afresh once the cycle opens;
- released, it is kept while its key alone is fed by what can sound, and freed after, the walk as it was agreeing;
- the golden: three seconds of a stereo bed at 0.5 through a keyed compressor at a duck's settings, -40 dB, a knee of 6,
  a ratio of 10, an attack of 10 ms, a release of 300 ms and no makeup gain, ducked by two phrases of a mono voice at
  0.8 and 0.3, held to the reference bit for bit, then to `tests/goldens/compressor-key.hash`, the same on every leg.

On the page route (`tests/src/bymessage_tests.kama`): the far side draws a compressor's state where its make lands,
sized at the context's rate, 2,304 bytes at 44.1 kHz, and gives it back in the quantum that frees it; and a compressor
plays by message what it plays in place at 44.1 kHz, bit for bit, its first 264 frames its look-ahead's silence; and so
does one with a key, its key lowering it.

The rest oracle's random graphs (`tests/src/rest_tests.kama`) hold up to two compressors, each fed by a constant or a
voice at random, half of them with a key fed by one of each at random, their six parameters scheduled at random, the
automatic `makeupGain`'s calls refused.

### `audio::MeterNode`

**A level meter: a node that passes its input through unchanged and meters every channel of it, its ballistics run on
the audio side** (decision 132), as Wwise's Meter effect measures its input "without modifying it" and Web Audio's
`AnalyserNode` passes its input through, so it goes anywhere in a graph: in a bus's effects, after a bus's level
(§ Buses), or between any two nodes. Only what is metered pays (RESEARCH.md § 24.9).
- **Made like every node** (decisions 4, 34 and 35), with `MeterNode.make(context:, options:)`, a counted resource with
  a bare hand-off that moves. `MeterOptions.make()` holds its four times in seconds, `float64` each: `attack` 0, `hold`
  0, `release` 0.85 and `rmsTime` 0.3.
- **Its parameters past its row's two come from the pool** (decision 105): its four times, then its readings, three and
  two for each channel a node in its context carries, `7 + 2 · channelCapacity` in all, so 11 in stereo, five chunks.
  Its make sends its kind, its chunks, then an `Assign` of its release and of its RMS time, and of its attack and its
  hold when they are not 0: no float32 holds 0.85 or 0.3, so the program side keeps each as set only from an `Assign`
  (decision 106).
- **Its state is drawn at its make** (decision 128): 9 floats in float64, then each channel's peak, the frames its hold
  has left and its mean square, for each channel a node carries: 120 bytes in stereo. On the page route the far side
  draws its own where its make lands.
- **It passes its input through:** its output is its input, every channel of it, at most the node's channels; one input
  and one output. It meters whether or not its output reaches the destination.
- **Its ballistics run a quantum at a time** (decision 132; `audio::graph`'s `meter.kama`, `meterQuantum`), on each
  channel's loudest sample and its mean square over the quantum's 128 frames:
  - **the peak** rises to the quantum's loudest sample at once, or, with an `attack` above 0, by 10 dB each `attack`
    seconds from where it was, at least from the floor, never past that sample; a rise, or a quantum at the peak, holds
    it for `hold` seconds, counted in frames; then it falls 10 dB each `release` seconds, never below the quantum's
    loudest sample. The release starts at IEC 60268-18's, 20 dB in 1.7 s. A release of 0 reads the quantum's loudest
    sample itself;
  - **the RMS** is the square root of an exponential average of each quantum's mean square, its coefficient
    1 − 0.0199^(128 / (rmsTime · rate)), so a steady level reads 99 % of itself `rmsTime` seconds after it begins, the
    VU meter's 0.3 s by default (ANSI C16.5, IEC 60268-17). An `rmsTime` of 0 reads the quantum's own RMS;
  - **the floor:** a peak under 2^-24 (−144.5 dB), and a mean square under its square, is 0;
  - **the work is float64,** its coefficients computed again only when a time differs from those they were computed
    from, which its state keeps with them, and each reading rounded to a float32 once.
- **Its readings are linear,** 0 for silence, each read from the snapshot the last `update()` took (decision 9), so a
  frame's readings are of one quantum, the last it rendered: `channels()`, the channels it metered last, 0 before its
  first sound; `peak(channel:)` and `rms(channel:)`, 0 for a channel it does not meter, below 0 or past its count; and
  `loudestPeak()` and `loudestRms()`, the loudest across its channels. They cross as values the render sets, as the
  compressor's `reduction` does (decision 131), each staged only where it changed (decision 120).
- **Its four times are attributes** (decision 106): `attack()`, `hold()`, `release()` and `rmsTime()` read each as the
  program last set it, and `setAttack(attack:)`, `setHold(hold:)`, `setRelease(release:)` and
  `setRmsTime(rmsTime:)` set it, heard from the next quantum, rendered rounded to a float32.
- **A silent input is metered as silence** over the channels it metered last, so its readings fall at its release and
  its average, until every channel rests, its peak and its mean square 0; then the render passes it until it is fed
  again. **A channel its input no longer carries** is cleared, and its readings with it. It has no tail that sounds, so
  the lifetime walk frees a released meter as any released node with no sound, and a meter muted in a cycle reads 0.
- **Its refusals change nothing,** in this order: `Range` for a time below 0 or not finite, at its make and at a set;
  then the make's own, `TooManyCommands` with the backlog full, `TooManyParameters` with its chunks not free,
  `OutOfMemory` with no room for its state, then `TooManyNodes`; and a set's `TooManyCommands`.

### Tested

`tests/src/meter_tests.kama`, the `meter` cases, twenty-one of them, the golden's scene among them, and the `meter` golden.
Each run is held to a reference written in the tests from decision 132's formulas in float64, apart from the engine's
code, at every quantum, bit for bit: `channels()`, each channel's peak and RMS, one below 0 and one past the context's
channels among them, and the loudest of each; the quanta its ballistics ran in, exactly those the reference was fed in
or not yet at rest; and the destination's samples, bit for bit those of the same input with no meter. The cases:
- at its defaults, stereo noise at 0.5 for a quarter second then silence, resting once its peak is under the floor;
- its four times set at its make, at 48 kHz and at 44.1 kHz, and a release of 0 with an RMS time of 0.3 s, its RMS
  metered on after its peak has rested; a release and an RMS time of 0, each quantum's loudest sample and its own RMS,
  a burst 97 dB quieter following a loud one at the next quantum;
- six channels, then two, then one, then three, in a context of six: each channel's own readings and the loudest
  across them, a channel it no longer carries cleared at once and reading 0;
- each of its times set while it meters, heard from the quantum its set lands in;
- the standards' own figures at its defaults: a peak fallen 20 dB 1.7 s after its sound stops, IEC 60268-18's, and a
  steady level's RMS at 99 % of it 0.3 s after it begins, the VU meter's; a hold keeping the peak for its time, from
  the last quantum a level held at the peak reached it; an attack rising 10 dB each attack's seconds from the floor,
  never past the level;
- its times read back as set, its defaults 0, 0, 0.85 and 0.3, one input and one output; a time below 0, NaN, infinity
  or minus infinity `Range`, each of the four, at the make and at a set, nothing changed;
- its state, 120 bytes in stereo, drawn at its make, `OutOfMemory` with no room, given back once the way back reports
  it freed; its five chunks of the pool, `TooManyParameters` with four free; its make's eight commands at its defaults
  fitting the backlog exactly, and nine and ten with an attack and a hold, `TooManyCommands` with one fewer;
- one connected to nothing metering all the same; one muted in a cycle reading 0, and once the cycle opens metering
  afresh, its state cleared; a steady reading, unchanged, setting nothing, so no parameter's quantum ends while its
  ballistics run (decision 120); a reading its first quantum sets read where its parameter's last snapshot held the
  same value, a stereo meter in a context whose memory reads 2.0 everywhere until written (`setByRender` compares with
  the value held, not a snapshot a make left behind); a start forged to it refused and counted, as it is no source;
- the golden: 750 quanta of three bursts, mono at 0.9, stereo at 0.4 and mono at 0.7, at a hold of 30 ms, its release
  set to 0.3 s halfway, held to the reference, then its readings to `tests/goldens/meter.hash`, the same on every leg
  under `reproducible-float`.

`tests/src/bus_meter_tests.kama`, the `bus meter` cases, five of them: a bus's meter and the master's, made with
`MixerOptions.master` at 0.5, each reading at every update what a meter wired by hand after a gain at 0.5 reads, fed
the bus's input as the mixer renders it, bit for bit, their mixes passed to the bit; a metered bus three rows and three
connections, its drop giving them back; its path cut by its meter's disconnect; and its refusals: a meter's time out of
range `Range` before anything is drawn, each of the four, every bus's place still free; the master's gain, smoothing
time and meter's times out of range the mixer's `NotSupported`, the context handed back; and no room for the meter's
row `TooManyNodes`, the nodes made for the bus dropped.

On the page route (`tests/src/bymessage_tests.kama`): the far side draws a meter's 120 bytes where its make lands and
gives them back in the quantum that frees it; and a meter reads by message what it reads in place at 44.1 kHz, bit for
bit at every update. The rest oracle's random graphs (`tests/src/rest_tests.kama`) hold up to two meters, each fed by
a constant or a voice at random, their times set at random, 0 among them.

### `audio::EffectChain`

**A chain of nodes between two connected nodes, each heard in order on the way from the first to the second**
(decision 129). Web Audio has none, a program wiring its nodes itself there: it is what a bus's effects (§ Buses) and a
DAW track's inserts need on top of that wiring, as FMOD's Core API carries `ChannelControl::addDSP` under its Studio's
buses.
- **`EffectChain.make(from:, to:)`** connects `from` to `to`, its path with no effects, and returns
  `Result<EffectChain, AudioError>`. A connection held already is taken as it is. Both are nodes of one context, the
  destination among them, and every effect it takes is a node of that context too.
- **Its effects are changed by node:** `add(node:)` appends one before `to`; `insert(node:, at:)` puts one at `at`,
  from 0, before the effect there, an index at its count or past it appending; `remove(node:)` takes the node itself
  out, so a removal never shifts what another index means; `count()` counts them. A change rewires only the effect's two
  neighbours, three commands at most, so nothing that feeds `from` is touched, and each effect keeps its state through
  its neighbours' changes: an add cuts the connection between its neighbours and connects it between them, and a
  removal cuts its two and connects its neighbours.
- **Its taps feed a node from a place along it without putting the node in its path** (decision 133), what a bus's
  send is (§ Sends): the place's output reaches the tap and goes on along the path as well.
  - `addTap(node:)` feeds one from the chain's end, its last effect or `from` with none, whatever effects are added,
    inserted or removed after: an add at the end moves each tap at the end from the effect before it to the new one.
  - `insertTap(node:, after:)` feeds one from `after`, `from` or one of the chain's effects, through every add and
    insert around it; once that effect is removed, the place before it, an effect or `from`, feeds it from then on.
  - `removeTap(node:)` cuts its connection from what fed it, with the command it held back for that, gives its place
    back and drops the chain's handle to it; `tapCount()` counts them.
  - A move is two commands a tap, its old connection cut and its new one made, counted in the change's room before
    anything is sent, with the connections it holds at once, so a change refused for room moves nothing. A tap's
    output is the program's, and a connection held already from its place is taken as it is.
- **It holds its nodes,** its ends, its effects and its taps, each a counted handle as a copy is, so a node the program
  drops stays in it until its removal or the chain's drop, and a node is in one chain at most, as an effect or a tap.
  The program keeps its own handle to set an effect's parameters. An effect's other connections are the program's: a
  chain makes and cuts only those along its path and into its taps, and a program that cuts one of them itself cuts the
  chain's.
- **Its drop cuts its path and its taps,** every connection along it and into a tap, its taps first, at once. A drop
  cannot be refused, so the chain holds back from the context's declared commands one for each connection it made,
  N + 1 for N effects and one a tap, one from its make, and no other call can take that room: `TooManyCommands` answers
  past it. Its cut is sent behind every command before it, so a connection made again since is never cut. A tail still
  ringing is cut there, as a removal cuts one.
- **Each effect's and each tap's place is drawn from the context's memory** (decision 36), one block, at its add and
  given back at its removal: the chain counts nothing of its own, each a node the context's declared rows count
  (decision 6).
- **Its refusals change nothing,** in this order. Of an effect: the destination, a node of another context or one of its
  own ends, `InvalidAccess`; a source, which has no input, or an index below 0, `IndexSize`; a node a chain holds
  already, `InvalidState`; then `TooManyCommands` with too little room in the backlog for its commands and the one more
  it holds back, `TooManyConnections` with too few connections free for the one more it holds at once, and `OutOfMemory`
  with no room in the context's memory for its place. Of a removal: a node of another context or one it does not hold,
  `InvalidAccess`; an effect a bus's key feeds, `InvalidState` (§ Keys); then `TooManyCommands` with too little room for
  its three commands, less the one it lets go. Of a tap: the destination, a node of another context or one of its own
  ends, or an `after` that is not its `from` or one of its effects, `InvalidAccess`; a source, `IndexSize`; a node a
  chain holds already, as an effect or a tap, `InvalidState`; then `TooManyCommands` with too little room for its
  connect and the one it holds back, `TooManyConnections` with every connection held, and `OutOfMemory` with no room for
  its place. Of a tap's removal: a node it does not tap, `InvalidAccess`. Of its make: ends of two contexts,
  `InvalidAccess`; a `to` with no input, `IndexSize`; then `TooManyCommands` with too little room for its connect and
  the one it holds back, and `TooManyConnections` with every connection held, its ends not connected.

### Tested

`tests/src/bus_effects_tests.kama`, the `effects` cases, fifteen of them, each render held to the bit to the lower
tier wired by hand from the same nodes, or to the same mix with the program's handles kept:
- every bus, the master too, is its input into its level, two rows and two connections, one command held back for its
  cut, and its drop cuts its input from its level at once, its level's connection held until its row is freed;
- a bus at 0.5 of two channels given a gain, a stereo panner, a highpass, a lowpass and a peaking filter by an add, an
  insert at 1, at 0 and past its end holds them in that order, five connections and five commands held back more, and
  its wave is heard through them and a gain at 0.5 wired by hand, both channels and the filters' tails;
- three removals, the middle, the first and the last, leave the two between, heard through them alone, and a node
  removed is taken by the master;
- a child bus's mix passes its parent's effects, and the master's carry every bus;
- a lowpass ringing, gains at 1 inserted, added and removed on each side of it as it plays and rings, is heard as the
  same lowpass left alone;
- a lowpass whose handle the program dropped is heard as one it kept, its row held;
- a voice on a bus at 0.5 holding a gain at 0.7, its bus and sound dropped and the voice stopped at frame 128, is
  heard as with both kept, its fade whole, its gain `InvalidState` to the master at the first update after the stop
  and taken before the render's end;
- a voice there sent virtual by two louder plays on the master, its bus and sound dropped and the virtual voice
  stopped while its node fades, is heard as with both kept;
- a bus's drop cuts its chain's three connections at once, the room as it was until a flush gives the three back, each
  effect taken by another bus at once, and with the backlog full alike;
- an add of the destination, a gain of another context of the same id, that context's destination and a constant there
  is `InvalidAccess`; a constant here and an insert at -1, `IndexSize`; the bus's own gain again and to another bus,
  `InvalidState`; a removal of a gain it does not hold and of the other context's of the same id, `InvalidAccess`; each
  changing no row, connection, room or count;
- `TooManyCommands` with room for three, an add taken with four, into an empty chain and onto one effect alike, and a
  removal refused with room for one and taken with two, each leaving none;
- `TooManyConnections` for an add with every connection held, taken once one is freed, and a removal with every
  connection held taken;
- an effect's place one block of the context's memory, drawn at its add and given back at its removal, `OutOfMemory`
  with a budget of what is drawn, nothing changed, and taken once it is lifted;
- a chain from a constant to the destination holding a lowpass heard as the same nodes wired by hand, its make taking a
  connection and two commands of room, its own ends refused as effects, `InvalidAccess`, and its drop cutting both
  connections;
- its make's refusals, `InvalidAccess`, `IndexSize`, `TooManyCommands` with room for one and `TooManyConnections`, and
  ends connected already taken as they are with room for one, its drop cutting their connection.

`tests/src/sends_tests.kama`'s nine `sends` cases of the taps (decision 133), seven seen red against a stub whose tap
calls answered `NotSupported` and two written for mutations those seven did not catch (§ Proved by mutation), each
render held to the bit to the same nodes wired by hand: a chain from the wave's source to a gain at 0.25, its tap a gain
at 0.5, both into the destination, of four filters, a lowpass, a highpass, a peaking filter and a lowshelf:
- a tap at the end is fed by the last effect, or `from` with none: tapped after the lowpass, the highpass added, by the
  highpass; of the two, the highpass removed, by the lowpass; the lowpass alone removed and the peaking filter added, by
  the peaking filter; the peaking filter inserted between the two, still by the highpass; and of three, the middle
  removed, still by the last;
- a tap after an effect stays on it, and moves to the place before it once it is removed: after the lowpass, the
  highpass added and the lowshelf inserted at 0, by the lowpass; after the highpass, removed and the peaking filter
  added, by the lowpass; after the lowpass alone, removed and the highpass added, by the source; after the highpass,
  it and then the lowpass removed and the peaking filter added, by the source; and after `from`, the highpass inserted
  at 0, by the source;
- a tap's room in the backlog, in a chain from a gain to a gain: its add, a connect and one held back, refused with room
  for one and taken with two; an effect appended before a tap at the end, its three, the tap's cut and connect and one
  held back, refused with room for five and taken with six; that effect's removal, five less the one it lets go,
  refused with room for three and taken with four; a tap's removal taken with no room, its connection free at once and
  its command back once flushed; and a tap after `from` refused with room for one and taken with two;
- a tap's connections in a context of four: its add `TooManyConnections` with every one held and taken once one is
  free; an effect's add before it, one more, the same; and the effect's removal, one fewer, taken with every one held;
- two taps at the end move together: an effect appended, its three, each tap's cut and connect and one held back,
  refused with room for seven and taken with eight; then the older tap's removal cuts its one connection, a removal
  again `InvalidAccess`, and the newer's cuts its own;
- a tap's connection the program made or cut itself, counted as it stands: a tap `from` feeds already taken with room
  for the one command it holds back, no connection more; and in a context of eight, two taps cut by hand from `from`,
  an effect appended holding three more, refused with two free and taken with three, then cut by hand from that effect,
  its removal holding one more, refused with none free and taken with one;
- a tap's place, one block of the context's memory, drawn at its add and given back at its removal, `OutOfMemory` with
  no room, no block drawn, and taken once the budget is lifted;
- a tap of the destination, of either end and of another context's gain, `InvalidAccess`; of a constant, `IndexSize`;
  of an effect, of a tap again and of one another chain taps, `InvalidState`, as that tap is as an effect of either; a
  tap after a gain the chain does not hold, after its `to` and after another context's gain, `InvalidAccess`; a
  removal of a gain it does not tap, an effect or another context's, `InvalidAccess`, as a tap's removal as an effect
  is; and once taken out, its removal again `InvalidAccess`, another chain taking it;
- a chain of one effect tapped at its end and after `from`, dropped, four connections fewer at once and the room as it
  was until a flush gives the four back, each tap and the effect free for another chain; and with the backlog full, a
  chain of one tap dropped all the same, two fewer, its tap free once flushed.

## A voice in one node

**`audio::VoiceNode`, a node past Web Audio's: a buffer's playback, levelled and panned in one pass** (AUD-30's second
part, step 2's second part; decisions 3, 118 and 119; RESEARCH.md § 24.3). It is what Web Audio builds of a buffer
source into a gain into a panner, as every game engine read runs a voice: one unit that reads, levels and pans. The
three nodes stay, for a program that builds its own graph.

### `audio::VoiceNode`

- **Made like every node** (decisions 4, 34, 35 and 105), with `VoiceNode.make(context:, options:)`, a counted resource
  with a bare hand-off that moves. `VoiceOptions.make()` holds:
  - a buffer source's options, `source` (`AudioBufferSourceOptions`, without its buffer);
  - its level, `gain`, 1;
  - its `spatialBlend`, 0;
  - a panner's options, `panner` (`PannerOptions`);
  - its `nearSpread`, its `heightSpread` and its `sideSpread`, each 0, off (How near and height narrow it, below);
  - its `airAbsorption`, 0, off, and its `occlusionGain` 1, `occlusionFrequency` 20,000 and `occlusionTime` 0.1, open (What
    muffles it, below);
  - whether it is fixed to the head, `headRelative`, false, and which listeners hear it, `listenerMask`, a bit each, 255 for
    every one (Who hears it, below).

  Each of Web Audio's is at its default, so a voice of the defaults is heard as a buffer source into a gain of 1.
- **Its make sends its kind, with its playback's rate and detune, then its four chunks, then each value that is not
  its default:** as text, `made voice 0:1 at rate 1 detune 0`, four `chain …`, then its level's, its blend's, its
  panner's, its three spreads' and what muffles it's values as `assign`s, in that order. It has ten parameters, its own two, then eight in
  four chunks; then its attributes, in its own block (decision 135).
  - Parameters 0 and 1 are `playbackRate` and `detune`, in its own row, as a buffer source's are.
  - 2 is `gain`, and 3 is `spatialBlend`.
  - 4 to 9 are a panner's six, and 10 to 17 its eight attributes, each at the panner's index plus 4 (`VOICE_PLACE`), so
    the panner's law reads them as its own.
  - 18 is `nearSpread`, and 19 is `heightSpread`, right after them.
  - 20 is `airAbsorption`, and 21 to 23 are `occlusionGain`, `occlusionFrequency` and `occlusionTime`.
  - 24 is `sideSpread`, 25 `headRelative` and 26 `listenerMask`.
- **Its playback is a buffer source's, whole** (§ The buffer player). Each of these answers as the buffer source's
  does, through the hold both share:
  - `setBuffer(buffer:)` and `buffer()`;
  - `start(when:, offset:, duration:)`, `stop(when:)` and `stopWithFade(when:, fade:)`;
  - `pause(when:, fade:)` and `resume(when:, fade:)`;
  - `ended()`, `startFrame()` and `playbackPosition()`;
  - `loop()`, `loopStart()`, `loopEnd()` and their setters;
  - `playbackRate()` and `detune()`, k-rate.

  It starts again once its end is read (decision 115), and each start gives it the place in the render's order of a
  node just made and connected, as a buffer source's does (§ The render's order), so a pool of voice nodes renders,
  to the bit, as a graph that makes one for each play. Its snapshot row is a buffer source's: its rate's and detune's
  values, its playhead, and the start the playhead belongs to.
- **Its level is `gain()`,** a gain node's `gain`: a-rate, 1 by default, unbounded.
- **Its place is a panner's.** It has the panner's six a-rate parameters, `positionX()` to `orientationZ()`, unbounded.
  It has the panner's eight attributes, `panningModel()` to `coneOuterGain()`, with their setters and the panner's
  refusals. The checks, the make's values and the attributes are in `audio::graph`'s placing, which the panner shares,
  so each is written once.
- **`nearSpread()`, `heightSpread()` and `sideSpread()` say how it narrows toward the middle** near the listener, above or
  below it, and wherever it is (decisions 134 and 136; How near and height narrow it, below), with
  `setNearSpread(nearSpread:)`, `setHeightSpread(heightSpread:)` and `setSideSpread(sideSpread:)`. They are attributes, as the panner's eight are: set by a command and never automated,
  each getter answering the exact value set. `nearSpread` is finite and at least 0, `heightSpread` and
  `sideSpread` from 0 to 1, and any other is `Range`, changing nothing.
- **Past its `maxDistance()` it is no quieter,** by any distance model, where a panner is by "linear" alone (decision
  134; Held at its `maxDistance`, below).
- **Its cone never steps** (decision 135): its gain goes to where its place, its orientation and its attributes put it no
  faster than from 1 to 0 in 10 ms (Which way it faces, below).
- **`airAbsorption()`, `occlusionGain()`, `occlusionFrequency()` and `occlusionTime()` say what muffles it** (decision 135; What
  muffles it, below), attributes too, with `setAirAbsorption(airAbsorption:)`, `setOcclusionGain(occlusionGain:)`,
  `setOcclusionFrequency(occlusionFrequency:)` and `setOcclusionTime(occlusionTime:)`. An `airAbsorption` below 0 or not
  finite, an `occlusionGain` outside 0 to 1, an `occlusionFrequency` not above 0 or not finite, and an `occlusionTime` below 0,
  not finite or past what the graph counts in frames are each `Range`, changing nothing.
- **`spatialBlend()` blends it from unpanned to placed** (decision 118), as Unity's `spatialBlend` and FMOD's 3D level
  do. It is a-rate, 0 by default, with a `minValue()` of 0 and a `maxValue()` of 1. A value outside them is taken, as
  Web Audio takes any value, and the render clamps the value it uses.
- **A make's refusals change nothing.** In order:
  1. `Range` for a loop point, a `playbackRate`, a `detune`, a `gain` or a `spatialBlend` that is not finite, Web
     Audio's IDL `TypeError`, checked as a buffer source's, and for a spread or what muffles it out of its range;
  2. the panner's `Range` and `NotSupported`;
  3. `TooManyCommands` with no room in the backlog for its make, its four chunks and the values it sets;
  4. `TooManyParameters` with the pool short of four chunks;
  5. `OutOfMemory` with no room in the context's memory for its attributes;
  6. `TooManyNodes`.

  The first two come before anything is taken. Each later call answers as the buffer source's or the panner's does.
- **A voice has no input and one output.**

### The voice's render

The engine's render plays a voice's buffer and a buffer source's at one place, then fades each. Then `levelAndPlace`
and `pan` render a voice's level and its place, `pan` shared with the panner's render.
- **Its playback is a buffer source's render** (§ The buffer player), into its own block, with its pause's level and
  its stop's fade. The block holds the buffer's channels, up to the capacity, down-mixed when there are more.
- **Then its level:** each channel is multiplied by its `gain`'s value at each frame, as in a gain node's render
  (`applyGain`).
- **Then what muffles it,** where it is placed and anything does (What muffles it, below): its filter and its occlusion's level,
  and only then its pause's level and its stop's fade, so both end at 0 whatever the filter still holds.
- **Then its place, by its `spatialBlend`,** clamped to [0, 1]:
  - **held at 0 through the quantum,** its block is left as it is, and it is heard as a buffer source into a gain. Its
    channels are its buffer's, the destination's up-mix places it, and its place and distance are unheard and unread;
  - **held at 1,** it is placed as a panner places its input (§ The panner's render), its azimuth narrowed by its two
    spreads where they are set (below). A wider block is first
    down-mixed to stereo, by the same float32 steps that mix a panner's input. Its output is stereo, or in nodes of one
    channel its down-mix;
  - **otherwise, it is heard as the speakers hear it.** At each frame, each of the destination's channels is the
    unpanned frame mixed to them by the speaker rules, times 1 − blend, plus the placed frame mixed to them, times
    blend. This is worked in float64 and rounded once, and the block then carries the destination's channels.
- **Why the blend is worked in the destination's layout:** the peers' blend is linear in gain, channel by channel
  (decision 118), and FMOD's and Unity's pan matrices blend in the output speakers' layout. The voice's own layout
  would be wrong under Web Audio's speaker rules wherever a buffer is wider than the destination: a quad's fronts are
  halved when it is mixed into stereo, where stereo's are kept.
- **Held sample for sample:** at a blend of 0 a voice renders what a buffer source into a gain renders, and at 1, with
  both spreads 0 and nothing muffling it, what that gain into a panner renders. Each takes the same float32 steps in the same order, so the two are the same to the
  bit. Its end, its playhead and its context's counts are the same too, the quanta down-mixed among them.
- **What it saves:** two nodes' blocks and the hops between them, the gain's copy of its input, the panner's mix of
  its own, and two node rows. Counted under cachegrind, the release build on the pin, aarch64 Linux, for 64 voices each
  looping a mono second into one bus, its parameters set at its make and none scheduled:
  - **placed,** 1,836,181 instructions a quantum, against 2,070,933 for a buffer source into a gain into a panner:
    11 % fewer;
  - **unplaced,** 1,259,991, against 1,365,975 for a buffer source into a gain: 8 % fewer, the gain's mix saved, the
    12 parameters it has past the chain's on no list at rest;
  - **between,** 2,915,093: two fifths more than the chain placed, each frame mixed both ways.

  Until the work followed what changed (decision 120) they were 2,016,713 against 2,297,801, 1,440,523 against
  1,532,427, and 3,095,625.

### Which way it faces

**A voice with a cone is heard by which way it faces** (AUD-30's step 7d, decision 135), by the panner's own rule (§ The
panner's render), and its gain never steps:
- **Its cone's gain goes at most from 1 to 0 in 10 ms,** each frame 1 / (0.01 × the sample rate) nearer where the rule puts it.
  A panner's steps: a sprite that turns about in one frame, a facing taken away, a cone set or the listener put behind the
  source each multiply a panner's samples by another number from one frame to the next, a click.
- **Slower than that it is the panner's to the bit,** so an orientation automated as a panner's is heard the same.
- **A playback begins at its own cone's gain,** from its first frame, whatever its node's last one left.
- **It is in the placed half of a blend,** as its distance's gain is.
- **What it costs:** three attributes and the gain it was last heard at, 56 bytes in its node's block; and while it turns or its
  gain is on its way, the angle at each frame.

### What muffles it

**A placed voice is heard through one low-pass and a level** (AUD-30's step 7e, decision 135; RESEARCH.md § 24.12): what the air
takes of its highs over its distance, and what the program says stands between it and the listener. With neither, a voice costs a
comparison a quantum and is, to the bit, what it is without them.
- **The air's:** by an `airAbsorption` of 1 its cutoff is the frequency at which air at 20 °C, 50 % relative humidity and one
  atmosphere has taken 3.01 dB over the distance, by ISO 9613-1: 14.3 kHz at 10 m, 7.8 at 30, 4.0 at 100, 2.0 at 300 and 0.57 at
  1,000. The distance is the panner's, times `airAbsorption`: 2 is an air twice as thick, and 0.01 a program in centimetres.
  It follows the distance once a quantum. Nearer than 5.7 m the cutoff is past 20 kHz, and there is no filter.
- **The filter is a low-pass of one pole, twice over,** 3 dB down at its cutoff and 12 dB an octave past it, by the bilinear
  transform, as Web Audio's filters are. Air takes about as the square of the frequency, and so does this one below its cutoff,
  where a Butterworth takes less and then falls the faster. At 48 kHz, the air's loss and the filter's, in dB:

  | distance | cutoff | at 4 kHz | at 8 kHz | at 12 kHz | at 16 kHz |
  |---|---|---|---|---|---|
  | 10 m | 14.3 kHz | 0.3 / 0.1 | 1.1 / 0.6 | 2.2 / 1.8 | 3.6 / 4.5 |
  | 30 m | 7.8 kHz | 0.9 / 0.8 | 3.2 / 3.2 | 6.6 / 7.3 | 10.9 / 13.9 |
  | 100 m | 4.0 kHz | 3.0 / 3.0 | 10.5 / 9.2 | 22.1 / 16.5 | 36.5 / 25.1 |
  | 300 m | 2.0 kHz | 8.9 / 8.6 | 31.6 / 18.9 | 66.3 / 27.7 | 109.4 / 37.0 |

  Where the air takes 12 dB or less the two are 0.5 dB apart by their root mean square, and 3 at most; where it takes more, the
  filter leaves more.

- **An occlusion is a level and a cutoff the program sets,** `occlusionGain` and `occlusionFrequency`. A change of either glides:
  both reach what was set in the last of the quanta that cover `occlusionTime`, one at least, the level in a straight line and the
  cutoff by equal ratios, a step a quantum. One set while they glide starts over from where they have come to, and
  `occlusionTime` counts from the next change.
- **The lower of the two cutoffs is the filter's,** never below 10 Hz; and one at or past 20 kHz, or 0.45 of the context's sample
  rate where that is lower, is no filter.
- **Nothing it does clicks.** Its coefficients and its level go from one quantum's to the next's in a straight line a frame; and
  a filter that comes in or goes out is crossfaded with what it filters over a quantum, started as if its first frame had always
  been.
- **A playback begins through what it is set to,** at its first frame, whatever its node's last one left; and so does a voice
  placed again after a quantum unplaced.
- **It is in the placed half of a blend,** as its distance's gain is, and an unplaced voice is not muffled. A buffer of more than
  two channels is filtered as its stereo down-mix.
- **It is before the voice's bus,** so an occlusion muffles what the bus sends to a reverb as much as what is heard straight from
  the voice.
- **It is worked in float64,** in direct form I, each frame rounded once; what is left in it below float32's least normal is
  flushed, as a filter's is (decision 128).

### How near and height narrow it

**A sound nearly at the listener, or right above or below it, is heard in both ears** (AUD-60, decision 134;
RESEARCH.md § 24.12). Web Audio pans by the azimuth alone, the angle on the listener's horizontal plane, however short
the way to the source or steep: a footstep of the listener's own, 1.6 m below and 0.2 m to the right, has an azimuth of
90° and plays in the right ear alone. So a voice keeps only part of its azimuth, its *width*, from all of it, 1, to
none, 0, which is the middle:
- **by nearness:** within `nearSpread` times its `refDistance` of the listener, its distance over that, as FMOD
  Studio's own rule at its default; past it, 1. At a `nearSpread` of 2 and a `refDistance` of 1, a source 1 m off keeps
  half of its azimuth, and one at the listener none.
- **by height:** 1 less `heightSpread` times the square of the sine of its elevation above or below the listener's
  horizontal plane, as Wwise's least spread by elevation. At a `heightSpread` of 1, a source level with the ears keeps
  all of its azimuth, one 45° up or down half, and one straight above or below none.
- **wherever it is:** 1 less `sideSpread` (decision 136). Equal power leaves the far ear nothing at a side, which over
  headphones is a silence no real sound makes there, and is felt as a pressure in that ear, a low sound's most. At 0.1 a
  source at a side keeps nine tenths of its azimuth, 81°, so the far ear has it 22.08 dB under the near one, at any
  distance; at 1 it is in the middle from everywhere. It is a stopgap for what a head does, which leaves the far ear a
  low sound almost whole and later: HRTF (AUD-15) is what replaces it, and tells ahead from behind, which no pan does.
- **The three multiply,** and what they leave times the azimuth, folded in front, is what the equal-power law pans by,
  mono or stereo, so a sound's power does not change with it. A stereo voice in the middle is its two channels as they
  are.
- **Its distance's gain is not changed,** so a mixer weighs a voice in a steal and in going virtual as it is.
- **With all three at 0 a voice is a panner,** to the bit; and so is one with the first two set, wherever it is past its
  `nearSpread` and level with the ears.
- **Each frame's width is its own** while any of the twelve values that place the source and the listener moves, as its
  pan is, so a source passing close crosses from ear to ear where an unnarrowed one flips: passing 0.05 ahead of the
  listener at 18 a second, no channel moves in a frame, by a `nearSpread` of 2, a tenth of what it does with it off.
- **A `VoiceNode` has all three off, and a mixer's sound all three on,** at 0.5, 1 and 0.1 (§ `audio::sound::Sound`): the
  lower tier starts as Web Audio's, and the upper as a game expects. The footstep above, by a mixer's defaults, is 0.2 dB
  louder in the right ear than in the left. The three were judged by an ear, on headphones, on `examples/bench` (decision
  136): a `nearSpread` of 2, FMOD Studio's, left a sound 1 m to the right 7.7 dB louder there, whose side was hard to tell.
- **What it costs:** 8 bytes a spread on each side, kept in the node's own block since decision 135, and its width, worked
  with its bearing, once a quantum at rest: the first two put 138,332 instructions on `examples/sfx`'s scene's 60,826,832
  a second of audio, counted in a container on aarch64 Linux on the pin.

### Who hears it

**A voice is heard by every listener its `listenerMask` names, by how much each weighs** (AUD-30's step 7g, decision 138;
RESEARCH.md § 24.12). Two players share one pair of speakers, and a footstep 4 m to the left of one is 5 m to the right of
the other: by the nearer alone it is hard left, and it jumps to the other side as the one who walks gets nearer to the
other. The rule is FMOD Studio's: as loud as for the nearest, and placed for every one within range.
- **Shares:** the nearest listener takes its weight, and each after it what is left of 1, so three at 60 % are heard as
  60, 40 and 0 %. Of two as near, the lower index is first. One of weight 0, or not in the mask, is as if it were not there.
- **How loud it is** is each share times its listener's distance gain and cone, added up: the nearest's alone at a weight of
  1, and silent where all of them weigh 0. **The air's low-pass** is by the same shares of each one's distance.
- **Where it is, left and right,** is each listener's own pan (§ Space: the panner and the listener, and How near and height
  narrow it), each of its coefficients' power averaged, each listener counting by its weight times the square of how far its
  gain is above what the distance model leaves at `maxDistance`. The whole is as loud as the level above, so nothing is lost
  in the middle.
  - One past `maxDistance` counts for nothing, and one coming into range for little, so none is heard to arrive or leave.
  - Where that leaves nothing to go by, every listener out of range or a `rolloffFactor` of 0, each counts by the inverse
    square of its distance, blended in as the first runs out.
- **One listener alone is as it was,** to the bit, whether the context has one or the mask, the weights or the range leave one.
- **`setHeadRelative(headRelative: true)` fixes it to the head:** its position and its orientation are measured from there, +x
  to the right, +y up and −z ahead, so nothing of it changes as a listener runs, turns or tilts, to the bit. It is as loud as
  the weights of the listeners its mask names add up to, 1 at the most. A helmet's radio, or the player's own gun.
- **Both are attributes,** as its spreads are: set by a command, never automated, 8 bytes each on each side. `headRelative()`
  and `listenerMask()` answer what was set.

### Held at its `maxDistance`

**Past its `maxDistance` a voice keeps the level it has there,** by every distance model (AUD-30's step 7c, decision 134;
RESEARCH.md § 24.12). Web Audio's "linear" stops there, and its "inverse" and "exponential" ignore the attribute and go on
down for ever, so a sound meant to be heard across a level has no setting that says so. A voice's distance is taken as its
`maxDistance` past it, for those two, as FMOD's inverse rolloff and miniaudio's three models do.
- **`PannerNode` is Web Audio's,** and goes on down.
- **"linear" is its formula's,** which holds at the farther of its two distances, so a `maxDistance` nearer than its
  `refDistance` means what it does to a panner. For the other two such a one holds the voice at its full level.
- **`heldDistanceGain(model:, distance:, refDistance:, maxDistance:, rolloffFactor:)` answers the gain a voice has,** a
  `float64`, as `distanceGain` answers a panner's. A mixer weighs a placed voice by it, in a steal, in the order of a
  frame's starts and in going virtual (§ Limits and stealing).
- **At the default `maxDistance` of 10,000 nothing nearer changes.**
- **A curve by distance takes the models' place** with a `rolloffFactor` of 0, which leaves every model at 1 for a
  `refDistance` above 0: a gain curve by a `Distance` parameter is then the sound's whole level by distance
  (§ Game parameters), any points, in code and in its record, as Unity's custom rolloff, Unreal's custom attenuation
  and Wwise's curves are.

### Tested

`tests/src/voice_node_tests.kama`, the `voice-node` and `spatial-blend` cases, nine of them, each scene drawn at
random from a seed: the context's channels and capacity, the buffer's channels, length and rate, its loop points, its
rate and detune set and changed, its level set and ramped, its place set and moved, the distance model and its
settings, the listener moved, and its start, offset, duration, stop, fade, pause and resume, a third of them left at
Web Audio's defaults. The six render cases were seen red against a voice rendered as a bare buffer source; the three
of its make and calls, green on their first run, and the sharpenings the mutations asked for were proved by mutation
(§ Proved by mutation, A voice in one node):
- `voice-node`: at a blend of 1, on 60 seeds, none past the `maxDistance` that would hold it, a voice holds a buffer
  source into a gain into a panner to the bit,
  every channel and every frame, its calls' answers, its end, its playhead, its start and its context's counts the
  chain's; 56 of the 60 sound, and fewer than 45 fails the case;
- `voice-node`: at a blend of 0, on the same seeds, a buffer source into a gain, the same way;
- `spatial-blend`: on 30 seeds, at 0.25, 0.5 and 0.75 and ramped from 0 to 1 over the render, a voice holds the two
  chains' renders blended in gain at its value at each frame, within 10^−6, and its calls, end and counts the placed
  chain's;
- `spatial-blend`: a blend of 3 and one of −2, on 12 seeds, render as 1 and 0 to the bit, and one ramped from −2 to 3
  as the chains blended at the value clamped; `spatialBlend()` answers 0 in [0, 1], a copy of it the same, and
  `gain()` 1, unbounded;
- `voice-node`: its options arrive, a buffer source's, a gain's and a panner's, Web Audio's defaults when not set, and
  its setters refuse as the panner's;
- `voice-node`: a make refuses a loop point, a playback rate, a detune, a level or a blend not finite, the panner's
  settings out of range, HRTF, and a pool short of four chunks, changing nothing, and a pool of four chunks takes it;
- `voice-node`: a make needs room in the backlog for its make, its four chunks and each value it sets;
- `voice-node`: started again at its end, placed and unplaced, as the chain started again, to the bit;
- `voice-node`: a panner's make draws one block of 128 bytes and a voice's one of 408, each refused `OutOfMemory` with a
  byte too few, changing nothing, and given back once the node is freed.

`tests/src/near_tests.kama`, the `near` cases, 12 of them, each render held to a reference the test works in float64 from
the rule above, on the spec's own bearing and panning, within 10^−6. Eight were seen red against a voice whose spreads
were kept and changed nothing; the three green there, the bits past a `nearSpread`, the make's room and a sound's
refusals, were proved by mutation (§ Proved by mutation, How near and height narrow a voice). `sideSpread`'s, the six it
changes, were seen red against one kept and changing nothing (§ Proved by mutation, What a side keeps back):
- by nearness alone, sources from 0 to 3 refDistances off on either side keep 0, a quarter, a half, three quarters and
  all of their bearing, and one half a reach off by a `nearSpread` of 3 and a `refDistance` of 0.5 a half;
- by height alone, a source 45° up or down keeps a half, and three quarters by a `heightSpread` of 0.5; one straight
  above and one straight below are in the middle; one at the ears' height keeps all;
- wherever it is, by a `sideSpread` of 0.1 a source at a side, 3 off or 40, leans 22.080 dB to it, and one 45° round 6.726;
  by it with half left by height or a quarter by nearness, what the product leaves; and by 1, from a side, the middle;
- 256 places at random, around listeners turned and tilted at random, by spreads at random, a fifth of each 0, mono and
  then stereo;
- past two refDistances and level with the ears, a voice of 2 and 1 renders as one of 0 and 0, to the bit; and with a
  `refDistance` of 0 a `nearSpread` of 1,000 narrows nothing;
- the pass above, each frame checked as due, going from the left to the right;
- half blended from unpanned, the placed half alone is narrowed, still and at every frame of a move;
- a voice's spreads are 0 by default or its options', read back exactly from any copy; a set lands on the voice playing
  at the next update; and below 0, infinite and NaN, and for `heightSpread` and `sideSpread` above 1, are `Range` at the setters and at a
  make, changing nothing;
- a make sends each spread that is not 0: with all three, eight commands, refused whole with room for seven;
- on a mixer of one voice node, a footstep 0.2 to the listener's right and 1.6 below, played four times over: by the
  defaults within 1 dB in each ear; with all off, in the right ear alone; by a nearness of 2 alone 16.3 dB to the right; and
  by the defaults again as at first, so a voice node keeps nothing of the plays between. Then by the defaults 1 to the
  right, and 3, 22.08 dB to the right each time;
- a sound's spreads out of range are `Range` at its make.

`tests/src/listeners_tests.kama`, the `listeners` and `head-relative` cases, 28 of them (AUD-30's second part, step 7g), voices
in a context of one to eight listeners, held to the rule worked apart from the package, nine of them written for the mutations
(§ Proved by mutation, Several listeners, and what is fixed to the head):
- the footstep between two players, as loud as for the nearest, in both speakers and more on its side; mono and stereo voices
  among one to eight listeners at places, turns, weights and masks at random, by each distance model; and out of every one's
  range, or with no rolloff;
- a listener out of range, of no weight or not in the mask changing nothing, to the bit, and a voice one of several hears as in a
  context of one;
- an enemy running from one player past the other in half a second, and a weight crossing from one camera to the other in a tenth,
  each as due at every frame and never more than a thousandth from one frame to the next;
- one of two walking as the other stands, whichever it is, heard at every frame;
- its level, its cone and its air by the nearest and the next; a cone on a voice running among two, mono and stereo; the air of
  one heard by half, its distance's own; a stereo voice placed by half, in the open and behind a wall, half its blend; a weight
  past 0 to 1 as the end it is past; and a `PannerNode` by the first alone, whatever it weighs;
- a voice on the head to the bit the same as the listener runs, turns and tilts, as loud as the weights come to at every frame as
  one moves, and in the world again once taken off;
- one to eight declared and no other number, each with defaults of its own; the two attributes answered as set and, at a make,
  needing their room in the backlog; and three listeners by the page route as in place, bit for bit.

`tests/src/held_tests.kama`, five of the `distance` cases. Four were seen red against a `heldDistanceGain` that held
nothing; the curve's, green on its first run, is proved by mutation (§ Proved by mutation, A voice held at its
`maxDistance`):
- a voice 14 ways, each model within its `maxDistance`, at it and past it, at the default, with its two distances the wrong
  way round and with a `refDistance` of 0, is heard at the gain written out for each, within 10^−6;
- one going from 2 off to 10 in a quantum, its `maxDistance` 5, holds from the frame it crosses it, every frame as due;
- `heldDistanceGain` answers the same 14, within 10^−12;
- a placed voice at 7 m, its sound's `maxDistance` 4, is weighed at a quarter, between plays 1 % either side of it, and an
  exponential one the same way;
- a sound with a `rolloffFactor` of 0 and a gain curve of three points by its distance is heard at eight distances at its
  curve's level alone, and to the bit the same from its record.

That a panner is not held is the `distance` cases' above, each with a place past its `maxDistance` by "inverse" and by
"exponential".

`tests/src/cone_tests.kama`, the `cone` cases, 10 of them (AUD-30's second part, step 7d), a panner and a voice held to a
reference the test works in float64, its angle by an arc tangent where the package takes an arc cosine. Eight were seen red
against a cone that was kept and changed nothing; the two of what is set and of a make's room are proved by mutation (§ Proved
by mutation, A cone, and which way a sound faces):
- a panner, then a voice, at each angle set off the way it faces, turned round and up, by angles below 0 as by their sizes, is
  1, a part or its outer gain as due, and whole facing no way and by an inner angle of 360, whatever its outer gain;
- a panner, then a voice, anywhere, turned any way, by any cone, at random, is heard as due, the voice once there;
- turning past the listener, a panner is as due at each frame, a voice is the panner to the bit where neither goes faster than
  1 in 10 ms, and one half blended has its placed half as due;
- turned, moved and set at once, a voice goes no faster than 1 in 10 ms and arrives, where a panner steps;
- a voice started again, turned to the listener or its cone taken away since, is whole from its first frame;
- each is 360, 360 and 0 by default, answered as set, and refused as Web Audio refuses it, at a make and at a set;
- a make sends each of the three that is not its default, refused whole one short of its room.

`tests/src/muffling_tests.kama`, 14 cases, 4 of `air-absorption` and 10 of `occlusion` (AUD-30's second part, step 7e), each render
held within 10^−6 to a reference the test works in float64 another way: the air's loss by the standard's own formulas, which
answer ISO 9613-2's table of six climates and eight octaves to its rounding, its cutoff by bisection where the package takes
Newton's steps, the low-pass by its tangent form where the package takes a sine and a cosine, and a glide in closed form where the
package steps it. Eight were seen red against a voice that kept its settings and muffled nothing, and one against another filter;
the five of what stays as it was, of a tail's end, of clicks, of what is set and of a make's room are proved by mutation (§ Proved
by mutation, What muffles a voice):
- noise from 0.5 m to 100 km off, mono and stereo, at four rates, is heard as due; by an `airAbsorption` of 2 as one twice as far,
  and by 0.01 as one in centimetres;
- a tone of 2 to 16 kHz, 7 to 300 m off, is quieter by what the standard's air takes of it, within 3.1 dB where that is 12 dB or
  less, seen red against a Butterworth, which took 15.0 dB of 16 kHz at 20 m, where the air takes 7.3;
- a filter's tail ends, exactly nothing from the first quantum with less than float32's least normal behind it;
- within 5.7 m, and by an occlusion of 1 and 20,000 or past, a voice is one that absorbs nothing, to the bit;
- going off and back, and moved at random each quantum, its filter coming in and going out, it is as due at every frame;
- an occlusion's level and cutoff glide over 0 s to 0.1 s, set again on the way, and set at random with the air, mono and stereo,
  whole and part blended, each frame as due;
- no move and no set turns a sine more sharply than its own bends and its level's change do;
- a stop's fade and a pause's end at 0 and a resume goes on, the filter's history held;
- started again or placed again it is as it is set from its first frame, and unpanned it is what it plays, to the bit;
- four channels are filtered as their stereo down-mix, and a mono voice in nodes of one channel is;
- its four are open by default, answered as set, and `Range` out of range; and a make sends each that is not its default.

## The upper tier: `audio::sound`

**What a game plays its sounds through** (AUD-30's first part; decisions 103 and 104), built on the lower tier's
public API alone (decision 2), so a program could build it itself.

### `audio::sound::Mixer`

- **It owns its context:** `Mixer.make(context:, options:)` takes an `OfflineAudioContext` or an `AudioContext` by
  `give`, any type of `BaseAudioContext`, so the mixer's type names it, `Mixer<OfflineAudioContext>` or
  `Mixer<AudioContext>`. It returns `Result<Mixer<C>, Refusal<C>>`.
- **`update()` is a frame's work:** the listener and each voice at an emitter moved to where they were last set (§
  Emitters and the listener), the game parameters moved and the levels their curves drive worked (§ Game parameters),
  the voices kept weighed, each real one not chosen gone virtual and each chosen on no voice node given one and started
  (§ Virtual voices), the frame's plays among them, then each snapshot turned on or off and its fades and the curves'
  changes sent (§ Snapshots), then the context's `update()`, then the upper tier's own, so a program's frame is one
  call, as FMOD Studio's `update()` runs its Core system and miniaudio's `ma_engine` its node graph. The moves, the
  fades, the starts and the snapshots' land in the context's flush that follows. The upper tier's part frees each voice
  whose playback the context's update read as ended, and each virtual one-shot whose clock passed its buffer's end, puts
  each voice node whose playback's end it read at rest, and cuts each node at rest from a bus since dropped (§ Voices, §
  Buses).
- **An update visits what has work, at any capacity** (AUD-53, by decision 120's rule): three lists, each an index's
  place among its members and the members in the order they joined, the last moved into a place one leaves:
  - the voices kept, real, virtual or waiting, joined at a play and left at the voice's free, which the moves, the
    ranking's two walks (§ Virtual voices), the reads of ends and a steal's weighing walk;
  - the freed voices whose start an update has yet to read, joined at a free that leaves one and left once read;
  - the voice nodes playing, joined at a start and left once an update reads their end.

  So with every voice at rest an update visits none of them, at 8 voices declared as at 512. Each walk's work is the
  same as the walk over every slot and node it replaced but for one order: the voices whose end one update reads are
  freed in the order of their list, where they were freed by slot, which names the slot a later play takes and so its
  id, and nothing heard. What an update at rest costs (`.scratch/aud53/rest-{before,tree}`, a mixer of 4 voice nodes
  more on a real-time context over `ManualDevice`, rendering nothing, three plays ended and read first; release builds,
  3,000 updates a figure after 30,000 not counted, 2026-12-21, a load of 14 to 19): 41 to 42 ns natively at 8, 64 and
  512 voices, one tick of the M4's clock, and 83 ns on wasm under node, from 42 ns, 125 to 166 ns and 1.1 to 1.2 µs
  natively and 83 ns, 292 to 583 ns and 1.75 to 1.79 µs on wasm. A start still walks the voice nodes to choose one
  (`freeSeat`), and a bus's drop walks them until each wired into it is cut (§ Buses). The frame's starts walk only
  the voices the ranking chose on no voice node, so an update with none to start visits no more for them.
- **`context()` reaches the graph** as its own type, for a program that also wires nodes, starts an offline render or
  resumes a real-time context.
- **Its master is a `Bus` of its own** (§ Buses): its input into its level into the destination, two node rows and
  two connections of the context's, and one command of the backlog's room its chain holds back (decision 129), which
  `master()` reaches.
- **Its voices play on voice nodes it makes once, at its make** (decisions 119 and 121; § A voice in one node):
  `voiceCapacity + fadeCapacity` of them, each a `VoiceNode` into the master. So a play makes no node and its end
  frees none, the graph's order is never searched for one, and no play is refused for a row, a connection or a
  parameter of the context's. What they take of the context, which its options must declare beside the program's own:
  - a node row and a connection each, and the master's two: 82 rows and 82 connections at the defaults;
  - four chunks of the parameter pool each, eight parameters: 640 of the default 800 at the defaults;
  - six commands each at the make, its make's five and its connection, the master's four, its two nodes' makes and
    their connects, and the one its chain holds back, all of which must fit the backlog: 485 at the defaults, of the
    default 4,096. A ring smaller than that hands them over across more than
    one update, and a play waits behind them.
- **`MixerOptions.make()`** declares what it holds (decision 6): `voiceCapacity`, the voices it renders at once, real,
  each on a voice node, 64 by default (decision 103), at least 1; `virtualCapacity`, the voices it keeps, real and
  virtual, 512 by default (decisions 116 and 126), at least `voiceCapacity` (§ Virtual voices); `fadeCapacity`, the
  voices that may fade out at once past those playing, each a voice node more, 16 by default (decision 121), from 0;
  `soundCapacity`, the sounds held at once, 1,024 by default, at least 1; `busCapacity`, the buses under the master held
  at once, 64 by default, from 0 (§ Buses); `emitterCapacity`, the emitters held at once, 1,024 by default, from 0 (§
  Emitters and the listener); `memory`, the `AudioMemory` its own state and every sound's, bus's, emitter's and
  snapshot's is drawn from (decision 36), the global heap by default; `unitsPerMetre`, how many of the program's units a metre
  is, by which the air absorbs and a pitch bends, FMOD's distance factor, 1 by default (decisions 135 and 137); `seed`, an `Optional<uint64>` its plays' random
  picks draw from, none by default (§ The picks); and `master`, its master's `BusOptions`, a bus's defaults by default:
  its level from its first frame, its smoothing time and its meter (§ Buses; decision 132).
- **Its state is drawn from its memory at its make,** eleven blocks: the bus each voice node is wired into, one a
  node; the block its sounds and buses share; then its voices' ids, their rows and what it keeps of each slot's voice
  last freed (§ Voices, `startFrame`), each sized by `virtualCapacity`; then its voice nodes' records, one a node; then
  the three lists its update walks, two of a pointer's width a place, `virtualCapacity` places for the voices kept and
  as many for the freed voices with a start to read, and one a voice node for those playing (AUD-53); then the
  ranking's heap, one of a pointer's width a real voice (§ Virtual voices); then its master's state.
- **The block its sounds, buses and emitters share** is held by every one made from it too, so one outliving its mixer
  gives its place back to a state still there. It keeps the context's sample rate, by which an emitter's smoothing time
  is counted. It implements `SoundMixer` (§ `audio::sound::Sound`).
- **A make it refuses hands the context back,** so a refused make never costs the program its context: a `Refusal<C>`
  is `Refused(error:, context:)`, the `AudioError` why and the context as it was, which a consuming `match` gives out.
  Its `error()` reads why, and its `message()` is the error's. Its refusals:
  - an option outside its range is `NotSupported`, checked before anything is made, a `virtualCapacity` below
    `voiceCapacity` and a `unitsPerMetre` not above 0 or not finite among them, and its master's: a gain below 0 or not finite, a smoothing time below 0, not finite
    or of more frames than the graph counts, and its meter's time below 0 or not finite (decision 132);
  - more voice nodes than a context can name, `voiceCapacity + fadeCapacity` past 2^31 − 1, or no room in its memory
    for its state, its voices' tables, its voice nodes' or its master's state, is `OutOfMemory`, checked before the
    master's nodes are made;
  - a context with no room for the master or a voice node answers as the graph does (`TooManyNodes`,
    `TooManyCommands`, `TooManyConnections`, and `TooManyParameters` with the pool short of a voice node's seven
    chunks). The master and the voice nodes made before the refusal are released, as any dropped node is, their rows
    free once the context's next update has freed them.

### `audio::sound::Sound`

- **A sound is what a game plays** (decision 104): `Sound.make(mixer:, variations:, options:)` returns
  `Result<Sound, AudioError>`. It is a counted resource the program owns: a copy shares it, and its last drop gives
  back its place and its state.
- **Or it is made from data:** `Sound.fromRecord(mixer:, record:, assets:)` makes the sound a `SoundRecord` defines,
  which any std backend reads (§ Sound records, decision 127).
- **It is made through `SoundMixer`,** a contract each `Mixer<C>` implements, as a node is made through
  `BaseAudioContext`, so a sound's type names no context. Its three functions each ask for a `MixerKey`, which only the
  package can make: `stateFor(key:)`, the mixer's shared state; `masterFor(key:)`, its master; and `gainFor(key:)`, a
  `GainNode` in its context. A bus and an emitter are made through it too (§ Buses, § Emitters and the listener).
- **Its variations are a `View<Variation>`,** a list's `viewMut()`, each made by `Variation.make(buffer:, weight:)`: an
  `AudioBuffer`, and a weight from 0. They are copied into the sound, so the program's list may be any it can view, and
  stays the program's, unchanged. The view is a writable one because a sound shares each buffer's samples, which can be
  written, and kama lets no copy of a buffer that can write them come out of a read-only view. Each buffer is a copy
  sharing its samples, held while any copy of the sound lives. A `Variation` is a counted resource too, its `buffer()` a
  copy and its `weight()` the weight. The sound's `variations()` answers how many it holds.
- **Its state is drawn from the mixer's memory** (decision 36): one block for its variations; for a sound that shuffles,
  one for its round's marks, a byte a variation (§ The picks); then one for what its copies share, which holds the
  mixer's place from its make to its last drop. The mixer holds at most `soundCapacity`
  sounds at once.
- **`SoundOptions.make()`** holds how it plays, and the sound's `gain()`, `priority()`, `fade()`, `voiceLimit()`,
  `steal()`, `picking()`, `randomPitch()`, `randomVolume()`, `placed()`, `distanceModel()`, `refDistance()`,
  `maxDistance()`, `rolloffFactor()`, `coneInnerAngle()`, `coneOuterAngle()`, `coneOuterGain()`, `nearSpread()`, `heightSpread()`, `sideSpread()`, `airAbsorption()`, `loop()`, `loopStart()`, `loopEnd()`, `virtualReturn()` and `cooldown()` answer
  them:
  - `gain`, a linear gain from 0, 1 by default (decision 104);
  - `priority`, 0 the most important to 256 the least, 128 by default (decision 103);
  - `fade`, the seconds a stop fades over, 0.01 by default (decision 104);
  - `voiceLimit`, the most of its own voices playing at once, 0 by default for none but the mixer's (decision 103);
  - `steal`, a `StealRule`, which of its own voices a play at its limit takes (§ Limits and stealing), `Quietest` by
    default;
  - `pick`, a `PickRule`, how a play picks among its variations (§ The picks), `RandomNoRepeat` by default;
  - `virtualReturn`, a `VirtualReturn`, where its voices come back once virtual (§ Virtual voices), `Elapsed` by
    default;
  - `cooldown`, the least seconds from its last play taken to its next (§ Cooldown), a `float64`, 0 by default for
    none (decision 127);
  - `randomPitch`, the most cents a play's pitch moves either way, and `randomVolume`, the most dB its level moves
    either way, each drawn at each play (§ The picks), 0 by default for none (decision 103);
  - `placed`, whether a play given a place is heard there, through a panner (§ Emitters and the listener), false by
    default, as FMOD's, Unreal's, Unity's and Wwise's sounds are unplaced until made 3D; and its panner's distance
    settings, Web Audio's names and defaults (§ `audio::PannerNode`): `distanceModel`, `DistanceModelType::Inverse`,
    and `refDistance` 1, `maxDistance` 10,000 and `rolloffFactor` 1, each a `float64`;
  - its cone, Web Audio's names and defaults, `coneInnerAngle` 360, `coneOuterAngle` 360 and `coneOuterGain` 0, each a
    `float64`: none (decision 135). A play at an emitter is heard by it, by which way the emitter faces (§ Emitters and the
    listener); one at a bare position faces no way, and is whole;
  - `nearSpread`, 0.5 by default, `heightSpread`, 1, and `sideSpread`, 0.1, how a play heard at a place narrows toward the
    middle near the listener, above or below it, and wherever it is (§ A voice in one node, How near and height narrow it;
    decisions 134 and 136), each a `float64`, and 0 for all three for a sound panned by its bearing alone, as Web Audio's;
  - `airAbsorption`, how much of what the air takes of its highs it loses over its distance, a `float64`, 0 by default for none
    and 1 for as much (§ A voice in one node, What muffles it; decision 135). Its distance is in metres by the mixer's
    `unitsPerMetre`;
  - `dopplerFactor`, how much its pitch bends as it and the listener move, a `float64`, 0 by default for none and 1 for as
    much as in air (§ Emitters and the listener, How a pitch bends; decision 137);
  - `loop`, `loopStart` and `loopEnd`, `AudioBufferSourceNode`'s names and defaults (decision 126): whether each play
    loops, false by default, and the seconds into its buffer its loop goes back to and ends at, each a `float64` from 0
    by default, a `loopEnd` of 0 the buffer's end. Each play's voice node is set to them where they differ from what it
    last played with, kept on the program's side until the start sends them, so a looping play sounds the region again
    and again, the voice playing, until it is stopped or stolen, and the next voice on its node keeps nothing of it.
- **Its twelve placing settings may be set as it plays** (AUD-30's second part, steps 7b, 7d, 7e and 7f), as its curves are:
  `setDistanceModel(distanceModel:)`, `setRefDistance(refDistance:)`, `setMaxDistance(maxDistance:)`,
  `setRolloffFactor(rolloffFactor:)`, `setConeInnerAngle(coneInnerAngle:)`, `setConeOuterAngle(coneOuterAngle:)`,
  `setConeOuterGain(coneOuterGain:)`, `setNearSpread(nearSpread:)`, `setHeightSpread(heightSpread:)`, `setSideSpread(sideSpread:)`,
  `setAirAbsorption(airAbsorption:)` and `setDopplerFactor(dopplerFactor:)`, each refused as its make refuses it, `Range`, changing nothing. Unity's `AudioSource`, FMOD Studio's event instances and Unreal's audio
  components take theirs as they play.
  - Every copy shares what was set, each getter answers it at once, and a play after takes it.
  - Each voice of it playing at a place is set to it by its mixer's next update, one command for each setting that
    differs, and heard so from the quantum it lands in, at once and not over a glide, but a cone, which its voice node
    glides to (§ A voice in one node, Which way it faces), its node turned in the same update to where its emitter faces. One the graph refuses, with the
    backlog full, is tried again at the next update.
  - A virtual voice takes it as it comes back, and a voice stopped or stolen fades out as it was.
  - A steal, and the choice of which voices are real, weigh by it from the call.
- **Its plays go to its bus** (§ Buses): the master until `setBus(bus:)` names another of its mixer's, which every
  copy shares and later plays take, the voices playing keeping theirs. A bus of another mixer is `InvalidAccess`, which
  changes nothing.
- **Its refusals change nothing,** checked in this order:
  - weights summing to 0, no variations included, are `NotSupported`;
  - a weight, the gain, the fade, the cooldown, the random pitch or the random volume below 0, infinite or NaN, a priority outside 0
    to 256, or a voice limit below 0, is `Range`; so is a random volume whose loudest play, the gain times
    10^(randomVolume/20) worked in float64, is past the largest float32, and a distance setting a panner refuses,
    `refDistance` or `rolloffFactor` below 0, `maxDistance` not above 0, or any not finite, a cone's angle outside 0 to 360 or its
    outer gain outside 0 to 1, a `nearSpread` below 0 or
    not finite, a `heightSpread` or a `sideSpread` outside 0 to 1, an `airAbsorption` or a `dopplerFactor` below 0 or not finite, placed or not, and a `loopStart` or `loopEnd` not finite, looping or not (Web Audio's IDL `TypeError`);
  - every sound the mixer declared held is `TooManySounds`;
  - no room in the mixer's memory for any of its blocks is `OutOfMemory`. A refusal at the last block gives the place
    back as its state drops.

### The picks

- **Each play picks one of its sound's variations by the sound's `PickRule`** (decision 103):
  - `RandomNoRepeat`, the default: at random by weight, never the variation played last unless it is the only one
    weighted above 0;
  - `Shuffle`: at random by weight among the variations its round has not played, so each plays once a round. A new
    round starts once every variation weighted above 0 has played, and its first pick is never the variation the last
    round ended on, so none plays twice running;
  - `Sequential`: in the list's order from the first, wrapping;
  - `Random`: at random by weight, repeats and all.

  A variation weighted 0 never plays, by any rule.
- **A random pick draws from its mixer's stream.** `MixerOptions.seed` gives a stream the same on every platform and
  build: std's `Rng.fromSeed`, xoshiro256** seeded through splitmix64. With none, the default, the mixer seeds one from
  the OS at its make (`Rng.fromEntropy`), so each run of a program picks its own.
- **A pick draws once, and only where it has a choice.** With more than one variation open to it, one draw in [0, 1)
  times the open variations' weights' total, summed in float64; the pick is the first open variation, in the list's
  order, whose running sum of weights passes the draw. With one open, and by `Sequential`, it draws nothing. So a sound
  of one variation heard, or a sequential one, never moves the stream, and one seed's stream is its random picks'
  order.
- **Where a sound is in its picks is kept only at a play taken:** the variation it played last and a shuffle's round,
  which every copy of the sound shares. A refused play's draw is spent, and the sound picks on as if the play had not
  been asked. A sound of another mixer is refused before anything is drawn, and so is a play inside its sound's
  cooldown (§ Cooldown).
- **A shuffle's round is a byte a variation,** drawn from the mixer's memory with the sound (§ `audio::sound::Sound`);
  a sound of another rule draws none.
- **A play's random pitch and volume are drawn after its variation,** the pitch first, each with one draw u in [0, 1)
  only where its spread is above 0, and worked in float64:
  - its pitch, randomPitch × (2u − 1) cents, its voice's source's `detune` as a float32, uniform in cents, so the rate
    is log-uniform, as Godot draws it (RESEARCH.md § 23.1);
  - its volume, randomVolume × (2u − 1) dB, its voice's level the float32 of the sound's gain times 10^(dB/20). That
    level is the voice's gain and how loud it is heard when a voice is stolen (§ Limits and stealing).

### Cooldown

- **A sound's cooldown is the least time between two of its plays** (decision 127), FMOD Studio's event Cooldown:
  `SoundOptions.cooldown`, seconds, 0 by default for none, which every copy of the sound shares.
- **It is measured on the mixer's clock,** the frame each play is stamped at, the context's time as its last update
  read it (§ Voices): a play while the frames since its sound's last play taken, weighed in float64, are less than the
  cooldown times the context's rate is `TooSoon`, and one at or past it is taken. So of the plays one frame makes, the
  first is taken and the rest refused, and a frame a second late, which makes the cues of a second before one update,
  plays only the first of a sound's. `play`, `playAt` and `playAtPosition` meet it alike.
- **A play taken is one answered with a voice,** played, waiting for a voice node or virtual from its first frame. A
  play refused for any reason does not move the cooldown, and the first play of a sound is never refused by it.
- **A play it refuses changes nothing:** it is checked once the sound is known to be the mixer's and before anything
  is picked or drawn, so it moves no pick, round or random draw and steals no voice (§ Voices, a play's refusals).
- **It costs a sound 24 bytes** of the mixer's memory, natively and on wasm, its state keeping whether a play was
  taken and that play's frame, and a play one comparison.

### Sound records

- **A sound's definition is a record, `SoundRecord`, that any std backend reads and writes** (decision 127): JSON,
  KBIN or a program's own, through `@generate(Serializable, Deserializable)`. The package names no format and reads no
  file, so the program chooses both, and a sound an editor or a game's content defines needs no mapping of its own.
- **It holds `SoundOptions`' every field under its name and default** (§ `audio::sound::Sound`), each optional on the
  wire, so a record names only what differs; `bus`, the name of the bus its plays go to, "" for the master;
  `variations`, a list of `VariationRecord`s, each a buffer's `name`, which it must give, and its `weight`, 1 by
  default; and `gainCurves` and `pitchCurves`, its curves by game parameters (§ Game parameters), a level's in dB and a
  pitch's in cents, each a list of `CurveRecord`s: a `parameter`, by name, and its `points`, both of which it must give.
  A point is at `at`, 0 by default, or at the value `label` names in its place, and says what it comes to, `to`, which
  it must give, and how the stretch after it bends, `bend`, 0 by default. The enums cross by their names: `StealRule`,
  `PickRule`, `VirtualReturn` and the lower tier's `DistanceModelType`. `voiceLimit` crosses as an `int64`, as kama
  gives an `isize` no wire form.
- **A write names every field, in this order:** `gain`, `priority`, `fade`, `voiceLimit`, `steal`, `pick`,
  `randomPitch`, `randomVolume`, `placed`, `distanceModel`, `refDistance`, `maxDistance`, `rolloffFactor`,
  `coneInnerAngle`, `coneOuterAngle`, `coneOuterGain`, `nearSpread`, `heightSpread`, `sideSpread`, `airAbsorption`, `dopplerFactor`, `loop`, `loopStart`, `loopEnd`, `virtualReturn`, `cooldown`, `bus`, `variations`, each its `name` then its `weight`,
  `gainCurves` and `pitchCurves`, each its `parameter` then its `points`, and a point its `at`, `label`, `to` and
  `bend`. A record read from `{}` holds the defaults and writes them all.
- **A bus's definition is a record too, `BusRecord`:** `BusOptions`' `gain` and `smoothingTime`, under their names and
  defaults; `parent`, the name of the bus it goes into, "" for the master; and `meter`, none unless it is named, a
  `MeterRecord` of `MeterOptions`' `attack`, `hold`, `release` and `rmsTime`, each optional, so `{}` asks for a meter of the
  defaults. A write names every field, in that order. It is made in code by `BusRecord.make()` or
  `BusRecord.of(options:, parent:)`, and read by `options()` and `parent()`. A bus's own name is not in it, as a sound's is
  not: a program keeps its records by name.
- **`Bus.fromRecord(mixer:, record:, assets:)` makes the bus one defines,** as `Bus.make` makes one of the same options under
  the same parent, which `assets`' `busNamed(name:)` resolves, asked only for a record naming one. So a program makes a
  bus's parent before it. A value `make` refuses is `Range` before any name is asked; an unknown parent is `NotFound`; and
  the rest is `make`'s, a parent of another mixer `InvalidAccess` among them. Nothing changes on any.
- **A layer of data merges into a record** through std's `merge…` reads (`mergeJsonBuffer(src:, into:, strict:)`),
  replacing only what it names, a list of variations whole, and a layer wrong anywhere leaves the record as it was.
- **It is made in code too:** `SoundRecord.make()`, the defaults, and `SoundRecord.of(options:, bus:)`, with
  `addVariation(name:, weight:)` adding one after the rest, and `addGainCurve(curve:)` and `addPitchCurve(curve:)` a
  `CurveRecord.of(parameter:)` given its points by `addPoint(at:, to:)` and `addPointAt(label:, to:)`, each straight
  until `bendAt(index:, bend:)` bends the stretch after it. Its readers: `options()`, a `Result<SoundOptions,
  AudioError>`, `Range` for a voice limit `isize` cannot hold, as on wasm32 one past 2^31 − 1; `bus()`; `variations()`,
  how many it lists; `variationName(index:)` and `variationWeight(index:)`; and `gainCurves()`, `gainCurveAt(index:)`,
  `pitchCurves()` and `pitchCurveAt(index:)`, a curve's own being `parameter()`, `points()`, `pointAt(index:)`,
  `pointLabel(index:)`, `pointTo(index:)` and `pointBend(index:)`. A `VariationRecord` is made by
  `VariationRecord.make()` or `VariationRecord.of(name:, weight:)` and answers `name()` and `weight()`.
- **`Sound.fromRecord(mixer:, record:, assets:)` makes the sound a record defines,** as `Sound.make` makes one of the
  same options and buffers, set to the same bus and given the same curves in turn: the two render alike, sample for
  sample. Each name is resolved through `assets`, a `SoundAssets` the program implements: `bufferNamed(name:)`, an
  `Optional<AudioBuffer>`, a copy sharing what the program holds; `busNamed(name:)`, an `Optional<Bus>`, asked only for
  a record naming a bus; and `parameterNamed(name:)`, an `Optional<GameParameter>`, asked for each curve. It is
  `unsafe`, as `setBus` is.
- **A record is the program's data, not the sound's state:** what std draws for it is the program's, and `fromRecord`
  draws the sound's state from the mixer's memory as `make` draws it, the same blocks.
- **Its refusals change nothing,** checked in this order:
  - a voice limit `isize` cannot hold is `Range`;
  - then `make`'s (§ `audio::sound::Sound`), each value checked as `make` checks it, and every sound held
    `TooManySounds`, before any name is asked;
  - no room in the mixer's memory for its variations is `OutOfMemory`;
  - a variation's name `assets` does not resolve, then the bus's, is `AudioError::NotFound`, Web Audio 1.1's
    `NotFoundError`;
  - a bus of another mixer is `InvalidAccess`;
  - no room for the rest of its state is `OutOfMemory`, the mixer's place given back as its state drops;
  - then each curve's, its level's before its pitch's, in the record's order: a parameter's name `assets` does not
    resolve, or a point's label its parameter has not, is `NotFound`, and the rest are `setGainCurve`'s (§ Game
    parameters). The sound made is dropped with it, so nothing is left drawn.

### Voices

- **`play(sound:)` plays a sound now, unplaced** (decisions 103, 104 and 121), and answers `Result<Voice, AudioError>`.
  The voice is one of the sound's variations, at the pitch and the level drawn (§ The picks), into its sound's bus
  (§ Buses). The call takes a voice's slot and keeps what the voice is: it makes no node, and sends nothing but a
  stolen voice's fade. `playAt(sound:, emitter:)` and `playAtPosition(sound:, x:, y:, z:)` play it the same way, a
  placed sound's voice heard from its place (§ Emitters and the listener).
- **The mixer's next `update()` gives it a voice node and starts it,** before the context's: a node free, set to the
  voice and started at 0, Web Audio's "now", so it is heard from the quantum that flush lands in, as a start at the
  call would be. A voice stopped or stolen before that update is never heard, takes no voice node and takes no command
  to end.
- **A voice node is free when it is at rest,** never started, or its playback's end read by an update (decision
  115). A voice holds its node from the update that starts it to the one that reads its end, which frees the voice, so
  a node at rest has no voice on it, and one a stopped or stolen voice left is not free until its fade's end is read.
  A play takes, of those free, the first wired into its sound's bus; else the first wired into none; else the first
  wired into a bus since dropped; else the first, which is cut from the bus it fed. A node not wired into the voice's
  bus is wired into it, a cut and a connection, two commands (§ Buses).
- **The node is set to the voice, and only what differs from what it last played with is sent** (decision 119):
  - its buffer, always, which sends nothing until its start;
  - its level, its pitch and its 2D-to-3D level, 1 placed and 0 unplaced (decision 118), a command each where it
    differs;
  - placed, its sound's distance model, `refDistance`, `maxDistance`, `rolloffFactor`, its cone's three, `nearSpread`,
    `heightSpread`, `sideSpread` and `airAbsorption` over the mixer's `unitsPerMetre`, and what stands between its emitter and the listener,
    open at a bare position, a command each where it differs, and its place, three commands, each coordinate a change from now with no glide (decision 108), which
    ends whatever the emitter of the node's last voice left it doing.

  So the same sound played again on a node costs its start alone: three commands once its buffer's last playback was
  read, the buffer's install, its cue and its start, as a first start of the lower tier's.
- **A voice node played again is heard as one made for the play.** Nothing of its last voice's level, pitch, place,
  glide, distance settings or bus is heard, and its start gives it a new node's place in the render's order (§ The
  render's order), so a bus sums its voices in the order they were played, whichever nodes they play on. A mixer's
  render is, to the bit, that of a graph of the lower tier with a voice node made for each play, so what is heard
  never depends on which node a play took, nor on how often the program updates.
- **With no voice node free, a play waits** (decision 121), as a voice paused before its start waits (decision 113):
  it holds its slot, unheard, with no start, its clock held at its buffer's start, so it reads 0 s (§ Virtual voices),
  and each later update gives the most important of those waiting the first node free. It is a voice all the while:
  stopped or stolen, it is dropped unheard; paused, it is kept past a node's coming free and starts at its resume; and
  it counts against its sound's limit and the mixer's kept voices. A node comes free at the update that reads its playback's end, so a play waits only in a burst that fades
  out more voices at once than `fadeCapacity` declares. With no spare at all, a play that steals a voice waits out
  the stolen voice's fade and one update: in a mixer of one voice node, a voice stolen at frame 128 fades to 608, and
  the new one starts at 640.
- **The frame's starts go most important first** (§ Limits and stealing). A start the graph refuses, with no room for
  its buffer, its commands or an event of its place's, frees the voice unheard, its voice node left at rest and free,
  what was set on it before the refusal kept for its next voice to set again where it differs, and a node cut from
  the bus it fed before the refusal left wired into none, for its next voice to wire. So with room for fewer
  starts than plays the least important are those refused, and with voice nodes for fewer, those that wait. A voice
  refused has an id that names nothing, as a voice's that ended does.
- **A play takes the variation its sound's rule picks** (§ The picks), a variation weighted 0 never.
- **A `Voice` is a value id** (decision 103): a slot of the mixer's and its generation, as a node's id is (decision
  34), which the program may copy, keep or drop, dropping it never stopping the voice. `Voice.none()` names none, as a
  program holds one before its first play. Only the mixer makes one that names a voice.
- **The mixer holds the voice's sound and its bus,** so the program may drop its own copies of the sound and the bus
  while it plays, their places staying held.
- **`update()` frees a voice whose playback ended:** its copy of the sound dropped, its voice node left, free for a
  play from that update on, and its slot free at its next generation, so its id names nothing from then on and never
  reaches the voice that takes the slot.
- **`playing(voice:)`** answers whether the voice is held: from its play until the update that frees it or its stop,
  and false for a voice freed or `Voice.none()`.
- **`startFrame(voice:)`** answers the frame the voice started on, on the context's clock (decision 111): its voice
  node's `startFrame()`, the first frame of the quantum the update that started it landed in, read by a later update. **A voice
  freed still answers it until its slot is freed again:** the mixer keeps, for each slot, the id of the voice last
  freed from it and its start, so a voice that ended, was stopped or was stolen in the update that read its start, or
  before any update read it, still answers. One stopped or stolen before its start was read answers from the update
  that reads it, the mixer holding a copy of its voice node until then, which no play starts again before its end is
  read, after its start. A slot freed waits longest before it serves again, so the start is kept as long as the
  mixer's capacity allows. A voice that went virtual and came back answers its first start, the one it came back with
  not counted. `None` before an update reads the start, for a voice never started, one waiting for a voice node or
  virtual from its play among them, for one whose slot was freed again, and for `Voice.none()`. A game reads where a play began from it,
  and `examples/sfx` replays its live run offline from it.
- **`position(voice:)`** answers where the voice reads in its variation's buffer, in seconds of the buffer's time
  (decision 113): real, its voice node's `playbackPosition()`, from the snapshot the last update took; virtual, or
  waiting for a voice node, its clock's at the context's frame the last update read (§ Virtual voices). `None` before
  an update reads its start or weighs it, and once it is freed, ended, stopped or stolen, its id naming nothing; for
  `Voice.none()`. Tested
  with the voices' cases, in a mixer of one voice: a voice played before the first update reads none, then 128 frames
  after it and 384 after three; none once stopped, and still with its slot serving the next play, which reads its own
  128; none once played through and freed by the update that read its end, and for a voice naming none (seen red
  against a stub answering none, its slot's part through the mutation it was written for).
- **`stop(voice:)` stops a voice with its sound's fade** (decisions 104, 107 and 121): its voice node's
  `stopWithFade(when: 0, fade:)`, so it fades from the quantum the stop lands in, then stops, a fade of 0 a cut. The
  voice is freed at once, its slot serving a new voice at its next generation, and its voice node plays out the fade,
  holding the voice's bus, free for a play once an update has read its end, so `fadeCapacity` is the voices fading at
  once past those playing.
  A voice not yet started, one waiting for a voice node among them, or virtual, is freed with no fade and no command. Its refusals change nothing: a voice that ended, was stopped or
  stolen, or names none is `VoiceGone`, never reaching a voice that took its slot; a full backlog is the graph's
  `TooManyCommands`.
- **`pause(voice:)` and `resume(voice:)` pause a voice at its sound's fade** (decision 113, AUD-49's step 3): its
  voice node's `pause(when: 0, fade:)` and `resume(when: 0, fade:)` (§ The buffer player), so it fades from the quantum the
  call lands in, a fade of 0 a cut, its playhead held while it is paused and read on from where it held, so nothing is
  heard twice. A paused voice keeps its slot: it still plays, and its variation's end never frees it while it holds. It
  keeps its voice node until an update has heard its pause, then goes virtual, its clock held where the node held, and
  resumed it comes back on a node started there, fading in on its gain over its sound's fade (§ Virtual voices). So it
  counts against its sound's limit and the mixer's kept voices, and a steal past them weighs it as heard, silent (§
  Limits and stealing), taking it before a voice heard of its priority, its resume then `VoiceGone`. A voice paused
  before the update that starts it takes no voice node and is not started until
  it is resumed, and then starts as a play does, from its variation's start at its full level, so nothing of it is heard faded; paused and
  resumed before that update, it starts there as if never paused. A stop ends it, paused or not. Its refusals change
  nothing, the voice weighed as before: `VoiceGone` as `stop`'s, and the graph's `TooManyCommands` with the backlog
  full.
- **Its pause, tested** with the voice pause cases, each red against stubs that took every call and did nothing, but
  the place's, which needs no code of the pause's:
  - a counting variation of 1,000 frames, its sound fading over 480, paused at 128: it fades there reading 129 to 608,
    holds to 1,024 still playing, past where it would have ended, gone virtual once its pause was heard, and resumed
    there comes back on a node started at its frame 608 at gain 0, so 1,024 is silent, fades in reading 610 at 1,025,
    reads 736 frames at 1,152 and plays to its end at 1,415, freed then (rewritten for decision 116);
  - a voice paused before its start is silent through three updates, with no start and its clock at 0 s (rewritten for
    decision 116), then resumed starts at 384 counting from 1 at its full level; one paused and resumed before its
    start starts at 0;
  - a paused voice holds its place: a sound of one voice that refuses a new one answers `TooManyVoices`, and a mixer
    of one voice to a play of a lower priority;
  - a steal takes a paused voice at 1 before a voice heard at 0.25, of one priority, and its resume is then
    `VoiceGone`; resumed, it weighs 1 again and the voice at 0.25 goes; at a sound's own limit by `Quietest` its newer
    voice paused goes before its older; and a voice paused before its start goes before a voice heard;
  - a pause refused with the backlog full leaves the voice heard, so a play at 1 takes the quieter, and a resume
    refused leaves it silent, so a play at 0.25 takes it;
  - `VoiceGone` for `Voice.none()`, a voice freed at its end with its slot serving another, and one stopped while
    paused; and with the backlog full a pause of a voice playing and a resume of one paused are `TooManyCommands`, the
    one playing on to 896 frames and the other held at 608, each taken with room after, the one resumed back from
    virtual reading 736 at 1,280 and 1,248 at 1,792 (rewritten for decision 116).
- **A play's refusals change nothing but its pick's draw** (§ The picks), **the voice given back,** in this order:
  - before anything is drawn, `playAt`'s emitter of another mixer is `InvalidAccess`, and `playAtPosition`'s position
    not finite `Range`;
  - a sound another mixer made is `InvalidAccess`, as Web Audio refuses another context's node;
  - a play inside its sound's cooldown is `TooSoon` (§ Cooldown), its pick not drawn;
  - with no room and no voice less important than the play to take, `TooManyVoices` (§ Limits and stealing);
  - a steal with no room in the backlog for the stolen voice's fade is `TooManyCommands`, the stolen voice playing
    on.

  A play takes no row, connection or parameter of the context's, so it answers none of the graph's refusals for them
  (decisions 119 and 121): what the graph can refuse is its start, at the update, above.

### Limits and stealing

**A play with no room steals** (decision 103), as FMOD's Core API steals and Unity virtualizes: never a higher priority
for a lower, then the quietest (RESEARCH.md § 23.3). Each detail was settled in AUD-30's first part:
- **A voice's importance:** its sound's priority first, a lower priority (a higher number) less important; then how loud
  it is heard, the quieter less important; then its play's order, the older less important. How loud it is heard is its
  level, its sound's gain at the volume its play drew, times its bus's weight, the sum of every path from its bus to the
  destination through its parents and its sends, as last set (§ Buses, § Sends), and no less than what its bus's keys
  lower (§ Keys), as FMOD's audibility counts its channel groups' and its sends'; and a placed voice's times the gain
  its sound's distance settings give at its distance from the listener (`distanceGain`), from where its emitter or its
  fixed place and the listener were last set (decision 110), as FMOD's Quietest takes "distance attenuation into
  consideration"; an unplaced voice is heard at the listener, at its level. It is read at each steal, so a level, an
  emitter or the listener changed since a play counts, and a master at 0 hears every voice at 0, so the oldest goes. A
  paused voice is heard at 0, from its pause's call until its resume's, started or not (decision 113). A play is weighed
  the same, through its sound's bus and, placed, where it is played.
- **A sound at its own limit,** `voiceLimit` above 0 with that many of its own voices playing, takes one of its own by
  its `StealRule`, whatever room the mixer has:
  - `Quietest`, the default: its least important voice, by the mixer's own rule within its one priority, when that is
    less important than the play, so a play drawn quieter than each of its voices is `TooManyVoices`;
  - `Oldest`: its oldest voice, however loud, so a play at its limit is never refused, as FMOD's Oldest and Unreal's
    StopOldest take theirs (RESEARCH.md § 23.3);
  - `RefuseNew`: none, so the play is `TooManyVoices`;
  - `Farthest`: its voice farthest from the listener, the oldest of those as far, as Unreal's StopFarthestThenOldest
    stops the farthest and, all as far, the oldest, and FMOD's Furthest stops "the event instance that is the furthest
    away from the listener"; each placed voice where its emitter or its place was last set, an unplaced one at the
    listener, the listener where it was set (decision 110). The play counts as `Quietest` weighs it: one farther than
    each of its voices is `TooManyVoices`, so a far play never takes a near voice's place, which neither peer's text
    says either way.
- **A full mixer,** every one of its `virtualCapacity` voices kept, real and virtual (§ Virtual voices), takes its
  least important voice, when that is less important than the play. A play less important than every voice, or as important as each, is `TooManyVoices`, so a
  lower priority never takes a higher one's voice.
- **Each play evicts the least important of the voices held and itself,** so the voices left are the most important,
  whatever order the frame's plays came in.
- **A stolen voice ends as a stop ends it:** one heard fades over its sound's fade from the quantum the steal lands in,
  its voice node playing out the fade and holding its bus, the one command a play can send; one not yet started, or
  virtual, is dropped unheard and takes none. A steal refused for its fade changes nothing. The play that stole it
  starts on another voice node, on time, while one of the mixer's is free, and waits for one otherwise (§ Voices).
- **The frame's starts go most important first,** so with room in the graph for fewer, the least important are those
  refused, and with voice nodes for fewer, those that wait (§ Voices).

### Virtual voices

**A mixer keeps more voices than it renders** (decisions 116 and 126, AUD-30's second part, step 3b), as FMOD's and
Unity's virtual voices do (RESEARCH.md § 24.1): `virtualCapacity`, 512 by default, of which at most `voiceCapacity` are
real, each on a voice node, and the rest virtual, a row and a clock alone, which render nothing. So a far-off bed, a
voice too quiet to hear and a paused voice cost no render, and none is lost at the count of the voices rendered.
- **Each update weighs every voice kept once,** before it starts any: its importance as a steal weighs it (§ Limits and
  stealing), its priority, then how loud it is heard, then its order, a real voice's loudness taken 3 dB louder, times
  10^(3/20); and a voice is eligible to be real only at −57 dB or more on that figure, 10^(−57/20). Of those eligible
  the `voiceCapacity` most important are chosen, a partial selection in a heap of `voiceCapacity` places, never a sort.
  So a real voice stays real down to −60 dB, a virtual one comes back only above −57 dB, and at the count a virtual
  voice takes a real one's place only heard 3 dB louder or of a higher priority, so two voices near one level do not
  trade places from update to update.
- **A paused voice is heard at 0 and chosen by none,** but one on its voice node keeps the node, and its place among the
  real voices, until an update hears its pause: its playhead read where the last update read it, the context's frame
  moved on, so the pause's fade is over (§ Voices). It then goes virtual, its clock held.
- **A real voice not chosen goes virtual:** its node fades out over its sound's fade from the quantum the update lands
  in, as a steal's fade does, and plays it out, free once an update reads its end (decision 121). The voice keeps its
  slot and its row, and its clock is set from its node's playhead as that update read it. A fade the graph refuses,
  with the backlog full, leaves it real, to go at the next update. A voice whose start no update has read yet stays
  real, its start landing after the frame it was started at, as a live run's play lands after its update's playhead:
  it goes at the first update that has read its playhead, so its clock is always set from a playhead read and counts
  from where its start landed.
- **A virtual voice's clock** counts where its playhead would be: its buffer's frame when it went virtual, moved on by
  its step a frame of the context's, two to the detune over 1,200 times its buffer's rate over the context's, as the
  engine's playhead steps at a playback rate of 1, clamped to 1,024; looping, wrapped into its loop as the engine wraps
  a playhead, its loop's times read as the engine reads them (§ The buffer player). It counts the frames at once where
  the engine adds a step a frame, so the two agree exactly for a step a power of two, and otherwise to a float64's
  rounding.
- **A one-shot whose clock passes its buffer's end while it is virtual ends,** freed by the update that counts it, its
  id naming nothing from then on, as a real one is freed by the update that reads its end.
- **A voice chosen on no voice node comes back:** it takes a node as a play does (§ Voices), and its playback starts at
  0, Web Audio's "now", at the offset its clock says, its node's gain set to 0 and ramped to its level over its sound's
  fade (`linearRampToValue`), all landing in the one flush. A play starts at its buffer's start at its level, with no
  fade. The frame's starts go most important first; with no node free, a voice coming back stays virtual, its clock
  moving on, and a play waits at its start, its clock held there (decision 121), so it is heard whole.
- **Each sound's `virtualReturn` says where its voices come back** (decision 126), Wwise's three returns and its kill,
  by the owner's names:
  - `Elapsed`, the default, where it would be had it played on, as above;
  - `FromStart`, from its buffer's start, as a play starts, with no fade in; its clock still counts while it is
    virtual, so a one-shot whose end passes then ends;
  - `Resume`, from where it went virtual, as a pause holds and a resume reads on: its clock held where its fade out
    leaves its playhead, the fade's frames counted as the engine counts a stop's, so nothing is heard twice, and it
    comes back fading in. A play past the real voices is held at its start, and comes back as a play. A one-shot of
    `Resume` does not end while it is virtual;
  - `Kill`, never kept virtual: a real voice not chosen is ended as a steal ends it, fading out over its sound's fade,
    and a play past the real voices is freed unheard by the update that weighs it, its id naming nothing from then
    on. A play chosen with no node free waits, as any play does.

  A paused voice keeps its place whatever its rule: it goes virtual once its pause is heard and comes back where it
  held. Resumed and not chosen, it is virtual by its rule from then, one of `Kill` freed.
- **What a virtual voice answers:** `isVirtual(voice:)`, Unity's name, is true for a voice kept on no voice node that
  an update has weighed, a play waiting for a node among them, and false for a play before its first update, a real
  voice and one freed. `playing(voice:)` is true for it; `position(voice:)` reads its clock; `startFrame(voice:)` its
  first start, or none if it never started; `stop(voice:)` frees it at once, with no fade and no command; `pause` holds
  its clock and `resume` runs it on from there; and a steal past `virtualCapacity` frees it unheard.
- **What it costs,** measured on 2026-12-22:
  - **memory:** each voice kept is a slot's id, its row, what it keeps of the voice last freed from it and two list
    places, 760 B natively, and the ranking's heap a pointer's width a real voice; so `examples/sfx`'s default mixer
    draws 407,696 B natively and 291,512 B on wasm32, where it drew 57,472 and 39,848 keeping 64, 16 B of it its two
    sounds' return rules;
  - **work** (on 2026-12-23, `.scratch/aud30-step3b/cost/`: a mixer of 64 real voices playing one looping sound at
    one level, counted under cachegrind at 200 and 400 updates of 128 frames offline, the difference over 200,
    natively at `--release` on Linux aarch64): with 64 voices, all real, an update executes 1,280,124 instructions,
    render and mixer, 12,666 more than before the virtual voices, the weighing's 198 a voice; with 512, 448 of them
    virtual, 1,757,096, each virtual voice 1,065, 26 of them its sound's return rule read, about a nineteenth of what
    a real one costs, in the heap's worst case, every voice weighed taking the place of the least chosen.
- **Tested** with the twenty-nine `virtual-voices` cases (`tests/src/virtual_tests.kama`). Of the nineteen of the
  voices themselves, ten were seen red against a stub that kept the count and answered no voice virtual, and nine
  written green and proved by mutation (§ Proved by mutation, The virtual voices): the heap's order, the clock's step,
  a fade out refused, a node's level after a fade in, a waiting play outranked, a comeback waiting for a node, a paused
  voice's place among the real voices, its pause heard only once the clock moves, and a voice held at its buffer's
  first frame. Of the nine of the
  return rules, six were seen red against a stub whose every sound answered `Elapsed`, two, a play of `Kill` waiting
  for a node and a paused voice whatever its rule, written green and proved by mutation, and one, a voice of
  `FromStart` back at the very next update, written for a mutation the first run did not catch (§ Proved by
  mutation, Each sound's return). One more was seen red against the code before it: a voice outranked before an
  update has read its start, which went virtual counting its clock from the frame it was started at:
  - a mixer keeps 512 voices by default, a `virtualCapacity` of `voiceCapacity` taken and one below it `NotSupported`;
  - in a mixer of 2 real voices a third play as loud is virtual, at 128 frames after its play, with no start; once a
    real voice is stopped it comes back at frame 512 at its buffer's frame 384, its first start then, heard so;
  - a voice heard below −60 dB goes virtual at any count, one at −59.2 dB staying real; it comes back only above
    −57 dB, not at −57.7; and a play heard at −57.7 dB starts virtual;
  - in a mixer of one real voice, a play 2.9 dB louder than the voice playing stays virtual, one 3.05 dB louder takes
    its place, and one quieter of a higher priority takes that one's;
  - in a mixer of 6 real voices, of 24 plays of one placed sound at 1 to 24 m, played in an order that takes the heap
    through its every move, the 6 nearest are real at the update that weighs them and at the next, and with the three
    nearest then paused, kept on their nodes, the same 6, the heap trimmed to the three places left;
  - a voice of a sound at a gain of 0.5 made virtual by a play of a higher priority fades out over its sound's 375
    frames beside the play, and once that play is stopped fades back in over the same to its level, sample for sample;
  - a voice whose bus drops below −60 dB with the backlog full, so its fade out is refused, stays real at that update
    and goes virtual at the next;
  - a ramp whose play's calls are held to frame 256, outranked by a play of a higher priority at the next update,
    before any update has read its start, stays real at that update, and by frame 1,024 is virtual at its frame 768,
    its clock counted from where its start landed, its start read as 256;
  - a voice that came back fading in leaves its node set to its level: a play of its sound again on that node, played
    out, is started with room for three commands, its level not set again;
  - a voice of a ramp looping its frames 750 to 1,500, made virtual at frame 256, answers its frame 1,298 at frame
    2,048 and comes back there, heard on as though it had never stopped;
  - a voice of a 24 kHz buffer answers its frame 1,024 at frame 2,048, virtual from 384, and a voice detuned by its
    sound's random pitch answers 2,048 times the step it was read at while real, to a nanosecond;
  - in a mixer of one voice node, a play chosen while the node plays out a stop's fade waits, held at its start, and
    outranked at 384 by a play of a higher priority is virtual from then, at its frame 640 at 1,024;
  - in a mixer of one voice node, a voice made virtual at 256 and chosen again at 1,024, once the play that took its
    place is stopped, waits while the node plays out the stop's fade, its clock moving on, at its frame 1,280 at 1,280;
  - a one-shot of 1,000 frames made virtual at 256 plays on unheard through the update ending at 896, and the one
    ending at 1,024 frees it;
  - a voice paused at 256 fades out as a pause alone, then goes virtual held at its frame 631, and resumed at 1,280
    comes back from there, fading in;
  - a ramp looping its 253 frames, paused at 384 over 375 frames, holds at its frame 0 and goes virtual there, and
    resumed at 1,280 comes back fading in, never as a play;
  - in a mixer of one real voice and one node spare, a voice of a higher priority paused at 256 keeps its node and its
    place while its pause fades, a quieter voice staying virtual, its node spare unused, until the pause is heard;
  - a voice paused at 256, with the render suspended at 512, stays real at two updates of that frame, and once the
    render goes on is heard and goes virtual at its frame 631;
  - in a mixer keeping 2 voices, one real, a play past both steals the virtual one with no fade, a play less important
    than every voice kept is `TooManyVoices`, and the real voice is heard alone throughout;
  - a virtual voice that started before it went virtual answers its first start; stopped, it is freed at once and
    still answers that start;
  - a sound's options come back from their elapsed time by default, and a sound answers the rule its options name;
  - a ramp of `FromStart` made virtual at 256 answers its frame 896 at 896, and comes back there from its frame 0 at its
    level, with no fade in, sample for sample;
  - a ramp of `FromStart` made virtual at 256, the play that outranked it stopped before the next update, comes back
    at that update, 384, a spare voice node free, from its frame 0 with no fade in, sample for sample;
  - a ramp of `Resume` made virtual at 256, fading over 375 frames, is held at its frame 631, and comes back at 896 from
    there, fading in, sample for sample;
  - past two real voices, one-shots of 1,000 frames of `Elapsed` and of `FromStart` end by 1,024, a ramp of `Resume`
    is held at its frame 0 and a looping ramp of `FromStart` plays on, and once the real voices are stopped at 1,152
    both come back from their start with no fade in, sample for sample;
  - a voice of `Kill` made virtual at 256 is freed, fading out as a steal does, two plays of `Kill` past the real
    voices are freed by their first update, and once the play of a higher priority is stopped nothing comes back;
  - in a mixer of one voice node, a play of `Kill` chosen while the node plays out a stop's fade waits, kept, and
    starts from its start once the node is at rest;
  - a ramp of `FromStart` that came back from its start at 896, paused at 1,024, goes virtual held at its frame 503,
    and resumed at 2,048 comes back from there, fading in, sample for sample;
  - a voice of `Kill` and a ramp of `FromStart`, paused at 256, go virtual held at their frame 631, and resumed at 1,280
    both come back from there, fading in, sample for sample.

### Buses

**A sound's voices are mixed through buses** (decisions 104 and 109), as FMOD's channel groups, Wwise's busses and
Godot's and Unity's mixer groups mix theirs (RESEARCH.md § 23.6):
- **`Bus.make(mixer:, parent:, options:)`** makes a bus under `parent`, the mixer's master or another bus of the
  mixer's, and returns `Result<Bus, AudioError>`: two `GainNode`s of the mixer's context, its input at 1 into its
  level, and its level into its parent's input (decision 129). A voice is heard at its own level times its bus's, times
  each parent's up to the master's.
- **The master is the mixer's own bus,** its input into its level into the destination, made at the mixer's make,
  which `master()` answers a copy of: every copy is the one master.
- **A bus is a counted resource** (decision 104): a copy shares it. A voice holds its bus while it plays, a bus its
  parent and a sound its bus, so the last of them dropped gives the bus's place back and drops its nodes. A voice's
  fade is playing: one stopped, stolen or gone virtual leaves its bus held by the voice node it played on until an
  update reads that node's end (decision 129, as amended on 2026-12-25), so a fade through a bus the program dropped
  is heard out through its effects, and the bus's place and effects come back then. A copy is one counted handle to
  what every copy shares, its two nodes and its chain among it: 8 bytes natively and 4 on wasm32.
- **Its effects sit between its input and its level** (decision 129), an `EffectChain` from one to the other: in order,
  lower-tier nodes the program makes on the mixer's context, such as a filter or a stereo panner, each hearing the
  bus's whole mix before its level, as a DAW's inserts do, so a child bus's mix passes each parent's effects and the
  master's carry every bus. `addEffect(node:)`, `insertEffect(node:, at:)`, `removeEffect(node:)` and `effectCount()`
  are the chain's `add`, `insert`, `remove` and `count`, with its refusals (§ `audio::EffectChain`). The bus rewires
  only the effect's two neighbours, so its voices and the buses under it are never touched. A bus's drop is its chain's,
  which cuts the path from its input to its level at once, so each effect is free for another bus; the chain holds back
  one command of the backlog's room from the bus's make, and one more for each effect.
- **A voice node wired into a bus does not hold it** (decision 119). A node stays wired into the bus's input its last
  voice played into until a play into another bus takes it. Once that bus is dropped, the first update that finds the
  node at rest cuts it from the bus, a fade through it heard out first, and the bus's node rows come back as any
  released node's do; a cut the graph refuses, with the backlog full, is tried again at the next update.
- **`BusOptions.make()`:** `gain`, a linear gain from 0, 1 by default; `smoothingTime`, the seconds a change of its
  level glides over, 0.01 by default (decision 109); and `meter`, an `Optional<MeterOptions>`, `None` by default
  (decision 132). A bus made at a level is heard at it from its first frame, with no glide: its level is set before its
  smoothing time. The master is made with `MixerOptions.master`, a bus's options too.
- **A bus meters its mix after its level when its options ask** (decision 132): `BusOptions.meter` makes an
  `audio::MeterNode` of those options on the mixer's context, wired between its level and its parent's input, or the
  destination for the master, after the fader and before its parent, where Godot and Wwise meter a bus: one row and one
  connection more, and nothing more held back for its chain's cut. `meter()` answers a copy of the node, to read and to
  set as any meter (§ `audio::MeterNode`), and `None` for a bus made without one. Its path runs through its meter, as
  through an effect, so a program that disconnects the meter cuts the bus from its parent. The bus holds its meter
  until its drop; a meter the program still holds after it reads its level's silence once the level is freed.
- **`gain()` and `setGain(gain:)`** read its level as last set and change it, the change gliding over its smoothing time
  by the lower tier's smoothed `setValue` (decision 108): a straight line from where its level has reached when the
  change lands, so a level set while its voices play, or set each frame, never steps (§ A change from now).
  `smoothingTime()` and `setSmoothingTime(smoothingTime:)` read and set it, 0 a step, from the next change on; a glide
  under way keeps its own. The master's is 10 ms too.
- **A sound's plays go to its bus:** the master until `Sound.setBus(bus:)` names another of its mixer's. Every copy of
  the sound shares it; later plays take it, and the voices playing keep theirs.
- **A voice is heard through its buses when a mixer steals** (decision 103; § Limits and stealing): its level times its
  bus's weight. A bus's weight is its level times its parent's weight, the master's its level alone, multiplied from the
  master down in float32, plus each of its sends' paths (§ Sends), and no less than what its keys lower (§ Keys); with
  no send it is its level times each parent's up to the master's. Each level as last set, read at each steal, times what
  its snapshots and its curves change it by as the last update worked them (§ Snapshots, § Game parameters).
- **Its state is drawn from the mixer's memory** (decision 36), one block, before its nodes are made, so a refusal for
  memory leaves the graph as it was; the master's is drawn at the mixer's make, with the mixer's own. The mixer holds
  at most `busCapacity` buses under the master at once; the master holds no place.
- **Its refusals change nothing,** in this order:
  - a gain or a smoothing time below 0, infinite or NaN, or a meter's time below 0 or not finite, is `Range`;
  - a parent of another mixer, `InvalidAccess`;
  - every bus the mixer declared held, `TooManyBuses`;
  - no room in the mixer's memory, `OutOfMemory`;
  - then the graph's: no room for its nodes, its meter's parameters, its set, its connections or the command its
    chain holds back (`TooManyNodes`, `TooManyParameters`, `TooManyCommands`, `TooManyConnections`), `OutOfMemory`
    with no room in the context's memory for its meter's state, and a smoothing time of more frames than it counts,
    `Range`, the nodes made for it dropped.
- **A set's refusals leave its level and its smoothing time as they were:** a gain below 0 or not finite is `Range`,
  and the graph's `TooManyCommands` or `TooManyEvents` with no room for the change; a smoothing time below 0, not finite
  or of more frames than the graph counts is the graph's `Range`.

### Sends

**A bus sends a copy of its mix into other buses at a level of its own** (decision 133), as FMOD's sends, Wwise's
auxiliary sends, Godot's bus sends and Unity's Send effects do (RESEARCH.md § 24.10): one reverb on a return bus that
every bus sends into, rather than one a bus.
- **`Bus.addSend(to:, options:)`** makes an `audio::sound::Send` into `to`, its return, and returns
  `Result<Send, AudioError>`: a `GainNode` of the mixer's context at the send's level, fed from the bus and into the
  return's input. Its place is after the bus's level by default, post-fader, so the bus's level moves the send with it,
  as a reverb should follow its bus down; `SendOptions.preFader` puts it after every effect and before the level, the
  bus's chain's tap at its end (§ `audio::EffectChain`), whatever effects come after.
- **`Bus.insertSend(to:, after:, options:)`** feeds one after `after`, one of the bus's effects, a tap there, through
  every add and insert around it, and from the place before that effect once it is removed.
- **`Bus.removeSend(send:)`** cuts its feed from the bus and lets the bus's hold of it go, `Result<Unit, AudioError>`.
  The send's node stays wired into its return while a copy of the send is held, and is dropped with the last.
  `sendCount()` counts a bus's sends.
- **`SendOptions.make()`:** `level`, a linear gain from 0, 1 by default; `smoothingTime`, 0.01 by default, the seconds a
  change of its level glides over (decision 109); and `preFader`, false by default. A send made at a level is heard at
  it from its first frame, with no glide.
- **`Send`:** `level()` and `setLevel(gain:)`, `smoothingTime()` and `setSmoothingTime(smoothingTime:)`, a bus's
  level's own (§ Buses): a straight line from where its level has reached when the change lands, 0 a step, from the
  next change on. `returnBus()` answers a copy of its return.
- **It is a counted resource** (decision 104): a copy shares it, its bus holds it until its removal or the bus's drop,
  and it holds its return, so a send or a return whose handle the program dropped is heard as one it kept. Its state is
  one block of its mixer's memory (decision 36).
- **What it takes of the graph:** a row and two connections, the feed into it and it into its return's input; one in
  the bus's chain, pre-fader or after an effect, holds one command of the backlog back for its cut at the chain's drop
  as any tap does, and one after the level holds none, its level's drop cutting it. A bus's drop lets each of its sends
  go, their rows and connections coming back as any released node's do.
- **A voice is weighed through its bus's sends** (decision 103, as amended on 2026-12-26), as FMOD's Core counts "the
  effect of any DSP sends and returns, including the send volume" and adds parallel paths: a bus's weight, which a
  voice's loudness is its level times (§ Limits and stealing), is the sum of every path from it to the destination, its
  dry path, its level times its parent's weight, plus each send's, the send's level times its return's weight, and
  times the bus's level for a send after it; a send before the level or after an effect is taken before it. Each is
  summed in float32 in the order the bus lists its sends, the newest first, read as last set, and worked once for each
  change of the mixer's mix, a bus's or a send's level set or a send added or removed, so a bus that many paths reach is
  worked once a change. A voice on a bus at 0 heard through a send is weighed by it, made real and heard.
- **No send closes a loop** (decision 133): a mix that reached itself through a send would be muted by the render as
  any cycle is (§ The graph), so the bus refuses it at the send instead, by walking what its return reaches, its
  parents and their sends, before anything is made.
- **Its refusals change nothing,** in this order:
  - a level or a smoothing time below 0, infinite or NaN, `Range`;
  - for `insertSend`, an `after` that is not one of the bus's effects, `InvalidAccess`;
  - a return of another mixer, `InvalidAccess`;
  - a return whose mix reaches this bus, itself, a bus under it, or one sending into it or into one of those, through
    its parents and their sends, `InvalidAccess`; a return its parent, a sibling or the master is taken;
  - no room in the mixer's memory for its state, `OutOfMemory`;
  - then the graph's, for its node, its connections and its commands (`TooManyNodes`, `TooManyCommands`,
    `TooManyConnections`), and a smoothing time of more frames than it counts, `Range`, the node made for it dropped.
  - Of `removeSend`: a send that is not the bus's, another bus's or one removed already, `InvalidAccess`; then, for a
    send after the level, whose cut nothing holds room back for, `TooManyCommands` with the backlog full.

### Keys

**A bus's mix lowers another's: a voice's bus the music's, the shots' the steps'** (decision 133), as FMOD Studio's
sidechain, Unity's Duck Volume with its Send, Godot's compressor `sidechain` and Unreal's key source do (RESEARCH.md §
24.10).
- **The program makes the compressor,** a `DynamicsCompressorNode` with `DynamicsCompressorOptions.key`, on the mixer's
  context, and adds it to the bus to lower, `music.addEffect(node: duck)`, anywhere among its effects.
- **`Bus.addKey(effect:, on:, options:)`** then sends this bus's mix into its key: `voice.addKey(effect: duck, on:
  music, options: SendOptions.make())` returns `Result<Send, AudioError>`. `options` are a send's: its level, its
  smoothing time, and its place, after this bus's level by default, so a voice turned down lowers the music less, or
  before it with `preFader`, so a voice's bus at 0 lowers it all the same.
- **A key is one of its bus's sends** (§ Sends): `sendCount()` counts it, `removeSend(send:)` takes it out, `level()`
  and `setLevel(gain:)` set how hard it drives the compressor, and `returnBus()` answers the bus it lowers, which it
  holds. It takes a row and two connections, and one before the level holds a command back.
- **Several buses may key one compressor,** and one bus several: what feeds a key is summed.
- **An effect a key feeds stays in its chain.** `removeEffect` of it is `InvalidState`, changing nothing, until its last
  key is removed or the bus that sent it dropped; so what a key reaches is always what its return reaches, and the walk
  that refuses a loop is right. A compressor whose keys are gone plays on, lowering nothing.
- **A key is never heard, so it adds nothing to what its bus is heard at; but a bus is weighed at no less than what its
  keys lower** (decision 103, as amended on 2026-12-27): its weight is the larger of the sum of its paths (§ Sends) and
  the loudest of its keys, each the weight of the bus it lowers times its level, and times this bus's level for a key
  after it, those two up to 1, since a key's level is how hard it drives a compressor and not how loud it is. A voice
  heard nowhere, on a bus at 0 keying the music before its level, would else weigh nothing, never be made real, and
  never lower the music.
- **Its refusals change nothing,** in this order:
  - a level or a smoothing time below 0, infinite or NaN, `Range`;
  - an `effect` that is not one of `on`'s, `InvalidAccess`;
  - an `effect` of one input, a compressor made without a key among them, `IndexSize`;
  - then a send's into `on` (§ Sends): another mixer's bus, or one whose mix reaches this bus, through its parents,
    their sends and their keys, `InvalidAccess`, and so a send that would close a loop through a key; `OutOfMemory`; and
    the graph's.

### Snapshots

**A set of level changes a game fades in and out together** (decision 133): the music down while someone speaks,
everything but the menu down while a game is paused, the shots up and the rest down in a fight. FMOD Studio's
snapshots, Unity's mixer snapshots, Unreal's sound mixes and Wwise's states are this (RESEARCH.md § 24.10).
- **`Snapshot.make(mixer:, options:)`** makes one, off and changing nothing, and returns `Result<Snapshot, AudioError>`.
  `SnapshotOptions.make()`: `fadeIn` and `fadeOut`, the seconds it takes from off to on and back, 0.2 by default, 0 a
  step; and `hold`, the seconds it stays on once its trigger is quiet, 0 by default.
- **`setBus(bus:, decibels:)` and `setSend(send:, decibels:)`** say what it changes each by while it is on, in dB, in
  place of what it changed it by before, 0 taking it out. A key's too, how hard it drives its compressor.
- **A change is a gain of its own after the level the program set** (§ `audio::GainNode`): a bus's is heard by its
  meter, its parent and its sends after the level, and not by those before it, as if the program had set the level so.
  The program's level stays as it set it, which `Bus.gain()` and `Send.level()` answer, and may be set, and glide, while
  a snapshot is heard: neither needs to know of the other.
- **Changes add, in dB.** A level named by several snapshots is changed by the sum of what each has faded to, whatever
  order they were made or started in; at most 120 dB either way, a gain a fade can leave, which it cannot leave 0.
- **It is on while it is started, or while its trigger sounds.** `start()` counts, so two parts of a game may start one
  without knowing of each other, and it stays on until `stop()` has been called as often; a `stop()` with none does
  nothing, and `stopAll()` ends every start. `setTrigger(bus:)` has a bus turn it on while a voice sounds on it or on a
  bus under it, one on a voice node, started and not paused, and for its `hold` after, through the gaps between lines;
  `clearTrigger()` takes that away. `starts()`, `isOn()` and `intensity()`, how far it is faded in from 0 to 1, answer
  as of the mixer's last update.
- **A fade is a straight line in dB over its whole time,** from where the last had reached: one stopped half-way in takes
  all of its `fadeOut` back. The mixer's update turns it on or off, after the frame's plays have started, so the music
  begins to fall in the same quantum the line it falls for begins in.
- **The audio side runs a fade whole.** A sum of straight lines is straight between any two of their ends, and its gain
  an exponential curve there; so when a snapshot turns, each level it names is sent its whole way to rest at once, a ramp
  from now to the first end of any fade that changes it and one after the last to each next (§ A change from now). A
  program whose frame stalls leaves every fade running, in place and by message, and a frame between two turns sends
  nothing.
- **A change set while it is heard glides there over 10 ms,** the package's one declick length (decision 109), straight
  to where its fades will have it by then; one set while it is off waits for its next start.
- **A way the graph has no room for,** the backlog or the pool of events full, is sent at the next update that has: from
  where the level has reached to where it would be 10 ms on, then as it would have been.
- **A voice is weighed by it** when a mixer chooses which are real and which to steal (§ Buses, § Virtual voices): each
  of its buses' and sends' levels times its change, as far as that had faded at the last update. So music a snapshot has
  taken below −57 dB gives its voice nodes back, and has them again once it is up.
- **It names its buses and its sends and keeps none:** one dropped takes its change with it, and a trigger dropped turns
  nothing on. A snapshot is a counted resource (decision 104), its copies sharing it, and its mixer keeps it until its
  last handle is dropped and it has faded out.
- **Its memory is the mixer's** (decision 36): a block for its state; one for its changes, for four, then a block of
  twice as many as it fills each; one for a bus or a send the first time a snapshot names it, kept until the bus or the
  send is dropped; and the mixer's list of them, in the same way. An update draws none. Of the graph it takes no row and
  no connection; of the pool of events, one for each level once a snapshot has changed it, and while it fades one more
  for each end of a fade ahead.
- **Its refusals change nothing:** a time below 0, not finite or of more frames than the graph counts, or a change not
  finite, `Range`; a bus, a send or a trigger of another mixer, `InvalidAccess`; and no room in the mixer's memory,
  `OutOfMemory`.

### Game parameters

**A value the game sets, and curves that turn it into levels** (decision 133): an engine's speed, a player's health, how
far a storm has come. FMOD Studio's parameters and automation, Wwise's RTPCs and Unreal's audio modulation are this
(RESEARCH.md § 24.11). A bus's level and a send's follow one, a sound's level and its pitch, and any parameter of an
effect's.
- **`GameParameter.make(mixer:, options:)`** makes one and returns `Result<GameParameter, AudioError>`.
  `GameParameterOptions.make()`: its range, `minimum` to `maximum`, 0 to 1 by default; `initial`, its value from its
  make, 0; and its seek speeds, `riseSpeed` and `fallSpeed`, in units of it a second, 0 by default.
- **`setValue(value:)`** sets it, one past its range the end it is past, FMOD's rule, and `value()` answers it. It moves
  there from the mixer's next update on, up at `riseSpeed` and down at `fallSpeed`, 0 for at once: a straight line on
  the audio side's clock from where it had reached, so it is the same however often the updates fall. `reached()` is
  where the last update found it. **`jumpTo(value:)`** passes the speed, FMOD's `ignoreseekspeed`, for a scene that
  starts over; a value set after it in the same frame is moved to from there.
- **A discrete one holds whole numbers alone,** `GameParameterOptions.discrete`, false by default, FMOD's discrete
  parameter: a fight's intensity of 0 to 3. A value set is the whole number nearest to it, a half the one above, then
  within its range, whose ends and `initial` must be whole. With a seek speed it steps through them, read at the whole
  number nearest to where it is on its way, so its curves move at a step alone; and an emitter's and a voice's own value
  of it does the same.
- **Its labels name its values, in data:** `GameParameter.fromRecord(mixer:, record:)` makes one as a
  `GameParameterRecord` defines it, `GameParameterOptions`' every field under its name and default and `labels`, a list
  of names. With labels it is discrete, from 0 to its last label, FMOD's labelled parameter, whatever range the record
  says, and starts at the one `initialLabel` names, else at `initial`. A program sets it by number, as its own enum
  casts to one, and `valueNamed(label:)` answers the number of a label its data names, its case counted, or none. So a
  surface is `asphalt`, `mud` or `snow` in a sound's record, wherever each stands among them (§ Sound records).
  - The record crosses by any std backend, every field optional, and is made in code by `make()` or `of(options:)`,
    `addLabel(label:)` and `startAt(label:)`; `options()` answers its options, and `labels()` and `labelAt(index:)` its
    labels. It writes `minimum`, `maximum`, `initial`, `initialLabel`, `riseSpeed`, `fallSpeed`, `discrete`, `labels`
    and `type`, by its name, in that order. Its name is the program's to keep, as a buffer's is.
- **`Bus.setGainCurve(parameter:, points:)` and `Send.setLevelCurve(parameter:, points:)`** have its level changed by a
  curve of it, in dB, in place of the curve by that parameter before, no points taking it out. A key's too, how hard it
  drives its compressor.
- **`Sound.setGainCurve(parameter:, points:)` and `Sound.setPitchCurve(parameter:, points:)`** have it change the level
  of every voice of the sound, in dB, and their pitch, in cents, added to a play's random pitch: those playing and those
  played later, each from its first frame, as an FMOD event's automation does its instances. The sound's copies share
  its curves, its `gain()` stays as made, and a voice is detuned at most 153,600 cents either way, Web Audio's range.
- **`Mixer.setParamCurve(param:, parameter:, points:)`** has it set an `AudioParam` of the mixer's context, an effect's
  cutoff or threshold most of all, a source's of the program's own or the listener's too, in the parameter's own unit.
  A level is changed by its curves and keeps what the program set; here the curves come to the value itself, FMOD's
  automation of an effect's property. The curves of several game parameters add, and a sum past the parameter's range is
  the end it is past; two that move one filter's cutoff in the ear's own steps have the second on its `detune`.
  - The first update after its first curve sets it there as `setValue` does, and each move after glides from now, over
    10 ms or over the parameter's own `smoothingTime` where that is longer.
  - The mixer holds no handle of its node, so an effect removed and dropped is let go with its curves, once the context
    has given its row back. A program that sets one itself is heard until its curves next move it, and one with no curve
    left stays where it is, the program's again.
- **An emitter and a voice may each hold a value of its own,** FMOD's local parameters, which the curves of a sound read
  in place of the mixer's: a voice's own, else its emitter's, else the mixer's. A bus's, a send's and an effect's read
  the mixer's alone. `Emitter.setParameter(parameter:, value:)` sets an emitter's, for each voice playing at it, one of
  a sound that is not placed too, and `Mixer.setParameter(voice:, parameter:, value:)` a voice's; `clearParameter` takes
  one out, so the next one out is read from the next update on; and `parameterValue` answers it as set, or none. The
  first set of one is there at once, there being nothing of its own to move from, and one set after moves there at the
  parameter's speeds. So an emitter given to another enemy is cleared, then set.
- **The mixer works eight out itself,** FMOD's automatic parameters, by `GameParameterOptions.type`, a `ParameterType`,
  `GameControlled` by default, the program's to set. A sound's curves read one as they read any other, and it is each
  voice's own, from where the voice's place and the listener were last set, and how fast each goes:
  - *`Distance`* is how far the voice is from the listener, in the program's own units, from 0. A curve by it is a
    sound's own falloff in place of a distance model's, or its engine deeper far away.
  - *`Direction`* is its angle around the listener, −180° to 180° on the plane of the listener's forward and its right,
    0 ahead, 90 on the right and −180 behind: the panner's own azimuth (§ Space: the panner and the listener), so a
    sound's curve and its pan never differ. A curve by it comes to one value at both ends, or steps as a voice passes
    behind, over its 10 ms.
  - *`Elevation`* is its angle from that plane, −90° to 90°, 90 straight above.
  - *`Speed`* is how fast the voice and the listener pass one another, the length of its velocity less the listener's,
    from 0, in the program's units a second: a car alongside at the listener's own speed is at 0.
  - *`SpeedAbsolute`* is how fast the voice itself goes, whatever the listener does: a car's engine or its tyres.
  - *`ConeAngle`*, *`Orientation`* and *`ListenerOrientation`* are which way each faces (decision 135): how far, from 0 to 180°,
    the listener is off the way the voice faces, the panner's own angle, by which a sound may be levelled or pitched in a curve
    of its own where a cone's straight line will not do; how far round to the right of the listener's forward, on the
    listener's plane, the voice faces, −180° to 180°, 0 the way the listener does; and how far round to the right of −Z, on the
    plane of X and Z, the listener faces, −180° to 180°, a compass's needle, wind that is louder facing it. FMOD's third is
    from its own +Z, forward where the left hand's rule holds. A voice facing no way has the first two at 0.
  - The program gives both velocities (§ Emitters and the listener), as FMOD's does, and the mixer works none from the
    moves, so a teleport is no burst of speed.
  - Each is 0 where it is undefined: at the listener, and a direction straight above or below it or with the
    listener's forward along its up. One past what a float32 holds is the most it does.
  - A voice at an emitter follows it, its velocity too, and holds both as last set once the emitter is dropped; one
    played at a position stays there and stands still; and one played at neither is at the listener and goes with it, so
    its `Speed` is 0 and its `SpeedAbsolute` the listener's, wind in the ears of whoever runs. A sound that is not
    placed reads its place all the same, FMOD's event with such a parameter and no spatializer: music that fades as the
    player walks away and is never panned.
  - A voice has it from its first frame and is weighed by it, at its play and at every update, and its curves are read
    again only where it, by its emitter, or the listener moved, turned or went at another velocity.
    `Mixer.parameterValue(voice:, parameter:)` answers it, FMOD's `finalvalue`; the parameter's own `value()` and
    `reached()` stay 0.
  - It has the range above and no other, starts nowhere and moves at once, so its options and its record say its type
    and nothing else: a range, an `initial`, a speed, whole numbers or labels are `NotSupported`. A curve holds what its
    ends come to past them, so no range is missed. A set of one, the mixer's, an emitter's or a voice's, is
    `InvalidState`, and so is its curve on a bus, a send or an effect's parameter, which no one voice feeds.
- **A curve goes through its points,** each `CurvePoint.of(at:, to:)`: with the parameter at `at` it comes to `to`.
  Between two it is a straight line, or bent as the first of them says, and past the first and the last it is what they
  come to. Of two at one value it is the first's below it and the second's from it on, a step.
  - *A stretch bends by its point's `bend`,* `CurvePoint.bent(at:, to:, bend:)`, from -1 to 1, 0 a straight line:
    halfway along the stretch the curve has come (1 + `bend`) / 2 of its way, so above 0 it moves most at first and
    below 0 most at its end. At 1 it is at the next point just past its own, and at -1 it holds its own until the next.
    At `t` of the way along it has come `t (1 + bend) / (1 - bend (1 - 2 t))`, one shape for every curve, a hyperbola,
    where Wwise names one of nine. A last point's bends nothing, nor does one of a step.
  - A falloff takes few points: a level falling 6 dB each time the distance doubles, from 1 m to 10, is one stretch bent
    0.52 to within 2 % of its fall.
- **It changes the level and does not set it,** as a snapshot does (§ Snapshots) and by the same gain: `Bus.gain()` and
  `Send.level()` stay as the program set them, and may be set, and glide, while a curve drives them. The curves of a
  level and its snapshots' changes add in dB, at most 120 dB either way.
- **A change glides there over 10 ms,** the package's one declick length (decision 109), from where the level had
  reached, so one read each frame never steps; inside a snapshot's fade it glides to where the fade will have the level
  by then. A bus or a send made since the last update is heard changed from its first frame, by a curve and by a
  snapshot already on. What the graph has no room for is sent at the next update that has, as a snapshot's is. A
  voice's level and its pitch glide so on its voice node, and one fading in, back from virtual (§ Virtual voices), goes
  on to its new level over what is left of its fade.
- **A voice is weighed by it** (§ Buses, § Virtual voices): the parameters move and the curves are read before an update
  weighs its voices, so a level driven below −57 dB gives its voice nodes back in that update. A voice's loudness is
  worked with its sound's curves, at its play and at every update, and virtual, its clock moves at the pitch they give
  it, so it comes back where it would have been.
- **An update visits a parameter while one is on its way or was set,** and reads the curves of those that moved alone;
  with none, it visits none. A voice's are read where the update weighs it, when one of its sound's was set or a value
  one of them reads moved, its distance, its angles and its speeds where it or the listener did.
- **A parameter is a counted resource** (decision 104): its copies share it, and a curve holds it, so one whose handle
  the program dropped goes on to the value last set and stays there. A curve is held by the bus or the send it drives
  and goes with it.
- **Its memory is the mixer's** (decision 36): a block for its state, one for its labels where it has any, each its text
  and 4 bytes, and one for a curve's points; the bus's or the send's level's, a snapshot's own (§ Snapshots); its list
  of curves and the mixer's lists of the parameters and of the levels they drive, each a block for four, then one of
  twice as many as it fills each. A sound's curves of its level, those of its pitch, and an emitter's own values are
  such lists too, each drawn at its first set. The voices' own are one list of the mixer's, of those that hold any, so a
  voice that holds none costs the mixer its place in it alone, 4 bytes. An own value holds no parameter, so one the
  program and every curve let go goes. An effect's driven parameters are one list of the mixer's, with a list of its
  curves each, which the `Mixer` holds and not the state its parts share: a curve holds its parameter, which holds that
  state, so a list there would keep the mixer's memory and its context for good. An update draws none. Of the graph it
  takes no row and no connection, and of the pool of events one for a level once it has been changed.
- **Its refusals change nothing:** a range, a value or a speed not finite, a minimum above the maximum, an initial value
  outside them, one of the three not whole of a discrete one, a speed below 0, a point not finite, one whose `at` is
  below the one's before it or one whose `bend` is outside -1 to 1, `Range`; a label empty or there twice,
  `NotSupported`, and an `initialLabel` not among them, `NotFound`, each before the rest; a parameter of another mixer
  and an `AudioParam` of another context, `InvalidAccess`; one its node sets, a compressor's automatic `makeupGain`,
  `InvalidState`; a voice that is over, `VoiceGone`; and no room in the mixer's memory, `OutOfMemory`.

### Emitters and the listener

**A placed sound is heard where it is played** (decisions 104, 110 and 119), each voice placed by its own voice node,
by the lower tier's panner's law (§ A voice in one node, § Space: the panner and the listener), as FMOD's and Wwise's
voices are spatialized each their own;
and the mixer moves the context's listener, as FMOD Studio's `setListenerAttributes` and miniaudio's engine move theirs
(RESEARCH.md § 23.7):
- **`Emitter.make(mixer:, options:)`** makes an emitter, a place sounds are played from, and returns
  `Result<Emitter, AudioError>`. `EmitterOptions.make()`: `positionX`, `positionY` and `positionZ`, 0 by default;
  `orientationX`, `orientationY` and `orientationZ`, which way it faces, 0, 0, 0 by default for no way; `occlusionGain`,
  `occlusionFrequency` and `occlusionTime`, what stands between it and the listener, 1, 20,000 and 0.1 by default for nothing;
  `headRelative`, whether it is fixed to the listener's head, false by default, and `listenerMask`, which listeners hear what is
  placed at it, every one by default (Several listeners, below), both for as long as it lasts; and
  `smoothingTime`, the seconds a move of its voices glides over, 0.01 by default (decision 110, as decision 109's for a
  bus's level).
- **An emitter is a counted resource** (decision 104): a copy shares it, and its last drop gives its place back at
  once. A voice playing at it does not hold it.
- **Its state is drawn from the mixer's memory** (decision 36), two blocks: where it is, which its voices share, then
  what its copies share, which holds the mixer's place from its make to its last drop. The mixer holds at most
  `emitterCapacity` emitters at once.
- **`positionX()`, `positionY()` and `positionZ()`** read where it was last set, and `setPosition(x:, y:, z:)` sets it;
  `smoothingTime()` and `setSmoothingTime(smoothingTime:)` read and set its smoothing time, 0 a step, from its next move
  on, a glide under way keeping its own. Each is kept on the program's side and sends nothing.
- **`setOrientation(x:, y:, z:)`** sets which way the emitter faces (decision 135), a direction of any length, 0, 0, 0 for no
  way, `Range` for one not finite; `orientationX()`, `orientationY()` and `orientationZ()` read it. A sound with a cone is heard
  by it, and so do the curves by a voice's `ConeAngle` and `Orientation`. An emitter faces no way until it is told, where Web
  Audio's panner faces 1, 0, 0, so a sound given a cone whose emitter nobody turned is heard whole, not by a way nobody chose.
- **`setOcclusion(gain:, frequency:)`** says what stands between the emitter and the listener (decision 135): the level through
  it, from 0 to 1, and the cutoff in Hz of its low-pass, 1 and 20,000 for nothing. Finding the wall is the program's, by its own
  ray casts, as FMOD Core's occlusion factors are; a door closing is a level and a cutoff that fall. Every placed voice at it is heard
  through both, whatever its sound, from the mixer's next `update()`, gliding over `occlusionTime()`, 0.1 s by default, which
  `setOcclusionTime(occlusionTime:)` sets, and a play begins through what is set then (§ A voice in one node, What muffles it).
  `occlusionGain()` and `occlusionFrequency()` read them. One the graph refuses, with the backlog full, is tried again at the
  next update. It muffles what the voice's bus sends on too, so an obstruction of the direct sound alone, its room still heard,
  is not said yet.
- **`setVelocity(x:, y:, z:)`** sets how fast the emitter goes and which way, in the program's units a second, 0 until
  set and held until set again, so one that stops is set to 0; `velocityX()`, `velocityY()` and `velocityZ()` read it.
  It moves nothing, its place being what `setPosition` says, and is read by a curve by its voices' speed (§ Game
  parameters) and by how their pitch bends (below). A program with physics sets both each frame.
- **`playAt(sound:, emitter:)`** plays a placed sound where the emitter is: its voice node set there, with the
  sound's distance settings, by the update that starts it, where the emitter was last set then, and following the
  emitter as it moves. **`playAtPosition(sound:, x:, y:, z:)`** plays it at a fixed place, its voice node never moved.
  Each plays an unplaced sound unplaced, and `play(sound:)` plays a placed one unplaced, as Unreal's `PlaySound2D`
  does, so a sound's own setting says whether it is ever placed.
- **The mixer's `update()` moves each voice at an emitter** to where the emitter was last set, before the context's
  update: each coordinate that moved, by its voice node's parameter's smoothed `setValue` (decision 108) over the emitter's
  smoothing time, so an emitter moved each frame glides there and never steps, and one set to 0 steps. A voice of a sound with
  a cone is turned so too, to which way its emitter faces, and one of a sound with none is sent no turn. A move the graph
  refuses, with the backlog full, is tried again at the next update.
- **A voice at an emitter dropped holds where it was last set,** a move set before the drop included: the emitter's
  place outlives it while a voice plays at it, moved by nothing.
- **The listener is the mixer's to move** (decision 110): `setListenerPosition(x:, y:, z:)` and
  `setListenerOrientation(forwardX:, forwardY:, forwardZ:, upX:, upY:, upZ:)`, Web Audio's nine values, are kept as set
  and moved by the next `update()`, before the context's, with the emitters' moves, each value that moved gliding over
  the listener's smoothing time, `listenerSmoothingTime()`, 0.01 by default, which `setListenerSmoothingTime(smoothingTime:)`
  sets from its next move on, 0 a step; one the graph refuses is tried again at the next update.
  `listenerPositionX()` to `listenerUpZ()` read them as set.
  Its velocity is set and read so too, `setListenerVelocity(x:, y:, z:)` and `listenerVelocityX()` to
  `listenerVelocityZ()`, 0 until set, and sends the context nothing.
- **Several listeners** (decision 138), for a split screen, or a camera that crosses to another:
  - **`listenerAt(index:)`** answers a `Listener`, one of as many as the mixer's context declares in its `listenerCapacity`, 1 by
    default and at most 8, and none past them. It is a counted handle, its copies naming the same listener, and the mixer's own
    setters are the first's. Each has the setters and getters above, `setPosition`, `setOrientation`, `setVelocity` and
    `setSmoothingTime`, with `index()`, the bit of a mask that names it.
  - **`setWeight(weight:)`** says how much is heard by it, 0 to 1: 1 for the first at the mixer's make and 0 for each other, so
    one joins as it is given one. It glides there over the listener's smoothing time, so one that joins fades in, and one
    weight taken to 0 as another goes to 1 crosses from one camera to the other. What the mixer works follows it at each
    update; and a voice counts as loud as by where the weight is or where it goes, whichever is more, so none goes virtual
    while it is still heard, nor comes back only once its listener has.
  - **A placed voice is heard as its node is** (§ A voice in one node, Who hears it): as loud as for the nearest, and placed for
    each within range. What the mixer works is the nearest's as well, and the next's for what the nearest's weight leaves: how
    loud a steal and a virtual voice count it, `Farthest`'s distance, each built-in parameter, an angle that goes round by the
    short way, and its Doppler shift.
  - **An emitter's `listenerMask`** says who hears it: bit 0 the first. A sound for one player alone is at an emitter of that
    player's. With no listener of any weight in it, it is silent, and its parameters are the first's it names.
  - **An emitter that is `headRelative`** has its position, its orientation and its velocity measured from the head, +x to the
    right, +y up and −z ahead, so what is played at it stays put as the player turns and runs: its built-in parameters and its
    bend are from there. `SpeedAbsolute` alone adds the listener's own velocity, and `ListenerOrientation` is the listener's.
  - **A voice at a position is in the world, for every listener,** and one played nowhere, or of a sound not placed, is heard
    whole whatever they weigh.
- **Its record of each listener starts where the context's is** at the mixer's make, each parameter's `value()`, and
  the mixer sends the listener nothing until one of its values is set apart from it, so what a program scheduled on the
  context's listener before plays on. The context's `AudioListener` stays the lower tier's, for a program's own panners:
  a program with a mixer moves the listener through the mixer, as FMOD Core's page tells a Studio program, and one
  moved through the context's own parameters moves what is heard but not the mixer's record.
- **How a pitch bends** (decision 137), the Doppler effect, for a placed voice whose sound's `dopplerFactor` is above 0:
  - **By how much:** times (1 − k·vl) / (1 − k·vs), OpenAL's rule, `vs` and `vl` the parts of the voice's velocity and of the
    listener's along the line from it to the listener, and `k` its factor over 343.3 metres a second, Web Audio's and OpenAL's
    speed of sound, in the mixer's `unitsPerMetre`. A car at 30 m/s is 1.58 semitones up as it comes and 1.45 down as it goes.
    Held to three octaves either way, Godot's, so one at the speed of sound or past it divides by nothing.
  - **By velocities the program sets,** never by how far a place moved: a program that sets none hears none, and a voice set
    down elsewhere does not shriek. A voice at a position has none of its own. At the listener's own place there is no line,
    and no bend; nor where the two go alike along it, to the bit.
  - **Over its pitch and its curves',** as its `detune`, which `playbackRate` and `detune` read once a quantum, as Web Audio's
    do. A voice starts at its bent pitch from its first frame, and a virtual voice's clock runs at it.
  - **Aimed ahead.** Each `update()` sends the pitch toward where the two will be at the next, then at the one after, each
    going on as it goes, by two ramps that meet: so it moves along the bend, not in a step a frame, and one late frame does
    not stop it. How far off the next is, is how far the last two were apart, from 10 ms to 50. Nothing is sent while nothing
    is set anew, but once more when what was aimed at is reached: a voice left where it was comes to rest at the bend of where
    it is.
  - **Aimed by when it lands,** as `landing()` says, so a device's bursts are not heard in it.
  - **How smooth that is,** as the phase of a 1 kHz tone off the bend's own sum, in decibels of a radian, once what is slower
    than two updates is taken from it; and the most the playhead was off it, in frames:

    | 30 m/s passing 3 m off | aimed | a glide of 10 ms to where it is |
    |---|---|---|
    | offline, 60 updates a second | −53.9, 1.3 frames | −28.9, 112 |
    | the same, uneven by up to a sixth | −50.8, 1.7 | −28.7, 114 |
    | the same, 30 a second, uneven by a quarter | −31.6, 5.3 | −12.0, 189 |
    | a device in bursts of 512, 60 a second | −49.7, 4.0 | |
    | the same, bursts of 1,024, uneven by a fifth | −50.3, 5.0 | |

    Aimed with no word of when it lands, the last two are −33.0 and −28.2.
- **A placed voice is weighed where it is, by which way it faces and by the level through what stands before it** when a mixer
  steals (§ Limits and stealing): its distance's gain, its cone's and its occlusion's count, not its cutoff,
  in how loud it is heard, and `StealRule::Farthest` takes a sound's farthest, each from where its emitter or its place
  and the listener were last set, so a move counts from the call that sets it, before an update sends it, and a voice
  at an emitter dropped is weighed where the emitter was last set.
- **Their refusals change nothing:**
  - an emitter's position, at its make or a move, a play's, a listener's position or orientation, or a velocity of
    either, infinite or NaN, is `Range`, and a listener's weight outside 0 to 1;
  - an emitter's or the listener's smoothing time below 0, infinite, NaN or of 2^51 frames or more at the context's
    rate, which the graph's `setSmoothingTime` refuses, is `Range`;
  - an occlusion's level outside 0 to 1, its cutoff not above 0 or not finite, or its time as a smoothing time's, at a make or a
    set, is `Range`;
  - an emitter of another mixer at `playAt` is `InvalidAccess`;
  - every emitter the mixer declared held is `TooManyEmitters`, and no room in its memory `OutOfMemory`, the place
    given back.

### Levels

**A level is a linear gain** (decision 104), as the graph's `GainNode` is, 1 unchanged and 0 silence:
`gainOf(decibels:)` is 10^(dB/20), and `decibelsOf(gain:)` 20·log10 of the gain, so 0 dB is a gain of 1 and a gain of
0 minus infinity dB. Each computes in float64 from a float32 and answers a float32.

### Tested

`tests/src/mixer_tests.kama`, the `mixer` cases, 5 of them, each seen red against a stub first (the API's types with
none of its behavior), then proved by mutation (§ Proved by mutation, The mixer):
- 0 dB is a gain of 1, −20 dB 0.1, 20 dB 10 and −6 dB 0.5011872; minus infinity dB a gain of 0; a gain of 1 is 0 dB,
  0.1 −20, 10 20, 0.5 −6.0206, and 0 minus infinity; −9 dB there and back;
- a mixer of one voice, the fewest, owns an offline context: one update moves its time by one update's frames, and a
  constant the program wires on its context renders through four of the mixer's updates;
- a default mixer's master, its input and its level (decision 129), and its 80 voice nodes hold a context's 82 rows,
  a node beside them `TooManyNodes`, and of a context of 83 rows its 82 connections, a connection beside them
  `TooManyConnections`;
- a `voiceCapacity` of 0 or −1 is `NotSupported`, the context handed back with its rows still free; with one of a
  context's 82 rows held by the program's gain the make is `TooManyNodes`, the master's two nodes and 79 voice nodes
  made before it; and with one of its 82 connections held, `TooManyConnections`, its message the error's, each context handed
  back where it was;
- a mixer owns a real-time context too, one of four voices and two voice nodes more: its update moves the playhead to
  the quanta the device rendered, and its master's two nodes and its six voice nodes hold the context's eight rows.

The three of its rows were written again for the pool (decisions 119 and 121), each seen red against the mixer that
made a play's nodes at the play.

`tests/src/mixer_rest_tests.kama`, the `mixer rest` cases, 2 of them (AUD-53), each read through the package's seams:
the voices, freed voices and voice nodes the last update visited, and the oracle, what the lists and the tables they
stand for disagree on. The first was seen red on the walks over every slot and node, an update before any play
visiting 36 at 8 voices and 2,052 at 512; the second was written with the lists, and both are proved by mutation
(§ Proved by mutation):
- the same scene at 8 voices and at 512, each with 4 voice nodes more: two updates before any play, three plays of a
  long sound and one of a short one played on for six, the three stopped and twelve more, each update visiting the
  same at both, and none before the plays or at the last two;
- 40 seeded runs of 300 random steps, a mixer of 6 voices, 16 kept, and 2 voice nodes more, so that voices go
  virtual and come back and a play past the 16 steals (decision 116): plays of four sounds, one limited to
  two voices stealing its oldest, one placed and one cut at its stop, unplaced, at an emitter and at a place; stops,
  pauses and resumes of the voices held; the emitter's moves; the render suspended at its next quantum or resumed, so
  that updates pass with a start unread and a slot is played and freed again before one is read; and updates, each
  step leaving every list holding what its table has with work and its members and places agreeing; then, every voice
  played stopped, those whose handle the run dropped too, as a voice paused is now kept virtual rather than stolen,
  and 40 updates run, each after a resume, an update visits nothing.

`tests/src/sound_tests.kama`, the `sound` cases, 5 of them. Four were seen red against a stub first, a sound always
refused and a mixer drawing nothing from its options' memory; two of them were then sharpened, a variation's copy and
the budget swept byte by byte, and the fifth written, each proved by mutation (§ Proved by mutation, The sound):
- a variation copied keeps its weight, 2.5, and its buffer's 64 frames; the options' defaults are gain 1, priority 128
  and fade 0.01, and a sound of three variations answers 3 and its options; one of gain 0.25, priority 0 and fade 0, the
  least of each, answers them; a priority of 256, the most, with a weight of 0 before a 3 is taken, and so is a 3
  before a 0; weights all 0 are `NotSupported`;
- in a mixer of one sound, no variations are `NotSupported`; a weight of −1, NaN, infinity or minus infinity beside a
  1, and the same as the gain or the fade, `Range`; a priority of −1 or 257 `Range`; and the mixer's one sound is then
  taken;
- two variations whose buffers the counted allocator draws: the program's list dropped, their blocks stay drawn, and
  with a copy of the sound kept past the first's drop; the last drop gives every block back;
- in a mixer of two, a third sound is `TooManySounds`; a copy of the first keeps its place past the first's drop; the
  second's drop gives its place to a new sound, after which one more is `TooManySounds`;
- a `soundCapacity` of 0 is `NotSupported`, the context handed back; a mixer whose memory has no room is `OutOfMemory`,
  no block left drawn, the context handed back; and in a counted mixer of one sound, every budget from what the mixer
  drew to a sound's, byte by byte, for a sound picked at random and for one that shuffles: each make short of it
  `OutOfMemory` with no block left drawn, and the make that fits taken, so no refusal kept the mixer's one place. The
  first draws two blocks, its variations and its state, and one of its makes at least was refused after its first; the
  second draws three, its round's marks between them, and was refused after each of its first two (step 4a).

`tests/src/voice_tests.kama`, the `voice` cases, 14 of them. Six were seen red against a stub first, a play always
refused and a mixer drawing no voice tables; then `plays` was sharpened with a variation longer than two updates,
`refusedPlays` with a row for the source alone and `voiceMemory` with a refusal after the second draw, and
`firstHeard` was written, a stopgap the picks replaced (§ The picks); three of the stop's were seen red against a stub taking every stop, then two sharpened with
a stale voice's stop after its slot was taken again, and the fourth, a stopped voice's copy of its sound dropped, was
written after a mutation keeping the stopped voice's row went uncaught, and seen red against it. With the start moved
to the update and the stealing (§ Limits and stealing), `stoppedUnheard` was written and `refusedPlays` made to read
the buffer's refusal at the update, both seen red against a stub that started a voice at its play, and `frees` now
plays a quieter sound where the mixer is full. `startsReported` was seen red against a stub answering none, then
sharpened with a new voice in a stopped one's slot (decision 111); then made to the rule that a voice freed answers
until its slot is freed again, and `startsAtTheirEnd` and `startsOfStopped` written, the three seen red against the
mixer that answered none for every voice freed. For the pool (decisions 119 and 121) `refusedPlays` was written
again, its plays in a full context taken where a play's nodes were refused, and seen red against the mixer that made
them at the play. Each was proved by mutation (§ Proved by mutation, The voices, A stop's fade, The voices' limits):
- a sound of 300 frames of 0.5 at gain 0.5 is heard at 0.25 from frame 0 to 300 and silent after, its voice playing
  after its play and after the updates to frames 128 and 256, and freed four updates in;
- a sound of a variation weighted 0 before one weighted 3 plays the second;
- in a mixer of one voice, a second play at half the first's gain is `TooManyVoices`, the first playing on; the update
  that reads its end frees it, a play then taken, playing, and the freed voice's id answering not playing, its slot
  reused;
- in a mixer of one sound, a play's copy of the sound held with the program's dropped: another sound is
  `TooManySounds` until the update that frees the voice, and the voice heard;
- with the context's one buffer held by a voice of 2,048 frames, a second voice's play is taken and its start refused
  at the update, the voice gone after it and the first playing on; a play then takes its slot, and is gone after its
  update the same way; in a context of no row past the mixer's, a node beside them is `TooManyNodes`, a sound of
  another mixer is `InvalidAccess`, and two plays of 256 frames of 0.5 at gain 0.5 are each taken, playing after
  their update and heard together, 0.5 from frame 0 to 256: a play makes no node;
- for a mixer of 1 voice and one of 64, every budget from 0 to what its make draws: each make short of it
  `OutOfMemory`, no block left drawn and the context handed back, some refused after its first two draws, its state's
  and its ids', so its rows are drawn there too; the mixer's drop gives every block back; and the mixer of 64 draws
  more;
- in a mixer of one voice, a sound of 0.5 at gain 0.5 stopped once frames 0 to 128 are rendered is 0.25 to 128, then
  fades over its sound's 10 ms, 480 frames, 0.25 times the float32 of (480 − k) / 480, then silence; the voice is not
  playing after its stop, a second stop is `VoiceGone`, a play then takes its slot, and a stop on the stopped voice is
  `VoiceGone` again, the new voice playing on;
- the same with a fade of 0: 0.25 to frame 128, silence from it;
- in a mixer of one sound, a play's copy of the sound held with the program's dropped: another sound is
  `TooManySounds` while the voice plays, and taken once its stop is, the stopped voice holding no copy;
- in a mixer of one voice, a stop on `Voice.none()` is `VoiceGone`; a voice freed at its end is `VoiceGone`, also once
  a new voice has taken its slot, which plays on; with that voice started and the backlog filled by constants, a stop
  is `TooManyCommands`, the voice playing on through the next update, and then a stop is taken, the voice no longer
  playing;
- a voice of 256 frames of 0.5 stopped in the frame of its play, before the update that starts it, is taken and not
  playing at once, and the render is silent from frame 0 to 256;
- in a mixer of two voices, each voice reads the frame its source started on (decision 111): none before an update, 0
  for a play before the first, 384 for one after three, the first still 0; the first, stopped, still 0, and still 0
  once a third play takes its slot and reads 512; once the third is stopped, the first none, its slot freed again, and
  the second still 384; none for `Voice.none()`, and none for a voice of a mixer of four voices in a slot past this
  mixer's two;
- in a mixer of two voices, a sound of 64 frames played before the first update starts at 0 and ends in its quantum,
  so that update frees it, and it answers 0; the next play, in the other slot, answers 128 the same way, and the first
  still 0;
- on a device run by hand, a play the first update starts, stopped before the device runs, answers none, and none at
  an update before the device runs, which keeps its start to read; then 0 once the device has played its first
  quantum and an update read it; a second play, stopped before an update started it,
  answers none throughout; and once the first's fade has played out, the context holds as many rows as before the
  plays, the copy of its source let go.

`tests/src/variation_tests.kama`, the `variations` cases, 12 of them. Nine were seen red against a stub that took the
first variation weighted above 0 whatever the rule and kept nothing (step 4a), and three against one that kept a random
pitch and volume and drew neither (step 4b), the range case then sharpened with a loud and a quiet gain, and the first
moved from a gain of 0.5 to 0.3 once a mutation was missed there; each was proved by mutation (§ Proved by mutation,
The picks, A play's pitch and volume).
Each play is heard alone in its update's quantum, a test's variation k 64 frames of (k + 1) / 16, so the level heard
names it; what is due is the rules of § The picks written again in the tests, apart from the package's code, on std's
`Rng` at the mixer's seed:
- by default, a sound of weights 1, 2, 0, 3 and 4 at seed 42 plays 300 as due, none twice running, the weight of 0
  never heard and every other heard;
- `Random` of weights 1 and 3 at seed 7 plays 2,000 as due, the second 1,440 to 1,560 times, some twice running;
- `Shuffle` of weights 2, 0, 1, 1 and 3 at seed 11 plays 160 as due, none twice running, each round of four playing
  each variation weighted above 0 once;
- `Sequential` of weights 1, 0, 2 and 1 plays 0, 2, 3, 0, 2, 3, 0, 2, 3;
- a sequential sound of three and its copy, played in turn, play 0, 1, 2, 0;
- at seed 5, a sound of four plays 60 as due alone, each between a play with no choice: of a sound of one variation
  heard by `RandomNoRepeat`, by `Random`, and of a sequential sound of two;
- at seed 3, a sound limited to one voice that refuses a new one, a second play refused in its first play's frame: by
  `RandomNoRepeat` of two the next play taken is the other variation, and by `Shuffle` of three the round the refused
  play was among plays each once, each play as due with the refused play's draw spent;
- two mixers of seed 99 pick the same 64 plays of eight variations weighted alike, as due, and one of seed 100 others;
- a mixer's seed is none by default, and two mixers given none pick 64 plays of eight apart;
- at seed 13, `Random` of a ramp up weighted 1 and one down weighted 2, at gain 0.3, ±300 cents and ±6 dB: each of 16
  plays' quantum is, frame for frame, its variation detuned by the cents drawn through a gain at the level drawn,
  rendered alone through the lower tier, its draws the variation's, then the pitch's, then the volume's; some play is
  detuned by more than a cent, and some play's level, worked in float64 and rounded once, is another worked in float32;
- in a mixer of two voices, a sound at ±12 dB, at the first seed whose draws make the second play the quieter and the
  third louder than it: the third steals the second, the first, older and louder, playing on; and at the first seed
  whose third draw is quieter than both: the third is `TooManyVoices`, both playing on;
- random pitch and volume are 0 by default; a random pitch or volume of −1, NaN, infinity or minus infinity is
  `Range`; a random volume of 780 dB at gain 1, 10^39 at its loudest, is `Range`, and 760 taken; 760 at gain 10 is
  `Range`, and 780 at gain 0.01 taken.

`tests/src/steal_tests.kama`, the `priority` and `voice-stealing` cases, 6 and 9 of them. Ten were seen red against
a stub that never stole, answering `TooManyVoices` wherever the mixer was full, and that started a voice at its play;
`higherKept` and `quieterRefused`, green on it, and `startsByImportance`, written after the steal was built, were
proved by mutation (§ Proved by mutation, The voices' limits). Of step 4's two, `ownLimitOldest` was seen red against a
stub taking a sound's own voice by `Oldest` as `Quietest` does, and `ownLimitQuietestDrawn`, green on the rule step 3
built, was proved by mutation with it, step 3's one equivalent among them (§ Proved by mutation, `Oldest`):
- in a mixer of two voices, one of priority 200 at gain 1 and one of 100 at 0.0625, a play of 100 steals the one of
  200, louder though it is, and the two of 100 play;
- in a mixer of two voices both of priority 50, a play of 100 is `TooManyVoices`, both play on, and the render is the
  two alone, 0.25 from frame 0 to 512;
- of two voices of one priority at gains 1 and 0.25, a play at 1 steals the one at 0.25, the later of the two;
- of two of one priority and level, a third play steals the first, and a fourth the second;
- a play at 0.5 against two voices of its priority at 1 is `TooManyVoices`, both playing on;
- two plays in one frame of a context that holds one buffer, the one of 200 first: the one of 100 starts and is heard,
  0.25 from frame 0 to 256, and the one of 200 is gone after the update;
- a voice of 200 heard from frame 0 and stolen by a silent play of 100 after the first update fades over its sound's
  480 frames from frame 128, 0.25 times the float32 of (480 − k) / 480, then silence to frame 1,024;
- a play of 200 and then one of 100 in the same frame of a mixer of one voice: the first is gone at once, and the
  render is the second alone, 0.25 from frame 0 to 256;
- a sound limited to two voices of its own, by its default rule, takes its own oldest at a third play in a mixer of
  eight, its second and another sound's voice playing on;
- a sound limited to two voices by `Quietest` at ±12 dB, in a mixer of eight: at the first seed whose second play
  draws the quietest of three, its third play takes the second, newer though it is, the first playing on; and at the
  first whose third draws the quietest, the third is `TooManyVoices`, both playing on;
- a sound limited to two voices by `Oldest` at ±12 dB, in a mixer of four, another sound's voice played first: at the
  first seed whose three plays each draw quieter than the one before, its third play takes the first, its second and
  the other sound's playing on; its fourth takes the second, and its fifth the third, though the fourth holds a lower
  slot, the first's, freed longest ago; the other sound's voice plays on throughout;
- a sound limited to two that refuses a new voice answers its third play `TooManyVoices`, its two playing on;
- a sound limited to one that refuses a new voice, playing, leaves another sound of one its own play, and that sound's
  second play takes its own first, the first sound's voice playing on;
- a sound's limit and rule are 0 and `Quietest` by default, 3 and `RefuseNew` as given, the rules `Oldest` and
  `Farthest` as given, and a limit of −1 is `Range`;
- a voice of 200 playing, a play of 100 is taken with the backlog full in a mixer of two voices, where it steals none
  and sends nothing; in a mixer of one, where it steals the voice of 200, it is `TooManyCommands` with the backlog
  full, the voice of 200 playing on, and taken with room for one command, the stolen voice's fade. Written again for
  the pool (decision 121) and seen red against the mixer that made a play's nodes at the play.

`tests/src/bus_tests.kama`, the `buses` cases, 16 of them. Step 5's first 11 were each seen red against a stub whose
`Bus.make` answered its parent and whose sets and `setBus` kept nothing. The memory case then moved to a context of two rows, which a bus
refused for memory after its node was made ran out of, so a bus's state came to be drawn before its node, as the
mixer's master's is; and the graph case gained the refusals' order and a set refused by a full backlog. For the pool
(decisions 119 and 121) the graph case's backlog became 16, which a mixer of one voice's make fits, and the memory
case's blocks seven, both seen red against the mixer that made a play's nodes at the play. Each was proved by mutation
(§ Proved by mutation, Buses):
- a sound of 0.5 on a bus at 0.5 under the master is heard at 0.25 from frame 0 to 256, the bus made at its level with
  no glide, and a sound of 0.125 left on the master, played after it, at 0.125 to 512;
- a sound of 0.5 on a bus at 0.25 under one at 0.5 is heard at 0.0625, and one on the bus at 0.5 at 0.25;
- `BusOptions` are 1 and 0.01 s by default, and the master and a bus made at them read so; the master set through a
  copy to a smoothing time of 0 and a gain of 0.5 reads them through another, and a sound of 0.5 on it is heard at 0.25
  from frame 0, one on a bus at 0.5 under it at 0.125;
- a sound of 0.5 on a bus at 1, the bus set to 0.5 after the first update, reads 0.5 at once and is heard at 0.5 to
  frame 128, then within a millionth of 0.5 × (1 − 0.5·k/480) k frames on, and at 0.25 from frame 608; on the master,
  the same;
- a bus made with a smoothing time of 0 steps from 0.5 to 0.25 at frame 128; given 5 ms after the third update and set
  back to 1, it reads 0.005 s and glides to 0.5 over 240 frames from frame 384, holding 0.5 from 624;
- a voice on the master plays on there when its sound's bus is set through a copy to one at 0.5, and the next play goes
  to it: 0.5 to frame 128, 0.75 after;
- in a mixer of one bus, a bus the program dropped, its sound moved back to the master, plays on through its voice at
  0.25 to frame 400, a make `TooManyBuses` until the update past its end frees it; a sound holds its bus until its own
  drop; and in a mixer of two, a child holds its dropped parent, both places held until the child's drop, after which
  two buses are made;
- a gain or a smoothing time of −1, NaN, infinity or minus infinity is `Range` at the make and at a set, as is a
  smoothing time of 3·10^38 s, the bus's 0.5 and 0.02 s kept; a parent of another mixer, either way round, is
  `InvalidAccess`, and so is a sound's bus of another mixer, its play then heard on the master at 0.5; a third bus in a
  mixer of two is `TooManyBuses`, and a bus is taken after the second's drop; a mixer of no buses holds the master
  alone; `busCapacity` is 64 by default, and −1 is `NotSupported`;
- in a context whose every row the mixer's nodes and the program's gain hold, a gain of −1 or a smoothing time of NaN
  is `Range` and a parent of another mixer `InvalidAccess`, then a bus is `TooManyNodes`; one is made once the gain's
  row is freed, and then `TooManyBuses` comes before `TooManyNodes`; in a context of one connection past the voice
  nodes' a bus is `TooManyConnections`; in a mixer of one voice and no voice node more, with a ring and a backlog of
  16, the backlog filled by the program's gains, a set is `TooManyCommands`, the gain kept at 0.5, and taken after an
  update;
- every budget short of a mixer's, in a context of two rows past its voice nodes', is `OutOfMemory`, no block left
  drawn and the context handed back, some after its ninth draw, and its make draws eleven blocks, its voice nodes'
  buses, its state, ids, rows, freed voices', voice nodes', the three lists its update walks (AUD-53), the ranking's
  heap (decision 116) and master's (decisions 119 and 121); every budget short of
  a bus's is `OutOfMemory`, no block left drawn, and the bus that fits draws one block and takes the context's one
  free row.

Its second part's five, on a mixer of two voices: four were seen red against the first part's code, which weighed a
voice by its own level alone; the fifth, the master at 0, green on it, where every voice weighs alike, was proved by
mutation with them (§ Proved by mutation, Buses' weight in a steal):
- of two voices at 1, one on the master played first and one on a bus at 0.25, a play at 1 on the master steals the
  one on the bus, newer though it is;
- with two at 1 on the master held, a play at 1 on a bus at 0.5 is `TooManyVoices`, both playing on;
- of one on the master played first and one on a bus at 1, the bus then set to 0.25, a play at 1 on the master steals
  the one on the bus;
- of a voice on a bus at 0.5 under one at 0.5 and a newer one on the outer bus alone, a play at 0.3 on the master
  steals the first, heard at 0.25, and leaves the second, heard at 0.5;
- of one on the master played first and a newer one on a bus at 0.25, the master set to 0 with no glide, a play at 1 on
  the master steals the first.

`tests/src/sends_tests.kama`'s thirteen `sends` cases of a bus's sends (decision 133). The first ten were seen red
against a stub whose send calls answered `NotSupported`, then the pre-fader one red against the weighing by the dry path
alone, which is what the last three were written red against (decision 103, as amended on 2026-12-26). Each render is
held to the bit to the same nodes wired by hand: the wave on a bus at 0.5 holding a lowpass, sent at 0.6 into a return
at 0.8 holding a highpass, both under the master of a mixer of one channel:
- a send is after its bus's level by default, heard as the lowpass into a gain at 0.5, and that gain into a gain at
  0.6, the highpass and a gain at 0.8;
- a send before its level, of a bus at 0, after every effect, a peaking filter added after it, heard as the lowpass
  and the peaking filter into a gain at 0, and the peaking filter into a gain at 0.6 and the return;
- a send after one of its effects stays on it and moves to the place before it once it is removed: after the lowpass
  of two, a lowshelf added, fed by the lowpass; after the peaking filter, removed, by the lowpass; and after the lowpass
  alone, removed and the peaking filter added, by the bus's input, as the wave;
- a send at 0.6 set to 0.2 before the first update glides over 10 ms from frame 0, as a gain set so by hand;
- a send removed, after the level and before it, renders as the bus with none; and a send and its return whose handles
  the program dropped are heard as kept, after the level and before it;
- a send after the level takes a row and two connections and holds no command back, one before it the same and one
  held back, `sendCount` counting both, each removal one fewer, the first's connection free at once and the second's
  command back once flushed, and a removal again `InvalidAccess`; and a send answers its level, smoothing time and
  return as made;
- its level and smoothing time are set and answered as set, a level of −1 or NaN and a smoothing time of −1 `Range`,
  changing neither;
- a bus holding a lowpass and two sends, dropped with the program's handles as the mixer renders, leaves the rows, the
  connections and the backlog's room as they were before it was made, three updates on;
- of a bus B under P under the master, B's child C, P's other child S, R1 sending into B, then before its level into S,
  R2 into R1 and another mixer's bus O: B's send into itself, C, R1 and R2, the master's into R2, and B's into O are
  `InvalidAccess`; a level of −1 or NaN or a smoothing time of −1, `Range`; B's after a gain it does not hold or after
  S's effect, `InvalidAccess`, and at −1 after that gain `Range`, the level checked first; B's removal of either of R1's
  sends, `InvalidAccess`; each changing no row, connection, room or send; and B's sends into P, S and the master taken,
  three counted, the middle one's removal leaving the other two;
- a send's state one block of its mixer's memory, `OutOfMemory` with no room, no block drawn, and taken once the budget
  is lifted; `TooManyNodes` with every row held by spare gains, taken once their rows are freed; `TooManyCommands`
  with the backlog full, where a send after the level's removal is `TooManyCommands` too and one before it is taken
  with the command its chain held; and `TooManyConnections` with one connection free, the node made for it dropped and
  its row back once updated;
- in a full mixer of two voices, a play at 1 on the master steals the voice heard less loud through every path: of a
  voice on a bus at 0 heard through a send before its level at 0.5 and one on the master at 0.25, the master's; of one
  on a bus at 0.5 sending after its level at 1, heard at 1, and one at 0.75, the master's, a sum and not the louder
  path; of one on a bus at 0 sending after its level and one at 0.25, the bus's, the send following its level down;
  of one on a bus at 0 sending after its gain at 0.5, the master's; and of one on a bus at 0 sending at 0.5 into a
  return at 1 and at 1 into a bus at 1 under one at 0.5, heard at 1, and one at 0.75, the master's, its sends summed;
- a send set from 0.1 to 1 and a return from 0.1 to 1, each after both voices were weighed, have the play steal the
  master's at 0.25; a send removed from a bus at 0.5 has it steal the bus's, heard at 0.5 against 0.75; and a send at 1
  added to a bus at 0 after both were weighed has it steal the master's at 0.25;
- a voice heard at 0.125 through a send at 0.5 into a return at 0 sending at 0.5 into a bus at 1 under one at 0.5: the
  master's at 0.0625 is stolen, and against 0.2 the voice on the bus.

`tests/src/bus_keys_tests.kama`, the `bus key` cases, eleven of them, each seen red against a stub whose `addKey`
answered `NotSupported`. Each render is held to the bit to the same nodes wired by hand on the lower tier: the voice's
bus into the destination, and the music through a lowpass, a keyed compressor and a level:
- a key after its bus's level, the voice's at 0.5; and with the lowpass before the compressor removed, its key kept;
- a key before the level of a bus at 0, which lowers the music all the same: its voice is made real for it;
- a key's level set, gliding over 10 ms;
- two buses' keys into one compressor;
- a key removed, before the level and after it, heard as none; and one whose handle, with the compressor's and the
  music's bus's, the program dropped, heard as kept;
- its room, its answers, its count and its removals, a send's;
- a compressor two keys feed staying in its chain until both are removed, another beside it leaving meanwhile, a key
  refused holding nothing, and a bus's drop letting go the compressor its two keys fed, one still held by the program;
- each refusal, in order, changing nothing, a loop refused through a bus's child, its send and its key, a send's through
  a key too;
- a context with no connection free, then one: the key's node dropped, no send counted, the compressor free;
- a voice heard nowhere weighed at what its key lowers, up to the bus it lowers, and at nothing once the key is removed;
- and a key beside what is heard, or beside another key: the louder weighs, never their sum.

`tests/src/snapshots_tests.kama`, the `snapshot` cases, thirty-two of them and their golden. The first twelve were seen
red against a stub that changed nothing, one dropped at rest against the code that kept it, and the rest are proved by
mutation (§ Proved by mutation). A scene plays 0.5 for 4,096 frames on a bus M at 0.8, and each frame of it is held,
within 2 parts in a million, to M's level times 10 to a twentieth of the sum of straight lines worked apart in float64,
each a part of a change from one frame to another:
- −12 dB in over 480 frames and out over 960; 6 dB with fades of 0, a step in the first frame of its update each way;
- one stopped at 512 frames of a fade of 960, taking all 960 back, then started again at 448 of them, taking all 960;
- three of one level, −12, −6 and 3 dB, their fades overlapping through each other's ends; and nine at once, the mixer's
  list of them growing twice;
- forty scenes at random of four snapshots over M and the master, each turned at random before 32 updates, their fades
  from 0 to 1,500 frames;
- starts counted: three starts and two stops stay on, a stop with none is nothing, and `stopAll` ends two; `isOn` and
  `intensity` read at every update;
- a voice of 256 frames on its trigger, and one on a bus under it, turning it on in the update that starts them and off
  in the first after their end, one on M not; and with a hold of 480 frames, two lines inside it one change;
- a line paused turning it off, resumed on, and stopped off; and one on a trigger at 0, not real, turning nothing on,
  then on while the trigger is up and off once it is at 0 again;
- started and triggered at once; its trigger cleared, and set to a quiet bus, its hold of 4,800 frames gone with it;
- a change set at rest gliding over 480 frames, taken out so, set while off with no glide at its next start, set inside
  a fade back on its line 480 frames on, and set on a level it had not named; one set on another level leaving this
  one's way as it was;
- −100 and −100 dB as −120 and back, 100 and 100 as 120;
- its last handle dropped, by start and by trigger, fading out, and another started meanwhile added to what is left;
- a start, a stop, a change taken out and a drop with no fade, with the backlog full, each caught up with an update
  later over 480 frames; three fades with three events free, two of their ends sent and the third once an update finds
  two free; and a fade begun where another ends, sent as one way with two free;
- a scene of every kind of change, held to its lines and to the golden `snapshots`.

Then each to what it says:
- to the bit, a wave on M at 0.8 gliding to 0.4, sending before its level and after it, with changes on M, on a return
  and on the send after the level, as gain nodes wired by hand after each level, `gain()` and `level()` as set;
- to the bit, a key at 1 changed by −20 dB as a key at 0.1;
- against a voice at 0.25, one on a bus at 1, heard through a send at 1 or by what a key at 1 lowers, is not stolen with
  no snapshot nor 0.4 of the way to −20 dB, and is once there;
- a voice changed by −80 dB over 1,280 frames goes virtual at the update after it is below −57 dB, and is real at the one
  after the stop's; and one at rest at −6 dB set to −80, then to 0, is virtual and real an update after each;
- in a mixer of two buses, twenty made one after another, each named, its send named, made the trigger and dropped, leave
  the rows, the connections, the place and the memory as they were, the snapshot on by its start;
- a copy keeps one on, and six made, dropped and faded out leave the memory the first left; twelve dropped at rest,
  never started or faded out before, each give theirs back at the next update; six buses named in turn, each taken out
  again, make the same allocations each; and six named and dropped leave no more than six taken out and dropped;
- one outliving its mixer answers as it was left, its calls changing nothing;
- each refusal, and each call that draws memory `OutOfMemory` at every budget short of it, 8 bytes apart, a change of 0
  dB to a level not named drawing none;
- an update draws no memory, and at rest, on or off, no parameter ends in a quantum;
- and on either real-time route, two fades of 480 and 1,440 frames run whole while the device plays 4,096 frames and the
  program none, the two sides counting the same events after.

`tests/src/game_params_tests.kama`, the `game-params` cases, twenty-one of them and their golden, each seen red against
a stub that took every call and changed nothing but the one of a call's memory, and all proved by mutation (§ Proved by
mutation). The same scene plays through M at 0.8, and each frame of it is held, within 3 parts in a million, to M's
level times 10 to a twentieth of the curves' sum worked apart in float64, each change a straight line in dB over 480
frames:
- a parameter set every 512 frames below its curve's first point, on a point, between two, at the two of one value and
  just under them, and past its last;
- forty scenes at random of three parameters over two buses;
- a bus and a send made between two updates, driven by a curve or named by a snapshot already on, there from their first
  frame;
- `gain()` and `level()` as set, and a set under a curve gliding on its own line, both at once; and to the bit, a key at
  1 driven to −20 dB as a key at 0.1;
- a parameter set inside a fade of −12 dB over 1,920 frames, 480 frames to where both are, then on to the fade's end; a
  fade begun inside a curve's change; and both together 120 dB down at most;
- a curve set again in place of its parameter's last, taken out, gliding back, and set once more; two parameters' added;
  200 dB up as 120, and 100 and −200 as −100.

Then each to what it says:
- a value moves up at 100 units a second and down at 50, turned part-way and set past its range, each update's
  `reached()` held to its line, the same with an update a quantum and one every four; and one set before its mixer's
  first update, on a context 1,024 frames under way, moves from there;
- a jump is there at the next update whatever the speeds, one past the range at its end, and a value set after one in
  the same frame is moved to from there;
- against another voice, one whose bus or send a curve takes to −20 dB is stolen once an update has read it there, and
  not at 0 dB;
- a voice driven below −57 dB is virtual in the update that moves it and real in the one that moves it back; so is one
  driven −30 dB on a bus a snapshot has 30 dB down, and one a snapshot takes down 30 dB on a bus driven −30, the update
  after the snapshot turns;
- twenty buses and twenty sends driven and dropped, and twenty parameters, leave no more drawn than the second of each
  did; and a parameter dropped, a driven send removed and a driven bus dropped, with nothing else moving, each give
  their memory back at the next update;
- a parameter whose handle is dropped goes on for its curve; and one that outlives its mixer answers as it was left;
- each refusal, the curve and the value taken before it heard after; and each call that draws memory `OutOfMemory` at
  every budget short of it, and taken with it, no points for a bus or a send no curve drives drawing none, and one of a
  level's four curves set again leaving no more drawn;
- a change the backlog has no room for is sent at the next update, the parameter at rest, and one taken out so let go
  then;
- an update draws no memory and visits a parameter, the levels it drives and the curves of those that moved while it is
  on its way alone, a level once however many curves it was given and not at all once they are taken out; and at rest no
  parameter ends in a quantum;
- and a scene of a car's speed over M and the master, a storm's distance over M and a snapshot is held to its lines and
  to the golden `game-params`.

`tests/src/voice_params_tests.kama`, the `voice-params` cases, twenty-three of them and their golden, a sound's curves
and the values an emitter and a voice hold. Twenty and their scene were red against a stub that took every curve and
value and changed nothing, one on the package before this step, and all are proved by mutation (§ Proved by mutation). A
voice by hand is a looping source into a gain in a context of its own, given at each update the level and the detune
worked apart from the curves in float64, and glided there over 10 ms:
- forty voices of a tone at random, their level by two parameters and their pitch by one, or one of the two alone, whose
  values the mixer, the emitter and the voice are given, moved and cleared before 32 updates, a curve set again at the
  twentieth: each to the bit the voice by hand;
- of three voices of one sound, one at an emitter with a value and one with its own, each is at its own, and one played
  later there from its first frame;
- a level by two parameters follows each of them moved alone; and a voice's own value and its emitter's, nothing else
  moving, are followed for the 1,200 frames they take, by a level alone and by a pitch alone;
- of three voices with values of their own, one ended leaves the other two theirs, and a voice given its place none, and
  one cleared leaves another its own; and the one ended is `VoiceGone`, though the voice in its place has a value;
- a level past what a gain holds, and a pitch past 153,600 cents either way, virtual or real, are at those ends;
- a value is answered as set, one past the range at its end, and none before the first set and once cleared;
- a voice driven below −57 dB by whichever value it reads is virtual in that update, and real in the one that moves it
  back; and a play and the voices it may steal are weighed by their curves;
- a virtual voice an octave up, then an octave down, answers where it would be at each and comes back there, frame by
  frame;
- one coming back over a fade in of 960 frames, its level halved 256 in, reaches its half at the fade's end; and one
  halved once it is in, in 480; a pitch an octave up inside such a fade is there in its own 480;
- a voice stopped in a glide of its level and its pitch, and one that ends inside its fade in, leave the next on their
  node at its own from its first frame, the second seen red on the package before this step; and one made virtual in a
  glide of its level comes back on that node from silence, over its fade alone;
- twenty sounds, emitters and voices with curves and values, dropped, leave no more drawn than the second of each did;
  and an emitter and a sound outlive their mixer, their calls taken;
- each refusal, nothing changed; and each call that draws memory `OutOfMemory` at every budget short of it, and taken
  with it;
- a level's change and a pitch's the backlog has no room for are each sent at the next update, the parameter at rest;
- at rest an update draws no memory and no parameter ends in a quantum, and as a value moves, the two of each voice it
  moves do;
- and three cars' engines, two at emitters with speeds of their own and one at the mixer's, a crowd's noise taking all
  three down, are held to three voices by hand within a part in a million of full scale and to the golden
  `voice-params`.

`tests/src/param_curves_tests.kama`, the `param-curves` cases, eight of them, a scene and its golden, an effect's
parameter by curves. Each was red against a stub that took every curve and set nothing, and all are proved by mutation
(§ Proved by mutation). Each render is held to the bit to a second mixer like the first, a tone on a bus holding a
lowpass and a compressor, whose parameters the case sets and ramps by hand at the same updates to what the curves come
to, worked apart in float64:
- forty scenes at random of three game parameters over the lowpass's frequency, by two curves, past its range at times,
  its detune, smoothed over 20 ms, its Q, from the tenth update and smoothed over 5, and the compressor's threshold; the
  program's own set of a driven frequency held until its curves next move it; a curve set again; and the frequency's two
  taken out, where it stays until the program sets it;
- a first update sets a parameter, not gliding, at the value set in the same frame and at its range's end, and the next
  move glides; and the listener's x is driven as a node's parameter is;
- six lowpasses driven, taken off their bus and dropped with nothing else moving leave no more drawn than the second
  did; the filter that takes the last's row reads as made while the game parameter moves; and one the program keeps goes
  on;
- a makeup gain its compressor sets, another context's parameter, another mixer's game parameter and points out of order
  or not finite are refused, and the curve before them drives on;
- each of five curves of one gain is `OutOfMemory` at every budget short of what it draws, nothing left drawn, and taken
  with it, and no points for one no curve drives draw nothing;
- a first set and a move the backlog has no room for are sent at the next update, the game parameter at rest; and once
  sent, or once the game parameter is back where it was, no update visits it again;
- an update draws no memory, visits a driven parameter as its game parameter moves and once when the context has given a
  row back, and none at rest;
- and a storm's distance over the lowpass's frequency and the compressor's threshold is held to the scene by hand and to
  the golden `param-curves`.

`tests/src/mixer_drop_tests.kama`, the two `mixer drop` cases, what a mixer gives back. Each plays a voice on a mixer
wired eleven ways, a voice alone, then with an effect, a send, a key, a snapshot, a bus's level, a sound's and an
effect's parameter by curves, own values, a meter, and all of them, the context and the mixer drawing from one counted
memory: nothing is left drawn once the mixer and its context go, whichever of it and what was made on it goes first.
Both were red on the package as 6d3 left it, whose mixer an effect's curve kept, 341,129 B of it, and pass since
(§ Proved by mutation).

`tests/src/parameter_data_tests.kama`, the `param-data` cases, nine of them, whole numbers, labels and records. Eight
were red against a stub that took no record and rounded nothing, the ninth, the curves' own data, proved by mutation
alone (§ Proved by mutation):
- twelve values set, by `setValue` and by `jumpTo`, each the whole number due, as set and as reached, and a continuous
  parameter keeping its fractions; and a range's end or an initial value not whole refused with nothing drawn;
- forty scenes at random of three voices, one at an emitter, one holding a value of its own and one neither, on a bus,
  the bus's level, the voices' and their pitch by one discrete parameter moving at random speeds: held to the bit to a
  second mixer whose continuous one is put before each update at the whole number nearest to a line worked apart in
  float64;
- a parameter's record read from nothing, from every field and made in code, written back through JSON and KBIN, and a
  layer merged; its labels each answering their number, one the start of another, one differing by its case alone and
  one of 300 letters among them; and each refusal, and each budget short of what it draws, leaving nothing drawn;
- a sound's curves crossing by both, and its render to the bit its twin's given them in code by number, with two labels
  and again with another put before them;
- and a curve of an unknown parameter or label, of points out of order by number or by label, of another mixer's
  parameter and with no room at any budget short of what it draws each refusing the sound, with nothing left drawn.

`tests/src/builtin_params_tests.kama`, the `builtin-params` cases, thirteen of them, a scene and a golden: a voice's
distance, direction and elevation. Twelve and the two were red against a stub that took a type and worked nothing out;
the thirteenth, written for two mutations the others missed, is proved by them (§ Proved by mutation):
- a voice's three values at eleven places around a listener, straight above and below one facing between two axes, where
  a dot product rounds past 1, and one tilted, with a listener facing along its up, and as far off as a float32 goes;
- six hundred places at random around listeners turned by vectors of any length and never square, against the
  listener's axes and an arc tangent worked in the test;
- forty voices at random of a sound that is not placed, its level by its distance, its direction and a parameter the
  game sets and its pitch by its elevation, the emitter, the listener and that parameter moved at random over 32
  updates: to the bit a voice given each change by hand;
- a placed sound's three voices, at an emitter that moves, at a position and played later, to the bit those of a twin
  given the same distances as their own values;
- a sound that is not placed heard from its emitter, from its position and, played at neither, from the listener
  wherever it goes, and held where it was once its emitter is dropped;
- a voice its curve takes below −57 dB virtual in that update and back in the one that finds it back, by its emitter's
  move and by the listener's move and turn; a play its curve has at −20 dB refused where a voice is louder, and taken
  nearer; and a virtual voice's clock moving at the pitch its place gives it;
- an update reading a voice's curves once where its emitter or the listener moved or turned, not where either was set to
  where it was, nor for a sound with no such curve, nor once its last such curve is taken out, others set or not; and
  drawing no memory;
- a range, an initial value, a speed or whole numbers refused `NotSupported` and drawing nothing, and the range each
  has; a set by any of the three ways, and a curve on a bus, a send or a node's parameter, `InvalidState`, each changing
  nothing;
- a record by its type alone, one that says more, has labels or names an unknown type refused, and a sound's record
  whose curves name one to the bit the sound given them in code;
- and a car's engine that passes a listener who turns after it, its level by its distance and its direction and its
  pitch by its elevation, held to the voice by hand and to the golden `builtin-params`.

`tests/src/split_tests.kama`, the `split` cases, 17 of them (AUD-30's second part, step 7g), a mixer whose context has one to
three listeners, five of them written for the mutations (§ Proved by mutation, Several listeners, and what is fixed to the head):
- each answered by its index and none past them, each set and read back as its own, the first the mixer's own setters', and a
  weight outside 0 to 1 or not a number, or a place not finite, `Range`, changing nothing;
- a footstep between two players in both speakers, and by either alone on that one's side;
- a listener given a weight fading in over its smoothing time, its level at each frame its weight's, and out again; the
  parameters read by it following; and its voice real until it has gone and from when it comes, one of several or the only one;
- the one voice kept the louder by the only listener's weight, a tenth and whole; and a second listener turned before
  anything else is set on it, heard by as turned;
- a curve by how far a voice is worked again as a weight is set, and by nothing a listener that does not hear it does; and a
  voice node played again heard by who its own emitter says, and where;
- an emitter one of three hears, with curves, a cone, air and a shift, to the bit as in a mixer of that listener alone; and one on
  the head, with the same, to the bit wherever the listener runs and turns, its speed in the world and its listener's facing read
  as they are;
- a voice played nowhere, and one not placed, whole whatever the listeners weigh and hear;
- each built-in parameter worked apart from the package for two and three listeners, an angle across the back the short way
  round; a shift by the nearest; and a steal's quietest and farthest, and a virtual voice, by who hears each nearest;
- and two listeners with an emitter on the head, by the page route as in place, bit for bit.

Two faults the cases found in the code they were written beside, both fixed: a weight sent to 0 over a second took its voices
virtual at once; and a voice on the head was a last bit off, its pitch aimed again as the listener turned.

`tests/src/doppler_tests.kama`, the `doppler` cases, nine of them (AUD-30's second part, step 7f). Six were seen red against a
stub whose factor bent nothing, the bursts' red with no word of when a change lands, and what is refused, with the case
written for the mutations, is proved by mutation (§ Proved by mutation, How a pitch bends). How far a pitch is bent is read from the playhead, of a buffer whose frame k holds k + 1, heard at one gain:
- seventeen voices held still at a place, each with a velocity, the listener too, are bent by the cents worked apart from the
  package, within a ten-thousandth of one: toward and away; across, by none; the listener toward; both askew, by half; in
  centimetres; by four; from below; near the speed of sound, past the bounds; past it, each way, the two alike, by none, and
  the listener the faster; at one place, by none; by a factor past any number's room; and one that would be past the listener
  before its aim is spent, at rest at the bend of where it is;
- a voice at a position is bent by the listener's velocity alone, and by none once the listener stops;
- with a factor of 0, no velocity set, still, beside a listener going as it goes, at the listener's own place or not placed,
  a voice is to the bit the one that asks for none; and one passing is not;
- a source passing at 30 m/s 3 m off and at 7 m/s 1 m off, at 120, 60 and 30 updates a second, even and uneven, and the
  listener passing one that stands, is as near the bend's own sum and as smooth as § Emitters and the listener's figures have
  it; with its pitch held up seven semitones by a curve, −50.3 dB; and moved at every other update alone, −40.3;
- the same on a manual device that asks for 128, 480, 512 and 1,024 frames at once, updated by a clock of its own, at 144, 60
  and 30 updates a second, and by the page route;
- a voice begun as it passes is at the bend of its first quantum's middle, within a thousandth of a cent, and goes on down it
  for three quanta more with no update; turned after a stall of a quarter of a second, it is at its new bend 50 ms on; its
  velocity set at every update and its bend the same, nothing is sent; and turned with no room in the backlog, it is aimed at
  the next update;
- a voice drawn anywhere in 300 cents, its pitch raised by a curve of its distance, is bent over both from its first
  quantum, and as its factor is set to 0.5, to 0 and to 0.5 as it plays;
- a virtual voice's clock runs at the bend, coming, going, and with its factor set to 0;
- the factor is its options', 0 by default, and shared by its copies; one below 0 or not finite is `Range`, placed or not,
  changing nothing.

`tests/src/speed_params_tests.kama`, the `speed-params` cases, five of them, a scene and a golden: a voice's speeds,
each red against a stub that took a velocity and its two types and kept and worked nothing out:
- the two speeds of a voice at an emitter, one at a position and one played nowhere, each as last set with no update
  between, at rest, passing, alongside, at two hundred velocities at random and past what a float32 holds; the same
  after the emitter moved a thousand units with its velocity unset; and held once the emitter is dropped;
- forty voices at random, at an emitter, at a position or nowhere, their level by their speed and their distance and
  their pitch by their own speed, the velocities and the places set at random over 32 updates: to the bit a voice given
  each change by hand;
- an update reading a voice's curves once where any part of its emitter's velocity or the listener's was set otherwise,
  once where the emitter moved too, not where either was set to what it was, nor for a sound with no such curve; and
  drawing no memory;
- a sound silent at rest virtual until the listener goes, then whole;
- each velocity with a part infinite or NaN `Range` and the last kept; and each type's range, refusals and record;
- and a car that speeds up past a listener who runs after it, its level by how fast they pass one another and its pitch
  by its own speed, held to the voice by hand and to the golden `speed-params`.

`tests/src/bent_curves_tests.kama`, the `bent-curves` cases, six of them, a scene and a golden: a curve's stretches bent
by their points. Five and the two were red against a stub that kept no bend and refused none, and so was the
`param-data` case of a record's refusals; the sixth, a record's bends, is proved by mutation (§ Proved by mutation). The
curve is worked in the test by what is left of a stretch over what is gone, where the package works one fraction:
- a voice's level through three points, the first stretch bent by each of nine bends from −1 to 1 and the second by its
  opposite, at eight values before, on, between and past the points, halfway along the first at (1 + `bend`) / 2 of it;
- a step between two points at one value whatever its first's bend, the stretch after them bent by the second alone;
- a bus's level, a send's and an effect's parameter's, each halfway along a bent stretch at once;
- forty voices at random, their level and their pitch by one parameter through three points each, bent from −1 to 1, to
  the bit as by hand;
- a bend just past either end, not a number or infinite, on a first point or a last, `Range` from each of the five calls
  that take a curve, drawing nothing and the curve before kept;
- a sound from a record whose points bend, to the bit the sound given them in code;
- and an engine that revs up and down through a bent level and a bent pitch, held to the voice by hand and to the golden
  `bent-curves`.

`tests/src/emitter_tests.kama`, the `emitters` cases, 12 of them, each placed voice held, every frame of both channels,
to a source into a panner made by hand in a context of its own given the same calls at the same updates, the spatial
cases' panner proved apart. Ten were seen red against a stub whose emitters and listener kept nothing, whose placed plays
played unplaced and whose refusals were none; the other two, the unplaced plays and the memory, green on it, and four
sharpened before the mutations, a placed play given a height, an emitter's move one, the listener's every value moved,
and the context's listener carrying a ramp of the program's; each was proved by mutation (§ Proved by mutation,
Emitters and the listener). For the pool the graph's refusals of a placed play, which it no longer has, became the
case that it takes nothing, seen red against the mixer that made a play's nodes at the play:
- a placed sound at an emitter at 3, 1.5, −4 is heard as the panner there, panned and under its 0.5;
- an emitter moved from −2, 0, 0 to 2, 0.5, −1 after two updates glides its voice there over 10 ms from the third,
  and set to a smoothing time of 0 and moved to 0, 0, −3 six updates on, steps it there;
- an emitter moved to −1, 0, 0 and dropped before the update moves its voice there, and in a mixer of one emitter a
  new one is made at once, its moves moving the voice nowhere;
- two placed sounds played at fixed places, one at Web Audio's distance settings at −3, 0, 4 and one "linear" from 1.5
  to 4 m at a rolloff of 0.5 at 0, 0, −2, are heard as two panners with the same settings;
- an unplaced sound played at an emitter and at a position, and a placed one played with `play`, are each heard as an
  unplaced play is, their 0.5 on both channels;
- a new mixer's listener reads Web Audio's nine values and 10 ms; set after two updates to 1, 0.5, 0, facing 1, 0.2, 0
  with up 0.1, 0.9, 0.3, it reads them and glides there over 10 ms, and set to a smoothing time of 0, steps to
  1, 0.5, 3, a voice at 2, 0, −2 heard as under a listener given the same moves;
- a context's listener moved to 3, −2, 5 facing +x with up +z, with a ramp of its x to −3 over 20 ms scheduled, reads
  so through the mixer made on it, and the ramp plays on under 16 of its updates;
- with a ring and a backlog of 32 past its mixer's make's commands, filled by sets of a gain nothing hears, an
  emitter's move and the listener's are refused by the next update and taken by the one after it, as a panner and a
  listener moved at that update;
- `EmitterOptions` are 0, 0, 0 and 0.01 s by default and `emitterCapacity` 1,024; an emitter's position of NaN,
  infinity or minus infinity, or a smoothing time of −0.001, NaN or 10^30 s, is `Range` at the make and at a set, the
  emitter's 4, 5, 6 and 0.02 s kept; a move through a copy reads through the first; a third of two is
  `TooManyEmitters`, again with a copy of the first held, and taken after the copy's drop; a mixer of none holds none,
  and one of −1 is `NotSupported`;
- a play at another mixer's emitter is `InvalidAccess` and one at a position not finite `Range`, an unplaced sound's
  and another mixer's sound's too, the position checked first, eight plays then taken in a mixer of eight voices; a
  `refDistance` of −1 or infinity, a `maxDistance` of 0 or NaN, and a `rolloffFactor` of −0.5, or minus infinity on an
  unplaced sound, are `Range`; the listener's position or orientation not finite, or its smoothing time of −0.001, NaN
  or 10^30 s, is `Range`, its values as set kept;
- in a context whose every row and every parameter of its pool the mixer's make took, a gain beside its nodes is
  `TooManyNodes` and a panner `TooManyParameters`, and a placed play at 1, 0, 0 is taken, started by the next update
  and heard as a panner made by hand there: a placed play takes nothing of the graph's (decisions 119 and 121);
- every budget short of an emitter's is `OutOfMemory`, no block left drawn, some after its first draw, and the make
  that fits, in a mixer of one emitter, draws two blocks.

Step 6's second part, the distance in a steal, 9 more `emitters` cases, 21 in all. Eight were seen red against a stub
that weighed no distance and took a sound's oldest under `Farthest`, two once their plays were reordered so the stub's
oldest was not the voice due; three were sharpened before the mutations and three after them, with a ninth, the
frame's starts, written for them (§ Proved by mutation, The distance in a steal):
- in a full mixer of two voices at 1, one at an emitter 1 m away played first and a newer 4 m away, heard at 0.25 by
  the inverse model, an unplaced play at 1 steals the newer;
- in one of two unplaced voices at 0.4, an exponential sound's play at a rolloff of 2, 2 m away at an emitter and at a
  position, heard at 0.25, is `TooManyVoices` both ways, and 0.5 m away takes the older's place; then an unplaced
  sound's play at 0.5, at a position 4 m away, is weighed at its 0.5, taking the voice at 0.4;
- alone in a mixer of one voice, a voice is weighed to within 1 % by its own settings, an unplaced play at 0.99 of it
  refused and one at 1.01 taking its place: inverse at 2, 3, 6, a seventh; linear from 2 to 5 m at a rolloff of 0.5,
  3 m away; exponential from 2 m at 1.5, 4 m away; and an unplaced sound's, at a refDistance of 0, 3 m away, at its 1;
- of two voices at emitters 1 m away, the newer's emitter moved 4 m away and dropped before an update, an unplaced play
  steals the newer;
- of a voice 4 m below played first and a newer 1 m below, the listener set 5 m below, beside the older, before an
  update, an unplaced play steals the newer, now 4 m away;
- under `Farthest`, its distance gain 1 within 100 m, of voices 1 m away and then 3 m away, a play 2 m away steals the
  newer, where `Quietest` and `Oldest` take the older;
- under `Farthest`, a play 5 m away with voices 1 and 3 m away is `TooManyVoices`; of two voices 2 m away, a play 2 m
  away steals the older; with the listener at −1, 0, 1, of a voice played with `play` and a newer 1 m away, a play
  with `play` steals the newer, and with two played so, a third the older; and in a mixer of two voices, of two 2 m
  away, the newer in the slot a stopped voice left, before the older's, a play 2 m away steals the older;
- under `Farthest`, of voices at an emitter 3 m away and then one 1 m away, that emitter set 5 m away, a play 4 m away
  steals its voice; and with the listener set to 3, 0, 4, of voices at 3, 0, 7 and then 3, 0, −1, now 3 and 5 m from
  it, a play at 7, 0, 4, 4 m from it and 8 from where it was, steals the newer;
- in a context that holds one buffer, of a play 4 m below the origin and then one 1 m below, the listener set 5 m below
  before the update, the first is the one started, nearer the listener though earlier in the walk.

`tests/src/retuned_tests.kama`, a sound's placing settings set as it plays (AUD-30's second part, step 7b), 5 more
`emitters` cases. Four were seen red against setters that kept what was set and told no mixer; the refusals' was green on
its first run (§ Proved by mutation, A sound's placing settings set as it plays). Each sound plays 1.2 m to the right,
0.7 above and 0.8 ahead:
- a voice whose sound's one setting, or all seven, are set before quantum 3's update is heard as its sound was made until
  frame 384, and from there as a voice of a sound made so, to the bit, the two apart;
- set on one copy, all seven are read back exactly from the other; a voice played and not yet started, and one played
  after, are heard as made so, and its voice played unplaced and another sound's placed one as they were;
- a negative, an infinite and a not-a-number value of each of the five numbers, a `maxDistance` of 0 and a `heightSpread`
  over 1 are `Range`, the six read back as they were and the voice heard as it was;
- with room in the backlog for both spreads at their update, both are heard at frame 384; with room for one command, one
  there and the other a quantum later; and with room for none, both a quantum later;
- a voice too far to be heard, virtual, is real again an update after its sound's `refDistance` is set past where it is,
  heard at its level and as narrowed as one made so; and in a mixer of one voice, a play before any update weighs the
  one playing by what was set.

`tests/src/facing_tests.kama`, the `facing` cases, 12 of them (AUD-30's second part, step 7d). Eight were seen red against a
cone that was kept and changed nothing; the four of what is set, of a random run by hand, of what an update sends and of the
three parameters' ranges are proved by mutation (§ Proved by mutation, A cone, and which way a sound faces):
- a voice at an emitter facing away is at its sound's outer gain from its first frame, whole 10 ms after an update that
  followed a turn to the listener, and so still with the emitter dropped; one at the same place with no emitter is whole;
- turned, moved and its sound's cone set at random before 40 updates, by 16 seeds and three smoothing times, a voice is a voice
  node by hand's given the same, to the bit;
- a cone given as it plays lands in the update that turns its node, so it is never heard by a way its emitter does not face;
  and before the voice starts, from its first frame;
- eight plays one after another on one voice node, with a cone and without, at an emitter and at a position, are each at their
  own level from their first frame;
- an emitter's orientation and a sound's cone are none by default, answered as set by every copy, and `Range` out of range;
- a turn sends a command a coordinate for a sound with a cone, none for one without, and none set as it was;
- in a full mixer the voice facing away is the one stolen, and a play facing away is refused, by which way each emitter was last
  set, an update after it or not; and one silent outside its cone is virtual, and heard once turned;
- the three parameters answer as last set, by an arc tangent, whichever way the listener and the emitter face; a level and a
  pitch by them are a voice's by hand, to the bit; and each has its range, takes no value and is made from a record.

`tests/src/occlusion_tests.kama`, 8 cases, 7 of `occlusion` and one of `air-absorption` (AUD-30's second part, step 7e). Four were
seen red against a mixer that kept what it was told and sent none of it; the four of a random run by hand, of what is sent and of
what is set are proved by mutation (§ Proved by mutation, What muffles a voice):
- moved, occluded and its sound's air absorption set at random before 30 updates, then occluded again and dropped, by 16 seeds, at 1
  and at 100 units a metre, a voice at an emitter is a voice node by hand's given the same, to the bit;
- eight plays one after another on one voice node, behind a wall, 50 m of air off, both, neither, unplaced and at a bare position,
  are each heard as their own from their first frame;
- in a full mixer the voice behind a wall is the one stolen, and a play behind one is refused, by what each emitter was last told, an
  update after it or not; and one behind a level of 0 is virtual, and heard once there is nothing before it;
- with room in the backlog for two commands, one or none at an update, a level and a cutoff land there or a quantum later, and a
  level set as it was takes no command, as an unplaced sound's voice does not;
- an emitter's, a sound's and a mixer's settings are open by default, answered as set and refused out of range.

`tests/src/pool_tests.kama`, the `pool` cases, 17 of them (decisions 119 and 121). Twelve were seen red against a stub,
the mixer that made a play's nodes at the play with `fadeCapacity` alone added, and with them the eight cases of the
lists above whose contract the pool changed: the mixer's three, the voices' refused plays, the steal's room, the
buses' graph refusals and their memory, and the emitters' placed play. The sum's case, and the random case held to the
bit where it had been held within a rounding, were then seen red against the pool whose voice nodes kept their places
in the render's order (§ The render's order): "held 1.0000001 at frame 384 where 1 was due", and the random case's
frame 385. Each is proved by mutation (§ Proved by mutation, The mixer's pool):
- a default mixer, of 64 voices and 16 voice nodes more, holds 82 rows, and its first update reads 82 rows, 82
  connections and 640 parameters of the pool held at most; forty plays later, twenty unplaced into the master and
  twenty placed into a bus, each started on time and ended, it holds those and the bus's two rows and two connections alone, the
  audio side has run no whole search of its order since the bus was made, and a node beside them is `TooManyNodes`;
- a `fadeCapacity` below 0 is `NotSupported`; a context a chunk of parameters short of its voice nodes' is
  `TooManyParameters`, a row short `TooManyNodes`, a connection short `TooManyConnections`, and with a backlog one
  command short of its make's, ten a voice node, the master's four and the one its chain holds back, `TooManyCommands`, for a mixer of one voice
  node and for one of five, each made in a context of exactly its own and each handing the context back with nothing
  of the mixer's left in it; 2^31 − 1 voices and one voice node more is `OutOfMemory` with nothing drawn;
- a mixer of one voice node, in a context of its master's, a bus's and that node's rows alone, plays a placed sound
  at a moving emitter, by a linear distance model, at half its level and off its pitch, into a bus at 0.5, its place
  still gliding at its end; then an unplaced one into the master, heard at its own level in both channels for its own
  256 frames; then a placed one by Web Audio's default distance settings at 4, 0, 0, heard as a panner made by hand
  there from its first frame; then a placed one by the linear model again, at −3, 0, −2, heard as a panner made by
  hand with those settings;
- on a node that played a plain sound out, the same sound again is started with room for three commands, its buffer's
  install, its cue and its start, what a start of the lower tier's takes once its buffer's last playback was read; one
  at half its level with one more; a placed one with four more, its 2D-to-3D level and its place's three; one by a
  linear model of its own settings with four more than that, the model and its three distances; and one into a bus
  with two more than the plain, its cut from the master and its connection; on a node that played a placed sound out,
  the same sound at another place with three more than the plain, its place's alone;
- a voice heard at 0.25, stolen at frame 128 by one heard at 0.125 in a mixer of one voice and one voice node more,
  fades over its sound's 480 frames on its node while the new one starts at 128 on the other, on time, the two summed;
- with no voice node more, the new voice waits, a voice with no start, its clock held at 0 s (rewritten for decision
  116): the fade is heard whole, and the update after the one that read its end starts the new voice, at frame 640;
- a waiting voice stopped is dropped unheard, a second stop `VoiceGone`, and a play after the fade's end starts on
  time, at 768;
- a waiting voice paused is kept past its node's coming free at 640, with no start, and resumed after frame 896 it
  starts there at its full level;
- in a mixer of two voices and no voice node more, two voices started at 0, the first stopped at 128 and the second at
  384, their fades ending at 608 and 864, a play of priority 200 after the first stop and one of 100 after the second
  both wait; the one of 100, though played later, starts at 640 on the node free first, and the one of 200 at 896;
- in a context holding one buffer, three plays in one frame of one priority and level, the first and the third of one
  sound and the second of another, start newest first: the third, then the second, refused with no room for its
  buffer and freed, then the first, on the buffer the third installed, so the first and the third both start at 0
  (written for step 3b, whose first starts' loop stopped at a refusal, seen red there: "the first voice, started after
  the refusal read frame 128 where 0 was due");
- in a mixer of two voices and no voice node more, two voices of 64 frames started at 0 end in the first quantum, so
  the first update reads both ends; two plays after it each start at 128, neither waiting, and are heard together from
  there (AUD-53, proved by mutation there);
- a mixer of one voice node, in a context of four connections, the master's, two buses' and the node's, plays a sound
  of 1 into a bus at 0.5, one into a bus at 0.25, the first again, then one into the master twice, each heard at its
  bus's level alone, 64 frames from the frame its play's update starts;
- in a mixer of one bus, over a context of rows for the master, one bus and one voice node, a voice of 0.5 plays into
  a bus at 0.5, the program's bus and sound are dropped, and the voice is stopped at frame 128: its fade is heard
  through the bus, whole; a bus made while it fades is `TooManyBuses`, the fading voice's node holding the dropped
  one; and one is made within six updates of the fade's end, a sound into it then heard at its level;
- in a mixer of one bus and one voice node, a play into a bus at 0.5, its bus and sound then dropped, is left room for
  0 commands in the backlog, then 1, and so on until its update starts it: each one refused is freed unheard, the
  rooms past its connection and its node's settings refused at its start, on the node it was given, and a bus is made
  within three updates each time, the node at rest holding no bus (decision 129, as amended on 2026-12-25);
- three voices played an update apart in a mixer of three voice nodes, one playing 1 and two 2^−24, half the step
  between 1 and the float32 above it, sum from the third's start to the float32 above 1 where the 1 is played last,
  and to 1 where it is played first: on a fresh mixer, each play on the next voice node, and after two voices of 200
  frames played the update before, which put the first play on the third voice node and the others on the first and
  the second, where the 1 played second sums to 1 too;
- 320 updates of plays and stops at random on a mixer of three voices and three voice nodes more are held to a graph
  of the lower tier made by hand in a second context, a voice node made for each play and never played again: six
  sounds, unplaced and placed by each distance model, at levels and pitches drawn at each play, into the master and
  two buses, each play at a place drawn for it, and a stop now and then. The two renders are one, every frame of both
  channels to the bit; the mixer's context holds its nine rows throughout, and its audio side runs no whole search of
  its order once the buses are made.

## Decoding

**Web Audio's `decodeAudioData`, as a request the program polls** (decision 85), each codec one the program turned on
(decision 83), its buffer at the file's own rate (decision 86). WAV is the first codec, read in kama (decision 84).

### The codecs' flags

- **Each codec is a flag of the package's manifest, off by default:** `AUDIO_WAV` so far. A program turns on the ones it
  plays, in its own manifest, `"flags": { "AUDIO_WAV": { "default": true } }`, or with `--define AUDIO_WAV`.
- **One more flag is the tests' own, `AUDIO_TEST_ORACLES`, off by default** (AUD-53): the lifetime walk's oracle
  (§ The lifetime rule, Tested), which the tests' manifest turns on and no program needs.
- **A codec's kama files are gated on its flag** (`file @compileFor(AUDIO_WAV)`), and a file gated on its negation
  exports the same names reading nothing, so the decode, which every program compiles, compiles either way. A program
  that did not turn a codec on compiles and links none of it, and its decode answers that codec's files as `Encoding`.
- **The package's own `kama check` analyses each codec's files** in the configuration that turns it on, an error there
  tagged with its flag.

### `audio::decodeAudioData`

`decodeAudioData(audioData:, options:)` (an `unsafe fn`, as the byte views it reads are) answers
`Result<DecodeRequest, AudioError>`:
- **It takes the bytes,** a `DynamicArray<uint8>` given in, as Web Audio's detaches its `ArrayBuffer`, and the request
  holds them until it goes.
- **It reads the header at once,** and answers `Encoding`, Web Audio's `EncodingError`, for bytes in no format a codec
  the program turned on reads: no bytes, bytes in no format, a format the codec does not read, or a header cut short.
- **`NotSupported` for a shape no `AudioBuffer` takes** (1 to 32 channels, at least one frame, 3,000 to 768,000 Hz, as
  `AudioBuffer.make`'s), and for a `framesPerPoll` below 1.
- **It draws the buffer's samples from `options.memory` at once** (decision 44), all its channels in one block, and
  answers `OutOfMemory` with no room, nothing then left drawn.
- **It never converts the rate** (decision 86): the buffer carries the file's, and a source plays it at the buffer's
  rate over the context's. Web Audio's converts to the context's; this is the one place the two differ.

`DecodeOptions.make()` has `framesPerPoll`, 65,536 frames by default, and `memory`, the global heap by default.

### `audio::DecodeRequest` and `audio::DecodeStatus`

- **`poll()` decodes up to `framesPerPoll` frames on the calling thread,** into the buffer's planar channels, and answers
  `Pending(framesDecoded:)` with the frames decoded so far, or `Ready(buffer:)` with the `AudioBuffer`, again at every
  poll after. A budget of the whole length decodes it in one poll.
- **`Failed(error:)`** is for a codec that finds its data bad partway. WAV's never does: a file cut short holds the whole
  frames before its end, its length.
- **The samples go back to their memory** once the request and every handle on the buffer are gone.

### `audio::decodeSamples` and `audio::AudioSamples`

**A sound decoded on one thread and played from another,** as a game's loader does: an `AudioBuffer` cannot cross, since
its handles share its samples by a count one thread keeps, and its memory is the program's, whose callbacks one thread
may call.
- **`decodeSamples(audioData:)` decodes the whole now, on the calling thread,** from a `View<const uint8>` it reads and does
  not keep, and answers `Result<AudioSamples, AudioError>`: `Encoding` and `NotSupported` as `decodeAudioData` answers
  them, and `OutOfMemory` with no room for the samples, which are the global heap's. It never converts the rate either.
- **`AudioSamples` is the samples of a sound no buffer holds yet,** owned outright and `Sendable`, so kama lets it cross to
  another thread: `numberOfChannels()`, `length()` in frames, `sampleRate()`, and `view()`, every frame of channel 0, then
  every frame of channel 1.
- **`AudioSamples.make(samples:, numberOfChannels:, sampleRate:)` takes a program's own,** a `DynamicArray<float32>` laid out
  so, made on whatever thread: `NotSupported` for a shape no `AudioBuffer` takes, or a count that is not whole frames.
- **`AudioBuffer.fromSamples(samples:, memory:)` makes the buffer over them, and never copies them:** what it draws from
  `memory` is the two small blocks its handles share, `OutOfMemory` with no room for them, the samples then gone. A write
  while a source plays them goes to a copy drawn from `memory` (decision 45). They go back to the heap at the last drop.
- **`take()` gives the samples out,** for a program that keeps its sounds in a type of its own, and leaves none: a buffer over
  what is left is `NotSupported`.
- **Web Audio has no such type.** A page's `decodeAudioData` works off the page's thread by itself, and an `AudioBuffer`
  cannot be posted to a worker; WebCodecs' `AudioData`, which can, is the nearest.

### WAV

`audio::codec`'s WAV, `codec/wav.kama` under `AUDIO_WAV` (decision 84):
- **It reads** RIFF and RF64 (its sizes in a `ds64` chunk, which a data chunk not the file's last needs); integers of 1
  to 4 bytes a sample (unsigned at 8 bits, signed above; a sample of 12 bits read as the two bytes it sits in, as dr_wav reads it) and IEEE float
  at 32 and 64 bits, plain or under WAVE_FORMAT_EXTENSIBLE, the format then its sub-format GUID's first two bytes. Any
  other chunk is skipped, with its pad byte when odd.
- **It does not read** MS and IMA ADPCM, A-law and µ-law, Wave64, RIFX or AIFF, a float of another width, a WAV of no
  channels, a RIFF that is not a WAVE, or a `ds64` whose data size passes 2^63: each is `Encoding`.
- **A file cut short holds the whole frames before its end,** as dr_wav reads it.
- **Its samples are dr_wav's, bit for bit:** 8-bit `(x - 128) / 128`, 16-bit `x / 2^15`, 24-bit `x / 2^23` and 32-bit
  `x / 2^31` in float64, and float64 rounded to float32.
- **Its loops check their range once,** with an `assert` that traps in every build, then read and write through raw
  pointers with no check of their own; 16-bit samples are `int16` loads on a little-endian target, each on an even byte,
  as every chunk starts on one, and byte by byte on a big-endian one. It writes channel c's frame f at
  `c * frames + f`, in its one pass. Safe kama cannot yet read packed little-endian samples at that speed (KAMA_GAPS.md
  KAUD-19).

### Tested

- **`tests/src/decode_tests.kama`, the `decode` cases,** 34 of them, each WAV written by the cases as a file holds it
  and held to dr_wav's reading of the same bytes, every sample bit for bit (dr_wav compiled into the tests program
  alone, `tests/csrc/drwav_ref.c`, dr_libs' `f12e197`):
  - 8-bit mono, 16-bit stereo past a fact, an odd LIST and a junk chunk, 24-bit stereo of an odd length, 32-bit mono,
    float32 stereo, float64 mono, 24-bit in 6 channels and float32 stereo under WAVE_FORMAT_EXTENSIBLE, RF64, RF64 and
    RIFF with a chunk after the data, and 12-bit samples in two bytes;
  - a file cut partway through a frame;
  - polled 7 frames at a time; polled 300 at a time, `Pending` at 300, 600 and 900, then `Ready`, and `Ready` again; a
    budget of the whole length in one poll;
  - a WAV at 44,100 Hz keeps its rate;
  - the samples drawn from the options' memory and given back once nothing holds them; with no room, `OutOfMemory`,
    nothing left drawn;
  - `Encoding` for bytes in no format, no bytes, MS ADPCM, a float of 16 bits, a file cut before its data, a RIFF that
    is not a WAVE, a `ds64` of 2^63 bytes and no channels; `NotSupported` for no frames, 33 channels, a rate below
    3,000 Hz or of 16,777,217, and a `framesPerPoll` of 0.
  The first 25 were seen red against a stub first (20 failed; the 5 `Encoding` refusals were green against it), and the
  rest were written for mutations.
- **With `AUDIO_WAV` off,** the gate's leg built `--undefine AUDIO_WAV` runs the decode's cases alone
  (`KAMA_AUDIO_TESTS=decode`), its 4 for that build: a WAV is `Encoding`, nothing drawn, and so are bytes in no format,
  no bytes, and a WAV decoded by `decodeSamples`. The leg fails unless all 4 pass, so a build that left the flag on fails
  it.
- **`decodeSamples` and `AudioSamples`:** three layouts decoded by it hold dr_wav's samples, every one, read through a buffer
  over them, and its refusals are `decodeAudioData`'s. The `given-samples` cases: the shapes refused and taken; a buffer
  over them reading them at the address they were at, two blocks and no more drawn from the memory given, both given back
  and the samples with them at the last drop; no room for either block; a function that takes only what is `Sendable`
  handed them; and a source playing them while a write goes to a copy.
- **Proved by mutation** (`.scratch/aud21/mutate.py`, each mutation built natively in debug and its decode cases run):
  25 mutations of the reader and the decode, 25 caught, 4 of them by a trap (a `ds64` past 2^63 cast, a WAV of no
  channels dividing by zero, and the range's `assert`, twice). One more, the decode's own integer check of the rate,
  survived: casting a rate to float32 rounds rather than traps, and the shape's check refuses it, so the check was
  removed.

## The device

**The device a real-time context is handed** (decision 53), decision 17's device seam, and a device a test drives by
hand. Built before the context, which is its first user, so the context's own logic can be tested without hardware.

### `audio::AudioDevice`

- **A contract a device implements:** miniaudio's natively, the Wasm Audio Worklet's on the web, a console's in its own
  package, and kama backends later, each one more implementation. A program hands one to its context.
- **`open(request:, render:, user:)`** answers `Result<DeviceFormat, DeviceError>`: the device opened for a
  `DeviceRequest`, its callback `render` handed `user` on every call, once. `NotSupported` for a request it cannot
  play, `NoOutput` for one it could if the machine gave it an output, `NoWorkletInstance` for one it could on a page if
  the program had handed it one, and `InvalidState` once it has been opened or closed. It is `unsafe`, as its user
  pointer is raw.
- **`start()` and `stop()`** answer `Result<Unit, DeviceError>`, `InvalidState` before the open or after the close; a
  start while running and a stop while stopped are taken and change nothing.
- **`close()`** stops it for good: every call after it is `InvalidState`, and a second close changes nothing.
- **`DeviceRequest.make(channels:)`** is what a program asks for: `channels`, `sampleRate` in whole hertz, 0 by default
  for the device's own (miniaudio's convention), `period`, the frames a callback is asked for, 128 by default, the
  engine's block (decision 15), `latencyHint` (decision 67), and `eventCapacity`, the events it keeps for the program
  between two reads, 8 by default (decision 101). A request only: **`DeviceFormat`** is what the device gave, its `sampleRate`, `channels`
  and `period`. A device may keep its own rate whatever is asked, as one in shared mode does, and the context converts
  (decision 54).
- **`LatencyHint`** is Web Audio's `latencyHint` (decision 67): `Interactive`, `Balanced` or `Playback`, its
  `AudioContextLatencyCategory`, or `Seconds(seconds:)`, `Interactive` by default. A device hands it on where its
  platform takes one, as the web's `AudioContext` does. Natively the period asked is the latency, so `MiniaudioDevice`
  takes the request's period whatever the hint, as Firefox ignores it.
- **`DeviceRender`** is the callback's type, `@foreignEntry @noheap @noparks`: a device runs it on a thread kama did not
  create, and it neither allocates nor waits (decision 11). It is handed the user pointer, `output`, `channels`,
  `frameStride`, `channelStride` and `frames`, and writes channel c's frame f at
  `output[f * frameStride + c * channelStride]`, as `RateConverter.pull` writes. miniaudio hands interleaved frames, and
  the Wasm Audio Worklet each channel's frames one after another, so a stride for each covers both.
- **`state()`** answers its `DeviceState`, so a context reads at each update where its device is, a change it did not
  ask for included (decision 57).
- **`timestamp()`** answers a **`DeviceTimestamp`** (decisions 58 and 59) with four fields:
  - `frame`: a frame of its callbacks' stream, counted from 0 at the first frame its callback was asked for after the
    open;
  - `nanos`: when it is heard, in nanoseconds on kama's monotonic clock (`std::time`'s `monotonicNow`);
  - `latency`: its output latency, in nanoseconds from a callback to its first frame heard;
  - `known`: false until it has heard a frame.
- **`nanosNow()`** answers the moment now in nanoseconds on the clock its timestamps and events are told on (decision 137),
  kama's monotonic clock for a real one: what a context lays the frames rendered against, to say how late a change lands.
- **`underruns()`** answers a **`DeviceUnderruns`** (decisions 15 and 59): the `events` it ran dry, the `frames` it
  missed, and the `total` it played, the missed among them, at its own rate. `known` is false where it cannot count
  them, as a page in Firefox cannot.
- **Each device answers both from where it learns them,** and a context reads them at each update:
  - the web's device from the page's `getOutputTimestamp()` and `playbackStats`;
  - a native one from what its callback recorded;
  - a manual one as it is told.
- **Neither is `const`:** a device that learns them on its callback's thread reads them through a crossing, whose
  reading side moves (an atomic's load, a triple buffer's take).
- **`pagePort()`** answers the port it carries on a page that cannot be isolated, or none (decision 71): with one, the
  context's audio side is the far side's, reached by messages over it (§ The page route by message).
- **`takeEvent()`** answers the oldest of its events not yet taken, or none (decision 101): what happened to it that the
  program did not ask for, kept in order from the open up to the request's `eventCapacity`, each taken once. A
  **`DeviceEvent`** is its `kind` and `nanos`, when, on kama's monotonic clock. **`DeviceEventKind`** is:
  - `Failed`: it failed, and stopped, as a page's `AudioContext` fires `error` and is left suspended, or it would not
    start again;
  - `Lost`: its output went, a stop the program did not ask for;
  - `Rerouted`: it moved to a new default output, and plays on there.

  **`eventsDropped()`** counts those it had no room to keep, since the open; one past the capacity is dropped, and
  never waits. An interruption is not an event: it shows in `state()`.
- **`DeviceError`** is `NotSupported`, `InvalidState`, `OutOfMemory`, `NoOutput` or `NoWorkletInstance`;
  **`DeviceState`** is `Unopened`, `Stopped`, `Running` or `Closed`.
- **`NoOutput` is the machine's, never the request's** (AUD-56): it has no sound output, or its default would not open. A
  program tells it from a wrong option, and may go on without sound. A context's make answers it as
  `AudioError::NoOutput`. The name is the package's own: Web Audio gives a missing output none, and says it by an `error`
  event with no reason. On a page it is a browser's that gives no context at all, or one whose destination's
  `maxChannelCount` is 0, as Firefox 160's is with no audio backend. Chrome with its output turned off gives one of two
  channels, and plays it to nothing (RESEARCH.md § 20.3), so a page there is never told.
- **`NoWorkletInstance` is the program's, never the request's** (AUD-58): the page shares no memory with its audio
  thread, and `WebAudioDevice` was handed no worklet instance to mix there. A program built only for an isolated page
  tells by it that the page it was served to is not one. A context's make answers it as `AudioError::NoWorkletInstance`. The web's
  alone.

### `audio::ManualDevice`

- **A device that runs its callback when a program calls `render(frames:)`,** on the caller's thread, as a device's
  thread would: once a call, for any count of frames from 1 to its most, the count changing call to call as a device's
  may. It runs only while started, and answers whether it ran.
- **`ManualDevice.make(options:)`** from **`ManualDeviceOptions.make()`**, whose fields are its own `sampleRate`, 48 kHz
  by default; `keepsRate`, whether it answers its own rate whatever is asked, false by default; `channels`, the most it
  plays, 2; `interleaved`, its layout, frames of channels (true) or each channel's frames in a row; `mostFrames`, the
  most frames a callback asks for, 4,096; `countsUnderruns`, whether it can count what it misses, true by default; and
  `memory`, the global heap by default. `NotSupported` for a rate outside
  3,000 to 768,000 Hz, channels outside 1 to 32, or no frame a callback; `OutOfMemory` with no room for its frames or
  the block that shares them, and for frames no `isize` can count, and then nothing is left drawn.
- **It answers a request** with its own rate when none is asked or it keeps its own, else the rate asked; the channels
  asked, refusing more than it plays as `NotSupported`; and the period asked, or its most frames when that is fewer.
- **An interleaved device hands a frame stride of the channels and a channel stride of 1; a planar one a frame stride of
  1 and a channel stride of the frames asked,** so the stride changes call to call, as a worklet's would.
- **Before each callback its frames are NaNs,** so a frame the callback leaves is seen: `sampleAt(channel:, frame:)`
  reads what the last callback left, `None` outside the channels and frames it was handed. `callbacks()` counts the
  callbacks run, `openedWith()` is the request it was opened with (before the open, one of its own channels with every
  default), and `state()` is its `DeviceState`.
- **Its open draws a ring of the request's `eventCapacity` events** from its memory (decision 101): a capacity below one
  is `NotSupported`, and no room for the ring `OutOfMemory`, each leaving it unopened and nothing more drawn.
- **It is told what a real device learns** (decision 59):
  - **`hears(frame:, at:, latency:)`** sets what `timestamp()` answers until it is told again: that frame of its
    callbacks' stream is heard at `at` nanoseconds, with that latency;
  - **`clockTo(nanos:)`** sets what `nanosNow()` answers until it is told again (decision 137); untold, it answers the time
    the frames its callbacks were asked for take, so a context on it is never late;
  - **`misses(frames:)`** adds a miss of that many frames, an event, answering whether it was taken. It is refused for
    no frame, and on a device made not to count, whose `underruns()` is then unknown.

  **`happens(kind:, at:)`** keeps an event of that kind at `at` nanoseconds for `takeEvent()`, answering whether it was
  kept: false before the open, and with no room, which counts it dropped (decision 101). It changes nothing else, so a
  case moves its state as the event would, by `stop()` or `close()`.

  All are told on the thread that reads them. It counts every frame its callbacks were asked for through an atomic
  that the rendering thread adds to, so `underruns()`' `total` can be read from any thread.
- **On the page route** (`byMessage`), it carries a port and a far side, run by `renderFar(frames:)` (§ The page route by
  message), and `render` answers false.
- **A counted handle,** `Copyable` with a bare hand-off that moves: `copy d` is the same device, so a test keeps one copy
  to drive while a context holds another. Its frames and the block that shares them are drawn at the make from the
  program's memory (decision 36), and go back at the last drop.
- **Tested** (`tests/src/device_tests.kama`, the `device` cases, 18 of them, each seen red against a stub first but the
  unknown device's, which the mutation pass holds, and `boxDevice`'s, written after it, seen red against two mutations):
  - a make refuses a rate outside the range, no channel, 33 channels and no frame as `NotSupported`, and takes each edge;
  - memory with no room is `OutOfMemory` at every budget short of the device, leaving nothing out, and so are 2^62
    frames of one and two channels and 2^58 of 32, without asking the memory;
  - opened with no rate asked, it answers its own, the channels and the period asked, and is stopped, the callback not
    run; opened through the contract, as a generic `D: AudioDevice`;
  - it answers the rate asked, or its own when it keeps it, the edges of the range taken, and a period no longer than
    its most;
  - a request of no channel, more than it plays, no period or a negative one, or a rate outside the range is
    `NotSupported` and leaves it unopened, so a request it can play is then taken;
  - its calls answer in order: a start or stop before the open and a second open are `InvalidState`, a start while
    running and a stop while stopped are taken, and after a close every call is `InvalidState`, a second close taken;
    a device closed before it was opened cannot be opened;
  - the callback runs once a render, only while started, never before the open or start, after a stop or a close;
  - the callback has its user pointer, the channels asked (one of a device's two) and the frames of each render;
  - an interleaved device of three channels opened for two hands frame stride 2 and channel stride 1, and a planar one
    frame stride 1 and the frames asked, 441 then 128; each callback's frames are read back where it wrote them;
  - a render runs at 1, 127, 128, 129, 441, 4,096 and 255 frames, each as asked, and refuses 4,097, 0 and -1;
  - a callback that writes a channel on odd calls only leaves it NaN on the even ones, in either layout;
  - opened through one copy, started through another and rendered through a third, each sees one device; it draws two
    blocks at the make, at least its frames' 4,096 bytes, and a third at the open, the ring its events are kept in; the
    copies' drops give none back, and the last drop gives back all three;
  - `boxDevice` boxes it in one block of the program's memory, the same device behind the box as a copy kept outside it,
    and the box's drop gives back that block and the device's two; with no room it answers `None` and drops the device,
    nothing left out of either memory;
  - a `RateConverter` from 44.1 kHz pulled in the callback of a 48 kHz device, 441 frames a render, writes the same
    samples interleaved and planar, bit for bit, and each channel's constant after its first frames;
  - its timestamp is unknown and zero until it is told, then what it was last told, through any copy;
  - it counts the frames its callbacks were asked for (128, 100 and 1 make 229) and each miss it is told of, an event
    and its frames in all it played. A miss of 0 or -3 frames is refused, and a render it does not run counts nothing;
  - one made not to count answers unknown, and takes no miss.

  And a `device-error` case (decision 101): an open asking to keep no event is `NotSupported`, and one whose memory has
  no room for its events' ring `OutOfMemory`, each leaving it unopened and nothing more drawn, so an open with room is
  then taken, the ring its one more block.

### `audio::MiniaudioDevice`

- **The package's device natively** (decisions 17 and 53): miniaudio 0.11.26's device layer, vendored pristine in
  `third_party/miniaudio/` by `tools/vendor-miniaudio.sh`, through the package's C seam, `csrc/kama_audio_miniaudio.c`.
  Its file is gated `!ARCH_WASM32`, so nothing of it reaches a web build.
- **`MiniaudioDevice.make(options:)`** from **`MiniaudioDeviceOptions.make()`**, whose fields are `nullOutput`, false by
  default, and `memory`, the global heap by default:
  - **the platform's own backends,** every one miniaudio has here but its null one. So a machine with no output refuses
    the make (`NotSupported`) instead of playing to nothing, as miniaudio would given no list;
  - **miniaudio's null device when `nullOutput`,** which plays to nothing on a timer: the seam's smoke test, on any
    machine;
  - **`OutOfMemory` with no room in the memory,** and then nothing is left drawn.
- **Its memory is the program's** (decision 36). Four blocks are drawn at the make:
  - miniaudio's context and device, in one block that never moves, since miniaudio points into them, its size and
    alignment answered by the seam;
  - the clock's three copies, in two: their headers and their rows;
  - the state the handle holds.

  A fifth is drawn at the open: the ring its events are kept in, `eventCapacity` slots of the seam's size.

  miniaudio's own small allocations inside its open go to the C heap: its converter, and its device list. miniaudio
  also makes them on CoreAudio's thread when it follows a new default device, where the program's memory may not be
  called.
- **It implements `AudioDevice`, and its order is the contract's.** A context is handed it boxed (`boxDevice`). Its drop
  closes the device before what its callbacks write goes: the state's fields drop in reverse declaration order, and the
  seam's block is declared last, so it goes first, closing the device, as the state's own drop says too.
- **It opens at the device's own rate, whatever is asked** (decision 54), as a device in shared mode does, so the
  context's converter runs and miniaudio's never does. The open asks for:
  - playback, float32, the channels asked;
  - the period asked, as a hint (`noFixedSizedCallback`), since the context's feed serves any count. It answers the
    period miniaudio gave;
  - miniaudio's low-latency profile.

  A request of no channel, more than 32, no period, or a rate outside 3,000 to 768,000 Hz (other than 0) is
  `NotSupported`, and leaves it unopened. A device whose rate falls outside that range is refused the same way, and
  closed.
- **A machine with no output is `NoOutput`** (AUD-56), and leaves it unopened: the make's, where no backend can be made, as
  on a Linux with no audio library; else the open's, where a backend is made and miniaudio's own open then fails. That
  open is reached only by a request in range, whose channels miniaudio converts and whose rate it does not take, so what
  it fails on is the machine; its `MA_OUT_OF_MEMORY` alone is `OutOfMemory`.
- **A start or a stop miniaudio refuses is `InvalidState`:** it refuses a device it has not initialized, or has let go
  of, so before the open and after the close, and on its own account.
  `state()` is miniaudio's own state, read from any thread, through a read-only pointer, so it stays `const`, but
  `Stopped` after a loss until the program starts it again (below).
- **Its events are miniaudio's notifications** (decision 101), hooked at the open (`notificationCallback`), and told on
  whichever of miniaudio's threads tells of one, CoreAudio's own among them:
  - **`stopped` is `Lost`** where the program did not ask for the stop. miniaudio tells of the stops it is asked for
    too, so the seam marks a stop asked from the make until the first start, and from the program's stop and close
    until its next start. A loss makes `state()` read `Stopped` until the program starts the device: CoreAudio's loss
    of a device that is not the default is told while miniaudio leaves its own state started;
  - **`rerouted` is `Rerouted`** where the device plays on at the new default, or the program has it stopped, and
    **`Failed`** where it leaves stopped a device the program started: miniaudio could not start it again there. A
    start miniaudio refuses leaves a device that should run, so a reroute after one is `Failed` too;
  - **a start, an interruption and an unlock are no event.** An interruption shows in miniaudio's state.

  **They cross in the ring the open draws,** a bounded queue of many writers and one reader. Each slot is a count, a
  kind and a time. A writer claims the slot whose count says it is free for its place by moving the index past it with
  a compare-and-swap, writes it, then publishes it by its count, so two of miniaudio's threads telling at once each
  keep theirs whole. The program takes them on its own thread, oldest first, freeing each slot for the lap after. A
  slot not yet taken from the lap before is a full ring: the event is counted dropped, and nothing waits. Each is
  stamped on kama's monotonic clock as it is told, by a `@noheap` reader of it the open hands the seam. A request to
  keep none is `NotSupported`, and memory with no room for the ring `OutOfMemory`, each leaving it unopened with
  nothing drawn.
- **Its callback is miniaudio's data callback.** It hands the context's render interleaved frames (a frame stride of the
  channels, a channel stride of 1). It leaves the floating-point state as the program's (`noDisableDenormals`), so a
  real-time render makes the samples the offline render makes (decision 14).
- **Its timestamp and underruns come from the OS's own output clock** (decision 60):
  - **On CoreAudio, a render notify reads the `AudioTimeStamp`** that miniaudio discards. It is
    `AudioUnitAddRenderNotify` on miniaudio's `AudioUnit`, before each render. `mHostTime` is converted by
    `AudioConvertHostTimeToNanos`, the clock kama's monotonic clock reads on Apple.
  - **`kAudioDeviceProcessorOverload`'s listener counts its underrun events.**
  - **Each callback hands its stamp to the device's `OutputClock` before it renders,** and the clock crosses to the
    program as the latest value, a `TripleBuffer` taken by `timestamp()` and `underruns()`.
  - **The latencies are read at the open:**
    - heard after the stamp: the device's latency and the stream's;
    - heard after a callback's entry: the buffer, the safety offset, the device's latency and the stream's.
  - **On PulseAudio, PipeWire's desktops through `pipewire-pulse` among them, its timing info stamps each callback**
    (decision 78). miniaudio connects the stream without automatic timing updates, so the seam asks for them itself,
    `pa_stream_update_timing_info`, one in flight at a time and at most every 10 ms, only the latest ask's reply
    counting, and none asked before a stop. A reply, stamped on kama's clock as it arrives, says the stream's byte
    `read_index` was entering the sink then, `transport_usec` and `sink_usec` from being heard, as `pa_stream_get_time`
    reckons a position. A callback's first frame is at the stream's own `write_index`, so it is heard after the reply
    by the frames between, less the transport's latency, plus the sink's (`kama_audio_ma_pulse_heard`). A reply from a
    stream not playing places nothing. The two calls are looked up in the libpulse miniaudio loaded, and
    `pa_timing_info` is mirrored, as miniaudio mirrors the types it uses, its layout checked against libpulse 16.1's.
    Its underruns are unknown until their own seam.
  - **Every other backend answers from its callbacks' entries,** placed by their frames from the earliest entry over a
    quarter of a second, plus its buffer (decision 65, `OutputClock`), and its underruns are unknown. So does a callback
    that no stamp came before, as PulseAudio's first ones before any reply. A start of a stopped device begins a new run (`OutputClock.restart()`), while its
    callbacks' thread is quiet.
  - **After a reroute,** miniaudio's new `AudioUnit` carries no render notify. So the device answers from its
    callbacks' entries until decision 17's device-change seams.
- **The seam is glue only,** private to its one unit:
  - the device layer's `MA_NO_*` defines, never in `cflags`, which would reach every unit of a consumer's build;
  - `MA_API static`, so no miniaudio symbol reaches the link, and a program that links its own miniaudio does not
    collide;
  - on Apple, `MA_NO_RUNTIME_LINKING`, with CoreAudio, AudioUnit, AudioToolbox and CoreFoundation as macOS `ldflags`;
  - on Linux, `pthread`, `m` and `dl` linked.
- **Tested** (`tests/src/miniaudio_tests.kama`, the `miniaudio` cases, 11 of them on the native legs, each seen red
  against a stub first but the running device's drop, which the mutation pass holds, and decision 65's, seen red against
  the rule before it, and eight `device-error` cases, each seen red against the seam's empty entries but the two that
  want no event and the one taking events as another thread tells them, which the mutation pass holds):
  - a make on the null device draws its four blocks from the program's memory, refused at every budget short of them
    with nothing left out, and gives them back at the drop;
  - it opens at the null device's 48 kHz when 44.1 kHz is asked, with the channels asked (2, and 1) and the period
    miniaudio gave (256 asked), and is stopped;
  - a request of 0 or 33 channels, no period, or a rate of 2,999, 768,001 or -1 Hz is `NotSupported` and leaves it
    unopened; 32 channels, a period of 1 and the range's edges are taken;
  - its calls answer in order:
    - a start or stop before the open, and a second open, are `InvalidState`;
    - a start while running and a stop while stopped are taken;
    - a running device closed is `Closed`, and every call after it is `InvalidState`;
    - an unopened device closed cannot be opened;
  - its callback runs only while started, never before the start or after a stop, and again after a second start. It
    is handed its user pointer, 2 channels, a frame stride of 2 and a channel stride of 1. A denormal made in it is not
    flushed;
  - the null device's timestamp is unknown until a callback runs. Then a callback entered between the start and the
    read, heard its latency after, frames advancing in time, with one latency throughout; its underruns are unknown;
  - the null device's clock is fed every callback (decision 82), on three fresh devices, each through a stop of 200 ms
    and a start: after each stop, the frame heard and its callback's frames are exactly all the render was handed, and
    each frame heard, its latency taken off, is placed between kama's clock read before its run's start and the read
    after it, which the earliest-phase placement holds whatever the machine's load. The frames' rate over half a second
    is printed, measured and not judged: a null device has no clock but its own thread, so a starved thread plays its
    frames late, and the placement's 1 ms precision is held by the `clock` cases on crafted entries, which the rule
    before decision 65 turns red six ways. Proved by mutation: frames fed off by one, an entry 100 ms ahead of kama's
    clock or behind it, and a start not beginning a new run;
  - a real-time `AudioContext` on it runs at 48 kHz, `Running`, its `currentTime` advancing across updates, with an
    output latency;
  - a running device dropped, with no stop and no close, holds five blocks while it runs, its make's four and its
    events' ring, gives them all back, and runs no callback after the drop;
  - on macOS, the host clock CoreAudio stamps with, converted as it converts them, reads between two reads of kama's
    monotonic clock, 1,000 times;
  - PulseAudio's timing info places a callback's frame (decision 78), on every platform, as arithmetic: 384 frames
    past the read one at 48 kHz, the transport 33 µs, are heard 8 ms less 33 µs after the reply, and behind a sink of
    1,989,739 µs that much later; 4,410 frames at 44.1 kHz, 100 ms; a frame 384 before the read one, 8 ms before the
    reply; an hour into the stream, the same as at its start; 72,001 frames, 1.5 s and a frame; and with no bytes a
    frame, the reply's own moment;
  - its events (decision 101), on the null device, miniaudio's notifications told through a test entry of the seam's
    and a stop made through miniaudio alone, as the OS makes one:
    - a stop told between the open and the first start, the stops and starts the program asks for, and its close, tell
      of no event, and none is counted dropped;
    - a stop nobody asked for is `Lost`, stamped between kama's clock reads around it, and the device reads `Stopped`;
      the program's start then runs it, and tells of none;
    - a stop told while miniaudio says the device runs is `Lost`, and it reads `Stopped` until the program's start;
    - a reroute before the first start, one running, one while the program has it stopped, then a stop nobody asked for
      and a reroute, tell of `Rerouted, Rerouted, Rerouted, Lost, Failed`;
    - a start, an interruption begun and ended, and an unlock tell of none, and leave it `Running`;
    - three told to a capacity of 2 are taken as two, one counted dropped, and once taken there is room for one more;
      a request to keep none is `NotSupported`, and memory with no room for the ring `OutOfMemory`, each leaving it
      `Unopened`, the latter with no block added;
    - two threads telling of a thousand reroutes each at once have all 2,000 taken, none dropped, each `Rerouted` and
      stamped between kama's clock reads around the run;
    - a million reroutes told on another thread to a capacity of 8, taken as they come, as a context's update takes them
      while one of miniaudio's threads tells, are each whole: `Rerouted`, stamped no earlier than the one taken before
      and no later than kama's clock after the run, and each taken or counted dropped. A slot taken before its writer
      wrote it reads as an older event's time, or none.
- **The real-output leg** (decision 61): `tools/test.sh` runs each native build again with `KAMA_AUDIO_TESTS` set to
  `real-output`. That runs only `real output`'s case, on the machine's default output, writing silence:
  - the default output opens at a rate in the range, runs, and is heard on kama's clock ahead of the read (−10 to
    100 ms), with a latency up to 100 ms;
  - over half a second, its frames are heard at its rate to 1 ms, but on an output marked virtual
    (`KAMA_AUDIO_OUTPUT_VIRTUAL=1`, as CI's runners are; decision 79), whose clock is no crystal's: there the rate is
    printed, and the gate says the bound was left out. Any other value of the switch but 0 fails the leg;
  - on CoreAudio and PulseAudio, whose OS gives an output clock, its callbacks were stamped by it;
  - it runs 50 ms more before each stop it reads its clock after, so a read is of the newest clock;
  - a stop of 200 ms and a start miss under 2,400 frames;
  - it stops and is `Stopped`, its callback having run over 1,000 times with 2 channels, no denormal flushed;
  - on CoreAudio:
    - the longest of its latency readings 10 ms apart is the open's buffer, safety offset, device's and stream's
      latency, to 0.5 ms on either side (decisions 87 and 122): a reading runs from a callback's entry to its first
      frame heard, and a callback that starts late only shortens it, so the longest is the one that started on time.
      It reads 21, then on while the longest is more than 0.5 ms under, 221 in all at most, a reading too long ending
      it at once. The count of readings, and the median and the shortest of the first 21, are printed beside it, and
      measure the scheduler;
    - three callbacks stalled for 6 ms each are underruns the OS counts, at least one event, and 1 to 3,000 frames,
      a refusal naming the device's rate and period and what the stop before missed. On an output marked virtual the
      3,000-frame ceiling is left out (decision 93), since a hosted runner's virtual output drops frames of its own
      (CI's macOS runner counted 7 underruns of 3,444 on `45b2b9b`): the case prints the count, and the gate says the
      ceiling was left out and fails if the case never said so. The rule is held on every native leg by a case on
      crafted counts, and the gate's guard on crafted logs;
    - stopped, what it played, less what it missed, is every frame its callbacks were asked for;
    - a period of 1 frame is answered as the one CoreAudio gave, more than 1;
  - elsewhere, its underruns are unknown;
  - whatever the case says, its device is closed before the case's own memory goes, which its callback writes: a case
    that returned early used to leave the device running, writing into a frame that had gone, which a debug build's
    stack check aborted on CI's macOS runner (`Abort trap: 6`). Shown with the latency check forced to fail: the device
    was `Running` after the case, and is `Closed`.

  The leg says how many outputs it lists and whether it ran. The gate fails it if it skipped where it listed an output,
  or, on macOS, where `system_profiler` reports a default output device; a machine with none skips it and says so.
  On this Mac (the Mac mini's speakers, 48 kHz, a period of 128, under the kama session's load):
  - a longest latency of 8.73 to 8.74 ms, 0.9 to 15.8 µs from the open's 419 frames, and every reading within
    −19 to +16 µs of it, idle and beside 14 busy loops (RESEARCH.md § 20.1);
  - frames heard 0 to 7 µs from their rate over half a second;
  - no frame missed across a stop;
  - the three stalls counted as 3 underruns of 876 to 888 frames, RESEARCH.md § 17's 888.

### `audio::WebAudioDevice`

- **The package's device on the web** (decisions 12, 17 and 53): the page's `AudioContext` and emscripten's Wasm Audio
  Worklet, through the package's C seam, `csrc/kama_audio_web.c`, and its page JS, `js/kama_audio_web.js`. Its file is
  gated `ARCH_WASM32`.
- **The shared route, `main` on the page** (decision 12, AUD-29 step 2.1):
  - one build whose memory is shared, which the program asks for with `"AUDIO_WORKLET": 1` and `"WASM_WORKERS": 1` in
    its own manifest's `emSettings`, never the package's (KAUD-5: `emSettings` take no gate);
  - every page-side call goes through the package's JS, built `#if AUDIO_WORKLET`, since emscripten's worklet functions
    exist only then. A program built without it takes the page route (§ The page route on the web), on a page that has
    AudioWorklet; on one that has not, its every open is `NotSupported`.
- **`main` on the page or in a worker** (decision 63, AUD-29 step 2.2). A program that spawns is built threaded, and
  its `main` runs in a worker (`PROXY_TO_PTHREAD`), as kyoten's will. The device learns which at the open
  (`emscripten_is_main_browser_thread()` in a build with pthreads; always the page without them):
  - **every call that acts on the page** (the open's make, the worklet's start and its node, `start`, `stop`, the
    close, and the tests' hint) **goes there through emscripten's synchronous proxy** (`__proxy: 'sync'` in the page
    JS). A call made on the page runs at once, and one made from the worker waits for it;
  - **what only the page can read is published, never proxied:** opened from a worker, the device draws a
    `TripleBuffer` of the page's readings (its timestamp and underruns, one copy) at the open, boxed in the program's
    memory, and the page JS reads the page once each animation frame, and once a second while the page is hidden. Each
    read stores the page's state in the control block and publishes the timestamp and underruns through the device's
    `@foreignEntry` publish, on the page's thread. `state()`, `timestamp()` and `underruns()` take the latest without
    waiting, so a reading may be a frame old, and still exact: it says when a past frame was heard;
  - **once the page's close has resolved, the page publishes the readings, unknown, a last time and stops;** the drop
    ends the publishing at once, synchronously, before the copy goes, so no publish ever writes into memory given back;
  - **opened on the page, it draws no copy and reads the page at the call,** as in step 2.1.
- **`WebAudioDevice.make(options:, module:)`** from **`WebAudioDeviceOptions.make()`**, whose fields are
  `renderReserve`, the bytes of the worklet's stack kept for the render, 64 KiB by default (decision 68), and `memory`,
  the global heap by default; and `module`, the page route's worklet instance's URL (decision 75), which the shared
  route never reads: "" for a program never served to a page that cannot be isolated, whose open on one is
  `NoWorkletInstance`. A parameter of the make, not a
  field of the options, since a `string` would make the options own memory. A negative reserve is `NotSupported`.
  Nothing is drawn at the make.
- **It implements `AudioDevice`, and its order is the contract's.** A context is handed it boxed (`boxDevice`).
- **The open:**
  - **a request of no channel, more than 32, no period, a rate outside 3,000 to 768,000 Hz (other than 0), or a
    latency in seconds that is not finite is `NotSupported`,** and leaves it unopened;
  - **it makes the page's `AudioContext`,** suspended at once, at the rate asked (none for the page's own), the
    request's `latencyHint` (decision 67) and its period as `renderSizeHint`, asked again without the hint where a
    browser refuses it, with the channels asked set on its destination. A rate the page refuses is `NotSupported`, and
    so are more channels than the destination's `maxChannelCount`, the context closed. Where the page refuses both, it is
    asked for a plain one, which is closed at once: a page that refuses that too gives none at all, and is `NoOutput`,
    as is one whose destination takes no channel, its context closed;
  - **it draws one block of the program's memory** (decision 36), 16-aligned: a control block and the ring its events
    are kept in (decision 101), `eventCapacity` slots of 16 bytes, then the worklet thread's stack, sized for the context's quantum (decision 68): emscripten's copy of each quantum's frames
    (`channels × quantum × 4` bytes) and its one output's `AudioSampleFrame`, 16-aligned, then the reserve, then what
    sits below the render's stack (RESEARCH.md § 18.3): the worker's TLS (`__builtin_wasm_tls_size()`, 16-aligned), in a
    build with pthreads 1 KiB for the worklet thread's record and its TSD slots (656 bytes on emsdk 7.0.0), and 256
    bytes for the seam's own callback's frame, so the whole reserve is the render's. With no room it is `OutOfMemory`,
    the context closed and nothing drawn. Opened from a worker, it also draws the page's published copy: three headers
    and three rows, and the box over them;
  - **it answers the context's rate, the channels, and its quantum,** `renderQuantumSize` where the browser gives one,
    else 128: 128 in both pinned browsers;
  - **then the worklet's thread, its processor and a node of the channels asked, connected to the destination,** each
    asynchronously, so callbacks begin once they are up.
- **`start()` and `stop()` resume and suspend the page's context,** `InvalidState` before the open or after the close.
  Each records the program's wish in the control block (decision 70).
- **The first gesture's unlock** (decision 70, AUD-10, AUD-29 step 2.3). A browser keeps a page's sound suspended until
  the user's first gesture, and a `resume()` asked for before it stays pending after it (RESEARCH.md § 7.2):
  - **the open adds a one-shot listener to the document,** in the capture phase, for the first `pointerdown`, `keydown`
    or `touchend`. Inside the handler it resumes the page's context if the device is started then and not closed;
  - **a device opened and not started, or started and stopped, stays `Stopped` and silent through the gesture;**
  - **after the page's first gesture a start resumes on its own,** since the page keeps its activation;
  - **the close removes the listener.**
- **Its callback is the worklet's process:** handed the node's one output, planar, a frame stride of 1 and a channel
  stride of the quantum (decision 53).
- **A close stops the render at once** (decision 66):
  - it raises a flag at the block's base and waits for a callback already rendering, so no render follows its return.
    A callback marks itself inside before it reads the flag, and the close raises the flag before it reads the mark,
    both sequentially consistent; a later callback writes nothing, which the browser plays as silence;
  - then it closes the page's context, which resolves later, at once if the worklet's start has ended, and otherwise
    from the start's last step (decision 80): the close and the start's end settle it with one atomic word, so
    whichever comes second makes the close, and the worklet answers every step of a start before its context closes.
    Chrome left the processor's step unanswered for a context closed while it was asked for, so the device never read
    `Closed`. A second close changes nothing.
- **`state()` is the page's,** a context suspended or interrupted `Stopped`, while it is open:
  - **after a close it is `Stopped` until nothing of the worklet can touch the block,** then `Closed`: the page's close,
    made once the worklet's start had ended, has resolved. The worklet's answer to the processor ends the start, since
    its messages come in order after its boot, which writes to the stack; so the processor is asked for once the thread
    has started, after a close too;
  - **a start that failed is `Closed`,** since the device can never play; a device closed before its open is too.
- **The drop** closes it if the program did not, then gives the block back once `state()` would read `Closed`, and
  keeps it otherwise (decision 66): a drop before then never risks a late write into memory given back. Whether it was
  is read straight after the close, before the page is waited on again; then the page's publishing ends.
- **In a build with pthreads the block is kept for good** (decision 69): emscripten's worklet start links the worklet
  thread's record from the stack's low end into the program's thread list and never unlinks it, so the next worklet's
  start would write into a block given back. One block for each device opened, for the program's life.
- **`timestamp()` is the page's** (decision 63), read at the call on the page, or the latest the page published:
  - its frame is the output timestamp's `contextTime` times the rate, less where the device's frames are placed: the
    greatest of the worklet's `currentFrame` less the frames rendered before it, read at every callback for the
    context's life (decision 125). Chromium's render thread sets `currentFrame` only when it takes the graph's lock on a
    try, so a read can lag by quanta but never leads, and a lagging read only lowers the value (RESEARCH.md § 18.6).
    The frame is known from the first callback, and steps back only by a lag that callback's read hid;
  - its moment is `performanceTime` on kama's clock, the page's `emscripten_get_now()` read with it less the
    timestamp's age (RESEARCH.md § 18);
  - its latency is the page's `outputLatency`;
  - it is unknown until a callback has run and the page says a frame was heard, and after the close.
- **`underruns()` are Web Audio 1.1's `playbackStats`** where the page has them (Chrome): their events, and their
  durations at the context's rate as frames; unknown where it has none (Firefox).
- **Its events are the page's context's `error`** (decision 101), which Web Audio 1.1 fires with no cause where the page
  has it: Chrome since 128. Firefox has none, so a device there tells of none.
  - **The start adds a listener for it** on the page's context, on either route. Nothing is kept after the program's
    close: the close first marks the context quiet, in a synchronous call on the page, and a reading made after keeps
    nothing and touches nothing, though the page's own close may wait for the start under way (decision 80). So no
    reading reaches a block a drop gives back once the page's close resolves.
  - **Its time is read as it fires,** on kama's clock (the page's `emscripten_get_now()`, as the timestamp's), and the
    state it left once the task that fired it has ended: Chromium sets the state after the event's dispatch
    (RESEARCH.md § 22).
  - **It is `Rerouted` where the context still runs,** as Chromium's does once it moved to a new default output, or
    where the program has it stopped, and **`Failed` where it left stopped a device the program started.** A device
    started before the page's first gesture is held stopped by the browser, so an error then is `Failed`, though the
    gesture would run it.
  - **They are kept in the block's ring,** on the page's thread, and taken on the program's, one writer and one reader,
    oldest first; one told to a full ring is counted dropped, and nothing waits. A request to keep none is
    `NotSupported`, and leaves it unopened with nothing drawn.
- **The tests' seams** (`friend`s): the block's bytes, the destination's channels as the last open read them, the
  latency hint the page's context was made with, the guard alone, the page's context still running, the stack left
  below the worklet's first callback, what the open drew for the page's published copy, in bytes and blocks, an `error`
  fired at the page's context as a browser fires one, and the page's context suspended behind the program's back.
- **Tested** (`tests/src/webdevice_tests.kama`, the `web device` cases, 15 of them) in the gate's browser leg (decision
  64): `kama run tests/kama.json --target WASM --headless -- web-device <kind>`, in each browser `tools/browsers.mjs`
  names, debug and release, each with `main` on the page and in a worker (`--define MAIN_IN_WORKER`, a build that
  spawns), on std::app's loop, each case within 8 s, the run held to the 15 names the file has and to the build and
  placement it says it ran. A run that fails keeps its evidence in `tests/out/evidence/web-<kind>-<mode>-<device or gesture>-<where>/`, and
  one that passes leaves none: what `tools/stall-watch.sh` took at its first failed case (the run's processes, their
  threads and their CPU, and on macOS a sample of each, while the later cases wait out their seconds), and in Firefox its
  audio graph's log (`MOZ_LOG` `MediaTrackGraph` at Debug); the watcher is held to 3 crafted runs in `tools/test.sh`.
  A failed Firefox run whose page's graph log shows an audio driver started and its fallback clock never stopped is
  named Firefox's own fault, its lost first stream (RESEARCH.md § 18.3), by `tools/firefox-stall.sh`, held to 6 crafted
  logs, and it still fails.
  **On each browser's fake output** (decision 91), under `KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1`, which CI's macOS runner
  sets where the leg runs:
  - each of the leg's runs, the device's, the gesture's and the page route's, is handed its browser's fake output by
    `tools/browsers.mjs fake`: Firefox's mock context (`--firefox-pref media.cubeb.force_mock_context=true`), and every
    Chromium's output disabled (`--chromium-arg --disable-audio-output`). Each renders Web Audio on the browser's own
    timer with no device below it (RESEARCH.md § 20.3);
  - the program is told with `fake-output` after the browser's kind, and each run says it heard it;
  - in Firefox, whose mock reports no latency, the timestamp's latency bound is left out, the case's other checks
    still run, and the run says so. The mock's 0 is held in its place, which says the fake output reached the browser:
    Firefox's real output reads 11.4 ms. Chrome for Testing reads 16 ms on either, so its fake output cannot be told
    from the page, and the one line that hands every browser its options is held through Firefox's;
  - in Firefox, whose mock renders 10 ms at a time and then sleeps 10 ms, so that its clock runs slower than real time
    by what the machine adds to each (RESEARCH.md § 20.4), the page route's two checks that take the page's seconds as
    the audio's are left out (decision 94): the handed-back case's 100 posts a second, and the stalled case's catch-up
    within a second. Each case's other checks still run, and the run says so;
  - the gate prints each skip, and fails a run that never said it heard the switch, or a Firefox run whose case passed
    and never said its check was left out, or a run that left a check out on real output or in another browser
    (`fakeSays` and `mockSkip`, held to 18 crafted logs);
  - 0 or unset is real output, and another value fails the leg (`fake`, held to 6 crafted cases). Real output in the
    browsers is held at this Mac's full suite.
  With `main` in a worker, the first 13 were seen red first, every open `NotSupported`, since the
  worker has no `AudioContext`. The
  first 12 were seen red against a stub first, the tests program built without `AUDIO_WORKLET` so that every open was
  `NotSupported`; the guard's case was written for the mutations the first pass missed. The two error cases (decision
  101) were seen red against the device that kept no event. Each case shows:
  - a request of no channel, 33 channels, 2,999 Hz, 768,001 Hz, a period of 0 or a latency of +∞ seconds, and 32
    channels on a destination that takes fewer, are `NotSupported`; it stays unopened, drew nothing, and left none of
    the page's audio objects (seams count emscripten's table, contexts and nodes, and the page's contexts the package
    made that no close reached);
  - a start and a stop before the open, a second open, and every call after the close are `InvalidState`; a device
    closed before its open is `Closed` and cannot be opened; the closed device reads `Closed` once the page's close
    resolved, and by then the page has closed its context and forgotten it and its node;
  - 1,024 bytes of room is `OutOfMemory`, nothing left drawn or on the page, and a negative reserve is refused; in a
    threaded build, room for the block and none for the published copy is `OutOfMemory` too, the block given back;
  - one channel with the reserve draws `reserve − quantum × 4` bytes more than two channels with none, which draw a
    control block and a stack holding their frames, its struct and what emscripten keeps below them, at most 1.5 KiB;
    both drawn from the memory, with a published copy each opened from a worker and none on the page; and the tests
    program carries 4 KiB of thread-locals of its own (`tests/csrc/thr.h`), as a program's C library may, which the
    stack is sized for too; and closed during their start, each page's close made only once its start had ended
    (decision 80), then dropped once `Closed`, they give every block back, but keep both in a threaded build (decision 69), and once
    another device's worklet has started and called back, half a second later, nothing has written into the blocks
    given back: the memory poisons a block given back and never reuses it, so a worklet booting onto a stack given
    back, or a later worklet linking its thread after one, would be seen. That later device's stack, below its first
    callback, holds the whole reserve and at most 1.5 KiB more;
  - the request's `latencyHint`, each category and 0.08 s, is the one the page's context is made with;
  - the callback is handed the quantum's frames, 128, planar, of the 2 channels opened;
  - opened and not started it is `Stopped` and silent for 300 ms; started it is `Running` and calls back; stopped it is
    `Stopped` and calls back at most once more in 300 ms; started again it calls back; once `close()` returns it is
    `Stopped` and renders nothing for 300 ms, then reads `Closed`;
  - dropped once the page's close resolved it gives its block back, but keeps it in a threaded build, and dropped at
    once it keeps it, and 300 ms on nothing has written into what it gave back, from a memory that poisons it: in a
    worker, the published copy, which a publishing not ended by the drop would write into at its next frame;
  - its guard alone, a callback held mid-render, returns only once that callback has ended, and no callback ends after
    it for 300 ms, the page's context still running;
  - its timestamp is unknown before a frame is heard, then known: its frame within a second before the frames asked,
    its moment no later than now and within a second before it, and its latency 1 ms to 1 s, but on Firefox's mock
    output, which reports none (decision 91);
  - its underruns are known in Chrome for Testing and unknown in Firefox, the leg told which browser it runs in, with
    no more frames missed than played, and so are a running device's read alone, no timestamp read before them;
  - an `AudioContext` made over it renders: its `currentTime` past 0.25 s, and its output timestamp after 0 s, no later
    than its `currentTime`, and heard within a second of now;
  - its errors (decision 101), each an `error` fired at the page's context as a browser fires one, its kind read once
    the task that fired it has ended, and stamped between kama's clock reads around it: opened and not started it tells
    of none, then an error is `Rerouted`; started and running, `Rerouted`; its context suspended behind the program's
    back and read `Stopped`, `Failed`; none counted dropped;
  - a request to keep no event is `NotSupported`, unopened with nothing drawn; one keeping 2 draws a block 96 bytes
    smaller than one keeping 8, the ring's 16 bytes an event; told of three, it keeps two and counts one dropped, and
    once taken keeps one more; after its close an error is kept as nothing, and so it is by a device closed at once
    after its open, its start under way.
- **The gesture's cases** (`tests/src/webgesture_tests.kama`, the `web gesture` cases, 5 of them) run in the leg's
  gesture runs, `-- web-gesture <kind>`, debug and release in each browser, with `main` on the page and in a worker
  (decision 63): kama's runner makes the trusted click in either placement since 0.9.1097 (KR-484, KAUD-16's fix).
  - **The run puts the browser's own rule back** after kama's headless switch: Chromium's
    `--autoplay-policy=document-user-activation-required`, and Firefox's `media.autoplay.default=1` and
    `media.autoplay.block-webaudio=true`.
  - **One sequence, as a page has one first gesture:** three devices are opened; one is started, one started and
    stopped, one left alone; then one trusted click from `kama run`'s runner (std::app::runner, KR-378).
  - **The page stops the click's propagation** at the document's body, as a game's input may, so the unlock is held to
    hear it in the capture phase: the tests' JS adds that handler on the page's thread, proxied there from a worker
    (`audiotests_stop_gesture`), where `emscripten_run_script`, which runs where `main` does, met no `document`. Seen
    red first with `main` in a worker ("document is not defined"); the unlock moved to the bubble phase fails the
    click's case there, as on the page.
  - **Seen red first:** with no listener, the device started before the click stayed `Stopped` after it, with no
    callback.

  Each shows:
  - started before any gesture, a device stays `Stopped` and calls nothing back for 1 s;
  - one trusted click runs it: `Running`, and calling back;
  - a device opened and not started stays `Stopped` and silent through the click;
  - a device started and stopped before the click stays `Stopped` and silent through it;
  - started after the click, a device runs with no further gesture.

### `audio::rt::OutputClock`

- **A native device's output clock, folded on its callback's thread** (decision 60): which frame of its callbacks'
  stream is heard, and when, and the frames the OS says the device missed. Public for decision 31's reasons for
  `audio::rt`: a console's package implementing `AudioDevice` over its own OS clock folds it the same way. A plain
  value, crossed whole to the program's side.
- **`OutputClock.make(rate:, heardAfter:, entryLatency:)`:** the device's frames a second, at least 1; the frames from
  the OS's moment for a callback's first frame to its being heard; and the frames from a callback's entry to its first
  frame heard, for when the OS gives no moment. Both are held in whole nanoseconds, to the nearest.
- **`note(frames:, entered:, stamped:, reaches:, position:)`,** `@noheap`, once a callback before it renders: its
  frames, and its entry in nanoseconds on kama's monotonic clock. When `stamped`, the OS said its first frame reaches
  the device at `reaches` nanoseconds, at `position` on its own count of frames.
  - **A stamped callback's first frame is heard at `reaches` plus `heardAfter`,** its latency running from its entry to
    then.
  - **An unstamped one is placed by its frames** (decision 65; RESEARCH.md § 17.1):
    - its phase is its entry less its first frame's place on the frame grid (whole seconds apart from the rest, to the
      nearest nanosecond);
    - it is heard at that place, plus the earliest phase of its run over the last four blocks of 62.5 ms, plus
      `entryLatency`, and its latency is `entryLatency`;
    - a block begins with the first callback 62.5 ms or more after the last block began, and a fifth drops the oldest;
    - the first unstamped callback, the first after `restart()`, and the first after a stamped one begin a new run;
    - miniaudio's read/write loop enters callbacks in bursts, and the burst's last, entered with the OS's buffer full,
      is the earliest, so `entryLatency`, the buffer, places that callback alone;
    - a run that ran dry, or a device drifting from kama's clock, is followed within the window.
  - **A jump in the OS's count past the frames it was given is frames missed.** It is read only between two stamped
    callbacks in a row, and rounded to whole frames, a step under half a frame being none. A count that goes back is
    never a miss, and the run goes on from it. A jump no `int64` holds (9 × 10^18 frames or more), or one that is not a
    number, is not read.
  - **A start after a stop begins no new run of the OS's count:** CoreAudio's count does not move on while a device is
    stopped. A stop of 200 ms counts no frame missed.
- **`restart()`,** `@noheap`: the next unstamped callback begins a new run. A device calls it when it starts while
  stopped, on the program's side while its callbacks' thread is quiet, since a stop's frames are none of its callbacks'.
- **It answers `known()`, `heardFrame()`, `heardAt()`, `latency()`, `missedFrames()` and `askedFrames()`.**
- **Tested** (`tests/src/clock_tests.kama`, the `clock` cases, 12 of them on every leg, wasm included, each seen red
  against a stub first, or for decision 65's, against the rule before it):
  - at 48 kHz, 243 frames after the stamp and 419 after the entry (§ 17's): a callback entered at 1 ms, stamped at
    4.676 ms, is heard at 9.7385 ms, a latency of 8.7385 ms, and the next one's frame is 128;
  - unstamped, a callback of 441 frames entered at 5 µs is heard 8,729,167 ns later, and the next, entered 1.5 µs later
    against its place, is heard at its place from the first's phase, 17,921,667 ns; the next one's frame is 441, and none
    missed;
  - § 17's stall, the OS's count jumping 296, 300 and 292 frames past callbacks of 128, is 296, 596 and then 888 frames
    missed, of 128,000 asked;
  - an exact step is no miss, and no step is read across an unstamped callback;
  - a count going back from 1,000 to 500 is no miss, and the run goes on from 500 to a jump of 10;
  - steps of 0.4, 0.6, 0.5 and 1.9 frames past are 0, 1, 1 and 2 missed;
  - jumps of 10^300, infinity, not a number and 9.5 × 10^18 are not read, and one of 8.9 × 10^18 is;
  - one frame at 44.1 kHz is 22,676 ns and two are 45,351, each to the nearest, an unstamped frame 1's place there is
    22,676 ns, and a rate of 0 is held as 1;
  - miniaudio's read/write loop simulated: callbacks of 96 frames into a buffer of 8, taken 4 at a time every 8 ms, the
    loop woken up to 3 ms late. After 0.25 s every callback is heard within 1 ms of one place on its frames' grid, its
    latency the open's (the rule before it: 8.9 ms apart);
  - a callback 5 ms late in a run is held to the run's phase, and after `restart()`, or a stamped callback, the next
    is heard at its entry plus the open's latency;
  - a run that ran dry for 10 ms keeps its phase at the next callback, and 0.2 s on places every callback from the new
    one;
  - a device 200 ppm faster is heard at every entry plus the open's latency, one 200 ppm slower within 60 µs of it, and
    a callback 2 ms late a grid step after the one before.

## Rate conversion

**A stream converted between two fixed rates by decision 24's band-limited rung** (decisions 24 and 54): natively, the
real-time context's rate to its device's when they differ. Built before the context, which is its first user.

### `audio::dsp::RateConverter`

- **`RateConverter.make(memory:, channels:, inRate:, outRate:, block:, most:)`** answers `Result<RateConverter,
  RateError>`: a converter of `channels` channels between two rates in whole hertz, input pushed `block` frames at a
  time and output pulled at most `most` at a time. `RateError::BadRate` for a rate below 1, two equal rates, or no
  channel, block or pull; `OutOfMemory` when the memory has no room, giving back what it drew.
- **The kernel is decision 24's at 32 zero crossings:** a Kaiser-windowed sinc (β 10), its cutoff 0.95 of the lower
  rate's Nyquist, read from a table of 512 phases a crossing with linear interpolation between phases. Going down, the
  kernel is stretched by the ratio and its gain divided by it, so the cutoff follows the output's band.
- **The table is computed in float64 and rounded once to float32,** with std's `sin`, so under the program's
  `reproducible-float` every leg makes the same samples (decision 14).
- **Positions step in whole numbers:** an output frame advances the input position by the input's rate over the
  output's exactly, kept as a whole frame and a remainder, so a stream never drifts.
- **Its reach is the kernel's, to the frame:** `span`, the whole part of 32 times the stretch, frames before a position
  and `span + 1` after it, every one of which the kernel can weigh.
- **It is pulled.** `push(input:, at:, channelStride:, frames:)` takes input frames, channel c's frame i at
  `input[c * channelStride + at + i]`; `ready(frames:)` says whether `pull(output:, at:, frameStride:, channelStride:,
  frames:)` can make that many, writing channel c's frame j at `output[(at + j) * frameStride + c * channelStride]`,
  interleaved and planar alike; and `room()` is how many frames `push` can still take. Each frame's taps are computed
  once and applied to every channel.
- **Before the stream it reads silence,** `span` frames of it, so its first frames step in, with a band-limited step's
  overshoot (Gibbs').
- **Everything is drawn at the make from the program's memory** (decision 36): the table (64 KiB), one frame's taps,
  and `channels` rows of input frames, enough for a pull of `most` frames with a block pushed beyond what it needs; the
  rows move down over what is read no more after each pull. `push` and `pull` are `@noheap` and run on the audio
  thread.
- **They never trap:** a push of more than `room()`, or of no frames, takes nothing, and a pull it is not ready for
  writes silence where it writes and moves nothing, as an underrun does.
- **What it keeps and what it lets through:** in the band, a sine's error is below -100 dB and its gain within 0.01 dB
  at 1 kHz and 0.1 dB at 15 kHz, 48 kHz to 44.1 kHz and back; no image folds into the band above -100 dB. Down to a rate
  close below, an input tone in the transition band folds above the band: from 48 kHz to 44.1 kHz no tone can fold below
  20.1 kHz, and a 23 kHz tone's image at 21.1 kHz is left at about -74 dB.
- **Tested** (`tests/src/rate_tests.kama`, the `rate` cases, 11 of them, the first 8 seen red against a stub first, two
  of those sharpened so silence could not pass them, and the last 3 written for the mutation pass's list):
  - a rate below 1 Hz, two equal rates, no channel, block or pull is `BadRate` and draws nothing from the program's
    memory, and 1 Hz to 768 kHz is taken;
  - memory with no room is `OutOfMemory` at every budget short of the converter, leaving nothing out;
  - `ready` and `room` say what `pull` and `push` can do: ready for no frames, not for one until a block is pushed,
    and a push of all its room leaves none;
  - a constant comes out as itself, 48 kHz down to 44.1 kHz and up again;
  - sines of 1 and 15 kHz come out as the same sines, their error below -100 dB, down and up;
  - a 20 kHz tone going from 48 kHz to 32 kHz, whose image would be 12 kHz, is gone below -100 dB beside a 1 kHz tone
    kept;
  - converted in pieces of 37, 441, 1, 1,024 and 128 frames, the samples are those converted at once, bit for bit;
  - each channel is converted alone, and interleaved and planar output are the same;
  - a push past its room, or of 0 or -5 frames, takes nothing, and a pull it is not ready for writes silence and moves
    nothing;
  - the frames before the stream are silence, from memory poisoned with NaNs;
  - going up from 32 kHz to 48 kHz, a 10 kHz tone's image at 22 kHz is gone below -100 dB;
  - the golden `rate-down`: 1 s of stereo, a chirp from 20 Hz to 20 kHz and three tones, converted from 48 kHz to
    44.1 kHz, its hash `663355a3…cf41e6` the same on every leg.

## The real-time context

**Web Audio's `AudioContext`, natively first, rendering on its device's thread** (decisions 10, 15, 16, 53 to 59). Its
audio side is the offline render's, the same engine through the same quantum; what is its own is the device, the FIFO in
front of it, the converter when the rates differ, and the snapshot the program reads.

### `audio::AudioContext`

- **`AudioContext.make(options:, device:)`** answers `Result<AudioContext, AudioError>`, from **`AudioContextOptions.make()`**,
  whose fields are `numberOfChannels`, the destination's channels and the device's asked for, 2 by default;
  `sampleRate`, in hertz, 0 by default for the device's own (decision 54); the offline context's capacities with their
  defaults, `nodeCapacity`, `ringCapacity`, `backlogCapacity`, `connectionCapacity`, `channelCapacity`, `eventCapacity`,
  `bufferCapacity` and `parameterCapacity`; `latencyHint`, Web Audio's, `Interactive` by default, handed to the device in its request
  (decision 67); `copyBudget`, on the page route the bytes of a buffer's samples the far side copies a quantum, 1 MiB
  by default (decision 73); `deviceEventCapacity`, the device's events an update reads and its device keeps between two,
  8 by default, handed to the device in its request (decision 101); and `memory`, the global heap by default.
- **Its device is any `AudioDevice`, boxed in the program's memory** (decision 56): `device` is an
  `Owned<AudioDevice, AudioMemory>`, which **`boxDevice(memory:, device:)`** makes from any implementation, boxing it in
  a block of `memory` (`try new(allocator:) give`) and answering `None`, the device dropped, with no room. A ctor cannot
  be generic, so this is the one generic step. One `AudioContext` type serves every device: its `open`, `start`, `stop`
  and `close` go through the contract's table, and the render through the callback's pointer.
- **A make opens the device and starts it,** running from the make, as a context allowed to start is (decision 16): it
  asks for the context's channels, the rate asked (0 for the device's own) and a quantum's period. The device's callback
  is the context's `Feed`, drawn first, since a callback is fixed at the open and the rate the device gives is known only
  then. The state is drawn at the rate asked, or the device's, and, when the device gave another, a converter
  (`RateConverter`, its rates whole, pulled at most the device's period at a time) boxed in a block of the memory; the
  feed is filled in, and the device started.
- **What a make takes:** the feed's block, the block the device's events are read into, the state's forty-four parts
  (the offline context's, less the offline render's), and with a converter its three parts and its block: forty-six
  or fifty allocations.
- **What a make answers instead:** `NotSupported` for channels outside 1 to 32, a node's channels outside 1 to 32, a
  capacity below one, a `parameterCapacity` below zero or odd, a rate outside 3,000 to 768,000 Hz or not whole, a `latencyHint` in seconds that is not finite (Web
  Audio's IDL `TypeError`, folded in as for a rate; a negative one is handed on, the user agent's to clamp), a request
  the device cannot play, or a device that gives other channels than asked; `OutOfMemory` when the memory has no room, with nothing left drawn; the device's own refusals as
  theirs. A refusal before the open leaves the device unopened; after it, the device is closed. Either way it is dropped.
- **`update()`,** the program's once a frame (decisions 9, 10, 57 and 59) does these in order:
  1. the flush;
  2. the device's state, its events, its timestamp and its underruns read, its latency counted when it knows it;
  3. the way back read;
  4. the freshest snapshot taken;
  5. each parameter's timeline dropping what the snapshot's playhead has passed.

  The device is read before the snapshot, so a frame it says is heard has been rendered by the snapshot read after it,
  and the output timestamp never runs ahead of `currentTime`, however long the program's thread pauses between the two.
- **Its states** (decision 57), **`audio::AudioContextState`**, Web Audio's: `Running`, `Suspended` or `Closed`.
  **`state()`** is what the device last reported at an update, through the contract's `state()`: so a stop, a start or a
  close nobody asked of the context, an interruption or a lost device, shows as one the program asked for does. It is
  `Running` from the make.
- **Its device's events** (decision 101): **`deviceEventCount()`** is how many an update read, oldest first, and
  **`deviceEvent(index:)`** each by its place, `None` outside them; they are answered until the next update, which reads
  those since. An update reads no more than `deviceEventCapacity`, and any past it wait for the next.
  **`deviceEventsDropped()`** is the device's count of those it had no room to keep, as the last update read it. `state()`
  is read as before: an event says why it changed, the state what it is.
- **`suspend()` and `resume()`** stop and start the device at the call, answering `Result<Unit, AudioError>` at once:
  the device's refusal as its name, so `InvalidState` after `close()`, as a device's contract has every call after its
  close answer; a suspend while suspended and a resume while running are taken. The state shows each at the next update.
- **`close()`** closes the device at the call; the state is `Closed` at the next update, and every call after it is
  `InvalidState`, a second close too. Updates go on, the playhead where the device left it.
- **`getOutputTimestamp()`** is Web Audio's **`AudioTimestamp`** (decision 58). It is 0 and 0 until the device has
  heard a frame of the context, and after that has two fields:
  - `contextTime`: the device's frame heard, on the context's clock, in seconds;
  - `performanceTime`: when it is heard, in milliseconds on kama's monotonic clock. That clock is `performance.now()`
    on the web and the OS's monotonic clock natively, the same clock kyoten's `Platform.now()` reads.

  It is read at an update, as the device said then (§ The output timestamp and the playback statistics). A frame the
  device says is heard past the last the context has rendered is held to it, its moment moved back with it by the time
  between (decision 77): `contextTime` is then `currentTime()`, and `performanceTime` still names that frame. So
  `contextTime` never passes `currentTime()`, as Web Audio has it, on the page route too, where the browser's timestamp
  is read live and the snapshot arrives by message.
- **`outputLatency()`** is the device's latency in seconds, as an update read it, and 0 while the device does not know
  it. **`baseLatency()`** is the most the context holds rendered ahead of its device, a constant.
- **`playbackStats()`** is Web Audio 1.1's **`AudioPlaybackStats`** (decisions 15 and 59), or none where the device
  cannot count what it misses. It holds:
  - the device's `underrunEvents`, and the `underrunDuration` and `totalDuration` at its own rate, as the make or the
    last update read them;
  - its latency's `minimumLatency`, `averageLatency` and `maximumLatency` across the updates since **`resetLatency()`**
    that knew it, 0 before one.
- **`currentTime()`** is the snapshot's playhead, whole quanta, over the sample rate, read only at an update;
- **`landing()`** (§ `audio::BaseAudioContext`, decision 137) reads the frames rendered at the call, and its device's `nanosNow()`. The
  frames are the audio side's own count in place, and by message the newest post's, looked at where it waits; so nothing is
  received or taken, and every read of the snapshot stays the last update's. How many frames a clock running from the first reading at the context's rate would have
  rendered is taken from how many were, and averaged over the last 0.3 s, each reading weighed by the time since the one
  before; `late` is how far this one is past that average (`audio::graph::EvenClock`). So a device a little fast or slow is
  followed, and an underrun is let go of in a third of a second. A reading more than 0.25 s from the average, a device or
  a program that stopped, starts it again, on time.
  `sampleRate()` the rate asked or the device's; `numberOfChannels()`; `destination()`; and `stateFor`, as a
  `BaseAudioContext`.
- **Its drop closes the device first,** so no callback runs while what the feed names goes, then gives every block back.

### The audio side and the FIFO

- **`audio::graph::AudioSide`** holds the engine, the command ring's far end, the way back's near end and the snapshot's
  writing side, inside the context's state, one block that never moves. The program side reaches it only through the
  rings' near ends and the snapshot's reading side, so it never reads the engine.
- **The device is handed one callback, `renderFeed`, whose user pointer is the context's `audio::graph::Feed`:** the
  audio side, and the converter when there is one. A feed not yet filled in plays silence.
- **At the device's rate, the FIFO needs no memory of its own** (decisions 11 and 15): a callback renders the quanta it
  needs on the device's thread, and the frames one callback leaves are the rest of the last quantum's destination block,
  which the next callback reads from an offset, under one quantum. A channel the context does not have is silence, and
  a silent or muted destination's block is cleared before it is read.
- **At another rate, the converter is the FIFO** (decision 54): each quantum's block is pushed into it, and it is pulled
  in pieces of at most the device's period, so a callback of any length is served. A converter with no room for a
  quantum pulls silence rather than spin.
- **So a callback never waits for a quantum:** it renders the one it needs.

**A change's landing** (decision 137; `tests/src/bursts_tests.kama`, the `bursts` cases, 7 of them): each of 600 changes sent
60, 144 and 30 times a second to a device that plays 512 or 1,024 frames at once is said to be as late as it lands past the
mean, within 30 frames, 60 for bursts of 1,024, and 75 at 30 a second, where the landings climb a step at a time and the
average follows them some way; and so on a device a thousandth fast. The average is halfway between its first two readings,
begins again after a stop of a second, follows one of a fifth, and moves by nothing at a moment read twice. A landing is at
the frames rendered since the update, by either route, however often it is asked, and leaves `currentTime()` and a source's
`playbackPosition()` the last update's, the next update reading both; and an offline one is at the next frame, never late.

### The output timestamp and the playback statistics

- **The device says when its frames are heard, and the context maps them to its own** (decisions 58 and 59):
  - From the feed's placement on, every frame the device's callback asks for is the context's next one. At the
    device's rate the two match one for one; through the converter they follow the rates' ratio, since its positions
    are exact (an output frame j sits at input position j × r_c / r_d).
  - So the device's frame f is the context's (f − b) × r_c / r_d. Here b is the frames the feed played as silence
    before it was placed (`Feed.before()`), fixed before the device starts. The frame's time is (f − b) / r_d seconds,
    the context's rate cancelling.
  - **So nothing new crosses in the snapshot:** what maps a frame is fixed at the make, and what the device says is
    read from it at the update.
- **A frame before the context's first is none of the context's:** the timestamp stays 0 and 0 until the device hears
  frame b.
- **`baseLatency()` is the most the context holds rendered ahead of its device at a callback's end,** each callback
  asking for the device's period:
  - at the device's rate, the rest of a quantum a period leaves: 128 less the period's greatest common divisor with
    128, so 0 at 128 or 512, 64 at 64, and 127 at 441, at 1, or on a device that gives no period;
  - with a converter, a frame waits for the converter's reach (`RateConverter.reach()`) and one frame more, with up to
    a quantum pushed beyond, less the output frame its pull has advanced past: (reach + 129) / r_c − 1 / r_d. For a
    44.1 kHz device under a 48 kHz context the reach is 34 frames, so 161.9 of the context's frames, 3.37 ms.

  So `currentTime()` less `getOutputTimestamp()`'s `contextTime` is at most `baseLatency()` and `outputLatency()`
  together.
- **The playback statistics are the device's,** at its own rate.
  - The engine counts no underrun of its own natively: a callback renders the quanta it needs, so its FIFO never runs
    dry, and a converter with no room for a quantum, which would pull silence, cannot arise, since its capacity is
    sized for the device's period.
  - The engine's own count comes with the first FIFO that can run dry: the web's shared route, a ring a worker fills
    for the worklet (AUD-7).

### The snapshot

- **At the end of every quantum the audio side stages its snapshot and publishes it, then the quantum's reports**
  (decisions 9 and 55), through an `audio::rt::TripleBuffer` of `audio::graph::Snapshot` and one `SnapshotRow` for
  each of the program's rows, its slots', the listener's and each chunk of the pool's and the listener's (decision 105);
  the destination has no parameter, and its row is never staged. `update()` reads the way back, then takes it. So a row the way back has freed is never
  read from a snapshot older than its freeing.
- **The header** is the frames rendered, the playhead, and the counts a test reads: the nodes the audio side holds, the
  commands it refused and applied late, the quanta it down-mixed, and the automation events and buffers it holds; and
  where the changes from now landed, the last four quanta that applied any, each the count through it and its first
  frame (§ Parameters, A change from now). 128 bytes, the landings 64 of them.
- **A row** is the id of the node its slot holds beside its two parameters' values at the quantum's first frame, and a
  playhead with the start it belongs to (decisions 113 and 115): a buffer source's own row holds where it reads in its
  buffer, in its buffer's frames, after the quantum, so at the next quantum's first frame, the instant `currentTime()`
  names, once the audio side has placed it in its buffer; every other row, and a source not placed, holds none, a NaN,
  which no position is, and a node's make clears its slot's playback, so a slot taken again publishes no playhead of
  the node before. **The start is the count of the source's cues the audio side has placed,** 0 for every other row,
  and the program side counts the starts it sends: a position is read only from a row whose count is the program's, so
  a source started again reads none until its new start lands, never the end the last start left (decision 115). Only
  the row names its start: the events need no count, since a start again waits for the program to read the last end,
  and the way back carries each start's reports in order, a start's before its end. A
  chunk's row names the node it is chained to, and the listener's rows its id. The audio side stages the rows of each
  owner, a node it holds or the listener, its own and its chunks', that changed since the copy it stages was last
  staged (decision 120; § The work that follows what changed), walking neither the declared slots (AUD-43) nor every
  node held, and stages no other: a slot never used keeps the empty row each copy was made with, its id and values 0, never its
  parameters' state, which nothing has written (found on wasm, where the far side posted such rows as changed, then
  natively on the tests' poisoned memory); a freed slot keeps its last node's row, whose id no node has again, since
  the slot comes back at the next generation (decision 34). A parameter's `value()` is the row's when the row holds
  that node, and the snapshot's quantum is at or after the node's last `setValue`; otherwise what `setValue` set, so a
  row naming another node, not yet made or freed, reads as none.
- **What it costs:** 32 bytes a row, three copies, so 96 bytes a node row (§ Parameters, Tested), 96 KiB at the default
  1,024 rows; 72 until the start (decision 115), 48 until the playhead (decision 113). Staging walks the owners whose
  rows changed (decision 120), so its time follows what plays: a node at rest is staged by no quantum once its rows
  are in all three copies. It walked the nodes held since AUD-43, its time following the graph, not the rows declared: with the
  automation's walk beside it, it was 31 % of the loop's render at the default 1,024 rows holding 2 nodes (decision 99),
  and the render fell a quarter without it (`examples/loop/cost.json`, 2026-12-16). Staging every row cost about 2 µs a
  quantum at 1,024 rows, natively and on wasm, under 0.1% of a 2.67 ms quantum: a 128-frame callback on an empty graph took 2.5 to 3.0 µs natively and 3.4 to 4.1 µs on wasm as built, and
  0.6 to 1.1 and 1.6 to 2.1 with the rows' loop cut, at a load average of 6 to 10 (`.scratch/aud29-rtcost/`). An offline context takes the same snapshot at the end of each update, so both contexts read parameters
  one way.
- **Tested** (`tests/src/realtime_tests.kama`, the `realtime` cases, 37 of them):
  - the first 15, each seen red against a stub first except the two of memory with no room;
  - six written for the mutations (§ Proved by mutation);
  - the states' four, each seen red against a stub first;
  - the timestamps' and statistics' nine, each seen red against a stub first except the stale timestamp's, written
    for the mutations;
  - the latency hint's two (decision 67), each seen red against a stub first, a context's make not handing it on;
  - the reads' order's one, seen red against the order before it: found in Chrome, where a context's output timestamp
    once read 0.2819 s against its `currentTime`'s 0.256 s.

  What they show:
  - a make opens the device at the context's channels, a quantum's period and the device's own rate, 44.1 kHz, starts
    it, and runs no callback until the device asks;
  - at 128 frames a callback, interleaved and planar, at 441 in either layout, and at counts changing call to call,
    127, 1, 1, 129, 4,096 and 255, one ending a frame short of a quantum, in either layout, a manual device plays a
    stereo ramp exactly as an offline render of the same graph plays it, bit for bit;
  - a rate asked that the device gives runs with no converter, as offline at that rate;
  - a device keeping 44.1 kHz under a 48 kHz context plays, interleaved and planar, at counts from 1 to 441, what a
    `RateConverter` fed the offline render's quanta makes, bit for bit; and so does one giving a period of 64 frames,
    pulled 64 at a time, and one giving 512, pulled up to 441 at a time;
  - a destination nothing feeds plays silence on both channels, in either layout, from memory that hands out NaNs;
  - the playhead is the quanta rendered, read only at an update, and a callback served from the last quantum's rest
    renders none;
  - a constant's offset, set at each quantum's first frame, reads the quantum the snapshot is of at every update;
  - a node made in a row the snapshot holds another node in reads its own value, until a quantum has made it;
  - a rate of 44,100.5, 2,999, 768,001 or −1 Hz, and 0 or 33 channels, are `NotSupported` and leave the device unopened;
    three channels on a device of two are `NotSupported` and close it;
  - a scripted device, over a manual one, that gives one or three channels where two were asked is `NotSupported`, and
    one that refuses its open or its start as `NotSupported`, `InvalidState` or `OutOfMemory` answers that name, the
    device closed each time; one that runs its callback at its open, before the start, hears silence; and one that
    calls back for three channels on a stereo context hears silence on the third and the ramp on the first;
  - running from the make, a suspend stops the device at the call, its callback no longer run, and the next update
    reports `Suspended`; a second suspend is taken; a resume starts it, the next update reports `Running`, and a quantum
    renders on from where it stopped;
  - the device's own stop, start and close each show at the next update;
  - a close closes the device at the call, the next update reports `Closed`, a suspend, a resume and a second close are
    `InvalidState`, and the playhead stays where the device left it;
  - a suspend a scripted device refuses answers `OutOfMemory`, its refusal, and the context stays running; a resume it
    refuses answers `InvalidState`, and the context stays suspended;
  - memory with no room is `OutOfMemory` at every budget short of the context, each of its forty-six parts in turn
    the one refused, leaving nothing out; and so with a converter's, fifty (forty-five and forty-nine until decision 138's
    listeners, forty-four and forty-eight until decision 128's nodes' states, forty-three and forty-seven until decision 123's index, and forty-one and forty-five until AUD-53's counts of inputs on each side; thirty-nine and
    forty-three until the work followed what changed, decision 120; thirty-four and thirty-eight until the pool,
    decision 105); the drop closes the device and gives back every block;
  - while another thread renders the device, a call at a time of 441, 1, 128 or 300 frames, every update reads one
    whole quantum:
    - a constant's offset, set at each of a thousand quanta, matches the playhead, which never goes back;
    - with a gain made and dropped each round, the snapshot never says the audio side holds more nodes than the
      program side's rows;
    - the frames the device counts as played never go back;
    - after the thread, the playhead is the quanta the frames played took, and the frames counted are those played;
  - `getOutputTimestamp()` and `outputLatency()` are 0 until the device says it heard a frame. Told, they change only
    at an update. After that, frame 100 heard at 1.5 ms with 8.7 ms of latency reads 100 / 48,000 s at 1.5 ms and
    0.0087 s, and told twice between updates, the last is read;
  - a 44.1 kHz device's frame 441 is 10 ms, 480 of a 48 kHz context's frames;
  - after 256 frames rendered, frame 256 heard at 3 ms reads 256 / 48,000 s at 3 ms; frame 300 heard at 4 ms is held
    to 256 / 48,000 s, `currentTime()`, at 4 − 44 / 48 ms; once 384 are rendered it reads 300 / 48,000 s at 4 ms;
  - on a device that played 128 frames of silence before the context's first, frame 100 is none of the context's,
    frame 128 is its time 0, heard at 2 ms, and frame 428 is its frame 300;
  - a suspended context answers what it last heard, and after a resume frame 384 is the context's 384, its playhead;
  - `baseLatency()` at periods of 128, 512, 64, 441, 96 and 1 is 0, 0, 64, 127, 96 and 127 frames, the most the
    context held ahead of its device across 300 callbacks of each. On a device that gives no period it is 127;
  - with a converter, 44.1 kHz under 48 kHz, it is (34 + 129) / 48,000 − 1 / 44,100 s. Across 1,000 callbacks of 128,
    the most held is never past it, and comes within a frame of it;
  - `playbackStats()` on a 44.1 kHz device under a 48 kHz context, known from the make:
    - a miss of 64 frames in 448 is one event, 64 / 44,100 s in 448 / 44,100;
    - latencies of 9, 8 and 10 ms make 8 to 10 ms, averaging 9;
    - after `resetLatency()` the latencies read 0 until an update, then 7 ms alone;
  - a device that cannot count what it misses gives no statistics, its timestamp still read;
  - a timestamp the device says it does not know is none, whatever its fields hold: no frame, no latency, and no
    latency counted;
  - the context hands its device the `latencyHint` asked, `Interactive` by default, `Balanced` and `Playback` as asked,
    and a latency of 0.05 s and of −1 s as asked;
  - a latency of NaN, +∞ or −∞ seconds is `NotSupported`, and the device is never opened;
  - a device whose thread renders 20 quanta while its timestamp is read, then says a frame a quantum behind the frames
    asked is heard, leaves the output timestamp's `contextTime` no later than `currentTime`.

  And four `device-error` cases (decision 101), each seen red against a stub first:
  - a device told of a reroute, a loss and a failure at 1, 2 and 3 µs between two updates answers them at the next, in
    that order with those times, none before it nor at a place past them, none at the update after, and one told
    since at the one after that; a device not yet opened keeps none, and none is counted dropped;
  - a context of a `deviceEventCapacity` of 2 asks its device for 2; the device keeps two of three told, the update reads
    those two, and the context counts one dropped; once read, the device has room again;
  - a scripted device telling of events as fast as they are read gives a context of 3 its first three at an update and
    the next three at the next, and the update ends;
  - a `deviceEventCapacity` of 0 is `NotSupported`, and the device is never opened.
- **The order on each side is held by review and by that last case:** the audio side's publish of the snapshot before
  the reports, and `update()`'s read of the reports before the snapshot, can be seen wrong only by the other thread
  running between the two, so no case can force it. A parameter's value never depends on it, since a row names its
  node's generation.

## The page route by message

**On a page that cannot be isolated, the context's audio side is the far side's, the worklet's own instance, reached by
messages over the node's port** (decisions 71 to 73 and 76; AUD-29 step 2.4's second part). The route runs natively and
under node through `ManualDevice`'s in-process port, and on the web through the page's and the processor's JS (§ The
page route on the web). Both run the far side through one host, `audio::graph::FarHost`.

### `audio::PagePort`

- **The page's half of the port a device carries,** a user pointer and three functions, as `AudioMemory` and a device's
  callback are: `PagePort.make(user:, post:, receive:, newest:)`, of types `PagePostFn`, `PageReceiveFn` and `PageNewestFn`.
- **`post(head:, bytes:, segments:, count:)`** sends one message: `bytes` bytes at `head`, then each **`PageSegment`**'s
  `floats` floats at its `samples`, in order, appended. So a page's JS copies each install's samples once, straight into
  the message it transfers (decision 73).
- **`receive(into:, capacity:)`** copies the next post that came back into `into`, at most `capacity` bytes, and answers
  its bytes, or 0 when none has come.
- **`newest(at:)`** answers the count, an int64, at byte `at` of the newest post waiting to be received, or -1 when none waits,
  and takes nothing (decision 137).
- **`AudioDevice.pagePort()`** answers it, or none. `MiniaudioDevice` answers none, and `WebAudioDevice` one only when
  opened on the page route (§ The page route on the web).

### The route at the make

- **A device that answers a port puts the context's audio side on its far side** (decision 71). The make draws the
  by-message end in place of the engine and the snapshot's copies, and posts the open: the far side's options, its rate,
  channels, capacities and copy budget.
- **The far side runs at the device's rate,** as a page's `AudioContext` is made at the rate asked, so there is no
  converter on the route: a page route giving another rate than the context's is `NotSupported`, the device closed.
- **`copyBudget`** under one sample's 4 bytes is `NotSupported`.
- **What it draws** beside the state's parts and the feed: the command ring and the way back's, which stand for the
  outbox and the inbox, then four parts, the flush's bytes (or the open's), a flush's installs, a post's bytes, and a
  row a slot of the snapshot kept.

### The by-message end, `audio::graph::Posted`

- **Its outbox is a ring standing for the far side's.** A command waits there from its staging until a post says the far
  side drained it, so the room a flush sees is the ring's capacity less what was sent and not drained, and less what is
  staged: nothing that crosses is refused for room on the far side (decision 8). The backlog stages into it as into the
  ring in place; `audio::rt::Ring.stagedAt(k:)` reads what was staged, to post it.
- **A flush posts what it staged since the last as one message,** and nothing when nothing was staged. An install's
  address is the page's, which means nothing on the far side: it crosses as null, its samples appended by the port.
- **Every post that came back is read at the top of the update's settling, in order,** after the device is read, so a
  frame the device says is heard has been rendered by the snapshot read after it, as in place:
  - the drained count pops the outbox, so a flush sees what was drained as of the last update;
  - each report waits in the inbox for the update's poll, which a row's freeing bounds, as on the shared route
    (decision 9);
  - the header and each row that changed go into the snapshot kept there.
- **The audio side's counts a test reads** (the nodes held, the commands refused and applied late, the quanta
  down-mixed, the events and buffers held) are the header's, as the last update took it.

### The far side, `audio::graph::Far`

- **An ordinary `AudioSide`, made from the open's options in memory of its own,** so the two sides agree on every
  capacity.
- **A flush arrives whole:** its commands are copied in, and a block is drawn for each install's samples, which stay in
  the message until copied. What would overflow its arrivals is refused and counted, never a trap; an honest page's
  room keeps it from happening.
- **Each quantum, in order** (decision 73):
  1. it copies at most its budget of samples, oldest first;
  2. it lands every flush whose copies are done, in order, an install pointed at its block, so a large buffer delays its
     own flush and those behind it, never a quantum;
  3. it renders the quantum;
  4. it gives back each block whose buffer's forgetting the quantum applied;
  5. it posts what it has drained, the reports since its last post, the snapshot's header, and each row that changed
     since its last post, beside its slot (decision 72), walking the owners the audio side changed since that post,
     never the nodes it holds nor the declared rows (decision 120, AUD-43), each owner's own row then its chunks', the
     listener's as a node's (decision 105), and comparing each with the row it last posted: a freed slot's row, which the audio side no longer stages, is never posted again, and reads as none
     on the page as in place. A playing buffer source's row changes with its playhead each quantum it moves, so it is
     posted each, 40 bytes with its slot, and none once it stops (decision 113); a source started again is posted with
     its new start's count, though its playhead has not moved (decision 115). "Drained" counts every command taken off a flush, applied or
     refused, so the page's room comes back for each.
- **It posts only with a buffer in hand** (decision 81): it asks its port first, and a quantum whose port holds none
  posts nothing and loses nothing. Its reports wait in the audio side's ring, which a slot's freeing bounds (decision 9),
  and its rows stay changed against the last post, so the next post carries both, with its own quantum's header. A page
  that stops reading therefore holds at most the posts its pool's buffers carry, and its first read after a stall is as
  old as the stall, the fresh state coming at the read after.
- **A buffer whose block could not be drawn is refused at its landing** and counted with the header's refusals
  (decision 76): each later command naming it is refused there too, its sources silent. A report of it per buffer
  follows (AUD-42).
- **Its port, `FarPort`,** is a user pointer and four functions: copy floats of an arrived message's samples into a
  block, let a landed message go, post bytes back, and answer whether a buffer to post in is in hand (`ready`). Its one thread is the worklet's, which takes its messages and
  draws their blocks too, so its driver is not `@noheap`; the quantum inside it, the engine's, is.

### The messages

- **Values cross as their bytes** (`src/graph/wire.kama`): the far side is the same program built again (decision 74),
  so a command, a report, the header and a row have one layout on both sides, each stored whole at an offset that is a
  multiple of 8.
- **The open** is `OPEN` and the far side's options; **a flush** is `FLUSH`, its count and its commands, each install's
  `frames * channels` floats following in order; **a post** is the drained count, the counts of its reports and rows, the
  header, the reports, then each row that changed as its slot and the row.

### `ManualDevice`'s page route

- **`ManualDeviceOptions.byMessage`** makes a device carry a port, and **`farMemory`** is its far side's memory, the
  global heap by default. **`farBuffers`**, 32 by default as the processor's pool, is the buffers its far side posts in:
  a post takes one, and the page's read hands back every one it read when it finds none left (decision 81). Its messages each way are drawn from its `memory`; one with no room loses the device, which
  reads `Closed` at the next update, as any lost device does.
- **`renderFar(frames:)`** runs its far side once, as a worklet's `process` runs its instance: what the page posted is
  delivered first, in order, the open making the far side, then the far side fills the frames, its posts left for the
  next update. It answers whether it ran, as `render` does. `render` answers false on the page route and `renderFar` on
  any other, so `render` stays the call a no-heap thread makes (the threaded realtime case drives it under `@noheap`).
- **`farQuanta()`** is the quanta its far side has rendered, and **`farRows()`** the rows its last post carried;
  **`farPosts()`** the posts its far side made, and **`farUnbuffered()`** those of them made with no buffer in hand, which
  a far side never makes.
- **Its far side runs through `FarHost`,** as the worklet's processor runs it (§ The page route on the web): each message's
  first bytes copied into the host's inbox and delivered by its number, a flush the far side took kept until released.
  Before the far side is made, a callback writes its own silence.
- **`postRaw(head:, bytes:)`** posts bytes to the far side as the page would, with no samples, for a test of a message no
  context sends: one before the open, or an open too short for its options.

### Tested

`tests/src/bymessage_tests.kama`, the `by message` cases, 23 of them, each seen red against a stub that left every
context in place first, but the refused copy's, the two installs' and the `loop-exact` graph's, written after the first
build, and the two the third part added for `FarHost`, each proved by mutation (§ Proved by mutation), the far
side's walk, seen red against its walk over every row (AUD-43) and again against its walk over every node held
(decision 120), and the two of a start's report (decision 111), the
first seen red against a stub answering none and the second proved by mutation (§ Proved by mutation, A start's
report):
- the make posts the far side its options, made at the device's first callback from its own memory, nothing rendered
  before and a quantum a callback of 128 after, and every block of it given back once the context and the device go;
- the `loop-exact` golden's graph, 2 s of noise looped whole through a ramping gain from frame 37, plays by message as
  the offline render does, bit for bit, all its 768,037 frames, 441 a callback;
- the realtime cases run by message, each checking its route: the device plays the offline render's samples, its buffer
  crossing in the flush, at 128, 441 and changing counts in either layout; a destination nothing feeds plays silence;
  the playhead is the quanta the far side rendered; a parameter's value is the far side's snapshot's; a node made in a
  row the snapshot holds another in reads its own;
- with a ring of 2, three makes cross two at a time, the third once a post said the first two were drained, and nothing
  is refused; with a ring of 3, a post read just after a flush sent more pops only what it says was drained, so six
  makes all arrive unrefused;
- a source's end and a node's freeing read as in place, each route run;
- a constant started at 0 once the device has played two quanta reads none after the update that flushes it, and 256
  at the update after the device plays the quantum it lands in, each route run;
- a buffer source of 200 frames looped whole, started at 0 the same way, reads no playhead after the update that
  flushes it, 128 frames at the update after the quantum it lands in and 56 a quantum later, its loop wrapped, each
  route run (decision 113);
- a buffer source of 200 frames started at 0 posts its row in the quantum it starts in and in the one it ends in, then
  none, and reads its end, 200 frames (decision 113);
- with one buffer for its posts and a copy paced at 512 bytes a quantum, a buffer source and three constants, each
  started and stopped at 0 and dropped, land at the third quantum, end there and are freed at the fourth, neither
  posted; the four rows are held until the next post, which carries their twelve reports, and then none is;
- with a budget of 512 bytes, a buffer of 384 floats lands at the third quantum, and a constant made in the next flush
  with it: the first two quanta silent, the third and fourth exactly the constant's 1,000 and the buffer's frames;
- two installs in one flush each play their own samples;
- a buffer's 1,024-byte block on the far side is given back by the quantum that applied its forgetting;
- the far side posts only the rows that changed, its memory poisoned: a gain's make one, a quantum changing nothing
  none, each of two value sets one, and a buffer source's `detune`, its second parameter, set at a quantum of its own;
- the far side walks the owners that changed for the rows that did (AUD-43, decision 120): holding three gains at
  rest, its post walks none, at 1,024 declared nodes as at 8 (it walked 4 until the work followed what changed, and
  1,024 and 8 before AUD-43), and in the quantum a set of one gain's value lands in, that gain alone;
- a far side of one buffer posts once in four quanta between two updates, the first quantum's, and none with no buffer
  in hand; its next post, once the read handed the buffer back, carries a constant's end and a gain's set from quanta it
  held, with its own quantum's `currentTime` (decision 81). Seen red against a far side that never asked;
- a buffer the far side has no room for is refused at its landing, its source silent and the far side holding what it
  held before, counted with the refusals, the install and the cue naming it; on a ring of 3, a constant made after it
  plays at once, so its refusal gave back its room;
- a budget under a sample, and a page route keeping 44.1 kHz under a 48 kHz context, are `NotSupported`, the device
  closed;
- a far side its own memory has no room for loses the device at its first callback, which reads `Closed` and renders
  nothing, and nothing of the far side's memory is left drawn;
- a message of 4 bytes, an open of 8 bytes with no options and a flush of 96 bytes, posted before the context's open,
  are each dropped, and the open after them makes the far side, which runs.

## The page route on the web

**A program built without `AUDIO_WORKLET`, on a page that has AudioWorklet, plays through the worklet's own instance of
the program** (decisions 71 to 76; AUD-29 step 2.4's third part): the page loads the program built again for the worklet,
with the package's processor appended, and the context reaches its far side there by the node's port, as § The page
route by message describes. `kama run` serves such a build unisolated, as a page that cannot be isolated is.

### `audio::graph::FarHost`

- **The far side's host, which the processor and `ManualDevice`'s fake both run:** `FarHost.make(memory:)` draws nothing;
  the open draws the far side from `memory`.
- **`inboxAt()` and `inboxBytes()`** are where a message's first bytes are copied, and how many it takes: the open's
  options until the far side is made, then the far side's arrival, a flush's head.
- **`deliver(message:, bytes:)`** answers a `Delivery`: `Opened` for the open, the far side made; `Lost` for an open its
  memory has no room for; `Taken` for a flush the far side took, which the port keeps by its number until released;
  `Dropped` for one it refused, one before the open, and an open too short for its options, which the port lets go.
- **`fill(...)`** fills a callback's frames from the far side and answers true, or writes nothing and answers false
  before it is made, so the caller keeps its own silence and the far side's first frame is the first it rendered.

### The instance's entry points

- **For the package's own target, `AUDIO_WORKLET_INSTANCE`** (decision 74): the package's `kama.json` declares it under
  `select.TARGET`, the whole of the instance's build, and a program adopts it by name (*The template*, below).
  `src/farentry.kama` is gated on that name, and so is its C seam, `csrc/kama_audio_far.c`, so every other build carries
  none of the far side, and a consumer on the shared route pays nothing for it: a minimal one is 45,726 B with brotli,
  where the package's first export list made it 50,749 B and the page route's absence 45,507 B.
- **Exported by being exposed:** an `expose fn` is `EMSCRIPTEN_KEEPALIVE` on the web, so the instance's module has each
  as `_kamaaudio_far_*` with no `EXPORTED_FUNCTIONS` list. **The package's `emSettings` are that target's alone:** a
  package's root ones apply to every build of every consumer, gated by nothing (KAUD-5). `kama_` names kama's runtime,
  which a program may not define, so the package's are `kamaaudio_`. The three:
  - `kamaaudio_far_make(channels, frames)`: a host, and the planar block it renders a quantum of `frames` frames of
    `channels` channels into, boxed in the instance's global heap, or null when it has no room;
  - `kamaaudio_far_deliver(far, message, bytes)`: the message's head copied into the host's inbox, at most the inbox's
    bytes, then delivered: 0 opened, 1 lost, 2 taken, 3 dropped; a message's number is a double;
  - `kamaaudio_far_fill(far, channels, frames)`: a quantum rendered into the block and copied out, 1 when the far side
    rendered it, 0 with nothing copied before it is made, or for more than the block holds.
- **Nothing gives an instance back:** a processor has no end of its own, and the instance's memory goes with it.
- **The instance's memory is reached only from inside it,** by the far port in `js/kama_audio_page.js`
  (`kama_audio_farjs_head`, `_copy`, `_release`, `_post`, `_out`), through the C seam, which converts each int64: a
  message's head into the inbox, a landed flush's samples where the far side asks, a post out of it, and each rendered
  quantum out of the block. The processor answers views of its messages and is handed views of the instance's memory,
  each good for the call, so the program exports neither its heap nor an allocator.
- **The gate holds it:** the instance assigns each of the three on its `Module` (`tools/test.sh`, debug and release),
  the shared route's and the page's builds assign none and their wasm exports none, and the package's manifest sets
  `emSettings` in its `AUDIO_WORKLET_INSTANCE` target alone.

### The page's JS and the processor

- **`js/kama_audio_page.js`,** a file of its own beside `js/kama_audio_web.js`, so each is held to the release build that
  carries it (`tools/closure-names.mjs`): the page route's calls are stubs in a build with `AUDIO_WORKLET`, and the shared
  route's worklet calls are stubs without it. The page's audio objects are emscripten's table on the shared route and the
  package's own on the page route, where emscripten's Web Audio library is not linked.
- **The open makes the page's context as on the shared route,** then, asynchronously: fetches `module` as bytes (a
  `SINGLE_FILE` instance embeds its wasm raw, NULs and all), appends the processor, loads both from a Blob URL with
  `addModule`, and makes the processor's node, of no input and the channels asked, connected to the destination. What
  the page posts before the node is up waits for it, in order. A module the page cannot fetch or load ends the start
  failed, so `state()` is `Closed`.
- **A flush is one buffer, transferred** (decision 73): the head, then each segment's floats copied once from the
  program's memory. **A post is copied into the program's memory at `receive`.** The program reads until
  none is left, and the call that finds none ends the read: every buffer it read goes back to the far side in one
  message (decision 81), so the processor holds its posts only while its whole pool is at the page.
- **The processor** (`$kamaAudioProcessor`, text appended, which Closure never sees): it calls the instance's factory,
  a throw taken as its rejection, and holds what arrives until the instance is ready (RESEARCH.md § 18.4), then makes
  the far side for its node's
  channels and its context's quantum, which the page passes in the node's options as the device sizes its own block
  (`renderQuantumSize` where the browser gives one, else 128). Each
  message is kept by its number while it is delivered, and after, until released, when the far side took it. The
  processor makes a pool of 32 buffers of 1 KiB with itself, never in a quantum, and answers the far side whether one is
  in hand. A post goes into one, or, larger than every one in hand, into a new one of a power of two from 1 KiB that
  replaces one, the only buffer it makes after; each is transferred with the count it made (decision 81). Each quantum is filled into the far side's block and copied to the output once the far side renders; its
  each such quantum reads its `currentFrame` less the frames the far side rendered before it, and posts it each time
  that rises, which places the timestamp's frames as the shared route's callbacks do (decisions 58 and 125). A factory that fails, an instance with no far side, a host of 0, or an open that
  finds no room is posted back, each by its own cause, and the device reads `Closed`.
  **A processor that throws** (a trap in the far side's instance, say) is reported by its node's `processorerror`,
  after which the browser renders the node as silence: the page reports the far side lost, and the device reads
  `Closed`, rather than running silent for good.
- **The page counts how its newest device was lost, for the tests** (`kama_audio_webjs_page_count(4)`, RESEARCH.md
  § 20.2): 0 not, 1 its processor threw, 2 its instance was not made, 3 its instance has no far side, 4 its far side
  was not made, 5 its open found no room. So a case that finds the far side's clock stopped says whether it was lost,
  and how.
- **A worklet build made other than for the package's target has no far side:** the processor says so in the browser's
  console, naming the target, and posts the open lost, so the device reads `Closed` rather than waiting on a far side
  that cannot come.
- **An instance that waits at its start is lost at once** (decision 95): the processor hands the factory
  `monitorRunDependencies`, and an instance that adds a run dependency waits on what a worklet cannot give it, as one
  carrying a data loader for files it cannot fetch does. The processor says so in the console and posts the open lost as
  6, and makes no far side if the factory settles after.
- **The seam's page route** (`kama_audio_web_start_page`, `_page_post`, `_page_receive`): the device's block is its
  head alone, the control block and its events' ring, and the start's events, on the page's thread, end the start, fail
  it, place the first frame, or report the far side lost. The first gesture's unlock and the `error` listener are the
  shared route's. `kama_audio_web_supported()` answers the
  route: 1 shared, 2 page, 0 neither.

### The template: a program's worklet instance

Until kama builds a second artifact (KAUD-5), a program that may be served to a page that cannot be isolated builds
itself twice (decision 74): its page build, and its worklet's instance, the build the package declares as its own
target, `AUDIO_WORKLET_INSTANCE`, which the program adopts by name:

```json
"select": { "TARGET": {
  "WEB_PAGE": { "triple": "wasm32-emscripten-none", "assets": "instance",
                "emSettings": { "ALLOW_MEMORY_GROWTH": 1 } },
  "AUDIO_WORKLET_INSTANCE": { "from": "@kama/audio" } } }
```

- **The package's target is the whole build** (kama's adopted targets, 0.9.1094): wasm32, `ENVIRONMENT` `worklet`,
  `SINGLE_FILE`, `MODULARIZE`, `EXPORT_ES6`, `EXPORT_NAME` `createEngine`, `INVOKE_RUN` 0 and `ALLOW_MEMORY_GROWTH`,
  with `WASM_WORKERS` and `AUDIO_WORKLET` 0, so a program's root settings for its shared build do not reach it. Its
  far side comes with it, gated on the target's name. **`kama build kama.json --target AUDIO_WORKLET_INSTANCE -o <file>`
  is the instance**, with nothing to copy and no flag to keep beside it.
- **The program tunes it only through its root settings:** an adopting entry takes `from`, `default` and
  `packagerInputs` alone, and a setting written beside `from` is refused by name. So a cap on the instance's memory is
  a root `MAXIMUM_MEMORY`, which every build of the program takes, raised again in a target that needs more:
  `tests/kama.json` caps it at 64 MB, and its `WEB_PAGE` raises it to 2 GB.
- **The instance carries none of the program's page code:** every file that imports `std::app`, whose HTML5 library
  names `document` as it loads, is gated `!AUDIO_WORKLET_INSTANCE`, the adopted target's name, and so is `main`, beside
  a stub `main` the instance never runs. A program's own processors (decision 13) stay in it.
- **It may be a project of its own instead** (AUD-58), for a program whose tool builds it: one that depends on
  `@kama/audio`, adopts the target the same way, and holds a `main` that does nothing beside an import of one of the
  package's names, `import { audio::AudioDevice };`. The package's mixer is then all it holds, the same for every
  program, with nothing of the program's to gate out. Adopting a target brings the package's C and not its kama, so
  without that import the build succeeds and holds no far side, and its page hears nothing. A program with a processor of
  its own (decision 13) builds the instance from itself, since the processor has to be in it.
- **The instance is built first,** and the page gives its URL to `WebAudioDevice.make(module:)`: a file served beside the
  page, or, as the tests do, a Blob URL of a copy packed as an asset of the page's build. Only the `.js` is copied where
  the page finds it; kama writes a header and caches beside it.
- **`ALLOW_MEMORY_GROWTH`** lets the instance land a buffer larger than its first memory; `MAXIMUM_MEMORY` bounds it, and
  a buffer past it is refused at its landing (decision 76).
- **The instance carries none of the program's files** (decision 95): a worklet has no `fetch`, and an instance that
  carried emscripten's data loader would wait on it at its start, in release forever. kama leaves a build's files, and
  every dependency's `preloadFiles`, out of a worklet build (its KR-528, from 0.9.1186), so a program names its files
  as it likes. The gate fails each instance it builds that carries the loader (`packsNone`: its run dependency
  `datafile_`, or a `.data` file beside it).

### Tested

`tests/src/webpage_tests.kama`, the `web page` cases, 18 of them, in the gate's browser leg (decision 75):
`kama run tests/kama.json --target WEB_PAGE --headless -- web-page <kind>`, in each browser `tools/browsers.mjs` names,
debug and release, its instance built first for the mode and packed from `tests/instance/`, the run held to the 18
names the file has. The tests' own JS (`tests/js/page.js`) makes the Blob URLs and reads the far side's output through
an `AnalyserNode` on its node, its window the largest, 32,768 frames (0.68 s), read for its newest frame or scanned for
values any frame of it holds. It also reads the browser's own clock for the newest node: its context's state, its
`currentTime`, its own output timestamp, `performance.now()`, and its base and output latencies. Each case that waits on
the far side names, in its failure, the page's reads, the program's context's state, whether and how its far side was
lost, and that clock, so a red says whose clock stopped, the browser's render or the far side's posts, and why
(RESEARCH.md § 20.2). The first 8 were seen red against a stub whose page route answered
`NotSupported`, and the error case against the device that kept no event; the others, and the sharpened ones, were
proved by mutation (§ Proved by mutation). Each case shows:
- the build runs unisolated, its device opens on the page route with a page port, and a device with no module is
  `NoWorkletInstance` there, or `NotSupported` for a request it cannot play;
- a module the page cannot load, an instance that makes no far side, and one not built for the package's target,
  which has none, leave the device `Closed`, the last two counted lost as their far side not made and as having none;
- a far side whose processor throws, a crafted instance's render throwing at its first quantum, loses the device, which
  reads `Closed`, counted lost as having thrown;
- an instance whose factory throws leaves the device `Closed`, counted lost as its instance not made;
- an `AudioContext` over it renders on the far side, its `currentTime` moving and its output timestamp mapped, its far
  side not counted lost: it runs right after the throwing case, so a count not cleared at a device's start shows;
- a buffer crosses in its flush and its source plays to its end; and before each update of it, `landing()` read twice is one
  frame, never before the current time, which it leaves as it was, and never past the update's own, some of them read from a
  post that waits (decision 137);
- a buffer of 4 MiB, four times the copy budget, lands whole and plays its last chunk's samples, each chunk's value its
  own and about -108 dBFS, and a source in the flush behind it plays to its end. The ear is put on the far side's node
  before anything plays, and the case reads half a second apart, as a slow page does, so it hears the last chunk's
  0.1 s only by scanning the analyser's window: an ear of one frame a read, and one put on once the sources were made,
  missed it in every run (as CI's macOS runner did once), and a window of 128 frames misses it too;
- two buffers installed in one flush, a mono one and a stereo one whose channels differ, each cross with their own
  samples, and the far side plays their sum on each channel, exact in a float;
- the page hands the posts' buffers back at each read, idle and flushing every update, so the far side makes none
  past its pool, posting at least 100 a second (about 375 while the page reads every frame), a count left out on
  Firefox's mock output (decision 94). A failure names the longest the page went between two reads of its posts and the
  most posts waiting at one, as the rendering case's does;
- a page that stops reading for a second finds at most the pool's 32 posts waiting, the far side making none in that
  second, after a post of 48 gains' rows, about 1.2 KiB, replaced one of the pool's buffers with one made for it; and
  reading again, it has within a second the end of a half-second source that ended meanwhile and a `currentTime` past
  the second (decision 81). Seen red against a processor that always said a buffer was in hand (380 waiting). On
  Firefox's mock output, whose clock runs slower than real time, that catch-up within a second is left out, and reading
  again its `currentTime` must move past the one before the second unread (decision 94);
- a buffer of 80 MB, where the instance may grow to 64 MB, is refused and counted, and a source made after it plays;
- a far side of 100,000 nodes, about 100 MB of blocks there, loses the device, and its context reads `Closed`, counted
  lost as its open finding no room;
- an instance that waits at its start, its factory adding a run dependency and never settling, as one packing files a
  worklet cannot fetch does in release, leaves the device `Closed`, counted lost as waiting (6; decision 95);
- a close stops the far side, and the page lets its context and node go, a failure naming the page's audio objects
  when the case began and after. The page lets a case's context and node go once its close resolves, which on Firefox's
  mock on CI's macOS runner came after this case began, so the case first waits, within its deadline, until the page
  holds none of an earlier case's, and fails naming them if it still does;
- an `error` fired at the page's context of a device opened on the page route and not started is kept as on the shared
  route: `Rerouted`, stamped between kama's clock reads around it (decision 101).

## The goldens

A feature's golden is the hash of one offline render, the same on every leg (decision 27), kept in
`tests/goldens/<test>.hash` and left out of the published package.
- **The hash** is SHA-256, in 64 lowercase hex digits, over the channels (a `uint32`), the frames (an `int64`) and the
  rate (a `float32`), then every sample's bits, channel after channel, each little-endian. 0 and -0 differ.
- **The tests read it through `std::asset`** (`"assets": "goldens"` in `tests/kama.json`) and never write one: a render
  that differs, has none, or whose golden could not be read or is no hash, fails and prints `golden-hash <test> <hash>`.
- **`tools/update-goldens.sh`, run on purpose, writes those lines.** It runs all four legs, and refuses, writing nothing,
  when a leg is missing, did not build or did not run to its end, or when the legs disagree
  (`tools/goldens-agree.sh`).
- **The gate holds every leg to every golden:** a leg's last word, `goldens: <n> declared, <n> matched`, must count the
  files on disk, with no hash printed. A golden no case declares fails, as does a case that skipped one.
- **node runs from the build's folder,** since emscripten's program opens its packed assets in the working directory.
- **`examples/loop`'s golden is apart from the tests',** `examples/loop/goldens/loop.hash` (§ `examples/loop`), and so is
  `examples/sfx`'s, `examples/sfx/goldens/sfx.hash` (§ `examples/sfx`). The same script writes them: it runs each
  example's four legs beside the tests', and refuses on their disagreement the same way.

**The first golden is `loop-exact`** (decision 47): 2 s of seeded noise at 48 kHz, looped whole 8 times through a gain
ramping from 0.25 to 1 over 12 s, 768,037 frames, its hash `37ab5d03…260559` on every leg. The source starts at frame 37,
since 2 s is 750 quanta and a start at 0 would put every seam on a quantum's edge. Its 5 `loop-exact` and golden
cases (`tests/src/loop_tests.kama`):
- every frame of the fixture differs from its neighbours;
- each output frame is, bit for bit, the buffer's frame due there times the gain there, read from a second render over a
  buffer of ones, looped whole and between points inside the buffer (frames 1,000 and 95,000);
- the render is a float64 reference's within -150 dB; it measured -151.9 dB, the float32 gain's and product's rounding.

The harness's own cases are 9 `golden` ones (`tests/src/golden_tests.kama`), each seen red against a stub first, its
hash pinned to one computed outside kama, and the agreement's 7 in `tools/test.sh`, on crafted records.

## `examples/loop`

The library's own program for AUD-29's *Done* (decisions 88 to 90, 96 and 97): a WAV loaded, decoded and looped exactly through a
gain, what cosmic-forge's page needs (its CF-24) without the page. It is a program of its own beside the tests,
`examples/loop/kama.json`, on the package by path, with `reproducible-float` and `AUDIO_WAV` on.
- **Its sound is `assets/loop.wav`** (decision 88), 192,044 bytes:
  - 1 s of stereo 16-bit PCM at 48 kHz;
  - the first golden's noise: xorshift64 (13, 7, 17) from `88172645463325252`, each draw's top 16 bits a sample, left
    then right;
  - written by `tools/make-wav.mjs` and committed.

  The gate holds the file to the script's bytes, and holds the script to refusing a frame equal to the one after it (the
  last and the first among them), on 5 crafted copies.
- **Its graph:**
  - the WAV is read through `std::asset` and decoded by `decodeAudioData` in one poll. Built with `AUDIO_WAV` off
    (decision 83), the example makes the buffer itself instead, from the file's 16-bit samples read from its bytes as
    `loop offline` reads them, through `AudioBuffer.make` and `copyToChannel`, and says so in a line: so a build
    without the decoder still plays, and measures what the decoder adds. The gate builds the harness that way natively
    at release and holds its `loop offline` to the file and to the same golden, so that buffer is the decoder's to the
    bit;
  - it plays on a source looping it whole, started at frame 24,037: 0.5 s in, so a live context is wired first, and
    37 frames past a quantum's edge;
  - it goes through a gain of 0.5, a power of two, so each sample is exactly halved, and so is the web's mono mix; the
    player's `play` scales it by its volume.
- **`loop offline`:**
  - it renders 120,037 frames, two loops after the start;
  - it holds each frame, bit for bit, to the file's sample there times 0.5, the sample read from the file's own bytes,
    and holds the frames before the start to silence;
  - it holds the render to its golden, `a3b46d06…9a5b7b`, on all four legs.
- **`loop live`, natively** (decision 89):
  - a real-time context plays the loop on miniaudio's null device, wrapped in a recording device: an `AudioDevice`
    that runs the context's callback, then copies each frame into storage drawn before the open, its count published by
    a release store;
  - it says the gain its node holds, read back from the node, which the gate holds at 0.5;
  - the first 120,037 frames the device was handed, from the context's first, are held to the offline render's.
- **`loop live`, on the web,** on both routes (decisions 89 and 92; AUD-29's *Done*, steps 4 and 5):
  - the isolated route is one build whose memory is shared: `WASM_WORKERS` and `AUDIO_WORKLET` in the example's own
    `emSettings`;
  - the page route is the `WEB_PAGE` build, without shared memory, its worklet's instance built first for the mode,
    the player's (`--select PART=LOOP_PLAYER`), with none of the loop's files (decision 95), and packed from
    `examples/loop/instance/` (git-ignored); the page reads it from its files and opens the device on a Blob URL of it
    (`js/loop.js`'s `loop_url`), as the tests do. Each run prints its route;
  - a real-time context at 48 kHz plays the loop on the package's web device, on each browser's fake output
    (`tools/browsers.mjs fake`, the switch forced on), which renders on the browser's own timer and makes no sound;
  - its output is read through an `AnalyserNode` on the worklet's node (`js/loop.js`, the example's own page JS), its
    window the newest 32,768 frames, both channels mixed as `(L + R) / 2`, exact for the file's samples halved;
  - each window read is found at its one place in the loop, by the one phase whose 64 frames end it, which noise makes
    unique, and walked back to its first frame: each the loop's frame at its phase, across the seam from its last frame
    to its first, or silence before the first frame played, which is the start. A window ending fewer than 64 frames
    after the start, whose newest frames are the loop's first with silence before them, is placed at the start. Its
    loops before it come from the browser's clock, which its phase corrects to the frame. The run first holds the
    placement on crafted windows ending 1 to 64 frames after the start, each placed with the start at its frame, and
    says so in a line the gate holds;
  - the run reads every 0.1 s from before the start until a window passes the render's last frame, 95,999 frames after
    the start: each read less than a window after the one before it, so every frame from the start on is read, the
    first seam among them, and the start read once, at one frame;
  - what the analyser's mono mix and the browser's clock cannot hold is held natively and offline: the start's frame
    in the context, and each channel apart;
  - a context that closes before the run ends fails it at once, its device lost, as one whose instance waits at its
    start is;
  - in the pinned Firefox and Chrome for Testing, debug and release, on each route, after the browser leg (`kama run
    --headless --target WASM -- live`, and `--target WEB_PAGE`), held as the native run is, and to its route.
- **Every build ships `assets/`** but the worklet's instance, which carries no file (decision 95); `PART`'s harness adds
  its golden.
- **`loop play [--volume <0 to 100>]`,** every build's run, and the player's own (decisions 96 and 97):
  - the loop played on the platform's default output, natively miniaudio's, on the web the package's web device on
    either route, from the context's first frame until its clock passes the render's end, 2.5 s;
  - at the loop's gain times the volume over 100, 100 by default, as mpv's `--volume` and ffplay's `-volume` count it.
    A volume that is not a whole number from 0 to 100, a `--volume` with none, or any other argument is refused by
    name;
  - it says its route on the web, and the gain its node holds, read back from the node. It holds nothing of the sound,
    which the harness's live runs hold frame for frame;
  - it says the clock it reached and the render's end, and fails at its patience (10 s natively, 20 s on the web) or at
    once when its context closes, its device lost;
  - the gate plays it natively at volume 0 on the default output, debug and release, and at release with `AUDIO_WAV`
    off, which must say it made its buffer from the file's samples where the others must not, in silence, as the
    real-output leg writes silence: its gain held at 0, its clock held past the render's end by the gate itself (`playedThrough`, on
    crafted lines). A machine with no output skips it only where the real-output leg skipped the same mode in that run
    (`playSkipped`, on crafted cases); a program is given no listing of outputs, so the player says only that the output
    could not be opened. On the web it runs at `--release`, as a player gets it, on each route in each browser, on the
    fake outputs, at volume 0, held the same way;
  - the gate refuses, on the debug player, `--volume 101`, `-1`, `5x` and an empty one, a `--volume` with none, `--loud`,
    and `--volume` given twice.
- **The player's build, `--select PART=LOOP_PLAYER`,** carries no harness, debug and release, and at release with
  `AUDIO_WAV` off (`--undefine AUDIO_WAV`):
  - it refuses `offline`, `live` and `cost` by name;
  - it ships the WAV alone, the golden left out with the harness's own `assets` (a `select` value's `assets`, kama's
    KR-432).
- **Its web code as a player gets it is held to its record,** `examples/loop/web-size.json`, a build a web route and
  the page route's again without the WAV decoder (decisions 90 and 96; `tools/web-size.mjs`, from `@kama/graphics`'
  ratchet for its cube):
  - each route's player is built as its web runs build it, at `--release` with its harness left out, and must have
    been run through Closure, its JS naming no `ENVIRONMENT_IS_NODE`;
  - the page route's build is its wasm, its JS and its worklet's instance, which ships among the page build's packed
    files and so is named as a part; it is the loop's headline. The isolated route's is its wasm and its JS, what a
    threaded program ships instead. `page-no-wav` is the page route's build with `AUDIO_WAV` off, its instance too, so
    the two page builds say what the WAV decoder adds: 1,605 B on 2026-12-14, its wasm 1,611 B more and its JS 6 B
    less, against the example reading the file's samples itself;
  - each part is measured at brotli quality 11, without the page shell or the WAV, and the build is held to the last
    entry for its own emcc: above it the gate fails, saying by how much; below it, it passes and says to lower the
    record; a build whose parts are not its record's fails, naming them;
  - `tools/update-web-size.sh <page|page-no-wav|isolated> "<why>"` alone writes an entry, with its date, its kama and emcc, each
    part's bytes, their sum and its reason. A raise is never refused and takes its reason; so does a drop;
  - the tool is held to 26 crafted cases, and the Closure check to 2 crafted files. `--example <name>` names whose
    record it is, the loop's by default: each example's builds are its own, and every way to write its record says its
    name (§ `examples/sfx`).
- **Its page, the loader, picks the route at start** (decisions 12 and 100): `examples/loop/site/index.html`, what a
  program copies, naming its own build, until kama builds both routes as one artifact (KAUD-5):
  - it reads `crossOriginIsolated`: an isolated page, its host sending COOP `same-origin` and COEP `require-corp`, loads
    `isolated/loop.js`, the `--target WASM` build; any other loads `page/loop.js`, the `WEB_PAGE` build, its worklet's
    instance among its packed files. Each folder holds its build's files as `kama build -o <folder>/loop.js` writes
    them;
  - every file a build fetches comes from its route's folder, through `Module.locateFile`: its wasm, its packed files,
    which emscripten fetches relative to the page and not to its script, and the isolated route's worklet module;
  - the program's arguments are the page's query, as `kama run` and emrun pass them, and `play` with none. A `Module`
    the page defines first is kept, with its hooks;
  - the gate assembles the site from the player's two builds above, each in its route's folder, and serves it with
    `tools/route-page.mjs`, since `kama run` serves only its own build's folder, isolated by its memory alone. The tool
    is `kama run`'s runner's shape: a server on 127.0.0.1 under a random token, a reporter put first in the page that
    says whether the page is cross-origin isolated and then what `kama run`'s pre-js says, and the browser started
    headless with `kama run`'s flags and the ones `tools/browsers.mjs` names. In Firefox and Chrome for Testing, on the
    fake outputs, the site served with COOP and COEP must say it is cross-origin isolated and play the loop through on
    the isolated route at volume 0, from the query, and served without them must say it is not and play it through on
    the page route at volume 100, the loader's default, each held as the player's runs are;
  - the tool is held first on 4 crafted pages in each browser: a program's status is the run's, its lines printed
    before it; an abort ends the run with 134; a file the page cannot load ends it at once with 1, naming it; and the
    page's batches are printed in the order it sent them, one that arrives early held until those before it have.
- **Its costs are measured by the harness's `loop cost`, its memory held to its record and its times compared with
  theirs,** `examples/loop/cost.json` (decisions 90, 98 and 99; `tools/loop-cost.mjs`):
  - the run renders the loop offline 3 times for 20 s, after 2 untimed renders that let wasm's code tier up, and times
    each render's update on kama's clock; it decodes the WAV before each, timing its poll. Each is printed as ms of one
    core a second of audio, the median of the 3, a second being the frames the render or the decode made over their
    rate, so the cost is the audio's made whatever length was asked;
  - the offline context at the loop's options and its decoded buffer draw from a counted `AudioMemory`. The run prints
    what the context draws, its render's output apart, and the buffer's bytes. Each render's draws are counted from the
    last's leftovers, so memory a render kept shows as growth against the record;
  - the gate runs it from the harness's release builds, natively and on wasm under node. Memory is held on each leg, a
    pointer width, as the web code is: above its record fails, below it passes and asks to lower it;
  - times are information, never a failure (decision 98, amended 2026-12-14), since a time is a machine's and its
    load's. A machine names itself in `KAMA_AUDIO_MACHINE`, and one the record has is compared with its last entry: the
    median of its 5 recorded runs, give or take three times their spread plus the thousandth a run is printed to. A time
    over that says `warn` with the machine's load, and one under it asks to lower the record; both pass. A named machine
    the record lacks warns, and an unnamed one, CI's runners among them, is noted. What fails is a broken measurement: a
    run that never said its times, a time of nothing, or a record that cannot be read;
  - `tools/update-loop-cost.sh memory "<why>"` writes both legs' memory; `tools/update-loop-cost.sh times "<why>"`
    writes the named machine's times, 5 runs each natively, on wasm, and on wasm at `-Oz` (the manifest's `WASM_SIZE`
    target), which is recorded beside them and never compared;
  - the tool is held to 33 crafted cases, the gate's comparison (`costTimesSaid`) to 7 crafted runs, and the readers of
    a run's numbers (`costTimes`, `costMemory`) to a run's own lines; the player refuses `cost` by name.
- **Its render's CPU work is held as the instructions it executes,** which no load moves, where a time cannot be held
  (AUD-45; decision 98, made precise; `examples/loop/cost.json`, `tools/loop-cost.mjs`):
  - the harness's `loop count <seconds>` renders the loop offline once for that many whole seconds, from 1 to 600, as
    each of `loop cost`'s renders does, untimed, and says the frames it rendered. No argument or more than one, and a
    number outside 1 to 600, are refused by name;
  - the gate runs it from the native release build under Valgrind's cachegrind, which runs the program on a simulated
    processor and counts each instruction it executes, at 2 s and at 4 s, three times each. Each run's difference over
    the 2 s between them is the render's instructions a second of audio, so what a run costs once, the program's start,
    the WAV's decode and the context's make, falls out of it;
  - a count is a toolchain's: the processor's architecture, the C compiler kama builds with (clang, by its version), the
    C library (glibc, by its version) and Valgrind's version, since another compiler or C library makes another program.
    It is held to the record's last entry on its own toolchain, the median of its 3 runs give or take three times their
    spread, which is none where the count is exact: above it fails, saying by how much; below it passes and asks to
    lower the record. On x86-64, Valgrind's simulated processor answers the same CPUID on any host with AVX2, so glibc
    picks the same `memcpy` and `memset` on any runner, AMD's or Intel's;
  - where `KAMA_AUDIO_INSTRUCTIONS=1`, as on CI's Linux job, a machine with no Valgrind fails, and so does a toolchain
    the record lacks; elsewhere each is said and passes. Valgrind does not run on macOS on Apple silicon or on Windows,
    whose gates skip the leg, saying so. The times stay measured beside it, since a cache miss or a stall costs time
    without adding an instruction;
  - `tools/update-loop-cost.sh instructions "<why>"` writes the count on this machine's toolchain. CI's is written from
    its own gate's run, which prints the toolchain and the count: `node tools/loop-cost.mjs instructions record` with
    them and the reason. CI's job makes each warn line a warning annotation, as it makes each FAIL line an error, so
    that count is read without signing in (`.github/annotate.awk`, held to 2 crafted outputs);
  - recorded on 2026-12-16 from CI's Linux job (x86_64, clang 21.1.8, glibc 2.43, Valgrind 3.26.0): 16,238,874
    instructions a second of audio, its 3 runs the same to the instruction. Measured the same day in a Linux container
    on the Mac (aarch64, clang 18.1.3, glibc 2.39, Valgrind 3.22.0), a toolchain no gate runs and so not recorded:
    12,268,552, the same on each of 3 runs at each length. Counted there at 1 s and 3 s it is 354 more, and at 3 s and
    5 s 5 fewer;
  - the tool's count is held to 30 crafted cases, the gate's leg (`instructionsCounted`) to 10 runs of a fake
    `valgrind`, its reader (`countInstructions`) to cachegrind's own lines, and `loop count` to 7 cases natively; the
    player refuses `count` by name.
- **Its worklet's instance carries none of its runs** (the template, above): `main` is gated `!AUDIO_WORKLET_INSTANCE`
  beside a stub `main`, and `src/instance.kama` holds the twins of the runs the instance leaves out, so `main.kama`
  imports the same names in every build.
- **Publishing:** the package carries the example without its golden, as `@kama/graphics` carries its cube. The WAV
  ships, since the example cannot play without it.

## `examples/sfx`

The upper tier's own program for AUD-30 (its step 7; decisions 103 to 111): a scripted scene of a game's sounds on
`audio::sound`, in its first form. It is a program of its own beside the tests, `examples/sfx/kama.json`, on the package by
path, with `reproducible-float` and `AUDIO_WAV` on.
- **Its sounds are seven WAVs in `assets/`,** mono 16-bit PCM at 48 kHz, written by `tools/make-wavs.mjs` and committed:
  - four footsteps, `step-1.wav` to `step-4.wav`, 5,760 frames each (0.12 s), two shots, `shot-1.wav` and
    `shot-2.wav`, 24,000 frames each (0.5 s), and a bed, `bed.wav`, a loop of 24,000 frames (0.5 s);
  - each seeded noise, xorshift64 (13, 7, 17), through a one-pole lowpass under an envelope that rises linearly over its
    attack and then falls by a fixed factor a frame, every step an exactly rounded IEEE-754 operation or `Math.round`, so
    every machine's node writes the same bytes. The bed's envelope is flat, and its first 2,400 frames are crossed
    linearly into the 2,400 its noise runs on past its end, so its loop has no seam;
  - the gate holds each file to its script's bytes, and the check to 3 crafted copies of the folder: a sample changed,
    a short file and a file missing, each refused by name.
- **Its three sounds and its three game parameters are defined in `assets/sounds.json`** (AUD-30's steps 4b and 6f,
  decisions 127 and 133), beside the WAVs: a record of each sound, `footstep`, `gunshot` and `bed`, its options, its bus
  by name, its curves by their parameters' and its variations by their files' (§ Sound records), and one of each
  parameter, `surface`, `pace` and `gunfire`. The scene reads it through `std::asset` and std's JSON reader, strictly,
  so an unknown field is refused, once with the WAVs (`soundsDecoded`), and makes each sound by `Sound.fromRecord`
  through its shelf (`SceneShelf`): the seven buffers by their files' names, its buses, `steps` and `shots`, and the two
  parameters the step's curves read.
- **Its scene** (`src/scene.kama`) is 13 cues over 144,000 frames, 1,125 quanta (3 s). A cue is a quantum and a play,
  with the changes made before it:
  - a mixer of 64 voices, and 16 voice nodes more for voices fading out, as its defaults are, its picks drawn from the
    seed 2026, and two buses under its master, the steps' at 0.8 and the shots' at 0.5. The steps' bus carries a
    lowpass at 3 kHz, a stereo panner at -0.25 (decision 129) and the compressor the shots key, and the master a
    compressor at Web Audio's defaults (decision 131), so the whole mix is heard through it;
  - **a step:** the four footsteps as variations, `RandomNoRepeat`, each play's pitch drawn within 50 cents and its
    level within 2 dB either way, placed, played at the walker. The walker is an emitter moved first to the step's place
    on a circle of 2 m around where the listener starts, an eighth of a turn a step. There are 8 steps, every 150 quanta
    from quantum 8;
  - **a shot:** the two shots as variations, placed, at most 3 at once and `Oldest` stolen past that, played at a fixed
    place ahead of the listener. There are 5 shots from quantum 400, 22 quanta apart, so the fourth and the fifth steal
    the first and the second while each still plays;
  - **a bed** (AUD-30's step 3b, decisions 116 and 126): the bed's loop as a sound of its own, at a gain of 0.5 on the
    master, placed, with a fade of 0.1 s, played in the first step's cue at an emitter of its own 4 m behind where the
    listener starts, 0, 0, 4. That emitter is moved 2 km off, to 0, 0, 2000, in the first shot's cue, where the bed is
    heard 66 dB below its level, under −60 dB, so it goes virtual; back in the step's at quantum 758, so it comes back
    where its clock says, through its loop; and the bed is stopped in the last step's. It is played twice in the first
    step's cue, as a game's two triggers of one ambience in one frame, and its cooldown of 1 s (AUD-30's step 4a,
    decision 127) refuses the second, `TooSoon`, which changes nothing, so the golden is the bed's single play's;
  - the listener moves to 1, 0, 0 in the step's cue at quantum 908;
  - each change is made in a cue with a play, so it lands in the quantum the play starts in, which the play's report
    names (decision 111).
- **Its uses of the mix** (AUD-30's step 6f, decision 133), six of them, one of each thing step 6 built:
  - *a key* (`duckOf`): the shots' bus into a compressor on the steps', at −40 dB, a ratio of 2, no knee and no makeup
    gain, 5 ms in and 0.2 s out, so each shot lowers the steps by itself and they come back as it ends;
  - *a send* (`punchOf`): a quarter of the shots into a bus of its own under the master, squeezed there 20 to 1 above
    −40 dB and mixed back under them, so a shot is bigger;
  - *a snapshot* (`fightOf`): the fight, started in the first shot's cue and stopped in the step's at quantum 758, the
    steps 4 dB down and the squeezed shots 6 dB up, 0.05 s in and 0.3 out;
  - *a parameter of an effect by a game parameter* (`dulledBy`): `gunfire`, how loud the shots are, −80 to 0 dB, set at
    each cue to the loudest peak their bus's meter last read, closes the steps' lowpass from 3 kHz at −60 dB to 900 Hz
    at −10, bent by −0.3, as ears are dulled after gunfire;
  - *an emitter's own value of a labelled one*: `surface`, `concrete` or `gravel`, the walker's, gravel from the first
    step after the shots; its step is 3 dB louder and 400 cents higher on it;
  - *one the mixer works out*: `pace`, a `SpeedAbsolute`, from the velocity the scene gives the walker along its circle,
    1.5 m/s and 4 at the two steps after the first shot; its step is as made at 1.5 and 5 dB louder at 6, bent by 0.3.
- **Each shot is held to the steal rule as it is made** (`stealHeld`, decision 124): with the 3 shots its limit holds
  among those the mixer held just before the play, the play must steal the oldest and leave the rest; with fewer it
  must steal none. So a steal is held to what the mixer had read when it chose, wherever its updates fell, not to one
  outcome of the script. The play it stole is recorded (`Scene.stolenOf`). The rule is held first on crafted plays: of
  cues 3, 4 and 5, cue 3 stolen is taken, cue 4 stolen and none stolen each refused; of cue 5 alone, none stolen is
  taken and cue 5 stolen refused.
- **The bed is read after each update and held at the scene's end** (`Scene.bedHeld`, decision 126), in every render,
  replay and live run: its second play in cue 0 refused as `TooSoon`, and no other answer taken; one bed played,
  started on the frame cue 0's play started on; gone virtual at the update that
  made the first shot's cue, or, where no update had read its playhead before that one, at the first after the one that
  did, as a voice goes virtual only once an update has read where it is; back at the update that made the step's at
  quantum 758, at no other update; after each update it was virtual at, its position its frames since its start wrapped
  through its loop, to the frame; and stopped by the end. A frame a second late can make two of its cues before one
  update, which weighs it as the second leaves it, and the rule follows: where the update that brought it back is at or
  before the one due to make it virtual, it is never virtual; where the update that brought it back also made the last
  step's cue, which stops it, it is stopped virtual and never comes back; and where the update that played it also made
  the first shot's cue, it is played far off, virtual from its first frame, and first starts with the play of the step
  at quantum 758, or never where it was stopped first. The first way it was not is named.
- **`renderScene`** renders it offline at 128 frames an update from given landings, the golden's path:
  - each cue is made before the update whose quantum begins at its landing, and cues landing together are made before
    one update, in the script's order;
  - it renders `framesFor(landings:)` frames, the scripted scene's 144,000 and the latest play's lateness, its landing
    less its scripted frame, so a scene played late is rendered through its last sound;
  - each play must be reported started where it landed, and the shots stolen as the scripted frames have them, cues 3
    and 4 by cues 7 and 8 and no other play (`stealsScripted`);
  - a landing that is not a quantum's first frame, at or after the cue before's, within the scene, is refused by name.
- **`replayScene`** renders a live run again update for update (decision 124), from what its updates did (`LiveRun`,
  `Scene.run()`): the playhead each update settled, and each cue's update, start, steal and the shots' level it read.
  That level is the audio side's as the live update found it, which a replay's own meter does not say, so each cue of a
  replay reads its run's (`Scene.hearAs`), and a run short of one is refused.
  - For each of the run's updates, the cues it made before it are made again in its order, their calls held to the
    frame their plays started on (`holdUntil(time:)`), then an update renders to the playhead the live one settled
    (`suspend(suspendTime:)`) and reads the way back there. An update whose playhead did not move renders nothing, the
    render starts at the first that moved, and those at or past the render's end are passed over; then one update
    renders the rest. So each play is chosen from what the live mixer had read when it chose.
  - It renders `framesFor` the run's starts. A playhead that is not a quantum's first frame at or after the one before,
    a cue made before an update the playheads do not reach, and a replayed update settling another playhead are
    refused by name.
  - Each play's choices are held to the run's before its bits (`Scene.choicesAs`): every cue's steal, then every
    cue's start, the first that differs named, so a choice made from other knowledge is told apart from a route that
    renders a choice otherwise.
- **A play never heard is put where the plays made with it landed** (`Scene.update`): a play stolen before the update
  that would start it, by one made before that same update, is never started and never reported, so it is taken as
  started where the first later play reported started began, which is of its update. `Scene.endFrame()` is the scene's
  end as it landed, its scripted end and the latest lateness, once every play has started.
- **`sfx offline`** renders the scene from its scripted frames and holds:
  - first, the steal rule on its crafted plays;
  - each play reported started on its cue's frame;
  - each shot held to the steal rule, and the first two shots stolen by the fourth and the fifth, and no other play;
  - the render heard, its loudest sample above 0.05 and at most 1 (0.5927302), so a silent or clipped render cannot be
    written as its golden;
  - the render to its golden, `7852ac8b…0e0a`, on all four legs;
  - each of its six uses heard (`usesHeard`): the scene is rendered without it, and the two are the same to the bit up
    to the landing of the first cue it changes and apart before the next one lands, and the scene is louder for it, or
    quieter, by 0.1 dB or more over the cue where it is heard clearest. The key's 2.09 dB quieter over cue 6, a step
    with three shots sounding; the send's 0.84 louder and the fight's 0.45 over cue 3, the first shot; and over cue 9,
    the first step after the shots, the gunfire's 0.53 quieter, the surface's 1.07 louder and the pace's 2.73;
  - then five crafted landings: the last cue 40 quanta late renders 149,120 frames, 40 quanta past the scripted scene,
    its last step heard past frame 144,000 and its last quantum silent; cues 4 to 8 made before one update, at the
    eighth's 62,464, so the fifth shot steals the second before either starts, each play reported started at 62,464, the
    second shot's by the rule above; and the bed's cues two at a time before one update, each held by the bed's rule:
    cues 0 to 3, at the third's 51,200, so the bed is played far off, virtual from its first frame, and first starts at
    97,024; cues 3 to 10, at the tenth's 97,024, so it is sent off and brought back before an update weighs it, and is
    never virtual; and cues 10 to 12, at the twelfth's 135,424, so it is brought back and stopped before an update
    weighs it, and never comes back;
  - then a scene's record of its updates, held on an offline scene whose updates render 1,024 frames, three of them,
    cue 0 made after the first: the playheads 1,024, 2,048 and 3,072, and cue 0 made before the second, started on
    1,024 and stolen by none;
  - then the updates of `sfx live --hitch 610` replayed, crafted from a run this Mac made (RESEARCH.md § 20.6): its
    playheads 0, 29,440, 58,880, 88,320, 117,632, 146,816, 176,640 and 205,952, its cues made before its third to its
    seventh updates and starting at the playheads they settled. Its mixer still held the first three shots when the
    fourth and the fifth were made, so the replay steals cues 3 and 4 by 7 and 8, as the run did, where a render from
    its landings alone, reading ends every quantum, steals none. Recorded with its last six cues reading the shots at
    −14 dB, it renders another cue 9, whose step is dulled; recorded with no level for its last cue, it is refused for
    it. The same run recorded with no steal is refused for cue
    3's steal, and recorded with cue 12 started on frame 176,700, which a play held there starts on the quantum after,
    for cue 12's start.
- **`sfx live`, natively** (decisions 89, 111 and 124):
  - a real-time context at 48 kHz plays the scene on miniaudio's null device, through the loop's recording device
    (`src/recorder.kama`);
  - the cues are made as a game makes its plays: about every 10 ms, those whose scripted frame the playhead has passed,
    as the last update settled it, then the mixer is updated;
  - `sfx live --hitch <ms>`, a whole number from 1 to 1000, makes its frames that many ms apart instead, as a game's
    that stalls, so plays land late, some past the scripted scene. The run is held to what the hitch makes (decision
    112), since a hitched run that landed nothing late proves nothing:
    - on the wall clock, the clock a game's frames run on, its frames that could make cues at least the hitch apart;
    - on the context's own clock, each play landed at least its update's step after its scripted frame: the frames from
      the playhead it was made at, the one the update before settled, to the one its own update settled;
    - it prints its latest play's lateness, its least step and its frames' least gap. Anything else after `live` is
      refused by name, which the gate holds in 6 cases; it runs `--hitch 200` natively in debug and release;
  - every live run, hitched or not, first holds that guard on crafted runs. The playheads of a run on Firefox's mock at
    a quarter of real time, its frames 200 ms apart and its latest play 4,736 frames late, one play exactly its step
    late, are taken. The same run is refused with every frame 10 ms apart, with its first two or its last two 199 ms
    apart, with no frame recorded, and with its first or its last cue made a quantum before the playhead reached it. It
    says so in a line the gate holds;
  - each play's start frame is read from its voice once an update reports it. Each must be a quantum's first frame, at
    or after the cue before's, and cues made before one update must start on one frame;
  - each play's lead is printed, its start frame less the playhead the update that carried it settled, and the least and
    the most of them;
  - the device plays until it has been handed the scene's landed end (`Scene.endFrame()`), onto a tape of up to
    288,000 frames (6 s). The scene is then replayed offline update for update (`replayScene`), each play's choices
    held to the live run's, and every frame of that render, both channels, is held bit for bit to what the device was
    handed, a tape short of it refused by name;
  - the run first holds that comparison against a crafted render of the scripted scene and 256 frames more: a tape with
    a frame changed past the scripted scene, at 144,200, and one a frame short each refused for it, and the render's own
    held. It says so in a line the gate holds.
- **`sfx live`, on the web,** on both routes (decisions 89, 92, 111 and 124):
  - the isolated route is one build whose memory is shared; the page route is the `WEB_PAGE` build, its worklet's
    instance built first for the mode from the player's part (`--select PART=SFX_PLAYER`), with none of the example's
    files (decision 95), packed from `examples/sfx/instance/` (git-ignored) and opened from a Blob
    URL (`js/sfx.js`'s `sfx_url`). Each run prints its route;
  - a real-time context at 48 kHz plays the scene on the package's web device, on each browser's fake output, its cues
    made as natively at each of the app's ticks, at most 100 a second, once its output is recorded; each play's start
    frame is read and held as natively, and each play's lead printed. With `--hitch <ms>` the app acts, making its cues
    and updating its mixer, only at ticks that many ms apart, and is held as natively, its frames those ticks from its
    recorder's first quantum on;
  - its output is recorded by a worklet node of the page's own (`js/sfx.js`), fed by the package's node: its
    processor posts each quantum it is fed, both channels, with its own count of the frames it was fed before. The
    cues wait for its first quantum. Two things about it are as Chromium's renderer needs them (its
    `third_party/blink/renderer/modules/webaudio`, read at 157.0.8103.50):
    - the count is the processor's own, not the worklet's `currentFrame`, which Chromium sets at each quantum's end
      only when it takes the graph's lock at a try (`BaseAudioContext::UpdateWorkletGlobalScopeOnRenderingThread`),
      so a quantum rendered while the page's thread holds that lock is labelled as the one before. Seen: one quantum
      in 10 runs of 1,168 on the page route in Chrome for Testing, the count unbroken and the tape held. The run
      prints how many of its quanta read a `currentFrame` behind its count less the greatest seen, and how far its
      first read was behind the greatest: the lag the device's placement must outlast (decision 125);
    - the recorder has one output, silent, connected to the destination, so it is pulled with the graph each
      quantum. A node with no output connected is one of Chromium's automatic pull nodes, processed after the graph
      only when their list's lock is taken at a try (`DeferredTaskHandler::ProcessAutomaticPullNodes`), so a quantum
      can pass it by;
  - each tick reads every quantum that came, oldest first, and puts each on the tape, both channels, after the
    tape's last frame. So the tape holds every frame the browser rendered from the recorder's first, once and in
    order, whatever the page's thread was doing and however long a silence lasts. A quantum whose count is not the
    tape's frames, having skipped frames or repeated them, fails the run, as does one past the tape's 480,000
    frames;
  - once every play has started, the scene is replayed offline update for update (`replayScene`), over `framesFor`,
    each play's choices held to the live run's.
    The run goes on until the tape holds that render's last frame, placed by the first frame with sound in each on
    either channel, and 4,096 frames more: it reads no clock. Then the context is closed and the tape held to the
    render, each channel bit for bit: the tape must begin in silence before the scene's first sound, and hold the
    render's last frame and 4,096 after it, silent. A frame the browser passed by or rendered twice between the
    scene's first sound and its last moves every sound after it, so the hold fails on it;
  - the run first holds that comparison on crafted tapes against a crafted render of the scripted scene's frames and
    256 more, its left channel a ramp of 100 frames from frame 1,000 and 0.25 at frame 144,100, its right half of its
    left and 0.125 at frame 990, the render's first sound and on the right alone:
    - a tape read from silence through 4,096 frames after the render's last is held, and those are the frames the
      run waits for;
    - one a frame short of them, one begun at the first sound, one with a frame changed on either channel, one with
      its channels each other's, refused at frame 990, one with frame 144,100 changed and one with sound in the last
      of the 4,096 frames after the render are each refused for it, the frame named;
    - a tape still silent is refused, and the frames the run waits for cannot be said of it.

    It says so in a line the gate holds;
  - and it first holds its reader on crafted runs: a sound, then 40,960 frames of silence in two runs, then a sound,
    each kept at its frame; a run that skips a quantum, one that repeats one, a first that follows frames never read
    and one past the tape's end each refused for it, and one that ends at the tape's end taken. It says so in a line
    the gate holds;
  - in the pinned Firefox and Chrome for Testing, debug and release, on each route (`kama run --headless --target WASM
    -- live`, and `--target WEB_PAGE`), held as the native run is, and to its route; and hitched, at release on each
    route in each, by `--hitch 200` and by `--hitch 1000`, a second, where the silence between two footsteps is longer
    than 32,768 frames;
  - the reader this run had first was an `AnalyserNode`'s newest 32,768 frames, both channels mixed, read every 0.1 s
    and stitched into the tape where the frames it shared with the tape's newest equalled them. A window that shared
    only silence with the tape could not be placed, the browser's clock being a quantum or two off, so a silence
    longer than a window less the frames between two reads failed the run: a run hitched by 200 ms comes within about
    100 ms of that, which CI's macOS leg crossed once (run 50718554961); one hitched by 800 ms failed in Chrome for
    Testing on both routes and in Firefox on the page route, and one hitched by a second on every run tried.
    `examples/loop`'s live run keeps that reader, its sound never silent.
- **`sfx play [--volume <0 to 100>]`,** every build's, as the loop's player (decisions 96 and 97):
  - the scene played on the platform's default output, natively miniaudio's and on the web the package's web device on
    either route, its cues made as `sfx live` makes them, until every cue was made and the playhead passed the scene's
    end;
  - its master set first to the volume over 100, 100 by default, at once rather than over the bus's glide, so the scene
    is heard at it from its first play. It says the master's gain, read back from the bus, and holds nothing else;
  - it takes a whole number from 0 to 100 or nothing, and refuses anything else by name;
  - the gate plays the player's build at volume 0, natively in debug and release, skipped only where the loop's player
    is, and on the web at `--release` on each route in each pinned browser on its fake output, and holds the clock it
    reached to the scene's end, 3 s.
- **Its player's web code as a player gets it is held to its record,** `examples/sfx/web-size.json`, as the loop's is
  (decisions 90 and 96): the page route's build, its wasm, JS and worklet's instance, the headline of the sound tier's
  rows in FEATURES.md, and the isolated route's, its wasm and JS, each part at brotli quality 11 without the page shell
  or the seven sounds and their records, each built at `--release` with its harness left out and run through Closure.
  `tools/update-web-size.sh --example sfx <page|isolated> "<why>"` alone writes an entry. Its worklet's instance is the
  loop's in size and code, since the audio side renders every kind of node whichever a program makes; since step 4b
  its static data lies 12 bytes further on, which moves the addresses its code names, 18 bytes more after brotli.
- **Its costs are measured as the loop's are** (decisions 90 and 98; `examples/sfx/cost.json`, `tools/loop-cost.mjs
  --example sfx`):
  - the harness's `sfx cost` plays the scene 8 times over on one offline context and one mixer, each time after the
    last's end, as a game keeps playing (`Scene.playedOver`): its 104 plays in 1,152,000 frames (24 s), each cue made
    before the update whose quantum begins at its scripted frame. Each play is held to have started there, and the
    first time's steals as `sfx offline` holds them, so what is timed is the scene;
  - the whole render, the cues made and the updates, is timed in ms of one core a second of the audio it made, the
    median of 3 renders after 2 untimed; the seven sounds' decodes before each render are timed the same way, a second
    being the frames decoded;
  - its memory is drawn from a counted `AudioMemory` (decision 36) in three parts, each held to the record a pointer
    width as the loop's is: the offline context's at the scene's options, which is everything out at the render's end
    that is no other part's, so what its graph still holds for the plays and what a render kept show as its growth; its
    mixer's, with the scene's buses, sends, snapshot, game parameters, sounds and emitters, the walker and the bed's;
    and its seven sounds' buffers'. The
    render's own output is apart. The run also says what was drawn while the scene played and held at its end, and the
    most out at once;
  - `Scene.update` reads the start of each play not yet read and passes over the rest, so an update's own cost stays the
    mixer's however many plays were made;
  - the harness's `sfx count <times>` plays the scene that many times over offline once, from 1 to 200, as each of
    `sfx cost`'s renders does, untimed, and says the frames it rendered. No argument or more than one, and a number
    outside 1 to 200, are refused by name;
  - the gate runs `sfx cost` from the release builds natively and on wasm, holding its lines, its plays and its frames,
    holding its memory to the record and comparing its times with it; and counts `sfx count` under Valgrind's
    cachegrind at 2 and 4 times the scene, three runs each, each run's difference over the 6 s between them the
    scene's render's instructions a second of audio, held to the record on its toolchain as the loop's are, and
    required on CI's Linux job; recorded on 2026-12-19 from that job (x86_64, clang 21.1.8, glibc 2.43, Valgrind
    3.26.0): 79,299,500 instructions a second of audio, its 3 runs the same to the instruction, about 4.6 times the
    loop's; and 58,805,848 since step 6f (2026-12-28), about three quarters of them its three compressors',
    by function on aarch64;
  - `tools/update-loop-cost.sh --example sfx <memory|times|instructions> "<why>"` writes the record. The tool's
    `--example` is held to 10 crafted cases, the gate's leg to 4 runs of a fake `valgrind` handed sfx, and `sfx count`
    to 6 cases natively; the player refuses `cost` and `count` by name.
- **Every build ships `assets/`** but the worklet's instance, as the loop's do; `PART`'s `SFX_HARNESS`, the default,
  adds its golden, and `SFX_PLAYER` carries no harness, refusing `offline`, `live`, `cost` and `count` by name. Each
  run's first two lines name the build and whether the harness is in. Its golden check, its recording device and its
  page JS are the loop's (`src/golden.kama`, `src/recorder.kama`, `js/sfx.js`).
- **Publishing:** the package carries the example without its golden, as it carries the loop. The WAVs ship, since the
  example cannot play without them.

## `examples/bench`

The listening bench (AUD-61; AUD-30's second part, step 7b; decision 134): a page for an ear to judge spatial sound by,
its settings changed as it plays. `kama run examples/bench/kama.json --target WASM -- play` opens it. It is a program of
its own, `examples/bench/kama.json`, on the package by path, for either of its web routes, as `examples/sfx` is.
- **What is on it** (`web/shell.html`): the listener seen from above, facing up the page, and four sources around it on a
  map that reaches 4 m, 40 or 200, each dragged as it sounds; for each its switch, its height from the ears, which way it
  faces, a wall put before it or taken away, its distance, elevation and bearing, and its level in each ear; a line from the
  head to where each is heard; a switch that turns the
  narrowing off and on, for hearing the two against each other; `nearSpread`, drawn as a ring,
  `heightSpread`, `sideSpread`, `refDistance`, `rolloffFactor`, `maxDistance`, a ring too, the cone's three, drawn at each source, and
  `airAbsorption`, set on every source's sound at once; `dopplerFactor`, set so too, a button that has a source fly past, how fast
  it goes and how far aside, and how far each one's pitch is bent as it goes; the level and the cutoff a wall leaves, for every
  source behind one; and the volume. Each later part of step 7 adds its own. Its `maxDistance` is 10 m at first, where a sound's is 10,000: past
  the nearest map's edge, so it holds nothing there until a hand brings it in, and a source dragged 100 m off on a wider map is
  as loud as one 10 m off, so what the air takes of it is heard. Its `airAbsorption` is 1, and its `coneOuterGain` 0.25, which
  is heard once a hand gives the sounds a cone. Its `dopplerFactor` is 0, a sound's own.
- **A source flies past** along x for 5 s, at the speed and as far aside as is set, nearest halfway, then is back where it was:
  the bench moves it at each update, by a clock of even seconds, and sets its velocity. One dragged goes by how fast the hand
  moves it, over 0.1 s and at most 100 m/s. A source's pitch is read from its voice's position over 0.1 s, not worked out.
- **Its sources** (`src/bench.kama`) are placed sounds, each with its own emitter, and its own bus with a meter: footsteps
  0.2 m to the right of the listener and 1.6 below, one every 0.5 s; a hum, a loop, 2 m to the left; shots, one a second,
  ahead on the right; and the hum again 3 m overhead, lowered six semitones by a pitch curve. Each is off until its
  switch, whose click is the gesture a browser waits for, so the page opens silent.
  - They are `examples/sfx`'s seven sounds by the same recipe, made by the program before their rounding to 16 bits
    (`src/noises.kama`), so the bench packs no file: kama takes no `assets` from outside a project.
  - A source's level is what its bus's meter reads, an RMS over 0.1 s, so the page says what the audio side rendered and
    works out nothing itself. A source played again and again is silent between its plays, so its loudest over its period is
    held. The meter holds each ear's loudest sample for the loop's 0.5 s too, which the script below holds the hum's level
    by.
- **A second listener** (decision 138), a fainter head beside the first, is dragged about the floor and weighed by a slider,
  0 when the page opens, so the bench is one listener's until it is raised.
- **An `Act` is what a hand does,** four numbers: a source moved, raised, turned on or off, turned to face another way, put
  behind a wall, or flown past; the second listener moved; a setting set; the
  narrowing off or on; the volume. The page queues each its hand makes (`js/bench.js`, `csrc/bench.h`), and the program
  takes them in order at each of the page's refreshes, updates the bench and hands it back to be drawn (`src/page.kama`).
- **It is held by a script of 41 acts** (`src/script.kama`), a source heard after each but five, once 1.2 s are past: the
  act's own coming in, what the meter held from before it let go, and the hum's loop once round. What is held does not turn
  on when it is read, for a page reads when it is drawn: how a source leans is the two ears' at one moment, the same at any,
  and how loud the hum is, is its loudest sample, which its meter holds until the loop comes round to it again. A source
  played again and again is silent between its plays, so where one that is due reads silent the next reading is waited for,
  5 s at the most. So a page drawn every 0.32 s or oftener is held as one drawn at every refresh is, with stalls of up to 2
  s; at a hosted Mac's pace the mean over the readings there were missed what was due by 0.7 dB, and a footstep read between
  two was silent. It is held to how much louder it is in the right ear, within 0.15 dB, or at a side 0.5, where a pixel of a
  drag is most, of a number worked from the pan's law apart from the package, or in one ear alone, or silent. The footstep
  is 0.19 dB to the right, in the right ear alone with the narrowing off, and 0.19 again with it on; the overhead hum 0.47,
  and silent once off. The hum dragged to the left is 22.08 dB louder there; a second listener dragged 0.8 m past it, heard by
  nothing yet, leaves it so, and weighing 1 leans it 9.31 to the right, 7.96 louder by how near it is, and weighing 0 again
  gives both back (decision 138). From there past the listener to 0.5 m on
  the right it is 22.08 there, and 7.96 dB louder than 2.5 m off; with a `nearSpread` of 2 3.14, raised 0.5 m 2.19, and dragged
  0.5 m ahead at that height 1.78; then with a `heightSpread` of 0 2.70, a `sideSpread` of 0 3.01, a `refDistance` of 0.5
  6.42, and a `nearSpread` of 0 7.66. Two settings leave it where it is and are heard in its level alone, within 0.05 dB:
  0.87 m off, a `maxDistance` of 0.6 makes it 3.19 dB louder than it was, and a `rolloffFactor` of 0 1.58 more. Then it is
  as loud at any distance, and twelve acts are heard in its level alone: a `coneInnerAngle` of 60, facing 106° off the
  listener, 4.17 dB quieter; facing 35° off 3.94 louder, and 145° off 7.17 quieter; a `coneOuterAngle` of 120 4.64 quieter
  still; a `coneOuterGain` of 1 whole again; behind a wall 11.43 quieter, by a cutoff of 100 Hz 5.27 more, by a level of 1
  10.46 louder, and with no wall 6.24 more; 190 m off 0.28 quieter, by an `airAbsorption` of 10 2.11 more, and by 0 2.39
  louder. What each filter leaves of the hum is its loop's own loudest sample through a filter worked apart from the
  package. Then it flies past 3 m ahead at 30 m/s with a `dopplerFactor` of 1, its pitch 158.17 cents up at the most and 144.93
  down, within half a cent, and 10 m ahead at 7 m/s with one of 2, 62.39 up, within 3, each time back where it was after. With
  the volume at 0 it is silent.
  - `bench offline` hands them to the bench over an offline context, with no page, on every leg, at a page's quick pace and
    again at a slow one's that stalls;
  - `bench check` makes each as a hand does, by the page's own events on its own controls, so each comes back through the
    page, and holds the page's text for each source to the bench's reading each time the page writes it, ten times a
    second. The gate runs it in each browser, on both routes, debug and release, on the browser's fake output, so nothing
    is heard. Its picture is held by no golden.

## Proved by mutation

### The ring and the backlog

Each mutation of `src/rt/ring.kama` runs through the whole gate (`.scratch/aud29/mutate_ring.py`), and the file is
restored byte for byte after each. **38 of 39 mutations turn a case red, none by a hang,** since the thread cases have a
deadline.
- **The flush publishing each item on its own** can be seen only from another thread. The backlog's thread case
  catches it every time: red on every leg in 5 of 5 runs.
- **The one missed is the publish made relaxed.** That is a weak-memory race, and no deterministic test holds it: the
  million-command crossing caught it in one run and missed it in the next. So the release and acquire pair is held by
  review.
- **Removing `publish()`'s early return when nothing is staged** is equivalent, since it stores the same head, and it is
  dropped.

### The slot table

Each of 47 mutations of the table's code runs through the whole gate (`.scratch/aud29/mutate_slots.py`), and the file
is restored byte for byte after each. **All 47 turn a case red, none by a hang.**
- **The first pass caught 43.** Each of the four it missed showed a case too loose, and the case was sharpened:
  - **a slot exactly at the bound passing:** the case named slot 7, and the storage's index wraps, so only the slot just
    past the table lands on a taken row;
  - **`nextRelease()` keeping the row's link:** the stale link only reaches the free chain's end, so a full table must
    stay full once its slots are retaken;
  - **a freed row left released:** an id of its next generation could then be freed before any take answered it;
  - **`retired()` answering how many are held:** the wrap case checked it only where the two were equal.
- **`free()` clearing the row's link** was dropped before the pass, since `nextRelease()` has already cleared it: a row
  leaving a chain has its link cleared where it leaves, as `take()` does.

### The program's memory, the contexts and the first node

Each of 40 mutations of `src/memory.kama`, `src/context.kama`, `src/gain.kama` and `src/graph/graph.kama` runs through the
whole gate (`.scratch/aud29/mutate_handle.py`), and each file is restored byte for byte after each. **39 of 40 turn a
case red, none by a hang.**
- **The first pass caught 37.** Two of its misses showed the tests blind to the global heap: `global()`'s deallocate
  giving nothing back, and an arena's blocks handed back to the global heap. The tests program now counts its global
  heap, and the case that reads it catches both.
- **The options' default `length` made 0 is equivalent,** and is dropped: the one constructor,
  `make(length:, sampleRate:)`, writes `length` before anything reads it.

### The commands

Each of 53 mutations of the ring's room and the backlog's move (`src/rt/ring.kama`), the commands, the flush, the
state's parts and a make that sends (`src/graph/graph.kama`), and the context's new options and seams
(`src/context.kama`) runs through the whole gate (`.scratch/aud29/mutate_commands.py`). Each file is restored byte for
byte after each, and a mutation kama refuses to compile would count as invalid, not caught. **52 of 53 turn a case red,
none by a hang.**
- **The defaults' case, green on its first run,** catches each default made one smaller: the nodes', the ring's and
  the backlog's.
- **The one missed is the flush sending releases while the backlog still holds commands.** On one thread it cannot be
  seen: the backlog stops moving only when the ring is full, so no release has room. The check matters only when the
  audio side pops on another thread between the move and the releases, which would let a release overtake its node's
  make. That is a race no deterministic case holds, so the check is held by review, as the ring's release store is.

### The slot array, the audio side and the way back

Each of 52 mutations of the slot array (`src/rt/ring.kama`), the engine (`src/graph/engine.kama`), the way back's read
and the state's new parts (`src/graph/graph.kama`) and the context's new seams (`src/context.kama`) runs through the
whole gate (`.scratch/aud29/mutate_audio_side.py`), and each file is restored byte for byte after each. **All 52 turn a
case red, none by a hang, and kama refuses none.**
- **The first pass caught 49 of 51.** Each of the two it missed showed a case too loose, and the case was sharpened:
  - **the slot array's read and removal naming a slot past the array:** the storage's index wraps it onto slot 0, and
    the strangers' case held nothing there. It now holds a value at slot 0 throughout;
  - **the way back sized by the command ring's capacity, not the node capacity:** every case had a ring at least as
    large as its rows. A ring of 1 with four rows now sends four releases in four quanta, all unread until the end.
- **The no-room case,** green against the stub, catches the array's no room answered as `BadCapacity`, added for it.
- **A refused release reported all the same** was the one mutation a case was written for before the pass: the program
  side's table refuses a stale report, so only a report's room shows it, with one row.

### Connections and the lifetime rule

Each of 81 mutations of the connections (`src/graph/connections.kama`), the engine's connections and its lifetime walk
(`src/graph/engine.kama`), connect on the program side and the state's new parts (`src/graph/graph.kama`), the option
and the seam (`src/context.kama`), the contract's members (`src/gain.kama`) and the slot array's `set` and `idAt`
(`src/rt/ring.kama`) runs through the whole gate (`.scratch/aud29/mutate_connect.py`), and each file is restored byte
for byte after each. **78 turn a case red, 4 of them by a hang, and kama refuses none; the other 3 are equivalent.**
- **The first pass caught 66 of 82.** Eleven of its misses showed a case too loose, and the case was sharpened, or
  written:
  - **`idAt` past the array or below 0:** the storage's index wraps slots 3 and −3 of an array of 3 onto slot 0, which
    the case held nothing at;
  - **the connections' free chain one short, a new connection not joined to its node's list, `has()` looking at the
    first connection only, the walk following one output only, and `removeFrom` taking the first only:** no node had two
    outputs, and no pool of more than one was filled. A fan-out case, with two declared connections, now holds a feeder
    and two nodes it keeps, then two new connections once all three are freed; and a duplicate is repeated after a
    later connection from the same node;
  - **`removeFrom` leaving a slot's head on a connection it gave back:** no case reused a freed node's slot and connected
    from it. A case now does, and the mutation loops the list on itself;
  - **the engine adding a duplicate, and taking a second release:** the case forged its duplicate only into a full pool,
    and no case released a released node. It now forges each while it would be taken;
  - **the two limits checked in the other order:** no case had the backlog and the connections full at once.
- **Two showed code that could not matter:** a connection's source, checked by `has()` and `removeFrom`, is always the
  node in its slot, since a slot's list leaves with its node before the slot is taken again. The field is gone, and a
  freed node's slot gives back its whole list.
- **Three are equivalent, and dropped:**
  - **`firstOut` without its range guard:** every caller names the slot of a node it holds. The guard stays, for a
    caller that someday does not;
  - **the walk in every quantum, and its flag never cleared:** without a release no node stops being able to sound, and a
    connection only adds reach, so an extra walk frees nothing. The flag saves its cost, which the gate does not
    measure.

### The offline render's first slice

Each of 55 mutations of the option, the start and `update()` (`src/context.kama`), the render in `update()`, the
output part and the marking seam (`src/graph/graph.kama`), the engine's block (`src/graph/engine.kama`), the samples
(`src/graph/samples.kama`), the buffer (`src/buffer.kama`) and the request (`src/render.kama`) runs through the whole
gate (`.scratch/aud29/mutate_render.py`), and each file is restored byte for byte after each. **54 turn a case red, 1 of
them by a hang, and kama refuses none; the 55th waits for a node that renders.**
- **The first pass caught 45 of 54.** Silence hid most of its misses: a render of zeros cannot show an overrun of zeros,
  a channel read for another, or a copy from the wrong frame. Seven were caught once the cases were sharpened:
  - **the last quantum written whole, past the length:** a mark at each channel's frame 0, where the overrun lands, now
    shows it, through a seam that marks the output;
  - **done a quantum early:** no case looked at a render with less than a quantum left;
  - **the engine's block, and the output, sized for one channel:** each read of channel 1 wrapped onto channel 0. Two
    contexts that differ only in their channels now differ in bytes by a quantum of block and a length of output;
  - **`Samples.at` and `copyFromChannel` reading channel 0, and the copy from frame 0:** the copy case marks each
    channel's last frames apart first.
- **`renderDone` checking that the render had started** was equivalent, since frames are rendered only after a start and
  a length is at least one. The check is gone.
- **`blockAt` reading channel 0 for every channel** is not equivalent, and no case can see it yet: only the engine
  writes its block, and it writes silence. The first node that renders different samples into different channels
  brings the case that catches it.

### Suspending and resuming

Each of 37 mutations of decision 3's rule (`src/graph/frames.kama`), scheduling, reaching and resuming a suspend and
its part (`src/graph/graph.kama`), the option and the calls (`src/context.kama`) and the request's `Suspended`
(`src/render.kama`) runs through the whole gate (`.scratch/aud29/mutate_suspend.py`), and each file is restored byte
for byte after each. **35 turn a case red, none by a hang, and kama refuses none; the other 2 are equivalent for
suspend.** The rule's edges were held before the pass by the cases written for them: a step past an exact frame, and
no step up, each turns a quantum's boundary case red.
- **`frameAt` taking a negative time, and an unconvertible time read as frame 0,** are equivalent here: a frame of 0
  or below is always at or before the current time, which suspend refuses as `InvalidState` either way. The first
  guard is `frameAt`'s answer for the timed calls to come, and the first of them, a source's `start(when:)` with a
  negative time, Web Audio's `RangeError`, brings the case that catches it.

### The destination and the render's order

Each of 78 mutations of the destination held from the make, the order's search and when it runs, the seams' reads
(`src/graph/engine.kama`), the destination's slot and id, the parts kept by slot and `connectFrom`
(`src/graph/graph.kama`), the destination's handle (`src/destination.kama`) and the store's fast path
(`src/store/slots.kama`) runs through the whole gate (`.scratch/aud29/mutate_order.py`), and each file is restored byte
for byte after each. **The first pass caught 71 of 78, 3 by a hang, and kama refused none.** Of its 7 misses:
- **one showed a case too loose,** now written: every cycle was reached from its own lowest slot, so a search that
  numbered every slot it reached after the first the same still closed each cycle whole. A cycle of two and one of
  three reached through the node that feeds them catch it, and the rerun catches both mutations of the count;
- **one was redundant code, now gone:** clearing each slot's `open` before a search, since every search closes every
  slot it opens;
- **five are equivalent:**
  - a node made muted, since the search, due in the quantum of every make, writes every held node's muting before
    anything reads it;
  - the search run in every quantum, or left due, which orders nothing differently and only costs more;
  - a muted node never unmuted: a cycle broke only when its nodes were freed. **Caught since 2026-12-03** by the
    `disconnect` cases, a cycle cut and the destination's cut from one (§ Disconnecting, below);
  - `nodeCapacity` of 2^32 or more taken: no allocator a test can hand has room for 2^32 rows, and both ways answer
    `OutOfMemory`, so the guard is held by review.

**72 of 77 caught, 3 by a hang; the other 5 equivalent.**

### The render and the first source

Each of 81 mutations of the slots' states and blocks, the render, the mixing rules and a source's start and lifetime
on the audio side (`src/graph/engine.kama`), the commands, the program side's start, its source states and the
capacity (`src/graph/graph.kama`), the option and the error (`src/context.kama`), the nodes' inputs and outputs
(`src/constant.kama`, `src/gain.kama`, `src/destination.kama`) and decision 3's rule for a start
(`src/graph/frames.kama`) runs through the whole gate (`.scratch/aud29/mutate_render2.py`), and each file is restored
byte for byte after each. **The first pass caught 58 of 75, none by a hang, and kama refused none.** It caught the two
mutations no earlier case could see: `blockAt` reading channel 0 for every channel (the constant's 5.1 up-mix sounds
only in the centre), and `frameAt` taking a negative time (a start at −1 s is `Range`). Of its 17 misses:
- **one showed a defect, now fixed test-first:** whether a constant keeps its channels could matter only if something
  fed it, and something could: a connect to a source was taken, so a constant not playing passed its input on. A node
  now answers Web Audio's `numberOfInputs()` and `numberOfOutputs()`, and a connect to one with no input is
  `IndexSize`. The 8 mutations of that are caught;
- **three showed a case too loose,** now written: no node fed two, no destination fell silent mid-render when a cycle
  took it in, and no case read a start's command;
- **two were redundant, now gone:** a slot's state set again at a node's make, and its channels reset each quantum, since
  every field is written before it is read;
- **eleven are equivalent for now:**
  - seven are reached only by a node of more than one channel other than the destination, whose output reaches the
    output only through a cycle, so the buffer player's stereo buffers bring their cases: a slot's blocks overlapping
    the next's (`sampleAt` without the capacity), equal counts mixed crossed, a sum never mixed up to more channels, a
    sum's channels not kept, the in-place mix-up doing nothing, the capacity's bound, and a constant's channels not
    set (nothing feeds a source now). **Six are caught since 2026-11-27,** by the `mix` cases and the stereo buffer's
    backward case (§ The render, and § The buffer player, Tested), each run by hand on the native debug build with the
    engine restored byte for byte. **The capacity's bound is equivalent:** no node's output can pass the capacity, since
    a buffer source renders at most that many channels and a sum at most its inputs' most, so the bound only guards
    the slot's block, held by review;
  - two only cost: a future start written as silence instead of flagged, and a muted node fed, which is out of the
    order and never read;
  - two are refusals the program side always makes first: a gain started, and a source started twice;
- **and one is held by review:** the slots' states never written at the make. Every field the render reads is written
  first but a slot's fixed channel count, and a wrong count only moves where a mix happens, which every linear rule
  makes the same; `Slots`' rule is that a holder writes what it reads before it reads it.

**69 of 81 caught, none by a hang; the other 12 equivalent or held by review.** **With stereo buffers' cases, 75 of
81 are caught, the other 6 equivalent or held by review.**

### A source's stop and its end

Each of 38 mutations of a stop on the audio side, the render up to it, the end, its report and the walk it makes due
(`src/graph/engine.kama`), the program side's stop, its refusals, the end read on the way back, the way back's size and
the command (`src/graph/graph.kama`) and the node's calls (`src/constant.kama`) runs through the whole gate
(`.scratch/aud29/mutate_stop.py`), and each file is restored byte for byte after each. Four cases were written before
the pass for the misses it would have had: a stop after the end, a stop on a quantum's edge, a stop's refusals at −1 s
before a start, and a stop's command. **The pass caught 32 of 38, none by a hang, and kama refused none.** Of its 6
misses:
- **one showed a case too loose,** now written: an ended source reporting its end again every quantum, which the way
  back had room for in every case. A held source that ended early, through an update of sixteen more quanta, now fills a
  way back that reports it more than once, and a released source's reports are lost; the rerun catches it;
- **five are equivalent:** three audio-side refusals of a stop no call can send (before a start, of a gain, of a node it
  does not hold), an unstarted source ending, which no call can bring about, and a stop at or before its start written
  as silence instead of flagged, which only costs.

**33 of 38 caught, none by a hang; the other 5 equivalent.**

### Parameters

Each of 109 mutations runs through the whole gate (`.scratch/aud29/mutate_param.py`), and each file is restored byte
for byte after each. They cover:
- the pool's lists and the one rule on both sides (`src/graph/timelines.kama`);
- the values, the computation, a target's start, the fast path, the end of a quantum and the rule as it drops
  (`src/graph/automation.kama`);
- the engine's parameter commands, the render of a gain and a constant, and the end of the quantum for every node
  (`src/graph/engine.kama`);
- the program side's calls, its refusals and their order, its copy, the anchor, the hold's room, the update's rule, a
  freed node's events and `[[current value]]` (`src/graph/graph.kama`);
- the API's range and calls (`src/param.kama`) and the option's range (`src/context.kama`).

Four cases were written before the pass for misses it would have had, and each was caught by its mutation:
- every event cut leaving the value where the render had taken it (the held value at a quantum's last frame);
- two targets in a row, the second from the first after the first's start was kept;
- a node the render does not run passing its events all the same;
- a freed node's event at frame 0 coming back.

**The pass caught 93 of 109, 2 by a hang, and kama refused none.** Of its 16 misses:
- **six showed a case too loose,** each now written, and the rerun catches all six:
  - an event added before every event held, whose list was lost;
  - a hold at a target's own frame with the pool full, the target counted as cut;
  - a hold after a set adding a set, which only a later call using the room it left shows;
  - a target's time constant in frames at 48 kHz whatever the rate, now held at 44.1 kHz;
  - `value()` at the set's own frame, where a later event at that frame wins;
  - an anchor sent for a ramp after a target still to start, which stops an earlier target approaching;
- **two were redundant,** now gone: a make resetting its slot's snapshot, which the quantum it lands in writes before
  the program side can read it, and clearing its slot's timeline, which the node freed from it had cleared;
- **eight are equivalent:**
  - the pool's own guard against adding with no room, and its free chain's end, which no call reaches, both sides
    checking room first. The guard is held by review, against a bug of the package's;
  - two of the fast path's conditions (an event at the next quantum's edge, never steady) and multiplying a silent
    input, which only cost;
  - a command naming an index past its node's, and a parameter on the destination, which no call sends;
  - the program side's reset of a row's `setAt`, held by review: the tests' allocator poisons every byte with 0xFF,
    which reads as −1, the reset value, so only another allocator could show it.

**99 of 107 caught, 2 by a hang; the other 8 equivalent, two held by review.**

### The speaker rules

Run by hand on the native debug build (2026-11-27), the engine restored byte for byte after each: nine mutations of
`weight` and `mixUp`, each caught: LFE in a down-mix, 5.1 to mono's centre, quad to 5.1 left discrete, 5.1 to quad's
surrounds, 5.1 to stereo's surround, quad to stereo's surround, the discrete fallback, the in-place mix-up's old
discrete rule, and a channel nothing goes to written as 0 times the sum's own channel (caught once the stereo's right
channel was infinity; with every channel finite it was not, so that case was written for it). The whole old `mixUp`
fails three cases. **9 of 9 caught.**

The capacity's down-mix, the same way: six mutations of `renderBuffer`'s down-mix and its count (never folded, counted
when nothing played, never counted, weights to the buffer's own count, every channel read as channel 0, and each sum
started from 0), each caught, the last by the zero's sign once its case was written. **6 of 6 caught.**

### The buffer player

`.scratch/aud29/mutate_player.py`, from a quiet worktree, through the whole gate (2026-11-25): 117 mutations of the
buffer's make, its writes and its window (`src/buffer.kama`, `src/graph/samples.kama`), the context's shape check and
buffer capacity (`src/context.kama`), the buffer source (`src/buffersource.kama`), its start, the context's buffer
table and holds, its loop attributes and the commands on the program side (`src/graph/graph.kama`), and the audio
side's buffers, playback, render, step, loop and reader (`src/graph/engine.kama`).
- **An abandoned first run, on the commit before the reader, found two cases too loose,** each sharpened and its
  mutation then caught: a context of no buffers is `NotSupported` by name, which the table's own refusal had passed
  as `OutOfMemory`; and a copy into a channel with a frame to spare leaves it, where a count one past the source read
  past it.
- **The pass caught 98 of 117, none by a hang, 2 refused by kama** and rewritten to compile. Of the 19 misses, eleven
  showed a case too loose, each now written:
  - a write of nothing into a held buffer with no room is taken, and a write once no source holds the buffer is in
    place;
  - two sources of one buffer, the second outliving the first's freeing, hold it once throughout;
  - a NaN loop point at the make is `Range`;
  - a duration and a start made from frame 51, whose time multiplies back past it at 48 kHz, play 51 frames and start
    at 51;
  - a `loopStart` past the buffer's end loops it whole, and a step of 1.5 over the loop's end wraps by the remainder;
  - a source that fills one quantum ends in that quantum's update;
  - a whole frame beside infinity reads exactly;
  - `detune` automated while playing takes effect.
- **Two were redundant, now gone:** a make resetting its slot's player, which every cue resets, and the loop points'
  order, which the guard after it covers by looping the whole buffer.
- **Four are equivalent:** the let-go at a node's freeing (a source that took a buffer always ends, and is let go, before
  it is freed), the early return before a source's start (cost only: the frames before it are silent either way), and
  the seam's `>` and the loop's end test (the entry check before each read makes both the same).
- **Two waited for stereo buffers:** a channel read as channel 0, and channels read apart by one. Both are caught since
  2026-11-27 by the stereo buffer's case (§ The buffer player, Tested).

**The rerun of the twenty caught all but those six: 111 of 117 caught, the other 6 equivalent or waiting for stereo.**
**With the stereo buffer's case, 113 of 117 are caught, the other 4 equivalent.**

The loop's edges (2026-11-27), each mutation run by hand on the native debug build, the engine restored byte for byte
after each: the backward wrap's three (to `loopStart`, a frame early, none), decision 50's three (one loop taken off
either way, an exact multiple landing on `loopEnd`), and eight of the backward edges' parts: the clamp below
`loopStart`, the end test taking the step's direction, the silent frame past the buffer, its read, its duration, the
reader's splice from inside the loop, and `place`'s clamp, each caught. **The eighth, the end test after a step taking
the step's direction, is equivalent:** `place`'s clamp keeps a backward step from ever ending at or past the buffer's
end, so either test answers the same. **13 of 14 caught, the other equivalent.**

### The goldens and the curve

`.scratch/aud29/mutate_curve.py`, from a quiet worktree, through the whole gate (2026-12-02): 128 mutations of the
golden harness (`tests/src/golden.kama`, `tools/goldens-agree.sh`); the loop's seam and the gain under the first golden
(`src/graph/engine.kama`, `src/graph/automation.kama`), where `loop-exact` must be among what goes red; and the curve:
its timelines, its automation, the audio side's commands and reports, and the call (`src/graph/timelines.kama`,
`automation.kama`, `engine.kama`, `graph.kama`).
- **The pass caught 117 of 128, 9 by a hang** (a hang counts as caught), and kama refused none. Of the 11 misses:
  - **four showed a case too loose,** each now written and its mutation caught:
    - a golden of 65 bytes whose last is not a newline is malformed;
    - a curve of 28 frames at frame 0 ends on frame 28. Its duration multiplied by the rate is past 28, which 51
      frames at frame 51 had rounded away in the addition, so a duration multiplied by the rate, not read as decision
      3's frame, is caught;
    - a curve shorter than a frame holds its last value after its frame, not its first;
    - a curve from now drops the event before it at the call, as every call does (decision 42);
  - **four were redundant, now gone:**
    - the timelines' `endAfter` (two mutations), since a curve's end is always the event after it, which `firstAfter`
      finds;
    - `add`'s test that an event added before a curve at its frame is a curve's end, since the overlap rule leaves no
      other event there;
    - the duration's finiteness test, since an infinite duration's end is past 2^51 frames, refused as `Range` by the
      next test.

    Their mutations were replaced by mutations of what is left: two of `add`'s test and one of a duration below 0, each
    caught;
  - **three are equivalent:**
    - the wrap's `>=` made `>`: the entry check before each read makes both the same, as the buffer player's pass found;
    - `curveAt`'s guard at the last value, which no frame inside a curve reaches;
    - `addCurve`'s guard for a curve with no event after it, since every call sends the end first, in the same flush.

    Both guards stay, since without either the audio side would read outside its arrays.
- **Reading the misses showed the first golden's seams each on a quantum's edge** (2 s is 750 quanta, and the source
  started at frame 0). So its source starts at frame 37, every seam falls inside a quantum, and the golden was made
  again before it was pushed.
- **"The last frame played twice" is caught by the buffer source's seam cases, not by `loop-exact`:** it mutates the
  entry check for a start past `loopEnd`, which a loop played whole from its start never reaches.

**The rerun of the sharpened and replaced: 122 of 125 caught, the other 3 equivalent.** The finiteness test's removal
left an infinite duration to the 2^51 test, whose own mutation now traps the tests program on that duration's cast,
and is caught so.

### Disconnecting

Each of 42 mutations of `disconnect()` and `disconnectFrom(destination:)` runs through the whole gate
(`.scratch/aud1/mutate_disconnect.py`, from a worktree), and each file is restored byte for byte after each: the
program side's two calls, the commands' text and the hold (`src/graph/graph.kama`), the connections' removal
(`src/graph/connections.kama`), the audio side's two cuts (`src/graph/engine.kama`), and each node's forwarding
(`src/gain.kama`, `src/constant.kama`, `src/buffersource.kama`, `src/destination.kama`). **41 turn a case red, none by
a hang, and kama refuses none; the other is equivalent.**
- **Two cases were sharpened before the pass,** for mutations its list named: each of `cycleCut`'s cuts lands in a
  quantum of its own, so neither cut's search hides the other's, and a node's newest connection is cut while its older
  one is kept, the one cut that moves a list's head.
- **The one equivalent is `remove` without its range guard:** every caller names a node it holds, the audio side's
  after checking its generation. The guard stays, as `firstOut`'s does, for a caller that someday does not.
- **The render order's last equivalent is caught:** the muting only ever set, never cleared, run again through the
  whole gate, turns the two cases written for it red, and a destination case.

**42 of 43 caught, the other equivalent.**

### Rate conversion

Each of 47 mutations of the converter (`src/dsp/rate.kama`) runs through the whole gate
(`.scratch/aud29/mutate_rate.py`, from a worktree), and the file is restored byte for byte after each. **45 turn a case
red, none by a hang, and kama refuses none; the other 2 are held by review.**
- **The first pass caught 38 of 49.** Of its 11 misses:
  - **two showed a case too loose,** now sharpened: a refused shape drew the table before a later part refused it, so
    a refusal now must draw nothing; and no push filled the converter, so a push of all its room must leave none, and
    a fresh converter must be ready for no frames;
  - **three were redundant code, now gone:** the rates' reduction by their gcd (positions are exact without it, and
    the numbers stay small at every rate), the taps' clearing (every tap is written before it is read), and a second
    guard entry at the table's end;
  - **three showed the kernel's reach padded by a frame each side,** whose taps always weighed 0: `span` is now the
    whole part of 32 times the stretch, and a reach one short, a tap one short or a frame one short of ready each
    turns the golden or the pieces case red;
  - **two are held by review:** the table's end set to exactly 0, where without the guard it is about 1e-6, below
    every case's resolution; and the table one entry short, whose last entry is read only when a tap lies within a
    512th of the kernel's end, an out-of-bounds read `Slots` does not trap. The table is the largest index read plus
    one, by `u < limit`.
- **The rerun on the code as it now stands: 45 of 47 caught,** the other 2 the two held by review.

### The device

Each of 56 mutations of the device seam and the manual device (`src/device.kama`) runs through the whole gate
(`.scratch/aud29/mutate_device.py`, from a worktree), and the file is restored byte for byte after each. **56 turn a case
red, none by a hang, and kama refuses none.**
- **Before the pass, one guard was found redundant and is gone:** an open's refusal of a negative rate, which the range's
  own refusal already makes.
- **Three are caught only by a trap or a crash on some legs:**
  - a make with no channel traps on the division of the frame guard, on every leg;
  - the frame guard taken away lets 2^62 frames of two channels overflow, which traps in debug; in release the product
    wraps below 0 and the frames' storage refuses it as no room, the answer the guard gives;
  - a render past its most writes past the frames, which crashes wasm, and is refused by its case on every leg.
- **One showed a case too loose, now sharpened:** the frames drawn for one channel, a write past their end, crashed wasm
  and passed natively, so the copies case now asks that a device of two channels and 512 frames draw at least its
  frames' 4,096 bytes, and it is caught on every leg.

### The triple buffer and the real-time context's audio side

Each of 67 mutations of the triple buffer (`src/rt/triple.kama`), the engine's snapshot and output block
(`src/graph/engine.kama`), the audio side and its feed (`src/graph/audioside.kama`), the program side's reads and settle
(`src/graph/graph.kama`) and the real-time context's make, update and drop (`src/realtime.kama`) runs through the native
debug leg, and through the whole gate when that leg stays green (`.scratch/aud29/mutate_realtime.py`, from a worktree);
each file is restored byte for byte after each. **63 turn a case red, and kama refuses none; the other 4 are held by
review.**
- **The first run caught 46 of 68.** Its misses sharpened eight cases and changed two parts:
  - a scripted device in the tests program, over a manual one, catches what a manual device cannot do. It gives other
    channels or another period than asked (64 or 512 frames, so the feed's pieces and the converter's pull are each the
    period, not a quantum). It refuses an open or a start, each `DeviceError` answered by its own name. It runs its
    callback at its open, and calls back for a channel the context lacks;
  - a destination nothing feeds, drawn from memory that hands out NaNs, catches a silent block left uncleared;
  - a callback ending a frame short of a quantum catches a quantum rendered a frame early;
  - a channel refused before the open now asks that the device be left unopened, so the context's own range check is
    seen beside the device's;
  - the triple buffer's no-row refusal now asks that the allocator not be asked, and a copy published with nothing
    staged must read as made, so every copy's start is seen;
  - **the snapshot drew a row for the destination,** which has no parameter, so nothing read it: it is gone;
  - **an offline render took its playhead from the frames its output holds,** which no case could tell from the
    snapshot's, whole quanta, but after a last partial quantum: Web Audio's `currentTime` is the frame after the last
    block processed, so both contexts now settle on the snapshot's, a case seen red first.
- **The rerun of the misses caught 18 of 22.** The four held by review:
  - the triple buffer's publish and its take made relaxed: a memory order no case can force. RESEARCH.md § 6.1 saw the
    M4 tear the command ring's items when its pair was relaxed, so the acq_rel swaps stay;
  - the quantum's reports published before its snapshot: wrong only when the program's thread runs between the two
    stores, which no case can force (§ The snapshot);
  - the feed's guard against a converter with no room for a quantum: the converter's capacity always has room while it
    is not ready, so the guard is never reached; it stays, so a converter's arithmetic gone wrong pulls silence on the
    audio thread rather than spinning there.

### The real-time context's states

Each of 10 mutations of `AudioContext`'s states (`src/realtime.kama`: the device's state read at an update, its mapping,
and `suspend()`, `resume()` and `close()`) runs as the audio side's did (`.scratch/aud29/mutate_realtime.py "states:"`).
**All 10 turn a case red.** The first run caught 9 of 12. Its misses removed two redundant parts and sharpened a case:
- **a suspend and a resume after `close()` checked by the context:** the device's contract answers `InvalidState` to
  every call after its close, so the context's own check changed nothing, and both are gone. `close()` keeps its flag,
  since a device's second close changes nothing;
- **a stop the device refuses** had no case: the scripted device now refuses its stop, and a suspend it refuses answers
  the refusal, the context still running.

### Output timestamps and the underrun count

Each of 70 mutations of step 1.4 runs as the audio side's did (`.scratch/aud29/mutate_timestamps.py`): native debug
first, then the whole gate. They cover:
- the manual device's `hears`, `misses`, `timestamp()`, `underruns()` and frame count (`src/device.kama`);
- the feed's frames before its placement (`src/graph/audioside.kama`);
- the converter's reach (`src/dsp/rate.kama`);
- the context's reads, `baseLatency()` and playback statistics (`src/realtime.kama`).

**68 of the 70 turn a case red,** all on the native debug leg:
- one kama refused as written (the context's underruns left unset in its ctor) was rewritten to set them unknown, and
  is caught;
- the cases were sharpened from the list before the run: statistics on a 44.1 kHz device under a 48 kHz context and
  known from the make, latencies told 9, 8 and 10 ms, a device giving no period, and a stale timestamp the device does
  not know;
- two parts went as redundant while writing it: the timestamp read at the make, since nothing is heard before the
  device starts, and `resetLatency()`'s reset of the least and the most, which the first update after it takes afresh.

**The other 2 are held by review:** the manual device's frame count added with a release store and read with an acquire
load. Relaxed, either still reads a whole count on one machine, so no case can see it. This is the same as the triple
buffer's two orders (§ The triple buffer and the real-time context's audio side).

### `MiniaudioDevice`

Each of 100 mutations of step 1.5 runs native debug with its real-output leg first, then the whole gate
(`.scratch/aud29/mutate_miniaudio.py`). They cover:
- the clock (`src/rt/clock.kama`);
- the device (`src/miniaudio.kama`);
- the C seam (`csrc/kama_audio_miniaudio.c`).

**88 of the 100 turn a case red,** 86 on the native debug leg and its real-output leg, and 2 by the gate's guard alone (a
listing that answers no output, in kama and in the seam). The first run, of 108, caught 89, and changed the code and the
cases:
- the clock's restart at a start went, with the seam's mark and the note's flag. CoreAudio's count does not move on
  while the device is stopped, so no case could tell a restart from none;
- the seam's own state checks on a start and a stop went, since miniaudio refuses a device it has not initialized, or
  has let go of;
- two cases were sharpened. The make draws exactly four blocks, since the clock's crossing alone draws two. The
  real-output leg runs 50 ms before its stop, so an `underruns()` that takes no newer clock is seen.

**The other 12 are equivalent on this machine, or held by review:**
- **Equivalent on CoreAudio, here:**
  - a render notify after the render as well as before: the next render's PreRender overwrites it before the data
    callback reads it;
  - the sample time's validity alone checked: CoreAudio marks both valid;
  - counting with the render notify alone: here both it and the overload listener install;
  - a stamp kept past its callback: CoreAudio's interleaved output is one callback a render.
- **Equivalent on this machine:**
  - the null device among the platform's: it comes last, after an output this machine has;
  - fixed-size callbacks: the period miniaudio gives is the 128 the context asks;
  - denormals flushed: miniaudio's switch does nothing on ARM64. The `miniaudio` callback case catches it on x64.
- **Held by review:**
  - the seam's refusal of an open, the device's rate checked after it, and a make with no backend: no machine with an
    output, and no null device, reaches them;
  - the stopgap's latency, one period rather than the period times the periods: the null device's figure is
    unobservable, and it is unmeasured off CoreAudio until AUD-40;
  - the state's own close before its fields drop: the seam's block closes the device too. Fields drop in reverse
    declaration order, and the seam's block was declared first, so the first runs had the clock's crossing go before the
    device closed, with only the state's close in front of it. No case could see that use after free without a
    sanitizer, since none dropped a running device. So the seam's block moved last, to go first and close the device by
    the order alone, and a case drops a running device. Removing both closes hangs the run, in the cases that drop an
    opened device.

### An unstamped callback placed by its frames (decision 65)

**15 of 16 caught** (`.scratch/aud65/mutate.py` over `mutations.txt`, each through the whole gate from a worktree,
about 90 s each, on 0.9.1068), and the other one equivalent:
- **Caught:**
  - a stamped callback no longer ending the run; `restart()` doing nothing;
  - a new run never begun (a crash, the run's first index out of range);
  - blocks ten times as long; the oldest block never shifted out; a new block starting from the last one's phase;
  - a block keeping its latest phase, or the window its latest block's;
  - only the oldest block read;
  - each callback placed by its own phase;
  - the latency taken from the entry;
  - the grid's whole seconds dropped;
  - the start not restarting the clock, or restarting it only while running: the null device's rate across a stop was
    200 ms off; since decision 82, its frame is placed before its run's start.
- **Caught once the cases were sharpened:** the grid truncated, not rounded to the nearest. Every grid place the cases
  used was a whole nanosecond, so a `clock` case now places frame 1 at 44.1 kHz at 22,676 ns (22,675.7), red against the
  truncation.
- **Equivalent:** a block beginning only past 62.5 ms, not at it. No entry falls on the boundary to the nanosecond, and a
  window a callback longer changes nothing the clock promises.

### `WebAudioDevice`, and the session's other changes (2026-12-06)

**37 of 49 caught** for the web device (`.scratch/aud29/mutate_web.py`, from a worktree, each mutation's web device
cases run in the pinned Chrome for Testing, then in the pinned Firefox when every case passed there, debug builds,
about a minute each, on 0.9.1073), and the other 12 shown equivalent, out of the cases' reach, or held by review:
- **Caught:** the guard's flag, its check in the callback, and its wait; a state read `Closed` with the start pending,
  stopped read as running, suspended as running, and a device closed before its open read `Unopened`; the block with no
  reserve, no frames, the reserve ignored, and given back unsettled or never; the strides swapped and the first frame
  never noted; the timestamp known before any callback or never, and its latency in microseconds; the underruns always
  known, never, or their total in seconds; the context not suspended at the open, any channels taken, a hint's seconds
  dropped, a resume that suspends and a suspend that resumes; a negative reserve, a period of 0, a second open, a start
  after the close and a stop before the open taken; no room answered `NotSupported`; the destination's channels not
  read; the program's close not marked; and a hint in seconds made `Playback`.
- **Caught once the cases were sharpened** (the first run, 33 of 48, before them): a closing device read as the page's
  (now held `Stopped` once `close()` returns); no control block in the block's size (the stack after it now holds the
  frames and their struct); the timestamp's age added, not taken (its moment is now no later than now). The first run of
  all, on the cases before the guard's, had missed the guard's check and its wait, which the guard's own case now holds,
  and a start not ended by the worklet's answer, for which the stack's case now draws from a memory that never reuses a
  block. One mutation kama refused, unreachable code, was rewritten as a changed value and is caught.
- **Equivalent with what the cases do:** a second close closing again (the page's close rejects, and the release runs
  twice, harmlessly); a node made after a close (it never renders, and goes with the context); no `renderSizeHint` (the
  128 asked is the default); the destination's channels not set (the 2 asked is the default); and the timestamp's moment
  taken as the page's own, which with `main` on the page is kama's clock (RESEARCH.md § 18): step 2.2's worker build will
  tell them apart.
- **Unreachable here:** a failed processor not marked failed (no browser fails one), and the page's own closed state
  taken as closed (no browser closes a context on its own here).
- **Out of the cases' reach, held by review:**
  - no processor asked for after a close, which lets Firefox's late boot write into a stack given back: the boot runs
    within a few milliseconds of `started` (RESEARCH.md § 18.2), before the case's next tick can drop the device, so the
    window the mutation opens is shorter than a tick;
  - `settled` not waiting for the start's end: `state()` already waits for it, so no drop that follows `Closed` differs;
  - the context and the node never released from emscripten's table, and a refused open's context never forgotten:
    neither is visible to a case;
  - the first frame not subtracted: the node is up before the context resumes, so the first callback's `currentFrame`
    is a few quanta at most here, inside the timestamp's bounds.

**The other changes:**
- `AudioContext.update()` reading the device before the snapshot: its `realtime` case is red on the order before it.
- `latencyHint`'s two `realtime` cases were each seen red against a stub; every hint but seconds refused turns red it and
  35 others.
- `boxDevice` boxed from the global heap, or answering none with room, and the converter boxed from the global heap, or
  the feed handed none: each red (the `device` case for `boxDevice`, the make's allocation count, four converter cases).

### `WebAudioDevice` with `main` in a worker (2026-12-06)

**43 of 54 caught** for step 2.2 (`.scratch/aud29/mutate_worker.py`, from a worktree, each mutation's web device
cases run in the worker build first, in the pinned Chrome for Testing and then Firefox, then in the page build in each,
debug builds, on 0.9.1073), and the other 11 shown equivalent, out of a headless page's reach, or held by review:
- **Caught:** a device never treated as opened from a worker, no watch, the published state never read, never stored,
  a watch that ends at once, the underruns published unknown, no unwatch in the seam or the device, the stack's room
  never noted; the block without the thread record, the callback's frame, the TLS or any of them; the block given back
  with pthreads, or kept without; a worker taken for the page; the timestamp's moment taken as the page's own, step
  2.1's survivor, which a worker's clock tells apart; the make, the hint, the forget, the worklet's start, the resume,
  the suspend, the close, the watch and the unwatch not proxied; a published copy drawn on the page, or none in a
  worker, or a refused copy taken, or keeping the block; a reading not taken, or the page read from a worker, for the
  timestamp and for the underruns; nothing published, or the frame, the moment, the latency, the total or the
  underruns' knowledge dropped; a drop that ignores the build's keep; and the published bytes not counted.
- **Caught once the cases were sharpened** (the first run, 35 of 55, before them; the second, 43 of 54): the forget not
  proxied, which left the page's context running (a seam counts emscripten's table); the close not proxied, which the
  table did not show, since its release runs once the device's close settles on the worker at once (a second seam
  counts the page's contexts the package made that no close reached); the TLS left out of the
  block (the tests program now carries 4 KiB of thread-locals of its own); a copy drawn on the page, a refused copy
  taken or keeping the block; the page JS's unwatch doing nothing (a hasty drop now draws from the poisoning memory);
  and the underruns read with no take of their own (a running device's are now read alone).
- **Equivalent with what the cases do:** a watch that never ends, or ignores a tick's end (it publishes the readings,
  unknown, until the drop ends it); the first tick a frame later; a frame not cancelled at a stop (the `on` flag already
  refuses it); `processor`, `node` and `release` not proxied (each is called only on the page's thread, from the
  start's and the close's callbacks); and the settled state read after the unwatch (in a build with pthreads the block
  is kept anyway, decision 69, and on the page the unwatch waits on nothing). The store of a closed page's state as 2
  was found never read, and taken out.
- **Out of a headless page's reach, held by review:** the page hidden (no listener, or ticking only by animation frame):
  a headless page is never hidden. The second run counted the listener's removal as caught, by one Firefox worker run
  that failed several cases at once, its reasons cut off by the script; it did not recur in 2 runs of the mutation and
  15 of the unmutated worker build, debug and release, and the script now prints a run's reasons whole.
- **Step 2.1's review items, run again on the seams** (`.scratch/aud29/mutate_web.py`): a refused open's context never
  forgotten is now caught; the context and node never released at the start's end is still out of reach, since in both
  pinned browsers the start now ends before the close resolves, so the close's settling releases them (the sizing case
  now holds that release).
- **Held by review, as at step 2.1:** the first frame not subtracted. The worker leg does not tell it apart either: the
  node is up within a few quanta of the context's start, so the first callback's `currentFrame` stays inside the
  timestamp's bounds, and no case can delay the worklet's start.

### A browser leg's evidence (2026-12-07)

`tools/stall-watch.sh`'s 3 crafted runs in `tools/test.sh` (a process group of two `sleep`s standing for a browser)
were seen red first with no watcher, each ending 2. Then 9 mutations of the watcher, one at a time
(`.scratch/aud29/mutate_watch.py`, the crafted step alone in `.scratch/aud29/watch_step.sh`), each restored byte for byte.
**9 of 9 caught, after two sharpenings.** The mutations:
- no samples;
- no thread listings;
- no process listing;
- the gate's end mark ignored, caught by a hang;
- a capture at the end mark too;
- the last failed line kept rather than the first;
- silence where the group has gone;
- the group's children listed rather than the group;
- the samples not waited for.

**The sharpenings:**
- **The samples not waited for was missed at first.** The case looked 4 s after the failure, by which time the samples
  had finished. A failing case now lists what the watcher left the moment it ends.
- **The leg's log was not live.** The leg's first end-to-end run, in Firefox, with the seam's callback made to report
  nothing (the stall's stand-in), kept the run's first failure and Firefox's graph log, but found the run's group gone.
  The leg's `tr -d '\r'` held the run's lines until the run ended, as a filter writing to a pipe fills a block first.
  - The leg now passes them through `live`, a line at a time.
  - The crafted runs now write their lines the same way, from a writer that holds the pipe for 4 s and ends the group as
    it ends.
  - With `tr` in `live`'s place, the first case fails.

**Run again with `live`, the leg's evidence was taken in time.** At the first failed case, the watcher took the run's 12
Firefox processes, their threads and a sample of each while the later cases waited. The samples name Firefox's
`GraphRunner`, `AudioIPC` and `CubebOperation` threads. The graph's log was kept beside them.

**`tools/firefox-stall.sh`'s 6 crafted logs** (lines as Firefox writes them, from the stall of 2026-12-07) were seen red
first with no script. Then 7 mutations (`.scratch/aud29/mutate_stall.py`, the crafted step alone in
`.scratch/aud29/stall_step.sh`), each restored byte for byte. **7 of 7 caught.** The mutations:
- any log read, not only the page's;
- a driver that never started counted;
- a fallback that stopped counted;
- always naming it;
- giving up at the first log that is not the page's;
- reading the main process's log alone;
- naming nothing.

On the real logs it named the stall and passed a healthy run.

### The first gesture's unlock (2026-12-07)

`.scratch/aud29/mutate_gesture.py`: 11 mutations of the seam and the page JS, one at a time, each run through the gesture
run alone (`-- web-gesture <kind>`, debug, `main` on the page), in Firefox then Chrome for Testing, every file restored
byte for byte. **8 of 10 caught, the other 2 shown equivalent, after one case was sharpened and one check removed.**
- **Caught:**
  - the listener resumes every device;
  - it reads the wrong word;
  - no listener added;
  - a start records no wish;
  - a stop leaves the wish;
  - the wish starts set;
  - keys only, no pointer;
  - the bubbling phase. This one was missed at first, the test page stopping nothing; the page now stops `pointerdown`'s
    propagation at the body, as a game's input may, so only a capturing listener hears it.
- **Removed:** the handler's check that the context is not closed. Its mutation was missed because a close marks the
  context closed and removes the listener in one synchronous call, so the listener never runs for a closed context. The
  check is gone.
- **Equivalent:**
  - **a close that leaves the listener:** the listener then reads a cleared wish, or resumes a closed context, which
    rejects; it only keeps the context reachable;
  - **a listener kept after the first gesture:** a later gesture resumes only a started device, which the page's
    activation has already let run.

### The page route by message (2026-12-08)

Each mutation runs through the native debug leg, build and run, about 30 s (`.scratch/aud-page/mutate_bymessage.py`, from
a worktree): the page route's cases are logic, and the gate's other legs run the same cases. Each file is restored byte
for byte after each. 46 mutations, of the by-message end, the far side, the ring's staged read, the state's route, the
engine's empty row, the context's make, the link and the manual device's fake port:
- **the first pass caught 42.** Two of the misses sharpened two cases: a post read just after a flush sent more must pop
  only what it says was drained (the room case's second phase, a ring of 3, six makes, none refused), and a node's
  second parameter's change must be posted (a buffer source's `detune`, set at a quantum of its own). Both were caught
  on the rerun.
- **two are unreachable,** so equivalent: `ContextState`'s by-message reads of the nodes held and the commands refused,
  there for the match. Only the offline context calls those reads, and it is always in place; the real-time context
  reads the snapshot's header itself.

So 44 of the 44 that can be reached are caught. Before the pass, a redundant guard in the far side's copy loop went, an
install's address was made to cross as null, so a far side that failed to point it at its block faults rather than
read the page's memory in one process, and the refused copy's case moved to a ring of 3 with an exact count.

### The far side's host (2026-12-09)

`FarHost` and `ManualDevice`'s delivery through it, run as the by-message pass was, through the native debug leg
(`.scratch/aud-page/mutate_farhost.py`, from a worktree):
- **the first pass caught 10 of 18.** Of its 8 misses, two were the host's guards for an open too short for its options
  and for a message before the open, which no context sends, so `ManualDevice.postRaw` and a case for them came, and
  both are caught on the rerun; three were code that went: a guard for a message under 8 bytes, redundant beside those
  two and `Far.arrive`'s own checks, and two of the host's silence before the far side is made, which the worklet's
  zeroed outputs and the fake's own silence make redundant; the other three are the rerun's equivalents below.
- **the rerun caught 12 of 15.** Three are equivalent here: a flush the far side refused read as taken, which only full
  queues can make, and the page's room never lets them fill; the fake's copy of the inbox's bytes rather than the
  message's, past its own copy of the head, which nothing reads; and the host answering it rendered before the far side
  is made, which the fake never asks, its delivery coming first in the same callback. It is equivalent on the web too:
  the processor delivers everything that arrived before its first fill, the open first (§ The page route on the web,
  below).

### The page route on the web (2026-12-09)

The page's JS, the processor, the seam's page route, the device's route and the instance's entry points, run in Chrome
for Testing 157, debug, each mutation building the worklet's instance and running the page route's cases under
`kama run` (`.scratch/aud-page/mutate_page.py` and `mutate_flag.py`, from a worktree):
- **the first pass, on the first build (`1c9e6ee`), caught 32 of 38.** Of its 6 misses, two were checks that went as
  redundant: an answer's status, since a module that is not JS fails at `addModule` without it, and a context closed
  meanwhile given no node, since the seam lets the node go with the context either way. One, each segment read from the
  first's samples, a case now holds (two buffers in one flush). The node's connection, a landed message kept, and the
  host answering it rendered before the far side is made are the second pass's, or above.
- **the second, on the package's own target (`72c7214`), caught 25 of 34,** and 26 once the two-buffer case was made
  stereo, which caught a channel read from the first's frames. Of the 8 left:
  - five are guards the package's own calls never reach: the inbox's room on a head, which is never longer than the
    inbox it is copied to; a fill, and a make, of no channels or frames; a quantum past the block, which the make sizes
    for every quantum; and the context's quantum passed to the processor, 128 in both browsers, which give no other;
  - two keep a message the processor is done with, a dropped one or a landed one, which costs memory and changes
    nothing a case can read;
  - one is held by review: the node connected to the destination, whose output no API reads, so the cases hear the
    node itself.


### `examples/loop`, its WAV, its offline run and its live run natively (2026-12-13)

Each mutation runs on a copy of the example (`.scratch/loop-mut/mutate.py`), or for the script on the gate's own step,
and the file is restored byte for byte after each. **31 of 31 are caught, none by a hang.**
- **The script, 7, each by its gate step:**
  - the wrap from the last frame to the first left unchecked;
  - the header, the length or the bytes left unchecked;
  - the generator's shift or its offset changed, which the committed file then differs from;
  - the channel count written as 1.

  The 5 crafted cases were each red first, against a script that refused nothing.
- **`loop offline`, 15:**
  - in the graph: the loop's end a frame short, the gain never set or another, the start a frame late or a frame into
    the file, and the loop not looping;
  - in the decode: a poll short of the whole file, and another asset's name;
  - in the reference: its channels swapped, its frame due a frame later, and its silence before the start taken as the
    file's first frame;
  - in the render: shorter than asked, or of one channel;
  - in the golden: the hash without the rate, and its comparison inverted.

  Another gain is caught by the golden alone, since the reference takes the same constant. Its four legs were red first,
  with no golden, each printing the same hash.
- **`loop live`, 9:**
  - in the recorder: a callback late, the right channel recorded as the left, the context's callback run twice a device
    callback, a frame recorded twice, and the count never published;
  - in the run: the context closed before its frames were in, the reference's frame due a frame later, the check reading
    only the left channel, and the context at another rate than the file's.

  It was green on its first run, so these are its proof.

### The stalls' ceiling left out on a virtual output (decision 93, 2026-12-13)

Each mutation of the rule and its call is built and run on the native debug leg, then, if green, the real-output leg
with `KAMA_AUDIO_OUTPUT_VIRTUAL=1` and the gate's `virtualSays` over its log (`.scratch/stalls/mutate_case.py`); each
of the gate's guard runs its crafted logs (`.scratch/stalls/mutate_gate.py`). Each file is restored byte for byte after
each. **17 of 18 are caught, none by a hang.**
- **The rule, 8, each by the crafted case:** the ceiling held on a virtual output too, which is today's rule and was
  the case's red; the ceiling itself refused, or set a frame higher; no underrun or no frame passing; a virtual output
  passing anything; the refusal leaving out the period, or swapping the stop's counts.
- **The call, 1 of 2:** the line saying the ceiling was left out never printed, caught by the gate's guard under the
  switch. **The one missed is the call handing `false` for the switch:** this Mac counts 876 frames, under the
  ceiling, so the leg is green either way, and only a virtual output whose count passes 3,000 shows it, as CI's macOS
  runner's did on `45b2b9b`. It is held there and by review.
- **The gate's guard, 8, each by its crafted logs:** the stall guard run on every OS, or on a case that failed first;
  either unsaid line not a FAIL; the switch or a run that never ran ignored; either line not looked for.

  The crafted case was red first against the rule as it was. The guard's crafted logs were green on their first run,
  so these are their proof.

### Each browser's fake output (decision 91, 2026-12-13)

Each mutation is restored byte for byte after it. `tools/browsers.mjs`' `fake` and the gate's `fakeSays` run on the
gate's own crafted cases (`.scratch/fake/mutate_gate.py`); the program's each run one browser run as the leg runs it,
its log then read by `fakeSays` (`.scratch/fake/mutate_prog.py`, `.scratch/fake/run1.sh`); the leg's wiring each runs
the whole gate in Firefox under the switch (`.scratch/fake/mutate_wiring.py`). **27 of 29 are caught, none by a hang.**
- **`fake`, 6, each by a crafted case:** Firefox's null context for its mock; a Chromium's output not disabled;
  another value taken as 1; 0 taken as 1; Firefox handed Chromium's option; a refusal exiting 0.

  The 6 cases were red first, against a script with no `fake`.
- **`fakeSays`, 10, each by a crafted log:** an unheard run not a FAIL, or the heard line never looked for; the latency
  bound asked in every browser, or of a case that failed first; the bound unsaid not a FAIL, or its line never looked
  for; real output's claim of a fake one not asked, or nothing asked of real output; the bound left out wrongly not
  asked, on real output or in Chrome.

  Its first 7 cases were red first, 3 of them against a stub that said nothing; the last 3 were written for the
  program's mutations below, and are proved by these.
- **The program, 9 of 10, each by a run:** the latency bound held on Firefox's mock, which is the red RESEARCH.md § 20.3
  measured ("a latency of 0 ns"); the mock read in every browser (Chrome reads 16 ms); the mock read on real output
  (Firefox reads 11.4 ms); `fake-output` read where the kind is; the device's run told real output; the bound's skip
  unsaid; the gesture's or the page route's run never asking; heard and unsaid.
  - **The one missed alone is the mock's 0 no longer held.** It is the check that the browser's fake output is in
    place, so it shows only when the leg stops handing it, and the wiring's first mutation below is caught by it.
- **The leg's wiring, 2 of 3, each by the whole gate in Firefox:** the fake options never handed to `kama run`, caught
  by the mock's 0 ("a latency of 11395833 ns on Firefox's mock output"); the program never told, caught by the latency
  bound ("a latency of 0 ns").
  - **The one missed is `fakeSays` never called.** It shows only when a run says the wrong thing, which a right
    program never does, so it is held by review.

Firefox's mock reads a latency of exactly 0 and its real output 11.4 ms, but Chrome for Testing reads 16 ms on either,
so its fake output cannot be told from the page. The one line that hands every browser its options is held through
Firefox's.

### The page route's two checks on Firefox's mock (decision 94, 2026-12-13)

Each mutation is restored byte for byte after it. The gate's `mockSkip` and `fakeSays` run on the gate's own crafted
cases, each mutation on a copy of `tools/test.sh` (`.scratch/fake94/mutate_gate.py`, `.scratch/fake94/harness.sh`); the
program's each run one browser run of the page route as the leg runs it, its log then read by them
(`.scratch/fake94/mutate_prog.py`, `.scratch/fake/run1.sh`). A mutation that needs the mock's clock slower than the
runner's runs at background priority (`taskpolicy -b`), where every check it disables failed before decision 94.
**22 of 23 are caught, none by a hang.**
- **The gate, 10, each by a crafted log:** the skips never asked; a skip asked of a case that failed first; the skips
  asked in every browser; a check left out anywhere passing, or on real output; either check's unsaid answering 0; any
  mock line taken as each skip; the two cases' `ok` lines swapped; a skip answering 1.

  Of the 8 crafted logs, 5 were red first against a gate with no `mockSkip`. The other 3 are what a right gate already
  answered, and are proved by these: a case that failed first, Chrome asked nothing, and one case failed while the
  other passed, which the swap needs.
- **The program, 12 of 13, each by a run:**
  - the mock read in every browser, or on real output, each caught by the gate as a check left out where the output is
    not Firefox's mock;
  - the mock never read, the page route's run told real output, and each skip unsaid, each caught by the gate as unsaid;
  - the count or the catch-up held on the mock, each caught at background priority by its own case's words ("the page
    had 4 posts in a second of the far side", "a second after it read again, its currentTime was …");
  - on real output the count and the catch-up each asked beyond reach, and the page reading nothing once the second is
    over, each caught by its case, which says both still run there;
  - on the mock, the page never reading again after the second unread, caught by the check the mock keeps ("its
    currentTime was 0.1103 s, not past the 0.1103 s before the second unread").
  - **The one missed is the page reading nothing in the stage after the second.** The read that ends the second
    unread is the page's read again, and it alone moves the page's `currentTime` past the one before, which is all the
    mock's check holds. So it is not a fault that check claims; the mutation above that removes both reads is.

### `examples/loop`'s `loop live` on the web (2026-12-13)

Each mutation is one run in Firefox, debug, on its fake output (`.scratch/fake/mutate_loop.py`, `.scratch/fake/loop1.sh`),
and the file is restored byte for byte after each. **12 of 13 are caught, none by a hang.**
- **The graph, 4:** another gain; the loop's end a frame short, caught at its seam; the loop not looping; the source
  started a frame into the file, caught at its start.
- **The context, 1:** at 44.1 kHz, the buffer resampled.
- **The reference, 2:** without the gain; of the left channel alone.
- **The reads, 5:** a second apart, caught as frames never read; the start never kept, caught as the loop starting
  again; a phase found by one frame, caught as two places; the walk back stopping at the newest frame, caught as the
  loop heard before its start; the render's end never reached, caught by the run's patience.
- **The one missed is a window of silence after the start no longer refused.** A loop that stops is seen first in a
  window holding its last frames and silence, nowhere in the loop, as the loop not looping was. A window of silence
  alone after the start is reached only when the page stalls for a whole window as the loop stops, and is held by
  review.

The run was green on its first runs, in both browsers, debug and release, so these are its proof. Its red was the
refusal it replaces ("'live' runs natively alone until the web's live legs are built").

### The close case's count, its own (2026-12-13)

CI's macOS job on decision 94's commit failed the close case in Firefox on its mock, debug and release: "the page kept
-2000 more of its audio objects once the context went: 2000 when the case began, 0 after". The count is the page's
objects × 1000 plus its contexts, so 2000 is a context and its node, the case before's, which the page let go when
that case's close resolved, after this case had begun. Red first, here, with a probe holding the release of a context
whose far side was lost 150 ms (`.scratch/close95/`): "-4000 … 4000 when the case began, 0 after". Green with the
wait, in Chrome for Testing on real output and in Firefox on its mock, debug and release, and the package's JS restored
byte for byte. **2 of 2 caught, none by a hang:** the wait removed, red under the 150 ms probe; and the fault for
objects still held at the deadline removed, which under a probe holding them 10 s let the case pass, where the case
fails naming the 4000 held.

### The page route's loop, and a worklet's instance with no files (decision 95, 2026-12-13)

Red first, each: the gate's `packsNone` on the loop's instance as the manifest stood, debug and release ("packs files a
worklet cannot fetch"); the waiting instance's case before the processor's guard ("after 8000 ms it read Running"); and
the loop's release run on the page route, silent for its 20 s. Green: the page cases, 16, in Chrome for Testing and
Firefox, debug and release; the loop on the page route in both browsers, release, 19 and 23 windows; and the loop's run
on an instance packed with its files, which now fails in 6 s, its context closed, where it was silent for 20 s.
**8 of 8 caught, none by a hang,** each file restored byte for byte after it (`.scratch/loop5/mutate95.py`,
`.scratch/loop5/packs.sh`):
- **The processor, 3, each by the waiting instance's case:** a wait of one not counted, lost as 4 rather than 6, and
  the factory never handed `monitorRunDependencies`.
- **The gate and the manifests, 5, each by `packsNone` on the gate's own build:** the check never failing, on an
  instance packing files; the loop's instance built without `FILES=LOOP_NO_FILES`, and without `PART=LOOP_PLAYER`; the
  loop's WAV back at its manifest's root; the tests' goldens at theirs. Since kama packs no file into a worklet build,
  the last four change nothing (2026-12-28), and `packsNone` is held to two crafted instances instead.
- **Not held by a case:** the processor's console line, and its making no far side when the factory settles after a
  wait, which no instance that waits on a file reaches. The loop's failing at once when its context closes is its
  words, measured once: 6 s and "its device lost", against 20 s and "the context closed".

### The loop's start within a window's newest 64 frames, and the crossing case's words (2026-12-13)

CI's run on the close case's commit (`513ff44`) was red twice more, each a first:
- **macOS, the loop on the isolated route in Firefox, debug, on its mock:** "the window's newest 64 frames are nowhere
  in the loop". A read whose newest frame is the start's quantum's last, frame 24,063, holds 37 frames of silence, then
  the loop's first 27, which no phase of the loop is. On the runner's mock a read advances about ten quanta, so a run
  lands on it about once in ten. Red first: the run's self-check on crafted windows, before the fix, in CI's words.
  Green: the loop on both routes in Chrome for Testing and Firefox, debug and release. **5 of 5 caught, none by a
  hang:** the start searched only to 31 frames, placed a frame late, and gone, each by the self-check; the self-check's
  line and the run's own `ok` line each missing, by the gate's `loopHeld` on a log without it. The search's silence
  check is shown equivalent: a window whose earlier frames sound is refused by the walk back without it.
- **Windows, the ring's million commands:** "stopped at seq 256 of 1000000: nothing more arrived in 5 s". The seq is
  the consumer's count at the join, one ring's 256, so it drained nothing until the producer had given up. A probe
  starting the consumer 6 s late (`.scratch/flake95/`, `THR_PROBE_LATE` in `tests/csrc/thr.c`, restored byte for byte)
  says CI's words exactly. The words now add what the consumer had reported, 0 in the probe, and the producer's longest
  gap between checks, 1 ms in the probe: a late consumer, where a paused machine would show 5 s or more. No bound
  changed.

### The loop's player plays, and its volume (decisions 96 and 97, 2026-12-13)

The player's build refused every run, so it carried none of the package's code. It now plays: `loop play`, natively on
the default output and on the web on either route, at `--volume`. Red first: the gate's 7 refusals and its native runs,
debug and release, on the committed program, which named no run `play`; its web runs on both routes in both browsers,
release; and the native live runs' gain line, with the line taken out. Green: the refusals, the native player at volume
0 on this Mac's real output, debug and release, and the web player on both routes in Chrome for Testing and Firefox, on
their fake outputs, besides the loop's 8 web live runs. **16 of 16 caught, none by a hang** (`.scratch/play97/mutate.py`,
each file restored byte for byte). A native run that a mutation could make sound was stopped at its gain line, before the
loop's source starts at 0.5 s, so none was heard:
- the volume ignored, in `gainAt` (natively and on the web) and in each player's wiring: each by the gain line, read
  back from the node;
- the node's gain read as a constant: by the native live runs' gain line, at 0.5;
- the gain never set on the node: by the offline render's frames and its golden;
- each bound of the volume one wider, its shape unchecked, and a volume that does not parse taken as 0: each by a
  refusal case;
- the native player not waiting: by its own clock's verdict;
- the web player ending at once: by the gate's own reading of the clock it reached (`playedThrough`), which the run's
  `ok` line alone would have let through;
- the gate's skip whatever the run's status or whichever mode the real-output leg skipped, a player held as carrying the
  harness, and a clock short of the end passing: each by the gate's crafted cases or the native runs.

### The loop's web code held to its record (decision 96, 2026-12-13)

The player's web code as a player gets it is measured on both routes, each held to its own record in
`examples/loop/web-size.json`. Red first: the gate's 21 crafted cases and both routes' measurements, with
`tools/web-size.mjs` not yet written; then both routes failed for want of a record until each was written by
`tools/update-web-size.sh`. Green: the 21 crafted cases, the 2 crafted Closure files, and both routes "as its record
says". **21 of 21 caught, none by a hang** (`.scratch/play97/mutate2.py`, each file restored byte for byte):
- the tool's verdict: a build a byte over its record passing; one under it not told to lower it; the record read from
  its first entry, or from every emcc's entries; the parts not held to the record's; an entry whose code is not its
  parts' sum, or that gives no reason, taken; any build name taken; a part of nothing, a part named twice, and a part
  without its bytes taken: each by a crafted case;
- the tool's writing: a record with no reason, or one that changes nothing, written; every record written to the page
  build: each by a crafted case;
- the Closure check never failing: by its crafted file;
- the measurement itself: brotli at quality 9 (133,952 B on the page route); the page route measured without its
  worklet's instance; the instance built with the loop's files, which a worklet cannot fetch (decision 95); the
  harness's build measured in the player's place (135,369 B); another emcc's entry asked for; and the instance carrying
  the program's `main`, which pulls the play's parsing into it (34,815 B, 1,686 B over its stub's): each by the
  measurement against its record.

### The loop's costs: memory held, times compared (decision 98, 2026-12-14, amended the same day)

`loop cost` measures the loop's render, its decode and its memory; the gate holds the memory to `examples/loop/cost.json`
and compares the times with it. Red first: the tool's crafted cases with `tools/loop-cost.mjs` set aside; the cost step
on the committed program, which named no run `cost`, on both legs; then both legs for want of a record. The amendment's
own: 11 of the 40 crafted cases red on the tool as it was when it held the times, each one whose words or status the
amendment changes. Green: the 42 crafted cases, and both legs' memory "as its record says" and times compared with this
Mac's record.
**37 of 38 mutations caught, and a 39th shown equivalent and dropped** (`.scratch/play97/mutate3.py`, each file restored
byte for byte):
- the tool's memory: a byte over passing; one under not told to lower it; the record read from its first entry, or
  every leg from the native one's; a part given twice, not given, or of no bytes taken; an entry with no reason taken; a
  record with no reason, or one that changes nothing, written: each by a crafted case;
- the tool's times: an unnamed machine compared, and a named one the record lacks failing; a record of no times read as
  one; the band twice the spread, or without the printed thousandth; the runs' mean for their median; a time over its
  record failing, or said as ok; the decode never compared; the size build's times compared; an entry of fewer than 3
  runs taken; the machine's first entry compared; a time under its record not told to lower it; a time of nothing
  taken; a time record of 4 runs, or without every leg, written: each by a crafted case;
- the gate's comparison: the load never named, or named on every line; the machine never named to the tool; a failed
  check passing; a run that never said its times passing: each by `costTimesSaid`'s crafted runs;
- the run and its reading: the render or the decode untimed, each by its time of nothing; the context drawn from the
  global heap, by the run that never said its memory; the player's build running `cost`, by its refusal's case; the
  memory's parts, or the times', read crossed, each by the parsers' case on a run's own lines. On the built runs a
  crossed memory passed, reading smaller than its record, so the parsers' case was added;
- not caught: no warm-up, which changes the times alone, and a time never fails. The run said so: wasm's decode warned
  at 0.083 ms, over its record's 0.052, and its first render took 2.716 ms;
- shown equivalent and dropped: the render's length halved, since a second is the frames the render made. The run said
  480000 frames and 1.310 ms a second, within its record. Before the run counted its second that way, the same mutation
  printed 0.668 ms for 20 s.

### The loop's instructions: the render counted, a toolchain's count held (AUD-45, 2026-12-16)

`loop count` renders the loop once; the gate counts its instructions under Valgrind's cachegrind and holds the count to
`examples/loop/cost.json` on its toolchain. Red first: the tool's 30 crafted cases with no `instructions` command, each
answered by its usage; the leg's on its fake `valgrind` with no counter in `tools/legs.sh`; `loop count`'s two cases of
shape, against a run that refused every shape alike (`count 2 3` said "not '2'"); and CI's annotations' case, where a
warn line was no warning but was carried into the FAIL before it, so CI's first count, a warning, could not be read
without signing in. Green: the 45 crafted cases and `loop count`'s 7, and in the container the leg's warning, then its
"as its record says" once a scratch record held the count. **61 of 64 mutations caught, and the other 3 shown
equivalent and dropped** (`.scratch/aud45/`, its
runners, and its `linux/` in the container, each file restored byte for byte):
- the tool: a count one over its record passing, or one under not told to lower it; the band twice the spread, at
  either end; a toolchain matched without its architecture, compiler, C library or Valgrind, each its own mutation; the
  first entry held for the last; every entry held whatever its toolchain; a toolchain the record lacks warning where
  required, or failing nowhere; the first run, or the largest, held for the median; 4 runs, or 2, taken; a run of
  nothing taken; a record that changes nothing, or has no reason, written; the C library left out of what a record
  writes; what a record replaced not said; no record taken as none; an entry with no reason, or without 3 runs,
  taken; a need that is neither taken; a toolchain named in part taken; an exact count said as a band; runs that differ
  not said; the last toolchain not named; a small rise said as 0.00 %: each by a crafted case;
- the leg: the commas left in a count, or the older line's spacing unread; the count over 4 s taken whole, or the
  difference not halved; the frames a run says not checked; a run's failure, or its missing count, passed; the need
  read from the wrong value; no Valgrind passing where required, or failing where not; no release build counted; a
  count over its record, or a count that failed, leaving the gate green; a failing run's last lines not printed: each
  by the fake's runs;
- the run: one argument or more than one taken; 0 or 601 seconds taken; half the frames rendered; one frame more said;
  `count` running `cost`; the player's build naming another run: each by `loop count`'s cases or the player's refusal;
- CI's annotations (`.github/annotate.awk`): a warn line, or a note line, not ending the FAIL before it; a warn line no
  warning, or an error; a warning not escaped, or cut short: each by its crafted output;
- on a real Valgrind, in the container, against the unmutated render's count: its graph sorted every quantum, 17,701,177
  a second (44.28 % over); one count more a quantum, 1,125 a second over (0.0092 %); the count made at 1 s and 3 s, 354
  over: each failing the leg;
- shown equivalent and dropped: the 4 s count kept from the 2 s run too, which the 4 s run overwrites before it is read;
  the warning's line handed on to the rules after it, where the FAIL it ended is already cleared; and the count made at
  3 s and 5 s, the same steady render, 5 a second under its record, which the leg said and passed.

### What the WAV decoder adds, measured (decisions 83 and 96, 2026-12-14)

Built with `AUDIO_WAV` off, the loop makes its buffer from the file's samples itself, and the gate builds it that way
three times: the harness natively at release, its `loop offline` held to the file and the golden; the native player at
release, played at volume 0; and the page route's player, `page-no-wav`, held to its own entry in
`examples/loop/web-size.json`. The page build is 1,605 B more with the decoder. Red first: on the program before it,
each build without the decoder was refused its decode, the harness's render and the player's play failing on
`EncodingError`; and the gate failed for want of a `page-no-wav` entry. **10 of 10 mutations caught, and an 11th shown
equivalent and dropped** (`.scratch/play97/mutate4.py`, each file restored byte for byte):
- the builds listed as "page and page-no-wav and isolated", by the tool's crafted case; `page-no-wav` no build, by that
  case and the gate's measurement; the no-WAV page build built with the decoder, by its record (123,512 B, 1,605 over);
  its instance left unmeasured, by its record's parts;
- the harness, or the player, built with the decoder where it should be without, each by the line it never printed; the
  decoder's builds saying they made their buffer without it, by the players' check that they do not;
- the no-WAV buffer's second channel never copied, both channels the first, or the buffer at 44.1 kHz: each by
  `loop offline`'s hold to the file, and by the golden;
- shown equivalent and dropped: the no-WAV worklet instance built with `AUDIO_WAV` on, which is the same 106,125 bytes,
  since the instance never decodes.

### The feature map's guard: each built row held by name and to its example's records (AUD-29's step 6, 2026-12-14)

`tools/check-features.sh` takes a root, and the gate holds it to 14 crafted repositories, each a map of three built
rows and the loop's two records as their tools write them, with one change. Red first: under the old guard, which read
no record and took a word anywhere in `tests/` as holding a test, every case failed. **22 of 22 caught, none by a
hang** (`.scratch/rows/mutate_features.py`, the guard restored byte for byte after each):
- the hold by name: a golden that no longer holds, a word anywhere in `tests/` holding, and the hold never asked: each
  by the crafted map whose test nothing holds, or the one whose golden is gone;
- the records' reading: an entry's keys read at the wrong depth, a reason's brackets counted (sharpened: the crafted
  reason first held a `{` and a `]`, which cancel, so it now opens two and closes none), the first entry an emcc has
  read as its record, the wasm memory's first entry, and the native memory: each by the pass case or the KB's and the
  MB's cases;
- the forms: a flag's build without it not lowered, the difference reversed, the KB to two places, the MB to one, a
  row's causes after `; ` kept, and a budget of neither form going on to be read: each by its case;
- the refusals: another example's measurement, no web-size record, no cost record, a flag with no build without it,
  the KB and the MB unchecked, and the root operand ignored: each by its case;
- a `partial` row's budget left unread: by the pass case, whose WAV row is `partial`.

The MB took the mixer's beside the context's where a record has one, sfx's (AUD-30's step 7, 2026-12-19): red first,
the 14th crafted repository, whose record's last wasm entry has a mixer, passing under the guard before it. **2 of 2
caught:** the mixer left out, by that case; and each part's first entry read, by the pass case.

### A second thread's start held to its own bound, and the window counted from it (decision 102, 2026-12-14)

CI's run on `a4db3d5` was red on Windows, the crossing's second occurrence: "stopped at seq 256 of 1000000: nothing
more arrived in 5 s; when the producer gave up, the other thread had reported 0 seen, and the producer's longest gap
between two of its checks was 82 ms". The thread had been made and not run. The consumer now says it has started, the
window counts from the producer seeing that, and the start has its own bound (§ The command ring). Red first: under the
old crossing, given a `Plan`, a consumer started 3 s late under a 2 s window failed in CI's very words, "reported 0
seen", and one held past a start bound of 200 ms was not refused. Green natively, then on every leg in the gate. The
stall case was green on its first run, since it holds the window as it was. **15 of 16 caught, none by a hang**
(`.scratch/start102/mutate.py`, `crossing.kama` restored byte for byte after each):
- the start: its bound never reached, in microseconds, its branch never taken, the start said before the hold or never,
  the hold not applied, and the start's own words not given: each by the late start or the start not refused;
- the window: ten times its length after the start, by the stall case's give-up at most a check's gap past the window
  (sharpened: it first held only the stall's words, and a window a thousand times its length waited 300 s and passed);
  counting from the start rather than the last progress, by the stall case's two pauses, each shorter than the window
  and together longer (sharpened, for the same reason); and its words with a fixed bound, by the stall's words;
- the stall case's own consumer: the stop not applied, the pauses not counted, the drain not stopped at a pause (caught
  in 4 of 4 runs), the pause not waited, and the give-up's moment not measured: each by the stall case's words, its 2
  pauses or its give-up no sooner than 2.2 s after the start was asked;
- the window opened at the producer's sight of the start is shown equivalent, and dropped: without it the window opens
  at the next check, a check's gap later, since what the consumer last reported starts at -1, which no count equals.

### A device's events read by the context (decision 101's first part, 2026-12-14)

The contract gains `takeEvent()` and `eventsDropped()`, the manual device keeps what it is told in a ring drawn at its
open, and the context reads them at each update. Red first: each of the five `device-error` cases on the contract's
methods answering none, every device's the same, and the context answering no event. **19 of 19 caught, none by a
hang** (`.scratch/events101/mutate.py`, `src/device.kama` and `src/realtime.kama` restored byte for byte after each):
- the manual device: the ring not kept at the open, no room answered as `NotSupported`, a refused ring not refusing the
  open, an event kept counted as dropped, an event before the open counted as dropped, a dropped event not counted, its
  drops answered as 0, and an event's kind or time not kept: each by the events' order, their capacity, or the open's
  refusals;
- the context: the capacity not asked of the device, a capacity below 1 taken, an update reading one past the
  capacity, the events read added to the update before's, never answered, or each read into the first place, the
  device's drops not read, an event answered one past those read or at a negative place, and the storage drawn from the
  global heap rather than the program's memory (by the count of the context's parts with no room).

### The miniaudio device's events (decision 101's second part, 2026-12-14)

The seam hooks miniaudio's notifications and keeps the device's events in a ring of many writers the open draws from
the program's memory. Red first: five of the eight `device-error` cases on miniaudio, against the seam's entries
answering none; the two that want no event, and the one taking events as another thread tells them, were green first.
**25 of 25 caught, one by a hang** (`.scratch/events101/mutate2.py`, `csrc/kama_audio_miniaudio.c` and
`src/miniaudio.kama` restored byte for byte after each):
- **the handler:** every stop taken as a loss, a loss not marked or not read by the state, a start not ending a loss or
  not making the next stop unasked, a stop or a close not asking its stop, every reroute `Rerouted`, a reroute stopped
  by the program or one running taken as `Failed`, an interruption taken as a stop, and the handler not set at the open;
- **the ring:** a slot claimed by a plain store rather than a compare-and-swap (by the two threads' case), a full ring's
  event not counted, a slot's count not set at the open, a taken slot not freed for the next lap, an event not stamped,
  and a full ring's writer reloading its place for ever, which hangs (caught at the run's 400 s bound);
- **the kama side:** `Lost` and `Rerouted` swapped, an event's time not read, a capacity of none taken, the ring drawn
  from the global heap rather than the program's memory, and its drops answered as 0;
- **two were missed at first and the cases sharpened:**
  - the device taken as running from its make rather than from its first start. No case told of an event before the
    first start, so a stop and a reroute told then now are, wanting none and `Rerouted`;
  - a take trusting the index rather than the slot's own count, which reads a slot claimed and not yet written. The
    case taking a million reroutes as another thread tells them catches it, 13 to 403 taken out of order in each of 5
    runs of 5.

  The slots' release and acquire pairs are held by review, as the command ring's are: a weak-memory race no
  deterministic case holds.

### The web device's events (decision 101's third part, 2026-12-14)

The page listens for its context's `error` on either route and keeps each in the block's ring, read once the task that
fired it has ended. Red first: the two `web device` cases and the page route's, against the device that kept no event.
**18 of 19 caught, one by an abort and none by a hang, the other equivalent** (`.scratch/events101/mutate_web.py`, each
built and run in Chrome for Testing 157, debug, `main` on the page, `csrc/kama_audio_web.c`, `js/kama_audio_web.js` and
`src/webaudio.kama` restored byte for byte after each):
- **the kind:** an error while the program has it stopped, or one while it runs, taken as `Failed`; every error
  `Rerouted`; every context read as stopped; and `Rerouted` and `Failed` swapped;
- **the ring:** one kept past the capacity, a full ring's error not counted, the capacity not kept at the start, an
  error not stamped, its time not read, its drops answered as 0, and the head not counting the ring (by the two devices'
  blocks 96 bytes apart). A taken event not let go grows the case's list until the page aborts;
- **the listener:** the shared route's start or the page route's adding none, a reading after the close kept, the
  program's close not marking the context quiet, and the reading checking the page's close rather than the program's.
  That last was the gate's own find: in Firefox, debug, `main` in a worker, a device closed while its start was under
  way kept an error told after, since the page's close waited for the start (decision 80). A device closed at once after
  its open now holds it on every run;
- **the equivalent one:** the open's own refusal of a capacity below 1 removed. The seam's head refuses it just after,
  so the answer is the same `NotSupported`, and the page's context made for it is forgotten at once, nothing left on
  the page. The refusal stays before the make, with the request's other checks.

  The reading's wait for the task that fired the `error` to end is held by review against Chromium's source (RESEARCH.md
  § 22): a dispatched `error` changes no state, so no case can tell a reading made in the listener from one made after.

### The loader that picks a web route (decision 100, 2026-12-14)

`examples/loop/site/index.html` picks the route by `crossOriginIsolated`, and the gate serves one site both ways with
`tools/route-page.mjs`. Red first: the gate's step with no loader there, both servings failing in Firefox. The tool's
crafted pages were green on their first run. **21 of 21 caught, three by a hang** (`.scratch/routes100/mutate.py`, the
gate's own step run in Firefox 160 under a 60 s bound, `examples/loop/site/index.html` and `tools/route-page.mjs`
restored byte for byte after each):
- **the loader:** the page route always, the isolated route always, the pick inverted, and the page build loaded on
  either route, each by the route named or the run's status; no `locateFile`, or one leaving the route's folder out, by
  the run's status, the packed files not found; no default arguments, by the player's refusal of no run; the query
  ignored, by the gain; and the page's `Module` replaced, which loses the reporter's hooks and hangs;
- **the tool:** COOP or COEP not sent, both sent on the plain serving, the page's isolation reported as true, and
  `--plain` served isolated, each by the served line; the program's status or an abort's dropped, a file the page cannot
  load not named, and the program's lines dropped, each by a crafted page; and the error listener not captured, or the
  reporter not put in the page, each of which hangs;
- **one was missed at first and the cases sharpened:** the batches printed as they arrive, not in the order sent. No
  run's posts arrived out of order, so a crafted page now posts its second batch before its first, each synchronously,
  and the run must print them in order: caught in Firefox and in Chrome for Testing.

### A quantum walks the nodes held (AUD-43, 2026-12-16)

`SlotArray` lists what it holds, and the engine's two walks a quantum, automation settled and the snapshot staged, and
the far side's for the rows that changed, walk that list. Red first: the walks' counts, 2,049 slots at 1,024 declared
nodes and 17 at 8 holding three gains, and the far side's 1,024 and 8; the slot array's walk against a stub answering 0.
**22 mutations, 19 caught, one by a hang, and 3 shown equivalent** (`.scratch/aud43/mutate.py`, the native tests built
in debug in a worktree, the file restored byte for byte after each):
- **the list:** a put not placing or not listing its slot, a removal not moving the last into the place it empties or
  not re-placing the one it moved or moving the first, and a held position answered past the last or by slot, each
  by the slot array's walk, the last two by up to 11 cases;
- **the walks:** the snapshot staged by slot or its last node not staged, automation's last node not settled, and the
  engine's held answered by slot, by the walks' counts and up to 25 cases; each walk not counted and the count not
  reset a quantum, by the counts held exactly; the far side's walk never advancing, by a hang, and walking from the
  second, by its count;
- **two were missed at first and the cases sharpened:** a held position below 0 answered, read at −1 before the block,
  which happened to answer 0, now also at −5, which the storage wraps onto the first place; and automation settled by
  slot, which every case's contiguous slots hid, now a gain in slot 3 while three nodes are held;
- **three are equivalent:** the make clearing each cell's place and listing, which a put writes before either is read,
  so both stores were taken out (the make's clearing of the generations is caught, by a crash); and the snapshot's and
  the far side's guard letting the destination through, which the triple buffer refuses at its row past the rows and
  `rowAt` answers as none.

### What each declared row costs (AUD-43, 2026-12-16)

The five `capacities` cases that hold § `audio::OfflineAudioContext`'s table, green on their first run, as they measure
what was built. **17 mutations, 17 caught, one by a hang** (`.scratch/aud43/mutate2.py`, the native tests built in
debug in a worktree, the file restored byte for byte after each):
- **a row's own part drawn twice over:** the ring, the backlog, the program side's connections and the suspends, each
  by its row's case and the defaults';
- **a row wider:** an edge a field wider, and the list heads drawn for the connections too, by the connection's case
  and the defaults' alone;
- **a part drawn one more:** the audio side's connections, the suspends, the program side's timelines, the snapshot
  and the source states, each by the rest held exactly, the last two by it alone; the ring, by a hang in the commands'
  cases before it;
- **the channels:** the blocks a channel wider, twice as wide a channel and a slot more, each by the channel's case or
  the node row's and the rest;
- **two capacities at once:** the way back growing with the nodes times the buffers, which no case of one row more
  can see at 4 of each, by the defaults drawing 16,646,400 bytes more than their rows and the rest;
- **the output a frame longer,** by the rest and 83 other cases.

### The offline output copied a channel at a time (AUD-44, 2026-12-16)

The render reads the destination's block once a quantum and copies each channel's run with `copyElements`. Red first:
the copies' count, 900 for three quanta of three channels against the 9 due. **19 mutations, 14 caught, none by a hang,
and 5 shown equivalent** (`.scratch/aud43/mutate3.py`, the native tests built in debug in a worktree, the file restored
byte for byte after each):
- **the copy:** every channel copied from the block's first, the block's channels taken a frame apart, each run written
  from its channel's first frame, a frame short, the first channel alone and the last left out, each by up to 140
  cases, the goldens and the channel cases among them;
- **where and how much:** the block written over the quantum before, the last quantum copied whole, which the guard
  then refuses, and the guard refusing a channel's last frame, by the poisoned output's cases;
- **the count:** a quantum's copies counted as one, and none counted, by the copies' case;
- **the silence:** a silent destination's block not cleared, its first channel alone cleared, and a muted
  destination's block not cleared, by the silent output's cases and a cycle's mid-render mute;
- **five are equivalent, each unreachable from the render:** the guard's refusal of a frame before 0, of no frames, of
  a run past the stride and of one past the channel, since the render's run starts at the frames it has rendered,
  takes from 1 to a quantum of them, and ends at or before its length; and by message a copy said made, since an
  offline render's state is always in place. The guard is kept: the copy is a raw `memcpy`, so a later caller's run
  past the block would write past its end, and the guard refuses it instead.

### The pool, the panner and the listener (AUD-30's first part, 2026-12-16)

The 15 cases of `tests/src/panner_tests.kama`, written with the code and green on their first run, and the cases the
pool moved. **68 mutations, 67 caught, one by a trap, none by a hang, and one shown equivalent**
(`.scratch/aud30-pool/`, the native tests built in debug, the file restored byte for byte after each; the one on the
wasm leg by hand):
- **the chains:** a node's chunks counted down, a chunk's place in its chain off by one, a parameter's place without
  its parity, a chain taken in reverse, the free count neither lowered nor raised, a freed node's head kept, the
  listener's chain not made, the audio side's append taking a chunk already chained or one past the pool, its cut
  freeing none, and the rows missing the listener's own, each by the panner's cases, the buffer source's or the cost
  cases;
- **the program side:** no `Chain` sent, one of a row's two cleared or no chunk given back at a freeing, a make
  resetting only its row's two, a value read from the node's own row or from a row's first, an attribute's value not
  kept or not sent, the pool's room or a make's chunks' or options' commands not counted, and the listener at 0;
- **the panner and the listener:** each range's edge and its infinity, a position's infinity of either sign, an
  option not counted or not sent, the distance models' values swapped or read back wrong, HRTF taken at the make or a
  setter or answered, an orientation's index, a listener's default and its index;
- **the audio side:** the listener's parameters not reset, not staged, their quanta not ended or their commands
  refused, the destination's row staged, a chain's rows walked to its own alone when staging, ending a quantum or
  posting by message, or to its first chunk, a `Made` resetting its first parameter alone, a chunk's first value off
  by one, a chunk past its kind's count chained, an `Assign` not
  applied, one of a row's two not cleared and no chain cut at a free, and the far side posting no listener row or
  not told the pool;
- **the make:** a pool below 0 or odd taken by either context, an empty pool refused, and `rowsFor` without its 2^32
  bound, which traps on the product it guarded;
- **four were missed at first, and sharpened the cases:** the head kept, which the new case shows, a gain on a freed
  panner's slot giving back a chunk the next panner holds; the append's pool bound and a chunk past its kind's count,
  which `forgedRefused` missed while its forgeries shared one free chunk, now spread over two, one past the links'
  end wrapping onto one of them; and the offline make taking an odd pool, which `poolRanges` never asked, returning at
  its first refusal. It now asks each, and the largest even `isize` stands for a pool no memory holds, refused before
  the allocator is asked on every leg, where 2,147,483,646 would have asked the native heap for tens of GB;
- **one is equivalent,** run on the wasm leg: `rowsFor`'s check that its rows count twice over in an `isize`. A part
  no `usize` can hold is drawn before the product is formed, the chains' links, or for a node count that large the
  connections' heads, so the make answers `OutOfMemory` either way. It is kept, so that answer does not lean on the
  parts' order. Not mutated: the far side's own check of the pool in the open's options, which only the real-time
  context's make sends, having checked them first.

### The panner's render (AUD-30's first part, 2026-12-16)

The cases of `tests/src/spatial_tests.kama` that were green with the input passed through, those written with the
render, and the render itself. **61 mutations, 60 caught, none by a trap or a hang, and one shown equivalent**
(`.scratch/aud30-pool/`, the native tests built in debug, four copies run side by side, each file restored byte for
byte after each mutation):
- **the azimuth:** a zero vector made unit by dividing, no clamp before `acos` or none above 1, the azimuth
  mirrored, no projection onto the listener's plane, the forward or the right vector not made unit, the cross product
  reversed, and the distance taken from the origin, by the panning, undefined-azimuth and listener cases and the
  golden's reference;
- **the equal-power pan:** no fold, a fold on one side only, the mono position taken as the stereo's or the stereo's
  as the mono's on either side, sine and cosine swapped on either channel, the stereo rule's sides reversed, either
  side dropping its own input or leaving the other's ungained, the mono right as the left, and the right without the
  distance gain;
- **the distances:** linear's rolloff not clamped, its distance's lower or upper bound, equal distances divided by,
  the clamp to `maxDistance`, a `refDistance` of 0 not 0, inverse and exponential under it, the two swapped,
  exponential's sign, and linear's number in the model's enum;
- **the render:** the panner passing its input through, a short chain read or passed through, the listener's
  parameters off by one, every quantum steady, the listener never moving inside one, the pan computed once a quantum,
  the cursors never advanced, the model, `refDistance`, `maxDistance` or rolloff read from the wrong attribute, a
  stereo input as mono, the one-channel output never folded, not counted, or folded to its left, the output keeping
  its input's channels, a frame's values not rounded to float32, which the golden's hash alone catches, and
  `parametersOf` taking an index outside its chunk or staying on the first;
- **the clamped-max bound:** applied to every node, which a disconnect case catches, and a `Made` never clearing one;
- **five were missed at first, and sharpened the cases:** the listener's up not made square to its forward, which
  no case leaned, now (0, 1, 1) behind a source facing −z; the linear model not clamped to `refDistance` below it,
  which no linear case stood under, now at 1 m with 2 m; and no clamped-max, a `Made` setting no bound, and the
  panner unbounded, all three hidden while the cases' contexts had two channels, so `twoChannelsAtMost` now runs in a
  quad context and holds the surrounds silent;
- **the bound under which a projection is nothing** (2026-12-27): none, which was its case's red run, and one of 1e-9;
- **one is equivalent:** going on with no right vector, a forward along the up, where the early return gives azimuth
  0. The spec's steps then give 0 or −180, and the equal-power fold takes −180 to 0, so the pan is the same. It is
  kept, as the spec's guard and HRTF's. Not mutated, equivalent by construction: the steady quantum forced off, which
  computes each frame's pan from the same values; the silent guard around the render, whose silent output is never
  read; a source at the listener's own early return, as a zero vector stays zero; the front and back flip's other
  side and the 270 split, which the fold makes the same.

### A start at 0, now (AUD-30's first part, 2026-12-16)

Its case was seen red against the rule before it, which counted a start at 0 late; the two cases whose constant starts
at 0 after the first quantum, `param-automation`'s late event and its late curve, now count their parameter's command
alone, each count exact. **Three mutations of the audio side's condition, all caught:** every late start counted, by
the new case and those two; a start at frame 1 taken for "now", by the new case, whose second start is at frame 1 for
it; and no late start counted, by the new case and the late start's.

### The mixer (AUD-30's first part, 2026-12-16)

The `mixer` cases were seen red against a stub, then two were sharpened before the mutations: the master's connect
refused, which no case reached, and the refusal's message; and the fewest voices, 1, taken. **16 mutations, all caught,
none by a trap or a hang** (`.scratch/aud30-pool/g.json`, the native tests built in debug, three copies run side by
side, each restored byte for byte): `voiceCapacity`'s bound either way; `NotSupported`, the master's make's and its
connect's refusals each answered as another error; the connect's refusal ignored; the master never connected; the
options checked after the master is made, which the second refusal's `TooManyNodes` shows, the first one's master
still holding the one row; `update()` running the context's not at all or twice; each conversion's scale and sign; the
refusal's error always one and its message empty.

### The sound (AUD-30's first part, 2026-12-16)

Four `sound` cases were seen red against a stub; then `keeps` was sharpened with a variation's copy and the memory case
swept every budget byte by byte, and `holdsBuffers` was written. **45 mutations, all caught, none by a trap or a hang**
(`.scratch/aud30-pool/g2a.json`, the native tests built in debug, three copies run side by side, each restored byte
for byte); one, the sum keeping only the last weight, was caught only after `keeps` gained a weight of 3 before one of
0. The mixer's `soundCapacity` bound either way, its state's draw and its sounds' from the global heap, its capacity
one more, and its draw's refusal answered as another; the state's room one past its capacity or always, a take or a
give counting nothing, and `stateFor` giving a place back; a weight's range unchecked, 0 out of range, −1 or infinity
in it, only the first weight read, the sum keeping the last, weights all 0 taken or answered `Range`; the gain or the
fade unchecked, the priority's bounds each moved by one either way; the room unchecked and answered as another; each
of the two draws from the global heap or refused as another; no variation copied; no place taken, or none given back;
one variation fewer answered; the options not kept, the gain, priority and fade answered as another; each default
moved; and a variation's weight, and a copy's, not kept. A change to `TooManySounds`' message was not run: no case
reads an error's prose.

### The voices (AUD-30's first part, 2026-12-16)

Six `voice` cases were seen red against a stub; `plays` was sharpened before the mutations, a voice freed at its first
update being heard the same, and three more after them: `refusedPlays` with a row for the source alone, `voiceMemory`
with a refusal after the second draw, and `firstHeard`. **36 mutations, 34 caught, none by a trap or a hang, and 2
shown equivalent** (`.scratch/aud30-pool/g2b.json`, the native tests built in debug, three copies run side by side,
each restored byte for byte); four were caught only after the sharpening: the gain's make refused as another error,
the id table and the rows each drawn from the global heap, and the last variation heard. The caught: no voice freed,
every voice freed at its first update, a freed voice's id or its nodes and sound kept, a release not counted down,
sent or freed, a refused play keeping its voice, every voice held unchecked or answered as another, `playing`
answering true for a gone voice or false for a playing one, the sound's gain unset or halved, the source not into its
gain or the gain not into the master, the source never started or started a millisecond late, its buffer unset, a
refusal on the way ignored, a step skipped after one taken, the source's and the gain's makes refused as another, one
id table for every capacity, each table's refusal answered as another, a pick's refusal answered as another, another
mixer's sound played or every sound taken for another's, a variation weighted 0 heard, the last heard, and those past
the first never heard. **The equivalents:** the voice's gain into the destination past the master, heard the same
while the master's level stays 1, which the buses' step must hold when it sets it; and one row more than the voices,
never reached, which no case can tell but by its size.

### A stop's fade (AUD-30's first part, 2026-12-16)

Ten `stop`, `stop-fade` and `voice` cases were seen red against a stub that took every fade as a plain stop and every
voice's stop as done; `fadeOfZero`, green on it, was proved by mutation. **48 mutations in four passes, the native
tests built in debug, three copies run side by side, each restored byte for byte** (`.scratch/aud30-pool/g2c.json` to
`g2c4.json`). **Of the 37 that hold the code as it stands, 35 were caught, none by a trap or a hang, and 2 shown
equivalent;** the other 11 ran on code since changed, and each was run again on it or replaced by one that was. Two of
the first pass's were caught only after the cases were sharpened: the bound on a fade's end made exclusive, which
`fadeRefusals` now holds at 2^51 − 480 and 2^51 − 481 frames, and a stopped voice's row kept, which `stopDropsSound`
holds. A third, a take-over's level read at the clock rather than at the fade's first frame, went uncaught because the
first form replaced a fade under way with one from full level, which no case had yet called ahead of its time: the
sharpening that called one found the level stepping back up to 1 until the new fade began, and the take-over
(decision 107) replaced that form, its mutations in the second pass. The caught: a fade's frames never refused or one
ending past 2^51 taken, the bound exclusive, the backlog checked before the fade's range, a fade sent as a plain stop or
a plain stop sent with a fade, the command's text without its frames, a stop at 0 counted late or a late one never
counted, a fade from its own time with its landing ignored, a take-over's or a new fade's stop a frame early, a fade of
0 taken as a fade, a new fade's frames left as they were, the level before a fade, past its end or a frame further
down, a fade's starting level ignored, a fade on the first channel alone, a source's fade never applied; a take-over
from full level, from its own time, over its own length or stopping from the clock, a fade due at the landing taken as
under way, one not yet begun taken over or replaced from its level, every fade replacing or a take-over with no fade
under way; a stop on a gone voice taken, a refused stop freeing the voice, a stopped voice's slot or its row kept, a
stop that cuts or fades 10 ms whatever its sound's fade. **The equivalents,** both costs alone: a fade's walk from its
quantum's first frame rather than its own, the frames before it multiplied by 1; and a fade's walk over a silent
block, whose samples nothing reads.

### The engine's counts (AUD-48, 2026-12-16)

Eight `playback-stats` cases were seen red against a stub that counted nothing; `freshCountsNothing`, green on it, and
`lateEventCounted`, written once the cases showed a parameter's time before `currentTime()` clamped to it, were proved
by mutation, as was `slots`' `mostHeld`. Before the mutations ran, `heldAtMost` was sharpened so that a high water
answering the count at its last take, not the most, has a case: it drops more than it makes again, then holds every
most. **33 mutations in one pass, the native tests built in debug, three copies run side by side, each restored byte for
byte** (`.scratch/aud48/m.json`). **All 33 were caught,** none by a trap or a hang: a late call never counted, its
lateness a frame short, the latest lateness kept rather than the most or the comparison turned; a late start's, stop's
or event's count without its lateness; the snapshot's header without the most lateness; the read without its late
calls, refused commands, down-mixes, most connections, most events or most backlog, the most lateness read in frames,
the most nodes or buffers read as those held now, the most parameters read as chunks and the most left behind as the
most waiting; in the slot table, the connections, the timelines and the chains alike, no high water kept, a high water
set at every take, and a high water answering the count now; and either context's read answering nothing.

### The voices' limits (AUD-30's first part, 2026-12-16)

Ten `priority` and `voice-stealing` cases, and the `voice` cases `stoppedUnheard` and `refusedPlays`, were seen red
against a stub that never stole and started a voice at its play; `higherKept` and `quieterRefused`, green on it, and
`startsByImportance`, written once the steal was built, were proved by mutation. **36 mutations in one pass, the native
tests built in debug, three copies run side by side, each restored byte for byte** (`.scratch/aud30-step3/m.json`).
**35 were caught, one by a hang, and 1 shown equivalent.** The caught: the order of importance turned or a step of it
ignored, priority, level or age; a voice heard at 1 whatever its sound's gain; a start never marked, a voice never
named, a started voice started again, the frame's plays never started or started after the context's update, the
least important started first, and a refused start kept, which hung as the next start found it again; every voice or
none taken as a sound's own, a sound's limit ignored with the mixer's room, met one voice later or answered as none, a
sound's most important voice taken as its least, one that refuses a new voice stealing, or the rule answered as
`Quietest`; a sound at its limit stealing the mixer's least; a steal with room, the mixer never full, a full mixer
never refusing, comparing the play as the voice or taking its most important voice; a voice not yet started faded, a
heard one never faded, the fade's refusal ignored, the steal's ending refusal ignored; a play with none to steal
taken; the plays never counted, or a play as old as the last; and a limit below 0 taken. **The equivalent:** a sound at
its limit by `Quietest` always taking its own least important voice, which in this step is always less important than
the play, since a sound's voices share its priority and its gain and the play is the newest; step 4's random volume
must hold it with a case, once a play can be quieter than the sound's own voices. It is caught since (`Oldest`, below).

### The picks (AUD-30's first part, 2026-12-18)

The nine `variations` cases were seen red against a stub that took the first variation weighted above 0 whatever the
rule and kept nothing; the `sound` case's sweep was extended to a shuffled sound and its draws counted, with the code.
**35 mutations in one pass, the native tests built in debug, three copies run side by side, each restored byte for
byte** (`.scratch/aud30-step4/m4a.json`). **33 were caught, two by a trap, 1 was shown equivalent, and 1 missed that
no case can reach.** The caught: a weight of 0 open to a pick, counted as heard, or played in turn; the last played
open to a no-repeat pick, left out though it is the only one heard, or left out only then; a shuffle's round ignored,
its new round free to repeat the last, never marked, never kept, waiting on a weight of 0, never ending or ending at
its first play; no-repeat picking as `Random`, and `Random` never repeating; a sequential pick repeating the last,
running past the end, or picking at random; the open weights' total never summed, a pick with one open drawing, every
pick the last open, the draw not scaled by the total, the running sum not summed or summing a variation that is not
open; the last never kept, a play kept before it is taken, or never; no marks drawn for a shuffle, marks drawn for every
rule, and their refusal answered `NotSupported`; the seed ignored, no seed taken as 0; and the first variation's buffer
played whatever the pick. **The equivalent:** `open`'s arm for `Sequential` closed, which no pick reaches, since a
sequential pick never asks it. **The missed:** the running sum passed at equality, `u <= sum` for `u < sum`, which
differs only where a draw times the open total lands exactly on a running sum, about once in 2^52 draws, so no seed a
case could search for reaches it.

### A play's pitch and volume (AUD-30's first part, 2026-12-18)

The three cases were seen red against a stub that kept a random pitch and volume and drew neither. **19 mutations in one
pass, the native tests built in debug, three copies run side by side, each restored byte for byte**
(`.scratch/aud30-step4/m4b.json`). **18 were caught and 1 was missed, caught once its case was sharpened; a second pass
on the cases as they stand caught all 19.** The caught: either spread's range unchecked; the loudest level unchecked,
reckoned without the gain, or with its dB as power; a spread drawn from at 0, drawn upward alone, or as 1 whatever it
is; the volume drawn before the pitch, or the pitch by the volume's spread; the play's level its sound's gain, reckoned
without the gain, or with its dB as power; a play weighed at its sound's gain when it steals, or its voice once
playing; the detune never set, or turned; and the voice's gain its sound's. **The sharpened:** the level worked in
float32, the gain times the float32 of 10^(dB/20), which at the case's gain of 0.5, a power of 2, is the float64
product rounded once, every play's alike. At 0.3 play 4's level is one float32 step apart, and the case now fails as
proving nothing unless some play's level is.

### `Oldest` (AUD-30's first part, 2026-12-18)

`ownLimitOldest` was seen red against a stub taking a sound's own voice by `Oldest` as `Quietest` does;
`ownLimitQuietestDrawn`, green on the rule step 3 built, and the `Oldest` arms added to `limitKept`, were proved here.
**16 mutations in one pass, the native tests built in debug, three copies run side by side, each restored byte for
byte** (`.scratch/aud30-step4/m4c.json`). **All 16 were caught**, the first of them the one step 3 showed equivalent: a
sound at its limit by `Quietest` always taking its own least important voice, caught by a play drawn quieter than each.
The rest: `Quietest` taking its own oldest, weighing the play at its sound's gain, or weighing its own voices by age
alone; `Oldest` taking its own least important, the mixer's least important, or the oldest of every sound's voices,
refusing, or answered as `Quietest` by its sound or by the mixer; the newest taken as the oldest, the first or the
last its walk meets, and the oldest's order never kept; `RefuseNew` stealing its oldest; and the default rule
`Oldest`. A rule taking the first of a sound's voices in slot order, and the oldest's order never kept, which comes to
the same, are caught only at `ownLimitOldest`'s fifth play: a slot freed is reused after every slot freed before it,
so only in its mixer of four does a newer voice come to hold a lower slot than an older one.

### A change from now (AUD-47's first part, 2026-12-18)

The first four `landing` cases were seen red against a stub that held at the program's playhead; the other seven, and
the backlog's two, green on their first run, were proved here. **50 mutations in one pass, the native tests built in
debug, three copies run side by side, each restored byte for byte** (`.scratch/aud47/m.json`). **45 were caught, one by
a hang, 1 was shown equivalent, and 4 missed, caught once their cases were sharpened; a second pass on the cases as they
stand caught those four, and the two the backlog's cases are for** (`.scratch/aud47/m2.json`). The caught: the landings
never shifted, found by `>` for `>=`, or the newest read as the one before it; the audio side never recording a landing,
recording it a quantum late, holding a quantum after its command lands, never counting a change from now, or its
snapshot carrying no landings; the audio side always adding the anchor; a curve never seen on a parameter, or an
overlap judged without what waits; a curve taken behind a change from now; a kept point not counted as held, its next
left as it was, or a point let go still counted; the anchor judged on the copy behind, or naming its own frame; a
waiting anchor never placed, a cancel or a hold not applied, an unlanded change placed at the playhead, or a
parameter's first waiting call never moved on; nothing placed at an update, or the count placed never moved; the flush
never holding back, full at `>=`, its last four never shifted, no hold-back, or the changes staged never counted; a
hold from now not numbered, waiting as a timed hold, or without the backlog's or the pool's check; a cancel or a timed
hold behind a change from now without the pool's check, or never waiting; no call ever waiting, or the waiting chained
newest first; a node freed keeping its waiting calls, or its first not cleared; a context's parameters made with their
first waiting call as its memory was left, which hung; no command a change from now; a move staging past its limit;
and an item read from the slots' start, not the front. **The equivalent:** a target begun strictly before the call's
frame, `<` for `<=`, which differs only for a target at that very frame: its value there is its start, so the anchor's
set and the ramp taking the target's place start alike, and the target leaves once the set at its frame has begun, so
the counts are alike too. **The sharpened:** the audio side judging the anchor at its own frame, and the program side
keeping a waiting anchor as a set or always placing it, each adding an anchor at the program's frame 128 that the
update dropped with the event before it; a third parameter, whose set at 1,024 waits behind the hold too, keeps it, so
the sides' counts show it. And the flush's scan not bounded by the ring's room, which counts the changes its ring has
no room for as staged, so the flushes after it stage the rest uncounted and never hold back, and a fifth quantum's
landing pushes the first out of the four: a ring of 2 shows it.

### The ramps and the target from now (AUD-47's second part, 2026-12-18)

The second part's first seven `landing` cases were seen red against a stub that held, then made the timed call, at the
program's playhead; the other three, green on their first run (a ramp or a target from now of no duration, a change from
now's text, and the pool of four), and the backlog's four flushes of ramps and targets from now, were proved here. **47
mutations in one pass, the native tests built in debug, three copies run side by side, each restored byte for byte**
(`.scratch/aud47/m3.json`). **38 were caught, 3 were shown equivalent, and 6 missed, caught once their cases were
sharpened; a second pass on the cases as they stand caught all six** (`.scratch/aud47/m4.json`). The caught: a ramp from
now's value, an exponential one's 0, or a duration ending past 2^51 frames from the program's frame let through, room
checked for one event, or no backlog check; one not numbered, its point's frames 0, or sent with frames of 0 or always
linear; a target from now's target or time constant let through, room checked for one event, or no backlog check, one
not numbered, its target never waiting, or sent with a time constant of 0; the program side not keeping the frame a
change landed at, ending a ramp from now where it lands or its frames after frame 0, placing a target from now as a set,
or placing either as a timed call; the texts' shapes swapped; the audio side never counting a ramp or a target from now,
or ignoring a ramp's frames, its shape or a target's time constant; its ramp from now with no hold, never adding a start,
adding it at frame 0, ending where it lands, or always linear; its target from now with no hold, or a set; `startsAt`
true for any event before the frame; and `linearRampToValue` and `exponentialRampToValue` each making the other's shape.
**The equivalent:** the program side keeping a ramp from now as linear, at its waiting point or where it is placed, since
it reads an event's kind only as a curve, a curve's end, a target or a ramp, never a ramp's shape; and the program side
adding a ramp from now's start where the hold left an event at that frame: it places a change only from a snapshot taken
after the quantum the change landed in, so both events at that frame have begun, and the first leaves as the second
begins, as any event does once the one after it has begun. The counts are alike, and the event left is read only as the
one before the ramp. **The sharpened:** the program side never adding a ramp from now's start, and `startsAt` true where
no event is at or before the frame, each leaving a side counting one fewer than it holds on a parameter holding no event,
where the audio side adds a set of the value there: a second offset of 0.5 holding none shows it. A target from now
placed at frame 0 on the program side, so it leaves there once the hold's set has begun, which a hold at 1,024 on that
parameter shows, the audio side adding a set to its target and the program side none. A ramp or a target from now not
counted when a flush stages it, so no flush holds back behind four of them: four flushes of ramps and targets from now
show it. And the audio side always adding a ramp from now's start, even where the hold left an event at that frame,
which needs a third event the pool may not have: a pool of four with two held shows it, the audio side refusing the
ramp's events.

### The smoothing time (AUD-47's third part, 2026-12-18)

The third part's first four `landing` cases were seen red against a stub that kept no smoothing time, as were the
capacities' cases of a node row and a chunk of the pool, raised by its 8 bytes a parameter; the context's own bytes
besides its rows, raised by the listener's and the destination's twelve parameters', 96, were held once the code
measured them, the 2,601,492 bytes at the defaults the sum the case was written to. **17 mutations in one pass, the
native tests built in debug, three copies run side by side, each restored byte for byte** (`.scratch/aud47/m5.json`).
**11 were caught and 6 missed, caught once their cases were sharpened; a second pass on the cases as they stand caught
all six** (`.scratch/aud47/m6.json`). The caught: every set smoothed, a smoothing time of 0 among them, or none; a glide
of no duration, exponential, or twice as long; a smoothed set setting the current value, so read at its end at once;
no `Range` for a smoothing time; one kept doubled; and its getter answering 0, whether in the state, the node's hold or
`AudioParam`, and `setSmoothingTime` keeping nothing. **The sharpened:** a node's make not setting its parameters'
smoothing times to 0, which the case of a reused row missed, since the destination's slot comes besides
`nodeCapacity` and a capacity of two gave the second node a row of its own: one row shows it. A context's parameters
made with their smoothing times as its memory was left, which only the listener's parameters show, since no node's make
sets theirs, and only in memory not handed out zeroed: the tests' poisoned memory shows it, a NaN where 0 was due. And
the smoothing time set or read always on a node's first parameter, in the state or in the node's hold, which every case
on a constant's offset, its first, missed: a panner's positionZ shows it.

### Buses (AUD-30's step 5, its first part, 2026-12-18)

The 11 `buses` cases were seen red against a stub whose `Bus.make` answered its parent and whose sets and `setBus`
kept nothing. Two were sharpened before the mutations, after the first green run: the memory case, which a bus refused
for memory after its node was made ran out of rows in, so the bus's state came to be drawn before its node, and moved
to a context of two rows to hold it, with a sweep of the mixer's own make there; and the graph case, given the
refusals' order in a context whose every row is held and a set refused by a full ring and backlog. `busCapacity`'s
default was held too. **41 mutations in one pass, all caught, none by a trap or a hang** (`.scratch/aud30-step5/m1.json`,
the native tests built in debug, three copies run side by side, each restored byte for byte): each of a bus's range,
parent, capacity and graph refusals skipped or ignored; a child not holding its parent; a bus not counted, the master
counted, or the count's take, give or bound changed; a bus's or the master's node made before its state's block; its
level not set at its make, or set after its smoothing time; its smoothing time not set, at its make or the master's;
a bus not connected to its parent, the master not to the destination, or a voice not to its bus; a level or a smoothing
time kept though refused, or not kept though taken; a smoothing time not sent to the parameter; `madeBy` inverted; a
mixer's `busCapacity` unchecked, at least 1, or 63 by default; `BusOptions`' gain or smoothing time changed; every play
on the master; and a sound's bus not set or set from another mixer. **Step 2b's equivalent,** a voice's gain into the
destination past its bus and the master, was run again on these cases and caught (`.scratch/aud30-step5/m2.json`).

### Buses' weight in a steal (AUD-30's step 5, its second part, 2026-12-18)

Four of the second part's five `buses` cases were seen red against the first part's code; the fifth, green on it, is
the master at 0. **7 mutations in one pass, all caught, none by a trap or a hang** (`.scratch/aud30-step5/m3.json`, the
native tests built in debug, three copies run side by side, each restored byte for byte): a bus heard without its
parent's level, without its own, with the parent's in place of its own, or with the master's left out, which the master
at 0 alone shows; a voice weighed by its own level alone; a play weighed without its bus; and a voice weighed through
its buses as they were at its play, which a level set since shows, one mutation of two edits (the runner now applies a
list).

### Emitters and the listener (AUD-30's step 6, its first part, 2026-12-18)

Ten of the 12 `emitters` cases were seen red against a stub whose emitters and listener kept nothing, whose placed plays
played unplaced and which refused nothing; the unplaced plays and the memory were green on it. Four were sharpened after
the first green run: a placed play given a height, an emitter's move one, the listener's every value moved, and the
context's listener carrying a ramp of the program's. **68 mutations in a first pass, 65 caught, none by a trap or a
hang** (`.scratch/aud30-step6/m1.json`, the native tests built in debug, three copies run side by side, each restored
byte for byte): each of an emitter's range checks skipped, at its make and at its sets; `countable`'s range or its
2^51 bound dropped; the emitters held unchecked, off by one, never counted or never given back; a coordinate swapped or
answered for another; a smoothing time not the options', not kept, or always 10 ms; a place or a state drawn from the
global heap; the listener or the emitters never moved, or moved after the context's update; a coordinate sent
unmoved, a refused move kept as sent, a glide made a step, a coordinate sent to another's parameter, or never sent; the
listener's parameters mapped wrong, or its record not read from the context, or not as moved; a play at another
mixer's emitter taken; an unplaced sound placed at an emitter or a position; a voice following nothing; a play's
coordinate from another; a play placed by default; each of a panner's distance settings but `refDistance` not the
sound's; a panner with no y; the gain past the panner; a sound's distance setting a panner refuses taken;
`emitterCapacity` below 0 taken, or not the options'; the listener's position or orientation unchecked or a value from
another, its smoothing time unchecked or not kept; and its smoothing time 0 by default. **Two caught once their cases
were sharpened** (`m2.json`): a play's position unchecked, which the panner's own make refused all the same, now an
unplaced sound's play and another mixer's sound's at NaN, the position checked first; and a panner's `refDistance` not
the sound's, which the linear sound's 1, the default, hid, now 1.5. **One shown equivalent here:** a voice's place as
made not kept, its x 0 until moved, which the next update sends again, a glide from the panner's x to itself, heard the
same; a voice at a fixed place is never moved. Step 6's second part reads that place as the voice's in a steal, where
it was run again and caught (The distance in a steal).

### The distance in a steal (AUD-30's step 6, its second part, 2026-12-18)

Eight of the second part's nine `emitters` cases and its `distance` case were seen red against a stub that weighed no
distance, took a sound's oldest under `Farthest` and answered 1 from `distanceGain`; three were sharpened before the
mutations: an unplaced sound at a `refDistance` of 0 weighed at its level, an unplaced play at a far position weighed
at its gain, and `Farthest`'s unplaced voices with the listener off the origin. **35 mutations in a first pass, 30
caught, none by a trap or a hang** (`.scratch/aud30-step6/m3.json`, the native tests built in debug, three copies run
side by side, each restored byte for byte): `distanceGain`'s model, `refDistance` or rolloff not the ones given; the
distance with no y, no square root, z from y, or the listener's x left out; the weight's model, `refDistance`,
`maxDistance` or rolloff not the sound's, or its gain unused; an unplaced voice weighed away from the listener, by
distance, or not at its level; an emitter weighed as sent, or a coordinate from another, and a fixed place's z from x;
a voice weighed with no distance; a play's distance not weighed, weighed unplaced, not passed to `Farthest`, or the
listener's x as sent; a voice weighed from the listener as sent; `Farthest` taking the nearest, the newest of equals,
the oldest, `Quietest`'s voice, never refusing, or refusing a play as far; and step 6's first part's equivalent, a
voice's place as made not kept, now caught by the voice at 2, 3, 6. **Five caught once their cases were sharpened**,
all 35 then run again on them (`m3.json`, a second pass, 34 caught, and `m5.json`): the listener's z left out of a
play's distance, now moved in x and z under `Farthest`; its y left out of the voices', now moved along y; the first of
voices as far by slot rather than the oldest, now a tie whose newer voice holds the slot a stopped one left; and the
frame's starts ordered with the listener at the origin, or each later voice in the walk taken at a level of 1, caught
by a new case in a context of one buffer once its nearer play was the earlier in the walk.

### A start's report (AUD-30's step 7, its first part, 2026-12-18)

The `started` cases but the last, the `voice` case `startsReported` and the first of the two `web-routes` cases were
seen red against a stub answering none; the way back's three reports a row and the far side's were green on it, since
it reported no start. **17 mutations in a first pass, 14 caught, none by a trap or a hang**
(`.scratch/aud30-step7/m1.json`, the native tests built in debug, three copies run side by side, each restored byte for
byte): the way back sized for two reports a row by `reportsFor`, by the program side's make or by the far side's; a
start reported at its command's frame, at its quantum's first frame, never, or, late, at its own frame; its report
ignored or read a quantum off; a row's frame not cleared when it is taken, or cleared to 0; a frame of 0 read as none;
and a voice's frame always none, or 0. **Two caught once their cases were sharpened**, all 17 then run again on them
(`m2.json`, 16 caught): a start the audio side refuses reported all the same, which no call sends, caught by a fourth
`started` case through a forged start, `forgeStart`, the tests' seam; and the mixer reading a voice's slot whatever its
generation, caught once the case's mixer was of two voices, so a new play takes the stopped voice's slot. **One shown
equivalent:** the far side's post sized for two reports a row and every row. A post holds two reports for each node it
still holds, and a third only for a node freed, whose rows it no longer posts; a posted row is 24 bytes, its 16 and its
index, as a report is, so such a post always has room. Its ring and its post are sized from one value all the same.

### `examples/sfx`'s first form (AUD-30's step 7, its second part, 2026-12-18)

The example's runs were seen red before its golden was written: `sfx offline` failed with no golden yet, printing its
hash. **12 mutations, all caught, none by a trap or a hang** (`.scratch/aud30-step7/sfxmut/m1.json`, the example built
natively in debug, each file restored byte for byte):
- **in the example:**
  - the live run rebuilt from the scripted frames, or one cue a quantum late, each caught by the live render held to
    the rebuild;
  - the shots stealing the quietest, or limited to 4, each caught by the steals held after the fifth shot;
  - the listener never moved, or the duck never restored, each caught by the golden;
- **in the package:**
  - a voice reporting its start a quantum late, the mixer starting its plays after the context's update, and the engine
    reporting a start a quantum late, each caught offline by a play reported where it did not land, and live by the
    rebuild's;
  - no random pitch, no random volume, and a bus's level set but never sent, each caught by the golden.

Its web run was seen red first against the stub that refused it by name. **8 mutations in its web run, 7 caught on the
first pass and one once the run was sharpened** (`.scratch/aud30-step7/sfxmut/w1.json`, `sfx live` in Chrome for
Testing on the isolated route in debug, each file restored byte for byte):
- a landing a quantum late in the rebuild, the rebuild unmixed, the tape placed a frame off, a window's frames added a
  frame off, the last read before the scene's end, a silent window stitched and the browser's clock never read, each
  failing the run;
- the tape's first frame with sound held, which no real run reaches, caught once the run first held its comparison on
  crafted tapes; all 8 and a ninth, a tape short of the scene's end held, then caught on a second pass (`w2.json`).

Its player's runs were seen red first, `sfx play` having no run of that name. **19 mutations, 14 caught on the first
pass, 3 once the gate was sharpened, and 2 shown equivalent** (`.scratch/aud30-step7/sfxmut/p1.json` and `p2.json`, the
player built natively in debug and held as the gate holds it; `wp1.json`, its web run in Chrome for Testing on the
isolated route; and the gate's `playedThrough` on its crafted lines; each file restored byte for byte):
- **caught:** the harness said in, the volume asked never given, a volume of 101 or below 0 taken, the master never
  set, natively and on the web, the run ended at the last cue rather than the scene's end, no cue made, natively and on
  the web, the web run never ending at the scene's end, and `playedThrough` reading only the loop's line, only a
  render's end or any example's, or never told the example;
- **caught once the gate was sharpened:** a flag other than `--volume` taken and more arguments than it and one taken,
  once the gate also refused `play --loud 0` and `play --volume 0 --volume 0`; and the scene's end said as half of it,
  once the gate held that end to 3 s rather than to any number;
- **shown equivalent:** the run ending before every cue was made, which needs a tick 179 ms late, since the last cue is
  scripted 8,576 frames before the scene's end and the cues due are made before each update; and a cue's refusal
  passed over, since no cue of the scene is refused, as `sfx offline` holds on every leg.

Its costs' runs were seen red first, `sfx cost` and `sfx count` having no runs of those names, and the cost tool's
`--example` cases each red first against the tool that took none. **22 mutations, 19 caught, one of them by `sfx live`
rather than the cost run, 1 a cost alone and 2 shown equivalent** (`.scratch/aud30-step7/costmut/muts.json`, the
example built natively at release and its cost and count steps run as the gate runs them; the scene's cursor also under
`sfx live` natively in debug; the count's leg on its fake `valgrind`; and the player's refusals in debug; each file
restored byte for byte):
- **caught:** `playedOver` repeating nothing or each time landing on the one before; the mixer's memory 8 B over, the
  output taken at half its size, the decodes' frames the last sound's alone, the scene played 7 times over, and the
  mixer's memory read as the buffers'; `count` playing the scene once whatever it is asked, taking 201 times, 0 times
  or two arguments, and running `cost`; the count's leg taking sfx at a second a time, its difference over 2 s, sfx
  counted as the loop, and the tool never told the example, this last once a case held the warning's words, CI's first
  count being read from them; and the player refusing `cost` under the count's name, or taking `count` in silence;
- **caught by `sfx live`:** the scene's cursor passing a play not yet reported started, which offline cannot reach,
  since an offline update reports each play it starts;
- **a cost alone:** each update walking every play made, which the count shows once it is recorded;
- **shown equivalent:** the starts' guard never firing, unreachable while the scene is right, as `sfx offline` holds the
  same starts; and the context's memory read as the render starts rather than at its end, since nothing is drawn while
  the scene plays.

### A voice freed, an ended source and a scene played late (AUD-30's step 7, 2026-12-19)

The three `voice` cases on a voice freed and the buffer source's on an ended source were seen red first (§ Tested). The
stall they answer was reproduced first natively on a copy of `examples/sfx` whose frames could be held apart: 150 ms
apart refused its own rebuild, a cue landing past the scripted scene, and a single stall of 90 to 120 ms at the ninth
cue failed the hold, the device's −0 against the rebuild's +0. **11 mutations of the package, all caught, one by a
trap** (`.scratch/aud30-macos/mp.json`, the native tests built in debug, each file restored byte for byte):
- **in the mixer:** no start kept at a free, nothing kept by `freeVoice`, and `startFrame` answering none once freed,
  each caught by the stopped voice and the voice freed where its start was read; no copy of the source kept, no update
  settling what was kept, and a kept start read as none, each caught by the voice stopped before its start was read;
  the copy kept once its start was read, and one kept of a voice never started, each caught by the rows still held
  after the fade; a kept start answered for any voice of its slot, caught by the slot freed again; and `startFrame`
  with no bounds, caught by a trap, kama's bounds check on the voice of a mixer of four;
- **in the engine:** an ended source rendered while it is held, caught by the −0.

**20 mutations of the example, 15 caught, one of them once its case was sharpened, 3 shown equivalent and 2 of the
checks themselves** (`mx.json` and `mx2.json`, the example built natively in debug, its offline and live runs and its
refusals run as the gate runs them, each file restored byte for byte):
- **caught:** the rebuild over the scripted scene's frames, over the least lateness, or over its scripted quanta, each
  caught by the late scene offline; `endFrame` the scripted end, caught by a tape short of the rebuild; no rule for a
  play never heard, caught by the second shot reported on no frame; the native hold with no check of a short tape, the
  native wait to the scripted end and the tape's bound inverted, each caught live; the hitch ignored, caught by its
  guard; and `--hitch` taking 0, 1,001, a second number or another flag, each caught by its refusal;
- **caught once its case was sharpened:** the native hold over the scripted scene's frames, missed while the crafted
  frame was at 144,100, inside the block of 256 frames the hold compares to 144,127, and caught with it at 144,200;
- **shown equivalent:** the play never heard looking from its own cue, whose start is none, being why it looks;
  looking past the plays made before its update, since the one that stole it was made before that update and starts
  in it, so the first start found is always of its update, and that check was taken out; and taking the very next
  play's start even when none, which the next update finds again, so it lands an update later and the same;
- **of the checks themselves:** the crafted hold skipped, and the late scene's sound past the scripted scene left
  unread. No run notices a check taken out, as none notices a case deleted.

**4 mutations of the web run, all caught** (`mw.json`, `sfx live` by `kama run` on the isolated route at release in
Chrome for Testing, with each mutation's own arguments, each file restored byte for byte): the hold over the scripted
scene's frames, a crafted render the scripted scene's length, the read ended at the scripted scene's end, and the
hitch ignored.

### A hitched run held to its hitch (AUD-30's step 7, CI's macOS job on `df61a08`, 2026-12-19)

**22 mutations, 21 caught and one of the checks themselves** (`.scratch/aud30-hitch/mn.json` and `mw.json`, by its
`run.py` and `web.py`: the example built natively in debug, `sfx live` and `live --hitch 200` held to the gate's
patterns; the web's by `kama run` on the isolated route at release in Chrome for Testing, hitched; each file restored
byte for byte). Two sharpenings before the last run answered three mutations its first run missed: the hiccup of
199 ms put at the first gap and at the last in two cases, where one case with both missed a guard skipping either end;
and the run's summary handed back by the guard and printed by the scene alone, where a crafted run's line had passed
the gate's pattern for the live run's.
- **caught by the crafted runs:** the guard's empty run let through to its first gap, by a trap; the hitch read in µs;
  a gap of exactly the hitch refused, and one a ms short taken; the first gap skipped, and the last; a play exactly its
  step late refused, and one a quantum inside its step taken; no step; lateness counted from the made-at playhead; the
  first play skipped, and the last;
- **caught live, natively:** no frame recorded; the hitch ignored; and by the gate's pattern, the guard not called, the
  scene's guard skipped, its summary left empty, and its summary not printed;
- **caught live, on the web:** every tick recorded, the hitch ignored, and, by the gate's pattern, the guard not called;
- **of the checks themselves:** the made-at playhead recorded as the cue's scripted frame, which leaves the guard
  holding each play's lead alone. Every correct run passes either way, since a cue is made only once the playhead has
  passed it, so no run notices it, as none notices a check taken out.

### A source's playhead (AUD-49's step 1, decision 113, 2026-12-19)

**19 mutations, all caught, 17 as the cases were first written** (the session's runner built the
package's tests natively in debug for each, named the cases that failed, and restored each file byte for byte, its hash
checked). Three cases were written for the mutations they answer and seen red through them: a slot taken again (a make
leaving its slot's playback), an end overshot at a rate of 1.5 (no ceiling at the buffer's end) and a voice's slot
serving the next play (a voice freed reading its slot's). Two sharpenings answered the two the first run missed: the
read on both routes now wraps a loop, so a playhead that moves back is posted (the far side posting a playhead only when
its bits grow), and the first source in the taken slot is held three quanta, so every copy of the snapshot names it with
its playhead (the row read whatever node it names; the copy read before held a slot never used, its playhead none).
- **the audio side:** no playhead staged; a source not placed publishing its position; the listener's row read past
  the slots' storage; a make leaving its slot's playback; every row staged with 0; the next slot's playhead staged;
- **the row:** none staged as 0 where it is a NaN; the row's make dropping its playhead;
- **the page route:** the far side's post blind to the playhead, and posting it only when its bits grow;
- **the program side:** the row read whatever node it names; a NaN read as a playhead; no floor at the buffer's start,
  and no ceiling at its end; seconds at the context's rate; the row after the node's read; a source reading none;
- **the mixer:** a voice freed reading its slot's; a voice reading none.

### A source's pause (AUD-49's step 2, decision 113, 2026-12-19)

**36 mutations: 34 caught, 28 as the cases were first written, and 2 shown equivalent** (the session's runner built the
package's tests natively in debug for each, on a copy of the tree, named the cases that failed, and restored each file
byte for byte, its hash checked; the 36 then ran again against the cases as they stand, each caught as before). Five
sharpenings answered the six the first run missed. A call made now takes a ramp over and replaces it alike, so a resume
called ahead now lands on a pause's fade under way (a call on a ramp under way replacing it). A pause now over 256 and a
later one land together (a ramp due at the quantum taken over), and the resume is called as the pause's fade ends (one
ending there taken over). The held start begins between frames, and its resume is called before it, so its dropped
fraction is seen (no steady quantum before a ramp, and no quantum held whole). And each command is said with its fade
and without (a pause said as a stop). The late pause was given a fade as well, so a late call placed at its own frame
fails its own case too.
- **the ramp:** the level before a ramp always 1; its target swapped; its end a frame late; a ramp from 1 whatever its
  level; a ramp a frame ahead;
- **the render:** no steady quantum before a ramp; a quantum steady when the ramp starts inside it, and from the ramp's
  start; no quantum held whole; every quantum open; a held frame read; no level applied; the level a frame ahead;
- **held for good:** held though resumed, and a frame late; a released source held for good never ending; a held source
  ending, released or not;
- **a call landing:** no take-over; a ramp due at the quantum, and one ending at it, taken over; the level held before
  not kept; a pause resuming and a resume pausing; a late call not counted, and placed at its own frame; the take-over's
  level read at its frame; a made source starting held;
- **the program side and the page route:** a pause sent as a resume; a resume sent as a pause, by the state and by the
  node's hold; the far side refusing a pause; a pause said as a stop, and its fade said as none; a source's pause
  unrouted, and its resume a pause;
- **shown equivalent:** no quantum open, every frame then multiplied by exactly 1, which leaves it bit for bit; and a
  made source's level before its first ramp 0, which no frame reads, its ramp at frame 0 and of none.

### A voice's pause, and a pause's held frames left out once a quantum (AUD-49's step 3, decision 113, 2026-12-19)

**25 mutations: 25 caught, 22 as the cases were first written** (the same runner, on a copy of the tree). The three
others were caught by parts written for them before the run: a pause and a resume refused with the backlog full
leaving the voice weighed as before, a voice freed at its end whose slot serves another, and a voice paused before its
start weighed silent. The held frames left out once a quantum replace step 2's test of each frame, which CI's Linux job
counted 1.17 % over the loop's record on `ae9a835`. Step 2's cases hold them, and its mutation "a held frame read" has
no code left to mutate: the nine here of the frames left out take its place.
- **the mixer's weighing:** a paused voice weighed as set; every voice weighed silent but a paused one; a voice paused
  before its start weighed as set;
- **a voice's call:** a started voice's source never told; a voice not started told as one started; a pause sent as a
  resume, and a resume as a pause; a pause cut, its fade 0, and a resume; a refused call marking the voice all the
  same; a voice never marked, and marked paused whatever the call; a voice paused before its start started all the
  same; the mixer's pause a resume, and its resume a pause; a voice gone reached through its slot;
- **the frames left out:** a pause from a level above 0 held from before its ramp; a resume's first frame read; an
  instant resume's first frame held; a pause of a held source holding nothing before its ramp; a pause never held at
  its end, or held a frame after its fade; a held run at a quantum's start read, and one at its end; the frames left out
  only of a quantum open.

### A source that starts again (AUD-50's step 1, decision 115, 2026-12-19)

**27 mutations: 22 caught, 21 as the cases were first written, and 5 shown equivalent** (the same runner, on a copy of
the tree, each file restored byte for byte after each). One more case came before the run, from reading the audio
side's gates for it: the step's first engine took a start of any ended source and cleared its end, stop and fade in the
start, so a start forged with no cue since, which no call sends, replayed the last start's playback. The cue now makes
an ended source anew, the start's rule is a first start's again, and the case holds a start forged while a source plays
and one forged after its end with no cue refused and counted, seen red against the first engine. The slot taken again's
case was sharpened for the one the run missed, a row taken again keeping its count of starts: its second source is now
started and reads its own playhead, each side counting from none again. One mutation kama would not build, a local
named as the arm's binding of the kind (KAMA_GAPS.md KAUD-23), was written again with another name, and caught.
- **the audio side's cue:** an ended source never made anew; the last start's frame, its end, its stop and its fade's
  first frame kept; a cue of an ended source refused; a cue not counted;
- **the audio side's start:** one of an ended source taken with no cue; one of a started source taken;
- **the snapshot:** the row staged with no start; a slot made keeping its count of cues;
- **the page route:** the far side posting a row only when its playhead moved;
- **the program side:** a position read from any start's row; a set refused once a buffer is set, and refused once it
  ended; a start again refused, and a start while it plays taken; its end kept at a start, and its last start's frame;
  a start not counted; a start's report clearing the count; a row taken again keeping its count.
- **Five are equivalent:**
  - every cue making its source anew: a first cue lands only on a source unstarted, with no end, no stop and no fade,
    since a stop before a start is refused on both sides, so the node made anew is the node it replaces;
  - the last fade's frames kept, and its level: every read of them is behind its first frame's `>= 0`, which the cue
    clears, and every fade that sets that frame sets both;
  - the node made anew dropping its release: no cue lands on a released source, since the release comes after the
    last handle's every call in the backlog's order;
  - a cue taken while its source plays: no call sends one, the program side's gate sending a cue only with a start of
    a source unstarted or ended and read, and no seam forges one; as a stop's audio-side refusals no call can send
    (§ A source's stop and its end).

### The order kept between quanta (AUD-30's second part, step 2's first part, decision 117, 2026-12-20)

**29 mutations of the kept order (`src/graph/engine.kama`): 28 caught, 27 by a case and one by a hang, and one shown
equivalent** (`.scratch/`'s runner, the tests natively in debug, the engine restored byte for byte after each; kama
refused none). Six of the seven `order` cases were seen red against the whole search in every changed quantum, the
random graphs' case green there as the rule it holds the kept order to, and the cut from all's case, written after the
build, proved by the mutations of its rule. Before the run, the build's one defect came from the bus cases and was
fixed test-first: a slot no search had reached kept the tests' poisoned marks, so the order read a node just made as
already found and moved nothing; the random graphs' case was sharpened for it, its later gains made after the first
quantum on the poisoning allocator, and turns red without the make's clearing of its slot's mark. Two steps of the
first build were redundant and are gone: `keep` refusing a node connected to itself, which its own search reaches as a
cycle, and its clearing of the nodes found when it finds a cycle, which the whole search it hands to does.
- **a make:** its slot's mark left as drawn; the whole search made due; its slot's muting left;
- **a connection:** the order left as it was; `keep` run while a whole search is due, which reads places no node has
  (caught by a hang, in the 2 s loop rendered whole);
- **a cut and a cut from all:** never searching while a node is muted; searching always;
- **the walk's frees:** a muted node's free searching nothing; every free searching; the order never closed up;
- **the whole search:** its muted count never reset; never counted; no node's place set;
- **`keep`:** run while a node is muted; a connection that fits moved; its search unbounded by the feeder's place; no
  cycle found; the nodes found and the rest swapped; the found nodes' marks left set; no found node placed; none of the
  rest placed;
- **`compact`:** no node placed; its length kept; every node kept, freed or not;
- **`append`:** no place set; its length kept.
- **One is equivalent:** a make appended while a whole search is due, which that search overwrites; it cannot overrun
  the order, since the order holds at most the nodes not muted at the last search and a quantum makes nodes only in
  slots then free.

### A voice in one node (AUD-30's second part, step 2's second part, decisions 118 and 119, 2026-12-20)

**65 mutations of the voice node, all caught, two after the cases were sharpened for them** (`.scratch/`'s runner, the
tests natively in debug, each file restored byte for byte; kama refused none). The six render cases were seen red
against a voice rendered as a bare buffer source; the three of its make and calls were green on their first run and
are proved here. Two survived the first run, and the cases were sharpened for them:
- a blend above 1 left unclamped, which no steady blend reaches, since a blend held at 1 or more is placed whole,
  caught once a ramp from −2 to 3 crosses it;
- a blended quantum's fold not counted, caught once a voice's calls, end and counts at a blend between are held to the
  placed chain's.

Three changes came after the first run, each to cost: the fade moved into the sources' arms; the playback rendered at
one place for both kinds, where the render had it before; and a blend held at 0 checked before the place is read.
Their 19 mutations are counted here, and the 14 of the first runs on code they rewrote were each caught there too.
- **its render:** a voice never levelled nor placed, not played, or not levelled; a buffer source played nothing, or
  levelled as a voice; a played source's fade dropped, a voice's after its place, and a constant's; an ended playback
  rendered;
- **its level and place:** no level; its level read from its blend; its place read a parameter on; a blend held at 0
  placed; a blend's start read as 1; its steadiness unread;
- **the panner's law, shared:** a blend held between placed whole; a block wider than stereo not mixed down, the mix
  down overwriting or its first unweighted;
- **the blend:** swapped; worked in the voice's own channels; the unpanned or the placed not mixed to the speakers; a
  ramped blend or a moving place held at its first; a blended input not mixed down, `mixedTo` keeping its last, a
  stereo input read as mono; a blended fold not halved, nor counted; a placed frame with no distance; the block's
  channels kept; a blend above 1 or below 0 unclamped;
- **the parameters' read:** past its count; walking to no row; always whole; whole by its first;
- **its kind:** no buffer played; no source; its parameters one short; its level 0 and its blend 1 at its make; its
  place's defaults unshifted; its rate its detune;
- **its make and calls:** a make counting no level or no blend; sending no level or no blend; placing from 0; taking a
  loop point not finite or a panner's refusal; setting no loop; its blend's range to 2; its positionY its Z, its
  orientationZ its Y; its refDistance set at a panner's; its gain its blend; its setLoopEnd setting its start; its
  options' blend 1 and gain 0 by default;
- **`AudioParam`'s range:** a copy losing it; its floor unset;
- **the placing shared with the panner:** the panning model read at a panner's place; the make's `refDistance` sent to
  a panner's.

### A parameter with nothing scheduled, kept at the quantum's end (2026-12-20)

**Three mutations of the quantum's end for a parameter with an empty timeline (`src/graph/automation.kama`'s
`endQuantum`): two caught and one shown equivalent** (`.scratch/`'s runner, the tests natively in debug, the file
restored byte for byte; kama refused none). It changes no value, so no case could be red before it: it is held by
every case that reads a parameter, and its own case is its cost, counted under cachegrind.
- **caught:** every parameter kept as it is, scheduled or not (45 cases); its value at the quantum's first frame not
  kept as `[[current value]]` (9);
- **equivalent:** its frame not kept, since nothing reads `snapshotAt`; the fast path never taken is equivalent too, by
  construction, the walk answering the held value for an empty timeline, and was not run.

### The work that follows what changed (AUD-30's second part, step 2's part 3a, decision 120, 2026-12-20)

**82 mutations of the four lists, the far side's post, the links' bounds and the triple buffer's named copy: 78
caught, six of them by a hang, and four shown equivalent, two of those removed with their code** (`.scratch/`'s
runner, the tests natively in debug in four worktrees at once, each file restored byte for byte; kama refused none).
Four of the `rest` cases were seen red by their counts against the walks over every node held; the rest of what the
lists do is held to those walks by the oracle on random graphs, and proved here.
- **The first five, run on `43e7e46`,** found a cancel's and a hold's wake redundant: neither changes a parameter at
  rest, which has at most one event, whose value it holds, so the two wakes are gone (`d96c3be`) and their two
  mutations are counted equivalent. They also left an assign that wakes nothing uncaught, so the random case now
  sets a voice's and a panner's attributes; and three cases were added for what they showed unheld: the paused
  source's rows, the forged feed into a source at rest, and a chunk chained in a later quantum.
- **The 80 run on `d96c3be`:** 71 caught as its cases stood. Seven more were caught once the cases were sharpened for
  them, each sharpened case green on `d96c3be` first:
  - an owner changed in the copy's own quantum staged into it again, by two gains set two quanta apart;
  - a playback's buffer not compared, and its starts not compared, by a start with no buffer and the buffer set on
    it then, each before its start's time, so no playhead moves to change the rows instead; a cue of a source that
    has a buffer is seen through the buffer, which the cue clears and places again, so it never needed the starts;
  - a render changing its rows though its playhead stays, by a source playing at a rate of 0, since a paused source
    returns before its playback is kept;
  - a source at rest passed though fed, which is heard the same where the fed source's render changes nothing, by
    the count of nodes rendered and by a voice fed, whose level is its render's;
  - the far side's post walking every owner after the first changed, by its count in the quantum one gain's set
    lands in;
  - the links' bound a chunk lower, by the largest pool the links name going on to ask for its memory.
- **The parameters with something to do** (`src/graph/automation.kama`, 18): a reset, an assign and an event added
  waking nothing; a wake listing a parameter listed already (a hang, the list a ring); a parameter never leaving, or
  leaving at its first quantum's end; one leaving taking the list's head, or staying marked listed; `rests` taking a
  parameter with no event as never at rest, one with events to come as at rest, an event not yet begun as passed, an
  event at the quantum's first frame as not, a target as at rest, and a ramp's end, a curve's end and a set each as
  never; and the two wakes removed.
- **The quantum's end over the list** (`src/graph/engine.kama`, 5): a parameter's end changing no owner's rows, or
  its own row's number as an owner, or its owner's whatever its value; the one before kept though it left; a chunk's
  row read as its own owner.
- **The owners by last change** (22): a copy's quantum never kept, every copy read as the first, a copy's quantum
  kept as the first's; the first owner, or a later one, changed at the copy's quantum staged again; only the latest
  staged; the walk never stopping at the copy's quantum; a quantum not counted; an owner listed again without
  leaving, the head leaving keeping the list's head, one leaving keeping the later one's link to it (each a hang);
  the head's sooner link not kept; an owner holding no node listed by a change; a change never listing its owner
  again; one leaving staying marked listed; a freed node staying listed; a node made not listed; a chunk chained
  changing no owner's rows, or keeping its last owner; the listener not listed at the make, or its chunks naming no
  owner. **Equivalent:** an owner changed twice in a quantum listed again, which moves it to the head of that
  quantum's owners, where the list's order by quantum is the same.
- **A playback's rows** (6): a playback kept changing no rows; its buffer, or its starts, not compared; a render's
  playhead changing no rows, or changing them though it stays. **Equivalent:** its position not compared where it is
  kept, since nothing keeps a playback moved alone: a cue counts a start, an attach sets a buffer, and a render's own
  move is compared in the render. The comparison stays, the keep's rule whole for a command that moves a playhead.
- **The render's pass** (9): every node rendered; a source at rest passed though fed; every silent node passed; a
  node kept keeping its mark; a node made not at rest, or at rest whatever its kind; an ended source, or one not
  started, not at rest; any node not started at rest.
- **The update's list** (`src/graph/graph.kama`, 13): a call scheduled, or waiting, listing nothing; a call
  scheduled dropping nothing passed; a parameter never leaving, or leaving at its first update; one leaving taking
  the list's head, or staying marked busy; the one before kept though it left, and a busy parameter listed again
  (each a hang); a call waiting idle; one event not idle; events to drop idle; events past 31 bits asked for.
- **The far side's post** (`src/graph/far.kama`, 5): the post's quantum never kept, or kept a quantum on or back; the
  walk from the first owner, or of every owner after the first, whatever changed.
- **The links' bounds** (`src/graph/chains.kama`, 2): parameters past 31 bits asked for; refused a chunk early.
- **The named copy** (`src/rt/triple.kama`, 2): the writer's copy always named 0; the reader's named.

### `examples/sfx`'s live web run on one tape (AUD-30's second part, step 2, 2026-12-20)

The run's reader was written twice while the mixer's pool was built. First it put every quantum the recorder posts on
one tape (`ed7a6f6`), CI's macOS job on `436ec09` having failed on a silence that fell between two of the analyser's
windows. Then its recorder counted its own frames and the run ended on its tape (`c382839`), which its first mutations
and a failed run asked for. Each was proved in Chrome for Testing on the isolated route in debug, `sfx live` run plain,
then with `--hitch 1000` where the plain run passed, both passing unmutated first (`.scratch/`'s runner, one worktree,
each file restored byte for byte; kama refused none).

**26 mutations on `ed7a6f6`: 16 caught, 10 not.** What the ten showed is what `c382839` changed:
- **the run's end was a clock's.** A mark set a second early, or at 0, a tape held before its mark, and one run read a
  tick all passed, the tape long past the scene by then. The run now ends on its tape, the frames it needs counted
  from the rebuild, and reads no clock;
- **the first sound was sought on the left alone,** in the render and on the tape, and sound after the render's last
  frame was held: the scene's first sound is on both channels, and nothing sounds after its last. The crafted render
  now begins on the right alone, and a crafted tape has sound in the last frame held;
- **each run was placed by the worklet's `currentFrame`:** a run read past a gap and a frame a quantum off passed.
  One real run of 12 then failed on a frame a quantum behind, which is Chromium's own (§ `examples/sfx`): the tape is
  now placed by the recorder's count, and by nothing of the context's;
- **the cues not waiting for the recorder's first quantum** passed, and still do (below).

**42 mutations on `c382839`: 38 caught on the pass, one by a trap,** a quantum past the tape's end taken.
- **The tape** (7): a quantum that repeats frames or skips them taken; one ending at the tape's end refused, one past
  it taken; either channel the other's; the tape a frame short a quantum.
- **The first sound and the frames needed** (6): sound sought on one channel alone, either; the frames needed said of
  a silent tape, without the 4,096 after the scene, or not placed by the render's first sound or by the tape's.
- **The hold** (10): a tape begun at the first sound, one a frame short, and one ending at the scene's last frame
  held; one of exactly the frames needed refused; the first frame with sound not held; the left alone held, the
  tape's left read for both, the right held to the render's left; sound after the render's last frame held; a frame
  that differs held.
- **The rebuild** (2): either channel the other's.
- **The run** (5 of 7): the scene rebuilt before every play started; the tape held as soon as the scene is rebuilt, a
  second early, or without the frames after the scene; one quantum read a tick.
- **The recorder and the read** (8 of 10): a quantum dropped; a quantum passed by, or posted twice, its count
  unbroken, each caught by the hold alone, on the frame where the tape leaves the render; its count never moving, or
  never written; its right channel its left; the read copying the left to both; the newest quantum read first.
- **Caught on 5 of 8 further runs:** the tape held a quantum early, by the hold's own count, whenever a tick's read
  ends in the quantum before the frames needed. The hold refuses a tape a frame short by itself, as its crafted tape
  shows, so an early hold can fail a run and never pass one.
- **Not caught, three, each a guard against a race no run here loses:** the cues made before the recorder is on, the
  cues not waiting for the recorder's first quantum, and the recorder made with no output. Without either of the
  first two a tape can begin after the scene's first sound, and without the third Chromium can pass the recorder by
  for a quantum, its count unbroken. The hold fails on each, as the crafted tape begun at the first sound and the
  recorder that passes a quantum by show: a guard here keeps a run from failing, and none can make one pass.

### The mixer's voice nodes (AUD-30's second part, step 2's part 3b, decisions 119 and 121, 2026-12-21)

**80 mutations of the pool on `75d0ce8`: 64 caught, 16 not. Then 80 on `4afb0c3`, its code and its cases sharpened
for them: 76 caught, three shown equivalent and one a cost alone** (`.scratch/`'s runner, the tests natively in debug
in three worktrees at once, each file restored byte for byte; kama refused none). The 13 `pool` cases and the three
`order` cases of a start's place were green on their first run, the pool held to the lower tier's by its random case,
and proved here.
- **What the 16 showed, and what changed** (`4afb0c3`):
  - **state no start reaches, removed.** A voice node counted free with a voice on it, a voice that takes no node, and
    a voice given a node again all passed: a voice is given its node and started on it in one step, and the update
    that reads its node's end frees it first, so a node at rest has no voice on it. The node's record of its voice is
    gone, with the check for a voice already on one;
  - **a count kept in step, now a flag.** A node rewired still counted wired into a dropped bus cost a walk of the
    nodes an update and nothing heard. The count is a flag, set at such a bus's drop and cleared by the walk that
    leaves no node wired into one. Folding that walk into the update's own was counted before it was kept: 325,478
    more instructions a second of sfx's audio, 1.8 %, a check a voice node an update, so the walk stays behind the
    flag, at 175 more;
  - **one place for a cut.** A node cut and not named wired into none passed twice: at the update's cut from a
    dropped bus, where it is cut again to no effect, and at a play's, where the name matters only when the connection
    that follows is refused. A cut names its node in one place now, and a case holds both refusals;
  - **cases written,** each green on the code as it stood and red against its mutation:
    - a play taking another bus's node before its own bus's, or before a dropped bus's, and a drop marking every
      node, by the room each start takes in the backlog (`pool`: a play takes the voice node wired into its bus);
    - a play refused at its node's cut, or between the cut and the connection (`pool`: a play refused at its node's
      cut);
    - the maximum distance sent not kept, by a fifth play on the one node, its maximum the default again;
    - a voice set where its play was made, and one not keeping where its node was set, by an emitter moved before
      the update that starts its voice, then back (`emitters`: a voice starts where its emitter is);
    - a start keeping its node's newest connection alone, by a buffer source into three nodes (`order`: a buffer
      source into several nodes).
- **Caught on `4afb0c3`** (76):
  - **a voice node's state** (6): a node playing counted free; a start not marking its node playing; a node never
    at rest, or at rest before its end is read; a wire not keeping the level it feeds, a cut keeping it;
  - **what a play sets** (25): its buffer never set; its level, its pitch and its blend each sent though the node
    holds it, never sent, or sent and not kept; a placed play's blend 0, an unplaced one's 1; an unplaced play
    setting a place; the distance model, the reference distance, the maximum distance and the rolloff each never
    sent or sent and not kept, the model sent though the node holds it; a coordinate of its place not set, or
    another's;
  - **the voice's row** (4): set where its play was made; not keeping where its node was set, which node it is
    on, or its bus's serial;
  - **the make** (5): a `fadeCapacity` below 0 taken; no node for the fades, or one more than declared; a node made
    not recorded as wired into the master, or not connected;
  - **the update's nodes** (5 of 6): the nodes never settled; a dropped bus's never cut; one still fading cut; one at
    rest cut from a bus still held; the walk's flag cleared with a node still wired into a dropped bus;
  - **the node a play takes** (4 of 5): its own bus's not preferred; one wired into none not preferred to another
    bus's; another bus's before a dropped bus's; one not free taken;
  - **its wiring** (8): a node wired elsewhere not cut, or rewired though it feeds the play's bus; a cut not naming
    its node wired into none, a refused cut naming it so, a cut that cuts nothing; a wire not named; a voice with no
    node free freed; a started voice's node not marked playing;
  - **the starts' order** (4) **and a stop** (1): a voice paused before its start started; the least important
    first; the first found, whatever its importance; one start an update; a voice not yet started faded at its stop;
  - **the buses' names** (5): every bus one serial; a dropped bus's nodes not marked, or its drop not flagged; every
    node marked at a drop; a wire not recorded;
  - **a start's place in the order** (9 of 11): a start taking no place, or one while a node is muted; the node
    keeping its place; the nodes closing up keeping their marks, or the node its own; its connections not kept, the
    newest alone kept, one left unkept, or kept newest first.
- **Equivalent** (3): the last node at rest wired into none taken, not the first, every voice node alike and a
  node's place in a sum its start's; a start taking its place while the whole search is due, and its keeps going on
  once one is, since that search rebuilds the order from the graph alone, and since nothing connects into a node that
  plays a buffer, so no keep from one closes a cycle.
- **A cost alone** (1): the walk's flag left set, a walk of the voice nodes at every update after a bus's first drop,
  nothing heard or sent.

### The real-output leg reading on until a callback is on time (AUD-29, decision 122, 2026-12-21)

**25 mutations of the readings' rule and the loop on `5efb0fa`: 23 caught, two not. Then four of the leg's own reader on
`06def42`, the case sharpened for those two: three caught, one not** (`.scratch/`'s runner, the tests natively in debug
in two worktrees at once, each file restored byte for byte; kama refused none). The case of the readings' rule was red
first on decision 87's rule, and was proved here with the loop and the reader it reaches.
- **Caught** (26):
  - **when it reads on** (9): the first readings 20 or 22; reading on where the longest is not held; never reading
    on; 220 or 222 at most; reading on with the longest at the bound, within 0.4 ms of it, or past it too long;
  - **what it keeps** (7): the first 20 sorted, or sorted the other way; the longest the newest reading, or the least;
    a reading counted twice; the median the 12th, the shortest the 2nd;
  - **the bound** (5): the open's less 0.5 ms refused, or more 0.5 ms; one side alone held, or the other; a refusal
    naming 21 readings whatever it took;
  - **the loop** (2): reading 21 alone, whatever the rule says; taking a reading a nanosecond short;
  - **the leg's own reader** (3 of 4): reading on nowhere, and reading none apart, both on `5efb0fa` the leg's own
    arguments at its call, which only a late real output reaches, and on `06def42` caught once the case called
    `legLatency` itself; and the 10 ms between readings only before the second.
- **Not caught** (1): readings 9 ms apart, not 10. The case holds 22 readings to 220 ms at least by kama's clock, and
  sleep's overrun on this Mac covers 22 ms in 22. Readings 9 ms apart are still each a callback apart at CI's period of
  128 frames, 2.7 ms, and at the 384 frames, 8 ms, of Linux's output.

### A start and an end that cost what they change (AUD-53, 2026-12-21)

**9 mutations of its first part on `7589af0`: 9 caught** (`.scratch/`'s runner, the tests natively in debug in a
worktree, each file restored byte for byte; kama refused none). Of the three `walk` cases, the first and the third
were red against an end that walked whether or not its source was released; the second, a released source's end
walking in the quantum after, was green on its first run and proved here.
- **Caught** (9):
  - **a constant source's end** (3): the walk due at every end, at none, or at a held source's alone;
  - **a buffer source's end** (3): the same three;
  - **the count of rows walked** (3): never set; not reset each quantum; the seam's fourth answer the render's count.

**38 mutations of its second part on `fa93dd8`: 33 caught, two of them by a hang. Then 13 on `a9358fd`, the count and
the oracle sharpened for three of the five not caught, and 9 on `953f858` proving the oracle's checks: every walk
mutation caught, and the oracle's checks each proved by one it alone catches** (`.scratch/`'s runner, the tests natively
in debug in a worktree, each file restored byte for byte; kama refused none). Of the five `walk` cases, three were red
against the walk over every row, and the random case, which holds the walk to that walk, green on it.
- **Caught on `fa93dd8`** (33):
  - **the marks cleared** (3): a listed node's reached mark not cleared, or its count of inputs from released nodes;
    every listed node's but the last;
  - **the inputs from released nodes counted** (3 of 4): never; not along the last listed node's outputs; along each
    node's first output alone;
  - **the seeds** (7): a node fed from outside not one; a source that can sound not one; one with as many inputs as come
    from released nodes taken; one with a single input from outside not; a seed not marked reached, or not pushed; the
    last listed never one;
  - **the following** (4 of 5): never; a reached node followed again, by a hang; a reached node not pushed; a node's
    first output alone followed;
  - **the frees** (4): the oracle's mark of a free never set; the node moved into a freed one's place not looked at; a
    reached node freed and an unreached kept; the count every row;
  - **the list** (5 of 7): a release not listed; a listed node's place not recorded; the list's count not raised, or not
    lowered, by a hang; the moved node's place not updated;
  - **the input counts** (5): a connection not counted in; a cut not counted out; a freed node's outputs not counted
    out; not zeroed at the make; a count landing in the slot after;
  - **the oracle** (2 of 3): its comparison reversed; its marks of the frees not cleared.
- **Not caught on `fa93dd8`, and what changed** (5):
  - **equivalent** (1): the inputs from released nodes counted into held nodes too, whose count is cleared at their
    release before anything reads it;
  - **the walk following into nodes the program holds** (3): the condition dropped, a freed node still marked listed,
    every row marked listed at the make. Nothing else is freed, but it is the work the part took away. The walk's count
    now takes each node it reaches along an output too (`releasedEndWalks`' first walk 3; `releasedAlone`'s fed gain
    feeds the destination, which the walk must not follow into), and the oracle holds each row marked listed to the one
    at its place in the list (`a9358fd`): all three caught on it;
  - **the oracle's count of disagreements never raised** (1): the oracle blind, which only a wrong walk shows; its
    sight is proved below.
- **On `a9358fd`** (13, 8 caught): the three above; the count every row; the count not raised along an output, or
  raised twice; the whole walk never run; the oracle said not built. Not caught, four of the oracle's own checks, which
  a right walk never trips, and the walks never compared, which ran the random case with no oracle: its count is now -1
  until the first comparison, so the case fails (`953f858`), caught on it.
- **The oracle's checks proved** (`953f858`), each by a walk mutation caught with the check and missed without it:
  the comparison of the frees by a reached node not pushed; the row check by a freed node still marked listed, which
  each of its two clauses catches alone, so neither is proved apart. A check that the list's entries name rows marked
  so was dropped: a release listed twice, the mutation it was for, is caught by 28 cases without it.

**30 mutations of its third part on `ca8a3ad`: 28 caught, six of them by a hang or a trap; the two not caught each
caught once the cases were sharpened, and the oracle's three checks each proved alone** (`.scratch/`'s runner, the
tests natively in debug in a worktree, each file restored byte for byte; kama refused none). Of the `lookup` cases,
the first was red against the scan over the table; the random one, which holds the index to the table, was written
with the index.
- **Caught on `ca8a3ad`** (28):
  - **the hash** (4): the address unmultiplied, or times 2^40, each a lookup reading more than 16 places at 4,096
    buffers; a place one bit short, a shift of 64 at one bit, by a trap; a place one bit past the places;
  - **the lookup** (4): stopping at no id but an empty place, by a hang; at the first id; the places read one fewer;
    always none;
  - **the let-go's shift** (10): every id after moved back, or none; an id whose home is the hole kept, or one at its
    own home moved; a wrapped run read as unwrapped, and an unwrapped one as wrapped; the hole never cleared, by a hang;
    the hole not moved on; the let-go from the id's home, not its place; the run read from the place after next;
  - **the hold** (5): a held id never counted up; a new id not indexed; one written at its home over another; the id
    held not passed by a buffer's set, or by a start;
  - **the let-go** (2): never out of the index, and out of it after its samples go, each by a hang;
  - **the make** (3): places at least the buffers, by a hang, or four times them; the places not cleared, by a trap.
- **Not caught on `ca8a3ad`, and what changed** (2):
  - **a lookup that does not wrap at the end** (1): its place one table-length high, which the indexer reads wrapped,
    so a lookup still finds; but a let-go of an id stored past the end then reads the run after it as wrapped and
    leaves an id whose home is before it where it was, unreachable. The random case's 16 places never made that run.
    A case of its own now does (`lookup: a buffer whose id is stored past the index's end let go…`, with the seams
    `homeOf` and `indexPlaces`): two buffers whose lookups start at the last place and one at the first, held in that
    order, the second let go, the third found where it moved back. Caught by it alone;
  - **the places read unmasked** (1): a wrapped lookup's count below 1, which only the case at 8 and 4,096 buffers read,
    where no lookup wraps. The random case now runs at 2 buffers in 4 places and 3 in 8 as well as 6 in 16, and checks
    each start's count from 1 to the places: caught by it.
- **The oracle's three checks proved,** each with the other two switched off, by a mutation it catches alone: an id in
  the index whose slot holds nothing or another, by the let-go from the id's home, not its place, which leaves its id
  there; a held buffer not found at its id, by the shift moving none back; and as many ids as buffers held, by a new id
  written at its home over another.

**28 mutations of its fourth part on `df6f36e`: 25 caught, six of them by a hang or a trap alone; the three not caught
each caught once the cases were sharpened, and a fourth, caught first by chance, given a case of its own; the oracle's
five checks each proved alone** (`.scratch/`'s runner, the tests natively in debug in a worktree, each file restored
byte for byte; kama refused none). Of the `mixer rest` cases, the first was red against the walks over every slot and
node; the random one, which holds the lists to their tables, was written with the lists.
- **Caught on `df6f36e`** (25):
  - **the list** (10): a join's place one past, by a hang, or its count not raised; a leave of an index not listed, by
    a trap; the last listed not moved into the place left, by a hang, or its place not moved; the place left kept; the
    count not lowered, by a hang; the first place read as none, by a hang; no place cleared at the make, or the last;
  - **the update's walks** (5): a freed voice whose start it read kept listed; the voice moved into a freed one's place
    passed; a voice node at rest kept listed; the voice node moved into a resting one's place passed, by chance (below);
    a voice node listed never settled;
  - **the joins and leaves** (4): a freed voice with its start to read not listed; the voice kept live at its free; a
    play not listed live; a voice node started not listed busy;
  - **the walks over the lists** (4): the last listed passed by the emitters' walk, by the update's read of the ends, by
    the plays' rounds and by a steal's weighing;
  - **the rest** (2): a voice never started taken as waiting for its start; the voice nodes' list a place short, by a
    trap.
- **Not caught on `df6f36e`, and what changed** (3). Each needs an update that passes while a stopped voice's start is
  unread, and in the random case each update rendered before it read, so the update after a stop always read its
  start. The random case now suspends the render at its next quantum or resumes it as one of its steps, and
  `startsOfStopped` runs an update before its device plays:
  - **a listed index joined again** (1): a slot whose freed voice waits, played again and its voice stopped before
    either start is read, joins twice; caught by the random case;
  - **a freed voice the update left unread** (1): its start never read, its source held; caught by both;
  - **a freed voice with no start to read kept listed** (1): a slot listed, played again and its voice stopped before
    it started; caught by the random case.
- **The 28 again on the sharpened cases** (27 caught): the voice node moved into a resting one's place passed was not.
  Its first catch was seed 39's last update visiting 3, a voice whose handle the case had dropped still playing after
  the delay it made. What it does is leave that node busy for an update after its end is read, so that update's plays
  cannot take it. A case of its own now holds it (`pool: voice nodes whose ends one update reads are each free for the
  next update's plays`): two voices ending in one quantum in a mixer of two voice nodes, and the two plays after
  starting at 128, neither waiting. Caught by it alone.
- **The oracle's five checks proved,** each with the other four switched off and the `mixer rest` cases run first, by
  a mutation its own line reports: each list's members at their places, by a listed index joined again; its places
  naming their members, by a left index's place kept; the voices against the list of those held, by a voice kept live
  at its free; the freed voices against those with a start to read, by a freed voice with no start to read kept
  listed; and the voice nodes against those playing, by a voice node at rest kept listed.

### A live run replayed update for update (AUD-54, decision 124, 2026-12-21)

**13 mutations of the held flush on `e5db0e6`: 13 caught** (`.scratch/`'s runner, the tests natively in debug in a
worktree, each file restored byte for byte; kama refused none). Of the ten `hold` cases, nine were red against a stub
that took the hold and held nothing; the tenth, a hold at the frames rendered holding nothing, was green on its first
run and proved here.
- **Caught** (13):
  - **the engine's drain** (5): commands taken whatever the hold; taken a quantum past it; a hold at the clock holding;
    a hold reached and never kept; a hold reached and the drain going on past it;
  - **the command** (2): `heldTo` naming no frame; the command said as another;
  - **`holdAt`** (5): its frame rounded down; a hold at the frames rendered refused (the case green on its first run);
    a hold at the end taken; a hold with the backlog full taken; a time with no frame taken;
  - **`holdUntil`** (1): holding nothing.

**15 mutations of sfx's replay on `cad00d9`: 13 caught** (the same runner, `sfx offline` and `sfx live` natively in
debug; kama refused none). The crafted `--hitch 610` case was red against a stub that rendered an update every quantum,
and the steal rule's crafted plays against one that took every play.
- **Caught** (13):
  - **the steal rule** (3): its limit reached only past it; the lists compared unshifted; fewer left taken;
  - **the scene's record** (3): a steal recorded on the shots kept; a shot never listed as held; no update's playhead
    kept;
  - **the replay** (5): no update's calls held; no playhead stopped at; no update past the render's end passed over;
    a render started where the playhead did not move; the render never resumed;
  - **the choices compared** (2): a steal compared one way, caught by the record of no steal; a start compared one
    way, caught by the start recorded off its quantum.
- **Not caught, and what changed** (2):
  - **each update's playhead kept a quantum on** (1): a plain live run's choices never turn on an end inside one
    quantum, so its bits hold either way. A case of its own now holds the record (`recordHeld`), which catches it on
    `ee8154e`, as it catches a record whose starts are its updates' playheads, the native route's leads being 0;
  - **the scripted steals' check switched off** (1): dropped, as a mutation of a check, not of the code under it. The
    golden holds the same outcome, each shot stolen in the scripted scene still sounding, and the steal rule holds
    each steal as it is made.

### The worklet's first frame, from every quantum (AUD-52, decision 125, 2026-12-22)

The two `placed` cases, one a route (`web device: a first read of the worklet's currentFrame a quantum behind, …`
and its `web page:` twin), were red on the read-once code in both pinned browsers, debug, each "placed at 1048448,
-128 from the 1048576 its true reads put them at", every other case green. Each shadows the worklet's `currentFrame`
with a scripted clock, a module added before the device's own (`tests/js/page.js`'s `audiotests_shadow`): its first
read a quantum behind, the next eight true, and from the tenth two quanta behind. So reading once is a quantum off,
keeping the latest or the least is two, and only the greatest of every read is where the true reads put the frames.

**13 mutations of the placement: 13 caught** (`.scratch/aud52/mutate.py`, each the web device's or the page route's
leg in Chrome for Testing, debug, its baseline passed first, each file restored byte for byte; kama refused none).
Each was caught by its route's `placed` case; the five marked † turned a timestamp case red as well.
- **The worklet route** (7, `csrc/kama_audio_web.c`): read only at the first callback; the latest kept; the least
  kept; the frames rendered not subtracted †; never counted †; counted before the quantum's read; a start leaving the
  count its block held before † (caught because the allocator hands a device the block an earlier one gave back).
- **The page route** (6, `js/kama_audio_page.js` and the page's `page_event`): posted at the first quantum only; every
  read posted; the least posted; the frames rendered not subtracted †; never counted †; the page keeping the first it
  was told. Every read posted is caught because the page takes each post as it comes, so the rule that keeps the
  greatest is the processor's alone.

### A sound's loop (AUD-30's second part, step 3a, decision 126, 2026-12-22)

The five `sound-loop` cases (`tests/src/sound_loop_tests.kama`) were each red against a stub that kept the options and
answered them, refused no time and sent nothing to the voice node: a loopStart of NaN taken; the looping voices freed at
their buffers' ends; and the two stopped, freed before their stops landed.

**14 mutations of the loop: 14 caught** (`.scratch/aud30-step3/mutate.py`, the tests natively in debug, its baseline
passed first, each file restored byte for byte; kama refused none).
- **The sound** (6): no time refused; `loopEnd` not refused; `loopStart` not refused; `loop()` answering off;
  `loopStart()` answering the end; `loopEnd()` answering the start.
- **The play and its voice node** (8): a play never looping; looping from 0; looping to the buffer's end; a loop set
  only when on, the one case whose stub was red before its claim, caught by its one-shot looping on; `loopStart` never
  set; `loopEnd` never set; `loopStart` set to the end; and the loop set only where it does not differ.

### The virtual voices (AUD-30's second part, step 3b, decisions 116 and 126, 2026-12-22)

Ten of the nineteen `virtual-voices` cases (`tests/src/virtual_tests.kama`) were red against a stub that kept the count
and answered no voice virtual. The clock's step was written green, and eight more were written green for the mutations
a first run did not catch: the heap's order, a fade out refused, a node's level after a fade in, a waiting play
outranked, a comeback waiting for a node, a paused voice's place among the real voices, its pause heard only once the
clock moves, and a voice held at its buffer's first frame. The fade case was sharpened, its voice a buffer of 1 at a
gain of 0.5, so a fade in past its level is heard. The `pool` case of the frame's starts going on past a refusal was red
against the step's first draft, which stopped there. The cases decision 116 changed were rewritten to it, each with its
reason (§ Voices).

**42 mutations of the virtual voices: 41 caught and one shown equivalent** (`.scratch/aud30-step3b/mutate.py`, the
tests natively in debug, four copies at once, its baseline passed first, each file restored byte for byte). kama refused
one, a held clock never run on, as unreachable code, and it was recast as a condition always true. The first run caught
30; each of the 11 it missed was caught by a case written for it, and all 11 were run again on the whole suite.
- **The weighing** (3): no margin for a real voice; no threshold; the margin on the virtual voice.
- **The pauses** (6): a paused real voice not kept on its node; the paused voices kept not counted; a pause heard at
  once; a pause heard with the clock still; a paused voice leaving with its clock running; a virtual pause running on.
- **The clock** (11): without its step; its step without the buffer's rate; without its detune; no loop wrap; the loop
  wrapped from 0; the loop's end ignored; a virtual one-shot never ending; a waiting play not held; a held clock never
  run on; a voice leaving from its clock, not its playhead; and the walk freeing no virtual one-shot.
- **Coming back** (8): a start ignored in telling a play; never a fade in; a play faded in; the fade in from the level;
  the fade in to 1; the node's level left at 0 after a fade in; a comeback started at 0; a comeback with no node held.
- **The answers** (3): virtual before an update weighed it; a position before an update weighed it; and the first
  start's node taken by a comeback's, shown equivalent. A voice's first start is unread only while the render has not
  reached it, before the render starts, suspended or held (decision 124), and every start of it then lands in that one
  quantum, so a comeback's node answers the same frame.
- **The heap and the starts** (7): the heap keeping the less important; sifting up the wrong way; a right child
  ignored; the last dropped in place of the least; the starts not put in order; the starts least important first; a
  real voice started again.
- **Going virtual** (2): a real voice not chosen staying real; a fade out refused still leaving.
- **The count** (2): too few kept taken; the slots sized by the real voices.

### Each sound's return (AUD-30's second part, step 3b, decision 126, 2026-12-22)

Six of the nine `virtual-voices` cases of the return rules (`tests/src/virtual_tests.kama`) were red against a stub
whose every sound answered `Elapsed`. Two were written green, a play of `Kill` waiting for a node and a paused voice
whatever its rule, and one more for the mutation a first run did not catch: a voice of `FromStart` back at the very
next update, which no update between marks to come back from its start.

**17 mutations of the return rules: all 17 caught** (`.scratch/aud30-step3b/mutate-return.py`, the tests natively in
debug, four copies at once, its baseline passed first, each file restored byte for byte). kama refused one, a fade out
counted as none, whose arms were all literals (KAUD-28), and it was recast as the frame less itself. The first run
caught 15; the one it missed was caught by a case written for it, and both were run again on the whole suite.
- **The rule** (1): the rule never answered, every sound's `Elapsed`.
- **`FromStart`** (5): not marked as it goes virtual; not marked while virtual; a restart from its clock; the mark
  kept after its start; a restart faded in.
- **`Resume`** (3): its clock running on once it left; held where its fade began, not where it ends; running on while
  virtual.
- **The pauses** (3): the rule applied to a paused voice going virtual; to one virtual; a paused voice killed.
- **`Kill`** (3): never killing; killing a real voice alone; the place a killed voice left skipped in the walk.
- **The fade's frames** (2): counted as none; counted at 44.1 kHz, not the context's rate.

### The cooldown (AUD-30's second part, step 4a, decision 127, 2026-12-23)

Four of the six `cooldown` cases (`tests/src/cooldown_tests.kama`) were red against a stub that kept the option and
answered it but refused no play: a sound keeping its cooldown and refusing one out of range, a play inside it refused
and one at its end taken, a refusal changing nothing, and every copy sharing it. Two were written green, a play the
sound's limit refuses leaving the cooldown and the refusals checked before it, each proved below. `examples/sfx`'s bed's
second play with the first step was taken with a cooldown of 0, which `Scene.bedHeld` refuses.

**13 mutations of the cooldown: all 13 caught** (`.scratch/aud30-step4/mutate.py a`, on a worktree of `bbf749a`, the
tests natively in debug, four copies at once, its baseline passed first, each file restored byte for byte).
- **The rule** (3): a play at the cooldown's end refused; the first play refused; the cooldown weighed in frames as
  if they were seconds.
- **The last play taken** (3): never marked; its frame never kept; marked by a play the sound's limit then refuses.
- **The order** (2): checked before another mixer's refusal; after the pick, which draws.
- **Its range at the make** (3): none refused; a cooldown of 0 refused; an infinite one taken.
- **The clock and the reader** (2): weighed at 48 kHz, not the context's rate; the cooldown answered as none.

### Sound records (AUD-30's second part, step 4b, decision 127, 2026-12-23)

Six of the seven `sound-data` cases (`tests/src/sound_data_tests.kama`) were red against a stub whose `options()`
answered the defaults and whose `fromRecord` refused every record. The seventh, a record read from `{}` and one made in
code writing the defaults, was green on its first run, as std's `@generate` writes it, and is proved below by a default
changed and a field's wire name changed. `examples/sfx`'s offline run was red three ways with its built `sounds.json`
changed: the bed's cooldown 0, its second play taken; its gain 0.25, the golden's hash another; and a field it does not
know, the file refused by name.

**23 mutations of the record and `fromRecord`: all 23 caught** (`.scratch/aud30-step4/mutate.py b`, on a worktree of
`918e297`, the tests natively in debug, four copies at once, its baseline passed first, each file restored byte for
byte).
- **The record read into options** (7): its gain, cooldown, steal rule, distance model or loop end not read; its voice
  limit read as none; every option read as the defaults.
- **The wire** (5): the fade's default another; a variation's weight under another name; its weight 0 by default; its
  name not required; the bus under another name.
- **Made in code** (2): without its cooldown; a variation added of weight 1, whatever its weight.
- **The sound made** (3): each variation's weight ignored; the bus named ignored; the bus asked for when none is named.
- **The refusals** (6): a buffer not found answered as another error, and a bus not found; another mixer's bus taken;
  the values checked after the names; a variation's weight not checked; no variations taken, through the check `make`
  and `fromRecord` share.

### The stereo panner (AUD-30's second part, step 5a, decision 128, 2026-12-24)

Seven of the nine `stereo-panner` cases first written (`tests/src/stereo_panner_tests.kama`) were red against a stub
that made the node and passed its input through. Two were green with it: a pan not finite refused, which the stub
already checked, and a stereo panner nothing feeds, silent.

**31 mutations of the node, its kind, the law and the render: 30 caught, one shown equivalent**
(`.scratch/aud30-step5/mutate.py a`, on a copy of the tree with the golden all four legs printed, the tests natively in
debug, three copies at once, its baseline passed first, each file restored byte for byte).
- **The make** (2): a pan not finite taken; an infinite one taken.
- **The parameter** (4): its range from 0; its default 1; the make sending a pan of 0; its value at the make 0.
- **The kind** (5): its input unbounded; no parameter; its make described without its pan; named a panner; and a
  source, which no case saw at first, since a stereo panner renders the same either way, and the forged start, refused
  and counted, now sees.
- **The law** (12): no clamp above 1, or below −1; a mono input at the stereo left's x; a stereo left at the mono x; a
  stereo right at the left's x; a pan of 0 on the right; the stereo rule's sides reversed; sine and cosine swapped; a
  mono left at the right's gain; either stereo side dropping its own input; the gains rounded to float32, which the
  panner's golden catches first. The law's four shared with the panner were each first caught by the panner's cases.
- **The render** (7): the input passed through; every quantum steady; the cursor never advanced, which the golden's
  reference catches; a stereo input as mono; never folded; the fold not counted; the output keeping its input's
  channels.
- **One is equivalent:** a NaN pan kept, not taken as 0. No parameter computes a NaN: each value a call sets or
  schedules is finite, or refused, and the automation's formulas from finite values give none, as a voice's
  `spatialBlend` relies on.

### A make's options not finite (2026-12-24)

The three cases (`constant-source`, `buffer-source` and `voice-node`'s make) were red first against the makes as they
were, each failing at its first refusal, a NaN offset, a NaN playback rate and an infinite one. The rest of each case's
refusals, and the largest finite offset taken, are proved here.

**10 mutations of the checks: all 10 caught** (`.scratch/aud30-step5/mutate-b.py a`, on a copy of the tree, the tests
natively in debug, four copies at once, its baseline passed first, each file restored byte for byte).
- **What each make checks** (7): the constant taking any offset; a buffer source's playback rate, detune or loop start
  not checked, the last by the loop attributes' case; a voice's level, blend or playback not checked.
- **What finite is** (3): an infinity taken; a NaN taken; the largest finite float32 refused.

### The biquad filter, a node's state and its tail (AUD-30's second part, step 5b, decision 128, 2026-12-24)

Seven of the thirteen `biquad` cases first written (`tests/src/biquad_tests.kama`) were red against a stub that made the
node and passed its input through, and so was the golden. Six were green with it, each proved below: its options, an
option not finite, its state drawn and given back, and `getFrequencyResponse`, which the stub kept as built; a tail
ending in exact zeros, which a filter passing a one-frame impulse ends sooner; and a filter muted in a cycle and let go,
freed, which one passing its input never keeps. Of the five cases added for mutations not caught at first, four were red
against the stub; the forged make, refused at the audio side's apply, was green with it.

**68 mutations of the filter's math, its render, its state and the far side's: 66 caught, two shown equivalent**
(`.scratch/aud30-step5b/mutate.py a`, on copies of the tree, the tests natively in debug, four copies at once, its
baseline passed first, each file restored byte for byte). The first 60 caught 50. Of the ten missed, two were
equivalent; one changed a line no case could notice, a negative Q held as 0 where a Q at or below 0 already takes its
limit, so the line was taken out; and seven were caught once the cases were sharpened, five added and one changed, with
nine more mutations to prove them.
- **The coefficients** (14): the detune ignored; a lowpass's Q taken linear; a lowpass at Nyquist silent, a highpass at
  0 silent; a highpass's b1 positive; a lowshelf at Nyquist 1; a shelf's slope 2; a highshelf as the lowshelf; a
  peaking filter's alpha and A swapped; a notch, an allpass or a peaking filter at a Q of 0 passing; a bandpass at its
  edges passing; A at the gain over 20, not 40.
- **The ranges** (4): a gain, a frequency before its detune, or a detune unclamped, each caught by a value past its
  range, which no case set at first; and the computed frequency past Nyquist, equivalent (below).
- **The step and the response** (4): the step adding a1; the coefficients not normalized by a0; the phase reversed; a
  response past Nyquist computed.
- **The filter not run** (1): its input passed through, the stub above.
- **When the coefficients are computed** (9): every quantum steady; the detune, the Q or the gain steady whatever it
  does, caught once each parameter moves alone; the cache blind to the type, the Q, the gain or the frequency, the first
  three caught once each changes alone between quanta; the frequency not a float32's.
- **The cursors** (4): the frequency's, the detune's, the Q's or the gain's never advanced, the last three caught once
  an event of each ends inside a quantum.
- **The state in the render** (6): no denormal flush; a channel not rendered kept, caught once a stereo input shrinks
  to mono and grows again; a silent input read from its block; the steady quantum's state not kept; the state not
  cleared at the make; a make with no state taken, caught by a forged one.
- **The tail and the walk** (6): no tail; a tail never ringing; a tail's end making no walk due; a ringing tail unable to
  sound; a muted tail ringing on; a muted tail making no walk due, caught once the cycle's connects and the releases
  land in one update, where the walk runs before the cycle is found.
- **The channels out** (2): the channels rendered not kept; and the output keeping its input's channels, equivalent
  (below).
- **The state drawn** (6): none for a filter; a node's channels the declared alone; a state kept past its freeing; no
  room taken; drawn on the page route as well; sent without its state.
- **The far side** (6): drawing nothing; keeping a freed state; a refused make forgotten; its release staged as well;
  its freeing never posted; its state sized by one channel.
- **The node** (6): its Q never assigned; a gain not finite taken; its frequency's range unbounded; unequal lengths
  taken; a notch read as an allpass; the type set ignored.
- **Two are equivalent.** The computed frequency let past Nyquist: each type tests its edge at Nyquist before it uses
  the frequency, and answers the same past it. The output's channels left as the input's, not written: while the input
  sounds they are what the render read, and while it is silent nothing writes the block's channels, so they are still
  the last mix's, the channels the filter last rendered.

### A bus's effects (AUD-30's second part, step 5c, decision 129, 2026-12-24 and 25)

Twelve of the first thirteen `effects` cases (`tests/src/bus_effects_tests.kama`) were red against a stub whose add and
removal answered `Ok` and whose drop cut nothing. One was green with it: a filter's state kept through an add and a
removal elsewhere in the chain, which compares two renders of the mixer, each through the stub; it is proved below, by
an engine resetting a node's state at a new connection. The two fade cases were red before a voice's node held its bus.

**66 mutations of the chain, the graph's held room, the bus, the fade's hold and the engine: 65 caught, one shown
equivalent** (`.scratch/aud30-step5c/mutate.py a`, on copies of the tree, the tests natively in debug, four copies at
once, its baseline passed first, each file restored byte for byte). The first 62 caught 60. Of the two missed, one is
equivalent, and one was caught once a `pool` case was added, a start the graph refuses; ten were run again on the tree
as it stands, after a bus became one counted handle, four of them new.
- **The chain's refusals** (11): an index below 0, a source, the destination, its own start or end, another context's
  node or a removal of one, a node with no room in memory, a make taking a source as its end or ends of two contexts,
  and a node of no chain found at the end.
- **The chain's order** (10): an insert always appending, from the start, to the end, after the first always, or at 0
  after the first; a removal joining its `from` to the end or the start to its `to`, leaving its place, taking the
  place after the one named, or keeping the first.
- **The chain's counts and drop** (9): an insert or a removal not counted; the drop cutting nothing, with effects or
  none; the last effect's cut to the end left; its effects left marked; an insert holding two back or asking for none;
  a removal letting none go.
- **The graph's held room** (8): a send using it, every count using it, the room read without it; a make holding none
  back, asking room for its connect alone, past every connection, or connecting ends already connected; a send refused
  one short.
- **The graph's insert** (8): a node in a chain taken; no room asked for its cut; past every connection; no cut
  counted; its neighbours left connected; no cut sent; its node not marked; none held back.
- **The graph's removal** (5): no room asked; its hold not let go; its node left joined to its `to`; nothing joined;
  its node left marked.
- **The graph's drop** (4): no cut sent; its room kept held; its cut recorded as kept; and a cut sent as any command,
  equivalent (below).
- **The bus** (6): its voices fed into its level; an add at the start; a level or a smoothing time set and not kept;
  its input named to no seat; its level set on its input.
- **The fade's hold** (4): a stop, or a voice gone virtual, holding no bus; a seat keeping its bus at rest; a seat at
  rest keeping a bus given, caught once the `pool` case of a start the graph refuses was added.
- **The engine** (1): a connection resetting its node's state, caught by the chain's kept state and the biquad's
  channel cleared.
- **One is equivalent:** a drop's cut sent as any command, refused when the backlog is full. Every other command is sent
  only with room past what the chains hold back, and a chain holds back its room only with room for it, so the backlog
  never holds more than its capacity less what is held; the cut gives one of the held back before it is sent, so there
  is always room for it.

### A gain held at 1 (step 5c's cost, 2026-12-25)

The gains were already held by the `param` cases, so the skip was proved against them: **4 mutations of
`Engine.applyGain`, all caught** (`.scratch/aud30-unity/mutate.py a`, its baseline of 907 cases passed first, as step
5c's). The first run caught 2 of the 4, a skip near 1 and one at 0 missed, which the `param` case of gains held either
side of 1 was written for:
- the skip taken at 1 while the gain moves through the quantum;
- every steady gain skipped;
- a steady gain within 0.01 of 1 skipped, caught by the gains held either side of 1;
- the skip taken at 0, caught by the gain held at 0.

### The compressor (AUD-30's second part, step 5d, decisions 130 and 131, 2026-12-25)

Eleven of the seventeen `compressor` cases first written (`tests/src/compressor_tests.kama`) were red against a stub
whose render left the node's input as it was, and so was the golden. Six were green with it, each proved below: its
parameters, its options and an option not finite, which its make computes; the automatic `makeupGain`'s refusals; its
state drawn and given back; and one released kept while its lines sound, which the stub kept as built, its render's
tail untouched. The two written after, a value past its range and a rate of 44.1 kHz, and the page route's two were green on
their first run, each proved below. Three were added for mutations not caught at first, and one changed.

**92 mutations of the engine's render, the kernel, the node, the parameter's lock, the graph and the far side: 89
caught, three shown equivalent** (`.scratch/aud30-step5d/mutate.py a`, on copies of the tree, the tests natively in
debug, five copies at once, its baseline passed first, each file restored byte for byte). The first 91 caught 84. Of
the seven missed, three are equivalent; four were caught once the cases were sharpened: three cases added, a delay
line heard out where the state rests already, a detector held at 1, and the knee in float64, and the muted case run
again once its lines are empty. The runner stops a run at its first failure, so the page route's render, which runs
after the place route's cases, was proved by one more mutation run whole (`MUTATE_FULL=1`).
- **The rest** (10): one never fed rendered; a rest ignoring its release or its meter; never passed at rest; its kernel
  not counted; its release not kept; never marked fed; its quiet counted twice; a rest with its lines full, caught once
  a quiet sound settled the state while it was fed; and a rest ignoring its gain, equivalent (below).
- **Its channels** (4): no line cleared on a shrink; every line cleared on one; a silent quantum over the output's
  channels and the output's channels not set, both equivalent (below).
- **What the render sets** (2): `reduction` never set; the automatic makeup gain never set.
- **The tail and the walk** (6): its tail not marked sounding; never ringing; always ringing; cleared as a filter; a
  tail ended making no walk due; and one muted kept as it was, caught once it is muted with its lines empty, its state
  still settling.
- **Its parameters in the render** (5): read at the quantum's last frame; its kernel at 48 kHz; a set makeup gain
  ignored; no automatic makeup; rendered automatic always.
- **The kernel's envelope** (11): no asin warp; no sin warp; the release polynomial short a term; the attack
  difference kept through a release; a division of 16; a release by approach; the gain uncapped; a gain made at 0.5;
  no floor on the attack or on the attack difference; an attack of 4 ms at the make.
- **The detector** (6): the channels summed; no saturating release; a saturating release twice as long; an
  attenuation floor of 1 dB; no floor on a quiet level; and the detector uncapped, caught once a steady level the
  curve's rounding attenuates past 1 was held at a ratio of 1.
- **The curve** (10): 14 steps of bisection; the second point in float; a ratio changed keeping its curve; its slope
  kept as 0; a makeup power of 0.5; the knee to its threshold alone; no identity below the threshold; dB to linear by a
  division; linear to dB in float64; and the knee's exponential in float, caught once a setting whose makeup gain it
  moves was rendered (below).
- **The meter and the makeup** (4): the meter released at once or falling slowly; its constant from 0.325 in float64;
  no makeup applied.
- **The look-ahead** (5): none; 5 ms; the lines wrapped late; their place not kept; a silent block read.
- **The ranges** (6): the threshold, the knee, the ratio, the attack or the release unclamped; the make's makeup
  unclamped.
- **The node** (9): a makeup or an attack not finite taken; no automatic makeup at the make; its release assigned to
  its attack; a threshold's least of -90; an automatic makeup gain taking calls; its make or a copy forgetting a set
  makeup; its reduction read as its makeup.
- **The parameter's lock** (7): `setValue`, `setTargetAtTime`, `cancelAndHold` or `setSmoothingTime` unlocked;
  `readOnly` not locking; a copy unlocked; a locked call refused as `Range`.
- **The graph** (5): its state sized at 48 kHz, or its make's; its makeup made 0; its input capped at two; six
  parameters.
- **The far side** (2): its state sized at its default rate; and its engine rendering at 48 kHz, which only the page
  route's render at 44.1 kHz notices.
- **Three are equivalent.**
  - A silent quantum's channels taken from the output, not its own record, and the output's channels left unset: a
    silent input is never mixed, so nothing but this render writes the output's channels, and they are always the
    channels its state records it last rendered, as the filter's are (§ The biquad filter, a node's state and its
    tail).
  - The rest ignoring its gain: in every one of 12,096 settings of the reference probed
    (`.scratch/aud30-step5d/rest-probe/probe2.c`: six levels of noise, seven attacks, six releases, four thresholds,
    three knees and four ratios), no silent quantum moved the gain while it left the detector, the meter and the
    largest attack difference as they were. The meter follows the warped gain in dB at its 325 ms constant and settles
    last, about 6 s into a silence, so the gain has always settled before it.
- **The knee's exponential** is Chromium's `static_cast<float>(exp(static_cast<double>(…)))`. musl's `expf` differs
  from it at 97,051 of the 1,120,927,745 floats from -104 to 0, about one in 11,500, and a one-ulp change in a frame's
  attenuation is mostly overwritten by the next frame's, so no render noticed. It moves the automatic makeup gain at
  218 of 162,405 settings searched; the case renders one of them, a threshold of -4 dB, a knee of 29 and a ratio of 12.
- **The detector's cap at 1** is WebKit's `fminf`, and not equivalent: at a ratio of 1 the curve's attenuation rounds
  above 1 at about half the levels just over the threshold, by up to 0.0094 % at -50 dB, and a level held there draws
  the detector past 1, where asin is not a number. The case finds its level on the reference's own curve
  (`audiotests_compressor_attenuation`), since the knee's constant differs from one libm to another.

### The meter (AUD-30's second part, step 5e, decision 132, 2026-12-25)

Fourteen of the seventeen `meter` cases first written (`tests/src/meter_tests.kama`) were red against a stub whose
render metered nothing and whose make sent none of its times, and so was the golden. Three were green with it, each
proved below: its state drawn and given back, its chunks of the pool, and a forged start refused. The cases written
after were green on their first run, each proved below: its make's commands at the backlog's boundary; a reading its
first quantum sets, written once `setWhileMetering` was red with the stale snapshot (§ `audio::MeterNode`); the five
`bus meter` cases; and the page route's two. Two were added and four extended for mutations not caught at first. The
first quantum's case was written first as a meter made on the chunks of one freed, and run whole with the snapshot's
comparison put back (`MUTATE_FULL=1`), it was green, the pool handing the second meter's `channels` a chunk that had
held another reading; made instead in a context whose memory reads 2.0 until written, it is red with it, one of five.

**81 mutations of the engine's render, the ballistics, the node, the graph, a bus and the mixer: 79 caught, two shown
equivalent** (`.scratch/aud30-step5e/mutate.py a`, on copies of the tree, the tests natively in debug, four copies at
once, its baseline passed first, each file restored byte for byte). The first run caught 71. Of the ten missed, two are
equivalent; eight were caught once the cases were sharpened: a meter at 44.1 kHz added, and a steady reading that
sets nothing; the muted meter metering afresh once its cycle opens, a hold kept from the last quantum a level held at
the peak reached it, a quantum 97 dB quieter after a loud one at an RMS time of 0, and a release of 0 whose peak rests
before its RMS, each an extended case.
- **The rest and its count** (3): rendered at rest; its ballistics not counted; its count not reset at a quantum.
- **Its channels** (5): no channel cleared on a shrink; a shrink's readings kept; its channels never set; every
  channel metered as channel 0; and a silent quantum over its output's channels, equivalent (below).
- **Its readings** (3): the loudest RMS the last channel's; the loudest peak channel 0's; the RMS read as its mean
  square.
- **Muted** (3): its readings kept; its readings short of the last; and its state kept, caught once the cycle opens.
- **What the render sets** (2): a reading set against the snapshot; and set always, caught once a steady reading's
  quanta were counted.
- **Its rate** (3): its ballistics, its hold or its quantum at 48 kHz, caught once a meter at 44.1 kHz was held to the
  reference.
- **The peak** (9): risen at once whatever its attack; a rise from 0; a rise past the sample; a rise of 20 dB an
  attack; a fall below the quantum; a fall of 20 dB a release; the hold counted in quanta; the signed sample; and no
  hold kept at its peak, caught once a level was held at it past the hold.
- **The RMS** (4): the mean over 127 frames; the RMS to 99.5 %; the last channel's mean square left; and the raw RMS
  averaged, caught once a quantum 97 dB quieter followed a loud one.
- **The floor and the rest** (4): no floor on the peak; none on the square; a rest over no channel; and a rest
  ignoring its square, caught once a release of 0 rested its peak before its RMS.
- **Its coefficients** (6): never computed again; the attack, the hold, the release or the RMS time not watched; and
  made computed.
- **Its state** (4): not cleared at its make; a shrink clearing from 0; two floats a channel; one reading a channel.
- **Its ranges** (3): a time of infinity taken; a time of 0 refused; the hold unchecked.
- **The node** (14): its release, its RMS time, its attack or its hold not sent; one command short; its attack or
  its hold not counted; a read past its channels or below 0; its RMS read as its peak, and its loudest RMS as its
  loudest peak; its release set as its hold; a set unchecked; its make unchecked.
- **The graph** (3): a meter unsized; its chunks taken from its kind unsized; one channel a node.
- **A bus** (9): a meter's times unchecked; its level not into its meter; its level into its parent past its meter;
  none handed out; the master at a gain of 1; the master made with no meter; the master's meter into nothing; the
  master's level past its meter; the meter not kept.
- **The mixer** (5): the master's options, its smoothing time, its meter or its gain unchecked; the master made at
  its defaults.
- **And its release at its make,** 0.8 where the kind's is 0.85, equivalent (below).
- **Two are equivalent.**
  - A silent quantum's channels taken from its output, not its state's record: every node starts each quantum silent
    with its channels as they were, and only a mix into a node writes them, so on a silent quantum the output's
    channels are those of the last quantum mixed into it, which its state recorded then. The state's two other writers,
    its make and a mute, leave it at rest, where a silent quantum returns before either is read.
  - The kind's release, 0.8 where it is 0.85: the make sends the release whatever its value, since no float32 holds
    0.85, and its `Assign` lands in the flush that lands the `Made`, after it and before any render, on either route,
    so the kind's value is never rendered.

### A bus's sends, the taps, and a voice weighed through them (AUD-30's second part, step 6a, decision 133, and decision
103 as amended, 2026-12-26)

Seven `sends` cases of the taps and ten of a bus's sends (`tests/src/sends_tests.kama`) were red against a stub whose
calls answered `NotSupported`. The three of the weighing were red, and the pre-fader send's red again, against a weight
of the dry path alone, before a voice was weighed through its bus's sends. Two of the taps, two taps moving together
and a tap's connection the program made or cut itself, were written for mutations the others did not catch, and were
green on their first run, each proved below.

**99 mutations of the graph's taps, the chain, the send, the bus and the mixer's count: 99 caught**
(`.scratch/aud30-step6a/mutate.py a`, on copies of the tree, the tests natively in debug, four copies at once, the
`sends` cases first, its baseline passed first, each file restored byte for byte). The first 90 run caught 77; the
other 13 were caught once the two cases above were added and two extended: a tap after an effect taken out with the one
before it, and a bus of two sends, whose older leads back, and of three, the middle one removed. One more was dropped
with the line it changed: a check that a bus holds the send it is asked to remove, which nothing could notice, since a
send's node is fed by its own bus alone and the graph, or the chain, answers `InvalidAccess` for any other first; its
walk of the list, a mutation of its own, went with it.
- **A tap in the graph** (19): a node in a chain tapped; its held command or its connection not counted, its connect
  counted where the program made it already, nothing held back, its node unmarked; a move's cut or connect not counted
  or not made, nor their connections; its removal keeping the hold or the mark, or not cutting; an effect's add or
  removal leaving its taps' commands or connections out of its room.
- **A tap in the chain** (35): an add at the end, or a removal, moving no tap, every tap, the first alone, or uncounted
  in commands or connections; a removal's end taken as the place before it; a tap not re-anchored, every tap at the
  end, the end fed by `from`; the first tap, or a later one, never unlisted or never found; each refusal of an add, of
  a place and of a removal left out; its count; and the drop leaving a tap wired or marked, or cutting the first alone.
- **The send** (14): its level or smoothing time unchecked, not kept, or no change of the mix; every send after the
  level, or none; a later send, or its return, not weighed, the loudest taken for the sum; a later send not counted,
  not walked for a loop, or never unlisted, or the rest lost with it; and one never marked a tap.
- **The bus** (30): its weight never worked again, its sends not weighed, the loudest path for the sum, or a send after
  its level at 1; its level, a send added or one removed no change of the mix; its parents, its sends or itself not
  walked, a loop, another mixer's return, a range or a place unchecked, or the place before the range; a send's level
  not set, or gliding from its make, or not wired to its return; a send before the level fed after it, and the other
  way; a send not kept, not counted, never cut, still listed, or its removal losing the rest.
- **The mixer** (1): no change of the mix counted.

Three changes were left out as equivalent, each read rather than run: a tap's removal checked for room, since the
command its chain holds back for it is let go first; a bus's weight never read from its cache, the same value worked
again; and a loop's walk with no stamp, since the buses and their sends form no cycle, so only its cost changes.

### A node's input past its first, and a compressor's key (AUD-30's second part, step 6b's first half, decision 133,
2026-12-27)

Nineteen of the twenty-one `key` cases (`tests/src/key_tests.kama`) were red against a stub: `connectAt` and
`disconnectAt` answering `NotSupported`, and `DynamicsCompressorOptions.key` ignored. The other two, and with them
the compressor's look-ahead shorter than a quantum and the connections' limit, were written for a mutation or for a
branch no case reached; each was green on its first run and is proved below.

**96 mutations of the connections, the graph's calls, the engine, the kernel and the nodes' calls: 96 caught**
(`.scratch/aud30-6b/mutate.py`, on copies of the tree, each group of cases a process of its own, the tests natively in
debug, three copies at once, every group green unmutated first, each file restored byte for byte). The first run of 98
caught 95. One more was caught once the key's cut was held for one source into both of a compressor's inputs too: the
audio side cutting every connection between two nodes where one is named. The last two, the start of a compressor's
meter with a key and without, could be caught by nothing, since the meter falls at once to the gain of its first
quantum, which is never above 0 dB; the branch they changed was taken out, so every meter starts at WebKit's 1.
- **The connections** (12): a connection found or added whichever its input; a cut whichever its input, of the first
  alone where every one is named, or with its input's count, its list or its place left wrong; how many are free; what a
  cut answers; and the most declared, one more and one fewer.
- **The graph's calls** (20): each bound of an output and an input, on a connect and on a cut; a connection held by its
  nodes alone; an input lost from the record or from the command; a cut of another context's node, or with the backlog
  full; `disconnectFrom` cutting the first alone; and which kinds have two inputs.
- **The engine** (27): the key not taken, or its input heard in its place, or as many channels of one as of the other;
  at rest, silent or never fed by one of its two alone; the key's sum the last to feed it, not mixed up, added to the
  quantum before, or never counted; every connection into the first input; a muted node's key fed; a forged input let in
  at each end; an input lost in its connections; a silent output rendered; and the mix's weights, its channels left
  empty and the order they are mixed up in.
- **The kernel** (13): one channel heard, the last, or a level's sign; a line a frame out, not emptied, wrapped to where
  it began or full at its make; a detector at 0 with a key, or at 1 without; the key's room a channel larger, or drawn
  for every one; a division longer; and a channel without its gain.
- **The node, its options and its clear** (4): a copy or a make without its key; two inputs without one; and one put
  back blind to it.
- **Every node's `connectAt` and `disconnectAt`** (20): each forwarded with its output and its input crossed.

### A bus's keys (AUD-30's second part, step 6b's second half, decision 133, 2026-12-27)

All eleven `bus key` cases (`tests/src/bus_keys_tests.kama`) were red against a stub whose `addKey` answered
`NotSupported`.

**45 mutations of the bus, its sends and its chain: 45 caught** (`.scratch/aud30-6b/mutate2.py`, as the first half's).
A forty-sixth was left out as equivalent: a send counted among its bus's keys too, which weighs no more than the sum of
paths it is in already, since a key's drive counts up to 1.
- **The chain** (8): a key counted on another effect, never, or for one alone; a count read of the first effect or of
  none; and a keyed effect removed, or kept by two keys alone.
- **The send** (14): a key's effect not kept, not counted, or not let go, by it or by the first or the rest at a drop; a
  key heard as a send; weighed before its bus's level always, or after it always, without end, or without its own level;
  what it lowers not weighed; and of several, the newest or the oldest alone, or their sum.
- **The bus** (23): its keys never weighed, added to what is heard, or in its place; a removal or a drop keeping its
  holds; a refusal out of its order; an effect of any chain, of this bus's, or of one input; a key into the
  compressor's input, or wired or fed by nothing, or fed at the other place, or marked as fed there; one not holding its
  effect, not kept, answering its own bus as its return, or counted before it is wired; a send wired to no return; and
  a mix not told of a change.

### The render's sample loops (AUD-55, 2026-12-27)

A buffer's frames read in runs change no sample, so its case could not be red first: `buffer-source: four hundred at
random` held on the engine before the change and holds after it, and a read before the buffer, found on the way, was seen
red first (the `pause` cases).

**42 mutations of the runs, their use, their reads, the gain and the panners: 42 caught** (`.scratch/aud55/mutate.py`,
as step 6b's). The first run caught 39. One had been refused by kama and was put another way. A run taken with no room
left was caught once the random sources play at a rate of 0 too. And a gain given to a block's first channel alone passed
every case there was: no case held a gain other than 1 over more than one channel, and `gain: every channel is
multiplied` does now.
- **The run** (9): up to its limit, past it, or a frame too many; backwards, or from before the buffer; taken with no
  room, or for the whole quantum; and its frames counted without its step.
- **Where one is taken** (8): of a down-mixed buffer or one with a duration; to the buffer's end in a loop, or past what
  is left of the quantum; written at the quantum's start, read again, or its playhead left; and a frame before the
  buffer heard.
- **Its reads** (15): copied at a step other than 1, from between frames, or from the buffer's start; one channel in every
  one, every channel into the first, the last left out, or each from where the last ended; a whole frame read on a line,
  a line read as its frame below, or worked in float64; a playhead still, worked from the run's start, a frame short, or
  lost; and its block not cleared.
- **The gain** (6): one moving held at its first value, or a frame early, or never worked; one held not given; and the
  first channel alone.
- **The panners** (4): a right channel written over the left, and one moving held through the quantum.

### Snapshots (AUD-30's second part, step 6c, decision 133, 2026-12-27)

The first twelve `snapshot` cases (`tests/src/snapshots_tests.kama`) were red against a stub that changed nothing. The
rest were written as it was built, or for a mutation.

**90 mutations: 90 caught** (`.scratch/aud30-6c/mutate.py`, as step 6b's). The first runs missed 17 of 93. Fourteen
have a case or a scene of their own now, and following them all found three things in the code:
- a snapshot dropped while it was at rest, its state never worked again, stayed in its mixer's memory until another
  faded. Seen red, then fixed: a last handle's drop has the next update look at it;
- a level refused its way was guarded from being sent the rest in the same update, which the graph refuses too: taken
  out;
- and a snapshot kept a mark of its own beside each change's, to say one was set: taken out, the changes' alone read.

What they changed:
- **A level's sum and its way** (17): the bound of 120 dB on either side; the glide's length, and one never taken, or
  taken through the ends inside it; an end of another level's sent, one left due from the frame before, sent twice, on a
  line rather than a curve, or from now rather than from the last; one refused forgotten, or sent on with no glide; a
  refusal or a way kept into the next update; and a level's gain never found moved.
- **What turns it on** (9): any trigger; a stop below none, and a stop of all that ends one; a trigger set or cleared
  keeping its hold, a hold a frame long or none; and one on with no handle left, or never by its voices.
- **Its fade** (7): an end reached a frame late; from nothing and not where it had reached, over the part of its time
  left, or its two times crossed; a turn not worked; and an end sent again where another begins, or a fade of 0 not at
  all.
- **Its changes** (17): one set, or named for the first time, not sent; each set gliding while off, never, or for the
  first alone; every change sent for one; none sent at a turn; one of 0 kept, added, or let go while still owed; one of
  a dropped level kept, or its place not used again; a mark never cleared; at rest before its end, or though owed; and
  the list's growth losing its last, or resizing its block.
- **The mixer's list** (6): what is owed forgotten, or read of the last snapshot alone; a glide read of the first alone;
  and one let go while it is heard, never, or not once dropped at rest.
- **The program's calls** (8): each copy, make and drop uncounted; a hold or a fade out not checked; and a bus, a send or
  a trigger of another mixer taken.
- **A bus and a send** (6): a change left out of a voice's weight, on a bus, a send or a key; a voice marking its bus
  alone or those above alone; and a level made at each naming.
- **The mixer** (6): a voice virtual, not begun or paused counted as sounding; its snapshots turned before the frame's
  plays or after the context's update; and a voice's weight not worked again as a fade goes on.
- **The gain and the ramp after the last** (14): one parameter, or the second unheard; at rest at any value left alone,
  or moving through 1 left so; a value not finite taken, none waiting taken, the backlog's or the pool's room not asked
  or asked twice; placed from where the first landed, or kept with nothing before it, on the program's side; and on the
  audio side, from its clock, counted as a landing, its refusal not counted, or after the first event and not the last.

### Game parameters (AUD-30's second part, step 6d1, decision 133, 2026-12-27)

Twenty of the twenty-one `game-params` cases (`tests/src/game_params_tests.kama`) were red against a stub that took
every call and changed nothing; the other, a call's memory, by mutation alone.

**106 mutations: 106 caught** (`.scratch/6d1/mutate.py`, as step 6c's). The first runs missed seventeen. Thirteen have a
case, a count or a scene of their own now. Following the other four found code nothing needed, taken out: a parameter's
marks that it was set and jumped, its line begun where it is set now; a level's mark that a curve of it was set, its
curves summed at each visit; and the sum of a level no snapshot names cleared, which is nothing already. And reading the
code again beside them found a level visited twice, two curves set on it before the first update: seen red, then fixed.

What they changed:
- **A parameter's value** (23): its range open at either end, in its value or in what was set; a jump that moves; a line
  from where the last update found it, from its goal, from the context's start, from its last beginning, or none; its
  two speeds crossed, a speed of 0 that never arrives, a line past its goal either way; on its way always or never; a
  set or a drop the next update does not hear of, a move counted where there was none; made at 0, or read at 0 until the
  first update; and the frame its mixer is at read at the make or at an update alone.
- **A curve** (7): past its first point or its last 0, a step a value early, held between two points; read every time,
  read and not said so, or read at the value set.
- **The mixer's list** (22): a level listed twice, its room not asked; visited always or never again; a parameter or a
  level dropped kept, one still driven let go, one driven no more kept; a level's move never sent, or sent for ever; its
  way not begun, its glides or its steps forgotten, owed and not said so, or never closed; and what an update visits,
  the curves it reads and its working of the mix uncounted.
- **A level's sum and its way** (21): room asked each time, a curve added beside its last, the last alone summed, no
  move seen as one; its gain not worked again, or of its curves alone; let go while a move waits or is owed, or kept
  listed when let go; glided at every update, stepped always or never, or a step kept; stepped at its ends alone or at
  once alone; and the snapshots' change sent, or weighed, without the curves'.
- **The snapshots' turn** (7): a snapshot's levels not stepped or not glided; the curves' levels not asked for, not
  begun, not sent, a step at now missed, or what they owe forgotten.
- **The bus, the send and the mixer** (12): an update's sending uncounted; a bus or a send always new; no points drawing
  memory; a drop unheard; the parameters moved after the voices are weighed, a move no change of the mix, and the mix
  sent with a snapshot alone, or not for what is owed.
- **The program's calls** (14): each bound and finite check of a make, a value, a jump and a point; points at one value
  refused, or falling ones taken; another mixer's parameter taken; and a parameter its mixer never lists.

### A sound's curves and a voice's own values (AUD-30's second part, step 6d2, decision 133, 2026-12-27)

Twenty of the twenty-three `voice-params` cases (`tests/src/voice_params_tests.kama`) and their scene were red against a
stub that took every curve and value and changed nothing, and another on the package before this step; the other two,
a voice cut in a glide and the memory given back, by mutation alone.

**94 mutations: 94 caught** (`.scratch/6d2/mutate.py`, as step 6c's). The first run missed fourteen. Thirteen have a
case or a scene of their own now: no scene had a value of a voice's own alone move, by its level alone or its pitch
alone, a stopped glide's end was where the next voice began, no case went past what a voice holds, heard a pitch inside
a fade in or with no room, or used a handle whose place another voice had. The fourteenth was code nothing needed, taken
out: a glide left on a node cut before a fade in, which the fade's own ramp replaces. The voices' own values were made a
list of the mixer's after that run, and every mutation ran again on it, with twelve of the list: two of those were
missed, a set and a clear of the first listed for every voice's, and have a step of a case each now.

What they changed:
- **A value of an emitter's or a voice's** (15): its range; a second set adding one, moving from its goal, at once, or
  from where its last way began; its room not asked; its speeds crossed or either lost; its name lost; answered as first
  set; a set or a clear not said, or a clear not made; and the first of the list always read.
- **A sound's curves** (11): their room asked each time, one added beside its last, a set not said, the last's moves
  alone; a voice's own not read, its emitter's not, or that before its own; read at its goal; never on its way; the last
  curve alone summed; and a level given no points listed.
- **The mixer's list of the voices' own** (12): one kept once its voice ends; the last not told where it was moved, the
  first taken in its place, or the last let go; listed for another voice, or its voice not told; its room not asked, or
  asked before its value has any; and the first read, set, cleared or answered for every voice.
- **The program's calls** (15): each check of a value, of its mixer and of a voice that is over; an emitter's set as
  from the context's start; a clear not made; and a sound's room not asked, asked of its other curves, its two crossed,
  and the sets and moves of its levels or its pitches alone heard.
- **A voice node's level and pitch** (18): a glide its last voice left not cut, its marks left set or not set, or never
  read as ended; each end of what a level, a pitch and a clock's step hold; sent at every update, or again once sent;
  one refused forgotten; and a pitch over what is left of the fade, or over 20 ms.
- **A voice's own reading** (23): its curves not read while a value is on its way, or as its own, its emitter's or the
  mixer's move, or as one is set; its emitter's out of its level or its pitch; its level's way alone or its pitch's; the
  level or the pitch of the curves before; its clock not moved on, or not from there, or at the pitch before; its glide
  over 10 ms or over the fade's rest alone, its fade in not told; its loudness of its own level alone; not read at an
  update, not sent, or not read at its play; and an emitter's place taken by a sound not placed, or its values not.

### An effect's parameter by curves (AUD-30's second part, step 6d3, decision 133, 2026-12-27)

The eight `param-curves` cases (`tests/src/param_curves_tests.kama`), their scene and its golden were each red against a
stub that took every curve and set nothing.

**48 mutations: 48 caught** (`.scratch/6d3/mutate.py`, as step 6c's). The first run missed four. Two were the
comparison's own: it heard the first 1,024 frames of 4,096, and the curves are taken out at 3,072 and 3,328; it hears
every frame now. Two have a case of their own: one refused, then sent or back where it was, that every later update went
on visiting.

What they changed:
- **A driven parameter's own** (28): its node or its parameter alone told apart; its last curve alone summed, its curves
  uncounted, never cleared of the last update's or never read; either end of its range let past, or lost at its make,
  and its place among the node's lost there; sent at every update, never after its first, or its first gliding; its
  glide over its own smoothing time alone, never over that, over the shorter, exponential, or of the node's first
  parameter, as its first set was; where it was sent not kept; owed for good, never, or though it is there; and kept
  once its node is gone, with no curve, or let go with one.
- **The mixer's list of them** (13): each curve a parameter listed anew; its room, its first curve's or a later one's
  not asked, or its place's asked first, which a refusal left drawn; a curve not heard of until something else moves;
  one no curve drives kept; looked at whenever a row had ever come back, or never; the visit or the curves read
  uncounted; what it owes not visited again; and one whose node is gone kept.
- **The program's call and the graph's way to a node** (7): another context's parameter or one its node sets taken; the
  range or the parameter's place lost; the listener counted as a node is, or a node's handle not counted; the rows given
  back uncounted.

### Whole numbers, labels and records (AUD-30's second part, step 6d4, decision 133, 2026-12-27)

Eight of the nine `param-data` cases (`tests/src/parameter_data_tests.kama`) were red against a stub that rounded
nothing and refused every record; the ninth, a sound's curves crossing as data, by mutation alone.

**94 mutations: 94 caught** (`.scratch/6d4/mutate.py`, as step 6c's), none missed at the first run.

What they changed:
- **A whole number** (15): the one below, a half the one below, or a half away from 0; a set or an update rounding
  always, or never; whether it is discrete lost at a parameter's make, at an own value's first set or at one after; an
  own value read as it is, or a continuous one's rounded; and a way begun from the step it stood at, not from where it
  had reached between two.
- **The labels** (11): each a byte short or long; a length of one byte, written or read; its length, its text or all but
  its first byte not compared; every label the first's number; the last not read; each a run of its first letter; and
  none kept.
- **A parameter's make** (12): each of the three values that must be whole not asked, or asked of a continuous one; made
  continuous, or discrete, whatever it says; room for its first label times over, or that label alone; and its record's
  labels, `discrete()` or `valueNamed` answering another.
- **A curve's points** (15): a number not finite or an order not asked, asked strictly or of the first; the
  last one's not kept; a label or a number not read; each at 0 or coming to 0; a label not there `Range`; another
  mixer's taken; and room for half of them, or for one more value.
- **A parameter's record** (23): an empty label or one there twice taken, or twice side by side alone refused; a start
  at the first label, not asked for or not read; the record's own range kept, one too long, or continuous; and each
  option lost on its way in or out, and a maximum of 0 by default.
- **A curve's record** (13): what it must give optional; each of a point's values lost; the first point's, or the first
  curve's, read for every one's; and a level's curves its pitch's.
- **A sound from its record** (5): its pitch's curves not set, set as its level's, or its level's as its pitch's; and a
  refusal or an unknown parameter passed over.

### A voice's distance, direction and elevation (AUD-30's second part, step 6e1, decision 133, 2026-12-28)

Twelve of the thirteen `builtin-params` cases (`tests/src/builtin_params_tests.kama`), its scene and its golden were red
against a stub that took a parameter's type and worked nothing out; the thirteenth by mutation alone.

**107 mutations: 107 caught** (`.scratch/6e1/mutate.py`, as step 6c's). Five were missed at first, and sharpened the
cases: neither clamp before the elevation's arc cosine had a dot product past 1 to meet, which a listener facing (3, 3,
0) gives a source straight above it; the count of a sound's curves that read a built-in one, never lowered or lowered by
any curve taken out, now held by a case that sets and takes out both kinds; and the listener's up changed alone,
unmoved. A sixth missed one, that a play at an emitter is somewhere, changed nothing, its emitter saying so already, and
its line is gone. And the turn found for the clamps showed a source straight above a tilted listener panned to whichever
side rounding left it, fixed apart (§ The panner's render).

What they changed:
- **The geometry** (9): any vector of the elevation's not made of length one; the up as it was set, not square to the
  forward; the angle from straight above, or below as above; either clamp gone; and the distance from the origin.
- **Where a voice is from the listener** (19): each kind not one the mixer works out, or the game's taken for one; a
  value of the listener's place, forward or up, or of the voice's place, lost; a voice played nowhere at the origin; its
  moves lost; a distance past a float32's most; and the direction the elevation, the elevation the direction, or
  mirrored.
- **The curves** (9): the parameter's kind lost at its make; the count of a sound's curves that read one never raised,
  raised or lowered by every curve, never lowered, or two asked; and a value read as the mixer's, by the first curve's
  parameter, or sensed of every one.
- **An emitter's moves** (5): every set one, none ever, or a change of one value not one.
- **The parameter as the program has it** (31): each option but its type taken, or refused of the game's own; an end of
  its range another; two kinds crossed, on the way in or out; a set, a jump or an emitter's or a voice's own value
  taken; a clear refused; and its curve taken by a bus, a send or a node's parameter, or refused by a sound's level or
  pitch, in code or in a record.
- **A sound's curves** (3): its level's or its pitch's alone asked, or every sound taken to have one.
- **A voice's own reading** (16): its position not kept, kept only of a placed one, or thought given where it was not;
  the listener's or its emitter's moves unheard; read at every update; a read uncounted; its level or its pitch from the
  listener's own place, at an emitter or not; and from where it was played, not where its emitter is.
- **The mixer** (12): the listener's moves lost, every set one, or a change of one value or of its up not one; its place
  as last sent, not as last set; its up kept as its forward; a play that reads nothing; a read uncounted; and a voice's
  value answered as the parameter's, or from the listener's own place.
- **Its record** (3): its type not read, not kept, or not written last.

### A curve's bent stretches (AUD-30's second part, step 6d5, decision 133, 2026-12-28)

Five of the six `bent-curves` cases (`tests/src/bent_curves_tests.kama`), its scene, its golden and the `param-data`
case of a record's refusals were red against a stub that kept no bend and refused none; the sixth, a record's bends, by
mutation alone.

**36 mutations: 36 caught** (`.scratch/6d5/mutate.py`, as step 6c's), none missed.

What they changed:
- **The shape** (13): its fraction turned, or either half of it alone; straight; bent the other way, by the next point's
  or by the first's; a bend of -1 at the next point not kept from a division by nothing, or taken for there; and how far
  along, or which point is the last, misread.
- **The points kept** (5): a bend lost, or every one the first's, in code or from a record; and room for two values of
  each point's three.
- **What is refused** (8): one below -1, above 1 or not a number taken; -1 or 1 refused; and a point's in code or in a
  record not asked, or the first's asked of each.
- **A point and its record** (10): one made bent that is straight, or has no place or nothing it comes to; one made
  straight that bends; and the record's bend required, not 0 by default, not set, set or read at the first, or answered
  as what the point comes to.

### A voice's speed (AUD-30's second part, step 6e2, decision 133, 2026-12-28)

Each of the five `speed-params` cases (`tests/src/speed_params_tests.kama`), its scene and its golden were red against a
stub that took a velocity and its two types and kept and worked nothing out.

**54 mutations: 54 caught** (`.scratch/6e2/mutate.py`, as step 6c's). One was missed at first, the voice's own speed
past what a float32 holds left as it was, which no case went to; one kama refused, a voice played nowhere still, was
written another way.

What they changed:
- **What each reads** (9): the voice's velocity alone, the listener's alone or their places; its own less the
  listener's, or the listener's; the two crossed; and either past what a float32 holds, or none of it kept.
- **Whose velocity it is** (11): the listener's its forward, or a part of it another's or lost; a voice played nowhere
  still, or one at a position going with the listener; and an emitter's lost, its parts crossed, or its place.
- **An emitter's** (12): a set that moves it, sets nothing or crosses two parts; every set counted, none, or a change of
  one part not; and it answered as another part or as its place.
- **The listener's** (6): kept as its up or its place, two parts crossed, and answered as another part or its place.
- **The parameter** (10): either type the other's, on the way in or out; either not one the mixer works out; and either
  end of its range another.
- **What is refused** (6): each part of either velocity not asked.

### A mixer freed whatever drives an effect (2026-12-28)

The two `mixer drop` cases (`tests/src/mixer_drop_tests.kama`) were red on the package as step 6d3 left it, each at the
effect's parameter alone: 52 blocks and 341,129 B left drawn, the mixer's and its context's. The list of the parameters
curves drive is now the `Mixer`'s (`DrivenParams`, `src/mix/driven.kama`), and not of the state its curves keep.

**15 mutations of the move: 15 caught** (`.scratch/6ffix/`, as step 6c's), by the `param-curves` cases, whose counts of
what an update visits were left as they were.

What they changed:
- **Whether an update visits them** (9): one whose node is gone never looked for, or at every update; one owed its value
  not said, not asked, or for good; always visited, or never; asked once the game parameters were at rest again; and
  read before the game parameters moved.
- **What reaches the update** (3): a curve set, or what the list has to do, not passed on; and its visits uncounted.
- **The list** (3): one whose node is gone kept; a second curve beside the first; and its place not asked for.

### `examples/sfx`'s uses of the mix (AUD-30's second part, step 6f, decision 133, 2026-12-28)

Each of the six lines `sfx offline` says of a use was red on the scene as it was before them, which none changed.

**70 mutations of the scene, its records and its harness: 70 caught** (`.scratch/6f/mutate.py`, the example built
natively in debug, then `offline`, `live` and `live --hitch 200`), none missed. 39 are caught by a line of the harness,
and 31, each a number of a setting or a curve another, by the golden alone.

What they changed:
- **The scene's settings and its script:** the key, the send, the fight and the gunfire's curve, each setting of theirs
  another, unset, or on another bus or parameter; the fight never started, or stopped where it starts; the gravel and
  each run, at another cue or none; and the walker's velocity none, half, or the listener's.
- **What a cue reads of the meter:** silence read as loud, or as another level than the parameter's least; and the shots
  not metered.
- **The records:** a curve, a label or a parameter lost or another; and the scene's shelf answering one for the other.
- **What a live run keeps:** the shots' level not kept, dropped, or each cue's another's; a run short of one taken; and
  a replay reading its own meter.
- **The harness's own:** each use not left out, or another in its place.

### A cone, and which way a sound faces (AUD-30's second part, step 7d, decision 135, 2026-12-30)

The `panner`, `voice-node` and `facing` cases of a cone (`tests/src/cone_tests.kama`, `tests/src/facing_tests.kama`) were red
against a cone that was kept and changed nothing, but for those § Tested names as proved here.

**51 mutations: 47 caught** (by those cases and those of `params`, `emitters`, `pool`, a sound's record and the built-in
parameters, natively in debug), two of them only once a case was sharpened: that a cone given as it plays lands whole with
which way its emitter faces, however long the emitter glides, and that an emitter turned along one axis alone has the curves
by its orientation read again. **Four are the same program,** each the work of a voice with no cone done or not: a cone of an
inner angle of 360 worked where it is always 1, for the outer angle's sake, for every voice, or in the mixer's weighing; and a
quantum worked frame by frame where nothing in it moves. The first showed that the outer angle need not be asked, so it is not.

What they changed:
- **The rule** (10): an orientation of 0, 0, 0 not whole, or not made a length of one; the way to the listener taken backward; an
  angle not halved, or a negative one as given; inside looked for after outside; the outer gain left out; the two angles, or two
  of the orientation's axes, exchanged.
- **The render** (21): when a cone is worked at all; the three places of the orientation not read; the gain it glides from lost,
  kept from a playback before, or not kept by one of the two paths; its glide at another rate, twice as long, in one
  direction alone or in neither, by either path; and the gain left out.
- **The settings** (5): an end of a range not asked, one refusal lost, and a make's room for each.
- **The mixer's** (11): a voice not turned at its play or at an update, turned where its sound has no cone, turned by a glide on
  its first turn, or not remembered turned; a cone set as it plays not sent, sent when it rises alone, or not remembered; and
  the cone not weighed.
- **The emitter's, the parameters' and the record's** (4): one axis of a turn not noticed; an angle measured from where the
  listener is, or from behind it; and a field not carried out.

### What muffles a voice (AUD-30's second part, step 7e, decision 135, 2026-12-30)

The `air-absorption` and `occlusion` cases (`tests/src/muffling_tests.kama`, `tests/src/occlusion_tests.kama`) were red against
settings that were kept and muffled nothing, but for those § Tested names as proved here.

**68 mutations: 66 caught** (by those cases and those of `voice-node`, `pool` and a sound's record, natively in debug). **Two are the
same program,** each a shortcut to one answer: a distance whose loss even the highest cutoff keeps under 3 dB answered with no
steps, and Newton's steps begun from the greater of two lower bounds.

A first run, on the filter before this one, left eight more. Two were lines that no case could miss, so they are gone: whether a
glide is on its way, asked beside whether its two ends differ, and a slot's channels told before its ends were cut. Six had a case
sharpened or written: an occlusion's level alone let go again, a filter's tail, a voice placed again after it was placed, a stop's
fade on a voice half blended, the right side of four channels, and a sound played nowhere while its emitter is occluded.

What they changed:
- **The air's cutoff** (9): each of the standard's three constants, by less than a hundredth; its steps ended early, begun lower,
  or not passed over; and either end of what a cutoff may be.
- **What it is asked for** (14): a voice muffled by its level, its cutoff, its glide or its filter not noticed; a glide that begins
  from what was before, in one of its two alone, over another rate's quanta or none, or straight where it goes by octaves; the air's
  cutoff in place of the lower, or with its strength left out; and a cutoff past hearing filtered at.
- **The filter** (14): its corner by three in a thousand, and each of its two coefficients by one in ten thousand or less; its history not
  settled on what it comes in to, on either side, or one side's used for both; its blend in or out not made, or made at a start; a
  quantum of a glide not worked frame by frame; what it glides to not kept; and a tail never ended.
- **The engine's** (8): a stop, a pause or a fade taken before the filter where it is due after; an unplaced voice's ends lost; a
  placing or a start that keeps what was heard before; one of its two levels left out; and four channels' right side.
- **The settings** (7): a default lost or another, a make's room for two of them, and an end of two ranges.
- **The mixer's** (11): the air by no unit or by its inverse; each of the four sent when it need not be, when it rises alone or never;
  the occlusion not weighed, or given to a sound that is not placed; and a unit not finite.
- **The emitter's, the record's and the sound's** (5): an occlusion not asked, its time not kept, a field not carried in or out, and a
  range not asked.

### How near and height narrow a voice (AUD-60, AUD-30's second part, step 7a, decision 134, 2026-12-30)

The `near` cases (`tests/src/near_tests.kama`) were red against a stub that took both spreads and narrowed nothing.

**67 mutations: 67 caught** (`.scratch/near/mutate.py`, by the cases of `near`, the voice node's, `pool`, a sound's
record, the panner's, `emitters` and the goldens, natively in debug), none missed. Two were dropped before the run as the
same program: the reach taken as in it, where both sides answer a width of 1, and the two spreads' places in the pool
exchanged everywhere. The law had two branches that no case could turn red, a spread of 0 passed over and a pan of no
spread left alone: each answers what the law answers without it, to the bit, so both were taken out.

What they changed:
- **The law** (14): the reach not by `refDistance`, by it alone, or doubled; the width within it 0, squared, not held at
  1 past it, or always 1; the height's part lost, not squared, whatever its spread, or by its spread squared; the
  narrower of the two in place of their product; the height taken from the up vector as given; and the pan narrowed
  before it is folded.
- **What a voice reads of the pool** (11): each of its settings another's; the spreads never read, or read as a panner's;
  and a voice's places one fewer, or its settings.
- **What is refused** (13): each end of each range; one spread not asked; and a set, a make or a sound's not asked.
- **What is set and answered** (14): each spread the other's, by its get, its set or its make; the room a make asks for
  them; and each default another.
- **A sound's and its record's** (6): a default, or a field not carried in or out.
- **The mixer's** (9): a spread set at every play, at none, or not remembered; and not taken from the sound, or another's.

### What a side keeps back (AUD-30's second part, step 7, decision 136, 2026-12-30)

The ten cases of `sideSpread` and of the new defaults (`tests/src/near_tests.kama` and those of `emitters`, `pool`, `voice-node`,
`held` and a sound's record) were red against a setting that was kept and narrowed nothing.

**41 mutations: 40 caught** (`.scratch/sides/mutate.py`, by those cases, natively in debug, and six of them of the bench by
`bench offline`). **One is the same program:** a voice's `sideSpread` sent though a setting before it was refused. A setting is
refused when there is no room for a command, and then there is none for this one either.

What they changed:
- **The law** (3): the share kept by the spread squared, by the elevation too, or taken off the width and not multiplied.
- **What a voice reads** (5): the spread not read, or the height's in its place; and a place fewer for each of what comes after it.
- **What is refused** (4): either end of its range, and a make or a set not asked.
- **What is set and answered** (7): its get, its set and its make each the height's; a make's lost, or its room in the backlog; and
  the voice node's default another.
- **The mixer's** (6): a new voice not known to have been given it; sent only when it rises, or as the height's; and kept as sent
  when it was refused, or never.
- **A sound's and its record's** (10): each default another; and a field not carried in or out, or carried as the height's.
- **The bench's** (6): the switch leaving it as it was, or it leaving the switch out; its slider unread; its place the height's; its
  first setting; and one source of the four set.

### How a pitch bends (AUD-30's second part, step 7f, decision 137, 2026-12-31)

**82 mutations: 82 caught** (`.scratch/doppler/mutate.py`, by the cases of `doppler_tests.kama`, `bursts_tests.kama` and six
more groups, natively in debug), and **16 of the bench's: 14 caught** (`.scratch/sides/bench-bend.sh`, by `bench offline`). The
two it misses are in how the script reads a flight's lowest pitch, the last read or an earlier flight's: a flight's only falls,
and the second's lowest is not held. 21 of them were missed at first. The cases that catch them now: two that go alike past
the speed of sound, one at the listener's place, and a factor past any number's room; the factor set from one number above 0 to
another; the listener passing; a source moved at every other update; one whose pitch a curve holds up; one begun as it passes;
a stall; an update with no room; and a burst played while the program stood still. Three of the 21 were code that changed nothing
and is gone: a bound asked twice, a ramp left out where it ended where the last one did, and the clock's first moment.

What they changed:
- **The rule** (12): the speed of sound and the bound another; the ratio upside down; where either of the two will be, read as
  where it is; no line at the listener's place, and two that go alike, each worked all the same; and each end of the bound, and
  of a factor past any number's room, not asked.
- **When a bend is worked** (8): a sound not placed bent; its factor, its sound's setting of it, or the listener's move unread;
  one left bent once its factor is 0; one brought to rest never, or too soon; and one read as set again at every update.
- **Where it is aimed** (13): each of the three moments another's or without its lead, and one at rest with it; the lead without the half
  quantum, how late a change lands, or with that turned round; and how far the updates are apart not read, not held to 50 ms, nor to 10.
- **What is sent** (12): nothing for what a curve does to the pitch, or the curve's alone; the same bend twice; the second ramp
  lost, or not known to be sent; a glide to where it is over the aim; none as it starts, or as it goes; one refused not aimed
  again; its node's next playback keeping its glide; and the mixer's unit not read.
- **A sound's and its record's** (8): each default another; a number below 0 or not finite taken; and a field not carried in or out,
  or another's.
- **How late a change lands** (13): the average over ten times as long or as short; the most it follows ten times as far, less than
  half as far, or on one side alone; its first two readings not halved; its weight kept past a stop, never held, or 0 divided by;
  the last moment not kept; and what is answered taken before the average moves.
- **Where it lands** (16): the clock's rate another; the frames as the last update read them, or kept as the current time; the
  posts received, or the snapshot taken, to ask it; by message the header's alone, the waiting post's where none waits, another of
  its numbers, or the oldest's; in place the count never kept, or a quantum behind; the offline's at its start; a scripted device's rate or its told moment not
  kept; and the native output's clock standing still.
- **The bench's** (16): the factor's slider unread, or on one source of the four; the flight's speed or its distance its first; its
  velocity turned round or none; its place turned round; where it began not kept, or not gone back to; its length; and the pitch
  read upside down, past its loop's end, or its highest or lowest the last.

### Several listeners, and what is fixed to the head (AUD-30's second part, step 7g, decision 138, 2027-01-01)

**99 mutations: 95 caught** (`.scratch/seventh/mutate.py`, by the cases of `listeners_tests.kama`, `split_tests.kama` and fifteen
more groups, natively in debug), and **all 9 of the bench's** (`.scratch/seventh/bench.sh`, by `bench offline`). The four
it misses change no sample, only the work done for it: a listener of no weight given a share of 0, or asked what its mask hears;
and a voice on the head worked as if its listener moved, by either of two readings. 17 were missed at first, one of them
because kama refused it and it had to be written another way, and the cases that catch them now are those § Tests says were
written for the mutations, and a row added to each of two others.

What they changed:
- **The law** (16): a weight past either end taken as it is; the nearest the farthest, or the later of two as near; a share past
  what is left of 1, or the first taking all; what counts for a side by its gain, or without the gain at the farthest it is
  heard; a pan kept in its own speaker put in the other; and out of every range, no inverse square, or one of another reach.
- **The table of ears** (34): worked once and never again, or for the first alone; each of its four flags always, never, or the
  last listener's; the mask or the weight not asked; a head's gain without its weights, or past 1; a cone or the air by one of
  two alone, or undivided; a side's share lost; and a stereo voice among two by the mono law, its cone or its blend left out.
- **The lower tier** (12): every listener whole by default; the mask's default; a listener's parameters the first's; an index at
  either end; either capacity past its range, and the page's not sent; and a make's room and its mask.
- **The mixer's** (37): a weight's glide begun at 0, ended at once, never ended or never begun; a voice virtual by the weight
  heard, or by the one set, alone; a curve worked for a weight or a place that changed nothing, or not for one that did; an
  angle the long way round, or a share not weighed; what is on the head by the listener's place, its turn or its speed; an
  emitter's two not sent, or not sent again to a node played before; and a listener past the first never told its first values.

### A sound's placing settings set as it plays (AUD-30's second part, step 7b, decision 134, 2026-12-30)

Four of the five `emitters` cases (`tests/src/retuned_tests.kama`) were red against setters that kept what was set and
told no mixer. The fifth, what is refused, was green on its first run, and is proved here.

**36 mutations: 36 caught** (by the cases of `emitters` and `pool`, natively in debug), one only once the case of a full
backlog played a voice of the sound nowhere first, which must take no command. One more took out a line that no case could
miss: a voice noted at its play how often its sound had been set, which its first update finds out at no difference, so
the line is gone. Three change only what an update does and nothing it answers, a voice asked again whose settings have not
moved, so they are dropped as the same program.

What they changed:
- **The setters** (12): each keeping nothing, four of them setting another, and one refused by none, or after it was kept.
- **What is shared** (3): the change not counted, not kept, or not said.
- **What is refused** (8): each end of each range, and the two spreads not asked.
- **What a voice takes** (8): each of its six settings left as it was, none taken, or a voice played nowhere set too.
- **When** (5): never owed or never asked; a refused command not tried again; the first voice node passed over; and a
  play that sets none.

### How the bench's script hears (AUD-61, 2026-12-31)

The script run at a slow page's pace was red, 18 of its 31 holds, against a level averaged over the readings there were, and
the page was red in Chrome for Testing with each of its refreshes held up by 150 ms, 7 of its 31, as on CI's hosted Mac.

**27 mutations: 26 caught** (`.scratch/pace/mut.sh`, by `bench offline`, natively in debug). **One is the same program**
there: each reading said to be from the update before, since only the time between two is asked; its output is the same with
the mixer's picks seeded.

The slow pace, drawn after 0.1 s and 1.0 s by turns, was chosen by them, of 1,260 swept, as one at which the act's own time
left out, the loop's once round left out, and a silent source not waited for are each caught. The run draws as a page does:
what is asked for at a draw lands once that draw has read, and the context goes on by itself until the next. The sounds'
picks are not seeded, and 1,500 runs passed.

Three scripts before it passed at the pace they were written by and failed elsewhere: one kept a reading from before its act
had come in, red in a page slowed by 250 ms; one held a footstep's loudest sample for as long as one waits for the next, so
an ear could hold one step while the other held the next, 3 runs in 200; and one held it for longer still. So how a source
leans is asked of no held sample.

What they changed:
- **The meter's** (8): its hold none, shorter or longer; its release; and an ear's loudest sample the other's or its RMS.
- **When it is read** (2): the time of a reading lost, or the update's before.
- **What is shown** (2): an ear's RMS the other's.
- **What is waited for** (12): the act's own time, the loop once round, or all of it left out, and the loop half as long; a
  silent source not waited for, or known by one ear; one that is due waited for though it is heard, or none known as due;
  one that is not, waited for; and the first reading after the act not taken for its time, or never known, or taken for
  another act's.
- **What it is held to** (3): how loud it was before not kept, or in one ear alone, or by its RMS.

### `examples/bench` (AUD-61, AUD-30's second part, step 7b, 2026-12-30)

**33 mutations: 33 caught** (`.scratch/bench/mutate.py`): 19 of the bench's model by `bench offline`, natively in debug, and
14 of its page by `bench check` in the pinned Chrome for Testing. Three were missed at first, and each gave the script what
it lacked: a source dragged losing the height it was raised to, a loop turned off that went on sounding, and a page that
never wrote its text, which the check had asked it to write.

What they changed:
- **What an act does** (12): a source's place crossed, or its height lost, flipped or taking its place with it; on for off,
  and a voice left sounding; each spread on with the narrowing off, or one of them left; a setting not set, or on two of
  the four sources; the volume's own; and a source heard past its bus's meter.
- **What is read, and when a source plays** (7): each ear the other's; a level held for good, or not at all; a loop begun
  again and again, and a sound played once.
- **The page's hand** (9): a drag crossed, unsent, by another scale or never let go; and a switch, a height, a setting, the
  narrowing or the volume sent as another.
- **The page's words** (5): the ears crossed, one place said for the distance, above for below, two angles crossed on the
  way, and the text never written.

### A voice held at its `maxDistance` (AUD-30's second part, step 7c, decision 134, 2026-12-30)

Four of the five cases (`tests/src/held_tests.kama`) were red against a stub that held nothing. The fifth, a curve by
distance alone, was green on its first run, the package having had it since step 6e1, and is proved here.

**26 mutations: 26 caught** (by the cases of `held_tests.kama`, `spatial_tests.kama` and `voice_node_tests.kama`, natively
in debug).

What they changed:
- **The hold** (9): none; "linear" held too, which its formula does at its farther distance; "inverse" alone, or
  "exponential"; at the `refDistance`; nearer than the `maxDistance` in place of past it; not where the two are the wrong way
  round; a `refDistance` past it; and not at the default.
- **Who is held** (4): a panner, by its rules or by its order in the engine; no voice; and each as the other.
- **What a voice is panned by** (4): its two distances swapped, its distance, its rolloff or its model lost.
- **What `heldDistanceGain` answers** (4), the same four.
- **What a mixer weighs by** (3): its `maxDistance`, its `refDistance` or its rolloff the default.
- **A curve alone** (2): a rolloff of 0 left at 1 as its voice is placed, or as its record is read.

**And 4 of the bench's two settings: 4 caught** (`.scratch/bench/mutate.py`): neither set, one set as the other, and a bench
that begins with a `maxDistance` that holds, which was missed until the drag past the listener held how much louder it is.
