#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
# The X11 client libraries of Qt's xcb plugin into /opt/xcb, static: the viewer then needs none of the many
# libxcb* and libxkbcommon* at run time. They talk to the X server through a socket only, so any version works
# with any server.
#
# Run by the Dockerfile, which sets the compiler.
set -euxo pipefail

prefix=/opt/xcb
export PKG_CONFIG_PATH=$prefix/lib/pkgconfig:$prefix/share/pkgconfig
cd /tmp

fetch() {   # fetch <sha256> <url>, unpacked into src/
    curl -fsSL --retry 3 -o archive "$2"
    echo "$1  archive" | sha256sum -c -
    rm -rf src && mkdir src && tar xf archive -C src --strip-components=1
}

while read -r sha256 file; do
    fetch $sha256 https://xorg.freedesktop.org/archive/individual/$file.tar.xz
    # With position-independent code, as Qt's static libraries have. The cursor themes are those of the machine
    # the program runs on; only xcb-util-cursor knows that option, and the others ignore it.
    (cd src && ./configure --prefix=$prefix --libdir=$prefix/lib --enable-static --disable-shared --with-pic \
        --disable-devel-docs --without-doxygen CFLAGS=-O2 \
        --with-cursorpath='~/.local/share/icons:~/.icons:/usr/share/icons:/usr/share/pixmaps' && make -j"$(nproc)" && make install)
    mkdir -p $prefix/share/licenses/$(basename $file)
    cp src/COPYING* $prefix/share/licenses/$(basename $file)/
done <<'EOF'
f9bfe4a9ed8c8ab9d2a3b0d49797f046052dadd06b7a8b45dbffaffb137e8290 proto/xorgproto-2026.1
74d0e4dfa3d39ad8939e99bda37f5967aba528211076828464d2777d477fc0fb lib/libXau-1.0.12
2c1bacd2110f4799f74de6ebb714b94cf6f80fb112316b1219480fd22562148c xcb/xcb-proto-1.17.0
599ebf9996710fea71622e6e184f3a8ad5b43d0e5fa8c4e407123c88a59a6d55 xcb/libxcb-1.17.0
5abe3bbbd8e54f0fa3ec945291b7e8fa8cfd3cccc43718f8758430f94126e512 xcb/xcb-util-0.4.1
ccad8ee5dadb1271fd4727ad14d9bd77a64e505608766c4e98267d9aede40d3d xcb/xcb-util-image-0.4.1
7c260a5294412aed429df1da2f8afd3bd07b7cba3fec772fba15a613a6d5c638 xcb/xcb-util-keysyms-0.4.1
3e15d4f0e22d8ddbfbb9f5d77db43eacd7a304029bf25a6166cc63caa96d04ba xcb/xcb-util-renderutil-0.3.10
62c34e21d06264687faea7edbf63632c9f04d55e72114aa4a57bb95e4f888a0b xcb/xcb-util-wm-0.4.2
fdeb8bd127873519be5cc70dcd0d3b5d33b667877200f9925a59fdcad8f7a933 xcb/xcb-util-cursor-0.1.6
EOF

# CMake finds libxcb by its name alone and would leave out the library it needs, so it carries it
ar -M <<EOF
open $prefix/lib/libxcb.a
addlib $prefix/lib/libXau.a
save
end
EOF

# The keyboard layouts and locales too are those of the machine the program runs on.
# 1.7 is the last that the meson of RHEL 8 can build.
fetch 20d5e40dabd927f7a7f4342bebb1e8c7a59241283c978b800ae3bf60394eabc4 https://github.com/xkbcommon/libxkbcommon/archive/refs/tags/xkbcommon-1.7.0.tar.gz
meson setup xkb src --prefix=$prefix --libdir=lib --buildtype=release -Ddefault_library=static -Db_staticpic=true \
    -Denable-wayland=false -Denable-xkbregistry=false -Denable-docs=false -Denable-tools=false \
    -Dxkb-config-root=/usr/share/X11/xkb -Dxkb-config-extra-path=/etc/xkb -Dx-locale-root=/usr/share/X11/locale
ninja -C xkb install
install -D -m 644 src/LICENSE $prefix/share/licenses/libxkbcommon/LICENSE
