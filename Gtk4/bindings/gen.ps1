param([string]$Out = "$PSScriptRoot\gtk4.pas", [string]$Chet = 'C:\dev\tools\ChetCLI.exe',
  [string]$Root = 'C:/dev/msys64/ucrt64', [string]$Gcc = 'C:/dev/msys64/mingw64')

$ErrorActionPreference = 'Stop'
$inc = "$Root/include"; $lib = "$Root/lib"
$stubs = "$PSScriptRoot/stubs" -replace '\\', '/'
$gccInc = (Get-ChildItem "$Gcc/lib/gcc/x86_64-w64-mingw32" -Directory | Select-Object -First 1).FullName -replace '\\', '/'
$paths = @("-isystem$stubs", "-isystem$gccInc/include", "-isystem$Gcc/include", "-I$inc", "-I$inc/glib-2.0",
  "-I$lib/glib-2.0/include", "-I$inc/cairo", "-I$inc/pango-1.0", "-I$inc/harfbuzz", "-I$inc/fribidi",
  "-I$inc/gdk-pixbuf-2.0", "-I$inc/graphene-1.0", "-I$lib/graphene-1.0/include", "-I$inc/freetype2",
  "-I$inc/libpng16", "-I$inc/pixman-1", "-I$inc/gtk-4.0")
$defs = @('__GTK_H_INSIDE__', '__GDK_H_INSIDE__', '__GSK_H_INSIDE__', 'GTK_COMPILATION')
$skip = @('*autocleanups*', '*win32*', '*x11*', '*wayland*', '*broadway*', '*macos*', 'gdkd3d12*', 'gdkvulkancontext.h',
  'gtkunixprint.h', 'gtkpagesetupunixdialog.h', 'gtkprintunixdialog.h', 'gtkprinter.h', 'gtkprintjob.h')

$libs = [ordered]@{
  LIB_GTK4       = @('libgtk-4-1.dll', 'libgtk-4.so.1')
  LIB_GLIB       = @('libglib-2.0-0.dll', 'libglib-2.0.so.0')
  LIB_GOBJECT    = @('libgobject-2.0-0.dll', 'libgobject-2.0.so.0')
  LIB_GIO        = @('libgio-2.0-0.dll', 'libgio-2.0.so.0')
  LIB_GMODULE    = @('libgmodule-2.0-0.dll', 'libgmodule-2.0.so.0')
  LIB_CAIRO      = @('libcairo-2.dll', 'libcairo.so.2')
  LIB_CAIROGOBJ  = @('libcairo-gobject-2.dll', 'libcairo-gobject.so.2')
  LIB_PANGO      = @('libpango-1.0-0.dll', 'libpango-1.0.so.0')
  LIB_PANGOCAIRO = @('libpangocairo-1.0-0.dll', 'libpangocairo-1.0.so.0')
  LIB_GDKPIXBUF  = @('libgdk_pixbuf-2.0-0.dll', 'libgdk_pixbuf-2.0.so.0')
  LIB_GRAPHENE   = @('libgraphene-1.0-0.dll', 'libgraphene-1.0.so.0')
  LIB_HARFBUZZ   = @('libharfbuzz-0.dll', 'libharfbuzz.so.0')
  LIB_FRIBIDI    = @('libfribidi-0.dll', 'libfribidi.so.0')
}

$raw = [IO.Path]::ChangeExtension($Out, '.raw.pas')
$a = @('generate', '--headers', "$inc/gtk-4.0", '--recursive', '--out', $raw, '--lib-const', 'LIB_GTK4',
  '--platform', 'win64=libgtk-4-1.dll', '--platform', 'linux64=libgtk-4.so.1',
  '--comments', 'remove', '--unconvertible', 'comment', '--char', 'ansichar', '--clang-arg', '--target=x86_64-w64-mingw32')
foreach ($p in $paths) { $a += '--clang-arg', $p }
foreach ($d in $defs) { $a += '--clang-arg', "-D$d" }
foreach ($s in $skip) { $a += '--exclude-header', $s }
$log = & $Chet @a 2>&1
$errors = @($log | Where-Object { $_ -match ': (fatal )?error:' })
"parse errors: $($errors.Count)"
$errors | Select-Object -First 8 | ForEach-Object { '  ' + ($_ -replace '^.*include\\', '') }
if (-not (Test-Path $raw) -or (Get-Item $raw).Length -eq 0) { throw 'nothing generated' }

$owner = @{}
foreach ($k in $libs.Keys) {
  $dll = "$Root/bin/$($libs[$k][0])"
  $n = 0
  & "$Gcc/bin/objdump.exe" -p $dll | ForEach-Object {
    if ($_ -match '^\s+\[\s*\d+\] \+base\[\s*\d+\]\s+[0-9a-f]{4} (\S+)') { if (-not $owner.ContainsKey($Matches[1])) { $owner[$Matches[1]] = $k }; $n++ }
  }
  "{0,-15} {1,6} exports" -f $k, $n
}

$text = [IO.File]::ReadAllText($raw)
$unit = [IO.Path]::GetFileNameWithoutExtension($Out)
$text = $text -replace '(?m)^unit \S+;', "unit $unit;`r`n`r`n{`$IFDEF FPC}{`$MODE DELPHI}{`$PACKRECORDS C}{`$ENDIF}"
$win = ($libs.Keys | ForEach-Object { "  $_ = '$($libs[$_][0])';" }) -join "`r`n"
$lin = ($libs.Keys | ForEach-Object { "  $_ = '$($libs[$_][1])';" }) -join "`r`n"
$text = [regex]::Replace($text, "(?s)const\s+\{\`$IF Defined\(WIN64\)\}.*?\{\`$ENDIF\}",
  "const`r`n  _PU = '';`r`n{`$IF Defined(MSWINDOWS)}`r`n$win`r`n{`$ELSE}`r`n$lin`r`n{`$ENDIF}", 1)
$missing = New-Object Collections.Generic.List[string]
$counts = @{}
$text = [regex]::Replace($text, "external LIB_GTK4 name _PU \+ '([^']+)'", {
  param($m) $n = $m.Groups[1].Value
  if ($owner.ContainsKey($n)) { $k = $owner[$n] } else { $k = 'LIB_GTK4'; $missing.Add($n) }
  $counts[$k] = 1 + [int]$counts[$k]
  "external $k name _PU + '$n'" })
$anon = [regex]::Matches($text, '(?m)^\s+= -?\d+,?\r?$').Count
$text = [regex]::Replace($text, '(?m)^\s+= -?\d+,\r?\n', '')
$text = [regex]::Replace($text, ',(\r?\n)\s+= -?\d+(?=\r?\n)', '')
"enum items without a name removed: $anon"
$dropFile = "$PSScriptRoot\drop-const.txt"
if (Test-Path $dropFile) {
  $drop = New-Object Collections.Generic.HashSet[string]
  Get-Content $dropFile | Where-Object { $_ } | ForEach-Object { [void]$drop.Add($_) }
  $n = 0; $section = ''
  $rows = $text -split "`r?`n"
  for ($i = 0; $i -lt $rows.Length; $i++) {
    if ($rows[$i] -match '^(const|type|var|implementation)\b') { $section = $Matches[1]; continue }
    if ($section -eq 'const' -and $rows[$i] -match '^  (\w+) = .*;\s*$' -and $drop.Contains($Matches[1])) {
      $rows[$i] = '  (* dropped: ' + $Matches[1] + ' *)'; $n++
    }
  }
  $text = $rows -join "`r`n"
  "constants dropped: $n"
}
[IO.File]::WriteAllText($Out, $text)
python -I "$PSScriptRoot\fixup.py" $Out
Remove-Item $raw
"imports by library: " + (($counts.Keys | Sort-Object | ForEach-Object { "$_=$($counts[$_])" }) -join ' ')
"imports found in no library: $($missing.Count)"
$missing | Select-Object -First 12 | ForEach-Object { "  $_" }
"lines: $((Get-Content $Out | Measure-Object).Count)"
