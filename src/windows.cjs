'use strict';

// Adapted from the MIT macOS window monitor. See vendor/community/LICENSE.
const fs = require('node:fs');
const path = require('node:path');
const { setTimeout: sleep } = require('node:timers/promises');
const { bridge, originOf, scriptPath, handleScript } = require('./locale.cjs');

let translator;
function communitySource() {
  if (translator) return translator;
  const dir = path.join(__dirname, '../vendor/community');
  let code = fs.readFileSync(path.join(dir, 'translator.js'), 'utf8');
  for (const name of ['dictionary', 'coreWords']) {
    const marker = '/* @' + name + ' */ {}';
    if (code.split(marker).length !== 2) throw new Error('无效的社区词典模板');
    const words = JSON.parse(fs.readFileSync(path.join(dir, name + '.json'), 'utf8'));
    code = code.replace(marker, () => JSON.stringify(words));
  }
  translator = code;
  return code;
}

// This short-lived session is armed when the child creates a page, before its first navigation.
// Never wait for the debugger. Drop the session after the one matching response or deadline.
function watchScripts({ send, events }, profile) {
  if (!profile) return;
  const sessions = new Map();
  const seen = new Set();
  const safe = (method, params, sid) => send(method, params, sid, 2500).catch(() => {});
  function drop(sid) {
    clearTimeout(sessions.get(sid)?.timer);
    sessions.delete(sid);
  }
  async function release(sid) {
    const state = sessions.get(sid);
    if (!state || state.closing) return;
    state.closing = true;
    clearTimeout(state.timer);
    await safe('Fetch.disable', {}, sid);
    drop(sid);
    await safe('Target.detachFromTarget', { sessionId: sid });
  }
  async function arm(t) {
    if (t.type !== 'page' || seen.has(t.targetId)) return;
    if (t.url && t.url !== 'about:blank' && !originOf(t.url)) return;
    seen.add(t.targetId);
    let sid;
    try {
      sid = (await send('Target.attachToTarget', { targetId: t.targetId, flatten: true })).sessionId;
      sessions.set(sid, { timer: setTimeout(() => release(sid), 30000), busy: false });
      const urlPattern = 'http://127.0.0.1:*' + scriptPath(profile).replace('?', '\\?');
      await send('Fetch.enable', { patterns: [{ urlPattern, resourceType: 'Script', requestStage: 'Response' }] }, sid);
    } catch { if (sid) await release(sid); }
  }
  events.on('message', ({ method, params, sessionId: sid }) => {
    if (method === 'Target.targetCreated' || method === 'Target.targetInfoChanged') void arm(params.targetInfo);
    if (method === 'Target.targetDestroyed') seen.delete(params.targetId);
    if (method === 'Target.detachedFromTarget') drop(params.sessionId);
    const state = sessions.get(sid);
    if (method !== 'Fetch.requestPaused' || !state) return;
    if (state.closing || state.busy) {
      void safe('Fetch.continueRequest', { requestId: params.requestId }, sid);
      return;
    }
    state.busy = true;
    const call = (name, args, timeout) => send(name, args, sid, timeout);
    void handleScript(params, profile, call).finally(() => release(sid));
  });
  events.once('disconnect', () => {
    for (const sid of sessions.keys()) drop(sid);
    seen.clear();
  });
}

function probeSource(origin, profile) {
  // Only return language checks. Never return UI text, URLs, or workspace data.
  const labels = JSON.stringify(profile?.labels || {});
  return `(() => {
    if (location.origin !== ${JSON.stringify(origin)} || !(${bridge})) return 'other';
    const api = window.chrome?.i18n;
    if (!document.querySelector('#root')?.childElementCount) return 'loading';
    const tag = api?.getUILanguage?.();
    const html = document.documentElement.lang;
    const english = value => /^en(?:-|$)/i.test(value);
    if (!html) return 'loading';
    if (english(html) && (!tag || english(tag))) return 'english';
    if (tag !== 'zh-CN' || html !== 'zh-CN') {
      if (/^zh(?:-|$)/i.test(html)) return 'already-zh';
      return 'other-language';
    }
    const entries = Object.entries(${labels});
    if (!entries.length) return 'already-zh';
    const matched = entries.every(([id, text]) => api.getMessage?.(id) === text);
    const catalog = performance.getEntriesByType('resource')
      .some(r => r.name.startsWith(location.origin + '/i18n/zh-CN.json'));
    return matched && catalog ? 'native' : 'already-zh';
  })()`;
}

async function translate(call, frame, origin, profile, isCurrent, wait = sleep) {
  const expression = probeSource(origin, profile);
  let language;
  for (let n = 0; n < 45 && isCurrent(); n++) {
    const reply = await call('Runtime.evaluate', { expression, returnByValue: true });
    language = reply?.result?.value;
    if (language === 'other' || !language) return null;
    if (language === 'native' || language === 'already-zh' || language === 'other-language') return language;
    // Allow the stock async locale loader to resolve before enabling fallback.
    if (language === 'english' && n >= 8) break;
    await wait(150);
  }
  if (!isCurrent() || language !== 'english') return null;
  const current = (await call('Page.getFrameTree', {})).frameTree.frame;
  if (current.loaderId !== frame.loaderId || originOf(current.url) !== origin) return null;
  const valid = await call('Runtime.evaluate', {
    expression: expression + " === 'english'", returnByValue: true
  });
  if (valid?.result?.value !== true || !isCurrent()) return null;
  const world = await call('Page.createIsolatedWorld', {
    frameId: frame.id, worldName: 'Antigravity Native ZH · Community'
  });
  const payload = 'if (window === window.top && location.origin === ' + JSON.stringify(origin) +
    ' && /^en(?:-|$)/i.test(document.documentElement.lang)) {\n' + communitySource() +
    '\n}\nwindow.__agyDomTranslatorInitialized === true';
  const result = await call('Runtime.evaluate', {
    expression: payload, contextId: world.executionContextId, returnByValue: true
  });
  return result?.result?.value === true ? 'community' : null;
}

function monitor(pipe, profile, report) {
  const { send, events } = pipe;
  const pages = new Map();
  const sessions = new Map();
  watchScripts(pipe, profile);

  function forget(page) {
    if (!page) return;
    pages.delete(page.id);
    sessions.delete(page.sid);
  }
  async function refresh(page) {
    if (!page.sid) return;
    if (page.busy) { page.again = true; return; }
    page.busy = true;
    const current = () => sessions.get(page.sid) === page;
    const call = (method, params) => send(method, params, page.sid);
    try {
      const frame = (await call('Page.getFrameTree', {})).frameTree.frame;
      const origin = originOf(frame.url);
      if (!origin || !frame.loaderId || frame.loaderId === page.done) return;
      const mode = await translate(call, frame, origin, profile, current);
      if (mode && current()) {
        page.done = frame.loaderId;
        report(mode);
      }
    } catch {
      // A closing or navigating page loses its context. Retry only on a new page event.
    } finally {
      page.busy = false;
      if (page.again && current()) { page.again = false; void refresh(page); }
    }
  }
  async function discover(target) {
    if (target.type !== 'page' || !originOf(target.url) || pages.has(target.targetId)) return;
    const page = { id: target.targetId };
    pages.set(page.id, page);
    try {
      const { sessionId } = await send('Target.attachToTarget', { targetId: page.id, flatten: true });
      if (!pages.has(page.id)) return;
      page.sid = sessionId;
      sessions.set(sessionId, page);
      await send('Page.enable', {}, sessionId);
      await refresh(page);
    } catch { forget(page); }
  }
  events.on('message', ({ method, params, sessionId }) => {
    if (method === 'Target.targetCreated' || method === 'Target.targetInfoChanged') void discover(params.targetInfo);
    if (method === 'Target.targetDestroyed') forget(pages.get(params.targetId));
    if (method === 'Target.detachedFromTarget') forget(sessions.get(params.sessionId));
    const page = sessions.get(sessionId);
    if (page && ['Page.domContentEventFired', 'Page.loadEventFired', 'Page.frameNavigated'].includes(method)) {
      void refresh(page);
    }
  });
  events.once('disconnect', () => { sessions.clear(); pages.clear(); });
  return send('Target.setDiscoverTargets', { discover: true }, undefined, 60000);
}

module.exports = { monitor, communitySource, watchScripts, translate };
