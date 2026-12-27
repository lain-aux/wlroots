# wlroots with a shared-memory output path

This branch is upstream wlroots 0.20.3 plus one mode, off by default, for a case
upstream cannot serve.

## The case

A wlroots compositor on a machine with no DRM render node, drawing through a GL
driver that cannot provide dma-bufs, has no `EGL_EXT_image_dma_buf_import` on its
EGL display and no way to get one. That is what a phone looks like when its GPU
is `/dev/mali0` and the frames come from a VirGL server over a socket: the server
renders, the client's driver (virpipe) has no native handles, so mesa's EGL
advertises neither the import nor the export extension.

wlroots' GLES2 renderer refuses to be created without that extension, because its
render targets are dma-bufs. The refusal is unconditional and it is correct for
every case upstream knows about.

## The mode

Set `WLR_RENDERER_SHM=1` and the GLES2 renderer:

- is created without `EGL_EXT_image_dma_buf_import`;
- advertises `WLR_BUFFER_CAP_SHM` instead of `WLR_BUFFER_CAP_DMABUF`, so the rest
  of wlroots offers it shared-memory buffers only;
- draws into a texture-backed FBO and reads the frame back into the buffer's
  mapping when the pass is submitted.

Unset, nothing here runs and a stock build behaves exactly as upstream. The mode
is generic: any compositor built on wlroots can use it (sway, labwc, cage, ...),
and nothing in it knows about a particular binary or a particular server.

## Cost and limits

The readback is a full frame per commit and it waits for the GPU. With a driver
that renders on another machine, that is a round trip a dma-buf would not need.
Correct first; a pixel-pack-buffer rotation is the obvious next step if the
stalls matter.

## Build

Cross-compiled for aarch64 glibc with Bootlin's aarch64 glibc toolchain and a
sysroot assembled from Debian sid arm64 packages for the dependencies. See
`distros/build.sh` for the exact commands and the packages it needs. The soname
is `libwlroots-0.20.so`, the same as Arch's package.

Every optional feature is on: X11 backend, Xwayland, Vulkan renderer, GBM and
udmabuf allocators, session. The exported symbol set is byte-for-byte the same
list Arch's `wlroots0.20` 0.20.3 package exports (884 symbols, compared with
`nm -D --defined-only`), so this library drops in for a compositor built against
that package. Its `DT_NEEDED` set is a subset of that package's dependencies.

Build accommodation, not an upstream change: meson takes the wayland-scanner path
from the host pkg-config file as an absolute path, so a copy of the source falls
back to `PATH`.
