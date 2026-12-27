#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Filip Leonarski, Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
# Static libdbus into /opt/dbus, for Qt6::DBus of the viewer. The distro's
# libdbus-1.so.3 would need libsystemd (-> libzstd, liblz4, libcap, libgcrypt, libgpg-error) and libselinux
# (-> libpcre2) at run time. The viewer is a pure session-bus client (its single instance and remote
# control), so these daemon-side features are off, and libdbus-1.a depends on little more than libc.
# expat is only needed to configure the daemon.
#
# --with-pic, so that the archive links into Qt's PIE tools (qdbusxml2cpp). Qt finds it through the CMake
# package config that dbus installs (DBus1_DIR in build-qt.sh).
#
# Run by the Dockerfile, which sets DBUS_VERSION and DBUS_SHA256.

set -eux; \
    cd /tmp; \
    curl -fsSLO https://dbus.freedesktop.org/releases/dbus/dbus-${DBUS_VERSION}.tar.xz; \
    echo "${DBUS_SHA256}  dbus-${DBUS_VERSION}.tar.xz" | sha256sum -c -; \
    tar -xf dbus-${DBUS_VERSION}.tar.xz; \
    cd dbus-${DBUS_VERSION}; \
    ./configure --prefix=/opt/dbus \
      --enable-static --disable-shared --with-pic \
      --disable-systemd --without-systemdsystemunitdir \
      --disable-selinux --disable-apparmor --disable-libaudit \
      --disable-tests --disable-asserts \
      --disable-doxygen-docs --disable-xml-docs --disable-ducktype-docs \
      CFLAGS="-fPIC"; \
    make -j"$(nproc)"; \
    make install; \
    install -D -m 644 COPYING /opt/dbus/share/licenses/COPYING; \
    cd /; rm -rf /tmp/dbus-${DBUS_VERSION} /tmp/dbus-${DBUS_VERSION}.tar.xz
