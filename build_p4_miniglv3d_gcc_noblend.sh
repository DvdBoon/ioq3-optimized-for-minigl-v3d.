#!/bin/bash
# DIAGNOSTIC build (2026-08-19): render-stall investigation, ioq3 main
# menu (task #98 -- the floating Q3 logo model rendered via
# trap_R_AddRefEntityToScene/trap_R_RenderScene in q3_ui/ui_menu.c's
# Main_MenuDraw, the first time this project's UI module has ever done a
# 3D scene render from inside a menu). This project has a long,
# hardware-confirmed history of real fixed-function hardware blend (`be`)
# hanging the render on specific texture/shading/blend-factor
# combinations that aren't one of the handful of already-covered
# swblend-family cases -- see project_minigl_v3d_glquake_softhang_investigation.
# MGLV3D_FORCE_NOBLEND (already in draw.c, both gl_EmitCullBlendState and
# gl_EmitPrimitiveV3D) forces blend off entirely for every draw, the
# broadest and cheapest first test -- per this project's own established
# rule for this bug class: disable-and-test, never logging.
#
# Builds ONLY MiniGLV3D into a SEPARATE object directory so the normal
# (non-diagnostic) ioq3 build in ioquake3_objs_68k_gcc/ is left
# completely untouched -- link_p5_main_gcc_noblend.sh reuses ioq3's own
# already-built objects from there and substitutes just these.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

GLSRC=/d/v3d_driver/MiniGLV3D/gl/src
HWSRC=/d/v3d_driver/MiniGLV3D/backend/hw
DEMOSRC=/d/v3d_driver/MiniGLV3D/demos
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_noblend'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_noblend
mkdir -p "$OUT"

MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin -DMGLV3D_FORCE_NOBLEND"
MGLINC="-I$GLINC -I$BACKENDINC"
BASEFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd "$GLSRC"
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src [NOBLEND] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$HWSRC"
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw [NOBLEND] ($f.c) ==="
  $GCC $BASEFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== MiniGLV3D backend/hw [NOBLEND] (v3d_debug.c, -DDEBUG) ==="
$GCC $BASEFLAGS -DDEBUG -c v3d_debug.c -o "$OUT_WIN\v3d_debug.o"

cd "$DEMOSRC"
echo "=== MiniGLV3D demos [NOBLEND] (mglv3d_log_ioq3.c) ==="
$GCC $BASEFLAGS -c mglv3d_log_ioq3.c -o "$OUT_WIN\mglv3d_log_ioq3.o"
echo "=== MiniGLV3D demos [NOBLEND] (mglv3d_build_version_noop.c) ==="
$GCC $BASEFLAGS -c mglv3d_build_version_noop.c -o "$OUT_WIN\mglv3d_build_version_noop.o"

echo "=== Phase 4 [NOBLEND DIAGNOSTIC] (MiniGLV3D fresh-from-source, MGLV3D_FORCE_NOBLEND) compile-only pass complete, no errors ==="
