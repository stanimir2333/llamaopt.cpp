#!/usr/bin/env bash
# Build llama.cpp for 64-bit ARM (aarch64) with CPU only.
# Usage: ./compileAARCH64.sh [extra cmake args]
# Env: BUILD_DIR (default build-aarch64), JOBS (default nproc), LTO=ON|OFF (default ON)
#      CC, CXX (optional cross compilers, e.g. aarch64-linux-gnu-gcc)

set -euo pipefail
cd "$(dirname "$0")"

BUILD_DIR="${BUILD_DIR:-build-aarch64}"
JOBS="${JOBS:-$(nproc)}"
LTO="${LTO:-ON}"

# Cross compile when CC or CXX is set, unless NATIVE is given explicitly.
if [ -z "${NATIVE:-}" ]; then
    if [ -n "${CC:-}${CXX:-}" ]; then
        NATIVE=OFF
    else
        NATIVE=ON
    fi
fi

COMPILER_FLAGS=()
if [ -n "${CC:-}" ]; then
    COMPILER_FLAGS+=(-DCMAKE_C_COMPILER="$CC")
fi
if [ -n "${CXX:-}" ]; then
    COMPILER_FLAGS+=(-DCMAKE_CXX_COMPILER="$CXX")
fi
if [ "$NATIVE" = "OFF" ]; then
    COMPILER_FLAGS+=(-DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64)
fi

cmake -S . -B "$BUILD_DIR" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    "${COMPILER_FLAGS[@]}" \
    -DGGML_NATIVE="$NATIVE" \
    -DGGML_OPENMP=ON \
    -DGGML_LTO="$LTO" \
    -DGGML_CUDA=OFF \
    -DGGML_VULKAN=OFF \
    -DLLAMA_CURL=OFF \
    -DLLAMA_BUILD_TESTS=OFF \
    -DLLAMA_BUILD_EXAMPLES=OFF \
    "$@"

cmake --build "$BUILD_DIR" -j "$JOBS"

echo "Build done: $BUILD_DIR/bin"
