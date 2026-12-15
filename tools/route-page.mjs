// tools/route-page.mjs: a program's web site served as a host serves it, with COOP and COEP or without them, and run in
// one browser, headless (AGENTS.audio.md decision 100). node 22 or later; no npm packages.
//
//   node tools/route-page.mjs <site> <browser> --isolated|--plain [--chromium-arg <arg>]... [--firefox-pref <name>=<value>]...
//                             -- [<program args>]
//
// <site> is the folder a host serves: its `index.html`, the loader (examples/loop/site/index.html), and the two builds
// beside it, `isolated/` and `page/`. `--isolated` serves every file with COOP `same-origin` and COEP `require-corp`, so
// the page is cross-origin isolated; `--plain` serves none, as a host that cannot send them does. `kama run` serves only
// its own build's folder, isolating it by its memory alone, so it cannot serve one folder both ways: this is its runner's
// shape (kama's src/webrun/runner.mjs), a server on 127.0.0.1 under a random token, its Host checked, and the browser
// started with kama run's flags for a headless page. The options are the ones tools/browsers.mjs names for `kama run`
// (`flags` and `fake`), each given to its own browser alone.
//
// The page reports to this server what `kama run`'s pre-js reports (kama's src/webrun/pre.js), from a script put first in
// the page's <head>: each line the program prints, then how it ended. It reports first whether the page is cross-origin
// isolated, printed `route-page: served with COOP and COEP, crossOriginIsolated true` (or `without`, and `false`), so a
// run says how it was served and what the page saw, and a run that names the route it played can be held to both. A file
// the page cannot load (the loader naming a build that is not there) ends the run, as an error the program did not catch
// does. The program's arguments go in the page's query, as `kama run` and emrun pass them, and the loader reads them.
//
// Exit: the program's status; 134 on an abort, 1 on an error it did not catch, 129 when the browser ended first, 2 when
// the run could not start or the browser never asked for the page in 60 s. The browser is ended with the run, and its
// profile removed with it. The browser runs in this process's group, so a harness that ends the group (tools/test.sh's
// `bounded`) ends it too.

import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { spawn, spawnSync } from 'node:child_process';

function usage(why) {
    process.stderr.write('route-page: ' + why + '\nusage: node tools/route-page.mjs <site> <browser> --isolated|--plain ' +
                         '[--chromium-arg <arg>]... [--firefox-pref <name>=<value>]... -- [<program args>]\n');
    process.exit(2);
}

const argv = process.argv.slice(2);
const dash = argv.indexOf('--');
const own = dash < 0 ? argv : argv.slice(0, dash);
const programArgs = dash < 0 ? [] : argv.slice(dash + 1);
if (own.length < 3) usage('a site, a browser and how to serve it are needed');
const site = path.resolve(own[0]);
const browser = own[1];
let isolate = null;
const chromiumArgs = [], firefoxPrefs = [];
for (let i = 2; i < own.length; i++) {
    const a = own[i];
    if (a === '--isolated' || a === '--plain') {
        if (isolate !== null) usage('--isolated or --plain, once');
        isolate = a === '--isolated';
    } else if (a === '--chromium-arg' && i + 1 < own.length) {
        chromiumArgs.push(own[++i]);
    } else if (a === '--firefox-pref' && i + 1 < own.length) {
        const pref = own[++i], eq = pref.indexOf('=');
        if (eq < 1) usage('--firefox-pref takes <name>=<value>, not ' + pref);
        const raw = pref.slice(eq + 1);
        // A pref's value is a literal: a boolean or a whole number as itself, anything else a string, as kama run's are.
        const value = raw === 'true' ? true : raw === 'false' ? false : /^-?\d+$/.test(raw) ? Number(raw) : raw;
        firefoxPrefs.push([pref.slice(0, eq), value]);
    } else {
        usage('no option ' + a);
    }
}
if (isolate === null) usage('--isolated or --plain is needed');
const pagePath = path.join(site, 'index.html');
if (!fs.existsSync(pagePath)) usage(pagePath + ': no page there to serve');
const firefox = /firefox/i.test(path.basename(browser));

// The reporter, put first in the page's <head>, before the loader: it reports how the page was isolated, then wraps the
// hooks emscripten reads from the page's `Module` (print, printErr, onExit, onAbort), which the loader keeps. Its keys
// are quoted, as kama's are, so a release build's Closure leaves them. Lines go in batches, each with its sequence
// number, since an asynchronous post can overtake an earlier one; the end goes synchronously with what is queued.
const reporter = `<script>
(function () {
  var seq = 0, queue = [], last = 0, scheduled = false, ended = false;
  function flush(sync) {
    scheduled = false;
    if (!queue.length) return;
    var x = new XMLHttpRequest();
    x.open('POST', '__route_page', !sync);
    x.send(JSON.stringify({ 'seq': seq++, 'items': queue }));
    queue = [];
    last = performance.now();
  }
  function line(kind, text) {
    queue.push([kind, String(text)]);
    if (performance.now() - last > 50) flush(false);
    else if (!scheduled) { scheduled = true; setTimeout(function () { flush(false); }, 0); }
  }
  function end(kind, text) {
    if (ended) return;
    ended = true;
    queue.push([kind, String(text)]);
    flush(true);
  }
  line('isolated', self.crossOriginIsolated === true ? 'true' : 'false');
  var m = self['Module'] = self['Module'] || {};
  var print = m['print'], printErr = m['printErr'], onExit = m['onExit'], onAbort = m['onAbort'];
  m['print'] = function (s) { line('out', s); if (print) print(s); };
  m['printErr'] = function (s) { line('err', s); if (printErr) printErr(s); };
  m['onExit'] = function (c) { if (onExit) onExit(c); end('exit', c | 0); };
  m['onAbort'] = function (w) {
    if (onAbort) onAbort(w);
    if (ended) return;
    ended = true;
    setTimeout(function () { queue.push(['abort', String(w)]); flush(true); }, 0);
  };
  // Captured, so a file the page could not load is heard too: its error goes to the element and does not bubble.
  addEventListener('error', function (e) {
    var t = e.target;
    if (t && t !== window && (t.src || t.href)) { end('error', 'the page could not load ' + (t.src || t.href)); return; }
    end('error', e.error && e.error.stack ? e.error.stack : e.message);
  }, true);
  addEventListener('unhandledrejection', function (e) {
    end('error', e.reason && e.reason.stack ? e.reason.stack : 'Uncaught (in promise) ' + e.reason);
  });
  addEventListener('pagehide', function () {
    if (ended) return;
    ended = true;
    queue.push(['closed', '']);
    navigator.sendBeacon('__route_page', JSON.stringify({ 'seq': seq++, 'items': queue }));
  });
})();
</script>`;

const token = crypto.randomBytes(16).toString('hex');
let host = '';
let status = null, browserProc = null, requested = false, browserSaid = '';
const runDir = fs.mkdtempSync(path.join(os.tmpdir(), 'route-page-'));
const profile = path.join(runDir, 'profile');

function lastWords() {
    const said = browserSaid.trim();
    return said ? '; it said:\n' + said.split('\n').slice(-12).map(l => '  ' + l).join('\n') : '';
}

function finish(code, why) {
    if (status !== null) return;
    status = code;
    if (why) process.stderr.write('route-page: ' + why + '\n');
    teardown();
}

const pending = new Map();
let next = 0;
function report(m) {
    pending.set(m.seq, m.items);
    while (pending.has(next) && status === null) {
        const items = pending.get(next);
        pending.delete(next++);
        for (const [kind, text] of items) {
            if (status !== null) break;
            if (kind === 'isolated')
                process.stdout.write('route-page: served ' + (isolate ? 'with' : 'without') + ' COOP and COEP, crossOriginIsolated ' + text + '\n');
            else if (kind === 'out') process.stdout.write(text + '\n');
            else if (kind === 'err') process.stderr.write(text + '\n');
            else if (kind === 'exit') finish(Number(text) & 255);
            else if (kind === 'abort') finish(134);
            else if (kind === 'error') { process.stderr.write(text + '\n'); finish(1); }
            else if (kind === 'closed') finish(129, 'the page was closed before the program ended');
        }
    }
}

const types = {
    '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm',
    '.data': 'application/octet-stream', '.json': 'application/json',
};

const server = http.createServer((req, res) => {
    const prefix = '/' + token + '/';
    if (req.headers.host !== host || !req.url.startsWith(prefix)) { res.statusCode = 403; return res.end(); }
    requested = true;
    let rel;
    try { rel = decodeURIComponent(req.url.slice(prefix.length).split('?')[0]); }
    catch { res.statusCode = 400; return res.end(); }
    if (req.method === 'POST' && rel === '__route_page') {
        let body = '';
        req.setEncoding('utf8');
        req.on('data', d => body += d);
        req.on('end', () => {
            res.end();
            try { report(JSON.parse(body)); } catch { /* not the page's report */ }
        });
        return;
    }
    const file = path.resolve(site, rel);
    if (!file.startsWith(site + path.sep)) { res.statusCode = 404; return res.end(); }
    fs.readFile(file, (e, buf) => {
        if (e) { res.statusCode = 404; return res.end(); }
        if (file === pagePath) {
            const html = buf.toString('utf8');
            const head = /<head[^>]*>/i.exec(html);
            if (!head) { finish(2, pagePath + ' has no <head> to put the reporter in'); res.statusCode = 500; return res.end(); }
            buf = Buffer.from(html.slice(0, head.index + head[0].length) + '\n' + reporter + html.slice(head.index + head[0].length));
        }
        res.setHeader('content-type', types[path.extname(file).toLowerCase()] || 'application/octet-stream');
        res.setHeader('cache-control', 'no-store');
        if (isolate) {
            res.setHeader('cross-origin-opener-policy', 'same-origin');
            res.setHeader('cross-origin-embedder-policy', 'require-corp');
        }
        res.end(buf);
    });
});

// The browser's processes still running from this run's profile, which its main process can outlive (kama's runner).
function stragglers() {
    try {
        if (process.platform === 'linux')
            return fs.readdirSync('/proc').filter(p => /^\d+$/.test(p) && +p !== process.pid).filter(p => {
                try { return fs.readFileSync('/proc/' + p + '/cmdline', 'utf8').includes(runDir); } catch { return false; }
            }).map(Number);
        if (process.platform === 'darwin')
            return spawnSync('ps', ['-axww', '-o', 'pid=,command='], { encoding: 'utf8' }).stdout.split('\n')
                .filter(l => l.includes(runDir)).map(l => parseInt(l, 10)).filter(p => p && p !== process.pid);
    } catch { /* no listing: nothing to wait for */ }
    return [];
}

let tornDown = false;
function teardown() {
    if (tornDown) return;
    tornDown = true;
    const done = (waits = 100) => {
        const left = stragglers();
        if (left.length && waits > 0) return setTimeout(() => done(waits - 1), 50);
        for (const p of left) { try { process.kill(p, 'SIGKILL'); } catch { /* gone */ } }
        server.close();
        remove();
    };
    const remove = (tries = 50) => {
        try { fs.rmSync(runDir, { recursive: true, force: true }); }
        catch (e) {
            if (tries > 0) return setTimeout(() => remove(tries - 1), 100);
            process.stderr.write('route-page: the run\'s directory ' + runDir + ' was not removed (' + e.code + ')\n');
        }
        process.stdout.write('', () => process.stderr.write('', () => process.exit(status)));
    };
    if (!browserProc || browserProc.exitCode !== null || browserProc.signalCode !== null) return done();
    let ended = false;
    const end = waits => { if (!ended) { ended = true; done(waits); } };
    browserProc.once('exit', () => end());
    browserProc.once('error', e => {
        if (e.syscall !== 'kill') return;
        process.stderr.write('route-page: the browser (' + browser + ', pid ' + browserProc.pid + ') is still running: the ' +
                             'system refused the signal that ends it (' + e.code + ')\n');
        end(0);
    });
    browserProc.kill();
    setTimeout(() => browserProc.kill('SIGKILL'), 5000).unref();
}

for (const [sig, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]])
    process.on(sig, () => finish(code, requested || !browserProc ? undefined
                                     : 'ended before the browser (' + browser + ') asked for the page' + lastWords()));

await new Promise(r => server.listen(0, '127.0.0.1', r));
host = '127.0.0.1:' + server.address().port;
const query = programArgs.length ? '?' + programArgs.map(encodeURIComponent).join('&') : '';
const url = 'http://' + host + '/' + token + '/index.html' + query;

fs.mkdirSync(profile, { recursive: true });
let args;
if (firefox) {
    // kama run's prefs for a headless page (its runner): no first-run pages, a GPU process, and sound with no gesture,
    // since a headless run has no user to make one. The caller's last: user.js keeps the last value a pref is given.
    fs.writeFileSync(path.join(profile, 'user.js'), [
        'user_pref("browser.shell.checkDefaultBrowser", false);',
        'user_pref("browser.startup.homepage_override.mstone", "ignore");',
        'user_pref("browser.aboutwelcome.enabled", false);',
        'user_pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);',
        'user_pref("toolkit.telemetry.reportingpolicy.firstRun", false);',
        'user_pref("layers.gpu-process.allow-headless", true);',
        'user_pref("media.autoplay.default", 0);',
        'user_pref("media.autoplay.block-webaudio", false);',
        ...firefoxPrefs.map(([name, value]) => 'user_pref(' + JSON.stringify(name) + ', ' + JSON.stringify(value) + ');'),
    ].join('\n') + '\n');
    args = ['-profile', profile, '-no-remote', '-headless', url];
} else {
    const root = process.platform === 'linux' && process.getuid && process.getuid() === 0;
    args = ['--user-data-dir=' + profile, '--no-first-run', '--no-default-browser-check', '--disable-infobars',
            '--headless=new', '--autoplay-policy=no-user-gesture-required', ...(root ? ['--no-sandbox'] : []),
            ...chromiumArgs, url];
}
const browserTmp = path.join(runDir, 'tmp');
fs.mkdirSync(browserTmp, { recursive: true });
browserProc = spawn(browser, args, {
    stdio: ['ignore', 'ignore', 'pipe'],
    detached: process.platform === 'win32',
    env: { ...process.env, TMPDIR: browserTmp, TMP: browserTmp, TEMP: browserTmp },
});
browserProc.stderr.setEncoding('utf8');
browserProc.stderr.on('data', d => { browserSaid = (browserSaid + d).slice(-8192); });
browserProc.on('error', e => {
    if (e.syscall === 'kill') return;
    browserProc = null; finish(2, 'cannot start ' + browser + ': ' + e.message);
});
browserProc.on('exit', () => finish(129, 'the browser ended before the program did' + lastWords()));
setTimeout(() => {
    if (!requested) finish(2, 'the browser (' + browser + ') never asked for the page ' + url + ' in 60 s' + lastWords());
}, 60000).unref();
