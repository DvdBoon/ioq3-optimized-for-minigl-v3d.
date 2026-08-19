#!/bin/bash
# ioq3 GCC port -- Phase 5: link the main executable only. cgame68k.dll/
# qagame68k.dll/ui68k.dll are separate loaded modules (link_p5_cgame_gcc.sh
# etc.) -- Sys_LoadDll (amiga_main.c) loads them at runtime via dll.c's
# real AmigaOS process-spawning IPC mechanism, matching Quake2's own
# proven architecture in this project.
#
# LIBS: -lm881 -lm -lc -lamiga, matching quake2/link_main_only.sh's own
# main-executable precedent (see that script's header comment for why
# -lc must come after -lm881/-lm -- libm881 ships its own correct
# stdio_vfprintf that must win over libc's buggy %f-always-empty one).
# No -lsdl/-lvorbis*/-logg -- this port uses native Intuition/CyberGraphX,
# not SDL. No --allow-multiple-definition pre-emptively.
set -e

export PATH="/d/amiga-gcc/bin:$PATH"
GCC=/d/amiga-gcc/bin/m68k-amigaos-gcc
LIBM020='D:\amiga-gcc\m68k-amigaos\clib2\lib\libm020'
OUT_WIN='D:\v3d_driver\ioq3-master\ioquake3_objs_68k_gcc'
OUT=/d/v3d_driver/ioq3-master/ioquake3_objs_68k_gcc
BUILDOUT_WIN='D:\v3d_driver\ioq3-master\build_output'
mkdir -p /d/v3d_driver/ioq3-master/build_output

# Glob expansion is bash-native (POSIX paths) but every file argument
# passed to this gcc.exe must be a real Windows path (confirmed: it is
# not MSYS-path-aware). Convert each expanded path after globbing.
ALLOBJS_POSIX=( "$OUT"/*.o )
ALLOBJS_WIN=()
for f in "${ALLOBJS_POSIX[@]}"; do
  ALLOBJS_WIN+=( "$(echo "$f" | sed 's#^/d/#D:\\#; s#/#\\#g')" )
done
echo "total objects to link: ${#ALLOBJS_WIN[@]}"

# Build number matches QUAKE3_BUILD_VERSION (code/amiga/amiga_glimp.c's
# GLimp_Init) -- bump both together on every rebuild, same permanent
# convention as glquake_gcc_O3_m881_v89 / ref_gl_v135_showcase.dll.
QUAKE3_BUILD_VERSION=22

$GCC -mcpu=68020 -m68881 -mcrt=clib2 -o "$BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}" \
  "${ALLOBJS_WIN[@]}" \
  -L"$LIBM020" -lm881 -lm -lc -lnet -lamiga
echo "LINK exit=$? -- output: $BUILDOUT_WIN\quake3-68k-gcc-v${QUAKE3_BUILD_VERSION}"
