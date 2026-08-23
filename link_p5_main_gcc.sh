#!/bin/bash
# ioq3 GCC port -- Phase 5: link the main executable only. cgame68k.dll/
# qagame68k.dll/ui68k.dll are separate loaded modules (link_p5_cgame_gcc.sh
# etc.) -- Sys_LoadDll (amiga_main.c) loads them at runtime via dll.c's
# real AmigaOS process-spawning IPC mechanism, matching Quake2's own
# proven architecture in this project.
#
# LIBS: -lm881 -lm -lc -lamiga, matching quake2/link_main_only.sh's own
# main-executable precedent (see that script's header comment for why
# -lc must come after -lm881/-lm -- libm881 ships its own correct
# stdio_vfprintf that must win over libc's buggy %f-always-empty one).
# No -lsdl/-lvorbis*/-logg -- this port uses native Intuition/CyberGraphX,
# not SDL. No --allow-multiple-definition pre-emptively.
#
# CHANGED (2026-08-21): explicit FILES= list, matching the other 3 link
# scripts' style, instead of a *.o glob over the shared object directory.
# The glob is exactly what let a real gap go unnoticed for a long time --
# dll.c was never compiled by ANY script (build_p2_amiga_gcc.sh has no
# such step in its entire git history) yet main linked successfully v1
# through v46, because a hand-compiled dll.o just sat in the shared
# directory and got silently swept in by the glob every time. Fixed for
# real by adding dll.c's compile step to build_p2_amiga_gcc.sh -- this
# explicit list is the other half of that fix: every object main actually
# needs is now named on the page, so a future gap can't hide the same way
# again. List derived from the real, currently-working object directory
# (194 files, confirmed identical count to the last successful glob-based
# link) -- see project_minigl_v3d_ioq3_dll_o_gap memory for the full
# investigation.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
BUILDOUT_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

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

FILES="$BOTLIB $CLIENT $JPEG $ZLIB $QCOMMON $RENDERER $SERVER $AMIGA $SHARED $MINIGL_SRC $MINIGL_HW $MINIGL_DEMOS"
OBJS=""; for f in $FILES; do OBJS="$OBJS $OUT_WIN\\$f.o"; done
NUMFILES=$(echo $FILES | wc -w)
echo "total objects to link: $NUMFILES"

# Build number matches QUAKE3_BUILD_VERSION (code/amiga/amiga_glimp.c's
# GLimp_Init) -- bump both together on every rebuild, same permanent
# convention as glquake_gcc_O3_m881_v89 / ref_gl_v135_showcase.dll.
QUAKE3_BUILD_VERSION=114

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}" \
  $OBJS \
  -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}"
