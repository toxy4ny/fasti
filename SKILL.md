---
name: fasti-deploy
description: Install Fasti (MenuBarCalendar) on macOS when the user explicitly asks to install or set it up. Covers the verified prebuilt release or a source build, user-controlled first launch, optional calendar access and login item, and read-only verification.
---

# fasti-deploy — install the Fasti menu bar calendar on macOS

[Fasti](https://github.com/toxy4ny/fasti) opens a month calendar from the macOS menu bar. A repository link by itself is not a request to install anything.

## Prerequisites

Check `sw_vers -productVersion` and `uname -m`. Fasti requires macOS 14 or later. Use the prebuilt release on Apple Silicon (arm64); use a source build on Intel or if the user requests it.

## Route A — prebuilt release (Apple Silicon)

1. Download the [Fasti 1.0.0 ZIP](https://github.com/toxy4ny/fasti/releases/download/v1.0.0/fasti-1.0.0-macOS-arm64.zip) into a fresh staging directory. Use the uploaded app ZIP, not the generated source archive.
2. Run `shasum -a 256 fasti-1.0.0-macOS-arm64.zip` in that directory. The [release asset](https://github.com/toxy4ny/fasti/releases/expanded_assets/v1.0.0) lists this SHA-256:

   `57e5a74d8b7495aac402a0f9a84bdb7cb0d222b475583fb649ecc593ab2db0ff`

   Stop if the digest does not match. A match verifies the download against the published asset; it does not mean the app is notarized.
3. Extract the ZIP in the staging directory and confirm it contains `MenuBarCalendar.app`. Install it in `~/Applications`. If a copy already exists, confirm the replacement with the user and retain the working copy until the new bundle is staged and verified.

## Route B — build from source

Check for Command Line Tools with `xcode-select -p`. If they are missing, have the user approve the macOS installer started by `xcode-select --install`; full Xcode is not required. Clone the repository into a fresh directory, or use an existing checkout without overwriting local changes.

```bash
git clone https://github.com/toxy4ny/fasti.git
cd fasti
./build.sh
```

If the build succeeds, confirm `build/MenuBarCalendar.app` exists before copying it to `~/Applications`. Use the same replacement precautions as for the prebuilt release. A failed build must leave any installed copy untouched.

## First launch and verification

1. Open the installed bundle by its full path. The app is ad-hoc signed and not notarized. If Gatekeeper blocks launch, stop and show the user [Apple's documented first-launch steps](https://support.apple.com/en-us/102445). Let the user decide whether to proceed in System Settings → Privacy & Security. Do not remove quarantine or change system security settings.
2. The user decides whether to grant Calendar access in the macOS dialog. Without access the month grid still works, but events are unavailable.
3. Click the date in the menu bar and confirm the month grid renders and today is highlighted when opening on today's date. If access was granted, confirm the agenda loads or shows an empty state without quoting or capturing event details. If the popover cannot be inspected, ask the user to confirm it rather than treating a running process as proof.
4. Keep verification read-only. Do not run the EventKit write self-test on the user's calendar: cleanup can delete an existing event with the same test title.
5. Offer a login item only if the user wants Fasti to start at login. Use System Settings → General → Login Items. Leave other system preferences alone.
