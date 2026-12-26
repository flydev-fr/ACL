# Lists the components ACL registers on the palette and tells which ones the demo uses.
# "created" means the demo calls <Class>.Create; "named" means the class only appears in the source.
# Exit code: the number of components the demo does not mention.
$root = Split-Path $PSScriptRoot -Parent
$reg = [IO.File]::ReadAllText("$root\Visual\ACL.UI.DesignTime.Reg.pas")

$components = New-Object Collections.Generic.List[string]
foreach ($m in [regex]::Matches($reg, 'RegisterComponents\s*\([^\[]*\[([^\]]*)\]')) {
  foreach ($name in $m.Groups[1].Value.Split(',')) {
    $name = $name.Trim()
    if ($name -and -not $components.Contains($name)) { $components.Add($name) }
  }
}

$source = ''
foreach ($file in Get-ChildItem $PSScriptRoot -Filter *.pas) { $source += [IO.File]::ReadAllText($file.FullName) }
foreach ($file in Get-ChildItem $PSScriptRoot -Filter *.dpr) { $source += [IO.File]::ReadAllText($file.FullName) }

$missing = 0
foreach ($name in ($components | Sort-Object)) {
  $word = [regex]::Escape($name)
  if ($source -match "\b$word\.Create") { $state = 'created' }
  elseif ($source -match "\b$word\b") { $state = 'named' }
  else { $state = 'MISSING'; $missing++ }
  '{0,-8} {1}' -f $state, $name
}
'{0} components, {1} missing' -f $components.Count, $missing
exit $missing
