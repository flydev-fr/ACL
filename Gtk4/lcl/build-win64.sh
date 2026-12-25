#!/bin/bash
set -e
SRC=${1:-$(cd "$(dirname "$0")" && pwd)}
FPCROOT=${FPCROOT:-$HOME/fpc331}
CROSS=${FPCCROSS:-$FPCROOT/cross-win64}
LCLOUT=${LCLWIN64_OUT:-$HOME/lcl-win64-units}
OUT=${LCLGTK4_OUT:-$HOME/lcl-gtk4-win64-build}
bash "$SRC/lclbase-win64.sh"
mkdir -p "$OUT/src" "$OUT/units" "$OUT/bin"
cp -u "$SRC"/*.pas "$SRC"/*.pp "$SRC"/test/*.lpr "$SRC"/../bindings/gtk4.pas "$OUT/src/"
cd "$OUT/src"
RTL=$(for d in "$CROSS"/lib/fpc/3.3.1/units/x86_64-win64/*/; do case "$d" in */fv/) ;; *) printf -- "-Fu%s " "$d" ;; esac; done)
"$CROSS/lib/fpc/3.3.1/ppcrossx64" -n -Twin64 -Px86_64 -MObjFPC -Scghi -O1 -g -gl -l -vewn -dLCL -dLCLGtk4 \
  $RTL \
  -Fu"$LCLOUT" \
  -FU"$OUT/units" -FE"$OUT/bin" lcltest.lpr
echo "built $OUT/bin/lcltest.exe"
