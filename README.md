# docker-o3de-sdk

Docker build image for **O3DE (Open 3D Engine)** projects on Linux. It ships a preinstalled O3DE SDK plus the build toolchain, ready for CI (Forgejo Actions / GitHub Actions) or local builds.

## Image contents

- Base: `ubuntu:24.04` (libstdc++ compatible with prebuilt O3DE binaries) + `node:20` (required by `actions/checkout` inside a container job).
- O3DE SDK `26.10.0` installed under `/opt/O3DE/<version>` (downloaded from `o3debinaries.org`, SHA256 checksum verified).
- O3DE Python runtime provisioned (`get_python.sh`) + `o3de` Python package.
- Toolchain: `clang-18` / `clang++-18` / `lld-18` / `clang-tidy-18`, `cmake`/`ctest`/`cpack` (SDK) on `PATH`, `ninja-build`, `ccache`, `g++`.
- O3DE runtime/build dependencies: X11/xcb, Wayland, Vulkan/Mesa, Xvfb, etc.
- `WORKDIR /workspace`.

Environment variables defined in the image:

| Variable | Value |
|---|---|
| `O3DE_SDK_PATH` | `/opt/O3DE/26.10.0` |
| `O3DE_VERSION` | (build ARG, default `26.10.0`) |
| `CC` | `clang-18` |
| `CXX` | `clang++-18` |

## Published tags

The CI workflow pushes the image to Docker Hub **only on a git tag push**:

- `pich02/o3de-sdk:<git-tag>`
- `pich02/o3de-sdk:latest`

> The exact Docker Hub repository name depends on the `DOCKERHUB_USERNAME` secret configured in this repo (e.g. `pich02/o3de-sdk:26.10.0`).

## Usage

### Pull

```sh
docker pull pich02/o3de-sdk:26.10.0
```

### Local build of an O3DE project

From the root of your O3DE project (the one containing `project.json` / `CMakeLists.txt`):

```sh
docker run --rm -it \
  -v "$PWD":/workspace \
  -w /workspace \
  pich02/o3de-sdk:26.10.0 bash
```

Inside the container:

```sh
# 1) Register the engine and the project
"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"

# 2) Configure
cmake -B build/linux -S . -G "Ninja Multi-Config" \
  -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" \
  -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"

# 3) Build (profile)
cmake --build build/linux --target <MyProject>.GameLauncher Editor --config profile -j 6
```

### Usage with an NVIDIA GPU (Vulkan / headless rendering)

Host prerequisites: NVIDIA driver installed + [nvidia-container-toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html) configured for Docker, then verify:

```sh
docker run --rm --gpus all --env NVIDIA_DRIVER_CAPABILITIES=graphics,utility ubuntu:24.04 nvidia-smi
```

Run the container with GPU access:

```sh
docker run --rm -it \
  --gpus all \
  --device=/dev/dri \
  -e NVIDIA_VISIBLE_DEVICES=all \
  -e NVIDIA_DRIVER_CAPABILITIES=graphics,compute,utility \
  -v "$PWD":/workspace \
  -w /workspace \
  pich02/o3de-sdk:26.10.0 bash
```

Verify the GPU inside the container:

```sh
nvidia-smi
vulkaninfo --summary | grep -i nvidia
ls -l /dev/dri
```

Headless smoke test example (Xvfb + GameLauncher), as in CI:

```sh
"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"
cmake -B build/linux -S . -G "Ninja Multi-Config" \
  -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"
cmake --build build/linux --target <MyProject>.GameLauncher --config profile -j 6

Xvfb :99 -screen 0 1920x1080x24 &
export DISPLAY=:99
./build/linux/bin/profile/<MyProject>.GameLauncher --rhi=vulkan --NullRenderer=0
```

> `NVIDIA_DRIVER_CAPABILITIES` must include `graphics` for the NVIDIA Vulkan ICD. Without `nvidia-container-toolkit` / `--gpus all`, the container will not see the GPU (software/llvmpipe rendering or Vulkan failure).

### CI example (Forgejo Actions)

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    container:
      image: pich02/o3de-sdk:26.10.0
    steps:
      - uses: actions/checkout@v4
      - name: Register engine and project
        run: |
          "$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
          "$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"
      - name: Configure
        run: |
          cmake -B build/linux -S . -G "Ninja Multi-Config" \
            -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" \
            -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"
      - name: Build
        run: cmake --build build/linux --target <MyProject>.GameLauncher --config profile -j 6
```

> For headless asset processing, use the SDK-provided `AssetProcessorBatch`:  
> `"$O3DE_SDK_PATH/bin/Linux/profile/Default/AssetProcessorBatch" --project-path "$PWD" --platform linux`

## Building / publishing the image

The `.forgejo/workflows/build-image.yml` workflow:

- builds on `workflow_dispatch` (validation, **no push**) and on a **git tag** push;
- pushes to Docker Hub only on a git tag (requires the `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` secrets).

Publish a new version:

```sh
git tag 26.10.0
git push origin 26.10.0
```

## Files

- `Dockerfile` — image definition.
- `.forgejo/workflows/build-image.yml` — CI build + push on tag.
