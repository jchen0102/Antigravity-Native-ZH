# Antigravity Native ZH

[简体中文](README.md) · English · [Security](SECURITY.md)

An independent macOS launcher for the Simplified Chinese resources bundled with Google Antigravity. It checks the installed Google app, opens it through a private debugging pipe, and selects the built-in locale in memory for recognized builds. The signed app on disk and the official updater are left intact.

> [!WARNING]
> **Possible suspension of Antigravity access.** This unofficial experiment is unaffiliated with Google. It preserves the signed app on disk but uses a local debugging pipe to modify a UI script in memory or apply community translations to the page.
>
> [Section 6 of Google's Antigravity Additional Terms](https://antigravity.google/terms/) prohibits modifying or bypassing the runtime. Google has not explicitly exempted this type of localization. If Google considers it a violation, it may suspend Antigravity access. To avoid this risk, use the original app directly. Read the [risk, privacy and opt-out notes](SECURITY.md) before installing.

Some menus, plugins, remote windows and product names can remain in English.

## Quick start

Ask a coding agent running on your Mac to follow [AGENTS.md](AGENTS.md) or [download v0.1.3](https://github.com/jchen0102/Antigravity-Native-ZH/archive/refs/tags/v0.1.3.zip), extract it and double-click `Install.command`.

```text
Read https://github.com/jchen0102/Antigravity-Native-ZH/blob/main/AGENTS.md and explain the runtime changes and potential suspension of Antigravity access. Once I confirm, install and verify v0.1.3 on my Mac. Preserve the Google signature, update settings and my running session. Leave automatic relaunch disabled. Report the observed language mode.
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

- A prototype was tested on the official 2.41.2 Apple Silicon build, and the 2.42.0 and 2.43.0 Apple Silicon official resources, built-in `zh-CN.json` catalog, and `main.js` in-memory selection were verified against this release along with local build and isolated tests. Intel and real upgrades to future versions remain unverified.
- Unrecognized builds skip the native transformation. An English main window can fall back to the bundled community translator. Original launch failures never trigger a forced quit.
- Google handles updates. Reopen through the launcher after updates if needed. An optional per-user LaunchAgent can request a normal quit and relaunch after a verified ShipIt update. This is disabled by default. Avoid enabling multiple watchers.
- Run `bash scripts/handoff.sh enable`, `status` or `disable` from this checkout. Disable it before replacing the launcher, then opt in again to pin the new build.
- To remove the installed launcher and its optional watcher, quit the app and run `bash scripts/uninstall.sh`. It moves only this launcher to the Trash.

[MIT](LICENSE) · [Community fallback credits and license](vendor/community/README.md) · [Contribution guide](CONTRIBUTING.md). The Windows project [Antigravity-ZH](https://github.com/a3974892-cmd/Antigravity-ZH) inspired the locale research. No Google application package or complete language catalog is distributed here.
