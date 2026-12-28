# llamaopt.cpp

A fork of [llama.cpp](https://github.com/ggml-org/llama.cpp) with tuned build scripts, a one-command launcher, and prebuilt binary releases.

This fork does not change the inference source code. The engine is upstream llama.cpp at commit `fd36a77cf` (plus the fork scripts). All the speed comes from build options, including link-time optimisation (LTO) on by default.

## What this fork adds

- `compileCPU.sh`: Release build with native CPU optimisations, OpenMP, and LTO. Output goes to `build-cpu/bin`.
- `compileCUDA.sh`: the same, plus CUDA, FlashAttention, CUDA graphs, and auto-detected GPU architecture. Output goes to `build-cuda/bin`.
- `compileAARCH64.sh`: CPU only build for 64-bit ARM (aarch64) systems. Output goes to `build-aarch64/bin`.
- `llamaopt`: launcher that maps `llamaopt <cmd>` to `llama-<cmd>` and picks the CUDA build when it exists. Set `LLAMAOPT_BACKEND=cpu` to force the CPU build.
- Prebuilt binaries on the [releases page](https://github.com/stanimir2333/llamaopt.cpp/releases).

## Download prebuilt binaries

Go to the [releases page](https://github.com/stanimir2333/llamaopt.cpp/releases) and download one asset:

- `llamaopt-linux-x86_64-cuda-sm86.tar.gz`: CUDA build for compute capability 8.6 (RTX 30 series). Needs the CUDA 13 runtime libraries (driver, `libcudart`, `libcublas`, `libcublasLt`) on the system.
- `llamaopt-linux-x86_64-cpu.tar.gz`: CPU only build.

Both assets are built on x86_64 Linux with `GGML_NATIVE=ON`. They are tuned for AMD Ryzen 5 5600H (znver3). Other CPUs may work, but an older CPU can crash with an illegal instruction error. For other hardware, build from source.

Extract and run:

```bash
tar xzf llamaopt-linux-x86_64-cuda-sm86.tar.gz
cd llamaopt-linux-x86_64-cuda-sm86
./llamaopt cli -m /path/to/model.gguf -ngl 40 -c 8192 -ctk q8_0 -ctv q8_0 -t 6
```

To use it from any directory, put a symlink on your PATH:

```bash
ln -s "$PWD/llamaopt" ~/.local/bin/llamaopt
```

Make sure `~/.local/bin` is on your PATH. The symlink is resolved by the script, so it still finds the binaries next to the real file.

## Build from source

Prerequisites: CMake, Ninja, a C++ compiler, and CUDA toolkit for the GPU build. The CUDA build also needs `nvml.h` from `cuda-nvml-devel`; the script looks for it in common paths and `~/.local/include`, or you can set `NVML_INCLUDE_DIR`.

```bash
./compileCPU.sh
./compileCUDA.sh
./compileAARCH64.sh
```

Environment variables:

- `BUILD_DIR`: build directory (default `build-cpu`, `build-cuda` or `build-aarch64`)
- `JOBS`: parallel build jobs (default: number of CPUs)
- `LTO=ON`: enable link-time optimisation (default `ON`)
- `CUDA_ARCH`: CUDA architecture, e.g. `86` (default: read from `nvidia-smi`)
- `NVML_INCLUDE_DIR`: directory that holds `nvml.h`
- `CC` and `CXX`: set these to cross compilers, e.g. `aarch64-linux-gnu-gcc` and `aarch64-linux-gnu-g++`, to build `compileAARCH64.sh` on a non-ARM host

Extra arguments go to CMake, for example: `./compileCUDA.sh -DGGML_CUDA_FA_ALL_QUANTS=ON`.

## Usage

```bash
llamaopt cli -m model.gguf
llamaopt server -m model.gguf
llamaopt bench -m model.gguf
llamaopt cli -m model.gguf -ngl 40 -c 8192 -ctk q8_0 -ctv q8_0 -t 6
```

Run `llamaopt` with no arguments to list available commands.

For a GPU with small VRAM:

- Do not use `-ngl 99` unless the whole model fits in VRAM. The default context is loaded from the model and can make the KV cache very large.
- Pick `-ngl` so that all layers fit, or let the model keep 1 or 2 layers on the CPU.
- Use `-c 8192` or `-c 16384` and `-ctk q8_0 -ctv q8_0` to cut KV cache memory.
- On a 6-core CPU, `-t 6` is a good start.
- For MoE models, `--n-cpu-moe` can keep expert layers on the CPU and dense layers on the GPU.

Measured example on the same laptop (RTX 3050 Laptop 4 GB, Ryzen 5 5600H): a 4.8 GB `Q4_K_M` model runs at about 32 tokens/s with `-ngl 40 -c 8192 -ctk q8_0 -ctv q8_0 -t 6`. With `-ngl 26` it runs at about 18 tokens/s. Two layers stay on the CPU.

## Upstream

llama.cpp is developed by ggml-org: https://github.com/ggml-org/llama.cpp

See the upstream repository for full documentation, model support, and build options. This fork is licensed under the same MIT license as llama.cpp.
