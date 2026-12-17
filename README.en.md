# Antigravity Native ZH

[简体中文](README.md) · English · [Security](SECURITY.md)

An independent macOS launcher for the Simplified Chinese resources bundled with Google Antigravity. It checks the installed Google app, opens it through a private debugging pipe, and selects the built-in locale in memory for recognized builds. The signed app on disk and the official updater are left intact.

**Experimental, unaffiliated with Google.** A local debugging pipe has broad access to the app. Review the source before running it. See [the security notes](SECURITY.md). Some menus, plugins, remote windows and product names can remain in English.

## Quick start

Ask a coding agent running on your Mac to follow [AGENTS.md](AGENTS.md) or [download v0.1.1](https://github.com/jchen0102/Antigravity-Native-ZH/archive/refs/tags/v0.1.1.zip), extract it and double-click `Install.command`.

```text
Follow https://github.com/jchen0102/Antigravity-Native-ZH/blob/v0.1.1/AGENTS.md to install and verify Antigravity Native ZH on my Mac. Preserve the Google signature, updates and my running session. Leave automatic relaunch disabled. Report native Chinese, community translation or unconfirmed.
```

The first-install entry point checks prerequisites, runs tests, builds locally and requests launch only when the original app is not running. It refuses to overwrite an existing launcher. From the source directory use `bash Install.command --check` for diagnostics only, or `bash Install.command --install-only` to skip opening the launcher. Keep macOS security protections enabled.

## Build on your Mac

Requires macOS 13+, Xcode Command Line Tools, Node.js 22+ and the official [Antigravity desktop app](https://antigravity.google/download) in `/Applications` or `~/Applications`. No third-party npm packages are required.

```bash
git clone https://github.com/jchen0102/Antigravity-Native-ZH.git &&
cd Antigravity-Native-ZH &&
npm run doctor &&
npm test &&
npm run build &&
bash scripts/install.sh
```

Save your work, let tasks finish and quit the original app with **⌘Q**. Open `~/Applications/Antigravity Native ZH.app`. To test without installing, open the copy in `build/`. To return to the usual behavior, quit and open the original app directly.

Click **文** in the menu bar to see the last detected window's language mode. **原生简体中文** confirms the built-in language resources. **社区翻译** indicates the community fallback.

Build locally. The launcher pins the path and digest of your local Node.js runtime. Rebuild after changing Node.js. Do not redistribute generated app bundles.

## Support and updates

- A prototype was tested on the official 2.41.2 Apple Silicon build. This release was checked against the same UI script and tested in isolation. Intel and real upgrades to future versions remain unverified.
- Unrecognized builds skip the native transformation. An English main window can fall back to the bundled community translator. Original launch failures never trigger a forced quit.
- Google handles updates. Reopen through the launcher after updates if needed. An optional per-user LaunchAgent can request a normal quit and relaunch after a verified ShipIt update. This is disabled by default. Avoid enabling multiple watchers.
- Run `bash scripts/handoff.sh enable`, `status` or `disable` from this checkout. Disable it before replacing the launcher, then opt in again to pin the new build.
- To remove the installed launcher and its optional watcher, quit the app and run `bash scripts/uninstall.sh`. It moves only this launcher to the Trash.

[MIT](LICENSE) · [Community fallback credits and license](vendor/community/README.md) · [Contribution guide](CONTRIBUTING.md). The Windows project [Antigravity-ZH](https://github.com/a3974892-cmd/Antigravity-ZH) inspired the locale research. No Google application package or complete language catalog is distributed here.
