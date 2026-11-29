#!/bin/bash
# Packs the Mario Golf 64 PC port into a double-clickable macOS app:
#   ~/Applications/Mario Golf 64.app
# Run it again after rebuilding the port (cmake --workflow --preset macos)
# to put the new build into the app.
set -euo pipefail

# The repository: two folders up from this script
SRC=$(cd "$(dirname "$0")/../.." && pwd)
BIN=$SRC/build/pc/macos/port/src/mariogolf64
APP=~/Applications/"Mario Golf 64.app"
DATA=~/"Library/Application Support/mariogolf64/mariogolf64"

[ -x "$BIN" ] || { echo "No build at $BIN; run: cd $SRC && cmake --workflow --preset macos"; exit 1; }

VERSION=$("$BIN" --version 2>&1 | sed -n 's/.*mariogolf64 \([0-9.]*\).*/\1/p' | head -1)
VERSION=${VERSION:-1.0.0}

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/mariogolf64-bin"

# The launcher: run the game in this process (exec), logging to a file,
# since an app has no Terminal to print to
cat > "$APP/Contents/MacOS/mariogolf64" <<'EOF'
#!/bin/bash
mkdir -p ~/Library/Logs
exec "$(dirname "$0")/mariogolf64-bin" "$@" >> ~/Library/Logs/mariogolf64.log 2>&1
EOF
chmod +x "$APP/Contents/MacOS/mariogolf64"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>                 <string>Mario Golf 64</string>
    <key>CFBundleDisplayName</key>          <string>Mario Golf 64</string>
    <key>CFBundleIdentifier</key>           <string>org.mariogolf64.port</string>
    <key>CFBundleExecutable</key>           <string>mariogolf64</string>
    <key>CFBundlePackageType</key>          <string>APPL</string>
    <key>CFBundleShortVersionString</key>   <string>$VERSION</string>
    <key>CFBundleVersion</key>              <string>$VERSION</string>
    <key>LSMinimumSystemVersion</key>       <string>13.0</string>
    <!-- A game, so that macOS can use Game Mode for it -->
    <key>LSApplicationCategoryType</key>    <string>public.app-category.sports-games</string>
    <key>LSSupportsGameMode</key>           <true/>
    <key>NSHighResolutionCapable</key>      <true/>
    <!-- Keep the system from napping the app while it plays -->
    <key>NSAppSleepDisabled</key>           <true/>
</dict>
</plist>
EOF

# Ad-hoc signature for the bundle as a whole
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

# The game looks for baserom.us.z64 in its data folder
mkdir -p "$DATA"
if [ ! -f "$DATA/baserom.us.z64" ]; then
    if [ -f "$SRC/baserom.us.z64" ]; then
        cp "$SRC/baserom.us.z64" "$DATA/baserom.us.z64"
    else
        echo "No baserom.us.z64 in $SRC: the app will ask you for your ROM when it opens"
    fi
fi

echo "Made $APP (version $VERSION)"
