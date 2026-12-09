# Structure

Blinders is a macOS 14 menu-bar and Dock app. The front window stays bright. A black shade dims the rest. There is no account, no network client, and no environment variable.

The marketing READMEs describe what a person can do. This file is the map of the tree and the rules the code actually uses. Version text in the READMEs follows `Info.plist`, not this file.

## Tree

| Path | Role |
|---|---|
| `Package.swift` | Swift tools 5.9, macOS 14, executable `Blinders`, test target `BlindersTests` |
| `Sources/Blinders/AppMain.swift` | Process entry, settings wiring, pause, login item, presence |
| `Sources/Blinders/Focus.swift` | Front window via Accessibility, shade target |
| `Sources/Blinders/Overlay.swift` | One borderless shade window per display |
| `Sources/Blinders/SettingsPanel.swift` | Settings window: Dimming, App, About |
| `Sources/Blinders/Logic.swift` | Pure rules. Tests call only this kind of function |
| `Tests/BlindersTests/LogicTests.swift` | Those rules |
| `scripts/bundle.sh` | Release build, app bundle, ad-hoc signature |
| `Info.plist` | Bundle id, version, minimum system |
| `Resources/AppIcon.icns` | Icon copied into the bundle. `AppIcon.png` is the source art and is not copied |
| `docs/images/` | README logo and one settings screenshot per language |
| `README.md` and `README.*.md` | Same guide in en, ko, ja, zh-CN, es, de, fr |

Ignored: `.build/`, `build/`, `dist/`, `Resources/AppIcon.iconset/`, `.DS_Store`.

There is no CI workflow in the repo. Checks are local.

## Identity

| Key | Value |
|---|---|
| Bundle id | `com.joonit.blinders` |
| Marketing version | `CFBundleShortVersionString` `0.1.2` |
| Build number | `CFBundleVersion` `3` |
| Minimum system | `14.0` (`Package.swift` and `LSMinimumSystemVersion`) |
| Signature | ad-hoc, identifier `com.joonit.blinders` (`scripts/bundle.sh`) |

About shows only the marketing version, and only when the app is bundled. `swift run` does not load `Info.plist`, so that label is empty there. The package has no separate version field. Do not bump the plist for a docs or test-only change.

`scripts/bundle.sh` does this, in order: `swift build -c release`, recreate `build/Blinders.app`, copy the binary, `Info.plist`, and `AppIcon.icns`, mark the binary executable, ad-hoc sign the binary and the bundle. It reads no environment variables. A new signature means Accessibility must be toggled off and on.

The app is not notarized. The README first-launch steps match that.

## Preferences

`UserDefaults` keys, not secrets:

| Key | Meaning |
|---|---|
| `percent` | Current darkness, 0 to 100. 0 is off. Shade alpha is this number divided by 100, with no further clamp |
| `savedPercent` | Level restored when dimming turns back on. Launch clamp is 10 to 100 |
| `showInMenuBar` | Status item visible |
| `showInDock` | `.regular` activation policy when true, `.accessory` when false |

Missing `percent` becomes 50. Missing `savedPercent` becomes `max(percent, 10)`. On launch both numbers are rounded down to a multiple of 10 (integer division toward zero), then clamped. The slider writes 10 through 90 and does not snap. The next launch snaps that saved value. Turning dimming on from 0 restores `savedPercent` when it is at least 10, otherwise 50.

`showInMenuBar` and `showInDock` default to true. If both stored values are false, both become true and are written back. `Main` sets the activation policy from the raw `showInDock` value before that correction. `AppController` then applies the corrected flags, so the settled state still has one of the two visible.

Pause is not stored. It lives in memory for 10 minutes or 1 hour, then a one-shot timer clears it. The label ceils the seconds left to a whole minute, and shows at least 1. Sixty seconds reads as 1 minute. Any fraction past 60 reads as 2. Quit drops the pause. Resume clears it early.

## Dimming

Dimming runs only when Accessibility is trusted, `percent` is above 0, and pause is not running. `render` also passes a function-key flag. Nothing in the running app sets that flag, so it stays false. See below.

The app never passes `prompt: true` to the trust check, so macOS does not show its own prompt. The settings button opens `x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility`. If trust is missing at launch, Settings opens. Screen Recording is not used. The window id comes from the focused Accessibility window.

Shade windows are black, ignore the mouse, use normal window level, join all spaces, stay put, stay out of the window cycle, and use `fullScreenAuxiliary` so they can appear on a fullscreen space. Their sharing type is `none`, so other processes do not capture the shade. They fade for 0.2 seconds unless Reduce Motion is on. The menu bar and the Dock stay bright because they sit above normal window level.

`dimTarget`:

| Front app | Result |
|---|---|
| Any bundle with a non-zero window id, including Finder | Shade goes behind that window |
| Finder with no window id, or window id 0 | Shade hides. A desktop click ends in this state because the shade does not take the click |
| Anything else, including a missing bundle id | Every display is covered |

A display whose area is more than 90% covered by the front window frame loses its shade. Exactly 90% does not count. `NSScreen.screens` order wins: the first display over the threshold is the only one cleared, even if another display also qualifies. The comparison uses the intersection area divided by that display's area.

Frames from Accessibility are flipped into AppKit coordinates using the height of the screen whose origin is `(0, 0)`, or the first screen, or the window's own height when no screen is available. The rect is then rounded to the nearest whole point (halves away from zero). A window with width or height under 2 points is ignored.

Focus updates on app activation, space change, an Accessibility observer (focused, moved, resized, miniaturized, deminiaturized), and a 0.5 second timer. Every fourth tick forces a read. Other ticks update only when the front info changed.

## Languages

`Locale.preferredLanguages.first`, lowercased, picks one string table by prefix: `ko`, `ja`, `zh`, `es`, `de`, `fr`. Anything else, including a missing value, is English. Simplified and traditional Chinese share the `zh` table. `Copy.s` falls back to the English string, then to an empty string.

## One running copy

On launch, Blinders looks for another process whose bundle id is `com.joonit.blinders`. If it finds one, it posts the distributed notification `com.joonit.blinders.show` and exits. The running copy opens Settings. That bundle id comes from the bundled `Info.plist`. `swift run` does not have it, so this guard is for `Blinders.app`.

The Dock icon and the menu-bar **B** (the symbol `rectangle.lefthalf.filled` plus the letter) both open Settings. The app menu has Quit, Command-Q.

Login at login calls `SMAppService.mainApp` register or unregister. The code does not look at the path. macOS accepts the login item once the app is in `/Applications`. A thrown error is shown on the App page. The text is the system message, not a secret stored by Blinders.

## Present but not called

These symbols are in `AppMain.swift`. Nothing calls them, so they are not features:

- `Hotkey.install`. Control-Option-Command-D is not registered.
- `installMonitors`. The function key does not lift the shade. Scrolling the status item does not change darkness.
- The status-item menu built in `menuNeedsUpdate`. `statusItem.menu` is never set. Darker, Brighter, and the menu copies of pause and login are not on screen. `steppedPercent` is the 10-point step that menu would use, clamped from 0 to 100. The live control is the slider.

## Checks

```bash
swift test
swift run Blinders --self-check
```

`swift test` runs `LogicTests` only. The tests construct rectangles and numbers. They do not call Accessibility, `NSScreen`, `NSWorkspace`, `SMAppService`, or the network.

`--self-check` runs `runDimTargetSelfCheck` and exits before `NSApplication` starts. A debug launch also asserts that check. Release builds strip the assert. The flag still runs it.
