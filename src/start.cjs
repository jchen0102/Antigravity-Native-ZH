'use strict';

const { spawn } = require('node:child_process');
const path = require('node:path');
const { findApp, inspect } = require('./application.cjs');
const { connectPipe } = require('./pipe.cjs');
const { monitor } = require('./windows.cjs');

function launch(app, profile, status, start = spawn) {
  const child = start(path.join(app, 'Contents/MacOS/Antigravity'), ['--remote-debugging-pipe'], {
    stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'], cwd: '/'
  });
  child.once('error', () => status('failed'));
  if (!child.pid) return;
  status('pid ' + child.pid);
  const pipe = connectPipe(child.stdio[3], child.stdio[4]);
  const timer = setTimeout(() => status('waiting'), 65000);
  child.once('exit', () => {
    clearTimeout(timer);
    pipe.close();
    child.stdio[3].destroy();
    child.stdio[4].destroy();
  });
  // A locale failure must never terminate the official process.
  monitor(pipe, profile, mode => {
    clearTimeout(timer);
    status('ready ' + mode);
  }).catch(() => {});
}

if (require.main === module) {
  try {
    const app = findApp();
    if (process.platform !== 'darwin' || !app) throw new Error();
    const { profile } = inspect(app);
    launch(app, profile, line => process.stdout.write(line + '\n'));
  } catch {
    process.stdout.write('failed\n');
    process.exitCode = 1;
  }
}
module.exports = { launch };
