#!/bin/bash
# ioq3 GCC port -- Phase 1b: jpeg-8c, compile-only.
# Standard portable libjpeg 8c, self-contained (only quotes its own local
# headers, no cross-directory includes) -- expected near-zero risk, its
# own pass since it's large (44 files) and fully independent of the rest
# of the engine.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc

SRC=/d/v3d_driver/ioq3-master/code/jpeg-8c
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
mkdir -p "$OUT"

CFLAGS="-std=c99 -O2 -mcpu=68020 -m68881 -mcrt=clib2 \
-fno-strict-aliasing -fno-builtin-cos -fno-builtin-sin \
-DAMIGAOS -DNDEBUG -DBOTLIB -DUSE_LOCAL_HEADERS -DDLL -DNO_VM_COMPILED"

cd "$SRC"
for f in jaricom jcapimin jcapistd jcarith jccoefct jccolor jcdctmgr jchuff \
         jcinit jcmainct jcmarker jcmaster jcomapi jcparam jcprepct jcsample \
         jctrans jdapimin jdapistd jdarith jdatadst jdatasrc jdcoefct jdcolor \
         jddctmgr jdhuff jdinput jdmainct jdmarker jdmaster jdmerge jdpostct \
         jdsample jdtrans jerror jfdctflt jfdctfst jfdctint jidctflt jidctfst \
         jidctint jmemmgr jmemnobs jquant1 jquant2 jutils; do
  echo "=== jpeg-8c ($f.c) ==="
  $GCC $CFLAGS -c "$f.c" -o "$OUT_WIN\\$f.o"
done

echo "=== Phase 1b (jpeg-8c) compile-only pass complete, no errors ==="
