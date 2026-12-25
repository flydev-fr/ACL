#!/bin/bash
set -e
SRC=${1:-$(cd "$(dirname "$0")" && pwd)}
FPCROOT=${FPCROOT:-$HOME/fpc331}
LAZ=${LAZARUSDIR:-$FPCROOT/lazarus}
OUT=${LCLGTK4_OUT:-$HOME/lcl-gtk4-build}
export PPC_CONFIG_PATH=$FPCROOT/fpc/etc
mkdir -p "$OUT/src" "$OUT/units" "$OUT/bin"
cp -u "$SRC"/*.pas "$SRC"/*.pp "$SRC"/test/*.lpr "$SRC"/../bindings/gtk4.pas "$OUT/src/"
cd "$OUT/src"
"$FPCROOT/fpc/bin/fpc.sh" -MObjFPC -Scghi -O1 -g -gl -l -vewn -dLCL -dLCLGtk4 \
  -Fu"$LAZ/lcl/units/x86_64-linux" \
  -Fu"$LAZ/components/lazutils/lib/x86_64-linux" \
  -Fu"$LAZ/components/freetype/lib/x86_64-linux" \
  -Fu"$LAZ/packager/units/x86_64-linux" \
  -FU"$OUT/units" -FE"$OUT/bin" lcltest.lpr
echo "built $OUT/bin/lcltest"
