# Jungfraujoch build image

The build environment of the Linux programs of
[Jungfraujoch](https://gitea.psi.ch/mx/jungfraujoch), as a Docker image for x86-64. It is based on RHEL 8, the
oldest system the programs must run on. The image has its own versions, independent of those of Jungfraujoch.

| Content | Version | Where |
|---|---|---|
| Rocky Linux | 8 | |
| GCC (gcc-toolset-13) | 13.3 | default compiler |
| CMake, Ninja | 3.31.8, 1.13.2 | in the `PATH` |
| Qt, static: qtbase and Qt Charts | 6.11.1 | `/opt/qt` |
| D-Bus library, static | 1.14.10 | `/opt/dbus` |
| X11 client libraries, static: libxcb, xcb-util, libxkbcommon | 1.17.0, 0.4, 1.7.0 | `/opt/xcb` |
| GCC for aarch64 with the libraries of RHEL 8 | 12.1 | `/opt/aarch64` |
| CMake toolchain file for aarch64 | | `/opt/aarch64/toolchain.cmake` |
| QEMU, to run aarch64 programs: `qemu-aarch64 <program>` | 10.0 | in the `PATH` |
| Node.js, for the actions of a CI workflow | 22 | in the `PATH` |

Downloads have a fixed version and checksum in the `Dockerfile`. The base image and the packages of Rocky Linux, EPEL
and Debian (QEMU) are those of the day of the build, so building again gives a slightly different image.

## Use

Name the version and the digest. The digest is what counts: it can never mean another image. It is printed at the
end of the release run.

    ghcr.io/fleon-psi/jfjoch-build:X.Y@sha256:<digest>

From the top of the Jungfraujoch source, for a viewer that runs on the CPU:

    docker run --rm -v "$PWD":/workspace ghcr.io/fleon-psi/jfjoch-build:X.Y@sha256:<digest> bash -ec '
        git config --global --add safe.directory /workspace
        cmake -G Ninja -S . -B /tmp/build -DJFJOCH_VIEWER_ONLY=ON -DJFJOCH_USE_CUDA=OFF
        ninja -C /tmp/build jfjoch_viewer'

For a build with CUDA, run `docker/install-cuda.sh` of Jungfraujoch in the container first: it installs CUDA into
`/usr/local/cuda`, where the compiler path and the toolchain file expect it.

The build directory is in the container and goes away with it. For aarch64 add
`-DCMAKE_TOOLCHAIN_FILE=/opt/aarch64/toolchain.cmake` and `-DJFJOCH_RUGNUX_ONLY=ON` in place of
`-DJFJOCH_VIEWER_ONLY=ON`, and build `rugnux`. `qemu-aarch64` runs the result, much slower than an aarch64 machine.

## Change and release

1. Change the files. `docker build -t jfjoch-build .` builds the image, and
   `docker run --rm -v "$PWD/check.sh:/check.sh:ro" jfjoch-build /check.sh` checks it.
   GitHub does the same for every pull request and every push to `main`.
2. If a version changed, change it in the table above and in `THIRD_PARTY_NOTICES.md` too.
3. Tag the commit: `git tag v1.1 && git push origin v1.1`. GitHub builds, checks and publishes version `1.1`.
4. Put the version and the digest from the end of the run into Jungfraujoch.

A published version is never replaced: the run fails if it exists.

After the very first release the package is private. Make it public once, in its settings on GitHub.

## Licences

The files here are GPL-3.0-only, see `LICENSE`. For the software in the image see `THIRD_PARTY_NOTICES.md`.
