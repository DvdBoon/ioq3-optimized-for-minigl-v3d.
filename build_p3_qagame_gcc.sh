#!/bin/bash
# ioq3 GCC port -- Phase 3c: qagame module (qagame68k.dll), compile-only.
# g_rankings.c stays excluded (not in makefile.68k_vbcc's own OBJQAGAME
# list -- see the grank_status_t finding from Phase 3a).
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

ROOT=/d/v3d_driver/ioq3-master
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\qagame'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc/qagame
rm -rf "$OUT"
mkdir -p "$OUT"

CFLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

cd "$ROOT/code/amiga"
echo "=== amiga (amiga_game.c) ==="
$GCC $CFLAGS -c amiga_game.c -o "$OUT_WIN\amiga_game.o"

cd "$ROOT/code/game"
for f in g_main ai_chat ai_cmd ai_dmnet ai_dmq3 ai_main ai_team ai_vcmd \
         bg_misc bg_pmove bg_slidemove g_active g_arenas g_bot g_client \
         g_cmds g_combat g_items g_mem g_misc g_missile g_mover g_session \
         g_spawn g_svcmds g_syscalls g_target g_team g_trigger g_utils \
         g_weapon; do
  echo "=== game ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/qcommon"
for f in q_math q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 \
         q_shared7 q_shared8; do
  echo "=== qcommon ($f.c) [qagame-local copy] ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

cd "$ROOT/code/amiga/dll"
echo "=== amiga/dll (dll.c, dllimport.c, dllstartup.c) [loaded module -- all three] ==="
for f in dll dllimport dllstartup; do
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 3c (qagame) compile-only pass complete, no errors ==="
