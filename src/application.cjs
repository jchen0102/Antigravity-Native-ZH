'use strict';

const { execFileSync } = require('node:child_process');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const profiles = require('./profiles.json');

const google = 'identifier "com.google.antigravity" and anchor apple generic and certificate leaf[subject.OU] = "EQHXZ8M8AV"';
const digest = bytes => createHash('sha256').update(bytes).digest('hex');

function findApp(home = os.homedir(), exists = fs.existsSync) {
  const paths = ['/Applications/Antigravity.app', path.join(home, 'Applications/Antigravity.app')];
  return paths.find(exists);
}

function verify(app, run = execFileSync) {
  if (!app || fs.realpathSync(app) !== app) throw new Error('请安装 Google 原版 Antigravity，应用路径不能是符号链接。');
  try {
    const options = { stdio: 'ignore', timeout: 30000 };
    run('/usr/bin/codesign', ['--verify', '--deep', '--strict', '-R=' + google, app], options);
    run('/usr/sbin/spctl', ['--assess', '--type', 'execute', app], options);
  } catch {
    throw new Error('Google 代码签名或 Gatekeeper 校验失败，未启动客户端。');
  }
}

function selectProfile(version, hash) {
  return profiles.find(p => p.version === version && p.archiveSHA256 === hash) || null;
}

function inspect(app) {
  verify(app);
  const contents = path.join(app, 'Contents');
  const version = execFileSync('/usr/libexec/PlistBuddy',
    ['-c', 'Print :CFBundleShortVersionString', path.join(contents, 'Info.plist')],
    { encoding: 'utf8', timeout: 5000 }).trim();
  const file = path.join(contents, 'Resources/app.asar');
  // Unknown builds are eligible for the community fallback only.
  const profile = profiles.some(p => p.version === version) && fs.existsSync(file)
    ? selectProfile(version, digest(fs.readFileSync(file))) : null;
  return { version, profile };
}

module.exports = { digest, findApp, inspect, selectProfile, verify };
