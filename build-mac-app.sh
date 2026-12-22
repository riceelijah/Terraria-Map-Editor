#!/bin/bash
# Builds an ad-hoc signed TEdit.app for this Mac without PowerShell.
# usage: ./build-mac-app.sh <new .app path>
set -euo pipefail
app=${1:?usage: ./build-mac-app.sh <new .app path>}
[ ! -e "$app" ] || { echo "$app already exists, move it first" >&2; exit 1; }
root=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rid=osx-$([ "$(uname -m)" = arm64 ] && echo arm64 || echo x64)

# same publish options as build-avalonia.ps1
dotnet publish "$root/src/TEdit5/TEdit5.csproj" -c Release -r "$rid" --self-contained true \
    --artifacts-path "$work/artifacts" -o "$work/publish" -p:PublishSingleFile=true \
    -p:VersionPrefix=5.3.0 -p:VersionSuffix=beta.6 -p:Version=5.3.0-beta.6

# data lives in Resources with links beside the executable, like build-avalonia-macos.ps1
bin="$app/Contents/MacOS" res="$app/Contents/Resources"
mkdir -p "$bin" "$res/schematics"
cp "$work/publish/TEdit5" "$work/publish/"*.dylib "$bin/"
chmod +x "$bin/"*
cp -R "$work/publish/Content" "$work/publish/MapColors.xml" "$work/publish/THIRD-PARTY-NOTICES.txt" "$root/LICENSE" "$res/"
cp "$root/schematics/"{Castle,SampleHouse}.{TEditHGSch,json} "$res/schematics/"
for name in Content schematics MapColors.xml THIRD-PARTY-NOTICES.txt; do ln -s "../Resources/$name" "$bin/$name"; done

mkdir "$work/TEdit.iconset"
for size in 16 32 128 256 512; do
    sips -z $size $size "$root/docs/Icons/tedit.png" --out "$work/TEdit.iconset/icon_${size}x$size.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$root/docs/Icons/tedit.png" --out "$work/TEdit.iconset/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns "$work/TEdit.iconset" -o "$res/TEdit.icns"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>dev.tedit.TEdit</string>
  <key>CFBundleName</key><string>TEdit</string>
  <key>CFBundleDisplayName</key><string>TEdit</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleExecutable</key><string>TEdit5</string>
  <key>CFBundleIconFile</key><string>TEdit.icns</string>
  <key>CFBundleVersion</key><string>5.3.0</string>
  <key>CFBundleShortVersionString</key><string>5.3.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
echo "built $app"
