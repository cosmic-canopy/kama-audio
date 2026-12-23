// tools/loop-cost.mjs: an example's costs compared with their record, examples/<example>/cost.json: examples/loop's
// (AUD-29's Done, step 6; AGENTS.audio.md decisions 90, 98 and 99), whose name it keeps, and examples/sfx's (AUD-30's
// step 7). Each example's harness's `cost` run prints them; tools/test.sh compares them here, and tools/update-loop-cost.sh
// writes them. node 22 or later; no npm packages.
//
//   node tools/loop-cost.mjs memory check [--example <name>] <record.json> <leg> <part>=<bytes>...
//   node tools/loop-cost.mjs memory record [--example <name>] <record.json> <leg> <kama> <why> <part>=<bytes>...
//   node tools/loop-cost.mjs time check [--example <name>] <record.json> <machine> <leg> render=<ms> decode=<ms>
//   node tools/loop-cost.mjs time record [--example <name>] <record.json> <machine> <about> <kama> <emcc> <why> <leg>.<what>=<ms>,...
//   node tools/loop-cost.mjs instructions check [--example <name>] <record.json> <required|optional> <arch> <cc> <libc> <valgrind> runs=<n>,<n>,<n>
//   node tools/loop-cost.mjs instructions record [--example <name>] <record.json> <arch> <cc> <libc> <valgrind> <kama> <why> runs=<n>,<n>,<n>
//
// `--example` names the example whose record it is, the loop's by default: its memory's parts are its own, the loop's
// `context` and `buffer`, sfx's `context`, `mixer` and `buffers`, and every way to write its record says its name.
//
// **Memory** is what the offline context at the example's options and what it plays draw from a counted `AudioMemory`:
// the same bytes on every run at a pointer width, so a leg is a width, `native` (64-bit) or `wasm` (wasm32). It is held as
// the web code is: above the last entry fails, saying by how much; below it passes and says to lower the record, so the
// record keeps telling growth (decision 96: "a way to detect when we grow and make sure we understand why").
//
// **Times** are information, never a failure (decision 98, amended 2026-12-14): a time is a machine's and its load's, and
// this Mac's render reads 20 % slower while another session's suite runs. They are ms of one core per second of audio,
// each run's the median of its 3 timed renders (or decodes). Each machine records its own, under the name it gives itself
// in KAMA_AUDIO_MACHINE, from 5 runs. On a named machine with a record, a time is compared with the record's band, the
// median of its runs give or take three times their spread plus the thousandth a run is printed to: over it says `warn`,
// under it says to lower the record, and either way the check passes. A named machine the record lacks warns; an unnamed
// one, CI's shared runners among them, is noted. What fails is a broken measurement: no time, or a time of nothing.
//
// **Instructions** hold the render's CPU work where a time cannot (AUD-45): the instructions the render executes a second
// of audio, counted by Valgrind's cachegrind on a simulated processor, which no load moves, three runs a count. A count
// is a toolchain's: the processor's architecture, the C compiler kama builds with, the C library and Valgrind, each as it
// names itself, since another compiler or C library makes another program. It is held to the record's last entry on its
// own toolchain, as the memory is to its leg's, the entry's runs' median give or take three times their spread, which is
// none where the count is exact: above it fails, saying by how much; below it passes and says to lower the record. A
// toolchain the record lacks fails where the count is `required`, as on CI's Linux job, and warns elsewhere.
import fs from 'node:fs';

const listed = xs => (xs.length < 2 ? xs.join('') : `${xs.slice(0, -1).join(', ')} and ${xs[xs.length - 1]}`);

// Each example: what its record says it is, how its costs are named, and its memory's parts.
const EXAMPLES = {
    loop: {
        who: "the loop's",
        how: 'tools/update-loop-cost.sh',
        memoryParts: ['context', 'buffer'],
        measures: "examples/loop's costs (AGENTS.audio.md decisions 90, 98 and 99), measured by its harness's `loop cost` " +
            '(tools/loop-cost.mjs): the memory the offline context at the loop\'s options and its decoded buffer draw, ' +
            'a leg a pointer width; the render and decode in ms of one core a second of audio, a machine each; and the ' +
            "render's instructions a second of audio, a toolchain each. Each entry is what the loop cost when it was " +
            'written, and why.',
        instructions: "the instructions the loop's offline render executes a second of audio, counted by " +
            "Valgrind's cachegrind (`loop count` at 2 s and at 4 s, the difference over the 2 s between them), three runs an " +
            'entry, each entry a toolchain\'s: the processor\'s architecture, the C compiler, the C library and Valgrind (AUD-45)',
    },
    sfx: {
        who: "sfx's",
        how: 'tools/update-loop-cost.sh --example sfx',
        memoryParts: ['context', 'mixer', 'buffers'],
        measures: "examples/sfx's costs (AUD-30's step 7; AGENTS.audio.md decisions 90 and 98), measured by its " +
            "harness's `sfx cost` (tools/loop-cost.mjs): the memory the offline context at the scene's options, the mixer " +
            "at its options with the scene's buses, sounds and walker, and its seven sounds' decoded buffers draw, a leg a " +
            'pointer width; the scene\'s render and its sounds\' decode in ms of one core a second of audio, a machine ' +
            "each; and the scene's render's instructions a second of audio, a toolchain each. Each entry is what sfx " +
            'cost when it was written, and why.',
        instructions: "the instructions sfx's offline render of its scene executes a second of audio, counted by " +
            "Valgrind's cachegrind (`sfx count` at 2 and at 4 times the scene, the difference over the 6 s between them), " +
            'three runs an entry, each entry a toolchain\'s: the processor\'s architecture, the C compiler, the C library ' +
            'and Valgrind (AUD-45)',
    },
};
let example = EXAMPLES.loop;
let RECORD_HOW = {};
let MEMORY_PARTS = [];
function chosen(name) {
    example = EXAMPLES[name];
    RECORD_HOW = {
        memory: `${example.how} memory "<why>"`,
        time: `${example.how} times "<why>"`,
        instructions: `${example.how} instructions "<why>"`,
    };
    MEMORY_PARTS = example.memoryParts;
}
chosen('loop');
const MEMORY_LEGS = {
    native: 'a native build at --release, 64-bit',
    wasm: 'a wasm build at --release under node, wasm32',
};
const TIME_LEGS = {
    native: 'a native build at --release (-O3)',
    wasm: 'a wasm build at --release (-O3) under node',
    'wasm-oz': 'a wasm build at --release, optimized for size (-Oz), under node: recorded beside, never compared',
};
const COMPARED_TIMES = ['native', 'wasm'];
const TIME_PARTS = ['render', 'decode'];
const RUNS = 5;

const today = () => {
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
};

// `<name>=<value>` arguments, each name one of `names` and given once, every one of them given: values parsed by
// `parse`, which returns undefined for one it refuses.
function named(args, names, parse, what) {
    const got = {};
    for (const a of args) {
        const m = /^([^=]+)=(.*)$/.exec(a);
        if (!m) return { why: `FAIL '${a}' is not <name>=<${what}>` };
        if (!names.includes(m[1])) return { why: `FAIL '${m[1]}' is not one of ${listed(names)}` };
        if (Object.hasOwn(got, m[1])) return { why: `FAIL ${m[1]} is given twice` };
        const v = parse(m[2]);
        if (v === undefined) return { why: `FAIL ${m[1]}=${m[2]} is not ${what}` };
        got[m[1]] = v;
    }
    const missing = names.filter(n => !Object.hasOwn(got, n));
    if (missing.length > 0) return { why: `FAIL ${listed(missing)} not given` };
    return { got };
}
const bytesOf = s => (/^[0-9]+$/.test(s) && Number(s) > 0 ? Number(s) : undefined);
const msOf = s => (/^[0-9]+(\.[0-9]+)?$/.test(s) ? Number(s) : undefined);

function readFile(file, how, starting) {
    if (!fs.existsSync(file)) return starting ? { record: null } : { why: `FAIL no record at ${file}: write one with ${how}` };
    let record;
    try { record = JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return { why: `FAIL the record at ${file} is not JSON` }; }
    if (!record || typeof record !== 'object') return { why: `FAIL the record at ${file} is not an object` };
    return { record };
}

// ---- memory -------------------------------------------------------------------------------------------------------------

function lastMemory(record, file, leg, starting) {
    const m = record && record.memory && record.memory[leg];
    if (!m) return starting ? { last: null } : { why: `FAIL the record at ${file} has no memory for the ${leg} leg: write it with ${RECORD_HOW.memory}` };
    if (!Array.isArray(m.history) || m.history.length === 0) {
        return starting ? { last: null } : { why: `FAIL the record's memory for the ${leg} leg has no entry: write one with ${RECORD_HOW.memory}` };
    }
    const last = m.history[m.history.length - 1];
    const of = `the ${leg} leg's last memory entry, of ${last && last.date},`;
    if (!last || !MEMORY_PARTS.every(p => Number.isInteger(last[p]) && last[p] > 0)) return { why: `FAIL ${of} does not give ${listed(MEMORY_PARTS)} as byte counts` };
    if (typeof last.why !== 'string' || last.why.trim() === '') return { why: `FAIL ${of} gives no reason` };
    return { last };
}

function memoryCheck(file, leg, args) {
    if (!Object.hasOwn(MEMORY_LEGS, leg)) return [`FAIL '${leg}' is not a memory leg: they are ${Object.keys(MEMORY_LEGS).join(' and ')}`, 1];
    const n = named(args, MEMORY_PARTS, bytesOf, 'a byte count');
    if (n.why) return [n.why, 1];
    const f = readFile(file, RECORD_HOW.memory, false);
    if (f.why) return [f.why, 1];
    const r = lastMemory(f.record, file, leg, false);
    if (r.why) return [r.why, 1];
    const at = `${example.who} memory on the ${leg} leg, ${saidMemory(n.got)}`;
    const over = MEMORY_PARTS.filter(p => n.got[p] > r.last[p]).map(p => `its ${p} ${n.got[p] - r.last[p]} B over its record's ${r.last[p]} B`);
    if (over.length > 0) return [`FAIL ${at}: ${over.join(', ')}: raising the record takes a written reason (${RECORD_HOW.memory})`, 1];
    const under = MEMORY_PARTS.filter(p => n.got[p] < r.last[p]).map(p => `its ${p} ${r.last[p] - n.got[p]} B under its record's ${r.last[p]} B`);
    if (under.length > 0) return [`ok   ${at}: ${under.join(', ')}: lower the record (${RECORD_HOW.memory})`, 0];
    return [`ok   ${at}, as its record says`, 0];
}

function memoryRecord(file, leg, kama, why, args) {
    if (typeof why !== 'string' || why.trim() === '') return ['FAIL a record takes a written reason', 1];
    if (!Object.hasOwn(MEMORY_LEGS, leg)) return [`FAIL '${leg}' is not a memory leg: they are ${Object.keys(MEMORY_LEGS).join(' and ')}`, 1];
    const n = named(args, MEMORY_PARTS, bytesOf, 'a byte count');
    if (n.why) return [n.why, 1];
    // A record that cannot be read is never overwritten, nor one whose last entry is broken: a person looks at it first.
    const f = readFile(file, RECORD_HOW.memory, true);
    if (f.why) return [f.why, 1];
    const r = lastMemory(f.record, file, leg, true);
    if (r.why) return [r.why, 1];
    if (r.last && MEMORY_PARTS.every(p => r.last[p] === n.got[p])) {
        return [`FAIL the record already says ${listed(MEMORY_PARTS.map(p => `${n.got[p]} B`))} for the ${leg} leg`, 1];
    }
    const rec = f.record || fresh();
    if (!rec.memory) rec.memory = {};
    if (!rec.memory[leg]) rec.memory[leg] = { measures: MEMORY_LEGS[leg], history: [] };
    rec.memory[leg].history.push({ date: today(), kama, ...Object.fromEntries(MEMORY_PARTS.map(p => [p, n.got[p]])), why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const before = r.last ? `, where it said ${listed(MEMORY_PARTS.map(p => `${r.last[p]} B`))}` : '';
    return [`recorded ${example.who} memory on the ${leg} leg, ${saidMemory(n.got)}, in ${file}${before}`, 0];
}

// A memory's parts as said: `its context <n> B and its buffer <n> B`, the example's parts in order.
function saidMemory(got) { return listed(MEMORY_PARTS.map(p => `its ${p} ${got[p]} B`)); }

// ---- times --------------------------------------------------------------------------------------------------------------

const median = xs => [...xs].sort((a, b) => a - b)[Math.floor(xs.length / 2)];
const fixed = x => x.toFixed(3);

// A recorded time's band: the runs' median, give or take three times the runs' spread plus the thousandth a run is
// printed to, each bound to that thousandth. A run is compared with it, never failed by it.
const thousandth = x => Math.round(x * 1000) / 1000;
function timeBand(runs) {
    const spread = Math.max(...runs) - Math.min(...runs);
    const mid = median(runs);
    const allow = 3 * spread + 0.001;
    return { mid, limit: thousandth(mid + allow), least: thousandth(mid - allow) };
}

function lastTimes(record, file, machine) {
    const m = record.times[machine];
    if (!Array.isArray(m.history) || m.history.length === 0) return { why: `FAIL the record's times for the machine ${machine} have no entry: write one with ${RECORD_HOW.time}` };
    const last = m.history[m.history.length - 1];
    const of = `the machine ${machine}'s last times, of ${last && last.date},`;
    if (!last || typeof last.legs !== 'object' || last.legs === null) return { why: `FAIL ${of} give no legs` };
    for (const leg of COMPARED_TIMES) {
        for (const p of TIME_PARTS) {
            const runs = last.legs[leg] && last.legs[leg][p];
            if (!Array.isArray(runs) || runs.length < 3 || !runs.every(x => typeof x === 'number' && x > 0)) {
                return { why: `FAIL ${of} do not give the ${leg} leg's ${p} as 3 or more runs in ms` };
            }
        }
    }
    if (typeof last.why !== 'string' || last.why.trim() === '') return { why: `FAIL ${of} give no reason` };
    return { last };
}

function timeCheck(file, machine, leg, args) {
    if (!COMPARED_TIMES.includes(leg)) return [`FAIL '${leg}' is not a leg whose times are compared: they are ${COMPARED_TIMES.join(' and ')}`, 1];
    const n = named(args, TIME_PARTS, x => (msOf(x) > 0 ? msOf(x) : undefined), 'ms');
    if (n.why) return [n.why, 1];
    const at = `${example.who} times on the ${leg} leg, its render ${fixed(n.got.render)} ms and its decode ${fixed(n.got.decode)} ms of one core a second of audio`;
    if (machine === '') return [`note ${at}: no machine is named (KAMA_AUDIO_MACHINE), so they are compared with no record (decision 98)`, 0];
    const f = readFile(file, RECORD_HOW.time, false);
    if (f.why) return [f.why, 1];
    if (!f.record.times || !f.record.times[machine]) {
        return [`warn ${at}: the record has no times for the machine ${machine} (KAMA_AUDIO_MACHINE): write them with ${RECORD_HOW.time}`, 0];
    }
    const r = lastTimes(f.record, file, machine);
    if (r.why) return [r.why, 1];
    const band = Object.fromEntries(TIME_PARTS.map(p => [p, timeBand(r.last.legs[leg][p])]));
    const over = TIME_PARTS.filter(p => n.got[p] > band[p].limit)
        .map(p => `its ${p} over its record's ${fixed(band[p].limit)} ms (its runs' median ${fixed(band[p].mid)})`);
    if (over.length > 0) return [`warn ${at} on ${machine}: ${over.join(', ')}`, 0];
    const under = TIME_PARTS.filter(p => n.got[p] < band[p].least).map(p => `${fixed(band[p].least)} for its ${p}`);
    if (under.length > 0) return [`ok   ${at} on ${machine}, under its record's ${under.join(' and ')}: lower the record (${RECORD_HOW.time})`, 0];
    return [`ok   ${at} on ${machine}, within its record's ${fixed(band.render.limit)} and ${fixed(band.decode.limit)}`, 0];
}

function timeRecord(file, machine, about, kama, emcc, why, args) {
    if (typeof why !== 'string' || why.trim() === '') return ['FAIL a record takes a written reason', 1];
    if (!/^[a-z0-9][a-z0-9-]*$/.test(machine)) return [`FAIL '${machine}' is not a machine's name: lowercase letters, digits and hyphens (KAMA_AUDIO_MACHINE)`, 1];
    if (typeof about !== 'string' || about.trim() === '') return [`FAIL the machine ${machine} is not described`, 1];
    if (!/^[0-9]+(\.[0-9]+)+$/.test(emcc)) return [`FAIL '${emcc}' is not an emcc version`, 1];
    const legs = {};
    for (const a of args) {
        const m = /^([a-z-]+)\.([a-z]+)=(.*)$/.exec(a);
        if (!m) return [`FAIL '${a}' is not <leg>.<what>=<ms>,<ms>,...`, 1];
        if (!Object.hasOwn(TIME_LEGS, m[1])) return [`FAIL '${m[1]}' is not a time's leg: they are ${Object.keys(TIME_LEGS).join(', ')}`, 1];
        if (!TIME_PARTS.includes(m[2])) return [`FAIL '${m[2]}' is not one of ${TIME_PARTS.join(' and ')}`, 1];
        const runs = m[3].split(',').map(msOf);
        if (runs.length !== RUNS || runs.some(x => x === undefined || x === 0)) return [`FAIL ${m[1]}.${m[2]} takes ${RUNS} runs in ms, not '${m[3]}'`, 1];
        legs[m[1]] = legs[m[1]] || {};
        if (Object.hasOwn(legs[m[1]], m[2])) return [`FAIL ${m[1]}.${m[2]} is given twice`, 1];
        legs[m[1]][m[2]] = runs;
    }
    for (const leg of Object.keys(TIME_LEGS)) {
        for (const p of TIME_PARTS) {
            if (!legs[leg] || !legs[leg][p]) return [`FAIL ${leg}.${p} not given`, 1];
        }
    }
    const f = readFile(file, RECORD_HOW.time, true);
    if (f.why) return [f.why, 1];
    const rec = f.record || fresh();
    if (!rec.times) rec.times = {};
    if (!rec.times[machine]) rec.times[machine] = { about: about.trim(), history: [] };
    rec.times[machine].about = about.trim();
    rec.times[machine].history.push({ date: today(), kama, emcc, legs, why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const said = Object.keys(TIME_LEGS).map(l => `${l} ${fixed(median(legs[l].render))}`).join(', ');
    return [`recorded ${example.who} times on ${machine}, its render's medians ${said} ms of one core a second of audio, in ${file}`, 0];
}

// ---- instructions -------------------------------------------------------------------------------------------------------

const COUNTED_RUNS = 3;
const TOOLCHAIN = ['arch', 'cc', 'libc', 'valgrind'];
const toolchainOf = (arch, cc, libc, valgrind) => ({ arch, cc, libc, valgrind });
const saidToolchain = t => `${t.arch}, ${t.cc}, ${t.libc} and ${t.valgrind}`;
const sameToolchain = (a, b) => TOOLCHAIN.every(k => a[k] === b[k]);
const countOf = s => (/^[0-9]+$/.test(s) && Number(s) > 0 && Number.isSafeInteger(Number(s)) ? Number(s) : undefined);

// `runs=<n>,<n>,<n>`, the only argument a count takes: COUNTED_RUNS whole numbers of instructions.
function countedRuns(args) {
    if (args.length === 0) return { why: 'FAIL runs not given' };
    const m = args.length === 1 ? /^runs=(.*)$/.exec(args[0]) : null;
    if (!m) return { why: `FAIL '${args.join(' ')}' is not runs=<n>,<n>,<n>` };
    const runs = m[1].split(',').map(countOf);
    if (runs.length !== COUNTED_RUNS || runs.some(x => x === undefined)) {
        return { why: `FAIL runs takes ${COUNTED_RUNS} counts, each a whole number of instructions, not '${m[1]}'` };
    }
    return { runs };
}

function namedToolchain(t) {
    if (!TOOLCHAIN.every(k => typeof t[k] === 'string' && t[k].trim() !== '')) {
        return 'FAIL the toolchain is not named: its architecture, C compiler, C library and Valgrind are each given';
    }
    return '';
}

// The record's last count on toolchain `t`, or null; or why the record cannot be used.
function lastCount(record, t) {
    const h = record && record.instructions && record.instructions.history;
    const mine = Array.isArray(h) ? h.filter(e => e && sameToolchain(e, t)) : [];
    if (mine.length === 0) {
        const all = Array.isArray(h) ? h.filter(e => e && TOOLCHAIN.every(k => typeof e[k] === 'string')) : [];
        return { last: null, other: all.length > 0 ? all[all.length - 1] : null };
    }
    const last = mine[mine.length - 1];
    const of = `the last count on ${saidToolchain(t)}, of ${last.date},`;
    if (!Array.isArray(last.runs) || last.runs.length !== COUNTED_RUNS || !last.runs.every(x => Number.isSafeInteger(x) && x > 0)) {
        return { why: `FAIL ${of} does not give ${COUNTED_RUNS} runs, each a whole number of instructions` };
    }
    if (typeof last.why !== 'string' || last.why.trim() === '') return { why: `FAIL ${of} gives no reason` };
    return { last };
}

function countBand(runs) {
    const spread = Math.max(...runs) - Math.min(...runs);
    const mid = median(runs);
    return { mid, limit: mid + 3 * spread, least: mid - 3 * spread };
}
// A difference as a percentage of what it differs from: to a hundredth, or to two figures where it is smaller.
const percent = (d, of) => {
    const p = (100 * d) / of;
    return `${p >= 0.01 ? p.toFixed(2) : p.toPrecision(2)} %`;
};

function instructionsCheck(file, need, t, args) {
    if (need !== 'required' && need !== 'optional') return [`FAIL '${need}' is neither required nor optional`, 1];
    const named = namedToolchain(t);
    if (named) return [named, 1];
    const c = countedRuns(args);
    if (c.why) return [c.why, 1];
    const f = readFile(file, RECORD_HOW.instructions, false);
    if (f.why) return [f.why, 1];
    const r = lastCount(f.record, t);
    if (r.why) return [r.why, 1];
    const mid = median(c.runs);
    const differ = Math.max(...c.runs) !== Math.min(...c.runs) ? ` (its runs ${listed(c.runs)})` : '';
    const at = `${example.who} render, ${mid} instructions a second of audio${differ} on ${saidToolchain(t)}`;
    if (!r.last) {
        const word = need === 'required' ? 'FAIL' : 'warn';
        const other = r.other ? `, its last on ${saidToolchain(r.other)}` : '';
        return [`${word} ${at}: the record has no count on that toolchain${other}: write one with ${RECORD_HOW.instructions}`, need === 'required' ? 1 : 0];
    }
    const band = countBand(r.last.runs);
    if (mid > band.limit) {
        return [`FAIL ${at}: ${mid - band.limit} over its record's ${band.limit} (${percent(mid - band.limit, band.limit)}): raising the record takes a written reason (${RECORD_HOW.instructions})`, 1];
    }
    if (mid < band.least) {
        return [`ok   ${at}: ${band.least - mid} under its record's ${band.least} (${percent(band.least - mid, band.least)}): lower the record (${RECORD_HOW.instructions})`, 0];
    }
    if (band.limit === band.least) return [`ok   ${at}, as its record says`, 0];
    return [`ok   ${at}, within its record's ${band.least} to ${band.limit}`, 0];
}

function instructionsRecord(file, t, kama, why, args) {
    if (typeof why !== 'string' || why.trim() === '') return ['FAIL a record takes a written reason', 1];
    const named = namedToolchain(t);
    if (named) return [named, 1];
    const c = countedRuns(args);
    if (c.why) return [c.why, 1];
    // A record that cannot be read is never overwritten, nor one whose last count here is broken: a person looks at it.
    const f = readFile(file, RECORD_HOW.instructions, true);
    if (f.why) return [f.why, 1];
    const r = lastCount(f.record, t);
    if (r.why) return [r.why, 1];
    if (r.last && r.last.runs.every((x, i) => x === c.runs[i])) {
        return [`FAIL the record already says ${listed(c.runs)} on ${saidToolchain(t)}`, 1];
    }
    const rec = f.record || fresh();
    if (!rec.instructions) rec.instructions = { measures: example.instructions, history: [] };
    if (!Array.isArray(rec.instructions.history)) rec.instructions.history = [];
    rec.instructions.history.push({ date: today(), kama, ...t, runs: c.runs, why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const before = r.last ? `, where it said ${median(r.last.runs)}` : '';
    return [`recorded ${example.who} render on ${saidToolchain(t)}, ${median(c.runs)} instructions a second of audio, in ${file}${before}`, 0];
}

function fresh() {
    return { measures: example.measures, memory: {}, times: {}, instructions: { measures: example.instructions, history: [] } };
}

let [kind, cmd, ...args] = process.argv.slice(2);
let out;
if (args[0] === '--example') {
    const name = args[1];
    if (name === undefined) out = [`FAIL --example names no example: they are ${listed(Object.keys(EXAMPLES))}`, 1];
    else if (!Object.hasOwn(EXAMPLES, name)) out = [`FAIL '${name}' is not an example: they are ${listed(Object.keys(EXAMPLES))}`, 1];
    else {
        chosen(name);
        args = args.slice(2);
    }
}
if (out) {
    // said above
} else if (kind === 'memory' && cmd === 'check' && args.length >= 2) out = memoryCheck(args[0], args[1], args.slice(2));
else if (kind === 'memory' && cmd === 'record' && args.length >= 4) out = memoryRecord(args[0], args[1], args[2], args[3], args.slice(4));
else if (kind === 'time' && cmd === 'check' && args.length >= 3) out = timeCheck(args[0], args[1], args[2], args.slice(3));
else if (kind === 'time' && cmd === 'record' && args.length >= 6) out = timeRecord(args[0], args[1], args[2], args[3], args[4], args[5], args.slice(6));
else if (kind === 'instructions' && cmd === 'check' && args.length >= 6) {
    out = instructionsCheck(args[0], args[1], toolchainOf(args[2], args[3], args[4], args[5]), args.slice(6));
} else if (kind === 'instructions' && cmd === 'record' && args.length >= 7) {
    out = instructionsRecord(args[0], toolchainOf(args[1], args[2], args[3], args[4]), args[5], args[6], args.slice(7));
}
else {
    out = ['usage: node tools/loop-cost.mjs <memory|time|instructions> <check|record> [--example <name>] ...: memory check ' +
        '<record> <leg> <part>=<B>... | memory record <record> <leg> <kama> <why> <part>=<B>... | time check <record> ' +
        '<machine> <leg> render=<ms> decode=<ms> | time record <record> <machine> <about> <kama> <emcc> <why> ' +
        '<leg>.<what>=<ms>,... | instructions check <record> <required|optional> <arch> <cc> <libc> <valgrind> ' +
        'runs=<n>,<n>,<n> | instructions record <record> <arch> <cc> <libc> <valgrind> <kama> <why> runs=<n>,<n>,<n>', 2];
}
console.log(out[0]);
process.exit(out[1]);
