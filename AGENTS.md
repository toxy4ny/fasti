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
  main.swift                       App entry; includes a legacy developer-only write test
  AppDelegate.swift                NSStatusItem + NSPopover wiring, clock text timer
  CalendarView.swift               SwiftUI UI + CalendarModel (ObservableObject), EventKit logic
  EKWriteTest.swift                Legacy EventKit write test; not for routine verification
Info.plist                         Bundle metadata; includes NSCalendarsUsageDescription (required)
build.sh                           swift build → .app assembly → icon embed → ad-hoc codesign
make_icon.py                       Programmatic icon generator (PIL+numpy) → AppIcon.icns
AppIcon.icns                       Pre-generated icon, embedded by build.sh
docs/                              README images
```

## Build, run, test

```bash
./build.sh                                  # produces build/MenuBarCalendar.app
open build/MenuBarCalendar.app              # run the bundle through LaunchServices
```

There is no unit test target. For a smoke check, open the menu bar popover and verify that the month grid renders. If the user granted Calendar access, verify that the agenda loads or shows an empty state without recording event details.

Do not run the legacy EventKit write self-test during installation or routine verification. Its cleanup matches events by title across calendars and can delete an existing writable event. Any intentional test of Calendar writes must use an isolated test account with fictional events and no synced personal calendars.

## Non-negotiable conventions (hard-won, do not "fix" them)

1. **Do not use `@State`, `@StateObject` is OK.** On the macOS 26+ SDK, `@State` became an accessor macro (`SwiftUIMacros.StateMacro`), and Command Line Tools ship without the macro plugin. `@State` assignments fail with "cannot assign to property: 'self' is immutable". All view state lives in `CalendarModel` (`ObservableObject` + `@Published`). `@StateObject` and `@ObservedObject` are still classic property wrappers and are fine.
2. **EventKit needs no sandbox entitlements here.** The app is not sandboxed; `NSCalendarsUsageDescription` in Info.plist is required and sufficient. `requestFullAccessToEvents` covers both read and write — do not add entitlements or extra permission logic.
3. **Launch the bundle through LaunchServices.** Use `open build/MenuBarCalendar.app` for manual app checks. Launching the executable directly from the shell can attribute Calendar access to the terminal instead of the app.
4. **Position persistence:** `NSStatusItem.autosaveName` is what keeps the menu bar position across restarts after the user ⌘-drags the item. There is no public API for status item ordering — do not try to force one.
5. **`ForEach` with `id: \.self` drops duplicates.** Weekday initials repeat (T/S), so grids must use `enumerated()` + index-based ids.
6. **Ad-hoc signing is intentional.** Release builds are not notarized. If Gatekeeper blocks first launch, let the user follow [Apple's instructions](https://support.apple.com/en-us/102445). Do not remove quarantine or change security settings. See [SKILL.md](SKILL.md) for the release digest and install steps.

## Release process (maintainers)

```bash
./build.sh
cd build && ditto -c -k --keepParent MenuBarCalendar.app ../../fasti-<version>-macOS-arm64.zip
```

Attach the zip to a GitHub release. Apple Silicon (arm64) only; Intel users build from source.

## Gotchas when editing

- Popover is `transient`: it closes on app deactivation. If you cannot inspect it reliably, ask the user to confirm the visual check. Do not substitute the write self-test.
- `EKEventStoreChanged` fires `loadEvents()`; keep that path cheap — it runs on every popover open.
- Time/dates: use `Calendar.autoupdatingCurrent` and locale-aware formatters; the menu bar text format is `EEE d MMM  HH:mm`.
