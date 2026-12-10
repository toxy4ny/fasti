---
name: fasti-deploy
description: Deploy Fasti, a menu bar calendar for macOS, on the user's MacBook. Use when the user asks to install, set up, or deploy Fasti / MenuBarCalendar, or points you at github.com/toxy4ny/fasti. Handles prebuilt release install (no compilation) or build-from-source, Gatekeeper bypass, calendar permission, autostart, and verification.
---

# fasti-deploy — install the Fasti menu bar calendar on macOS

This skill installs [Fasti](https://github.com/toxy4ny/fasti) — a menu bar calendar for macOS that shows a full month view with your events when you click the date. You do not need Xcode or any developer background: Route A installs a prebuilt app, Route B builds from source with Command Line Tools.

## Prerequisites check (run first, stop if they fail)

```bash
sw_vers            # macOS 14 (Sonoma) or newer required; developed and tested on macOS 27
uname -m           # arm64 → Route A (prebuilt) works; anything else → Route B (build from source)
```

If macOS < 14 or the user is on Intel without Xcode CLT, say so plainly and stop with instructions for the fix instead of improvising.

## Route A — prebuilt release (recommended, no compilation)

```bash
cd ~/Downloads
curl -L -o fasti.zip "https://github.com/toxy4ny/fasti/releases/download/v1.0.0/fasti-1.0.0-macOS-arm64.zip"
ditto -x -k fasti.zip .
mkdir -p ~/Applications
mv MenuBarCalendar.app ~/Applications/
xattr -dr com.apple.quarantine ~/Applications/MenuBarCalendar.app   # ad-hoc signed: clears the "damaged" Gatekeeper error
open ~/Applications/MenuBarCalendar.app
```

## Route B — build from source (works everywhere, needs CLT)

```bash
xcode-select -p >/dev/null 2>&1 || xcode-select --install          # Command Line Tools, not full Xcode
git clone https://github.com/toxy4ny/fasti.git ~/fasti-src
cd ~/fasti-src && ./build.sh                                        # swift build → .app → icon → ad-hoc sign
mkdir -p ~/Applications
rm -rf ~/Applications/MenuBarCalendar.app
cp -R build/MenuBarCalendar.app ~/Applications/
open ~/Applications/MenuBarCalendar.app
```

## After install — required steps

1. **Calendar permission.** On first run macOS asks for Calendar access. The user must approve it in the dialog (or later in System Settings → Privacy & Security → Calendars). Without it the popover works but the events section stays empty — say this explicitly, don't leave the user guessing.
2. **Verify it runs:** `pgrep -x MenuBarCalendar` prints a PID. The date/time text appears in the menu bar (top-right area). Clicking it opens the month popover.
3. **Optional autostart (login item):**
   ```bash
   osascript -e 'tell application "System Events" to make login item at end with properties {path:"'$HOME'/Applications/MenuBarCalendar.app", hidden:false}'
   ```

## Optional quality-of-life tweaks (offer, don't apply silently)

- Shrink the duplicate system clock to a tiny analog icon (the clock can't be removed — it's the Notification Center button):
  ```bash
  defaults write com.apple.menuextra.clock IsAnalog -bool true && killall ControlCenter
  ```
- The user can ⌘-drag the Fasti menu bar text anywhere; the position persists across restarts (`autosaveName`).
- On notched MacBooks macOS may hide the icon behind the system `«` overflow chevron — show the user where it is (System Settings → Menu Bar).

## Verification checklist (before declaring success)

- `pgrep -x MenuBarCalendar` returns a PID
- Clicking the menu bar text opens the popover (month grid, today highlighted)
- Events section shows "No events" or real events — not an access error
- If EventKit behavior is in doubt, run the built-in self-test:
  ```bash
  open ~/Applications/MenuBarCalendar.app --args --ek-write-test
  sleep 3 && cat /tmp/mbc_selftest.txt   # expect SAVE OK / READBACK 1 / CLEANUP OK
  ```

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| "App is damaged and can't be opened" | Ad-hoc signature + quarantine | `xattr -dr com.apple.quarantine` on the .app |
| Events section says access is off | Calendar permission denied | System Settings → Privacy & Security → Calendars → enable |
| Menu bar text not visible | macOS hid it behind the `«` overflow chevron (crowded bar / notch) | Click `«`, or manage in System Settings → Menu Bar |
| `open` doesn't start the app after rebuild | LaunchServices hiccup | Run the binary directly once: `MenuBarCalendar.app/Contents/MacOS/MenuBarCalendar`, then retry `open` |
| Self-test says "no calendar access" | Ran from a shell — TCC attributes it to the terminal, not the app | Run via `open --args --ek-write-test`, never directly |

## Notes for the agent

- Do not "improve" the install beyond these steps: no Homebrew services, no sudo, no SIP changes. Everything here is user-space and reversible (`rm -rf ~/Applications/MenuBarCalendar.app` + remove the login item uninstalls completely).
- The user may not know what a menu bar, Gatekeeper, or a login item is. Explain actions in one short sentence each, and prefer doing to lecturing.
