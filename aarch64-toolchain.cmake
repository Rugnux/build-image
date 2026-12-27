# SPDX-FileCopyrightText: 2026 Paul Scherrer Institute
# SPDX-License-Identifier: GPL-3.0-only

# CMake toolchain: cross-compile for 64-bit Arm servers (CUDA "sbsa") in this image, where it is
# /opt/aarch64/toolchain.cmake. The compiler and its libraries come from install-aarch64-cross.sh.
# "install-cuda.sh sbsa" of Jungfraujoch installs CUDA into /usr/local/cuda at build time.

set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)

set(CMAKE_SYSROOT /opt/aarch64/sysroot)
set(CMAKE_C_COMPILER /opt/aarch64/bin/aarch64-linux-gnu-gcc)
set(CMAKE_CXX_COMPILER /opt/aarch64/bin/aarch64-linux-gnu-g++)
# EPEL's g++ does not link the shared libgcc by itself, which has the exception unwinder
set(CMAKE_CXX_STANDARD_LIBRARIES "-lgcc_s")

set(CMAKE_CUDA_COMPILER /usr/local/cuda/bin/nvcc)
set(CMAKE_CUDA_HOST_COMPILER ${CMAKE_CXX_COMPILER})
set(CMAKE_CUDA_FLAGS_INIT "--target-directory sbsa-linux")
set(CUDAToolkit_ROOT /usr/local/cuda/targets/sbsa-linux)

# Programs come from the host; libraries and headers never from its /usr
set(CMAKE_FIND_ROOT_PATH /opt/aarch64/sysroot)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY BOTH)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE BOTH)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE BOTH)
