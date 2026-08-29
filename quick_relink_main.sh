#!/bin/bash
# Fast iteration helper for main-exe-only changes (bisection checkpoints,
# engine-side logging, etc.) -- recompiles ONLY the given source file(s)
# and relinks ONLY the main executable, reusing every other already-built
# .o in $OUT untouched. Skips cgame68k.dll/qagame68k.dll/ui68k.dll
# entirely, since those don't need rebuilding when the change is confined
# to main-exe-only files (server/, client/, qcommon/, amiga/, etc. --
# never the game/cgame/q3_ui trees, which have their own separate object
# dirs and would need the full script if actually touched).
#
# Usage: bash quick_relink_main.sh <build_version> <relative/path/to/file.c> [more files...]
# Example: bash quick_relink_main.sh 161 server/sv_init.c
set -e

export PATH="$HOME/amiga-gcc-install/bin:$PATH"
GCC=m68k-amigaos-gcc
LIBM020="$HOME/amiga-gcc-install/m68k-amigaos/clib2/lib/libm020"

ROOT=/mnt/d/v3d_driver/ioq3-master
GLINC=/mnt/d/v3d_driver/MiniGLV3D/gl/include
BACKENDINC=/mnt/d/v3d_driver/MiniGLV3D/backend/include
MGLINC="-I$GLINC -I$BACKENDINC"

OUT=/mnt/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gccfresh_showcase
BUILDOUT=/mnt/d/v3d_driver/ioq3-master/build_output

CFLAGS="-std=c99 -O2 -finline-functions -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

QUAKE3_BUILD_VERSION="$1"
shift

for relpath in "$@"; do
	f=$(basename "$relpath" .c)
	dir=$(dirname "$relpath")
	echo "=== recompile ($relpath) ==="
	( cd "$ROOT/code/$dir" && $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT/$f.o" )
done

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
MINIGL_DEMOS="mglv3d_build_version_noop mglv3d_log_ioq3"

MAINFILES="$BOTLIB $CLIENT $JPEG $ZLIB $QCOMMON $RENDERER $SERVER $AMIGA $SHARED $MINIGL_SRC $MINIGL_HW $MINIGL_DEMOS"
MAINOBJS=""; for f in $MAINFILES; do MAINOBJS="$MAINOBJS $OUT/$f.o"; done

echo "=== RELINK: quake3-68k-v${QUAKE3_BUILD_VERSION} (main only) ==="
$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT/quake3-68k-v${QUAKE3_BUILD_VERSION}" \
  $MAINOBJS -L"$LIBM020" -lm881 -lm -lc -lamiga
echo "LINK exit=$? -- output: $BUILDOUT/quake3-68k-v${QUAKE3_BUILD_VERSION}"
