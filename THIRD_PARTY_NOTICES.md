# Third-party software in the image

The scripts of this repository are GPL-3.0-only (`LICENSE`). The image they build contains the software of
others below, unmodified. The licence texts are in the image, at the paths given here. This file is there too,
in `/usr/share/licenses/rugnux-build-image/`.

| Component | Licence | Texts in the image | Exact source |
|---|---|---|---|
| Qt 6.11.1, qtbase: libraries and plugins | LGPL-3.0-only, or GPL-2.0-only, or GPL-3.0-only | `/opt/qt/share/licenses/qtbase` | [qtbase](https://download.qt.io/archive/qt/6.11/6.11.1/submodules/qtbase-everywhere-src-6.11.1.tar.xz) |
| Qt 6.11.1, qtbase: tools (moc, rcc, uic, qdbusxml2cpp, ...) | GPL-3.0-only WITH Qt-GPL-exception-1.0 | the same | the same |
| Qt Charts 6.11.1 | **GPL-3.0-only**, not LGPL | `/opt/qt/share/licenses/qtcharts` | [qtcharts](https://download.qt.io/archive/qt/6.11/6.11.1/submodules/qtcharts-everywhere-src-6.11.1.tar.xz) |
| D-Bus 1.14.10 | AFL-2.1 or GPL-2.0-or-later; some tools GPL-2.0-or-later only | `/opt/dbus/share/licenses` | [dbus](https://dbus.freedesktop.org/releases/dbus/dbus-1.14.10.tar.xz) |
| libXau 1.0.12, libxcb 1.17.0, xcb-proto 1.17.0, xcb-util 0.4.1, -cursor 0.1.6, -image 0.4.1, -keysyms 0.4.1, -renderutil 0.3.10, -wm 0.4.2, xorgproto 2026.1 | MIT and X11, see the texts | `/opt/xcb/share/licenses` | [X.Org](https://xorg.freedesktop.org/archive/individual/), in `lib`, `xcb` and `proto` |
| libxkbcommon 1.7.0 | MIT and X11, see the text | `/opt/xcb/share/licenses/libxkbcommon` | [libxkbcommon](https://github.com/xkbcommon/libxkbcommon/archive/refs/tags/xkbcommon-1.7.0.tar.gz) |
| CMake 3.31.8 (Kitware's binary) | BSD-3-Clause; the libraries in it have their own | `/opt/cmake/doc/cmake` | [cmake](https://github.com/Kitware/CMake/releases/download/v3.31.8/cmake-3.31.8.tar.gz) |
| Ninja 1.13.2 (the project's binary) | Apache-2.0 | `/usr/share/licenses/ninja` | [ninja](https://github.com/ninja-build/ninja/archive/refs/tags/v1.13.2.tar.gz) |
| QEMU 10.0, `qemu-aarch64` (Debian's static binary) | GPL-2.0-only as a whole; its parts and the libraries in it (GLib, glibc and others) have their own | `/usr/share/licenses/qemu`, exact versions in `packages.txt` | [qemu](https://deb.debian.org/debian/pool/main/q/qemu/), older versions at [snapshot.debian.org](https://snapshot.debian.org/package/qemu/) |
| Emscripten 7.0.5 (the project's binaries, through emsdk), with the LLVM, Binaryen and Node.js it brings | MIT or NCSA; LLVM: Apache-2.0 with LLVM exceptions; Binaryen: Apache-2.0; Node.js: MIT; the libraries in it (musl, libc++ and others) have their own | `/opt/emsdk/upstream/emscripten/LICENSE`, `/opt/emsdk/upstream/emscripten/system/lib`, `/opt/emsdk/upstream/LICENSE*`, `/opt/emsdk/node` | [emsdk](https://github.com/emscripten-core/emsdk), [emscripten](https://github.com/emscripten-core/emscripten/archive/refs/tags/7.0.5.tar.gz) |
| GCC 13 (gcc-toolset-13), binutils, glibc and all other packages of Rocky Linux 8 | GCC: GPL-3.0-or-later, its libraries with the GCC Runtime Library Exception 3.1; the others: see below | `/usr/share/licenses`, `/usr/share/doc`, `/opt/rh/gcc-toolset-13/root/usr/share` | [BaseOS](https://dl.rockylinux.org/pub/rocky/8/BaseOS/source/tree/Packages/), [AppStream](https://dl.rockylinux.org/pub/rocky/8/AppStream/source/tree/Packages/), [devel](https://dl.rockylinux.org/pub/rocky/8/devel/source/tree/Packages/) |
| GCC 12 and binutils for aarch64 (packages of EPEL 8) | GPL-3.0-or-later, libraries with the same exception | `/usr/share/doc/cross-gcc-common`, `/usr/share/licenses/cross-binutils-common` | [EPEL](https://dl.fedoraproject.org/pub/epel/8/Everything/source/tree/Packages/) |
| The aarch64 libraries in `/opt/aarch64/sysroot`: glibc, libxcrypt, kernel headers, and the libraries of GCC 8 and 12, from Rocky Linux 8 | see `/opt/aarch64/packages.txt` | `/opt/aarch64/sysroot/usr/share` | as for Rocky Linux |

## Qt modules

Built from qtbase: Core, Gui, Widgets, DBus, Concurrent, Xml, PrintSupport, and the
platform, image and input plugins. From qtcharts: Charts.

qtbase contains code of others, linked statically. The main parts are PCRE2 10.47 with sljit (BSD), libpng 1.6.58
(Libpng AND libpng-2.0), HarfBuzz 14.2.0 (MIT), double-conversion (BSD-3-Clause), TinyCBOR (MIT), MD4C (MIT) and
Unicode data (Unicode-3.0). The complete list with versions, licences and copyright lines is in
`/opt/qt/sbom/*.spdx`, written by Qt's own build.

A program linked with this static Qt needs these notices too. A program that uses Qt Charts can only be
distributed under terms that GPL-3.0 allows.

## Packages of the distribution

They change with each build of the image. This prints, for the image at hand, every package with its version,
licence and source package:

    rpm -qa --qf '%{nevra} | %{license} | %{sourcerpm}\n' | sort

The source packages are in the directories linked above, under `Packages/<first letter>/`.

## What is unclear

- The GPL asks whoever distributes a binary to make its source available. This image only links to the
  sources that Rocky Linux, EPEL, Qt and the others publish; it carries no copy, and these sites may drop old versions.
  GPL-3.0 (6d) allows sources on another server, as long as they stay available there. GPL-2.0 is less clear
  about it. We have not taken legal advice.
- Not every package of the distribution comes with a licence text. For the others there is only the licence name in the
  package database.
- Fedora's and Rocky's licence names are older than SPDX and not always exact. The kernel headers, for example, are
  listed as "GPLv2 and Redistributable, no modification permitted", which is the entry of the whole kernel package.
