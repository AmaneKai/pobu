<div align="center">
  <img src="./docs/logo.png" width="128" height="128" alt="Pobu logo: a pixel-art bubble" />
  <h1 align="center">Pobu</h1>
  <p><i>pop + bubble</i>: a small, fast launcher for macOS.</p>

<a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-14%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS" /></a>
<a href="https://www.swift.org/"><img src="https://img.shields.io/badge/Swift-6%2B-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift" /></a>
<a href="https://developer.apple.com/documentation/appkit"><img src="https://img.shields.io/badge/AppKit-Liquid%20Glass-0A84FF?style=flat-square" alt="AppKit" /></a>
<a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow?style=flat-square" alt="MIT License" /></a>

</div>

---

## What This Is

Press a key, a bar pops up, type, press Enter. Pobu opens apps, finds files and answers quick
questions, without accounts, an extension store or AI.

| Type | Get |
| :--- | :-- |
| `saf` | Safari, and files with that in their name |
| `(4+5)^2`, `sqrt(2)` | The answer, on a card |
| `32 ft to m`, `98.8F` | Units and temperature |
| `100 usd to php`, `$100` | Money, at the day's rate |
| `time in tokyo` | The time there |
| anything | **Search Files** (inside them) or **Define Word** |

**Status: new.** Tested on macOS 26.3.

## Design

```mermaid
flowchart LR
  key([Hotkey]) --> bar[BarController]
  cli([pobu toggle, pobu quit, …]) -->|system notification| bar
  bar -->|each keystroke| providers["Answer providers<br/>apps, math, units, time, money"]
  bar -->|after a short pause| spotlight[(Spotlight index)]
  providers --> list[Result list]
  spotlight --> list
```

- **Ready before you ask:** the window, the app list and the icons are prepared at launch.
- **Learns what you open:** apps you pick more often rank higher, and an empty bar lists the
  recent ones.
- **Keeps your place:** what you typed is still there, selected, when the bar comes back.
- **Searches inside files:** **Search Files** lists up to 100 matches, newest changes first.
  Hidden folders, `~/Library` and `node_modules` are left out.
- **Answers offline:** only the daily exchange rates use the network.
- **Native:** AppKit and system materials, so it follows light and dark mode and the accent
  colour. No permissions such as Accessibility are needed.

## Keys

| Keys | Action |
| :--- | :----- |
| `⌘Space` | Show or hide the bar |
| `↑` / `↓` | Move the selection |
| `Enter` | Open the app or file, or copy the answer |
| `⌘1` … `⌘9` | Run the 1st to 9th row |
| `Tab` | Show more units or currencies; again to go back |
| `⌘C` | Copy the answer or file path |
| `⌘Return` | Show the app or file in Finder |
| `Esc` | Hide |

To use `⌘Space`, turn off Spotlight's shortcut in System Settings › Keyboard › Keyboard
Shortcuts › Spotlight, or choose another `hotkey` below.

## Quick Setup

**Prerequisites:** macOS 14 or later at runtime (Liquid Glass needs macOS 26); building from
source requires Swift 6+ and the macOS 26 SDK (Xcode / Command Line Tools via
`xcode-select --install`).

```bash
./dev install      # build ~/Applications/Pobu.app, start it now and at login
./dev uninstall    # remove the app, its login item and the pobu command
./dev run --show   # debug build, with the bar open (quit the installed copy first)
./dev check        # what CI checks: size limits, format, build, tests
./dev test         # tests only; extra arguments go to swift test
./dev format
```

`./dev install` also links `pobu` into `~/.local/bin`. With no argument it starts Pobu; a
second copy exits at once. With an argument it controls the running copy:

| Command | Action |
| :------ | :----- |
| `pobu toggle`, `show`, `hide` | Control the bar |
| `pobu quit` | Stop Pobu. `open ~/Applications/Pobu.app` starts it again |
| `pobu reload-config` | Read the config again |
| `pobu refresh-rates` | Fetch exchange rates now |
| `pobu dump` | Print the settings and where files are |
| `pobu debug-log` | Print the last 50 lines of the log |

## Configuration

Settings are in `~/.config/pobu/config`, one per line, in the manner of i3's. There is no need
for the file: without it, or for anything it leaves out, Pobu uses the defaults.

| Line | Default | What it does |
| :--- | :------ | :----------- |
| `hotkey <keys>` | `cmd+space` | Shows the bar; needs `cmd`, `opt` or `ctrl`, such as `opt+space` |
| `max-results <1–8>` | `8` | Rows shown at once |
| `show-recent on\|off` | `on` | List recent apps when the bar is empty |
| `files on\|off` | `on` | File search, by name and inside |
| `default-currency <code>` | the Mac's | What a bare amount converts to |
| `currency on\|off` | `on` | Daily exchange rate fetch |
| `currency-refresh <hours>` | `24` | Time between fetches |

`pobu reload-config` reads it again. A wrong line never stops Pobu: it changes nothing, and the
log gives its number and what was wrong.

## Limitations

- File search only sees what Spotlight has indexed.
- A content match shows the file, not the line.
- Time zones cover a built-in list of cities.
- Hotkeys are named by their place on a US keyboard.

## Privacy

No accounts and no telemetry. Pobu fetches exchange rates from
[Frankfurter](https://frankfurter.dev) about once a day; `currency off` stops that. Which apps
you open through it is saved on your Mac only, and typed text is never logged.

Errors go to `~/Library/Logs/pobu.log`; at 1 MB it moves to `pobu.log.1`.

## Tech Stack

| Layer | Technology |
| :---- | :--------- |
| **Language** | Swift (Swift Package Manager, no dependencies) |
| **UI** | AppKit: `NSPanel` with `NSGlassEffectView`; `NSVisualEffectView` before macOS 26 |
| **Search** | Spotlight (`NSMetadataQuery`) for files, FSEvents to notice new apps |
| **Hotkey** | Carbon `RegisterEventHotKey` |
| **Running** | `Pobu.app` in `~/Applications`, started at login by a launch agent |
| **Tooling** | `swift build`, Swift Testing, `swift format` (100-character lines) |

## Project Structure

| Directory | Description |
| :-------- | :---------- |
| `Sources/Pobu/App/` | Entry point, commands |
| `Sources/Pobu/Bar/` | The panel, the text field, the result list |
| `Sources/Pobu/Providers/` | Apps, math, units, time, money and files |
| `Sources/Pobu/Index/` | Watching the app folders, usage counts |
| `Sources/Pobu/Settings/` | The config file |
| `Sources/Pobu/System/` | Global hotkey, single-instance lock, logging |
| `Bundle/` | The app's `Info.plist` and icon |
| `Tests/PobuTests/` | Unit and bar tests (Swift Testing) |
| `dev`, `tools/` | `./dev`, the size limit checker and the icon builder |
| `.github/workflows/` | CI on every push and pull request |
| `docs/` | The spec and logo |

## License

[MIT](./LICENSE). Use it, change it, share it; keep the copyright notice.
