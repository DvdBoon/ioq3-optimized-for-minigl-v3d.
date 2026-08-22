#!/bin/bash
# ioq3 GCC port -- Phase 1d: botlib, compile-only.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

SRC=/d/v3d_driver/ioq3-master/code/botlib
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
mkdir -p "$OUT"

CFLAGS="-std=c99 -O0 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

cd "$SRC"
for f in be_aas_bspq3 be_aas_cluster be_aas_debug be_aas_entity be_aas_file \
         be_aas_main be_aas_move be_aas_optimize be_aas_reach be_aas_route \
         be_aas_routealt be_aas_sample be_ai_char be_ai_chat be_ai_gen \
         be_ai_goal be_ai_move be_ai_weap be_ai_weight be_ea be_interface \
         l_crc l_libvar l_log l_memory l_precomp l_script l_struct; do
  echo "=== botlib ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 1d (botlib) compile-only pass complete, no errors ==="
