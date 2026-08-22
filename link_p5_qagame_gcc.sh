#!/bin/bash
# ioq3 GCC port -- Phase 5: link qagame68k.dll (loaded module).
# LIBS match Quake2's own loaded-module precedent: -lm881 -lm -lamiga.
set -e
export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc\qagame'
OUTDIR_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

FILES="amiga_game g_main ai_chat ai_cmd ai_dmnet ai_dmq3 ai_main ai_team \
ai_vcmd bg_misc bg_pmove bg_slidemove g_active g_arenas g_bot g_client \
g_cmds g_combat g_items g_mem g_misc g_missile g_mover g_session g_spawn \
g_svcmds g_syscalls g_target g_team g_trigger g_utils g_weapon q_math \
q_shared1 q_shared2 q_shared3 q_shared4 q_shared5 q_shared6 q_shared7 q_shared8 \
dll dllimport dllstartup"
OBJS=""; for f in $FILES; do OBJS="$OBJS $OUT_WIN\\$f.o"; done

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$OUTDIR_WIN\qagame68k.dll" $OBJS -L"$LIBM020" -lm881 -lm -lamiga
echo "LINK exit=$? -- output: $OUTDIR_WIN\qagame68k.dll"
