# Temporary: is the window really on the screen after quick restarts and updates, and what is in it.
param([string]$Installer, [string]$Out)
$null = New-Item -ItemType Directory -Force $Out
$App = "$env:LOCALAPPDATA\Onemory"; $Exe = "$App\onemory-desktop.exe"
Add-Type -AssemblyName System.Drawing, System.Windows.Forms, UIAutomationClient, UIAutomationTypes
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Win {
  delegate bool Each(IntPtr h, IntPtr p); public struct R { public int L, T, Rr, B; }
  [StructLayout(LayoutKind.Sequential)] public struct P { public int X, Y; }
  [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr p);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsHungAppWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(P p);
  [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int n);
  public static IntPtr Last;
  public static string All(uint pid) {
    var found = new List<string>(); Last = IntPtr.Zero;
    EnumWindows((h, q) => { uint p; GetWindowThreadProcessId(h, out p); R r; GetWindowRect(h, out r); if (p == pid && IsWindowVisible(h) && r.Rr - r.L > 100) {
      var s = new StringBuilder(200); GetWindowText(h, s, 200); int cloaked; DwmGetWindowAttribute(h, 14, out cloaked, 4); var at = new P(); at.X = 600; at.Y = 400;
      var top = GetAncestor(WindowFromPoint(at), 2); var c = new StringBuilder(200); GetClassName(top, c, 200); Last = h;
      found.Add(String.Format("'{0}' at {1},{2} {3}x{4} cloaked {5} minimized {6} hung {7} front {8} on top in the middle {9} ({10})", s, r.L, r.T, r.Rr - r.L, r.B - r.T, cloaked, IsIconic(h), IsHungAppWindow(h), GetForegroundWindow() == h, top == h, c)); } return true; }, IntPtr.Zero);
    return found.Count == 0 ? "none" : String.Join(" | ", found);
  }
}
'@
function Words {
  if ([Win]::Last -eq [IntPtr]::Zero) { return "" }
  try {
    $Root = [Windows.Automation.AutomationElement]::FromHandle([Win]::Last)
    $All = $Root.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition)
    (@($All | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join "/")
  } catch { "words: $_" }
}
function Shot($Name) {
  $B = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $I = New-Object Drawing.Bitmap $B.Width, $B.Height
  $G = [Drawing.Graphics]::FromImage($I); $G.CopyFromScreen(0, 0, 0, 0, $I.Size); $I.Save("$Out\$Name.png"); $G.Dispose(); $I.Dispose()
}
function Watch($Name) {
  $Began = Get-Date; $P = Start-Process $Exe -PassThru
  foreach ($Wait in 1, 1, 2, 4) {
    Start-Sleep $Wait
    $Seen = [Win]::All($P.Id); $W = Words
    "$Name after $([int]((Get-Date) - $Began).TotalMilliseconds) ms: ended $($P.HasExited), web views $(@(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count), $Seen, words $($W.Length): $($W.Substring(0, [Math]::Min(150, $W.Length)))"
  }
  Shot $Name
}
Start-Process (Resolve-Path $Installer) /S -Wait
$Settings = "$env:APPDATA\dev.onemory.desktop"; $null = New-Item -ItemType Directory -Force $Settings
'{"started":true}' | Set-Content "$Settings\preferences.json"
foreach ($n in 1..6) { Watch "kill-$n"; Stop-Process -Name onemory-desktop -Force }
Watch "before-update"
foreach ($n in 1..6) { Start-Process (Resolve-Path $Installer) /S -Wait; Watch "update-$n" }
"`n== the log"; Get-Content "$App\logs\onemory.log" -ErrorAction SilentlyContinue
"== window state"; Get-ChildItem $Settings, "$env:LOCALAPPDATA\dev.onemory.desktop" -File | ForEach-Object { $_.FullName; Get-Content $_ }
exit 0
