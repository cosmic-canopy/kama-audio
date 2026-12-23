// examples/sfx/tools/make-wavs.mjs: examples/sfx's sounds, written once and committed as the example's assets (AUD-30's
// step 7): four footsteps, step-1.wav to step-4.wav, 0.12 s each, two shots, shot-1.wav and shot-2.wav, 0.5 s each, and
// a bed, bed.wav, a loop of 0.5 s (AUD-30's step 3b), every one mono, 16-bit PCM, 48 kHz. node 22 or later; no npm
// packages.
//
//   node examples/sfx/tools/make-wavs.mjs write <folder>   writes the seven files, run on purpose; their diff is reviewed
//   node examples/sfx/tools/make-wavs.mjs check <folder>   whether the folder's seven are the script's; tools/test.sh runs it
//
// Each is seeded noise, xorshift64 with shifts 13, 7 and 17 as the loop's, through a one-pole lowpass, y += a (x - y),
// under an envelope that rises linearly over its attack and then falls by a fixed factor each frame. Every step is one
// IEEE-754 addition, subtraction, multiplication or division, each exactly rounded, and Math.round, so every machine's
// node writes the same bytes: no Math.exp or Math.sin, whose last bit an engine may choose. A footstep is dull, its
// lowpass low; a shot bright and long. The bed is duller still, at one level throughout, and loops with no seam: its
// noise made `crossfade` frames past its end, and those frames faded linearly into its first, frame f of them taken as
// its own times f / crossfade plus the one `frames` after it times the rest, so its last frame runs on into its first.
//
// Exit 0 with an `ok` line; else one FAIL line, and exit 1. A wrong command line exits 2.

import fs from 'node:fs';
import path from 'node:path';

const RATE = 48000;
const HEADER = 44;
const MASK = (1n << 64n) - 1n;

// The seven sounds: a name, its frames, the noise's seed, the lowpass's coefficient, the attack's frames, the factor the
// envelope falls by each frame after it, and its peak; the bed's level is its peak throughout, its attack 0 and its fall
// 1, and `crossfade` the frames its loop's end is faded into its start over.
const SOUNDS = [
    { name: 'step-1', frames: 5760, seed: 3141592653589793238n, lowpass: 0.06, attack: 96, fall: 0.9985, peak: 3.6 },
    { name: 'step-2', frames: 5760, seed: 2718281828459045235n, lowpass: 0.09, attack: 72, fall: 0.9982, peak: 2.8 },
    { name: 'step-3', frames: 5760, seed: 1414213562373095048n, lowpass: 0.12, attack: 120, fall: 0.9987, peak: 2.4 },
    { name: 'step-4', frames: 5760, seed: 1732050807568877293n, lowpass: 0.15, attack: 84, fall: 0.9984, peak: 2.2 },
    { name: 'shot-1', frames: 24000, seed: 6180339887498948482n, lowpass: 0.6, attack: 24, fall: 0.99975, peak: 0.9 },
    { name: 'shot-2', frames: 24000, seed: 5772156649015328606n, lowpass: 0.5, attack: 32, fall: 0.9997, peak: 0.85 },
    { name: 'bed', frames: 24000, seed: 6931471805599453094n, lowpass: 0.02, attack: 0, fall: 1, peak: 3, crossfade: 2400 },
];

const n = (v) => v.toLocaleString('en-US');

// One sound's bytes: a canonical 44-byte RIFF/WAVE header, then its frames, little-endian.
function made(s) {
    const data = s.frames * 2;
    const b = Buffer.alloc(HEADER + data);
    b.write('RIFF', 0, 'latin1');
    b.writeUInt32LE(36 + data, 4);
    b.write('WAVE', 8, 'latin1');
    b.write('fmt ', 12, 'latin1');
    b.writeUInt32LE(16, 16);                // the fmt chunk's size
    b.writeUInt16LE(1, 20);                 // PCM
    b.writeUInt16LE(1, 22);                 // mono
    b.writeUInt32LE(RATE, 24);
    b.writeUInt32LE(RATE * 2, 28);          // bytes a second
    b.writeUInt16LE(2, 32);                 // a frame's bytes
    b.writeUInt16LE(16, 34);
    b.write('data', 36, 'latin1');
    b.writeUInt32LE(data, 40);
    const past = s.crossfade || 0;
    const samples = new Array(s.frames + past);
    let x = s.seed;
    let y = 0;
    let level = s.peak;
    for (let f = 0; f < s.frames + past; f++) {
        x ^= (x << 13n) & MASK;
        x ^= x >> 7n;
        x ^= (x << 17n) & MASK;
        const noise = Number(x >> 48n) / 32768 - 1;        // in [-1, 1), exactly
        y = y + s.lowpass * (noise - y);
        let envelope;
        if (f < s.attack) {
            envelope = s.peak * (f + 1) / s.attack;
        } else {
            envelope = level;
            level = level * s.fall;
        }
        samples[f] = y * envelope;
    }
    for (let f = 0; f < s.frames; f++) {
        const t = f < past ? f / past : 1;
        const sample = f < past ? samples[f] * t + samples[s.frames + f] * (1 - t) : samples[f];
        const v = Math.round(sample * 32767);
        b.writeInt16LE(Math.max(-32768, Math.min(32767, v)), HEADER + 2 * f);
    }
    return b;
}

const [command, folder] = process.argv.slice(2);
if (!['write', 'check'].includes(command) || !folder || process.argv.length !== 4) {
    console.error('usage: node examples/sfx/tools/make-wavs.mjs write <folder> | check <folder>');
    process.exit(2);
}
if (command === 'write') {
    fs.mkdirSync(folder, { recursive: true });
    for (const s of SOUNDS) fs.writeFileSync(path.join(folder, `${s.name}.wav`), made(s));
    console.log(`ok   sfx's sounds: wrote ${SOUNDS.length} files in ${folder}, mono 16-bit at ${n(RATE)} Hz`);
    process.exit(0);
}
for (const s of SOUNDS) {
    const file = path.join(folder, `${s.name}.wav`);
    let b;
    try {
        b = fs.readFileSync(file);
    } catch (e) {
        console.log(`FAIL sfx's sounds: ${file}: ${e.code === 'ENOENT' ? 'there is no such file' : e.message}`);
        process.exit(1);
    }
    const want = made(s);
    if (b.length !== want.length) {
        console.log(`FAIL sfx's sounds: ${file} is ${n(b.length)} bytes, where its script writes ${n(want.length)}`);
        process.exit(1);
    }
    const at = b.findIndex((v, i) => v !== want[i]);
    if (at >= 0) {
        console.log(`FAIL sfx's sounds: ${file} is not the file its script writes, its first difference at byte ${at}`);
        process.exit(1);
    }
}
console.log(`ok   sfx's sounds: the ${SOUNDS.length} files in ${folder} are their script's, mono 16-bit at ${n(RATE)} Hz`);
