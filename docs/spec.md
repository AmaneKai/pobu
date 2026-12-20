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

**Configuring default shortcuts and currencies**

I am now processing the newly provided specifications for the Pobu app, noting the specific decisions to set the default hotkey to Command-Space and to utilize either Frankfurter or ExchangeRate-API for currency data integration.

**Resolving open currency and licensing questions**

I am weighing the remaining design choices, leaning toward Frankfurter for its central-bank rates to handle currency conversions smoothly. I am also planning to package the release under the MIT license, deferring the bubble pop animation and recent apps toggle to post-launch updates.

**Discovering massive currency expansion updates**

I am thrilled to find that Frankfurter v2 has significantly broadened its scope for 2026. Reviewing the latest API data, it now comprehensively tracks two hundred nineteen distinct currencies alongside thirty-nine additional assets, vastly improving the depth of global financial metrics available for my current analysis.

**Evaluating API integration requirements**

I appreciate the absence of mandatory attribution links and API keys, making this ideal for a clean macOS launcher. Furthermore, the explicit encouragement of caching, lack of strict quotas, and open-source MIT backend ensure robust long-term reliability for handling these diverse global rates.

**Uncovering macOS Spotlight hotkey conflict**

I am analyzing a critical macOS gotcha where enabled system Spotlight settings intercept `⌘Space` before Carbon's `RegisterEventHotKey` can process it, which explains why our shortcut registration is failing.

**Catching broken cross-references**

I am investigating a specification anomaly in section 6.3 item 5, specifically tracking down the broken "see 12" cross-reference. Since section 12 actually addresses configuration rather than the intended bubble "pop" animation, I need to resolve this documentation mismatch to ensure accurate implementation details.

**Synthesizing open currency options**

I have located the correct bubble pop animation reference in section 7.2 and am now evaluating the remaining currency source choice between Frankfurter and ExchangeRate-API. I will recommend a reliable open-access API and integrate all user decisions into a finalized draft 2 specification.

**Refining final hotkey details**

I am reviewing the complete specification line by line to ensure absolute consistency. Having resolved the license placement and currency choices, I am now updating the default hotkey settings in section 6.2 to accurately reflect our chosen `⌘Space` configuration while addressing potential Spotlight conflicts.

**Analyzing Frankfurter API capabilities**

I am examining the technical specifics of the Frankfurter v2 API, focusing on its endpoint structure and its extensive support for 219 currencies from numerous central banks, ensuring our chosen data source is robust and well-documented for the final specification draft.

**Comparing free currency APIs**

I am weighing Frankfurter v2 against ExchangeRate-API. Frankfurter v2 now supports over 219 currencies without requiring an API key or mandatory attribution, while offering MIT-licensed self-hosting options and no strict quotas, making it significantly more robust for our minimalist launcher bar than its predecessor.

**Resolving currency parsing logic**

I am now detailing the specific Frankfurter v2 API response structure, noting its JSON array format and conversion formula. Additionally, I am addressing the ambiguous "krone" edge case in our specification's example to ensure our currency conversion implementation remains unambiguous and robust.

**Evaluating launcher startup behavior**

I am weighing the pros and cons of displaying recent apps when opening an empty launcher bar, noting how it leverages existing usage data. I lean toward making this enabled by default with a config toggle, while carefully considering how the `Enter` key should behave in this empty state.

**Updating specification sections for recents**

I am updating sections 6.1, 6.3, 7.1, and 12 to detail the recent apps startup behavior and its configuration toggle. Simultaneously, I am correcting the section 6.3 cross-reference to point to 7.2 and explicitly adding the MIT license to section 5 for final clarity.

**Auditing parsing design and code**

I am inspecting Section 8 to catch minor spec glitches, specifically noting that our `Result` protocol type name shadows Swift's standard library. Additionally, I am refining the global normalization rules to ensure multiplication character replacements apply only to math contexts rather than corrupting general text queries like currency conversions.

**Refining bare currency conversion**

I am tackling bare currency inputs like `$100`, establishing a default target currency via `Locale.current.currency` or config settings to prevent ambiguity. Simultaneously, I am confirming the `pobu` command-line IPC mechanism and updating Section 11.1 to mandate Frankfurter v2.

**Formatting updated specification draft**

I am now organizing the final response, emphasizing a clean, concise, and direct writing style with scannable tables. I am assembling the structured decisions, minor spec fixes, and the complete Draft 2 specification for direct integration into the project documentation.
