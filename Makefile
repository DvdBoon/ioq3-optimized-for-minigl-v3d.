# ioq3 for AmigaOS 68k as a minigl.library client: the main executable and
# the three game DLLs. GNU make and the m68k-amigaos-gcc toolchain (Bebbo),
# on Linux, macOS, Windows (MSYS2) or WSL alike:
#   make                           inside the v3d_driver tree
#   make MINIGL_SDK=/path/to/SDK   against the MiniGL SDK
# Binaries go to build_output_lib/, objects to ioquake3_objs_68k_minigllib/.

CROSS ?= m68k-amigaos-
ifeq ($(origin CC),default)
CC := $(CROSS)gcc
endif
ifeq ($(origin AS),default)
AS := $(CROSS)as
endif

ifdef MINIGL_SDK
MGL_INCDIRS := $(MINIGL_SDK)/minigl-shared-library/include $(MINIGL_SDK)/backend/include
MGL_LIBDIR  := $(MINIGL_SDK)/lib
else
MGL_INCDIRS := ../minigl-shared-library/include ../MiniGLV3D/gl/include ../MiniGLV3D/backend/include
MGL_LIBDIR  := ../minigl-shared-library/lib
endif
# client-facing headers FIRST: they are what a library client compiles against
MGLINC := $(foreach d,$(MGL_INCDIRS),-I$(abspath $(d))) -I$(CURDIR)/code/amiga
LIBM020 ?= $(patsubst %/,%,$(dir $(shell $(CC) -mcrt=clib2 -mcpu=68020 -print-file-name=libc.a)))

OBJDIR   ?= ioquake3_objs_68k_minigllib
BUILDOUT ?= build_output_lib
O := $(abspath $(OBJDIR))
B := $(abspath $(BUILDOUT))

DEFS := -DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED -DUSE_MINIGL_LIBRARY
Q3CFLAGS := -std=c99 -O2 -finline-functions -mcpu=68020 -m68881 -mcrt=clib2 \
	-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin $(DEFS)
# be_ai_char.c at -O0: bots spawn only at -O0 with this toolchain (hardware-bisected)
Q3O0FLAGS := -std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
	-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin $(DEFS)
STUBFLAGS := -std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 \
	-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin -finline-functions $(MGLINC)
LDFLAGS68K := -mcpu=68020 -m68881 -mcrt=clib2

Q3VER := $(shell sed -n 's/^.define QUAKE3_BUILD_VERSION[ 	]*\([0-9][0-9]*\).*/\1/p' code/amiga/amiga_glimp.c)
ifeq ($(Q3VER),)
$(error could not read QUAKE3_BUILD_VERSION from code/amiga/amiga_glimp.c)
endif
UI_BUILD_VERSION := 198

QSHARED := q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8
DLLGLUE := dll dllimport dllstartup

# Each source is compiled from its own directory, so __FILE__ reads as in
# every earlier build. $(1) object dir, $(2) source dir, $(3) names, $(4) flags
define compile
$(addprefix $(1)/,$(addsuffix .o,$(3))): $(1)/%.o: $(2)/%.c | $(1)
	cd $(2) && $$(CC) $(4) -c $$*.c -o $$@
endef

# ---- main executable ----
ZLIB_C    := adler32 crc32 inffast inflate inftrees zutil
JPEG_C    := jaricom jcapimin jcapistd jcarith jccoefct jccolor jcdctmgr jchuff \
	jcinit jcmainct jcmarker jcmaster jcomapi jcparam jcprepct jcsample \
	jctrans jdapimin jdapistd jdarith jdatadst jdatasrc jdcoefct jdcolor \
	jddctmgr jdhuff jdinput jdmainct jdmarker jdmaster jdmerge jdpostct \
	jdsample jdtrans jerror jfdctflt jfdctfst jfdctint jidctflt jidctfst \
	jidctint jmemmgr jmemnobs jquant1 jquant2 jutils
QCOMMON_C := cm_load cm_patch cm_polylib cm_test cm_trace cmd common cvar \
	files huffman md4 msg net_chan net_ip $(QSHARED) md5 puff \
	unzip ioapi vm vm_interpreted
SERVER_C  := sv_bot sv_ccmds sv_client sv_game sv_init sv_main sv_net_chan \
	sv_snapshot sv_world
BOTLIB_C  := be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file \
	be_aas_main be_aas_move be_aas_optimize be_aas_reach be_aas_route \
	be_aas_routealt be_aas_sample be_ai_chat be_ai_gen \
	be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea be_interface \
	l_crc l_libvar l_log l_memory l_precomp l_script l_struct
RENDER_C  := tr_animation tr_backend tr_bsp tr_cmds tr_curve tr_flares tr_font \
	tr_image tr_init tr_light tr_main tr_marks tr_mesh tr_model \
	tr_noise tr_scene tr_shade tr_shade_calc tr_shader tr_shadows \
	tr_sky tr_surface tr_world tr_image_bmp tr_image_tga tr_image_jpg \
	tr_image_png tr_image_pcx
CLIENT_C  := cl_cgame cl_cin cl_console cl_input cl_keys cl_main cl_net_chan \
	cl_parse cl_scrn cl_ui cl_avi snd_adpcm snd_dma snd_mem snd_mix \
	snd_wavelet snd_main snd_codec snd_codec_wav
AMIGA_C   := amiga_main amiga_input amiga_mhandler amiga_snd amiga_snd_ahi amiga_glimp amiga_shared

$(eval $(call compile,$(O),code/zlib,$(ZLIB_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/jpeg-8c,$(JPEG_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/qcommon,$(QCOMMON_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/server,$(SERVER_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/botlib,$(BOTLIB_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/botlib,be_ai_char,$(Q3O0FLAGS)))
$(eval $(call compile,$(O),code/renderer,$(RENDER_C),$(Q3CFLAGS) $(MGLINC)))
$(eval $(call compile,$(O),code/client,$(CLIENT_C),$(Q3CFLAGS)))
$(eval $(call compile,$(O),code/amiga,$(AMIGA_C),$(Q3CFLAGS) $(MGLINC)))
$(eval $(call compile,$(O),code/amiga,mglv3d_stubs,$(STUBFLAGS)))

$(O)/snd_int68k.o: code/amiga/snd_int68k_gas.s | $(O)
	$(AS) -m68020 -m68881 $(CURDIR)/$< -o $@
# the loader side of the DLL glue, compiled by its full path as before
$(O)/dll.o: code/amiga/dll/dll.c | $(O)
	cd code/amiga && $(CC) $(Q3CFLAGS) $(MGLINC) -c $(CURDIR)/$< -o $@

MAIN_LINK := be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file be_aas_main \
	be_aas_move be_aas_optimize be_aas_reach be_aas_route be_aas_routealt be_aas_sample \
	be_ai_char be_ai_chat be_ai_gen be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea \
	be_interface l_crc l_libvar l_log l_memory l_precomp l_script l_struct \
	cl_avi cl_cgame cl_cin cl_console cl_input cl_keys cl_main cl_net_chan cl_parse \
	cl_scrn cl_ui snd_adpcm snd_codec snd_codec_wav snd_dma snd_main snd_mem snd_mix snd_wavelet \
	$(JPEG_C) \
	adler32 crc32 huffman inffast inflate inftrees ioapi puff unzip zutil \
	cm_load cm_patch cm_polylib cm_test cm_trace cmd common cvar files md4 md5 msg \
	net_chan net_ip vm vm_interpreted \
	tr_animation tr_backend tr_bsp tr_cmds tr_curve tr_flares tr_font tr_image \
	tr_image_bmp tr_image_jpg tr_image_pcx tr_image_png tr_image_tga tr_init tr_light tr_main \
	tr_marks tr_mesh tr_model tr_noise tr_scene tr_shade tr_shade_calc tr_shader tr_shadows \
	tr_sky tr_surface tr_world \
	$(SERVER_C) \
	amiga_glimp amiga_input amiga_main amiga_mhandler amiga_shared amiga_snd amiga_snd_ahi snd_int68k dll \
	$(QSHARED) mglv3d_stubs
MAIN_OBJS := $(addprefix $(O)/,$(addsuffix .o,$(MAIN_LINK)))
MAIN := $(B)/quake3-68k-minigllib-v$(Q3VER)

# ---- ui68k.dll (q3_ui) ----
U := $(O)/q3_ui
UI_C := ui_addbots ui_atoms ui_cdkey ui_cinematics ui_confirm ui_connect \
	ui_controls2 ui_credits ui_demo2 ui_display ui_gameinfo ui_ingame \
	ui_loadconfig ui_main ui_menu ui_mfield ui_mods ui_network ui_options \
	ui_playermodel ui_players ui_playersettings ui_preferences ui_qmenu \
	ui_removebots ui_saveconfig ui_serverinfo ui_servers2 ui_setup ui_sound \
	ui_sparena ui_specifyserver ui_specifyleague ui_splevel ui_sppostgame \
	ui_spskill ui_startserver ui_team ui_teamorders ui_video ui_login \
	ui_rankings ui_spreset ui_rankstatus ui_signup
$(eval $(call compile,$(U),code/q3_ui,$(UI_C),$(Q3CFLAGS)))
$(eval $(call compile,$(U),code/ui,ui_syscalls,$(Q3CFLAGS)))
$(eval $(call compile,$(U),code/qcommon,$(QSHARED),$(Q3CFLAGS)))
$(eval $(call compile,$(U),code/game,bg_misc,$(Q3CFLAGS)))
$(eval $(call compile,$(U),code/amiga,amiga_ui,$(Q3CFLAGS)))
$(eval $(call compile,$(U),code/amiga/dll,$(DLLGLUE),$(Q3CFLAGS)))
UI_OBJS := $(addprefix $(U)/,$(addsuffix .o,$(UI_C) ui_syscalls $(QSHARED) bg_misc amiga_ui $(DLLGLUE)))
UI_DLL := $(B)/ui68k-v$(UI_BUILD_VERSION).dll

# ---- cgame68k.dll ----
C := $(O)/cgame
CG_C := cg_main cg_consolecmds cg_draw cg_drawtools cg_effects cg_ents \
	cg_event cg_info cg_localents cg_marks cg_players cg_playerstate \
	cg_predict cg_scoreboard cg_servercmds cg_snapshot cg_syscalls \
	cg_view cg_weapons cg_particles
$(eval $(call compile,$(C),code/cgame,$(CG_C),$(Q3CFLAGS)))
$(eval $(call compile,$(C),code/game,bg_lib bg_misc bg_pmove bg_slidemove,$(Q3CFLAGS)))
$(eval $(call compile,$(C),code/qcommon,$(QSHARED),$(Q3CFLAGS)))
$(eval $(call compile,$(C),code/ui,ui_shared,$(Q3CFLAGS)))
$(eval $(call compile,$(C),code/amiga,amiga_cgame,$(Q3CFLAGS)))
$(eval $(call compile,$(C),code/amiga/dll,$(DLLGLUE),$(Q3CFLAGS)))
CG_OBJS := $(addprefix $(C)/,$(addsuffix .o,$(CG_C) bg_lib bg_misc bg_pmove bg_slidemove \
	$(QSHARED) ui_shared amiga_cgame $(DLLGLUE)))
CG_DLL := $(B)/cgame68k.dll

# ---- qagame68k.dll ----
Q := $(O)/qagame
QA_C := g_main ai_chat ai_cmd ai_dmnet ai_dmq3 ai_main ai_team ai_vcmd \
	bg_misc bg_pmove bg_slidemove g_active g_arenas g_bot g_client \
	g_cmds g_combat g_items g_mem g_misc g_missile g_mover g_session \
	g_spawn g_svcmds g_syscalls g_target g_team g_trigger g_utils g_weapon
$(eval $(call compile,$(Q),code/amiga,amiga_game,$(Q3CFLAGS)))
$(eval $(call compile,$(Q),code/game,$(QA_C),$(Q3CFLAGS)))
$(eval $(call compile,$(Q),code/qcommon,$(QSHARED),$(Q3CFLAGS)))
$(eval $(call compile,$(Q),code/amiga/dll,$(DLLGLUE),$(Q3CFLAGS)))
QA_OBJS := $(addprefix $(Q)/,$(addsuffix .o,amiga_game $(QA_C) $(QSHARED) $(DLLGLUE)))
QA_DLL := $(B)/qagame68k.dll

# ---- links ----
.PHONY: all main ui cgame qagame clean
all: main cgame qagame ui
main: $(MAIN)
ui: $(UI_DLL)
cgame: $(CG_DLL)
qagame: $(QA_DLL)

$(MAIN): $(MAIN_OBJS) | $(B)
	$(CC) $(LDFLAGS68K) -o $@ $(MAIN_OBJS) -L$(abspath $(MGL_LIBDIR)) -lminigl -L$(LIBM020) -lm881 -lm -lc -lamiga
$(CG_DLL): $(CG_OBJS) | $(B)
	$(CC) $(LDFLAGS68K) -o $@ $(CG_OBJS) -L$(LIBM020) -lm881 -lm -lamiga
$(QA_DLL): $(QA_OBJS) | $(B)
	$(CC) $(LDFLAGS68K) -o $@ $(QA_OBJS) -L$(LIBM020) -lm881 -lm -lamiga
# deploy as ui68k.dll
$(UI_DLL): $(UI_OBJS) | $(B)
	$(CC) $(LDFLAGS68K) -o $@ $(UI_OBJS) -L$(LIBM020) -lm881 -lm -lamiga

$(O) $(U) $(C) $(Q) $(B):
	mkdir -p $@

# objects only: the binaries carry their build number and stay
clean:
	rm -f $(MAIN_OBJS) $(UI_OBJS) $(CG_OBJS) $(QA_OBJS)
