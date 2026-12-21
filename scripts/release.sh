#!/bin/bash
# Builds a universal app and packages it as .build/LeafQL-<version>.dmg.
set -eu
cd "$(dirname "$0")/.."
ARCHS="arm64 x86_64" scripts/build.sh
[[ -x .build/tools/bin/dmgbuild ]] || .build/tools/bin/pip install dmgbuild==1.6.5
version=$(plutil -extract CFBundleShortVersionString raw Resources/LeafQL.plist)
dmg="LeafQL-$version.dmg"
rm -f ".build/$dmg"
.build/tools/bin/dmgbuild -s scripts/dmg-settings.py "LeafQL $version" ".build/$dmg"
hdiutil verify -quiet ".build/$dmg"
(cd .build && shasum -a 256 "$dmg" | tee "$dmg.sha256")
