#!/usr/bin/env bash
# POSIX port of the template's no-overlay build. Windows users use build.bat.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p target
export XDG_CACHE_HOME="$PWD/target/cache" XDG_CONFIG_HOME="$PWD/target/config"
mkdir -p "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
python3 tools/build_assets.py
python3 tools/check_colours.py
"${TASS:-64tass}" -C -I src --line-numbers src/main.asm --cbm-prg \
  -l target/ms-pacman.lbl -L target/ms-pacman.lst -o target/ms-pacman
python3 tools/autoboot.py ms-pacman target/autoboot
(
 cd target
 "${C1541:-c1541}" -format 'ms-pacman,01' d81 ms-pacman.d81 -attach ms-pacman.d81 \
  -write autoboot autoboot.c65 -write ms-pacman ms-pacman -write assets/acts acts -list
)
