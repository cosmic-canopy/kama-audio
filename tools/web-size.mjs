// tools/web-size.mjs: an example's player's web code as a player downloads it, on each web route, and the ratchet that
// holds each to its record (AUD-29's Done, step 6; AGENTS.audio.md decisions 90 and 96): examples/loop's, and
// examples/sfx's (AUD-30's step 7). From @kama/graphics' tools/web-size.mjs (kama-graphics e511387), which holds its cube
// the same way; here a record holds a build per route, each of named parts, since the page route's code is three files.
// node 22 or later; no npm packages.
//
//   node tools/web-size.mjs measure <file>...                                       # each file's bytes after brotli
//   node tools/web-size.mjs check [--example <name>] <record.json> <build> <emcc> <part>=<bytes>...   # held to its entry
//   node tools/web-size.mjs record [--example <name>] <record.json> <build> <kama> <emcc> <why> <part>=<bytes>...
//
// `--example` names the example whose record it is, the loop's by default: its builds are its own, and every way to
// write its record says its name.
//
// What is measured is a build's code, each part compressed by brotli at quality 11, the best a server can store ahead of
// time, without the page shell or the program's files (kyoten's research/web-baseline.md § Method); node's brotli gives
// the `brotli -q 11` command line's bytes. The page route's build (`--target WEB_PAGE`) is its wasm, its JS and its
// worklet's instance, which ships inside the page build's packed files and so is named as a part; the isolated route's
// (`--target WASM`) is its wasm and its JS. The page build is measured again with AUDIO_WAV off, `page-no-wav`, so the
// two say what the WAV decoder adds. A build's bytes are its toolchain's as much as its source's, so each entry
// names the emcc that built it, and a build is held to the last entry for its own emcc.
//
// `check` fails when the build is above its record, saying by how much: raising a record takes a written reason, as
// every budget does, and is never refused. A build below its record passes and says to lower it, so the record keeps
// telling growth (decision 96: "a way to detect when we grow and make sure we understand why and if it is a good trade
// off"). A build whose parts are not its record's fails too, naming them: a part added or dropped is written down on
// purpose. `record` appends an entry, its date, the kama and the emcc it was built with, each part's bytes, their sum
// and the reason; tools/update-web-size.sh <route> calls it.
import fs from 'node:fs';
import zlib from 'node:zlib';

// Each example's record: what it measures and each of its builds, as a new record and a new build are written.
const EXAMPLES = {
    loop: {
        measures: "examples/loop's player as a player gets it, each web route a build of its own (AGENTS.audio.md " +
            'decisions 90 and 96): each part at brotli quality 11, without the page shell or the WAV ' +
            '(tools/web-size.mjs). Each entry is a size the build had on the emcc it names, and why.',
        builds: {
            page: "the page route, `--target WEB_PAGE`, at --release with --select PART=LOOP_PLAYER: its wasm, its JS and " +
                "its worklet's instance (`--target AUDIO_WORKLET_INSTANCE --select FILES=LOOP_NO_FILES`, which the page " +
                "build packs among its files). The loop's headline (decision 96).",
            'page-no-wav': "the page route's build as `page` with AUDIO_WAV off (`--undefine AUDIO_WAV`), its buffer made " +
                "from the file's samples by the example: the page build less the WAV decoder, so the two say what it adds " +
                "(FEATURES.md's WAV row).",
            isolated: "the isolated route, `--target WASM`, at --release with --select PART=LOOP_PLAYER: its wasm and its " +
                "JS, what a threaded program ships instead.",
        },
    },
    sfx: {
        measures: "examples/sfx's player as a player gets it, each web route a build of its own (AUD-30's step 7; " +
            'AGENTS.audio.md decisions 90 and 96): each part at brotli quality 11, without the page shell or its seven ' +
            'sounds (tools/web-size.mjs). Each entry is a size the build had on the emcc it names, and why.',
        builds: {
            page: "the page route, `--target WEB_PAGE`, at --release with --select PART=SFX_PLAYER: its wasm, its JS and " +
                "its worklet's instance (`--target AUDIO_WORKLET_INSTANCE --select FILES=SFX_NO_FILES`, which the page " +
                "build packs among its files). The headline of the sound tier's rows (FEATURES.md).",
            isolated: "the isolated route, `--target WASM`, at --release with --select PART=SFX_PLAYER: its wasm and its " +
                "JS, what a threaded program ships instead.",
        },
    },
};
const listed = xs => (xs.length < 2 ? xs.join('') : `${xs.slice(0, -1).join(', ')} and ${xs[xs.length - 1]}`);
let example = 'loop';
let BUILDS = EXAMPLES.loop.builds;
let RECORD_HOW = 'tools/update-web-size.sh <route> "<why>"';

function brotli(file) {
    return zlib.brotliCompressSync(fs.readFileSync(file), {
        params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 11 },
    }).length;
}

// The parts a command was handed, `<name>=<bytes>` each, in order, or why they are not.
function partsOf(args) {
    if (args.length === 0) return { why: 'FAIL the measurement names no part' };
    const parts = [];
    for (const a of args) {
        const m = /^([^=]+)=([0-9]+)$/.exec(a);
        if (!m) return { why: `FAIL '${a}' is not a part and its bytes, <name>=<bytes>` };
        if (parts.some(p => p.name === m[1])) return { why: `FAIL the part ${m[1]} is named twice` };
        const bytes = Number(m[2]);
        if (bytes === 0) return { why: `FAIL the part ${m[1]} measured nothing` };
        parts.push({ name: m[1], bytes });
    }
    return { parts };
}

const said = parts => parts.map(p => `${p.name} ${p.bytes} B`).join(', ');
const sum = parts => parts.reduce((n, p) => n + p.bytes, 0);

// The record at `file`, its build `build` and that build's last entry for `emcc`, or why they cannot be used. With
// `starting`, `record` may begin a record, a build, or the first entry for an emcc.
function readRecord(file, build, emcc, starting) {
    if (!Object.hasOwn(BUILDS, build)) {
        const whose = example === 'loop' ? '' : ` of ${example}'s`;
        return { why: `FAIL '${build}' is not a build${whose}: they are ${listed(Object.keys(BUILDS))}` };
    }
    if (!fs.existsSync(file)) {
        return starting ? { record: null, last: null } : { why: `FAIL no record at ${file}: write one with ${RECORD_HOW}` };
    }
    let record;
    try { record = JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return { why: `FAIL the record at ${file} is not JSON` }; }
    if (!record || typeof record.builds !== 'object' || record.builds === null) return { why: `FAIL the record at ${file} has no builds` };
    const b = record.builds[build];
    if (b === undefined) {
        if (starting) return { record, last: null };
        return { why: `FAIL the record at ${file} has no ${build} build: write one with ${RECORD_HOW}` };
    }
    if (!b || !Array.isArray(b.history)) return { why: `FAIL the record's ${build} build has no history` };
    const mine = b.history.filter(e => e && e.emcc === emcc);
    if (mine.length === 0) {
        if (starting) return { record, last: null };
        const others = [...new Set(b.history.map(e => e && e.emcc))].join(', ') || 'none';
        return { why: `FAIL the record's ${build} build has no entry for emcc ${emcc} (it has ${others}): write one with ${RECORD_HOW}` };
    }
    const last = mine[mine.length - 1];
    const of = `the ${build} build's last entry for emcc ${emcc}, of ${last.date},`;
    const whole = n => Number.isInteger(n) && n > 0;
    const named = last.parts && typeof last.parts === 'object' ? Object.entries(last.parts) : [];
    if (named.length === 0 || !named.every(([, n]) => whole(n)) || !whole(last.code)) {
        return { why: `FAIL ${of} does not give its parts and its code as byte counts` };
    }
    if (typeof last.why !== 'string' || last.why.trim() === '') return { why: `FAIL ${of} gives no reason` };
    const total = named.reduce((n, [, b]) => n + b, 0);
    if (last.code !== total) return { why: `FAIL ${of} says ${last.code} B of code, where its parts are ${total} B` };
    return { record, last };
}

function check(file, build, emcc, args) {
    const m = partsOf(args);
    if (m.why) return [m.why, 1];
    const r = readRecord(file, build, emcc, false);
    if (r.why) return [r.why, 1];
    const code = sum(m.parts), limit = r.last.code;
    const theirs = Object.keys(r.last.parts).join(', '), mine = m.parts.map(p => p.name).join(', ');
    if ([...m.parts.map(p => p.name)].sort().join() !== Object.keys(r.last.parts).sort().join()) {
        return [`FAIL the ${build} build's parts are ${mine}, where its record's are ${theirs}: write the change with ${RECORD_HOW}`, 1];
    }
    const at = `the ${build} build, ${code} B of web code (${said(m.parts)}) on emcc ${emcc}`;
    if (code > limit) return [`FAIL ${at}, ${code - limit} B over its record's ${limit} B: raising the record takes a written reason (${RECORD_HOW})`, 1];
    if (code < limit) return [`ok   ${at}, ${limit - code} B under its record's ${limit} B: lower the record (${RECORD_HOW})`, 0];
    return [`ok   ${at}, as its record says`, 0];
}

function record(file, build, kama, emcc, why, args) {
    if (typeof why !== 'string' || why.trim() === '') return ['FAIL a record takes a written reason', 1];
    if (!/^[0-9]+(\.[0-9]+)+$/.test(emcc)) return [`FAIL '${emcc}' is not an emcc version`, 1];
    const m = partsOf(args);
    if (m.why) return [m.why, 1];
    // A record that cannot be read is never overwritten, nor one whose entry for this emcc is broken: a person looks
    // at it first.
    const r = readRecord(file, build, emcc, true);
    if (r.why) return [r.why, 1];
    const code = sum(m.parts);
    const rec = r.record || { measures: EXAMPLES[example].measures, builds: {} };
    if (!rec.builds[build]) rec.builds[build] = { measures: BUILDS[build], history: [] };
    const parts = Object.fromEntries(m.parts.map(p => [p.name, p.bytes]));
    const last = r.last;
    if (last && last.code === code && JSON.stringify(last.parts) === JSON.stringify(parts)) {
        return [`FAIL the record already says ${code} B (${said(m.parts)}) for the ${build} build on emcc ${emcc}`, 1];
    }
    const now = new Date();
    const date = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
    rec.builds[build].history.push({ date, kama, emcc, parts, code, why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const before = last ? `, where it said ${last.code} B` : '';
    return [`recorded the ${build} build, ${code} B of web code (${said(m.parts)}) on emcc ${emcc}, in ${file}${before}`, 0];
}

let [cmd, ...args] = process.argv.slice(2);
let out;
if ((cmd === 'check' || cmd === 'record') && args[0] === '--example') {
    const name = args[1];
    if (name === undefined) {
        out = [`FAIL --example names no example: they are ${listed(Object.keys(EXAMPLES))}`, 1];
    } else if (!Object.hasOwn(EXAMPLES, name)) {
        out = [`FAIL '${name}' is not an example: they are ${listed(Object.keys(EXAMPLES))}`, 1];
    } else {
        example = name;
        BUILDS = EXAMPLES[name].builds;
        if (name !== 'loop') RECORD_HOW = `tools/update-web-size.sh --example ${name} <route> "<why>"`;
        args = args.slice(2);
    }
}
if (out) {
    // said above
} else if (cmd === 'measure' && args.length > 0) {
    try { out = [args.map(brotli).join(' '), 0]; } catch (e) { out = [`FAIL cannot measure: ${e.message}`, 1]; }
} else if (cmd === 'check' && args.length >= 3) {
    out = check(args[0], args[1], args[2], args.slice(3));
} else if (cmd === 'record' && args.length >= 5) {
    out = record(args[0], args[1], args[2], args[3], args[4], args.slice(5));
} else {
    out = ['usage: node tools/web-size.mjs measure <file>... | check [--example <name>] <record> <build> <emcc> ' +
        '<part>=<bytes>... | record [--example <name>] <record> <build> <kama> <emcc> <why> <part>=<bytes>...', 2];
}
console.log(out[0]);
process.exit(out[1]);
