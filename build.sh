#!/bin/sh
# Builds Spacer.app next to this script and installs it to ~/Applications.
set -e
cd "$(dirname "$0")"
rm -rf Spacer.app
mkdir -p Spacer.app/Contents/MacOS
swiftc -O main.swift -o Spacer.app/Contents/MacOS/Spacer
cat > Spacer.app/Contents/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Spacer</string>
<key>CFBundleIdentifier</key><string>com.vsenderov.spacer</string>
<key>CFBundleExecutable</key><string>Spacer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>12.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - Spacer.app
mkdir -p ~/Applications
rm -rf ~/Applications/Spacer.app
cp -R Spacer.app ~/Applications/
echo "Installed ~/Applications/Spacer.app"
