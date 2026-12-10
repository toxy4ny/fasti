# AGENTS.md — Fasti (MenuBarCalendar)

Guidance for AI coding agents (Claude Code, Codex, Kimi, Cursor, DeepSeek, Qwen, etc.) working in this repository.

## What this is

**Fasti** is a macOS menu bar calendar: an `NSStatusItem` showing date/time text in the menu bar plus an `NSPopover` with a SwiftUI month grid and EventKit events. One click on the date opens a full month view — like Windows and Linux always had.

- Language: Swift 6 (SwiftUI + AppKit + EventKit), zero third-party dependencies
- Package: SwiftPM executable target, manual `.app` bundling (no Xcode project)
- Requirements: macOS 14+, Command Line Tools only (full Xcode **not** required)

## Repository layout

```
Package.swift                      SwiftPM manifest (platform: macOS 14)
Sources/MenuBarCalendar/
  main.swift                       App entry; --ek-write-test flag runs self-test and exits
  AppDelegate.swift                NSStatusItem + NSPopover wiring, clock text timer
  CalendarView.swift               SwiftUI UI + CalendarModel (ObservableObject), EventKit logic
  EKWriteTest.swift                EventKit write-path self-test (save → read → delete)
Info.plist                         Bundle metadata; includes NSCalendarsUsageDescription (required)
build.sh                           swift build → .app assembly → icon embed → ad-hoc codesign
make_icon.py                       Programmatic icon generator (PIL+numpy) → AppIcon.icns
AppIcon.icns                       Pre-generated icon, embedded by build.sh
docs/                              README images
```

## Build, run, test

```bash
./build.sh                                  # produces build/MenuBarCalendar.app
open build/MenuBarCalendar.app              # run

# EventKit write-path self-test (create → read back → delete a test event)
open build/MenuBarCalendar.app --args --ek-write-test
sleep 3 && cat /tmp/mbc_selftest.txt        # expect: SAVE OK / READBACK 1 / CLEANUP OK
```

There is no unit test target; the self-test flag plus manual popover verification is the current testing approach. Keep it that lightweight unless a change genuinely needs more.

## Non-negotiable conventions (hard-won, do not "fix" them)

1. **Do not use `@State`, `@StateObject` is OK.** On the macOS 26+ SDK, `@State` became an accessor macro (`SwiftUIMacros.StateMacro`), and Command Line Tools ship without the macro plugin. `@State` assignments fail with "cannot assign to property: 'self' is immutable". All view state lives in `CalendarModel` (`ObservableObject` + `@Published`). `@StateObject` and `@ObservedObject` are still classic property wrappers and are fine.
2. **EventKit needs no sandbox entitlements here.** The app is not sandboxed; `NSCalendarsUsageDescription` in Info.plist is required and sufficient. `requestFullAccessToEvents` covers both read and write — do not add entitlements or extra permission logic.
3. **TCC attributes CLI processes to the responsible parent.** Running the binary directly from a shell gets *denied* calendar access even when the `.app` has it. Self-tests must run via `open app --args --ek-write-test` so LaunchServices gives the process its own TCC identity. Output goes to `/tmp/mbc_selftest.txt` because `open` does not return stdout.
4. **Position persistence:** `NSStatusItem.autosaveName` is what keeps the menu bar position across restarts after the user ⌘-drags the item. There is no public API for status item ordering — do not try to force one.
5. **`ForEach` with `id: \.self` drops duplicates.** Weekday initials repeat (T/S), so grids must use `enumerated()` + index-based ids.
6. **Ad-hoc signing is intentional.** Users bypass Gatekeeper with right-click → Open or `xattr -dr com.apple.quarantine`. Document this rather than "fixing" it; there is no paid Developer ID involved.

## Release process (maintainers)

```bash
./build.sh
cd build && ditto -c -k --keepParent MenuBarCalendar.app ../../fasti-<version>-macOS-arm64.zip
```

Attach the zip to a GitHub release. Apple Silicon (arm64) only; Intel users build from source.

## Gotchas when editing

- Popover is `transient`: it closes on app deactivation. Coordinate-based UI automation against a live user's desktop is unreliable — prefer the self-test hook and ask the human for visual checks.
- `EKEventStoreChanged` fires `loadEvents()`; keep that path cheap — it runs on every popover open.
- Time/dates: use `Calendar.autoupdatingCurrent` and locale-aware formatters; the menu bar text format is `EEE d MMM  HH:mm`.
