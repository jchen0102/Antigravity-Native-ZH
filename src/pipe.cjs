'use strict';

// Derived from antigravity-cn-community's macos-launch.js, see vendor/community/LICENSE.
const { EventEmitter } = require('node:events');

// Large enough for a single known UI response, including JSON escaping or base64.
// Keep an exact byte bound even when a peer never sends a frame terminator.
function connectPipe(input, output, limit = 36 * 1024 * 1024) {
  const pending = new Map();
  const events = new EventEmitter();
  let id = 0;
  let failure;
  let parts = [];
  let bytes = 0;

  function close() {
    if (failure) return;
    failure = new Error('本地管道已关闭');
    parts = [];
    bytes = 0;
    for (const finish of pending.values()) finish(failure);
    events.emit('disconnect');
  }

  function receive(chunk) {
    if (failure) return;
    let start = 0;
    while (start < chunk.length) {
      const end = chunk.indexOf(0, start);
      const piece = chunk.subarray(start, end < 0 ? chunk.length : end);
      bytes += piece.length;
      if (bytes > limit) return close();
      parts.push(piece);
      if (end < 0) return;
      let msg;
      try { msg = JSON.parse(Buffer.concat(parts, bytes).toString('utf8')); }
      catch { return close(); }
      parts = [];
      bytes = 0;
      start = end + 1;
      if (!msg || typeof msg !== 'object') return close();
      if (msg.id !== undefined) pending.get(msg.id)?.(msg.error && new Error('管道请求失败'), msg.result);
      else if (msg.method) events.emit('message', msg);
    }
  }

  input.on('error', close);
  output.on('error', close);
  output.once('end', close);
  output.once('close', close);
  output.on('data', receive);

  function send(method, params = {}, sessionId, timeout = 6000) {
    return new Promise((resolve, reject) => {
      if (failure) return reject(failure);
      const key = ++id;
      function finish(err, result) {
        clearTimeout(timer);
        pending.delete(key);
        if (err) reject(err);
        else resolve(result);
      }
      const timer = setTimeout(() => finish(new Error('本地管道超时')), timeout);
      pending.set(key, finish);
      try {
        input.write(JSON.stringify({ id: key, method, params, sessionId }) + '\0');
      } catch (err) { finish(err); }
    });
  }
  return { send, events, close };
}

module.exports = { connectPipe };
