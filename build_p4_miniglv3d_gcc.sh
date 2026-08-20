#!/bin/bash
# ioq3 GCC port -- Phase 4: MiniGLV3D fresh-from-source, main executable
# only. Exact file set mirrored from quake2/build_ref_gl_lib_gcc_O3.sh --
# same recipe, same flags, proven on real hardware for Quake2's ref_gl.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

GLSRC=/d/v3d_driver/MiniGLV3D/gl/src
HWSRC=/d/v3d_driver/MiniGLV3D/backend/hw
DEMOSRC=/d/v3d_driver/MiniGLV3D/demos
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
mkdir -p "$OUT"

MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin"
MGLINC="-I$GLINC -I$BACKENDINC"
BASEFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd "$GLSRC"
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

# REVERTED (2026-08-18): draw.c's brief -DDEBUG experiment made the
# whole machine crawl on real hardware -- D() fires for EVERY primitive
# draw in the entire game (console every frame, any UI/HUD elements,
# not just the one FLATFAN trace this was meant to isolate), and
# kprintf's serial writes are slow and blocking. Back to plain
# mglv3d_log (disk file) diagnostics -- targeted, bounded, and doesn't
# tax the running system. Do not re-enable -DDEBUG here without a much
# narrower plan than "the whole file."

cd "$HWSRC"
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== MiniGLV3D backend/hw (v3d_debug.c, -DDEBUG) ==="
$GCC $BASEFLAGS -DDEBUG -c v3d_debug.c -o "$OUT_WIN\v3d_debug.o"

cd "$DEMOSRC"
echo "=== MiniGLV3D demos (mglv3d_log_noop.c) ==="
$GCC $BASEFLAGS -c mglv3d_log_noop.c -o "$OUT_WIN\mglv3d_log_noop.o"
echo "=== MiniGLV3D demos (mglv3d_build_version_noop.c) ==="
$GCC $BASEFLAGS -c mglv3d_build_version_noop.c -o "$OUT_WIN\mglv3d_build_version_noop.o"

echo "=== Phase 4 (MiniGLV3D fresh-from-source) compile-only pass complete, no errors ==="
