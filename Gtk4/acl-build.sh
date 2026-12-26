#!/bin/bash
set -e
GTK4=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$GTK4")
FPCROOT=${FPCROOT:-$HOME/fpc331}
LAZ=${LAZARUSDIR:-$FPCROOT/lazarus}
OUT=${ACLGTK4_OUT:-$HOME/acl-gtk4-build}
PROGRAM=${1:-acltest}
export PPC_CONFIG_PATH=$FPCROOT/fpc/etc
mkdir -p "$OUT/src/Base" "$OUT/src/Visual" "$OUT/src/lcl" "$OUT/src/Demo" "$OUT/units" "$OUT/bin"
cp -u "$ROOT"/ACL.Config.inc "$OUT/src/"
cp -u "$ROOT"/Base/*.pas "$ROOT"/Base/*.inc "$OUT/src/Base/"
cp -u "$ROOT"/Visual/*.pas "$ROOT"/Visual/*.inc "$ROOT"/Visual/*.res "$OUT/src/Visual/"
cp -u "$GTK4"/lcl/*.pas "$GTK4"/lcl/*.pp "$GTK4"/bindings/gtk4.pas "$OUT/src/lcl/"
cp -u "$GTK4"/acl-test/*.lpr "$OUT/src/"
cp -u "$ROOT"/Demo/*.pas "$ROOT"/Demo/*.dpr "$OUT/src/Demo/"
rm -f "$OUT"/units/ACL.* "$OUT"/units/Demo.*
cd "$OUT/src"
case "$PROGRAM" in
  acltest) MAIN=acltest.lpr ;;
  demo) MAIN=Demo/ACLDemo.dpr ;;
  *) MAIN=$PROGRAM ;;
esac
"$FPCROOT/fpc/bin/fpc.sh" -MDelphi -Scghi -Cg -O1 -g -gl -l -vewn -vm6060,6018,5026,5024,5023,3018 \
  -Mfunctionreferences -Manonymousfunctions -FcUTF8 -dLCL -dLCLGtk4 \
  -Fi"$OUT/src" -Fu"$OUT/src/lcl" -Fu"$OUT/src/Base" -Fu"$OUT/src/Visual" -Fu"$OUT/src/Demo" \
  -Fu"$LAZ/lcl/units/x86_64-linux" \
  -Fu"$LAZ/components/lazutils/lib/x86_64-linux" \
  -Fu"$LAZ/components/freetype/lib/x86_64-linux" \
  -Fu"$LAZ/packager/units/x86_64-linux" \
  -FU"$OUT/units" -FE"$OUT/bin" "$MAIN"
if [ "$PROGRAM" = demo ]; then
  mkdir -p "$OUT/bin/Shaders/luma"
  cp -u "$ROOT"/Demo/Shaders/luma/*.glsl "$OUT/bin/Shaders/luma/"
fi
echo "built $OUT/bin"
