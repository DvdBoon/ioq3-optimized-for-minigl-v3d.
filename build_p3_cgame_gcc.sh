#!/bin/bash
# ioq3 GCC port -- Phase 3b: cgame module (cgame68k.dll), compile-only.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

ROOT=/d/v3d_driver/ioq3-master
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\cgame'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc/cgame
rm -rf "$OUT"
mkdir -p "$OUT"

CFLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

cd "$ROOT/code/cgame"
for f in cg_main cg_consolecmds cg_draw cg_drawtools cg_effects cg_ents \
         cg_event cg_info cg_localents cg_marks cg_players cg_playerstate \
         cg_predict cg_scoreboard cg_servercmds cg_snapshot cg_syscalls \
         cg_view cg_weapons cg_particles; do
  echo "=== cgame ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/game"
for f in bg_lib bg_misc bg_pmove bg_slidemove; do
  echo "=== game ($f.c) [cgame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [cgame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/ui"
echo "=== ui (ui_shared.c) ==="
$GCC $CFLAGS -c ui_shared.c -o "$OUT_WIN\ui_shared.o"

cd "$ROOT/code/amiga"
echo "=== amiga (amiga_cgame.c) ==="
$GCC $CFLAGS -c amiga_cgame.c -o "$OUT_WIN\amiga_cgame.o"

cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [loaded module -- all three] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 3b (cgame) compile-only pass complete, no errors ==="
