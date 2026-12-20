# Pobu: Spec

> **Pobu** (pop + bubble): a small, fast launcher for macOS.
> You press a key. A bar pops up. You type. You press Enter.

Status: draft 2. Date: 2026-12-20.

---

## 1. Summary

Pobu is a stripped-down, open-source launcher for macOS (MIT license). It opens apps. It answers
quick questions (math, units, time zones, currency). It uses only native macOS UI. It has no
accounts, no extension store, and no AI.

Pobu is a separate project from Rifo. It shares no code and no branding with Rifo. It reuses
the same tooling style (Swift Package Manager, a `./dev` script, i3-style config).

## 2. Goals

1. **Fast.** The bar appears in under 50 ms after the hotkey.
2. **Light.** The app is a few MB and uses little memory when idle.
3. **Native.** AppKit only. No Electron. No web views.
4. **Quick answers.** Match the feel of Spotlight for math, units, time zones, and currency.
5. **Private.** No telemetry. No accounts. The only network call is a daily currency fetch,
   and the user can turn it off.
6. **Small to maintain.** Each feature is a small module that the user can remove.

## 3. Non-goals

1. AI or chat.
2. An extension store or plugin system.
3. Accounts, sync, or cloud features.
4. Weather, stocks, sports, or news.
5. A calendar view.
6. Windows or Linux support.

## 4. Users

One user first: the author. The app is for people who want Spotlight's speed with a few
extras and no bloat.

## 5. Name and branding

| Item | Value |
| :--- | :---- |
| Name | Pobu (from "pop" + "bubble") |
| Command-line name | `pobu` |
| License | MIT (open source) |
| Logo | A 16×16 pixel-art bubble. See section 5.1. |
| Style | Pixel art. Cute. Clear at small sizes. |

### 5.1 Logo palette

The icon is a see-through bubble. Alpha is part of the design.

| Part | Hex | Opacity |
| :--- | :-- | :------ |
| Outline | `#0C345C` | 92% |
| Light rim | `#5AD6E0` | 88% |
| Mid rim | `#2EACCA` | 78% |
| Dark rim | `#2086B0` | 67% |
| Body, dark | `#186296` | 24% to 61% |
| Body, mid | `#2086B0` | 24% to 61% |
| Body, light | `#2EACCA` | 24% to 61% |
| Main glint | `#DEFCFF` | 100% |
| Second glint | `#8EEEEA` | 92% |
| Shine | `#FFFFFF` | 100% |
| Pink pixels | `#FFAAE0` | 100% |
| Lilac pixels | `#BE9EFF` | 100% |
| Yellow-green pixel | `#E0FF62` | 100% |

Source file: `Bundle/pobu_16x16_source.png`. Export sizes: 32, 64, 128, 256, 512, 1024.
Scale with nearest-neighbor only.

## 6. User experience

### 6.1 Basic flow

1. The user presses the global hotkey.
2. A small bar appears, centered near the top of the screen. The text field has focus.
   By default, the list shows recently used apps right away (configurable; see 12).
3. The user types. Results update as they type.
4. The user presses Enter. Pobu runs the selected result and hides the bar.
5. Escape, or a click outside the bar, hides it without running anything.

### 6.2 Keys

| Key | Action |
| :-- | :----- |
| Hotkey (default `⌘Space`) | Show or hide the bar |
| `↑` / `↓` | Move the selection |
| `Enter` | Run the selected result |
| `⌘C` | Copy the selected answer (math, units, time, currency) |
| `Tab` | Show more conversions for the selected answer |
| `⌘1` … `⌘9` | Run result 1 to 9 |
| `Esc` | Hide the bar |

`⌘Space` is Spotlight's default shortcut. To use it with Pobu, disable or rebind Spotlight in
System Settings → Keyboard → Keyboard Shortcuts → Spotlight, or set another `hotkey` in
`~/.config/pobu/config`. At launch, Pobu checks `CopySymbolicHotKeys` and logs a clear warning
if Spotlight still owns `⌘Space`.

### 6.3 Look

1. One text field and a short list of results. Show at most 8 results.
2. Use system materials: `NSVisualEffectView`, and `NSGlassEffectView` on macOS 26.
3. Follow light mode, dark mode, and the accent color.
4. Use SF Symbols or app icons in the result rows. No custom chrome.
5. Optional later: a short bubble "pop" animation when the bar opens or closes (see 7.2).

## 7. Features

### 7.1 Version 1

#### Apps
1. Search installed apps by name, with fuzzy matching.
2. Open the chosen app with `NSWorkspace`.
3. Rank by match quality first, then by how often and how recently the user picks the app.
4. When the text field is empty and `show-recent` is `on`, list the most recently launched apps.

#### Math
1. Evaluate expressions as the user types: `956*23.94`, `2020/15`, `(4+5)^2`.
2. Support `+ - * / ^ %`, parentheses, and decimals.
3. Support a few functions: `sqrt`, `abs`, `round`, `floor`, `ceil`, `sin`, `cos`, `tan`, `log`, `ln`.
4. Support constants: `pi`, `e`.
5. Show the answer as the top result. `⌘C` copies it.
6. Never crash on bad input. Show nothing while the expression is incomplete.

#### Units and temperature
1. Parse `32 ft to meters`, `25 lbs`, `54 yards`, `5 km in miles`.
2. Parse temperature: `98.8F`, `32C`, `340K in F`.
3. A bare unit with no target converts to a sensible default (miles to km, lbs to kg).
4. `Tab` shows other common targets.
5. Use Apple's `Measurement` and `Unit` types.

#### Time zones
1. Parse `time in tokyo`, `japan local time`, `time in paris`.
2. Use a built-in table of cities and their time zones. No network.
3. Show the local time, the date, and the offset from the user's zone.

#### Currency
1. Parse `100 usd to php`, `$100`, `300 krone in euros`.
2. A bare currency with no target converts to the configured `default-currency`, or the
   system locale's currency (`Locale.current.currency`) if unset (falling back to `USD` if the
   input already matches the default).
3. Fetch rates once at launch (if stale) and then about once a day from Frankfurter v2.
4. Save the rates to a file on disk. Convert from that file.
5. Make no network call while the user types.
6. When offline, use the last saved rates and show their age.
7. The user can turn the fetch off: `currency off` in the config.
8. `peso`, `dollar`, `$` and `krone` mean the Mac's currency if it is one of them. Otherwise they
   mean MXN, USD and NOK. Yen and won show no decimals.

#### Copy
1. `⌘C` copies the selected answer.

### 7.2 Later versions

In rough order:

1. Clipboard history.
2. Quicklinks: a short name opens a URL or folder.
3. Aliases: custom short names for apps and commands.
4. Snippets: a short key expands to longer text.
5. Window snapping: halves and corners.
6. Dictionary lookup: `define word`.
7. System commands: lock, sleep, empty trash, toggle dark mode.
8. File search with a Quick Look preview.
9. Settings window.
10. Bubble pop animation.

## 8. Parsing design

Each feature is a small **answer provider**. A provider is a module with one job.

```swift
protocol AnswerProvider: Sendable {
    /// Returns nil if the text is not for this provider.
    func answer(for query: String) -> [SearchResult]?
}
```

Rules:

1. The bar sends the query to every provider.
2. A provider does a cheap pattern test first. It returns nil right away if the text does not match.
3. App search is also a provider.
4. The bar ranks the results. Direct answers (math, units, time, currency) rank above apps.
   Exact app-name matches rank above direct answers.
5. A provider never blocks the main thread.
6. A provider never throws. Bad input returns nil.

Parsing notes:

1. Do not use `NSExpression` for math. It raises Objective-C exceptions that Swift cannot catch,
   and a half-typed expression like `5--` would crash the app. Write a small parser in Swift with
   no dependencies.
2. Normalize the text first: trim and lowercase. In math only, read `x` and `×` as `*` and ignore
   `,` in numbers.
3. Unit and currency phrases use one grammar: `<number> <unit> (to|in|->) <unit>`.
4. Currency codes and common names (`usd`, `dollar`, `peso`, `euro`, `yen`) map to ISO codes.

## 9. Performance

| Measure | Target |
| :------ | :----- |
| Hotkey press to bar visible | under 50 ms |
| Keystroke to updated results | under 16 ms for apps, math, units, time |
| Idle memory | under 50 MB |
| Idle CPU | about 0% |
| App size | a few MB |

How to reach these targets:

1. Run all the time. Start at login with a launch agent. Run as an accessory app (no Dock icon).
2. Create the window once at launch. Hide it with `orderOut`. Show it with `makeKeyAndOrderFront`.
   Never rebuild it.
3. Build the app index at launch. Keep it in memory. Update it when files change (FSEvents on
   `/Applications`, `/System/Applications`, `~/Applications`).
4. Run slow searches off the main thread. Cancel a search when a new key arrives.
5. Use a simple fuzzy match: subsequence match with bonuses for prefixes and word starts,
   plus a small boost for apps the user picks often.
6. Load nothing lazily on the first keystroke. Warm up everything at launch.

## 10. Architecture

```
Hotkey ──► BarController ──► Providers ──► SearchResults ──► ResultList
              ▲                                                │
              └─────────────────── Enter / ⌘C ◄────────────────┘
```

Planned folder layout. It copies Rifo's style.

| Directory | Purpose |
| :-------- | :------ |
| `Sources/Pobu/App/` | Entry point, single-instance lock, commands |
| `Sources/Pobu/Bar/` | The panel, the text field, the result list |
| `Sources/Pobu/Providers/` | One file per provider: apps, math, units, time, currency |
| `Sources/Pobu/Index/` | App index, file watching, usage counts |
| `Sources/Pobu/Settings/` | Config file: defaults, parsing, checking |
| `Sources/Pobu/System/` | Global hotkey, logging, crash reports |
| `Sources/Pobu/Support/` | Small extensions |
| `Bundle/` | `Info.plist`, icon, the 16×16 source |
| `Tests/PobuTests/` | Unit tests |
| `dev`, `tools/` | The one command for check, test, package, install |
| `docs/` | This spec and the logo |

## 11. Technology

| Layer | Choice |
| :---- | :----- |
| Language | Swift 6 with Swift Package Manager. No dependencies. |
| UI | AppKit: borderless `NSPanel`, `NSTextField`, `NSStackView`. |
| Hotkey | Carbon `RegisterEventHotKey`. It needs no permission. |
| App search | Scan `.app` bundles, then watch for changes with FSEvents. |
| Open app | `NSWorkspace` |
| Units | `Measurement`, `Unit`, `UnitConverter` |
| Time zones | `TimeZone` plus a built-in city table |
| Math | A small hand-written parser |
| Currency | Frankfurter v2 daily rates, cached to disk. See 11.1. |
| Running | `Pobu.app` in `~/Applications`, started by a launch agent |
| Tests | Swift Testing |
| Format | `swift format`, 100-character lines |
| Minimum macOS | macOS 14. Glass material needs macOS 26. |

### 11.1 Currency source

Use Frankfurter v2. It needs no API key. Check its current terms before building M6.

Fetch rarely. Save the rates, a timestamp, and the source name to
`~/Library/Application Support/Pobu/rates.json`.

## 12. Configuration

A plain file at `~/.config/pobu/config`. One setting per line, in the manner of Rifo and i3.
The file is optional. Without it, Pobu uses the defaults.

| Line | Default | Meaning |
| :--- | :------ | :------ |
| `hotkey <keys>` | `cmd+space` | Show or hide the bar |
| `max-results <n>` | `8` | Results shown |
| `show-recent on\|off` | `on` | List recent apps when the field is empty |
| `default-currency <code>` | system locale | Target for a bare currency |
| `currency on\|off` | `on` | Daily rate fetch |
| `currency-refresh <hours>` | `24` | Time between fetches |
| `alias <name> <app or command>` | none | Short names (later) |
| `quicklink <name> <url>` | none | Short links (later) |

A wrong line never stops Pobu. It changes nothing, and the log says which line and why.
`pobu reload-config` reads the file again.

## 13. Files and logs

| Path | Content |
| :--- | :------ |
| `~/.config/pobu/config` | Settings |
| `~/Library/Application Support/Pobu/usage.json` | How often and how recently the user picks each app |
| `~/Library/Application Support/Pobu/rates.json` | Cached currency rates |
| `~/Library/Logs/pobu.log` | Log. Rotates at 1 MB. |

The log names apps and never logs what the user types.

## 14. Command line

`pobu` with no argument starts the app. A second copy exits at once. With an argument, it sends
the command to the running copy.

```
pobu toggle | show | hide | reload-config | refresh-rates | dump | debug-log
```

## 15. Permissions

| Feature | Permission |
| :------ | :--------- |
| Hotkey, bar, app search, math, units, time, currency | None |
| Clipboard history (later) | None for reading the pasteboard |
| Snippets, window snapping (later) | Accessibility |

Version 1 asks for no permission.

## 16. Privacy

1. No telemetry.
2. No accounts.
3. One optional network call: the daily rate fetch. It sends no personal data.
4. Never log typed text.

## 17. Testing

1. Unit tests for every parser: math, units, temperature, time zones, currency phrases.
2. Tests that bad input returns nil and never crashes (`5--`, `((`, `1/0`, empty text).
3. Tests for fuzzy ranking.
4. Tests for config parsing, including wrong lines.
5. Manual speed test: measure hotkey to visible with a stopwatch or signposts.
6. CI runs the format check, the build with warnings as errors, and the tests on macOS.

## 18. Milestones

| # | Milestone | Done when |
| :- | :-------- | :-------- |
| M0 | Project setup | `./dev check` passes. An empty app starts at login. |
| M1 | The bar | The hotkey shows and hides a panel with a text field. Under 50 ms. |
| M2 | App search | Typing finds apps. Enter opens them. Index updates by itself. |
| M3 | Math | The math examples in 7.1 work. Bad input never crashes. |
| M4 | Units and temperature | The unit examples in 7.1 work. `Tab` shows more. |
| M5 | Time zones | `time in <city>` works offline. |
| M6 | Currency | Rates fetch, cache, and convert. Offline works. |
| M7 | Polish | Config file, log, CLI, icon, install script. |
| M8+ | Later features | One at a time, from 7.2. |

Version 1 means M0 to M7.

## 19. Risks

| Risk | Plan |
| :--- | :--- |
| The bar feels slow | Pre-build the window. Keep the index in memory. Measure early. |
| Spotlight or another app owns the hotkey | Make it configurable. Log a clear warning. |
| Math parsing edge cases | Write the parser by hand. Test odd input. |
| The currency API changes or closes | Keep the source behind one small interface. Easy to swap. |
| Accessibility permission resets after each build | Use a local signing certificate, like Rifo. |
| Scope grows | Keep the non-goals list. Add features one at a time. |
