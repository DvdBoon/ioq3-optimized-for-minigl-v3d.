#!/bin/bash
# ioq3 GCC port -- Phase 5: link cgame68k.dll (loaded module).
# LIBS match Quake2's own loaded-module precedent: -lm881 -lm -lamiga.
set -e
export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\cgame'
OUTDIR_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

FILES="cg_main cg_consolecmds cg_draw cg_drawtools cg_effects cg_ents \
cg_event cg_info cg_localents cg_marks cg_players cg_playerstate \
cg_predict cg_scoreboard cg_servercmds cg_snapshot cg_syscalls cg_view \
cg_weapons cg_particles bg_lib bg_misc bg_pmove bg_slidemove q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
ui_shared amiga_cgame dll dllimport dllstartup"
OBJS=""; for f in $FILES; do OBJS="$OBJS $OUT_WIN\\$f.o"; done

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$OUTDIR_WIN\cgame68k.dll" $OBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $OUTDIR_WIN\cgame68k.dll"
