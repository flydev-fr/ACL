#!/bin/bash
set -e
GTK4=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$GTK4")
FPCROOT=${FPCROOT:-$HOME/fpc331}
CROSS=${FPCCROSS:-$FPCROOT/cross-win64}
LCLOUT=${LCLWIN64_OUT:-$HOME/lcl-win64-units}
OUT=${ACLGTK4_OUT:-$HOME/acl-gtk4-win64-build}
PROGRAM=${1:-acltest}
bash "$GTK4/lcl/lclbase-win64.sh"
mkdir -p "$OUT/src/Base" "$OUT/src/Visual" "$OUT/src/lcl" "$OUT/src/Demo" "$OUT/units" "$OUT/bin"
cp -u "$ROOT"/ACL.Config.inc "$OUT/src/"
cp -u "$ROOT"/Base/*.pas "$ROOT"/Base/*.inc "$OUT/src/Base/"
cp -u "$ROOT"/Visual/*.pas "$ROOT"/Visual/*.inc "$ROOT"/Visual/*.res "$OUT/src/Visual/"
cp -u "$GTK4"/lcl/*.pas "$GTK4"/lcl/*.pp "$GTK4"/bindings/gtk4.pas "$OUT/src/lcl/"
cp -u "$GTK4"/acl-test/*.lpr "$OUT/src/"
cp -u "$ROOT"/Demo/*.pas "$ROOT"/Demo/*.dpr "$OUT/src/Demo/"
(cd "$ROOT/Demo" && "$FPCROOT/fpc/bin/fpcres" ACLDemo.icon.rc -o "$OUT/src/Demo/ACLDemo.icon.res" -of res)
rm -f "$OUT"/units/ACL.* "$OUT"/units/Demo.*
cd "$OUT/src"
case "$PROGRAM" in
  acltest) MAIN=acltest.lpr ;;
  demo) MAIN=Demo/ACLDemo.dpr ;;
  *) MAIN=$PROGRAM ;;
esac
RTL=$(for d in "$CROSS"/lib/fpc/3.3.1/units/x86_64-win64/*/; do case "$d" in */fv/) ;; *) printf -- "-Fu%s " "$d" ;; esac; done)
"$CROSS/lib/fpc/3.3.1/ppcrossx64" -n -Twin64 -Px86_64 -MDelphi -Scghi -Cg ${ACLGTK4_LEVEL:--O1} ${ACLGTK4_DEBUG--g -gl} -l -vewn -vm6060,6018,5026,5024,5023,3018 \
  -Mfunctionreferences -Manonymousfunctions -FcUTF8 -dLCL -dLCLGtk4 $ACLGTK4_OPT \
  -Fi"$OUT/src" -Fu"$OUT/src/lcl" -Fu"$OUT/src/Base" -Fu"$OUT/src/Visual" -Fu"$OUT/src/Demo" \
  $RTL -Fu"$LCLOUT" \
  -FU"$OUT/units" -FE"$OUT/bin" "$MAIN"
if [ "$PROGRAM" = demo ]; then
  mkdir -p "$OUT/bin/Shaders/luma"
  cp -u "$ROOT"/Demo/Shaders/luma/*.glsl "$OUT/bin/Shaders/luma/"
fi
echo "built $OUT/bin"
