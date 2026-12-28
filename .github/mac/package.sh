#!/bin/bash
# Manual, repeatable packaging of the public browser ZIP. No signing key required.
set -euo pipefail
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 MACOSX_DEPLOYMENT_TARGET=13.5
here="$(cd "$(dirname "$0")" && pwd)"
out="$PWD/Release"
mkdir -p "$out"
work="$(mktemp -d "$RUNNER_TEMP/ratnick3.XXXXXX")"
cd "$work"
echo "macOS $(sw_vers -productVersion), $(uname -m)"
curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --connect-timeout 15 --max-time 120 \
 https://github.com/loru77/skypier-catalog/releases/download/rat-nick-3-v7.1.1/RAT-NICK-3-7.1.1-Browser.zip -o game.zip
echo '5e9fea1908c453418e4d9aeba8319583bec124cf02f2f341cf0ca72185493017  game.zip' | shasum -a 256 -c -
name=RAT-NICK-3-7.1.1-macOS.dmg
if [[ "${CHECK_PUBLISHED:-false}" == true ]]; then
  mkdir -p reference
  bundle=reference
  mkdir -p "$bundle/Resources"
  unzip -p game.zip 'RAT NICK 3.html' > "$bundle/Resources/RatRace.html"
  curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --connect-timeout 15 --max-time 120 \
    "https://github.com/loru77/skypier-catalog/releases/download/rat-nick-3-v7.1.1/$name" -o "$name"
  echo "70dbed9abbd4b3505efc482452785a844e78e0c4904bb385a2c9208211637e48  $name" | shasum -a 256 -c -
  echo "PASS published RAT NICK 3 $name"
else
  app='image/RAT NICK 3.app'
  bundle="$app/Contents"
  bin="$bundle/MacOS/RatRace"
  mkdir -p "$bundle/MacOS" "$bundle/Resources"
  unzip -p game.zip 'RAT NICK 3.html' > "$bundle/Resources/RatRace.html"
  echo "71d21f06ac793a4796e2dd30823ce21f51edb6cc172c1fc5d304d49c0aba4e05  $bundle/Resources/RatRace.html" | shasum -a 256 -c -
  cp "$here/Info.plist" "$bundle/"
  cp "$here/Laron.icns" "$here/Check.js" "$bundle/Resources/"
  plutil -lint "$bundle/Info.plist"
  for arch in arm64 x86_64;do
    xcrun clang -arch "$arch" -O2 -Wall -fobjc-arc -mmacosx-version-min=13.5 -framework AppKit -framework WebKit "$here/BrowserHost.m" -o "host-$arch"
  done
  xcrun lipo -create host-arm64 host-x86_64 -output "$bin"
  chmod 755 "$bin"
  xcrun strip -x "$bin"
  xcrun lipo "$bin" -verify_arch x86_64 arm64
  xcrun otool -arch all -L "$bin"
  codesign --force --sign - --timestamp=none "$app"
  codesign --verify --deep --strict --all-architectures "$app"
  "$bin" --self-test
  ln -s /Applications image/Applications
  hdiutil create -quiet -volname 'RAT NICK 3' -fs HFS+ -srcfolder image -format UDZO -o "$name"
fi
hdiutil verify "$name" >/dev/null
mkdir volume Applications
hdiutil attach -nobrowse -readonly -mountpoint "$work/volume" "$name" >/dev/null
trap 'hdiutil detach -quiet "$work/volume" || true' EXIT
test "$(readlink volume/Applications)" = /Applications
ditto 'volume/RAT NICK 3.app' 'Applications/RAT NICK 3.app'
hdiutil detach -quiet "$work/volume"
trap - EXIT
installed="$work/Applications/RAT NICK 3.app"
codesign --verify --strict --deep --all-architectures "$installed"
cmp "$bundle/Resources/RatRace.html" "$installed/Contents/Resources/RatRace.html"
test "$(plutil -extract CFBundleShortVersionString raw -o - "$installed/Contents/Info.plist")" = 7.1.1
test "$(plutil -extract CFBundleDisplayName raw -o - "$installed/Contents/Info.plist")" = 'RAT NICK 3'
exe="$installed/Contents/MacOS/RatRace"
xcrun lipo "$exe" -verify_arch x86_64 arm64
cmp "$here/Check.js" "$installed/Contents/Resources/Check.js"
"$exe" --self-test
"$exe" --window-test | tee window.log
grep -q 'PASS WebKit RAT NICK 3' window.log
"$exe" --race-test | tee race.log
grep -q 'PASS full race, 24 players' race.log
echo "PASS installed after eject on $(uname -m)"
shasum -a 256 "$name" | tee "$name.sha256"
if [[ "${CHECK_PUBLISHED:-false}" != true ]]; then
  cp "$name" "$name.sha256" "$out/"
fi
