#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build
if [[ ! -d .build/cmark ]]; then
  git clone --depth 1 --branch 0.29.0.gfm.13 https://github.com/github/cmark-gfm.git .build/cmark
fi
[[ $(git -C .build/cmark rev-parse HEAD) == 587a12bb54d95ac37241377e6ddc93ea0e45439b ]] || exit 1
if [[ ! -x .build/tools/bin/cmake ]]; then
  python3 -m venv .build/tools
  .build/tools/bin/pip install cmake==3.31.6
fi
.build/tools/bin/cmake -S .build/cmark -B .build/native -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 -DCMAKE_OSX_ARCHITECTURES="$(echo "${ARCHS:-$(uname -m)}" | tr ' ' ';')" -DCMAKE_BUILD_TYPE=Release -DCMARK_TESTS=OFF -DCMARK_SHARED=OFF
.build/tools/bin/cmake --build .build/native -j 4 --target libcmark-gfm_static libcmark-gfm-extensions_static
