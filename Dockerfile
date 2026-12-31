# O3DE SDK image for CI: engine, build dependencies and clang-18 preinstalled.
# Built and pushed by .forgejo/workflows/build-image.yml (push only on git tag).
# Ubuntu 24.04 is O3DE's primary Linux platform; its libstdc++ provides the
# GLIBCXX symbols the prebuilt engine libraries require. Node is copied from
# the official image because actions/checkout needs it inside the job.
FROM node:20-bookworm AS node

FROM ubuntu:24.04
COPY --from=node /usr/local/bin/node /usr/local/bin/node

ARG O3DE_VERSION=26.10.0
ARG O3DE_TAR_URL=https://o3debinaries.org/main/Latest/Linux/o3de_linux_2610_0_x86_64.tar.gz
ARG O3DE_TAR_SHA256=948b63a2199cf5f832970c2217dc90af2cd5b29f6299cb62b565bdde2632d72e

ENV DEBIAN_FRONTEND=noninteractive \
    O3DE_SDK_PATH=/opt/O3DE/${O3DE_VERSION} \
    CC=clang-18 \
    CXX=clang++-18

RUN apt-get update && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
      ca-certificates curl git ninja-build pkg-config wget lsb-release gnupg \
      python3 \
      libglu1-mesa-dev libxcb-randr0-dev libxcb-xinerama0 libxcb-xinput0 \
      libxcb-xinput-dev libxcb-xfixes0-dev libxcb-xkb-dev libxcb-keysyms1-dev \
      libxkbcommon-dev libxkbcommon-x11-dev libfontconfig1-dev libpcre2-16-0 \
      libevdev-dev \
      libwayland-dev libwayland-cursor0 libwayland-egl1 wayland-protocols libegl1-mesa-dev \
      libglib2.0-0t64 libharfbuzz0b libdbus-1-3 \
      xvfb x11-apps x11-utils imagemagick mesa-vulkan-drivers mesa-utils vulkan-tools libvulkan1 \
      zlib1g-dev mesa-common-dev libunwind-dev libzstd-dev g++ \
      ccache \
    && rm -rf /var/lib/apt/lists/*

RUN . /etc/os-release \
    && curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key \
      | gpg --dearmor -o /etc/apt/trusted.gpg.d/apt.llvm.org.gpg \
    && echo "deb http://apt.llvm.org/${VERSION_CODENAME}/ llvm-toolchain-${VERSION_CODENAME}-18 main" \
      > /etc/apt/sources.list.d/llvm-18.list \
    && apt-get update \
    && apt-get -o Acquire::Retries=3 install -y --no-install-recommends clang-18 lld-18 clang-tidy-18 \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fL --retry 3 --retry-delay 5 -o /tmp/o3de-sdk.tar.gz "$O3DE_TAR_URL" \
    && echo "$O3DE_TAR_SHA256  /tmp/o3de-sdk.tar.gz" | sha256sum -c - \
    && mkdir -p /tmp/o3de-extract /opt/O3DE \
    && tar -xzf /tmp/o3de-sdk.tar.gz -C /tmp/o3de-extract \
    && extracted=$(dirname "$(dirname "$(find /tmp/o3de-extract -path '*/scripts/o3de.sh' | head -n 1)")") \
    && test -x "$extracted/scripts/o3de.sh" \
    && mv "$extracted" "$O3DE_SDK_PATH" \
    && rm -rf /tmp/o3de-extract /tmp/o3de-sdk.tar.gz

# Provision the bundled Python runtime and the o3de Python package.
RUN "$O3DE_SDK_PATH/python/get_python.sh"

# The SDK ships its own CMake; expose it on PATH for configure/build steps.
RUN cmake_dir=$(dirname "$(find "$O3DE_SDK_PATH" -maxdepth 5 -type f -name cmake -perm -u+x | head -n 1)") \
    && for tool in cmake ctest cpack; do \
         if [ -x "$cmake_dir/$tool" ]; then ln -sf "$cmake_dir/$tool" "/usr/local/bin/$tool"; fi; \
       done \
    && cmake --version

WORKDIR /workspace
