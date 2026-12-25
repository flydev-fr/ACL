#!/bin/bash
set -e
FPCROOT=${FPCROOT:-$HOME/fpc331}
LAZ=${LAZARUSDIR:-$FPCROOT/lazarus}
CROSS=${FPCCROSS:-$FPCROOT/cross-win64}
LCLOUT=${LCLWIN64_OUT:-$HOME/lcl-win64-units}
PPC=$CROSS/lib/fpc/3.3.1/ppcrossx64
if [ -f "$LCLOUT/done" ]; then
  exit 0
fi
mkdir -p "$LCLOUT"
OPT="-n -Twin64 -Px86_64 -MObjFPC -Scghi -O1 -g -gl -l -vewn -vm6060,6058,5024,5023,5026,5027,5028,3018,4046,4055,4056,4079,4080,4081,4082"
RTL=$(for d in "$CROSS"/lib/fpc/3.3.1/units/x86_64-win64/*/; do case "$d" in */fv/) ;; *) printf -- "-Fu%s " "$d" ;; esac; done)
cd "$LAZ/packager/registration"
"$PPC" $OPT $RTL -FU"$LCLOUT" fcllaz.pas
cd "$LAZ/components/lazutils"
"$PPC" $OPT $RTL -Fu"$LCLOUT" -FU"$LCLOUT" lazutils.pas
cd "$LAZ/components/freetype"
"$PPC" $OPT $RTL -Fu"$LCLOUT" -FU"$LCLOUT" freetypelaz.pas
cd "$LAZ/lcl"
"$PPC" $OPT $RTL -Fiinclude -Fuforms -Fuwidgetset -Fu"$LCLOUT" -FU"$LCLOUT" alllclunits.pp
touch "$LCLOUT/done"
echo "built $LCLOUT"
