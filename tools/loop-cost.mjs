// tools/loop-cost.mjs: examples/loop's costs compared with their record, examples/loop/cost.json (AUD-29's Done, step 6;
// AGENTS.audio.md decisions 90, 98 and 99). `loop cost`, the harness's run, prints them; tools/test.sh compares them here,
// and tools/update-loop-cost.sh writes them. node 22 or later; no npm packages.
//
//   node tools/loop-cost.mjs memory check <record.json> <leg> context=<bytes> buffer=<bytes>
//   node tools/loop-cost.mjs memory record <record.json> <leg> <kama> <why> context=<bytes> buffer=<bytes>
//   node tools/loop-cost.mjs time check <record.json> <machine> <leg> render=<ms> decode=<ms>
//   node tools/loop-cost.mjs time record <record.json> <machine> <about> <kama> <emcc> <why> <leg>.<what>=<ms>,<ms>,...
//
// **Memory** is what the offline context at the loop's options and its decoded buffer draw from a counted `AudioMemory`:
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
import fs from 'node:fs';

const RECORD_HOW = { memory: 'tools/update-loop-cost.sh memory "<why>"', time: 'tools/update-loop-cost.sh times "<why>"' };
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
const MEMORY_PARTS = ['context', 'buffer'];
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
        if (!names.includes(m[1])) return { why: `FAIL '${m[1]}' is not one of ${names.join(' and ')}` };
        if (Object.hasOwn(got, m[1])) return { why: `FAIL ${m[1]} is given twice` };
        const v = parse(m[2]);
        if (v === undefined) return { why: `FAIL ${m[1]}=${m[2]} is not ${what}` };
        got[m[1]] = v;
    }
    const missing = names.filter(n => !Object.hasOwn(got, n));
    if (missing.length > 0) return { why: `FAIL ${missing.join(' and ')} not given` };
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
    if (!last || !MEMORY_PARTS.every(p => Number.isInteger(last[p]) && last[p] > 0)) return { why: `FAIL ${of} does not give ${MEMORY_PARTS.join(' and ')} as byte counts` };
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
    const at = `the loop's memory on the ${leg} leg, its context ${n.got.context} B and its buffer ${n.got.buffer} B`;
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
        return [`FAIL the record already says ${n.got.context} B and ${n.got.buffer} B for the ${leg} leg`, 1];
    }
    const rec = f.record || fresh();
    if (!rec.memory) rec.memory = {};
    if (!rec.memory[leg]) rec.memory[leg] = { measures: MEMORY_LEGS[leg], history: [] };
    rec.memory[leg].history.push({ date: today(), kama, context: n.got.context, buffer: n.got.buffer, why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const before = r.last ? `, where it said ${r.last.context} B and ${r.last.buffer} B` : '';
    return [`recorded the loop's memory on the ${leg} leg, its context ${n.got.context} B and its buffer ${n.got.buffer} B, in ${file}${before}`, 0];
}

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
    const at = `the loop's times on the ${leg} leg, its render ${fixed(n.got.render)} ms and its decode ${fixed(n.got.decode)} ms of one core a second of audio`;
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
    return [`recorded the loop's times on ${machine}, its render's medians ${said} ms of one core a second of audio, in ${file}`, 0];
}

function fresh() {
    return {
        measures: "examples/loop's costs (AGENTS.audio.md decisions 90, 98 and 99), measured by its harness's `loop cost` " +
            '(tools/loop-cost.mjs): the memory the offline context at the loop\'s options and its decoded buffer draw, ' +
            'a leg a pointer width; and the render and decode in ms of one core a second of audio, a machine each. Each ' +
            'entry is what the loop cost when it was written, and why.',
        memory: {},
        times: {},
    };
}

const [kind, cmd, ...args] = process.argv.slice(2);
let out;
if (kind === 'memory' && cmd === 'check' && args.length >= 2) out = memoryCheck(args[0], args[1], args.slice(2));
else if (kind === 'memory' && cmd === 'record' && args.length >= 4) out = memoryRecord(args[0], args[1], args[2], args[3], args.slice(4));
else if (kind === 'time' && cmd === 'check' && args.length >= 3) out = timeCheck(args[0], args[1], args[2], args.slice(3));
else if (kind === 'time' && cmd === 'record' && args.length >= 6) out = timeRecord(args[0], args[1], args[2], args[3], args[4], args[5], args.slice(6));
else {
    out = ['usage: node tools/loop-cost.mjs memory check <record> <leg> context=<B> buffer=<B> | memory record <record> <leg> ' +
        '<kama> <why> context=<B> buffer=<B> | time check <record> <machine> <leg> render=<ms> decode=<ms> | time record ' +
        '<record> <machine> <about> <kama> <emcc> <why> <leg>.<what>=<ms>,...', 2];
}
console.log(out[0]);
process.exit(out[1]);
