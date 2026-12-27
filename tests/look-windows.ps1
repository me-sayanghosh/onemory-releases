# Temporary: what the app does when WebView2 refuses because another program holds its folder with other arguments.
param([string]$Installer)
$App = "$env:LOCALAPPDATA\Onemory"
Invoke-WebRequest https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2/1.0.2903.40 -OutFile "$env:TEMP\w.zip"
Expand-Archive "$env:TEMP\w.zip" "$env:TEMP\w" -Force
$Library = "$env:TEMP\hold"; $null = New-Item -ItemType Directory -Force $Library
Copy-Item "$env:TEMP\w\lib\net462\*.dll", "$env:TEMP\w\runtimes\win-x64\native\WebView2Loader.dll" $Library
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Win {
  delegate bool Each(IntPtr h, IntPtr p); struct R { public int L, T, Rr, B; }
  [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr p);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  public static string All(uint pid) {
    var found = new List<string>();
    EnumWindows((h, q) => { uint p; GetWindowThreadProcessId(h, out p); R r; GetWindowRect(h, out r); if (p == pid && IsWindowVisible(h) && r.Rr - r.L > 100) {
      var s = new StringBuilder(200); GetWindowText(h, s, 200); found.Add(String.Format("'{0}' {1}x{2}", s, r.Rr - r.L, r.B - r.T)); } return true; }, IntPtr.Zero);
    return found.Count == 0 ? "none" : String.Join(", ", found);
  }
}
'@
Start-Process (Resolve-Path $Installer) /S -Wait
foreach ($Seconds in 10, 40) {
  "`n== the folder is held for $Seconds s"
  Remove-Item "$env:TEMP\held.txt" -ErrorAction SilentlyContinue
  $Hold = Start-Process powershell.exe -PassThru -ArgumentList "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", "$PSScriptRoot\look-hold.ps1", $Library, $Seconds -RedirectStandardError "$env:TEMP\hold.err"
  foreach ($n in 1..60) { if (Test-Path "$env:TEMP\held.txt") { break }; Start-Sleep -Milliseconds 500 }
  "held: $(Test-Path "$env:TEMP\held.txt")"; Get-Content "$env:TEMP\hold.err"
  $P = Start-Process "$App\onemory-desktop.exe" -PassThru
  foreach ($n in 1..12) { Start-Sleep 2; "after $($n * 2) s: running $(-not $P.HasExited), holder running $(-not $Hold.HasExited), windows $([Win]::All($P.Id))" }
  Stop-Process -Id $P.Id -Force; if (-not $Hold.HasExited) { $Hold.WaitForExit() }; Start-Sleep 3
}
"`n== the log"; Get-Content "$App\logs\onemory.log" -ErrorAction SilentlyContinue
exit 0
