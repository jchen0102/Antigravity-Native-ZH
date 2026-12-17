'use strict';

const { digest } = require('./application.cjs');

const bridge = "window === window.top && typeof window.electronNative?.minimize === 'function' && typeof window.extensions?.sendAuthorities === 'function'";

function originOf(url) {
  try {
    const u = new URL(url);
    if (u.protocol === 'http:' && u.hostname === '127.0.0.1' && u.port &&
        !u.username && !u.password && url.startsWith(u.origin + '/')) return u.origin;
  } catch {}
  return null;
}

function scriptPath(profile) {
  return '/main.js?v=' + profile.scriptSHA256.slice(0, 8);
}

function selectChinese(bytes, profile) {
  if (!profile || bytes.length !== profile.scriptBytes || digest(bytes) !== profile.scriptSHA256) return null;
  const { initializer, functionName } = profile;
  if (!/^[a-zA-Z_$][\w$]*$/.test(functionName) || !initializer.startsWith(functionName + '({enabled:')) return null;
  const pos = bytes.indexOf(initializer);
  if (pos < 0 || bytes.lastIndexOf(initializer) !== pos) return null;
  return Buffer.concat([bytes.subarray(0, pos),
    Buffer.from(functionName + '({enabled:true,appConfigLocale:"zh-CN"})'),
    bytes.subarray(pos + Buffer.byteLength(initializer))]);
}

function eligible(p, profile) {
  if (!profile || p.resourceType !== 'Script' || p.request?.method !== 'GET' ||
      p.responseStatusCode !== 200 || p.responseErrorReason || !p.frameId) return null;
  const origin = originOf(p.request.url);
  return origin && p.request.url === origin + scriptPath(profile) ? origin : null;
}

// Keep content type, CSP and other security headers. Never cache the transformed response.
function localHeaders(headers) {
  if (headers.some(h => /^(set-cookie2?|location|content-digest|signature|signature-input)$/i.test(h.name))) return null;
  if (!headers.some(h => /^content-type$/i.test(h.name) && /^(application|text)\/(java|ecma)script\b/i.test(h.value))) return null;
  const drop = /^(content-encoding|content-length|transfer-encoding|etag|last-modified|cache-control|age|expires|content-md5|content-range|digest|connection|accept-ranges)$/i;
  return [...headers.filter(h => !drop.test(h.name)), { name: 'Cache-Control', value: 'no-store' }];
}

// The only request we read is the exact known, versioned local script in the main frame.
// Return the original response on any uncertainty. No account or network logs.
async function handleScript(p, profile, call) {
  const requestId = p.requestId;
  let delivered = false;
  try {
    const origin = eligible(p, profile);
    if (!origin) return false;
    const headers = localHeaders(p.responseHeaders || []);
    if (!headers) return false;
    const [tree, check] = await Promise.all([
      call('Page.getFrameTree', {}, 1700),
      call('Runtime.evaluate', {
        expression: bridge + ' && location.origin === ' + JSON.stringify(origin),
        returnByValue: true
      }, 1700)
    ]);
    const frame = tree?.frameTree?.frame;
    if (frame?.id !== p.frameId || originOf(frame.url) !== origin || check?.result?.value !== true) return false;
    const body = await call('Fetch.getResponseBody', { requestId }, 4500);
    const changed = selectChinese(Buffer.from(body.body, body.base64Encoded ? 'base64' : 'utf8'), profile);
    if (!changed) return false;
    await call('Fetch.fulfillRequest', {
      requestId, responseCode: 200, responseHeaders: headers, body: changed.toString('base64')
    }, 4500);
    delivered = true;
    return true;
  } catch { return false; }
  finally {
    if (!delivered) await call('Fetch.continueRequest', { requestId }, 2000).catch(() => {});
  }
}

module.exports = { bridge, originOf, scriptPath, selectChinese, eligible, localHeaders, handleScript };
