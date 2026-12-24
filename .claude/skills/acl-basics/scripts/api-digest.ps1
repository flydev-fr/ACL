# Writes the public and published members of the named ACL classes to a file, one line each.
#   api-digest.ps1 -Classes TACLTreeList,TACLEdit -Out api.txt [-Events]
# Only classes declared as 'TName = class(...)' are found; -Events keeps the 'property OnXxx;' lines.
# The ACL sources are looked for in: -Root, the repository this script is in, the ACL_ROOT
# environment variable, then the Delphi library search paths.
param([Parameter(Mandatory)] [string[]]$Classes, [Parameter(Mandatory)] [string]$Out, [switch]$Events, [string]$Root)
function Find-AclRoot {
  $candidates = @($Root, (Join-Path $PSScriptRoot '..\..\..\..'), $env:ACL_ROOT)
  foreach ($key in Get-ChildItem 'HKCU:\Software\Embarcadero\BDS' -ErrorAction SilentlyContinue) {
    foreach ($platform in 'Win64', 'Win32') {
      $paths = (Get-ItemProperty "$($key.PSPath)\Library\$platform" -ErrorAction SilentlyContinue).'Search Path'
      if (-not $paths) { continue }
      # Entries may use the IDE's own variables, such as $(LIBS).
      $vars = Get-ItemProperty "$($key.PSPath)\Environment Variables" -ErrorAction SilentlyContinue
      foreach ($p in $paths.Split(';')) {
        $p = [regex]::Replace($p, '\$\((\w+)\)', { param($m) $n = $m.Groups[1].Value
          if ($vars -and $vars.$n) { $vars.$n } elseif (Test-Path "env:$n") { (Get-Item "env:$n").Value } else { $m.Value } })
        if ($p -and $p -notmatch '\$\(') { $candidates += $p; $candidates += (Split-Path $p -Parent) }
      }
    }
  }
  foreach ($c in $candidates) {
    if ($c -and $c -notmatch '\$\(' -and (Test-Path (Join-Path $c 'ACL.Config.inc'))) { return (Resolve-Path $c).Path }
  }
  throw 'ACL sources not found: pass -Root <folder that holds ACL.Config.inc> or set ACL_ROOT.'
}
$root = Find-AclRoot
$sb = New-Object Text.StringBuilder
foreach ($file in Get-ChildItem "$root\Base", "$root\Visual" -Filter *.pas) {
  $lines = [IO.File]::ReadAllLines($file.FullName)
  $cur = $null; $vis = ''
  for ($i = 0; $i -lt $lines.Length; $i++) {
    $l = $lines[$i]
    if ($l -match '^implementation') { break }
    if (-not $cur) {
      if ($l -match '^  (T\w+) = class\((.*)$' -and $Classes -contains $Matches[1]) {
        $cur = $Matches[1]; $vis = 'published'
        [void]$sb.AppendLine("## $cur = class($($Matches[2])   [$($file.Name):$($i+1)]")
      }
      continue
    }
    if ($l -match '^  end;') { $cur = $null; continue }
    if ($l -match '^\s*(strict private|strict protected|private|protected|public|published)\b') { $vis = $Matches[1]; continue }
    if ($vis -notin 'public', 'published') { continue }
    $t = $l.Trim()
    if ($t -match '^(property|procedure|function|constructor|class function|class procedure)\b') {
      if (-not $Events -and $t -match '^property On\w+;') { continue }
      $t = $t -replace '\s+(read|write|stored|default|index)\b.*$', ';' -replace '\s+', ' '
      [void]$sb.AppendLine("$($vis.Substring(0,3)) $t")
    }
  }
}
[IO.File]::WriteAllText($Out, $sb.ToString())
"{0} lines, from {1}" -f ($sb.ToString().Split("`n").Length), $root
