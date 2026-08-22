#!/bin/bash
# ioq3 GCC port -- Phase 5: link ui68k.dll (loaded module).
# LIBS match Quake2's own loaded-module precedent (game68k.dll/ref_soft.dll
# in link_three_gcc_O3.sh): -lm881 -lm -lamiga, no -lc (that's reserved
# for the main executable's own printf %f bug workaround -- see
# quake2/link_main_only.sh's header comment; not needed for a pure-logic
# DLL like this one until proven otherwise).
set -e
export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\q3_ui'
OUTDIR_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

FILES="ui_addbots ui_atoms ui_cdkey ui_cinematics ui_confirm ui_connect \
ui_controls2 ui_credits ui_demo2 ui_display ui_gameinfo ui_ingame \
ui_loadconfig ui_main ui_menu ui_mfield ui_mods ui_network ui_options \
ui_playermodel ui_players ui_playersettings ui_preferences ui_qmenu \
ui_removebots ui_saveconfig ui_serverinfo ui_servers2 ui_setup ui_sound \
ui_sparena ui_specifyserver ui_specifyleague ui_splevel ui_sppostgame \
ui_spskill ui_startserver ui_team ui_teamorders ui_video ui_login \
ui_rankings ui_spreset ui_rankstatus ui_signup ui_syscalls q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
bg_misc amiga_ui dll dllimport dllstartup"
OBJS=""; for f in $FILES; do OBJS="$OBJS $OUT_WIN\\$f.o"; done

# Build number -- bump alongside QUAKE3_BUILD_VERSION (amiga_glimp.c /
# link_p5_main_gcc.sh) on every rebuild, same convention. Output is
# named ui68k-vNN.dll; rename to ui68k.dll (the fixed name Sys_LoadDll
# actually loads, via FS_FindVM's own module-name convention) same as
# always done with the main executable.
UI_BUILD_VERSION=73

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$OUTDIR_WIN\ui68k-v${UI_BUILD_VERSION}.dll" $OBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $OUTDIR_WIN\ui68k-v${UI_BUILD_VERSION}.dll"
