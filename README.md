<p align="center">
  <img src="docs/icon.png" width="128" alt="Fasti icon">
</p>

<h1 align="center">Fasti</h1>

<p align="center">
  <b>A proper calendar for the macOS menu bar.</b><br>
  Click the date — get a full month view with your events. Like Windows and Linux always had.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS_14+-000000?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift_6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <img src="https://img.shields.io/badge/License-MIT-green" alt="MIT License">
</p>

---

Clicking the clock in the macOS menu bar opens Notification Center — not a calendar. If you want to glance at a date, you reach for your phone. **Fasti** fixes that: it lives in your menu bar as a date/time text, and one click drops down a compact month calendar with your events — right where you're already looking.

<p align="center">
  <img src="docs/menubar.png" alt="Fasti in the menu bar">
</p>

## Features

- **Month view in one click** — compact popover anchored to the menu bar, current day highlighted
- **Your events, built in** — reads the system Calendar via EventKit (iCloud, Google, Exchange — whatever macOS already syncs), with dots on days that have events
- **Add events inline** — `+` button, title, all-day toggle, start/end times; saves straight to your default calendar
- **Day selection** — click any day to see its events
- **Month navigation** — arrows and a `Today` button
- **Menu-bar friendly** — monospaced digits, no Dock icon, remembers its position (`⌘`-drag it anywhere, it stays there across restarts)
- **Zero dependencies** — pure Swift 6, SwiftUI + AppKit + EventKit, builds with Command Line Tools only (no Xcode required)

<p align="center">
  <img src="docs/popover.png" width="300" alt="Month view">
  &nbsp;&nbsp;
  <img src="docs/events.png" width="260" alt="Day events">
</p>

## Install with an AI assistant (Claude, Codex, Kimi, DeepSeek, Qwen, …)

Not into compiling things? Hand this repository to your AI assistant and ask it to deploy Fasti for you:

- **[AGENTS.md](AGENTS.md)** — repo-level guidance for coding agents: architecture, build/test commands, and the macOS-specific gotchas encoded as conventions.
- **[SKILL.md](SKILL.md)** — a self-contained `fasti-deploy` skill: the assistant checks prerequisites, installs the prebuilt release (or builds from source), handles Gatekeeper and the calendar permission, sets up autostart, and verifies the result. One prompt, zero terminal knowledge required.

## Install (release)

1. Download `Fasti-1.0.0-macOS-arm64.zip` from [Releases](../../releases) and unzip it.
2. Move `MenuBarCalendar.app` to `/Applications` (or `~/Applications`).
3. **First launch:** the app is ad-hoc signed, so Gatekeeper will warn you. Right-click the app → **Open** → **Open**. (Or run `xattr -dr com.apple.quarantine /Applications/MenuBarCalendar.app`.)
4. On first run macOS asks for **Calendar access** — approve it, otherwise the events section stays empty.
5. *(Optional)* Autostart: **System Settings → General → Login Items → +** → add `MenuBarCalendar.app`.

> The release build is Apple Silicon (arm64). On Intel, build from source — it takes a minute (see below).

## Usage

| Action | Result |
| --- | --- |
| Click the date in the menu bar | Open/close the calendar popover |
| `‹` / `›` | Previous / next month |
| `Today` | Jump back to the current month and day |
| Click a day | Select it — its events are listed below |
| `+` | Add an event on the selected day |
| `⌘`-drag the menu bar text | Move it anywhere in the menu bar (position is remembered) |

**Tips**

- *Hide the duplicate system clock:* macOS won't let you remove it (it's the Notification Center button), but you can shrink it to a tiny analog icon:
  ```bash
  defaults write com.apple.menuextra.clock IsAnalog -bool true && killall ControlCenter
  ```
- *Icon hidden behind the notch?* macOS 26+ moves overflowing items behind the `«` chevron — open System Settings → **Menu Bar** to manage what stays visible.

## Build from source

Requires macOS 14+ and Command Line Tools (`xcode-select --install`). Full Xcode is **not** needed.

```bash
git clone https://github.com/toxy4ny/fasti.git
cd fasti
./build.sh          # swift build + .app packaging + ad-hoc codesign
open build/MenuBarCalendar.app
```

`build.sh` compiles the SwiftPM package, assembles `MenuBarCalendar.app`, embeds `AppIcon.icns` (regenerate it with `python3 make_icon.py` if you want a custom look) and ad-hoc signs the bundle.

Run the built-in EventKit write-path self-test (creates, reads back and deletes a test event):

```bash
open build/MenuBarCalendar.app --args --ek-write-test && sleep 3 && cat /tmp/mbc_selftest.txt
```

## How it works

`NSStatusItem` hosts the date/time text in the menu bar; an `NSPopover` anchored to it shows a SwiftUI month grid and the selected day's events fetched through `EKEventStore`. State lives in a plain `ObservableObject` — on the macOS 26+ SDKs `@State` became a macro whose plugin is missing from Command Line Tools, so this project deliberately uses `@Published` instead. Position persistence is `NSStatusItem.autosaveName`. No private APIs, no SIP tricks.

## Name

*Fasti* — the calendar registers of ancient Rome, public records of days and their events.

## License

[MIT](LICENSE)
