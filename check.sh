#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
#
# Proves that the image works. Run in it:
#   docker run --rm -v "$PWD/check.sh:/check.sh:ro" <image> /check.sh
set -euo pipefail
export LC_ALL=C.UTF-8   # Qt asks for UTF-8

fail() { echo "FAILED: $1"; exit 1; }
tmp=$(mktemp -d)
cd "$tmp"

echo "== Versions"
cat /etc/rocky-release
gcc --version | sed -n 1p
aarch64-linux-gnu-g++ --version | sed -n 1p
cmake --version | sed -n 1p
echo "ninja $(ninja --version)"
echo "node $(node --version)"
python3.12 --version
/opt/emsdk/upstream/emscripten/emcc --version | sed -n 1p
qemu-aarch64 --version | sed -n 1p
echo "Qt $(/opt/qt/bin/qtpaths --qt-version)"
/opt/dbus/bin/dbus-daemon --version | sed -n 1p
git --version
rpmbuild --version
python3 --version

echo "== C++ program"
mkdir cxx
cat > cxx/CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.25)
project(check C CXX)
set(CMAKE_CXX_STANDARD 20)
add_executable(check main.cpp)
EOF
# The exception needs the unwinder, which the aarch64 compiler does not link by itself
cat > cxx/main.cpp <<'EOF'
#include <iostream>
#include <span>
#include <stdexcept>
#include <vector>
int main() {
    std::vector<int> v{1, 2, 3};
    try {
        if (std::span(v).size() == 3) throw std::runtime_error("C++20 works");
    } catch (const std::exception &e) {
        std::cout << e.what() << std::endl;
        return 0;
    }
    return 1;
}
EOF
cmake -G Ninja -S cxx -B cxx-build
cmake --build cxx-build
cxx-build/check

echo "== With the sanitizers: a read past the end of an array is reported"
cat > asan.cpp <<'EOF'
int main(int argc, char **) {
    int v[3] = {1, 2, 3};
    return v[argc + 2];
}
EOF
g++ -fsanitize=address,undefined -o asan asan.cpp
{ ./asan 2>&1 || true; } | grep -q "stack-buffer-overflow" || fail "the address sanitizer did not report"

echo "== The same for aarch64"
cmake -G Ninja -S cxx -B arm-build -DCMAKE_TOOLCHAIN_FILE=/opt/aarch64/toolchain.cmake
cmake --build arm-build
file arm-build/check | tee arm.txt
grep -q "ELF 64-bit LSB.*ARM aarch64" arm.txt || fail "not an aarch64 program"
qemu-aarch64 arm-build/check

echo "== Static Qt program"
mkdir qt
cat > qt/CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.25)
project(check CXX)
find_package(Qt6 REQUIRED COMPONENTS Widgets Charts Concurrent DBus)
qt_add_executable(check main.cpp)
target_link_libraries(check PRIVATE Qt6::Widgets Qt6::Charts Qt6::Concurrent Qt6::DBus)
# To run without a display; xcb is there by default
qt_import_plugins(check INCLUDE Qt6::QOffscreenIntegrationPlugin)
EOF
cat > qt/main.cpp <<'EOF'
#include <QtCharts/QChartView>
#include <QtCore/QJsonObject>
#include <QtCore/QPluginLoader>
#include <QtDBus/QDBusConnection>
#include <QtWidgets/QApplication>
#include <cstdio>
int main(int argc, char **argv) {
    QApplication app(argc, argv);
    QChartView view(new QChart);
    view.show();
    app.processEvents();
    std::printf("Qt %s runs, D-Bus %s\n", qVersion(),
                QDBusConnection::sessionBus().isConnected() ? "connected" : "not connected");
    for (const QStaticPlugin &plugin : QPluginLoader::staticPlugins())
        if (plugin.metaData()["className"].toString() == "QXcbIntegrationPlugin") {
            std::printf("xcb plugin present\n");
            return 0;
        }
    return 1;
}
EOF
cmake -G Ninja -S qt -B qt-build -DCMAKE_BUILD_TYPE=Release
cmake --build qt-build
QT_QPA_PLATFORM=offscreen qt-build/check || fail "the Qt program does not run or has no xcb plugin"
readelf -d qt-build/check | grep NEEDED | tee needed.txt
if grep -iE 'qt|dbus|pcre|png16|GL|drm|xcb|xkb|X11' needed.txt; then fail "needs a library that it should not"; fi
# What the X11 libraries read at run time must come from the system
strings -a qt-build/check > strings.txt
if grep /opt/xcb strings.txt; then fail "looks for files in /opt/xcb"; fi

echo "== WebAssembly"
cat > wasm.c <<'EOF'
#include <emmintrin.h>
int sum(const int *p) { __m128i v = _mm_loadu_si128((const __m128i *) p); return _mm_cvtsi128_si32(_mm_add_epi32(v, _mm_srli_si128(v, 4))); }
EOF
( export EM_CONFIG=/opt/emsdk/.emscripten
  /opt/emsdk/upstream/emscripten/emcc -O2 -msimd128 -msse2 wasm.c --no-entry -sSTANDALONE_WASM -sEXPORTED_FUNCTIONS=_sum -o wasm.wasm ) || fail "emcc does not compile"
node -e 'WebAssembly.instantiate(require("fs").readFileSync("wasm.wasm")).then(m => { const e = m.instance.exports; new Int32Array(e.memory.buffer, 1024, 4).set([3, 4, 0, 0]); if (e.sum(1024) !== 7) process.exit(1); console.log("wasm with SIMD runs"); })' || fail "the WebAssembly module does not run"

rm -rf "$tmp"
echo "== All good"
