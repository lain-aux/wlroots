#!/bin/sh
# Cross-builds libwlroots-0.20.so for aarch64 glibc with the shared-memory output
# mode. See README.distros.md. Expects:
#   SYSROOT   a sysroot with the dependencies' headers and libraries
#   TC        the cross toolchain's bin directory (aarch64-...-gcc)
#   SCANNER   a native wayland-scanner on PATH or here
#
# The sysroot needs, beyond the core dependencies: xwayland.pc (xwayland),
# xcb-ewmh, xcb-icccm, xcb-res, xcb-xinput, xcb-composite, vulkan headers and
# libvulkan.so.1, and a native glslangValidator on PATH for the Vulkan
# renderer's shaders. With those in place the exported symbol set is exactly
# Arch's wlroots0.20 package's (884 symbols), and the DT_NEEDED set is a subset
# of what that package requires.
set -eu
SRC=$(cd "$(dirname "$0")/.." && pwd)
SYSROOT=${SYSROOT:?}
TC=${TC:?}
BUILD=${BUILD:-/tmp/wlr-build}
export PKG_CONFIG_SYSROOT_DIR="$SYSROOT"
export PKG_CONFIG_LIBDIR="$SYSROOT/usr/lib/aarch64-linux-gnu/pkgconfig:$SYSROOT/usr/share/pkgconfig:$SYSROOT/usr/lib/pkgconfig"

cat > /tmp/wlroots-cross.txt <<CROSS
[binaries]
c = '$TC/aarch64-buildroot-linux-gnu-gcc'
cpp = '$TC/aarch64-buildroot-linux-gnu-g++'
ar = '$TC/aarch64-buildroot-linux-gnu-ar'
strip = '$TC/aarch64-buildroot-linux-gnu-strip'
pkgconfig = '/usr/bin/pkg-config'
[host_machine]
system = 'linux'
cpu_family = 'aarch64'
cpu = 'aarch64'
endian = 'little'
[built-in options]
c_args = ['-I$SYSROOT/usr/include', '-I$SYSROOT/usr/include/aarch64-linux-gnu', '-O2']
cpp_args = ['-I$SYSROOT/usr/include', '-I$SYSROOT/usr/include/aarch64-linux-gnu', '-O2']
[properties]
sys_root = '$SYSROOT'
CROSS

meson setup "$BUILD" "$SRC" --cross-file /tmp/wlroots-cross.txt \
	--prefix=/usr --libdir=/usr/lib/aarch64-linux-gnu \
	-Dbackends=auto -Drenderers=auto -Dallocators=auto \
	-Dsession=enabled -Dxwayland=enabled -Dexamples=false -Dwerror=false
ninja -C "$BUILD"
"$TC/aarch64-buildroot-linux-gnu-strip" --strip-unneeded "$BUILD/libwlroots-0.20.so"
echo "built $BUILD/libwlroots-0.20.so"
