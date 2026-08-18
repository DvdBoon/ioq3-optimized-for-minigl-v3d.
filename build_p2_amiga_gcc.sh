#!/bin/bash
# ioq3 GCC port -- Phase 2: code/amiga/*.c platform glue, compile-only.
# The 6 confirmed-live files (amiga_qgl.c and amiga_syscon.c are dead --
# see the approved plan). dll.h is picked up via #include "dll.h" (quoted,
# resolves relative to code/amiga/ first) -- the top-level, GCC-safe copy,
# not the nested code/amiga/dll/dll.h one, with no extra -I needed.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
AS=/d/amiga-gcc/bin/m68k-amigaos-as

SRC=/d/v3d_driver/ioq3-master/code/amiga
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
SRC_WIN='D:\v3d_driver\ioq3-master\code\amiga'
GLINC='D:\v3d_driver\MiniGLV3D\gl\include'
BACKENDINC='D:\v3d_driver\MiniGLV3D\backend\include'
mkdir -p "$OUT"

CFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"
MGLINC="-I$GLINC -I$BACKENDINC"

cd "$SRC"
for f in amiga_main amiga_input amiga_mhandler amiga_snd amiga_glimp amiga_shared; do
  echo "=== amiga ($f.c) ==="
  $GCC $CFLAGS $MGLINC -c "$f.c" -o "$OUT_WIN\\$f.o"
done

# Paula audio interrupt handler (amiga_snd.c's AudioIntCode) -- byte-
# identical copy of glquake's own byte-verified GAS port, assembled the
# same way glquake's own GCC build scripts do (see e.g.
# quake2's sibling snd_int68k -- .s source name differs from the .o it
# produces since the symbol AudioIntCode is what matters, not the file
# name).
echo "=== amiga asm (GAS): snd_int68k_gas.s ==="
$AS -m68020 -m68881 "$SRC_WIN\snd_int68k_gas.s" -o "$OUT_WIN\snd_int68k.o"

echo "=== Phase 2 (amiga platform glue) compile-only pass complete, no errors ==="
