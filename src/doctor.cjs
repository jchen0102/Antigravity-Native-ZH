'use strict';

const { inspect, findApp } = require('./application.cjs');

try {
  if (process.platform !== 'darwin') throw new Error('仅支持 macOS。');
  const { version, profile } = inspect(findApp());
  console.log('Google 签名与 Gatekeeper 校验通过');
  console.log('Antigravity', version, process.arch);
  console.log(profile ? '命中原生模式候选版本，启动时还需校验界面脚本。' : '未命中已验证版本，将在英文主界面尝试社区翻译。');
  console.log('只读检查完成，未启动客户端。');
} catch (err) {
  console.error(err.message);
  process.exitCode = 1;
}
