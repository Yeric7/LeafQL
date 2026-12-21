#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=14.0
scripts/deps.sh
app=.build/LeafQL.app
ext="$app/Contents/PlugIns/LeafQLPreview.appex"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$ext/Contents/MacOS"
cp Resources/LeafQL.plist "$app/Contents/Info.plist"
cp Resources/LeafQLPreview.plist "$ext/Contents/Info.plist"
cp Fixtures/Reading.md .build/cmark/COPYING "$app/Contents/Resources/"
clang -O2 -I.build/cmark/src -I.build/cmark/extensions -I.build/native/src -I.build/native/extensions -c Sources/PreviewCore/Bridge.c -o .build/Bridge.o
clang -c Sources/LeafQLPreview/Entry.c -o .build/Entry.o
core=(-parse-as-library -import-objc-header Sources/PreviewCore/Bridge.h Sources/PreviewCore/Render.swift Sources/PreviewCore/Reading.swift .build/Bridge.o .build/native/extensions/libcmark-gfm-extensions.a .build/native/src/libcmark-gfm.a)
swiftc "${core[@]}" Tests/PreviewCoreTests/RenderTests.swift -o .build/tests
.build/tests
swiftc -O "${core[@]}" Sources/Export/main.swift -o .build/leafql-html
swiftc -O -application-extension "${core[@]}" Sources/LeafQLPreview/Provider.swift .build/Entry.o -o "$ext/Contents/MacOS/LeafQLPreview"
swiftc -O Sources/LeafQL/main.swift -o "$app/Contents/MacOS/LeafQL"
for bundle in "$ext" "$app"; do
  codesign --force --sign "${SIGN_IDENTITY:--}" --entitlements Resources/Sandbox.entitlements "$bundle"
done
codesign --verify --deep --strict --verbose "$app"
