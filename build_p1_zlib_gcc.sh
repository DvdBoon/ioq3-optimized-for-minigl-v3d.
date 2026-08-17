#!/bin/bash
# ioq3 GCC port -- Phase 1a: zlib, compile-only.
# Lowest-risk file set in the whole port (6 files, self-contained, only
# includes "zlib.h" -- no cross-directory includes needed). First real
# exercise of the GCC flag translation from makefile.68k_vbcc's vbcc
# flags (-cpu=68060 -fpu=68060) down to this project's established
# -mcpu=68020 -m68881 baseline, per the approved bring-up plan.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

SRC=/d/v3d_driver/ioq3-master/code/zlib
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
mkdir -p "$OUT"

CFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

cd "$SRC"
for f in adler32 crc32 inffast inflate inftrees zutil; do
  echo "=== zlib ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 1a (zlib) compile-only pass complete, no errors ==="
