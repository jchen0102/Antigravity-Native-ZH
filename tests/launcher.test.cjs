'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { PassThrough } = require('node:stream');
const { EventEmitter } = require('node:events');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const vm = require('node:vm');
const { digest, selectProfile, findApp, verify } = require('../src/application.cjs');
const { connectPipe } = require('../src/pipe.cjs');
const { selectChinese, eligible, localHeaders, handleScript, scriptPath, originOf } = require('../src/locale.cjs');
const { monitor, communitySource, translate, watchScripts } = require('../src/windows.cjs');
const { launch } = require('../src/start.cjs');
const profiles = require('../src/profiles.json');
const initializer = 'render({enabled:getSetting(),appConfigLocale:options.locale})';
const bytes = Buffer.from('/* sample */ ' + initializer + ' /* end */');
const profile = { initializer, scriptSHA256: digest(bytes), scriptBytes: bytes.length, functionName: 'render' };
const origin = 'http://127.0.0.1:54321';
const request = {
  requestId: 'test', resourceType: 'Script', request: { url: origin + scriptPath(profile), method: 'GET' },
  responseStatusCode: 200, frameId: 'top', responseHeaders: [
    { name: 'Content-Type', value: 'application/javascript; charset=utf-8' },
    { name: 'Content-Encoding', value: 'gzip' },
    { name: 'Content-Security-Policy', value: "default-src 'self'" }
  ]
};
const frame = { id: 'top', loaderId: 'L1', url: origin + '/' };

test('uses the system install then the per-user install', () => {
  assert.equal(findApp('/home/test', () => true), '/Applications/Antigravity.app');
  assert.equal(findApp('/home/test', p => p.startsWith('/home/')), '/home/test/Applications/Antigravity.app');
  assert.equal(findApp('/home/test', () => false), undefined);
});
test('requires both Google signature and Gatekeeper validation', () => {
  const calls = [];
  verify(fs.realpathSync(os.tmpdir()), (name, args) => calls.push([name, args]));
  assert.equal(calls.length, 2);
  assert.match(calls[0][1].join(' '), /EQHXZ8M8AV/);
  assert.equal(calls[1][0], '/usr/sbin/spctl');
  assert.throws(() => verify(fs.realpathSync(os.tmpdir()), () => { throw Error(); }));
});
test('unknown version or archive fails closed', () => {
  assert.equal(new Set(profiles.map(p => p.version)).size, profiles.length);
  assert.ok(profiles.some(p => p.version === '2.42.0'));
  assert.ok(profiles.some(p => p.version === '2.43.0'));
  for (const p of profiles) {
    assert.equal(selectProfile(p.version, p.archiveSHA256), p);
    assert.equal(selectProfile('99.0.0', p.archiveSHA256), null);
    assert.equal(selectProfile(p.version, 'different'), null);
    assert.match(p.scriptSHA256, /^[a-f0-9]{64}$/);
    assert.match(p.archiveSHA256, /^[a-f0-9]{64}$/);
    assert.match(p.functionName, /^[a-zA-Z_$][\w$]*$/);
    assert.ok(p.initializer.startsWith(p.functionName + '({enabled:'));
    assert.equal(Object.keys(p.labels).length, 4);
  }
});
test('only changes the signed-off locale expression', () => {
  assert.equal(selectChinese(bytes, profile).toString(), '/* sample */ render({enabled:true,appConfigLocale:"zh-CN"}) /* end */');
  const changed = Buffer.from(bytes);
  changed[0] ^= 1;
  assert.equal(selectChinese(changed, profile), null);
  assert.equal(selectChinese(bytes, null), null);
  assert.equal(selectChinese(bytes, { ...profile, initializer: initializer + 'missing' }), null);
  const doubled = Buffer.concat([bytes, bytes]);
  assert.equal(selectChinese(doubled, { ...profile, scriptBytes: doubled.length, scriptSHA256: digest(doubled) }), null);
});
test('rejects remote, credentialed, malformed and unrelated requests', () => {
  assert.equal(eligible(request, profile), origin);
  for (const url of ['https://127.0.0.1:1111/', 'http://127.0.0.1/', 'http://x@127.0.0.1:8888/', 'file:///app', 'https://example.org', 'http://127.0.0.1.example.org:80/']) assert.equal(originOf(url), null);
  for (const change of [{ resourceType: 'Image' }, { request: { ...request.request, method: 'POST' } },
    { request: { ...request.request, url: request.request.url + '&other' } }, { responseStatusCode: 302 }, { frameId: null }]) {
    assert.equal(eligible({ ...request, ...change }, profile), null);
  }
});
test('preserves CSP, skips cookie-setting responses and disallows caching', () => {
  assert.deepEqual(localHeaders(request.responseHeaders), [request.responseHeaders[0], request.responseHeaders[2],
    { name: 'Cache-Control', value: 'no-store' }]);
  assert.equal(localHeaders([...request.responseHeaders, { name: 'Set-Cookie', value: 'test' }]), null);
  assert.equal(localHeaders([]), null);
});
function mockPage(options = {}) {
  const calls = [];
  const call = async (method, params) => {
    calls.push({ method, params });
    if (method === options.fail) throw Error('simulated');
    if (method === 'Page.getFrameTree') return { frameTree: { frame: options.frame || frame } };
    if (method === 'Runtime.evaluate') return { result: { value: options.state ?? true } };
    if (method === 'Fetch.getResponseBody') return { body: (options.bytes || bytes).toString('base64'), base64Encoded: true };
  };
  return { call, calls };
}
test('known response delivered once from the verified main frame', async () => {
  const { call, calls } = mockPage();
  assert.equal(await handleScript(request, profile, call), true);
  assert.equal(calls.at(-1).method, 'Fetch.fulfillRequest');
  assert.deepEqual(Buffer.from(calls.at(-1).params.body, 'base64'), selectChinese(bytes, profile));
  assert.ok(!calls.some(c => c.method === 'Fetch.continueRequest'));
});
for (const [name, options] of Object.entries({
  iframe: { frame: { ...frame, id: 'other' } }, untrusted: { state: false },
  mismatch: { bytes: Buffer.from('unknown') }, timeout: { fail: 'Fetch.getResponseBody' },
  delivery: { fail: 'Fetch.fulfillRequest' }, navigation: { frame: { ...frame, url: 'https://example.org' } }
})) {
  test('resumes original response on ' + name, async () => {
    const { call, calls } = mockPage(options);
    assert.equal(await handleScript(request, profile, call), false);
    assert.equal(calls.at(-1).method, 'Fetch.continueRequest');
    if (['iframe','untrusted','navigation'].includes(name)) assert(!calls.some(c => c.method === 'Fetch.getResponseBody'));
  });
}
test('native mode never invokes the community overlay', async () => {
  const { call, calls } = mockPage({ state: 'native' });
  assert.equal(await translate(call, frame, origin, profiles[0], () => true), 'native');
  assert.deepEqual(calls.map(c => c.method), ['Runtime.evaluate']);
});
test('unknown client never enables script handling', () => {
  const events = new EventEmitter();
  watchScripts({ events, send: assert.fail }, null);
  assert.equal(events.listenerCount('message'), 0);
});
test('only arms the versioned script once and detaches after the response', async t => {
  const events = new EventEmitter();
  t.after(() => events.emit('disconnect'));
  const { call, calls } = mockPage();
  const send = async (method, params, sid) => {
    if (method.startsWith('Fetch.')) assert.equal(sid, 'session');
    const result = await call(method, params);
    return method === 'Target.attachToTarget' ? { sessionId: 'session' } : result;
  };
  watchScripts({ events, send }, profile);
  const targetInfo = { type: 'page', targetId: 'target', url: 'about:blank' };
  for (const method of ['Target.targetCreated', 'Target.targetInfoChanged']) {
    events.emit('message', { method, params: { targetInfo } });
  }
  await new Promise(resolve => setImmediate(resolve));
  assert.deepEqual(calls.map(c => c.method), ['Target.attachToTarget', 'Fetch.enable']);
  assert.deepEqual(calls[1].params.patterns, [{
    urlPattern: 'http://127.0.0.1:*/main.js\\?v=' + profile.scriptSHA256.slice(0, 8),
    resourceType: 'Script', requestStage: 'Response'
  }]);
  events.emit('message', { method: 'Fetch.requestPaused', sessionId: 'session', params: request });
  await new Promise(resolve => setImmediate(resolve));
  assert.deepEqual(calls.slice(-3).map(c => c.method), ['Fetch.fulfillRequest', 'Fetch.disable', 'Target.detachFromTarget']);
  assert.equal(calls.at(-1).params.sessionId, 'session');
});
test('community script compiles, with no network, cookie or filesystem access in the template', () => {
  const source = communitySource();
  assert.doesNotThrow(() => new vm.Script(source));
  assert.match(source, /知识工作/);
  assert.doesNotMatch(source, /document\.cookie|XMLHttpRequest|new WebSocket|\bfetch\(|\brequire\(|\beval\(|\binnerHTML\b/);
});
async function simulateWindow({ lang, tag, children = 1, changed }) {
  const seen = [];
  const document = { documentElement: { lang }, querySelector: () => ({ childElementCount: children }) };
  const window = {
    electronNative: { minimize() {} }, extensions: { sendAuthorities() {} },
    chrome: { i18n: { getUILanguage: () => tag } }
  };
  window.top = window;
  const context = vm.createContext({ window, document, location: { origin } });
  const mode = await translate(async (method, params) => {
    seen.push(method);
    if (method === 'Page.getFrameTree') {
      if (changed) document.documentElement.lang = changed;
      return { frameTree: { frame } };
    }
    if (method === 'Page.createIsolatedWorld') return { executionContextId: 123 };
    if (params.contextId != null) {
      assert.equal(params.contextId, 123);
      assert.doesNotThrow(() => new vm.Script(params.expression));
      return { result: { value: true } };
    }
    return { result: { value: vm.runInContext(params.expression, context) } };
  }, frame, origin, null, () => true, async () => {});
  return { mode, seen };
}
test('community fallback is isolated, with no persistent preload', async () => {
  const { mode, seen } = await simulateWindow({ lang: 'en-US', tag: 'en' });
  assert.equal(mode, 'community');
  assert.equal(seen.at(-2), 'Page.createIsolatedWorld');
  assert(!seen.includes('Page.reload'));
});
test('incomplete and non-English windows never receive the community overlay', async () => {
  for (const input of [
    { lang: 'en', tag: 'en', children: 0 }, { lang: '', tag: 'en' },
    { lang: 'zh-CN', tag: 'zh-CN' }, { lang: 'fr', tag: 'fr' },
    { lang: 'en', tag: 'ja' }, { lang: 'en', tag: 'en', changed: 'zh-CN' }
  ]) {
    const { seen, mode } = await simulateWindow(input);
    assert.notEqual(mode, 'community');
    assert(!seen.includes('Page.createIsolatedWorld'));
  }
});
test('pipe handles fragmented UTF-8 and consecutive messages', async () => {
  const out = new PassThrough();
  const p = connectPipe(new PassThrough(), out);
  const a = p.send('a'), b = p.send('b');
  const buf = Buffer.from('{"id":1,"result":"中文"}\0{"id":2,"result":5}\0');
  const i = buf.indexOf('中') + 1;
  out.write(buf.subarray(0, i)); out.write(buf.subarray(i));
  assert.deepEqual(await Promise.all([a, b]), ['中文', 5]);
  p.close();
});
test('oversized or malformed message fails pending requests', async () => {
  for (const payload of ['too long', '?\0']) {
    const out = new PassThrough();
    const p = connectPipe(new PassThrough(), out, 5);
    const response = p.send('test');
    out.write(payload);
    await assert.rejects(response);
  }
});
test('launch uses only anonymous pipes, and never stops the app on disconnect', () => {
  const child = Object.assign(new EventEmitter(), { pid: 42, kill: assert.fail, stdio: [null,null,null,new PassThrough(),new PassThrough()] });
  const statuses = [];
  launch('/test.app', null, line => statuses.push(line), (binary,args,opts) => {
    assert.deepEqual(args, ['--remote-debugging-pipe']);
    assert.deepEqual(opts.stdio.slice(3), ['pipe','pipe']);
    return child;
  });
  child.stdio[4].emit('end');
  child.emit('exit', 0);
  assert.deepEqual(statuses, ['pid 42']);
});
