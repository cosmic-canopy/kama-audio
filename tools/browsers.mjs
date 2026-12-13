// tools/browsers.mjs: the browsers @kama/audio's gate runs the web device's cases in under `kama run --target WASM
// --headless` (AGENTS.audio.md decision 64), and what each is started with. Copied from kyoten's, since each package
// keeps its own: its list is kyoten's, and its flags are this package's own (below). node 22 or later; no npm packages.
//
//   node tools/browsers.mjs run              # one path a line: Edge and Chrome as installed, then the newest Firefox and
//                                            # the newest Chrome for Testing pinned under $KAMA_BROWSERS (~/browsers)
//   node tools/browsers.mjs flags <browser>  # the `kama run` options that browser takes, one a line (none for most)
//   node tools/browsers.mjs fake <browser>   # those for its fake output, under KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 (decision 91)
//   node tools/browsers.mjs kind <browser>   # firefox, chrome-for-testing, edge or chrome: which leg it runs
//   node tools/browsers.mjs dir              # the folder the pinned browsers are read from, which
//                                            # tools/fetch-browsers.sh fills
//
// $KAMA_BROWSER alone when it is set. $KAMA_BROWSERS_INSTALLED=0 leaves Edge and Chrome as installed out: they run as a
// player's, on a real GPU, which a hosted runner has none of (kyoten's web-and-native.md § Decided, 2026-12-08), so CI
// runs the pinned ones alone. Exit 3 when the list is empty. $KAMA_BROWSER_LEGS says whether the browser leg runs at
// all, CI's runners differing (kyoten's web-and-native.md § Decided, 2026-12-08, question 14): 0 leaves it out, `run`
// naming none, exit 4, whatever is pinned or named; 1 holds it to run, exit 5 when the list is empty; unset, a machine
// runs what it has; any other value is refused, exit 2, so a typo never reads as unset. From kyoten's. The pinned
// browsers are never auto-updated, so a red run can be reproduced; what each is, and how it was verified, is in that
// folder's README.md.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

// "157.0.8103.50" sorts after "157.0.812.1": compare each number.
function newer(a, b) {
    const pa = a.split('.').map(Number), pb = b.split('.').map(Number);
    for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
        if ((pa[i] || 0) !== (pb[i] || 0)) return (pa[i] || 0) - (pb[i] || 0);
    }
    return 0;
}

// What $KAMA_BROWSER_LEGS asks of the browser leg: 'none', 'required', or 'any' when it is unset. Throws on another value.
export function browserLegs() {
    const legs = process.env.KAMA_BROWSER_LEGS;
    if (legs === undefined || legs === '') return 'any';
    if (legs === '0') return 'none';
    if (legs === '1') return 'required';
    throw new Error(`KAMA_BROWSER_LEGS is '${legs}', where 0, 1 or unset`);
}

// The folder the pinned browsers are read from: $KAMA_BROWSERS, else `browsers` in the user's home as node finds it,
// which under msys2 is the Windows profile's, not msys2's $HOME.
export function pinnedDir() {
    return process.env.KAMA_BROWSERS || path.join(os.homedir(), 'browsers');
}

// The newest `<prefix>-<version>` folder under the pinned directory that holds `inner`.
function newestPinned(prefix, inner) {
    const dir = pinnedDir();
    if (!fs.existsSync(dir)) return [];
    const re = new RegExp('^' + prefix + '-(\\d+(?:\\.\\d+)+)$');
    const found = fs.readdirSync(dir)
        .map(n => re.exec(n))
        .filter(m => m && fs.existsSync(path.join(dir, m[0], inner)))
        .sort((x, y) => newer(x[1], y[1]));
    return found.length ? [path.join(dir, found[found.length - 1][0], inner)] : [];
}

// Chrome for Testing's full browser: its headless shell gets no WebGPU adapter (measured 2026-11-11).
function chromeForTesting() {
    return newestPinned('chrome', process.platform === 'win32' ? 'chrome-win64/chrome.exe'
        : process.platform === 'darwin' ? 'chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing'
        : 'chrome-linux64/chrome');
}

function firefox() {
    return newestPinned('firefox', process.platform === 'win32' ? 'core/firefox.exe'
        : process.platform === 'darwin' ? 'Firefox.app/Contents/MacOS/firefox'
        : 'firefox/firefox');
}

// Edge and Chrome as installed, one of each, unless $KAMA_BROWSERS_INSTALLED is 0.
function installed() {
    if (process.env.KAMA_BROWSERS_INSTALLED === '0') return [];
    const local = process.env.LOCALAPPDATA || '';
    const candidates = process.platform === 'win32' ? [
        'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
        'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
        'C:/Program Files/Google/Chrome/Application/chrome.exe',
        path.join(local, 'Google/Chrome/Application/chrome.exe'),
    ] : process.platform === 'darwin' ? [
        '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    ] : ['/usr/bin/microsoft-edge', '/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser'];
    const out = [];
    const seen = new Set();
    for (const c of candidates) {
        if (!fs.existsSync(c)) continue;
        const kind = /edge/i.test(c) ? 'edge' : 'chrome';
        if (seen.has(kind)) continue;
        seen.add(kind);
        out.push(c);
    }
    return out;
}

export function isFirefox(browser) { return /firefox/i.test(path.basename(browser)); }

// Chrome for Testing, by the folder its archive unpacks to: an installed Chrome lives elsewhere.
export function isChromeForTesting(browser) {
    return /chrome-(win64|mac-arm64|mac-x64|linux64)[\\/]/.test(browser) || /Google Chrome for Testing$/.test(browser);
}

// What a browser is, which decides the leg it runs: firefox, chrome-for-testing (the pinned one), edge or chrome (each as
// installed).
export function kind(browser) {
    if (isFirefox(browser)) return 'firefox';
    if (isChromeForTesting(browser)) return 'chrome-for-testing';
    return /edge/i.test(browser) ? 'edge' : 'chrome';
}

export function runBrowsers() {
    if (process.env.KAMA_BROWSER) return [process.env.KAMA_BROWSER];
    return [...installed(), ...firefox(), ...chromeForTesting()];
}

// What `kama run` hands a browser (kama 0.9.956's --chromium-arg, kyoten's KY-57). The web device needs no flag of its
// own: `kama run --headless` lets a context start with no gesture (kama's KR-387), and its server isolates a build whose
// memory is shared (RESEARCH.md § 18). The pinned Chrome for Testing alone takes one, on its own command line:
//   --disable-features=NetworkServiceSandbox: an unzipped Chrome for Testing never loads a page without it, since its
//     sandboxed network service crashes (kyoten's KY-53, ~/browsers/README.md).
export function kamaRunFlags(browser) {
    if (kind(browser) !== 'chrome-for-testing') return [];
    return ['--chromium-arg', '--disable-features=NetworkServiceSandbox'];
}

// What `kama run` hands a browser for its fake output (decision 91; RESEARCH.md § 20.3), which renders Web Audio on the
// browser's own timer with no device below it: Firefox's mock context, and every Chromium's output disabled. None when
// $KAMA_AUDIO_BROWSER_OUTPUT_FAKE is 0 or unset, the browser's real output; throws on another value, so a typo never reads
// as unset. Firefox's `media.cubeb.force_null_context` is no output at all, every open refused, so it is not this.
export function fakeOutputFlags(browser) {
    const asked = process.env.KAMA_AUDIO_BROWSER_OUTPUT_FAKE;
    if (asked === undefined || asked === '' || asked === '0') return [];
    if (asked !== '1') throw new Error(`KAMA_AUDIO_BROWSER_OUTPUT_FAKE is '${asked}', where 0, 1 or unset`);
    if (kind(browser) === 'firefox') return ['--firefox-pref', 'media.cubeb.force_mock_context=true'];
    return ['--chromium-arg', '--disable-audio-output'];
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
    const which = process.argv[2];
    if (which === 'flags' && process.argv[3]) {
        for (const f of kamaRunFlags(process.argv[3])) console.log(f);
        process.exit(0);
    }
    if (which === 'fake' && process.argv[3]) {
        try {
            for (const f of fakeOutputFlags(process.argv[3])) console.log(f);
        } catch (e) {
            console.error(`browsers: ${e.message}`);
            process.exit(2);
        }
        process.exit(0);
    }
    if (which === 'kind' && process.argv[3]) {
        console.log(kind(process.argv[3]));
        process.exit(0);
    }
    if (which === 'dir') {
        console.log(pinnedDir());
        process.exit(0);
    }
    if (which !== 'run') {
        console.error('usage: node tools/browsers.mjs run | flags <browser> | fake <browser> | kind <browser> | dir');
        process.exit(2);
    }
    let legs;
    try {
        legs = browserLegs();
    } catch (e) {
        console.error(`browsers: ${e.message}`);
        process.exit(2);
    }
    if (legs === 'none') {
        console.error('browsers: none for run, KAMA_BROWSER_LEGS=0 leaving the browser leg out');
        process.exit(4);
    }
    const list = runBrowsers();
    if (!list.length) {
        console.error('browsers: none for run (pin one under ~/browsers, or set KAMA_BROWSER)' +
            (legs === 'required' ? ', where KAMA_BROWSER_LEGS=1 holds the browser leg to run' : ''));
        process.exit(legs === 'required' ? 5 : 3);
    }
    for (const b of list) console.log(b);
}
