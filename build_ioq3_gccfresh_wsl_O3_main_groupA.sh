#!/bin/bash
# ioq3-on-MiniGLV3D FRESH GCC 6.5.0b (WSL2-native build) -- MAIN EXE ONLY,
# real -O3 throughout, WITH -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops applied globally (not
# scoped to one function this time). Bisecting the new skybox/grid
# regression hit while hardware-testing build_ioq3_gccfresh_wsl_O3_
# showcase.sh (real -O3, fresh GCC, no fixups): skybox doesn't render, a
# 3-D grid shows in its place. Opt-level bisection is done: -O0 fixed it
# (build_ioq3_gccfresh_wsl_O0_main.sh), -O2 fixed it
# (build_ioq3_gccfresh_wsl_O2_main.sh), so the bug is -O3-specific, same
# shape as the original BotLoadCharacterFromFile bug. This build tests
# whether -finline-functions is responsible -- ruled out -fno-gcse-after-reload
# AND -fno-predictive-commoning already, so pivoting away from the
# redundancy-elimination-pass family. Inlining changes register allocation
# and live ranges across what used to be call boundaries (MakeSkyVec,
# GL_Bind get pulled into DrawSkySide/DrawSkyBox) -- same mechanistic class
# as the leading, never-fully-confirmed theory for the original bots bug.
#
# Same source state as the O3 showcase script (unsplit be_ai_char.c, no
# other fixups) -- only CFLAGS/MGLBASE gained -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops, and
# only the main exe target is built (cgame/qagame/ui DLLs untouched --
# not needed to test the skybox, which renders in the main exe's own
# renderer/tr_sky.c).
#
# Runs natively in WSL2 (no Docker) -- invoke via:
#   wsl -e bash /mnt/d/v3d_driver/ioq3-master/build_ioq3_gccfresh_wsl_O3_main_groupA.sh
set -e

export PATH="$HOME/amiga-gcc-install/bin:$PATH"
GCC=m68k-amigaos-gcc
AS=m68k-amigaos-as
LIBM020="$HOME/amiga-gcc-install/m68k-amigaos/clib2/lib/libm020"

ROOT=/mnt/d/v3d_driver/ioq3-master
GLINC=/mnt/d/v3d_driver/MiniGLV3D/gl/include
BACKENDINC=/mnt/d/v3d_driver/MiniGLV3D/backend/include
MGLINC="-I$GLINC -I$BACKENDINC"

OUT=/mnt/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gccfresh_O3_main_groupA
BUILDOUT=/mnt/d/v3d_driver/ioq3-master/build_output
mkdir -p "$OUT" "$BUILDOUT"

CFLAGS="-std=c99 -O3 -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

# ---------------------------------------------------------------------
# PHASE 1: main executable's own library components
# ---------------------------------------------------------------------
cd "$ROOT/code/zlib"
for f in adler32 crc32 inffast inflate inftrees zutil; do
  echo "=== zlib ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/jpeg-8c"
for f in jaricom jcapimin jcapistd jcarith jccoefct jccolor jcdctmgr jchuff \
         jcinit jcmainct jcmarker jcmaster jcomapi jcparam jcprepct jcsample \
         jctrans jdapimin jdapistd jdarith jdatadst jdatasrc jdcoefct jdcolor \
         jddctmgr jdhuff jdinput jdmainct jdmarker jdmaster jdmerge jdpostct \
         jdsample jdtrans jerror jfdctflt jfdctfst jfdctint jidctflt jidctfst \
         jidctint jmemmgr jmemnobs jquant1 jquant2 jutils; do
  echo "=== jpeg-8c ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/qcommon"
for f in cm_load cm_patch cm_polylib cm_test cm_trace cmd common cvar \
         files huffman md4 msg net_chan net_ip q_math \
         q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8 md5 puff \
         unzip ioapi vm vm_interpreted; do
  echo "=== qcommon ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/server"
for f in sv_bot sv_ccmds sv_client sv_game sv_init sv_main sv_net_chan \
         sv_snapshot sv_world; do
  echo "=== server ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/botlib"
for f in be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file \
         be_aas_main be_aas_move be_aas_optimize be_aas_reach be_aas_route \
         be_aas_routealt be_aas_sample be_ai_char be_ai_chat be_ai_gen \
         be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea be_interface \
         l_crc l_libvar l_log l_memory l_precomp l_script l_struct; do
  echo "=== botlib ($f.c) [fresh GCC6.5, real -O3 -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops, unsplit be_ai_char.c] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/renderer"
for f in tr_animation tr_backend tr_bsp tr_cmds tr_curve tr_flares tr_font \
         tr_image tr_init tr_light tr_main tr_marks tr_mesh tr_model \
         tr_noise tr_scene tr_shade tr_shade_calc tr_shader tr_shadows \
         tr_sky tr_surface tr_world tr_image_bmp tr_image_tga tr_image_jpg \
         tr_image_png tr_image_pcx; do
  echo "=== renderer ($f.c) ==="
  $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT/$f.o"
done

cd "$ROOT/code/client"
for f in cl_cgame cl_cin cl_console cl_input cl_keys cl_main cl_net_chan \
         cl_parse cl_scrn cl_ui cl_avi snd_adpcm snd_dma snd_mem snd_mix \
         snd_wavelet snd_main snd_codec snd_codec_wav; do
  echo "=== client ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT/$f.o"
done

# ---------------------------------------------------------------------
# PHASE 2: code/amiga/*.c platform glue (main executable only)
# ---------------------------------------------------------------------
cd "$ROOT/code/amiga"
for f in amiga_main amiga_input amiga_mhandler amiga_snd amiga_glimp amiga_shared; do
  echo "=== amiga ($f.c) ==="
  $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT/$f.o"
done
echo "=== amiga asm (GAS): snd_int68k_gas.s ==="
$AS -m68020 -m68881 "$ROOT/code/amiga/snd_int68k_gas.s" -o "$OUT/snd_int68k.o"
echo "=== amiga/dll (dll.c only -- loader side) ==="
$GCC $CFLAGS $MGLINC -c "$ROOT/code/amiga/dll/dll.c" -o "$OUT/dll.o"

# ---------------------------------------------------------------------
# PHASE 4: MiniGLV3D fresh-from-source, main executable only
# ---------------------------------------------------------------------
MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin"
MGLBASE="-std=c99 -O3 -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd /mnt/d/v3d_driver/MiniGLV3D/gl/src
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src ($f.c) ==="
  $GCC $MGLBASE -c "$f.c" -o "$OUT/$f.o"
done
cd /mnt/d/v3d_driver/MiniGLV3D/backend/hw
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw ($f.c) ==="
  $GCC $MGLBASE -c "$f.c" -o "$OUT/$f.o"
done
echo "=== MiniGLV3D backend/hw (v3d_debug.c, -DDEBUG) ==="
$GCC $MGLBASE -DDEBUG -c v3d_debug.c -o "$OUT/v3d_debug.o"
cd /mnt/d/v3d_driver/MiniGLV3D/demos
echo "=== MiniGLV3D demos (mglv3d_log_noop.c) ==="
$GCC $MGLBASE -c mglv3d_log_noop.c -o "$OUT/mglv3d_log_noop.o"
echo "=== MiniGLV3D demos (mglv3d_build_version_noop.c) ==="
$GCC $MGLBASE -c mglv3d_build_version_noop.c -o "$OUT/mglv3d_build_version_noop.o"

# ---------------------------------------------------------------------
# LINK main exe only
# ---------------------------------------------------------------------
BOTLIB="be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file be_aas_main \
be_aas_move be_aas_optimize be_aas_reach be_aas_route be_aas_routealt be_aas_sample \
be_ai_char be_ai_chat be_ai_gen be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea \
be_interface l_crc l_libvar l_log l_memory l_precomp l_script l_struct"
CLIENT="cl_avi cl_cgame cl_cin cl_console cl_input cl_keys cl_main cl_net_chan cl_parse \
cl_scrn cl_ui snd_adpcm snd_codec snd_codec_wav snd_dma snd_main snd_mem snd_mix snd_wavelet"
JPEG="jaricom jcapimin jcapistd jcarith jccoefct jccolor jcdctmgr jchuff jcinit jcmainct \
jcmarker jcmaster jcomapi jcparam jcprepct jcsample jctrans jdapimin jdapistd jdarith \
jdatadst jdatasrc jdcoefct jdcolor jddctmgr jdhuff jdinput jdmainct jdmarker jdmaster \
jdmerge jdpostct jdsample jdtrans jerror jfdctflt jfdctfst jfdctint jidctflt jidctfst \
jidctint jmemmgr jmemnobs jquant1 jquant2 jutils"
ZLIB="adler32 crc32 huffman inffast inflate inftrees ioapi puff unzip zutil"
QCOMMON="cm_load cm_patch cm_polylib cm_test cm_trace cmd common cvar files md4 md5 msg \
net_chan net_ip vm vm_interpreted"
RENDERER="tr_animation tr_backend tr_bsp tr_cmds tr_curve tr_flares tr_font tr_image \
tr_image_bmp tr_image_jpg tr_image_pcx tr_image_png tr_image_tga tr_init tr_light tr_main \
tr_marks tr_mesh tr_model tr_noise tr_scene tr_shade tr_shade_calc tr_shader tr_shadows \
tr_sky tr_surface tr_world"
SERVER="sv_bot sv_ccmds sv_client sv_game sv_init sv_main sv_net_chan sv_snapshot sv_world"
AMIGA="amiga_glimp amiga_input amiga_main amiga_mhandler amiga_shared amiga_snd snd_int68k dll"
SHARED="q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8"
MINIGL_SRC="aclip context draw fog glu hclip init matrix others texture vertexarray \
vertexbuffer_min vertexelements viewport"
MINIGL_HW="v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_debug v3d_device v3d_frame \
v3d_hw v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture"
MINIGL_DEMOS="mglv3d_build_version_noop mglv3d_log_noop"

MAINFILES="$BOTLIB $CLIENT $JPEG $ZLIB $QCOMMON $RENDERER $SERVER $AMIGA $SHARED $MINIGL_SRC $MINIGL_HW $MINIGL_DEMOS"
MAINOBJS=""; for f in $MAINFILES; do MAINOBJS="$MAINOBJS $OUT/$f.o"; done

QUAKE3_BUILD_VERSION=gccfreshO3groupA1
echo "=== LINK: quake3-68k-gccfresh-v${QUAKE3_BUILD_VERSION} (main exe only, real -O3 -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops) ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT/quake3-68k-gccfresh-v${QUAKE3_BUILD_VERSION}" \
  $MAINOBJS -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT/quake3-68k-gccfresh-v${QUAKE3_BUILD_VERSION}"

echo "=== main exe -O3 -fno-inline-functions -fno-tree-partial-pre -fno-split-paths -fno-unswitch-loops build complete (fresh WSL2-built GCC 6.5.0b) -- deploy alongside the EXISTING cgame68k-gccfresh.dll/qagame68k-gccfresh.dll/ui68k-vgccfreshshowcase1.dll from the O3 showcase build, DLLs unchanged ==="
