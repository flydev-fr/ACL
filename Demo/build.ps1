# Builds ACLDemo with the Delphi command-line compilers found on the PATH.
#   .\build.ps1                       both platforms, Debug
#   .\build.ps1 -Platform Win64 -Config Release
param(
  [ValidateSet('Win32', 'Win64')] [string[]] $Platform = @('Win32', 'Win64'),
  [ValidateSet('Debug', 'Release')] [string] $Config = 'Debug'
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$sources = '..;..\Base;..\Visual'
$namespaces = 'Winapi;System;System.Win;Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;Xml;Xml.Win;Data;Data.Win'
$failed = @()

& brcc32 '-foACLDemo.res' ACLDemo.rc | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host 'FAILED: resources'; exit 1 }

foreach ($p in $Platform) {
  $compiler = if ($p -eq 'Win32') { 'dcc32' } else { 'dcc64' }
  $bin = "bin\$p"
  $dcu = "dcu\$p\$Config"
  New-Item -ItemType Directory -Force $bin, $dcu | Out-Null

  $options = @('-B', '-Q', "-U$sources", "-I$sources", "-R$sources", "-NS$namespaces",
    "-E$bin", "-NU$dcu", "-D$($Config.ToUpper())")
  $options += if ($Config -eq 'Debug') { '-$D+', '-$L+', '-$O-', '-GD' } else { '-$D-', '-$L-', '-$O+' }

  Write-Host "== $p $Config"
  & $compiler @options ACLDemo.dpr | Where-Object { $_ -match 'Error|Fatal|Warning|lines,' }
  if ($LASTEXITCODE -ne 0) { $failed += $p; continue }

  # ACL.SQLite3 loads sqlite3.dll from the folder of the executable.
  $studioBin = Split-Path (Get-Command $compiler).Source -Parent
  $dll = if ($p -eq 'Win32') { "$studioBin\sqlite3.dll" } else { "$studioBin\..\bin64\sqlite3.dll" }
  Copy-Item $dll $bin -Force
}

if ($failed) { Write-Host "FAILED: $($failed -join ', ')"; exit 1 }
Write-Host 'OK'
