#!/usr/bin/env bash
# Build llama.cpp for CUDA with tuned Release options.
# Usage: ./compileCUDA.sh [extra cmake args]
# Env: BUILD_DIR (default build-cuda), JOBS (default nproc), LTO=ON|OFF (default OFF)
#      CUDA_ARCH (default auto-detected from nvidia-smi)
#      NVML_INCLUDE_DIR (dir that holds nvml.h; from cuda-nvml-devel)

set -euo pipefail
cd "$(dirname "$0")"

BUILD_DIR="${BUILD_DIR:-build-cuda}"
JOBS="${JOBS:-$(nproc)}"
LTO="${LTO:-OFF}"

CUDA_ARCH="${CUDA_ARCH:-}"
if [ -z "$CUDA_ARCH" ] && command -v nvidia-smi >/dev/null 2>&1; then
    cap="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader 2>/dev/null | head -n1 | tr -d ' .')"
    if [[ "$cap" =~ ^[0-9]+$ ]]; then
        CUDA_ARCH="$cap"
    fi
fi

ARCH_FLAG=()
if [ -n "$CUDA_ARCH" ]; then
    ARCH_FLAG=(-DCMAKE_CUDA_ARCHITECTURES="$CUDA_ARCH")
fi

# ggml-cuda.cu includes <nvml.h>. The CUDA toolkit does not ship it on Linux.
NVML_INCLUDE_DIR="${NVML_INCLUDE_DIR:-}"
if [ -z "$NVML_INCLUDE_DIR" ]; then
    for d in "$HOME/.local/include" /usr/local/cuda/include /usr/local/cuda/targets/x86_64-linux/include /usr/include; do
        if [ -f "$d/nvml.h" ]; then
            NVML_INCLUDE_DIR="$d"
            break
        fi
    done
fi
if [ -z "$NVML_INCLUDE_DIR" ]; then
    echo "error: nvml.h not found. Install cuda-nvml-devel, or set NVML_INCLUDE_DIR to the dir that holds nvml.h." >&2
    exit 1
fi

NVML_FLAG=(-DCMAKE_CUDA_FLAGS="-I$NVML_INCLUDE_DIR")

cmake -S . -B "$BUILD_DIR" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    "${ARCH_FLAG[@]}" \
    "${NVML_FLAG[@]}" \
    -DGGML_CUDA=ON \
    -DGGML_CUDA_FA=ON \
    -DGGML_CUDA_GRAPHS=ON \
    -DGGML_NATIVE=ON \
    -DGGML_OPENMP=ON \
    -DGGML_LTO="$LTO" \
    -DLLAMA_CURL=OFF \
    -DLLAMA_BUILD_TESTS=OFF \
    -DLLAMA_BUILD_EXAMPLES=OFF \
    "$@"

cmake --build "$BUILD_DIR" -j "$JOBS"

echo "Build done: $BUILD_DIR/bin"
