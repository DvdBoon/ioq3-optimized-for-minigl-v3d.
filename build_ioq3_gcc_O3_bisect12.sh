#!/bin/bash
# ioq3-on-MiniGLV3D GCC -O3 BISECTION build 12, for the "-O3 has no SP
# bots, -O0 does" investigation (see project_minigl_v3d_ioq3_o3_bots_
# missing memory). be_ai_char_p1b.c (BotLoadCharacterFromFile,
# BotFindCachedCharacter, BotLoadCachedCharacter) confirmed as the
# culprit (round 11, p1b alone at -O0 reproduced bots; p1a cleared).
# p1b itself has now been split into be_ai_char_p1b1.c
# (BotLoadCharacterFromFile alone, the actual character-file parser)
# and be_ai_char_p1b2.c (BotFindCachedCharacter, BotLoadCachedCharacter
# -- the cache lookup wrappers around it).
#
# This round: p1b1 at real -O0, p1b2 and p1a both at real -O3 (already
# cleared). Isolating the parser itself first -- by far the largest of
# the two remaining pieces and the one that actually does the real
# script-parsing work via l_precomp/l_script.
#
# If bots reappear: BotLoadCharacterFromFile confirmed as the culprit
# function -- narrowing complete, move to deciding a real fix (likely
# splitting this one function's logic further, or finding the specific
# construct GCC -O3 miscompiles inside it). If bots are missing: p1b1
# cleared, next round tests p1b2 alone instead.
#
# -DMGLV3D_TEST_NO_MENU_BACKGROUND REMOVED (2026-08-22): the menu
# background quad now draws unconditionally again. The banner-invisible-
# with-background-enabled bug this flag was originally added to work
# around (2026-08-19) is fixed for real: tr_shade.c's RB_IterateStagesGeneric
# now forces depth test/write off for any RDF_NOWORLDMODEL scene's
# surfaces (banner, connect-screen icons), matching the background
# quad's own depth-inert 2D state -- both draws become pure overdraw-by-
# order instead of relying on depth-buffer semantics. Hardware-confirmed:
# banner and background render together correctly.
#
# A separately reported "intro cinematic skipped entirely" regression
# turned out to be UNRELATED to the background quad -- real cause was
# com_logfile ("logfile" cvar) opening qconsole.log via FS_FOpenFileWrite
# colliding with CIN_PlayCinematic's own FS_FOpenFileRead for the ROQ
# file. Not addressed in this script; a local test-config matter.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
AS=/d/amiga-gcc/bin/m68k-amigaos-as
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'

ROOT=/d/v3d_driver/ioq3-master
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
MGLINC="-I$GLINC -I$BACKENDINC"

OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3_bisect12
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3_bisect12'
BUILDOUT_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p "$OUT" /d/v3d_driver/ioq3-master/build_output

CFLAGS="-std=c99 -O3 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

# Bisection slice: botlib ONLY (main exe), real -O0. Same base flags/
# defines as CFLAGS, only the -O level differs -- keeps this a clean
# single-variable isolation of optimization level, nothing else.
O0FLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

# ---------------------------------------------------------------------
# PHASE 1: main executable's own library components (shared $OUT dir)
# ---------------------------------------------------------------------
cd "$ROOT/code/zlib"
for f in adler32 crc32 inffast inflate inftrees zutil; do
  echo "=== zlib ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/jpeg-8c"
for f in jaricom jcapimin jcapistd jcarith jccoefct jccolor jcdctmgr jchuff \
         jcinit jcmainct jcmarker jcmaster jcomapi jcparam jcprepct jcsample \
         jctrans jdapimin jdapistd jdarith jdatadst jdatasrc jdcoefct jdcolor \
         jddctmgr jdhuff jdinput jdmainct jdmarker jdmaster jdmerge jdpostct \
         jdsample jdtrans jerror jfdctflt jfdctfst jfdctint jidctflt jidctfst \
         jidctint jmemmgr jmemnobs jquant1 jquant2 jutils; do
  echo "=== jpeg-8c ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/qcommon"
for f in cm_load cm_patch cm_polylib cm_test cm_trace cmd common cvar \
         files huffman md4 msg net_chan net_ip q_math \
         q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8 md5 puff \
         unzip ioapi vm vm_interpreted; do
  echo "=== qcommon ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/server"
for f in sv_bot sv_ccmds sv_client sv_game sv_init sv_main sv_net_chan \
         sv_snapshot sv_world; do
  echo "=== server ($f.c) [back to -O3] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/botlib"
for f in be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file \
         be_aas_main be_aas_move; do
  echo "=== botlib ($f.c) [back to -O3, GROUP A1, cleared] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_aas_optimize be_aas_route be_aas_routealt; do
  echo "=== botlib ($f.c) [-O3, GROUP B1, cleared] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_aas_sample be_ai_chat; do
  echo "=== botlib ($f.c) [-O3, GROUP B2, cleared] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_char_p1a; do
  echo "=== botlib ($f.c) [-O3, in-file p1a] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_char_p1b1; do
  echo "=== botlib ($f.c) [BISECT: -O0, in-file p1b1] ==="
  $GCC $O0FLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_char_p1b2; do
  echo "=== botlib ($f.c) [-O3, in-file p1b2] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_char_p2; do
  echo "=== botlib ($f.c) [-O3, in-file p2] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_aas_reach; do
  echo "=== botlib ($f.c) [-O3, cleared] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_gen be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea \
         be_interface l_crc l_libvar l_log l_memory l_precomp l_script \
         l_struct; do
  echo "=== botlib ($f.c) [-O3, HALF B, already cleared] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/renderer"
for f in tr_animation tr_backend tr_bsp tr_cmds tr_curve tr_flares tr_font \
         tr_image tr_init tr_light tr_main tr_marks tr_mesh tr_model \
         tr_noise tr_scene tr_shade tr_shade_calc tr_shader tr_shadows \
         tr_sky tr_surface tr_world tr_image_bmp tr_image_tga tr_image_jpg \
         tr_image_png tr_image_pcx; do
  echo "=== renderer ($f.c) ==="
  $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/client"
for f in cl_cgame cl_cin cl_console cl_input cl_keys cl_main cl_net_chan \
         cl_parse cl_scrn cl_ui cl_avi snd_adpcm snd_dma snd_mem snd_mix \
         snd_wavelet snd_main snd_codec snd_codec_wav; do
  echo "=== client ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

# ---------------------------------------------------------------------
# PHASE 2: code/amiga/*.c platform glue (main executable only)
# ---------------------------------------------------------------------
cd "$ROOT/code/amiga"
for f in amiga_main amiga_input amiga_mhandler amiga_snd amiga_glimp amiga_shared; do
  echo "=== amiga ($f.c) ==="
  $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== amiga asm (GAS): snd_int68k_gas.s ==="
$AS -m68020 -m68881 'D:\v3d_driver\ioq3-master\code\amiga\snd_int68k_gas.s' -o "$OUT_WIN\snd_int68k.o"
echo "=== amiga/dll (dll.c only -- loader side) ==="
$GCC $CFLAGS $MGLINC -c 'D:\v3d_driver\ioq3-master\code\amiga\dll\dll.c' -o "$OUT_WIN\dll.o"

# PHASE 3a/3b/3c (q3_ui, cgame, qagame DLLs) deliberately NOT built here --
# this bisection round only changes the main executable (server+botlib at
# -O0). None of the three DLLs differ from the O3 showcase build at all,
# so reuse the showcase's qagame68k.dll/cgame68k.dll/ui68k.dll unchanged
# rather than recompiling byte-identical objects. Only rebuild a DLL here
# once a later round actually changes something inside it.

# ---------------------------------------------------------------------
# PHASE 4: MiniGLV3D fresh-from-source, main executable only
# ---------------------------------------------------------------------
MGLOPT="-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin"
MGLBASE="-std=c99 -O3 -mcpu=68020 -m68881 -mcrt=clib2 $MGLOPT $MGLINC"

cd /d/v3d_driver/MiniGLV3D/gl/src
for f in aclip context draw fog glu hclip init matrix others texture \
         vertexarray vertexbuffer_min vertexelements viewport; do
  echo "=== MiniGLV3D gl/src ($f.c) ==="
  $GCC $MGLBASE -c "$f.c" -o "$OUT_WIN\\$f.o"
done
cd /d/v3d_driver/MiniGLV3D/backend/hw
for f in v3d_assembler v3d_clbuf v3d_commands v3d_context v3d_device v3d_frame v3d_hw \
         v3d_mem_allocvec v3d_submit v3d_submit_timeout v3d_texture; do
  echo "=== MiniGLV3D backend/hw ($f.c) ==="
  $GCC $MGLBASE -c "$f.c" -o "$OUT_WIN\\$f.o"
done
echo "=== MiniGLV3D backend/hw (v3d_debug.c, -DDEBUG) ==="
$GCC $MGLBASE -DDEBUG -c v3d_debug.c -o "$OUT_WIN\v3d_debug.o"
cd /d/v3d_driver/MiniGLV3D/demos
echo "=== MiniGLV3D demos (mglv3d_log_noop.c) ==="
$GCC $MGLBASE -c mglv3d_log_noop.c -o "$OUT_WIN\mglv3d_log_noop.o"
echo "=== MiniGLV3D demos (mglv3d_build_version_noop.c) ==="
$GCC $MGLBASE -c mglv3d_build_version_noop.c -o "$OUT_WIN\mglv3d_build_version_noop.o"

# ---------------------------------------------------------------------
# LINK main executable only
# ---------------------------------------------------------------------
BOTLIB="be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file be_aas_main \
be_aas_move be_aas_optimize be_aas_reach be_aas_route be_aas_routealt be_aas_sample \
be_ai_char_p1a be_ai_char_p1b1 be_ai_char_p1b2 be_ai_char_p2 be_ai_chat be_ai_gen be_ai_goal \
be_ai_move be_ai_weap \
be_ai_weight be_ea be_interface l_crc l_libvar l_log l_memory l_precomp l_script l_struct"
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
MAINOBJS=""; for f in $MAINFILES; do MAINOBJS="$MAINOBJS $OUT_WIN\\$f.o"; done

QUAKE3_BUILD_VERSION=O3bisect12
echo "=== LINK: quake3-68k-gcc-v${QUAKE3_BUILD_VERSION} (main, bisection target) ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}" \
  $MAINOBJS -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}"
echo "=== main-exe build+link complete -- deploy with the EXISTING showcase's qagame68k.dll/cgame68k.dll/ui68k.dll, unchanged ==="
