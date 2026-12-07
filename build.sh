#!/bin/bash
# Сборка MenuBarCalendar.app из SwiftPM-пакета без Xcode
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/MenuBarCalendar.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/MenuBarCalendar "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
# Иконка, если сгенерирована (make_icon.py в корне репозитория)
ICON_SRC="AppIcon.icns"
if [ -f "$ICON_SRC" ]; then
    mkdir -p "$APP/Contents/Resources"
    cp "$ICON_SRC" "$APP/Contents/Resources/AppIcon.icns"
fi

# Ad-hoc подпись — достаточно для локального запуска
codesign --force --deep --sign - "$APP"

echo "Готово: $APP"
