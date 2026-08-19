#!/bin/bash
# DIAGNOSTIC link (2026-08-19): matches build_p4_miniglv3d_gcc_testopaque.sh
# -- see that script's own header comment for the full rationale
# (render-stall investigation, task #98). Reuses ioq3's own already-
# built objects from the NORMAL Phase 1-3 output directory unchanged,
# substituting only the 28 MiniGLV3D object files with their
# MGLV3D_TEST_FORCE_OPAQUE_SMOOTH_TEXTURED_ADD-compiled counterparts from
# the separate testopaque directory -- the normal (v28) build's own
# object directory is never written to by this script.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
TESTOPAQUE_OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_testopaque'
TESTOPAQUE_OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_testopaque
BUILDOUT_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

MGLV3D_OBJS="aclip context draw fog glu hclip init matrix others texture \
vertexarray vertexbuffer_min vertexelements viewport \
v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture v3d_debug \
mglv3d_log_ioq3 mglv3d_build_version_noop"

ALLOBJS_POSIX=( "$OUT"/*.o )
ALLOBJS_WIN=()
for f in "${ALLOBJS_POSIX[@]}"; do
  base=$(basename "$f" .o)
  skip=0
  for m in $MGLV3D_OBJS; do
    if [ "$base" = "$m" ]; then skip=1; break; fi
  done
  if [ "$skip" = "0" ]; then
    ALLOBJS_WIN+=( "$(echo "$f" | sed 's#^/d/#D:\\#; s#/#\\#g')" )
  fi
done
echo "non-MiniGLV3D objects reused from normal build: ${#ALLOBJS_WIN[@]}"

TESTOPAQUE_COUNT=0
for m in $MGLV3D_OBJS; do
  ALLOBJS_WIN+=( "$TESTOPAQUE_OUT_WIN\\$m.o" )
  TESTOPAQUE_COUNT=$((TESTOPAQUE_COUNT+1))
done
echo "MiniGLV3D [TESTOPAQUE] objects substituted in: $TESTOPAQUE_COUNT"
echo "total objects to link: ${#ALLOBJS_WIN[@]}"

QUAKE3_BUILD_VERSION=28

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}-testopaque" \
  "${ALLOBJS_WIN[@]}" \
  -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}-testopaque"
