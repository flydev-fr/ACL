#!/bin/bash
set -e
GTK4=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$GTK4")
MSYS=${MSYS2_UCRT64:-/mnt/c/dev/msys64/ucrt64}
PACMAN=$(dirname "$MSYS")/var/lib/pacman/local
OUT=${1:-$HOME/acl-gtk4-win64-package}
NAME=${ACLGTK4_PACKAGE:-ACLDemo-agent-controls-win64-gtk4}
OBJDUMP=${OBJDUMP:-x86_64-w64-mingw32-objdump}
BUILD=${ACLGTK4_RELEASE_OUT:-$HOME/acl-gtk4-win64-release}
DIR=$OUT/$NAME

ACLGTK4_OUT=$BUILD ACLGTK4_LEVEL=${ACLGTK4_LEVEL:--O2} ACLGTK4_DEBUG=${ACLGTK4_DEBUG--Xs} bash "$GTK4/acl-build-win64.sh" demo

rm -rf "$DIR" "$OUT/$NAME.zip"
mkdir -p "$DIR/licenses" "$DIR/share/glib-2.0/schemas" "$DIR/share/icons/hicolor"
cp "$BUILD/bin/ACLDemo.exe" "$DIR/"
cp "$MSYS/bin/libsqlite3-0.dll" "$DIR/sqlite3.dll"
echo libsqlite3-0.dll > "$OUT/$NAME.dlls"

declare -A SEEN
QUEUE=("$DIR/ACLDemo.exe" "$DIR/sqlite3.dll")
if [ -n "$ACLGTK4_PACKAGE_ADWAITA" ]; then
  cp "$MSYS/bin/libadwaita-1-0.dll" "$DIR/"
  echo libadwaita-1-0.dll >> "$OUT/$NAME.dlls"
  SEEN[libadwaita-1-0.dll]=1
  QUEUE+=("$DIR/libadwaita-1-0.dll")
fi
while [ ${#QUEUE[@]} -gt 0 ]; do
  FILE=${QUEUE[0]}
  QUEUE=("${QUEUE[@]:1}")
  for DLL in $("$OBJDUMP" -p "$FILE" | sed -n 's/^\s*DLL Name: //p' | tr -d '\r'); do
    KEY=$(echo "$DLL" | tr 'A-Z' 'a-z')
    [ -n "${SEEN[$KEY]}" ] && continue
    SEEN[$KEY]=1
    if [ -f "$MSYS/bin/$DLL" ]; then
      cp "$MSYS/bin/$DLL" "$DIR/"
      echo "$DLL" >> "$OUT/$NAME.dlls"
      QUEUE+=("$DIR/$DLL")
    fi
  done
done

cp "$MSYS/share/glib-2.0/schemas/gschemas.compiled" "$DIR/share/glib-2.0/schemas/"
cp "$MSYS/share/icons/hicolor/index.theme" "$DIR/share/icons/hicolor/"
mkdir -p "$DIR/Shaders/luma" "$DIR/licenses/luma-shaders"
cp "$ROOT"/Demo/Shaders/luma/*.glsl "$DIR/Shaders/luma/"
cp "$ROOT/Demo/Shaders/luma/LICENSE.md" "$DIR/licenses/luma-shaders/"

cat > "$DIR/licenses/PACKAGES.txt" <<'TEXT'
ACLDemo.exe is built from the ACL sources (see ACL-LICENSE) with Free Pascal;
it links the Free Pascal run-time library and the Lazarus LCL statically
(LGPL-2.1 with the static linking exception).

The DLLs come unchanged from these MSYS2 ucrt64 packages. Each line gives the
package, its version and the licence MSYS2 records for it. The licence texts
are in the folder named after the package; a package without a folder ships
no licence file in MSYS2. sqlite3.dll is libsqlite3-0.dll under another name.

Shaders/luma holds two fragment shaders taken unchanged from the Luma project
(https://github.com/frida/luma), MIT licence, text in luma-shaders/LICENSE.md.

TEXT
for DESC in $(grep -l -x -F -f <(sed 's|^|ucrt64/bin/|' "$OUT/$NAME.dlls") "$PACMAN"/*/files | sort -u); do
  PKG=$(dirname "$DESC")
  PKGNAME=$(sed -n '/^%NAME%$/{n;p;}' "$PKG/desc")
  PKGVER=$(sed -n '/^%VERSION%$/{n;p;}' "$PKG/desc")
  PKGLIC=$(sed -n '/^%LICENSE%$/,/^$/p' "$PKG/desc" | sed '1d;/^$/d' | tr '\n' ' ')
  SHORT=${PKGNAME#mingw-w64-ucrt-x86_64-}
  echo "$SHORT $PKGVER: $PKGLIC" >> "$DIR/licenses/PACKAGES.txt"
  if [ -d "$MSYS/share/licenses/$SHORT" ]; then
    cp -r "$MSYS/share/licenses/$SHORT" "$DIR/licenses/"
  fi
done
for FILE in LICENSE LICENSE.txt LICENSE.md COPYING; do
  [ -f "$ROOT/$FILE" ] && cp "$ROOT/$FILE" "$DIR/licenses/ACL-$FILE"
done
rm -f "$OUT/$NAME.dlls"

(cd "$OUT" && zip -q -r -9 "$NAME.zip" "$NAME")
echo "folder $(du -sb "$DIR" | cut -f1) bytes, $(find "$DIR" -type f | wc -l) files"
echo "zip $(stat -c %s "$OUT/$NAME.zip") bytes"
echo "packaged $OUT/$NAME.zip"
