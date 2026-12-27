#!/bin/bash
# SPDX-FileCopyrightText: 2026 Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only
#
# What an x86-64 RHEL 8 needs to cross-compile rugnux for 64-bit Arm servers (aarch64, CUDA "sbsa"); used
# by aarch64-toolchain.cmake beside this file. The result needs no more than an aarch64 RHEL 8 (glibc 2.28).
# install-cuda.sh of Jungfraujoch adds the aarch64 libraries of CUDA at build time.
set -euo pipefail

prefix=/opt/aarch64
sysroot=$prefix/sysroot
toolset=$sysroot/opt/rh/gcc-toolset-12/root/usr
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The compiler is EPEL's. It was made for kernels and comes without a C or C++ library: these are the
# aarch64 packages of the distribution, with the libstdc++ of the same GCC 12 from gcc-toolset-12.
dnf -y install cpio dnf-plugins-core gcc-aarch64-linux-gnu gcc-c++-aarch64-linux-gnu
dnf -y download --forcearch aarch64 --disablerepo='*' --enablerepo=baseos,appstream --destdir "$tmp" \
    glibc glibc-devel glibc-headers libxcrypt libxcrypt-devel kernel-headers libgcc libstdc++ \
    gcc-toolset-12-gcc gcc-toolset-12-libstdc++-devel
mkdir -p "$sysroot"/usr/{lib,lib64}
ln -s usr/lib "$sysroot/lib"
ln -s usr/lib64 "$sysroot/lib64"
for package in "$tmp"/*.aarch64.rpm; do
    rpm2cpio "$package" | (cd "$sysroot" && cpio -idmu --quiet)
done
# What is in the sysroot, as no package database knows it
rpm -qp --nosignature --qf '%{nevra} | %{license} | %{sourcerpm}\n' "$tmp"/*.aarch64.rpm > "$prefix/packages.txt"

# The compiler's own limits.h was made without a C library and does not go on to that of glibc; the one
# of gcc-toolset-12 does
rm /usr/lib/gcc/aarch64-linux-gnu/12/include-fixed/{limits,syslimits}.h

# The compiler with its libraries, under its usual names, and the binutils beside it for CMake to find
mkdir "$prefix/bin"
ln -s /usr/bin/aarch64-linux-gnu-* "$prefix/bin/"
rm "$prefix"/bin/aarch64-linux-gnu-{gcc,g++}
lib=$toolset/lib/gcc/aarch64-redhat-linux/12
cxx=$toolset/include/c++/12
cat > "$prefix/bin/aarch64-linux-gnu-gcc" <<EOF
#!/bin/sh
exec /usr/bin/aarch64-linux-gnu-gcc --sysroot=$sysroot -B$lib/ -L$lib "\$@"
EOF
cat > "$prefix/bin/aarch64-linux-gnu-g++" <<EOF
#!/bin/sh
exec /usr/bin/aarch64-linux-gnu-g++ --sysroot=$sysroot -B$lib/ -L$lib \\
    -nostdinc++ -isystem $cxx -isystem $cxx/aarch64-redhat-linux -isystem $cxx/backward "\$@"
EOF
chmod +x "$prefix"/bin/aarch64-linux-gnu-{gcc,g++}
