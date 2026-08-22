#!/bin/bash
# ioq3 GCC port -- Phase 3a: q3_ui module (ui68k.dll), compile-only.
# Own object subdir (not the main exe's) since q_math/q_shared/bg_misc are
# recompiled fresh per target, matching the dll.c fresh-per-target
# convention from the approved plan. dll.c+dllimport.c+dllstartup.c
# (all three, since this is a *loaded* module) compiled fresh here too.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

ROOT=/d/v3d_driver/ioq3-master
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\q3_ui'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc/q3_ui
rm -rf "$OUT"
mkdir -p "$OUT"

CFLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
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
  echo "=== q3_ui ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/ui"
echo "=== ui (ui_syscalls.c) ==="
$GCC $CFLAGS -c ui_syscalls.c -o "$OUT_WIN\ui_syscalls.o"

cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [q3_ui-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/game"
echo "=== game (bg_misc.c) [q3_ui-local copy] ==="
$GCC $CFLAGS -c bg_misc.c -o "$OUT_WIN\bg_misc.o"

cd "$ROOT/code/amiga"
echo "=== amiga (amiga_ui.c) ==="
$GCC $CFLAGS -c amiga_ui.c -o "$OUT_WIN\amiga_ui.o"

cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [loaded module -- all three; only exist nested, dll.h resolves same-directory-first regardless of -I] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 3a (q3_ui) compile-only pass complete, no errors ==="
