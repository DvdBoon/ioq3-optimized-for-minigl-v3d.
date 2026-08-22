#!/bin/bash
# ioq3 GCC port -- Phase 3a, -O3 variant: q3_ui module (ui68k.dll), compile-only.
# Same file list/flags as build_p3_ui_gcc.sh, just -O3 and its own object
# subdir so it never collides with the -O0 objects.
#
# q_shared.c is compiled as 8 separate files (q_shared1.c..q_shared8.c)
# here, not the single q_shared.c -- a real GCC -O3 codegen bug (hardware-
# confirmed via bisection, 2026-08-23) causes a hang when more than ~7 of
# q_shared.c's functions are compiled together in one -O3 translation
# unit. The -O0 build (build_p3_ui_gcc.sh) is unaffected and still uses
# the single q_shared.c.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

ROOT=/d/v3d_driver/ioq3-master
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc_O3\q3_ui'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc_O3/q3_ui
rm -rf "$OUT"
mkdir -p "$OUT"

CFLAGS="-std=c99 -O3 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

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
  echo "=== q3_ui O3 ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/ui"
echo "=== ui O3 (ui_syscalls.c) ==="
$GCC $CFLAGS -c ui_syscalls.c -o "$OUT_WIN\ui_syscalls.o"

cd "$ROOT/code/qcommon"
echo "=== qcommon O3 (q_math.c) [q3_ui-local copy] ==="
$GCC $CFLAGS -c q_math.c -o "$OUT_WIN\q_math.o"
for f in q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8; do
  echo "=== qcommon O3 ($f.c) [q3_ui-local copy, split from q_shared.c] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/game"
echo "=== game O3 (bg_misc.c) [q3_ui-local copy] ==="
$GCC $CFLAGS -c bg_misc.c -o "$OUT_WIN\bg_misc.o"

cd "$ROOT/code/amiga"
echo "=== amiga O3 (amiga_ui.c) ==="
$GCC $CFLAGS -c amiga_ui.c -o "$OUT_WIN\amiga_ui.o"

cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll O3 (dll.c, dllimport.c, dllstartup.c) [loaded module] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 3a (q3_ui, -O3) compile-only pass complete, no errors ==="
