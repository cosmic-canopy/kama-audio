// examples/loop/tools/make-wav.mjs: examples/loop's WAV (AGENTS.audio.md decision 88), 1 s of the first golden's seeded
// noise, stereo, 16-bit PCM, 48 kHz, written once and committed as the example's asset. node 22 or later; no npm
// packages.
//
//   node examples/loop/tools/make-wav.mjs write <out.wav>   writes the fixture, run on purpose; its diff is reviewed
//   node examples/loop/tools/make-wav.mjs check <file.wav>  whether a file is the fixture; tools/test.sh runs it
//
// The noise is the loop-exact golden's (tests/src/loop_tests.kama, Noise): xorshift64 with shifts 13, 7 and 17 from the
// seed 88172645463325252. Each draw's top 16 bits are one sample, left then right, so a frame takes two draws and a
// sample is the golden's 24-bit step with its low 8 bits dropped.
//
// The loop plays the file's frames from first to last and back to the first, so no frame may equal the one after it,
// the last and the first among them: a seam that slips by a frame then always changes one. A stereo frame repeats with
// odds of 1 in 2^32. `write` refuses a fixture that fails that, and `check` also refuses a file that is not byte for
// byte the one `write` makes, so the committed asset cannot drift from its script.
//
// Exit 0 with an `ok` line; else one FAIL line, and exit 1. A wrong command line exits 2.

import fs from 'node:fs';

const RATE = 48000;
const CHANNELS = 2;
const FRAMES = RATE;            // 1 s
const BYTES_PER_SAMPLE = 2;
const HEADER = 44;
const DATA = FRAMES * CHANNELS * BYTES_PER_SAMPLE;
const SEED = 88172645463325252n;
const MASK = (1n << 64n) - 1n;

const n = (v) => v.toLocaleString('en-US');

// The fixture's bytes: a canonical 44-byte RIFF/WAVE header, then the frames interleaved, little-endian.
function fixture() {
    const b = Buffer.alloc(HEADER + DATA);
    b.write('RIFF', 0, 'latin1');
    b.writeUInt32LE(36 + DATA, 4);
    b.write('WAVE', 8, 'latin1');
    b.write('fmt ', 12, 'latin1');
    b.writeUInt32LE(16, 16);                                        // the fmt chunk's size
    b.writeUInt16LE(1, 20);                                         // PCM
    b.writeUInt16LE(CHANNELS, 22);
    b.writeUInt32LE(RATE, 24);
    b.writeUInt32LE(RATE * CHANNELS * BYTES_PER_SAMPLE, 28);        // bytes a second
    b.writeUInt16LE(CHANNELS * BYTES_PER_SAMPLE, 32);               // a frame's bytes
    b.writeUInt16LE(8 * BYTES_PER_SAMPLE, 34);
    b.write('data', 36, 'latin1');
    b.writeUInt32LE(DATA, 40);
    let x = SEED;
    for (let i = 0; i < FRAMES * CHANNELS; i++) {
        x ^= (x << 13n) & MASK;
        x ^= x >> 7n;
        x ^= (x << 17n) & MASK;
        b.writeInt16LE(Number(x >> 48n) - 32768, HEADER + BYTES_PER_SAMPLE * i);
    }
    return b;
}

// Why `b` is not a fixture the loop can hold, or '' when it is: its length, its header, then its neighbours.
function refusal(b, made) {
    if (b.length !== made.length) return `it is ${n(b.length)} bytes, where the fixture is ${n(made.length)}`;
    for (let i = 0; i < HEADER; i++) {
        if (b[i] !== made[i]) {
            return `its header is not ${n(RATE)} Hz stereo 16-bit PCM's with ${n(DATA)} bytes of data, its first difference at byte ${i}`;
        }
    }
    const frame = CHANNELS * BYTES_PER_SAMPLE;
    for (let f = 0; f < FRAMES; f++) {
        const g = (f + 1) % FRAMES;
        if (b.compare(b, HEADER + frame * g, HEADER + frame * (g + 1), HEADER + frame * f, HEADER + frame * (f + 1)) === 0) {
            return `frames ${f} and ${g} are equal, so a seam there would not show`;
        }
    }
    return '';
}

const [command, file] = process.argv.slice(2);
if (!['write', 'check'].includes(command) || !file || process.argv.length !== 4) {
    console.error('usage: node examples/loop/tools/make-wav.mjs write <out.wav> | check <file.wav>');
    process.exit(2);
}
const made = fixture();
const mine = refusal(made, made);
if (mine) {
    console.log(`FAIL loop.wav: the script's own fixture: ${mine}`);
    process.exit(1);
}
if (command === 'write') {
    fs.writeFileSync(file, made);
    console.log(`ok   loop.wav: wrote ${file}, ${n(FRAMES)} frames of stereo 16-bit at ${n(RATE)} Hz, no frame equal to the one after it`);
    process.exit(0);
}
let b;
try {
    b = fs.readFileSync(file);
} catch (e) {
    console.log(`FAIL loop.wav: ${file}: ${e.code === 'ENOENT' ? 'there is no such file' : e.message}`);
    process.exit(1);
}
let why = refusal(b, made);
if (!why) {
    const at = b.findIndex((v, i) => v !== made[i]);
    if (at >= 0) why = `it is not the fixture its script writes, its first difference at byte ${at}`;
}
if (why) {
    console.log(`FAIL loop.wav: ${file}: ${why}`);
    process.exit(1);
}
console.log(`ok   loop.wav: ${file} is its script's, ${n(FRAMES)} frames of stereo 16-bit at ${n(RATE)} Hz, no frame equal to the one after it`);
