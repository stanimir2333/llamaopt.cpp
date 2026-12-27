#!/usr/bin/env bash
# Build llama.cpp for CPU with tuned Release options.
# Usage: ./compileCPU.sh [extra cmake args]
# Env: BUILD_DIR (default build-cpu), JOBS (default nproc), LTO=ON|OFF (default OFF)

set -euo pipefail
cd "$(dirname "$0")"

BUILD_DIR="${BUILD_DIR:-build-cpu}"
JOBS="${JOBS:-$(nproc)}"
LTO="${LTO:-OFF}"

cmake -S . -B "$BUILD_DIR" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DGGML_NATIVE=ON \
    -DGGML_OPENMP=ON \
    -DGGML_LTO="$LTO" \
    -DLLAMA_CURL=OFF \
    -DLLAMA_BUILD_TESTS=OFF \
    -DLLAMA_BUILD_EXAMPLES=OFF \
    "$@"

cmake --build "$BUILD_DIR" -j "$JOBS"

echo "Build done: $BUILD_DIR/bin"
