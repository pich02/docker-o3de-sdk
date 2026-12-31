# AGENTS.md — docker-o3de-sdk

## Repo purpose
Dedicated repository for building/publishing the **O3DE SDK** Docker image used by O3DE projects (e.g. `spacegame-o3de`) to build in CI.

## Key files
- `Dockerfile` — O3DE SDK image (Ubuntu 24.04, SDK at `/opt/O3DE/<version>`, clang-18/clang-tidy-18, cmake/ninja, Vulkan/X11/Wayland/Xvfb deps). Copies nothing from the build context: the SDK is downloaded from `o3debinaries.org` (SHA256 verified).
- `.forgejo/workflows/build-image.yml` — image build; **pushes to Docker Hub only on a git tag**. `workflow_dispatch` = validation build with no push.

## Image usage (reference)
- Image: `pich02/o3de-sdk:<tag>` (e.g. `pich02/o3de-sdk:26.10.0`), `WORKDIR /workspace`.
- Env: `O3DE_SDK_PATH=/opt/O3DE/26.10.0`, `CC=clang-18`, `CXX=clang++-18`.
- Typical sequence inside an O3DE project job/container:
  1. `"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine`
  2. `"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"`
  3. `cmake -B build/linux -S . -G "Ninja Multi-Config" -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"`
  4. `cmake --build build/linux --target <Target> --config profile -j 6`

## Rules / gotchas
- **Push = git tag only.** Do not reintroduce push on branch pushes. To publish: `git tag <version> && git push origin <version>`.
- **Every tag creation must be accompanied by a release/publication and a CHANGELOG update.** When creating a new tag, also publish the corresponding Forgejo release (notes) and update `CHANGELOG.md` in the same change set. `CHANGELOG.md` must follow the [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) format.
- Pushing requires repo Action secrets: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`. Without them, a manual build works (fallback image name `local/o3de-sdk`) but a tag push will fail at login.
- The Forgejo runner already mounts `/var/run/docker.sock` into the job container: **do not** add `volumes: - /var/run/docker.sock:/var/run/docker.sock` (`Duplicate mount point` error).
- The job runs in `node:20-bookworm` and installs a **static Docker CLI 27.5.1** (bookworm's `docker.io` client, API 1.41, is too old for the runner daemon API >= 1.44).
- Do not bump the SDK version/URL/SHA256 without a consistent update to the published image tag.
- The Dockerfile `COPY`s nothing from the context: the build context (`.`) does not affect image contents.
