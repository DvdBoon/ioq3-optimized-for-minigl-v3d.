#!/bin/bash
# ioq3-on-MiniGLV3D GCC showcase build: all four targets (main executable
# + cgame68k.dll + qagame68k.dll + ui68k.dll), -O3. Combines the p1-p5
# phase scripts' verified-current file lists/flags into one script
# (same pattern as glquake/quake2's own showcase scripts), with ONE
# change from those phase scripts: -O0 -> -O3.
#
# -O3 is UNVERIFIED for ioq3 as of 2026-08-22 -- every fix this session
# (double-RenderScene hang, menu banner crop, viewport register
# re-emission) was hardware-tested at -O0, the standing rule adopted
# after real GCC -O2/-O3 miscompiles were found and fixed here
# (RemoveLink, R_SetupGL -- see project_minigl_v3d_gcc_update_render_
# regression / project_minigl_v3d_glquake_newgame_guru_gcc_vbcc memory).
# User explicitly chose -O3 "verify fresh first" over shipping -O0 --
# this script is that fresh build. MUST be hardware-tested (start menu,
# no hang, banner not cropped, in-game render) before treating this as
# a real showcase; do not skip that step just because it compiles clean.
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

OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3_showcase
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3_showcase'
CGOUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3_showcase/cgame
CGOUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3_showcase\cgame'
QAOUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3_showcase/qagame
QAOUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3_showcase\qagame'
UIOUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3_showcase/q3_ui
UIOUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3_showcase\q3_ui'
BUILDOUT_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p "$OUT" "$CGOUT" "$QAOUT" "$UIOUT" /d/v3d_driver/ioq3-master/build_output

CFLAGS="-std=c99 -O3 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

# ROOT-CAUSED, 2026-08-25 (upgraded from a broader -O2 pin): the real
# GCC 6.5.0b -O3 codegen bug in BotLoadCharacterFromFile (be_ai_char_
# p1b1.c) -- confirmed hardware-bisected down to ONE specific pass,
# -fgcse-after-reload (a post-register-allocation redundancy pass; this
# function's heavy cross-call register caching -- &token/source/ch plus
# 6+ cached function pointers live across dozens of calls -- is exactly
# the shape of code that pass has a real history of miscompiling in
# other GCC versions too). Full real -O3 with just this one pass
# disabled is hardware-confirmed correct -- keeps every other -O3
# optimization for this function, unlike the broader -O2 pin this
# replaces. See project_minigl_v3d_ioq3_o3_bots_missing memory. If a
# freshly-built GCC 6.5.0b (bebbo/amiga-gcc, amiga6 branch) ever
# reproduces this same bug, add -fno-gcse-after-reload to glquake's and
# Quake2's -O3 build scripts too (and any future -O3 script) as a
# preventive measure -- this looks like a general GCC 6.5.0b/m68k-
# backend bug, not something specific to this one function.
O0FLAGS="-std=c99 -O3 -mcpu=68020 -m68881 -mcrt=clib2 -fno-gcse-after-reload \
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
  echo "=== server ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/botlib"
for f in be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file \
         be_aas_main be_aas_move be_aas_optimize be_aas_reach be_aas_route \
         be_aas_routealt be_aas_sample be_ai_char_p1a be_ai_char_p1b2 \
         be_ai_char_p2 be_ai_chat be_ai_gen be_ai_goal be_ai_move be_ai_weap \
         be_ai_weight be_ea be_interface l_crc l_libvar l_log l_memory \
         l_precomp l_script l_struct; do
  echo "=== botlib ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done
for f in be_ai_char_p1b1; do
  echo "=== botlib ($f.c) [real -O3 minus -fno-gcse-after-reload, confirmed fix] ==="
  $GCC $O0FLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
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

# ---------------------------------------------------------------------
# PHASE 3a: q3_ui module (ui68k.dll) -- own object subdir
# ---------------------------------------------------------------------
UICFLAGS="$CFLAGS"
cd "$ROOT/code/q3_ui"
for f in ui_addbots ui_atoms ui_cdkey ui_cinematics ui_confirm ui_connect \
         ui_controls2 ui_credits ui_demo2 ui_display ui_gameinfo ui_ingame \
         ui_loadconfig ui_main ui_menu ui_mfield ui_mods ui_network \
         ui_options ui_playermodel ui_players ui_playersettings \
         ui_preferences ui_qmenu ui_removebots ui_saveconfig ui_serverinfo \
         ui_servers2 ui_setup ui_sound ui_sparena ui_specifyserver \
         ui_specifyleague ui_splevel ui_sppostgame ui_spskill \
         ui_startserver ui_team ui_teamorders ui_video ui_login \
         ui_rankings ui_spreset ui_rankstatus ui_signup; do
  echo "=== q3_ui ($f.c) ==="
  $GCC $UICFLAGS -c "$f.c" -o "$UIOUT_WIN\\$f.o"
done
cd "$ROOT/code/ui"
echo "=== ui (ui_syscalls.c) ==="
$GCC $UICFLAGS -c ui_syscalls.c -o "$UIOUT_WIN\ui_syscalls.o"
cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [q3_ui-local copy] ==="
  $GCC $UICFLAGS -c "$f.c" -o "$UIOUT_WIN\\$f.o"
done
cd "$ROOT/code/game"
echo "=== game (bg_misc.c) [q3_ui-local copy] ==="
$GCC $UICFLAGS -c bg_misc.c -o "$UIOUT_WIN\bg_misc.o"
cd "$ROOT/code/amiga"
echo "=== amiga (amiga_ui.c) ==="
$GCC $UICFLAGS -c amiga_ui.c -o "$UIOUT_WIN\amiga_ui.o"
cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [q3_ui, loaded module] ==="
for f in dll dllimport dllstartup; do
  $GCC $UICFLAGS -c "$f.c" -o "$UIOUT_WIN\\$f.o"
done

# ---------------------------------------------------------------------
# PHASE 3b: cgame module (cgame68k.dll) -- own object subdir
# ---------------------------------------------------------------------
cd "$ROOT/code/cgame"
for f in cg_main cg_consolecmds cg_draw cg_drawtools cg_effects cg_ents \
         cg_event cg_info cg_localents cg_marks cg_players cg_playerstate \
         cg_predict cg_scoreboard cg_servercmds cg_snapshot cg_syscalls \
         cg_view cg_weapons cg_particles; do
  echo "=== cgame ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$CGOUT_WIN\\$f.o"
done
cd "$ROOT/code/game"
for f in bg_lib bg_misc bg_pmove bg_slidemove; do
  echo "=== game ($f.c) [cgame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$CGOUT_WIN\\$f.o"
done
cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [cgame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$CGOUT_WIN\\$f.o"
done
cd "$ROOT/code/ui"
echo "=== ui (ui_shared.c) ==="
$GCC $CFLAGS -c ui_shared.c -o "$CGOUT_WIN\ui_shared.o"
cd "$ROOT/code/amiga"
echo "=== amiga (amiga_cgame.c) ==="
$GCC $CFLAGS -c amiga_cgame.c -o "$CGOUT_WIN\amiga_cgame.o"
cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [cgame, loaded module] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$CGOUT_WIN\\$f.o"
done

# ---------------------------------------------------------------------
# PHASE 3c: qagame module (qagame68k.dll) -- own object subdir
# ---------------------------------------------------------------------
cd "$ROOT/code/amiga"
echo "=== amiga (amiga_game.c) ==="
$GCC $CFLAGS -c amiga_game.c -o "$QAOUT_WIN\amiga_game.o"
cd "$ROOT/code/game"
for f in g_main ai_chat ai_cmd ai_dmnet ai_dmq3 ai_main ai_team ai_vcmd \
         bg_misc bg_pmove bg_slidemove g_active g_arenas g_bot g_client \
         g_cmds g_combat g_items g_mem g_misc g_missile g_mover g_session \
         g_spawn g_svcmds g_syscalls g_target g_team g_trigger g_utils \
         g_weapon; do
  echo "=== game ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$QAOUT_WIN\\$f.o"
done
cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [qagame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$QAOUT_WIN\\$f.o"
done
cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [qagame, loaded module] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$QAOUT_WIN\\$f.o"
done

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
# LINK all four
# ---------------------------------------------------------------------
BOTLIB="be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file be_aas_main \
be_aas_move be_aas_optimize be_aas_reach be_aas_route be_aas_routealt be_aas_sample \
be_ai_char_p1a be_ai_char_p1b1 be_ai_char_p1b2 be_ai_char_p2 be_ai_chat be_ai_gen \
be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea be_interface l_crc l_libvar l_log \
l_memory l_precomp l_script l_struct"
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

QUAKE3_BUILD_VERSION=O3showcase1
echo "=== LINK 1/4: quake3-68k-gcc-v${QUAKE3_BUILD_VERSION} (main) ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}" \
  $MAINOBJS -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}"

CGFILES="cg_main cg_consolecmds cg_draw cg_drawtools cg_effects cg_ents \
cg_event cg_info cg_localents cg_marks cg_players cg_playerstate \
cg_predict cg_scoreboard cg_servercmds cg_snapshot cg_syscalls cg_view \
cg_weapons cg_particles bg_lib bg_misc bg_pmove bg_slidemove q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
ui_shared amiga_cgame dll dllimport dllstartup"
CGOBJS=""; for f in $CGFILES; do CGOBJS="$CGOBJS $CGOUT_WIN\\$f.o"; done
echo "=== LINK 2/4: cgame68k.dll ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\cgame68k.dll" $CGOBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\cgame68k.dll"

QAFILES="amiga_game g_main ai_chat ai_cmd ai_dmnet ai_dmq3 ai_main ai_team \
ai_vcmd bg_misc bg_pmove bg_slidemove g_active g_arenas g_bot g_client \
g_cmds g_combat g_items g_mem g_misc g_missile g_mover g_session g_spawn \
g_svcmds g_syscalls g_target g_team g_trigger g_utils g_weapon q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
dll dllimport dllstartup"
QAOBJS=""; for f in $QAFILES; do QAOBJS="$QAOBJS $QAOUT_WIN\\$f.o"; done
echo "=== LINK 3/4: qagame68k.dll ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\qagame68k.dll" $QAOBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\qagame68k.dll"

UIFILES="ui_addbots ui_atoms ui_cdkey ui_cinematics ui_confirm ui_connect \
ui_controls2 ui_credits ui_demo2 ui_display ui_gameinfo ui_ingame \
ui_loadconfig ui_main ui_menu ui_mfield ui_mods ui_network ui_options \
ui_playermodel ui_players ui_playersettings ui_preferences ui_qmenu \
ui_removebots ui_saveconfig ui_serverinfo ui_servers2 ui_setup ui_sound \
ui_sparena ui_specifyserver ui_specifyleague ui_splevel ui_sppostgame \
ui_spskill ui_startserver ui_team ui_teamorders ui_video ui_login \
ui_rankings ui_spreset ui_rankstatus ui_signup ui_syscalls q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
bg_misc amiga_ui dll dllimport dllstartup"
UIOBJS=""; for f in $UIFILES; do UIOBJS="$UIOBJS $UIOUT_WIN\\$f.o"; done
UI_BUILD_VERSION=O3showcase1
echo "=== LINK 4/4: ui68k-v${UI_BUILD_VERSION}.dll ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\ui68k-v${UI_BUILD_VERSION}.dll" $UIOBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\ui68k-v${UI_BUILD_VERSION}.dll (rename to ui68k.dll when deploying)"

echo "=== all four build+link steps complete ==="
