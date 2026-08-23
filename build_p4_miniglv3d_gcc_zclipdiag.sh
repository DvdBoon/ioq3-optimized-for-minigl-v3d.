#!/bin/bash
# DIAGNOSTIC build (2026-08-23): walls-disappear-at-distance investigation.
# MGLV3D_TEST_ZCLIP_DIAG (draw.c, gl_EmitPrimitiveV3D) computes, on the
# CPU, the exact same clip-space z_s/w_s the coordinate shader
# (v3d_assembler.c) is defined to compute from CombinedMatrix *
# object-space position, and logs (via the real mglv3d_log() ->
# Work:PistormQ3/mglv3d_debug.log) any vertex where the resulting
# device_z is outside/near the hardware's [0,1] clip range. Purpose:
# find out whether MiniGLV3D's own math already produces an
# out-of-range value for the wall vertices that vanish in-game, BEFORE
# blaming the GPU/QPU side -- see
# project_minigl_v3d_ioq3_walls_disappear_distance_investigation memory.
# Read-only probe, does not change rendering behavior.
#
# Builds ONLY MiniGLV3D into a SEPARATE object directory so the normal
# v104 ioq3 build in ioquake3_objs_68k_gcc/ is left untouched --
# link_p5_main_gcc_zclipdiag.sh reuses ioq3's own already-built objects
# from there and substitutes just these (same pattern as
# build_p4_miniglv3d_gcc_noblend.sh).
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

GLSRC=/d/v3d_driver/MiniGLV3D/gl/src
HWSRC=/d/v3d_driver/MiniGLV3D/backend/hw
DEMOSRC=/d/v3d_driver/MiniGLV3D/demos
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_zclipdiag'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_zclipdiag
mkdir -p "$OUT"

MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin -DMGLV3D_TEST_ZCLIP_DIAG"
MGLINC="-I$GLINC -I$BACKENDINC"
BASEFLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd "$GLSRC"
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src [ZCLIPDIAG] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$HWSRC"
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw [ZCLIPDIAG] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== MiniGLV3D backend/hw [ZCLIPDIAG] (v3d_debug.c, -DDEBUG) ==="
$GCC $BASEFLAGS -DDEBUG -c v3d_debug.c -o "$OUT_WIN\v3d_debug.o"

cd "$DEMOSRC"
echo "=== MiniGLV3D demos [ZCLIPDIAG] (mglv3d_log_ioq3.c -- REAL logger, not noop) ==="
$GCC $BASEFLAGS -c mglv3d_log_ioq3.c -o "$OUT_WIN\mglv3d_log_ioq3.o"
echo "=== MiniGLV3D demos [ZCLIPDIAG] (mglv3d_build_version_noop.c) ==="
$GCC $BASEFLAGS -c mglv3d_build_version_noop.c -o "$OUT_WIN\mglv3d_build_version_noop.o"

echo "=== Phase 4 [ZCLIPDIAG DIAGNOSTIC] (MiniGLV3D fresh-from-source, MGLV3D_TEST_ZCLIP_DIAG) compile-only pass complete, no errors ==="
