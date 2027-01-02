# SPDX-FileCopyrightText: 2026 Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
#
# The build environment of the Linux programs of Rugnux and Jungfraujoch: see README.md.
FROM rockylinux/rockylinux:8 AS base
# The documentation of the packages stays: some have their licence text there.
RUN dnf -y install epel-release && \
    dnf -y install --enablerepo=devel --setopt=install_weak_deps=False \
      git-core which ca-certificates tar gzip xz bzip2 make patch file findutils rpm-build python3 \
      gcc-toolset-13-gcc-c++ gcc-toolset-13-libasan-devel gcc-toolset-13-libubsan-devel \
      fontconfig-devel freetype-devel && \
    dnf clean all && rm -rf /var/cache/dnf

# CMake and Ninja are pinned and not the distro's, which move under us at every base-image refresh:
# policy defaults and FetchContent behaviour depend on the CMake version, and the distro's Ninja 1.8.2 is
# too old for what Qt generates ("multiple outputs aren't supported by depslog", lifted in 1.10).
ARG CMAKE_VERSION=3.31.8
ARG CMAKE_SHA256=630615d8e98ac33eba7fbe472626dff5c899c85af3c024585ae109166a6909d0
RUN cd /tmp && \
    curl -fsSL -o cmake.tar.gz https://github.com/Kitware/CMake/releases/download/v${CMAKE_VERSION}/cmake-${CMAKE_VERSION}-linux-x86_64.tar.gz && \
    echo "${CMAKE_SHA256}  cmake.tar.gz" | sha256sum -c - && \
    mkdir /opt/cmake && \
    tar -xzf cmake.tar.gz -C /opt/cmake --strip-components=1 --no-same-owner \
      --exclude='*/doc/cmake/html' --exclude='*.qch' --exclude='*/man' --exclude='*/bin/cmake-gui' --exclude='*/bin/ccmake' && \
    rm cmake.tar.gz

# Unpacked with python3, as unzip is not in the image
ARG NINJA_VERSION=1.13.2
ARG NINJA_SHA256=5749cbc4e668273514150a80e387a957f933c6ed3f5f11e03fb30955e2bbead6
RUN cd /tmp && \
    curl -fsSLO https://github.com/ninja-build/ninja/releases/download/v${NINJA_VERSION}/ninja-linux.zip && \
    echo "${NINJA_SHA256}  ninja-linux.zip" | sha256sum -c - && \
    python3 -m zipfile -e ninja-linux.zip /usr/local/bin && \
    chmod +x /usr/local/bin/ninja && \
    rm ninja-linux.zip

# GCC 13, and /usr/local/cuda, where install-cuda.sh of Jungfraujoch installs CUDA at build time
ENV PATH=/opt/rh/gcc-toolset-13/root/usr/bin:/opt/cmake/bin:/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENV CC=/opt/rh/gcc-toolset-13/root/usr/bin/gcc CXX=/opt/rh/gcc-toolset-13/root/usr/bin/g++

# Static D-Bus, X11 client libraries and Qt, built in a stage of their own: only what they install gets into the image
FROM base AS qt
RUN dnf -y install --enablerepo=devel expat-devel perl meson bison
ENV DBUS_VERSION=1.14.10 DBUS_SHA256=ba1f21d2bd9d339da2d4aa8780c09df32fea87998b73da24f49ab9df1e36a50f
COPY build-dbus.sh /tmp/
RUN /tmp/build-dbus.sh
COPY build-xcb.sh /tmp/
RUN /tmp/build-xcb.sh
ENV QT_VERSION=6.11.1 \
    QTBASE_SHA256=d9594a31228aa23ad6b531719a29b45f0f3989fe6c136d45767ea179f233c1ac \
    QTCHARTS_SHA256=3fe3ed318c2a86d1417c5c29cf7494275e8fd4b537cd37453f5599c57365515c
COPY build-qt.sh /tmp/
RUN /tmp/build-qt.sh

# QEMU runs the aarch64 programs. RHEL 8 has no package of it; Debian's is one static program per processor
FROM debian:trixie-slim AS qemu
RUN apt-get update && apt-get -y install --no-install-recommends qemu-user && \
    mkdir /licenses && \
    cp /usr/share/doc/qemu-user/copyright /usr/share/common-licenses/GPL-* /usr/share/common-licenses/LGPL-* /licenses/ && \
    dpkg-query -W -f '${Package} ${Version}\nBuilt-Using: ${Built-Using}\nStatic-Built-Using: ${Static-Built-Using}\n' qemu-user > /licenses/packages.txt

FROM base
# Node.js: the actions of a CI workflow run on it. Gitea's runner takes it from the image, GitHub's brings its own
RUN dnf -y module enable nodejs:22 && \
    dnf -y install --setopt=install_weak_deps=False nodejs && \
    dnf clean all && rm -rf /var/cache/dnf
# For tools/ci/lossless_preview.sh of Jungfraujoch, which holds the WebAssembly reader of the web frontend against the
# native code: npm, Python 3.12 (Emscripten and Playwright need more than the 3.6 of RHEL 8), the libraries of
# Playwright's Chromium, and Emscripten at the version that frontend/wasm/build.sh of Jungfraujoch names
# (tools/ci/install-emscripten.sh there installs the same, and does nothing when it finds this one)
RUN dnf -y install --setopt=install_weak_deps=False python3.12 npm libatomic alsa-lib atk at-spi2-atk at-spi2-core cairo \
      cups-libs dbus-libs libdrm libX11 libxcb libXcomposite libXdamage libXext libXfixes libxkbcommon libXrandr \
      mesa-libgbm nspr nss pango && \
    dnf clean all && rm -rf /var/cache/dnf
RUN git init -q /opt/emsdk && cd /opt/emsdk && \
    git fetch -q --depth 1 https://github.com/emscripten-core/emsdk.git edd18ad591c79d6dd4ab74a718caca49d21d8fa2 && \
    git checkout -q FETCH_HEAD && \
    EMSDK_PYTHON=/usr/bin/python3.12 ./emsdk install 7.0.5 && EMSDK_PYTHON=/usr/bin/python3.12 ./emsdk activate 7.0.5 && \
    rm -rf downloads .git
# emcc is a Python program, and the python3 of RHEL 8 is too old for it
ENV EMSDK_PYTHON=/usr/bin/python3.12
# For the aarch64 rugnux: the cross compiler, the aarch64 libraries of RHEL 8 and the CMake toolchain file
COPY install-aarch64-cross.sh /tmp/
RUN /tmp/install-aarch64-cross.sh && rm /tmp/install-aarch64-cross.sh && \
    dnf clean all && rm -rf /var/cache/dnf
COPY aarch64-toolchain.cmake /opt/aarch64/toolchain.cmake
COPY --from=qemu /usr/bin/qemu-aarch64 /usr/local/bin/qemu-aarch64
COPY --from=qemu /licenses /usr/share/licenses/qemu
# Where QEMU finds the aarch64 libraries
ENV QEMU_LD_PREFIX=/opt/aarch64/sysroot
COPY --from=qt /opt/dbus /opt/dbus
COPY --from=qt /opt/xcb /opt/xcb
COPY --from=qt /opt/qt /opt/qt
# libdbus and libxcb are needed here too, and not only when Qt is built: every user of Qt looks for them
# again through Qt's exported config.
ENV CMAKE_PREFIX_PATH=/opt/qt:/opt/dbus:/opt/xcb
COPY licenses/ninja.txt /usr/share/licenses/ninja/COPYING
COPY LICENSE THIRD_PARTY_NOTICES.md /usr/share/licenses/rugnux-build-image/

# The licences are those of the main parts: THIRD_PARTY_NOTICES.md has the rest
ARG VERSION=unreleased
ARG REVISION=unknown
LABEL org.opencontainers.image.title="Rugnux build image" \
      org.opencontainers.image.description="Build environment of the Linux programs of Rugnux and Jungfraujoch" \
      org.opencontainers.image.source="https://github.com/Rugnux/build-image" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${REVISION}" \
      org.opencontainers.image.licenses="GPL-3.0-only AND LGPL-3.0-only AND GPL-3.0-or-later WITH GCC-exception-3.1 AND (AFL-2.1 OR GPL-2.0-or-later) AND GPL-2.0-only AND BSD-3-Clause AND Apache-2.0 AND MIT"

WORKDIR /workspace
CMD ["/bin/bash", "-l"]
