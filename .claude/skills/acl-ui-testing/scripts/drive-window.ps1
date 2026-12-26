# Starts a program, sends it keys and clicks, and saves a picture of its main window after each step.
# See ../SKILL.md for the step syntax.
param([Parameter(Mandatory)] [string]$Exe, [string[]]$Steps = @(), [string]$Prefix = 'shot',
  [string]$OutDir = (Get-Location).Path, [string]$WindowClass = 'TMainForm', [int]$StartDelay = 3)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms, Microsoft.VisualBasic
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class W3 { public delegate bool CB(IntPtr h, IntPtr l);
[DllImport("user32.dll")] public static extern bool EnumWindows(CB cb, IntPtr l);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
public struct RECT { public int L, T, R, B; }
public static IntPtr Find(uint pid, string cls) { IntPtr res = IntPtr.Zero; EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid) { var c = new StringBuilder(200); GetClassName(h, c, 200); if (c.ToString() == cls) res = h; } return true; }, IntPtr.Zero); return res; } }
'@
[W3]::SetProcessDPIAware() | Out-Null
$out = $OutDir
function Shot($h, $name) {
  $r = New-Object W3+RECT; [W3]::GetWindowRect($h, [ref]$r) | Out-Null
  $bmp = New-Object Drawing.Bitmap ($r.R-$r.L), ($r.B-$r.T); $g = [Drawing.Graphics]::FromImage($bmp)
  $dc = $g.GetHdc(); [W3]::PrintWindow($h, $dc, 2) | Out-Null; $g.ReleaseHdc($dc)
  $bmp.Save("$out\$name.png"); $g.Dispose(); $bmp.Dispose()
  $b2 = New-Object Drawing.Bitmap ($r.R-$r.L), ($r.B-$r.T); $g2 = [Drawing.Graphics]::FromImage($b2); $g2.CopyFromScreen($r.L, $r.T, 0, 0, $b2.Size); $b2.Save("$out\$name-screen.png"); $g2.Dispose(); $b2.Dispose()
  $fg = [W3]::GetForegroundWindow(); $c = New-Object Text.StringBuilder 200; [W3]::GetClassName($fg, $c, 200) | Out-Null
  "$name $($r.R-$r.L)x$($r.B-$r.T) foreground=$c"
}
$proc = Start-Process $Exe -PassThru
try {
  Start-Sleep $StartDelay; $proc.Refresh()
  if ($proc.HasExited) { "exited code $($proc.ExitCode)"; return }
  $h = [W3]::Find([uint32]$proc.Id, $WindowClass)
  if ($h -eq [IntPtr]::Zero) { "no window of class ${WindowClass}: the program may be showing an error box"; return }
  Shot $h "$Prefix-0"
  $i = 0
  foreach ($s in $Steps) {
    $i++
    try { [Microsoft.VisualBasic.Interaction]::AppActivate($proc.Id) } catch { "activate failed" }
    Start-Sleep -Milliseconds 300
    if ([W3]::GetForegroundWindow() -ne $h) { "step ${i}: window is not in the foreground, keys not sent"; continue }
    foreach ($k in $s.Split(' ')) {
      if ($k -match '^(r?d?click):(\d+),(\d+)$') { $r = New-Object W3+RECT; [W3]::GetWindowRect($h, [ref]$r) | Out-Null; [W3]::SetCursorPos($r.L + [int]$Matches[2], $r.T + [int]$Matches[3]) | Out-Null; Start-Sleep -Milliseconds 150
        if ($Matches[1] -eq 'rclick') { [W3]::mouse_event(8,0,0,0,[UIntPtr]::Zero); [W3]::mouse_event(16,0,0,0,[UIntPtr]::Zero) } else { $n = if ($Matches[1] -eq 'dclick') { 2 } else { 1 }; 1..$n | ForEach-Object { [W3]::mouse_event(2,0,0,0,[UIntPtr]::Zero); [W3]::mouse_event(4,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 60 } } }
      else { Start-Sleep -Milliseconds 400; $proc.Refresh(); if (-not $proc.Responding) { "step ${i}: application is not responding"; $hung = $true; break }; [System.Windows.Forms.SendKeys]::SendWait($k) }
      Start-Sleep -Milliseconds 350 }
    if ($hung) { break }; Start-Sleep -Milliseconds 900
    $proc.Refresh(); if ($proc.HasExited) { "exited after step $i code $($proc.ExitCode)"; return }
    Shot $h "$Prefix-$i"
  }
} finally { if (-not $proc.HasExited) { Stop-Process -Id $proc.Id } }
