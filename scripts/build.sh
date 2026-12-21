#!/bin/bash
# Set ARCHS="arm64 x86_64" for a universal build. The default is this Mac's architecture.
set -eu
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=14.0
native=$(uname -m)
export ARCHS="${ARCHS:-$native}"
scripts/deps.sh
app=.build/LeafQL.app
ext="$app/Contents/PlugIns/LeafQLPreview.appex"
obj=.build/obj
rm -rf "$app" "$obj"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$ext/Contents/MacOS" "$obj"
cp Resources/LeafQL.plist "$app/Contents/Info.plist"
cp Resources/LeafQLPreview.plist "$ext/Contents/Info.plist"
cp Fixtures/Reading.md .build/cmark/COPYING LICENSE Resources/LeafQL.icns "$app/Contents/Resources/"

arch_flags=()
for arch in $ARCHS; do arch_flags+=(-arch "$arch"); done
clang -O2 "${arch_flags[@]}" -I.build/cmark/src -I.build/cmark/extensions -I.build/native/src -I.build/native/extensions -c Sources/PreviewCore/Bridge.c -o .build/Bridge.o
clang "${arch_flags[@]}" -c Sources/LeafQLPreview/Entry.c -o .build/Entry.o
core=(-parse-as-library -import-objc-header Sources/PreviewCore/Bridge.h Sources/PreviewCore/Render.swift Sources/PreviewCore/Reading.swift .build/Bridge.o .build/native/extensions/libcmark-gfm-extensions.a .build/native/src/libcmark-gfm.a)

# Compile the independent products at the same time, then stop if any failed.
pids=()
for arch in $ARCHS; do
  target=(-target "$arch-apple-macosx$MACOSX_DEPLOYMENT_TARGET")
  swiftc "${target[@]}" "${core[@]}" Tests/PreviewCoreTests/RenderTests.swift -o "$obj/tests-$arch" & pids+=($!)
  swiftc -O "${target[@]}" "${core[@]}" Sources/Export/main.swift -o "$obj/export-$arch" & pids+=($!)
  swiftc -O "${target[@]}" -application-extension "${core[@]}" Sources/LeafQLPreview/Provider.swift .build/Entry.o -o "$obj/preview-$arch" & pids+=($!)
  swiftc -O "${target[@]}" Sources/LeafQL/main.swift -o "$obj/host-$arch" & pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done

lipo -create "$obj"/tests-* -output .build/tests
lipo -create "$obj"/export-* -output .build/leafql-html
lipo -create "$obj"/preview-* -output "$ext/Contents/MacOS/LeafQLPreview"
lipo -create "$obj"/host-* -output "$app/Contents/MacOS/LeafQL"
for arch in $ARCHS; do
  if arch "-$arch" /usr/bin/true 2>/dev/null; then
    arch "-$arch" .build/tests
    echo "Renderer tests passed on $arch"
  else
    echo "Renderer tests skipped on $arch: this Mac cannot run it" >&2
  fi
done
for bundle in "$ext" "$app"; do
  codesign --force --sign "${SIGN_IDENTITY:--}" --entitlements Resources/Sandbox.entitlements "$bundle"
done
codesign --verify --deep --strict --verbose "$app"
