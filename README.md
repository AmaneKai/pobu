# Pobu

A small, fast launcher for macOS. Press `⌘Space`, type, press Enter.

<img src="docs/logo.png" width="128" alt="Pobu logo">

## What it does

- Opens apps, with fuzzy matching and recently used apps
- Finds files and folders by name, using Spotlight's index
- Calculates: `(4+5)^2`
- Converts units and temperature: `32 ft to m`, `98.8F`
- Offers a search inside files or a dictionary lookup for whatever you typed
- Shows the time elsewhere: `time in tokyo`
- Converts currency: `100 usd to php`

## Install

Needs macOS 14 or later and Swift 6.

```sh
./dev install     # builds, installs to ~/Applications and starts at login
./dev uninstall   # removes the app and its login item
```

To use `⌘Space`, turn off Spotlight's shortcut in System Settings → Keyboard → Keyboard
Shortcuts → Spotlight, or choose another `hotkey` below.

## Keys

| Key | Action |
| :-- | :----- |
| `↑` `↓` | Move the selection |
| `Enter` | Open the app or copy the answer |
| `⌘1` … `⌘9` | Run that result |
| `⌘C` | Copy the answer or file path |
| `⌘Return` | Show the app or file in Finder |
| `Tab` | Show more conversions of units or money |
| `Esc` | Hide |

## Config

Optional, in `~/.config/pobu/config`. Run `pobu reload-config` after changing it.

```
hotkey cmd+space
max-results 8
show-recent on
files on
default-currency usd
currency on
currency-refresh 24
```

## Command line

`./dev install` links `pobu` into `~/.local/bin`.

| Command | Action |
| :------ | :----- |
| `pobu toggle`, `show`, `hide` | Control the bar |
| `pobu quit` | Stop Pobu. `open ~/Applications/Pobu.app` starts it again |
| `pobu reload-config` | Read the config again |
| `pobu refresh-rates` | Fetch exchange rates now |
| `pobu dump` | Print the settings and where files are |
| `pobu debug-log` | Print the end of `~/Library/Logs/pobu.log` |

## Privacy

No accounts and no telemetry. Pobu fetches exchange rates from
[Frankfurter](https://frankfurter.dev) about once a day; `currency off` stops that. It saves which
apps you open through it, on your Mac only.

## Development

```sh
./dev run --show
./dev check       # format lint, build with warnings as errors, tests
./dev format
```

## License

MIT
