#!/bin/bash
# DIAGNOSTIC build (2026-08-19): render-stall investigation, ioq3 main
# menu (task #98). The real fix (swblend_smooth_textured_add) hw-confirmed
# fixing the stall, but the banner logo doesn't render at all with it
# active. This variant forces JUST the banner's draws (textured=1,
# smooth=1, multitextured=0, GL_ONE/GL_ONE) onto the already-proven, safe
# FRAGMENT_TEXTURED_SMOOTH opaque path instead -- no blend math involved
# at all -- to test whether the geometry/texture/vertex-color show up AT
# ALL, decoupled from any blend-specific rendering bug. See draw.c's own
# MGLV3D_TEST_FORCE_OPAQUE_SMOOTH_TEXTURED_ADD guards (both
# gl_EmitCullBlendState and gl_EmitPrimitiveV3D) for the exact mechanism.
#
# Builds ONLY MiniGLV3D into a SEPARATE object directory so the normal
# (v28) ioq3 build in ioquake3_objs_68k_gcc/ is left completely untouched
# -- link_p5_main_gcc_testopaque.sh reuses ioq3's own already-built
# objects from there and substitutes just these.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

GLSRC=/d/v3d_driver/MiniGLV3D/gl/src
HWSRC=/d/v3d_driver/MiniGLV3D/backend/hw
DEMOSRC=/d/v3d_driver/MiniGLV3D/demos
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_testopaque'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_testopaque
mkdir -p "$OUT"

MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin -DMGLV3D_TEST_FORCE_OPAQUE_SMOOTH_TEXTURED_ADD"
MGLINC="-I$GLINC -I$BACKENDINC"
BASEFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd "$GLSRC"
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src [TESTOPAQUE] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$HWSRC"
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw [TESTOPAQUE] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== MiniGLV3D backend/hw [TESTOPAQUE] (v3d_debug.c, -DDEBUG) ==="
$GCC $BASEFLAGS -DDEBUG -c v3d_debug.c -o "$OUT_WIN\v3d_debug.o"

cd "$DEMOSRC"
echo "=== MiniGLV3D demos [TESTOPAQUE] (mglv3d_log_ioq3.c) ==="
$GCC $BASEFLAGS -c mglv3d_log_ioq3.c -o "$OUT_WIN\mglv3d_log_ioq3.o"
echo "=== MiniGLV3D demos [TESTOPAQUE] (mglv3d_build_version_noop.c) ==="
$GCC $BASEFLAGS -c mglv3d_build_version_noop.c -o "$OUT_WIN\mglv3d_build_version_noop.o"

echo "=== Phase 4 [TESTOPAQUE DIAGNOSTIC] (MiniGLV3D fresh-from-source, MGLV3D_TEST_FORCE_OPAQUE_SMOOTH_TEXTURED_ADD) compile-only pass complete, no errors ==="
