<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Blinders icon">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>Dim everything except the window you're working in.</b><br>
  A small Mac app for focus. The front window stays bright. Everything else fades.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="version 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="about 1 MB">
</p>

<p align="center">
  <b>English</b> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-en.png" width="640" alt="Blinders settings">
</p>

## Why

Like blinders on a racehorse: the window you are using stays bright, and the rest of the desk goes quiet. Other windows and the desktop are still there. They are just dim. One app, no account, no telemetry.

## Features

- **Focus dimming.** The front window stays bright. Other windows and the desktop dim, on every display. The shade does not take clicks.
- **Menu bar and Dock stay bright.** The shade sits at a normal window level, so the menu bar and the Dock stay above it.
- **Darkness** slider from 10% to 90%. The default is 50%. The next launch rounds a saved value down to a multiple of 10.
- **Pause** for 10 minutes or 1 hour. The label rounds the time left up to the next minute, and shows at least 1 minute. Quitting forgets the pause. **Resume** ends it early.
- **Launch at login,** after the app is in `/Applications`. The app does not check that folder. If macOS refuses the login item, the App page shows the error.
- **Menu bar and Dock.** Show or hide each one. One of them stays on, so Blinders can still be opened. If both were saved off, both turn back on.
- **Desktop click** clears the shade. That is Finder with no window. A Finder window stays bright like any other window. Choose a window again and the shade returns.
- **No window on a front app other than Finder:** every display dims, so a background app is not treated as the one you are using.
- **Large front window.** If it covers more than 90% of a display, that display stays bright. Other displays keep dimming. If two displays both qualify, only the first one Blinders sees stays bright.
- **Accessibility.** Dimming stays off until Blinders is allowed. Screen Recording is not used. If Accessibility is off at launch, Settings opens.
- **One running copy.** Opening Blinders again shows Settings for the copy that is already running.

## Download

1. Download `Blinders-0.1.2.zip` from [Releases](../../releases).
2. Unzip it and move `Blinders.app` to `/Applications`.
3. Right-click the app and choose **Open**, then **Open** again. It is not notarized yet, so the first launch needs that extra click.
4. Open **System Settings → Privacy & Security → Accessibility** and turn Blinders on. If the switch is already on and nothing dims, turn it off and on once.

The Dock icon is a window split into a bright half and a dim half. Click it, or click **B** in the menu bar, to open settings.

## Build

Swift tools 5.9 and macOS 14 or later.

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` release-builds the binary, wraps `build/Blinders.app` with `Info.plist` and `Resources/AppIcon.icns`, and ad-hoc signs it as `com.joonit.blinders`. The script reads no environment variables.

A new build changes the code signature, so Accessibility must be turned off and on again.

```bash
swift test
swift run Blinders --self-check
```

`swift test` checks the dimming rules without opening a window. `--self-check` checks how a front app maps to a shade, then exits. It does not ask for Accessibility.

Source map: [docs/structure.md](docs/structure.md).

## License

[MIT](LICENSE) © 2026 Joonit
