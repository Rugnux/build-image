#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Filip Leonarski, Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
# Static Qt 6 for the viewer into /opt/qt: qtbase (Core, Gui, Widgets, DBus, Concurrent) and
# qtcharts, each from its own source archive, as the single archive of all Qt also builds everything that
# qtcharts could use (qtdeclarative, qt3d, ...).
#
# No JPEG or TIFF in Qt: the viewer has its own JPEG encoder and libtiff (preview/), and nothing
# goes through QImage for these formats (see viewer/CMakeLists.txt).
#
# No Qt Network, and so no OpenSSL: the viewer's HTTP client is cpp-httplib with Mbed TLS.
#
# No OpenGL: the viewer paints everything with Qt's raster engine, and with OpenGL it would not start on a
# machine without libEGL, libGLX and libOpenGL.
#
# PNG and PCRE2 are Qt's own copies, linked statically: the viewer must not need libpng16.so or
# libpcre2-16.so at run time. PNG itself has to stay, as the icons of Qt's widgets are PNG files.
#
# No precompiled headers: they take 8 GB, and the hosted runners of GitHub have only 14 GB of disk.
#
# Run by the Dockerfile, which sets QT_VERSION, the checksums and the compiler.
set -euxo pipefail

cd /tmp
# The path has the series (6.11), the file name the full version (6.11.1)
# and archive/ keeps every version, where official_releases/ drops the older ones
url=https://download.qt.io/archive/qt/${QT_VERSION%.*}/${QT_VERSION}/submodules
while read -r sha256 module; do
    curl -fsSLO $url/$module-everywhere-src-${QT_VERSION}.tar.xz
    echo "$sha256  $module-everywhere-src-${QT_VERSION}.tar.xz" | sha256sum -c -
    tar xJf $module-everywhere-src-${QT_VERSION}.tar.xz
done <<< "$QTBASE_SHA256 qtbase
$QTCHARTS_SHA256 qtcharts"

cmake -G Ninja -S qtbase-everywhere-src-${QT_VERSION} -B qtbase \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/qt -DCMAKE_PREFIX_PATH=/opt/xcb -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_WITH_PCH=OFF -DQT_BUILD_TESTS=OFF -DQT_BUILD_EXAMPLES=OFF \
    -DQT_FEATURE_dbus=ON -DQT_FEATURE_dbus_linked=ON -DDBus1_DIR=/opt/dbus/lib/cmake/DBus1 \
    -DQT_FEATURE_xcb=ON -DQT_FEATURE_xcb_xlib=OFF -DQT_FEATURE_xkbcommon_x11=ON \
    -DINPUT_opengl=no -DQT_FEATURE_vulkan=OFF -DQT_FEATURE_glib=OFF \
    -DQT_FEATURE_jpeg=OFF -DQT_FEATURE_system_png=OFF -DQT_FEATURE_system_pcre2=OFF \
    -DQT_FEATURE_network=OFF -DQT_FEATURE_openssl=OFF -DQT_FEATURE_sql=OFF -DQT_FEATURE_testlib=OFF
cmake --build qtbase
cmake --install qtbase

cmake -G Ninja -S qtcharts-everywhere-src-${QT_VERSION} -B qtcharts \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/qt -DCMAKE_PREFIX_PATH="/opt/qt;/opt/dbus;/opt/xcb" \
    -DBUILD_WITH_PCH=OFF -DQT_BUILD_TESTS=OFF -DQT_BUILD_EXAMPLES=OFF
cmake --build qtcharts
cmake --install qtcharts

# The licence texts; which part has which, with its copyright, is in /opt/qt/sbom
for module in qtbase qtcharts; do
    mkdir -p /opt/qt/share/licenses/$module
    cp $module-everywhere-src-${QT_VERSION}/LICENSES/* /opt/qt/share/licenses/$module/
done
test -f /opt/qt/lib/libQt6Charts.a   # without what it needs, the configure skips the module and succeeds
