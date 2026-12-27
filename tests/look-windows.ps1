# Temporary: starts the app in several ways and tells which windows, processes and log lines there are.
param([string]$Installer, [string]$Out)
$null = New-Item -ItemType Directory -Force $Out
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Win {
  delegate bool Each(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr p);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsHungAppWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  struct R { public int L, T, Rr, B; }
  public static List<string> All(uint pid) {
    var found = new List<string>();
    EnumWindows((h, _) => { uint p; uint t = GetWindowThreadProcessId(h, out p); if (p == pid) {
      var s = new StringBuilder(200); var c = new StringBuilder(200); GetWindowText(h, s, 200); GetClassName(h, c, 200); R r; GetWindowRect(h, out r);
      found.Add(String.Format("  window '{0}' class '{1}' visible {2} hung {3} {4}x{5} thread {6}", s, c, IsWindowVisible(h), IsHungAppWindow(h), r.Rr - r.L, r.B - r.T, t)); }
      return true; }, IntPtr.Zero);
    return found;
  }
}
'@
$App = "$env:LOCALAPPDATA\Onemory"
function Look($Name, $Seconds, $Browser = "") {
  "`n== $Name"
  $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = $Browser
  $env:RUST_LOG = "debug"
  $P = Start-Process "$App\onemory-desktop.exe" -PassThru -RedirectStandardError "$Out\$Name.err" -RedirectStandardOutput "$Out\$Name.out"
  foreach ($n in 1..3) {
    Start-Sleep ($Seconds / 3)
    "after $([int]($n * $Seconds / 3)) s: ended $($P.HasExited), web views $(@(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count)"
    [Win]::All($P.Id)
  }
  $B = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $I = New-Object Drawing.Bitmap $B.Width, $B.Height
  $G = [Drawing.Graphics]::FromImage($I); $G.CopyFromScreen(0, 0, 0, 0, $I.Size); $I.Save("$Out\$Name.png"); $G.Dispose(); $I.Dispose()
  "its words:"; Get-Content "$Out\$Name.err" -ErrorAction SilentlyContinue | Select-Object -Last 40
  if ($Browser) { try { (Invoke-RestMethod http://127.0.0.1:9333/json/list -TimeoutSec 5) | ForEach-Object { "page $($_.type) $($_.url)" } } catch { "no page: $_" } }
  $P
}
function End($P) { Stop-Process -Id $P.Id -Force; $n = 0; while (Get-Process msedgewebview2 -ErrorAction SilentlyContinue) { Start-Sleep -Milliseconds 100; $n++; if ($n -gt 300) { break } }; "web views gone after $($n / 10) s" }
Start-Process (Resolve-Path $Installer) /S -Wait
function Command { Get-CimInstance Win32_Process -Filter "Name = 'msedgewebview2.exe'" | Where-Object { $_.CommandLine -notmatch "--type=" } | ForEach-Object { "browser $($_.ProcessId): $($_.CommandLine)" } }
function Page { try { (Invoke-RestMethod http://127.0.0.1:9333/json/list -TimeoutSec 5) | ForEach-Object { "page $($_.type) $($_.url)" } } catch { "no page: $_" } }
function Say($R) { $R | Where-Object { $_ -is [string] } }
$Me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
"administrator: $($Me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))"
$P = "--remote-debugging-port=9333"
$R = Look "1-environment" 9 $P; Say $R; Command; End $R[-1]
foreach ($Root in "HKCU:", "HKLM:") {
  $Key = "$Root\Software\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments"
  $null = New-Item -Force $Key; $null = New-ItemProperty -Force $Key -Name "onemory-desktop.exe" -Value $P
  $R = Look "2-registry-$($Root.Trim(':'))" 9; Say $R; Command; Page
  Stop-Process -Id $R[-1].Id -Force; Remove-Item -Recurse $Key
  $R = Look "3-at-once-without-$($Root.Trim(':'))" 45; Say $R; Command; End $R[-1]
}
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = $P
runas.exe /trustlevel:0x20000 "$App\onemory-desktop.exe"; Start-Sleep 12; "== plain user"; Command; Page
Get-Process onemory-desktop -ErrorAction SilentlyContinue | ForEach-Object { [Win]::All($_.Id) }
"`n== the log"; Get-ChildItem -Recurse "$App\logs" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName; Get-Content $_ | Where-Object { $_ -notmatch "favicon" } }
exit 0
