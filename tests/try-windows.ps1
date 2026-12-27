<#
.SYNOPSIS
  Installs Onemory on a Windows computer made for tests, uses it, and uninstalls it.

.DESCRIPTION
  For a clean computer, such as one of GitHub's: it uses the real profile, because Windows gives an app no other. It
  stops at once where Onemory is or was. Needs nothing but Windows and the files beside it, try-app.mjs and
  try-windows-app.mjs, which the app's own Node.js runs. Works in Windows PowerShell 5.1 and PowerShell 7.

  Every line starts with "ok" or "FAILED". The exit code is 1 when anything failed.

.EXAMPLE
  .\try-windows.ps1 -Installer .\Onemory-Windows.exe -Version 0.1.0 -Pictures .\pictures
#>
param(
  [Parameter(Mandatory = $true)][string]$Installer,
  [string]$Version = "",
  [string]$Pictures = (Join-Path $env:TEMP "onemory-pictures"),
  [string]$TryApp = ""
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$App = Join-Path $env:LOCALAPPDATA "Onemory"
$Data = Join-Path $env:APPDATA "Onemory"
$Settings = Join-Path $env:APPDATA "dev.onemory.desktop"
$Desktop = Join-Path $App "onemory-desktop.exe"
$Node = Join-Path $App "onemory-node.exe"
$Link = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Onemory.lnk"
$UninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Onemory"
$RunKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$ClaudePackage = Join-Path $env:LOCALAPPDATA "Packages\Claude_onemorytest"
$ClaudeDesktop = Join-Path $ClaudePackage "LocalCache\Roaming\Claude\claude_desktop_config.json"
$ClaudeCode = Join-Path $env:USERPROFILE ".claude.json"
$ClaudeHooks = Join-Path $env:USERPROFILE ".claude\settings.json"
$Cursor = Join-Path $env:USERPROFILE ".cursor\mcp.json"
$Codex = Join-Path $env:USERPROFILE ".codex\config.toml"
$Port = 9333
$script:Failed = 0
$KeptLog = ""

function Check($Ok, [string]$What) {
  if ($Ok) { Write-Host "ok  $What" } else { Write-Host "FAILED  $What"; $script:Failed++ }
}
function Wait-Until([int]$Seconds, [scriptblock]$Probe) {
  $End = (Get-Date).AddSeconds($Seconds)
  while ((Get-Date) -lt $End) {
    try { $Found = & $Probe } catch { $Found = $null }
    if ($Found) { return $Found }
    Start-Sleep -Milliseconds 250
  }
  return $null
}
function Get-Running([string]$Name) { @(Get-Process -Name $Name -ErrorAction SilentlyContinue) }
function Invoke-Program([string]$Program, [string[]]$Arguments, [int]$Seconds) {
  $Process = Start-Process -FilePath $Program -ArgumentList $Arguments -PassThru
  $null = $Process.Handle # Windows PowerShell forgets the exit code otherwise.
  if (-not $Process.WaitForExit($Seconds * 1000)) { $Process.Kill(); return "no end after $Seconds s" }
  return $Process.ExitCode
}
function Get-Value([string]$Key, [string]$Name) {
  (Get-ItemProperty -Path $Key -Name $Name -ErrorAction SilentlyContinue).$Name
}
function Get-Server {
  $File = Join-Path $Data "server.json"
  if (Test-Path $File) { Get-Content -Raw $File | ConvertFrom-Json }
}
function Invoke-Memory([string]$Path, $Body = $null) {
  $Server = Get-Server
  $Token = (Get-Content -Raw (Join-Path $Data "token")).Trim()
  $Request = @{ Uri = $Server.url + $Path; Headers = @{ Authorization = "Bearer $Token" }; TimeoutSec = 30 }
  if ($Body) { $Request.Method = "Post"; $Request.ContentType = "application/json"; $Request.Body = ($Body | ConvertTo-Json) }
  Invoke-RestMethod @Request
}
function Test-Healthy {
  $Server = Get-Server
  $Server -and (Invoke-RestMethod -Uri ($Server.url + "/health") -TimeoutSec 5).ok
}
function Write-Text([string]$Path, [string]$Text) {
  $null = New-Item -ItemType Directory -Force (Split-Path $Path)
  [IO.File]::WriteAllText($Path, $Text)
}
Add-Type -AssemblyName System.Drawing, System.Windows.Forms, UIAutomationClient, UIAutomationTypes
Add-Type @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public class TryWindow { public IntPtr Handle; public string Title; public string Kind; public int Left, Top, Width, Height; }
public static class TryScreen {
  delegate bool Each(IntPtr window, IntPtr nothing);
  struct Rect { public int Left, Top, Right, Bottom; }
  struct Place { public int X, Y; }
  [DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr nothing);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr window, StringBuilder text, int size);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder text, int size);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect rect);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Place place);
  [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr window, uint which);
  // Whether a person sees this window at that place, and not another one before it.
  public static bool Sees(IntPtr window, int x, int y) { var at = new Place(); at.X = x; at.Y = y; return GetAncestor(WindowFromPoint(at), 2) == window; }
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr window, uint message, IntPtr one, IntPtr two);
  public static void Close(IntPtr window) { PostMessage(window, 0x10, IntPtr.Zero, IntPtr.Zero); }
  public static TryWindow[] Of(uint program) {
    var found = new List<TryWindow>();
    EnumWindows((window, nothing) => {
      uint process; GetWindowThreadProcessId(window, out process);
      if (process != program || !IsWindowVisible(window)) return true;
      var title = new StringBuilder(300); var kind = new StringBuilder(300); Rect at;
      GetWindowText(window, title, 300); GetClassName(window, kind, 300); GetWindowRect(window, out at);
      found.Add(new TryWindow { Handle = window, Title = title.ToString(), Kind = kind.ToString(), Left = at.Left, Top = at.Top, Width = at.Right - at.Left, Height = at.Bottom - at.Top });
      return true;
    }, IntPtr.Zero);
    return found.ToArray();
  }
}
'@
$null = [TryScreen]::SetProcessDPIAware()
$Screen = [Windows.Forms.Screen]::PrimaryScreen.Bounds
function Get-Windows { Get-Running "onemory-desktop" | ForEach-Object { [TryScreen]::Of($_.Id) } }
# The app also has two windows of 16 x 16 that nobody sees. The dashboard is wider than the app's own window.
function Get-AppWindow { Get-Windows | Where-Object { $_.Title -eq "Onemory" -and $_.Width -gt 300 } | Sort-Object Width -Descending | Select-Object -First 1 }
function Save-Screen([string]$Name, [int]$Left = 0, [int]$Top = 0, [int]$Width = $Screen.Width, [int]$Height = $Screen.Height) {
  $Picture = New-Object Drawing.Bitmap($Width, $Height)
  $Graphics = [Drawing.Graphics]::FromImage($Picture)
  $Graphics.CopyFromScreen($Left, $Top, 0, 0, $Picture.Size)
  $Graphics.Dispose()
  $Picture.Save((Join-Path $Pictures "$Name.png"), [Drawing.Imaging.ImageFormat]::Png)
  # One colour all over is a window that shows nothing.
  $Colours = @{}
  for ($x = 10; $x -lt $Width; $x += 23) { for ($y = 60; $y -lt $Height; $y += 23) { $Colours[$Picture.GetPixel($x, $y).ToArgb()] = 1 } }
  $Picture.Dispose()
  $Colours.Count
}
function Save-Picture([string]$Name, [int]$AtLeast = 0) {
  $Shown = Wait-Until 40 { Get-AppWindow | Where-Object { $_.Width -gt $AtLeast } }
  if (-not $Shown) { Check $false "a window is there for the picture $Name"; return }
  $null = [TryScreen]::SetForegroundWindow($Shown.Handle)
  Start-Sleep -Seconds 4
  $Left = [Math]::Max(0, $Shown.Left); $Top = [Math]::Max(0, $Shown.Top)
  $Width = [Math]::Min($Screen.Width, $Shown.Left + $Shown.Width) - $Left
  $Height = [Math]::Min($Screen.Height, $Shown.Top + $Shown.Height) - $Top
  if (-not [TryScreen]::Sees($Shown.Handle, $Left + $Width / 2, $Top + $Height / 2)) { Check $false "the window for $Name is before the others" }
  $Colours = Save-Screen $Name $Left $Top $Width $Height
  Check ($Colours -gt 5) "the window shows something, see $Name.png ($($Shown.Width) x $($Shown.Height), $Colours colours)"
}
# WebView2 opens its debugging port for a program that runs as an administrator, as everything does on GitHub's
# computers, only when this key says so, and for any other only when the environment does.
$PortKey = "HKLM:\Software\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments"
$PortArgument = "--remote-debugging-port=$Port"
$Administrator = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
function Get-WebViews { @(Get-CimInstance Win32_Process -Filter "Name = 'msedgewebview2.exe'" | Where-Object { "$($_.CommandLine)".Contains("dev.onemory.desktop") }) }
# What the window says, asked of Windows the way a screen reader does. The debugging port is no help after a quick
# restart: the browser of the window before may still have it.
function Get-Words($Window) {
  $All = [Windows.Automation.AutomationElement]::FromHandle($Window.Handle).FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition)
  @($All | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join " / "
}
# The dashboard on the screen, signed in, in a window other than $Not.
function Get-Dashboard($Not = [IntPtr]::Zero) {
  $Window = Get-AppWindow
  if (-not $Window -or $Window.Handle -eq $Not) { return }
  $null = [TryScreen]::SetForegroundWindow($Window.Handle)
  $Words = Get-Words $Window
  if ($Words.Contains("Kanban") -and -not $Words.Contains("access token") -and [TryScreen]::Sees($Window.Handle, 600, 400)) { $Window }
}
function Get-Message { Get-Windows | Where-Object { $_.Kind -eq "#32770" } | Select-Object -First 1 }
function Get-WebViewMessage { Get-WebViews | ForEach-Object { [TryScreen]::Of($_.ProcessId) } | Where-Object { $_.Kind -eq "#32770" -or $_.Title -match "data directory" } | Select-Object -First 1 }
function Start-App { Start-Process -FilePath $Desktop }
function Stop-App {
  Get-Running "onemory-desktop" | Stop-Process -Force
  Check (Wait-Until 30 { -not (Get-WebViews) }) "nothing of its window is left when the app is killed"
}

# Before anything: this is no place to run it when somebody uses Onemory here.
foreach ($Path in $App, $Data, $Settings) {
  if (Test-Path $Path) { Write-Host "FAILED  $Path is there already. This is for a computer where Onemory never was"; exit 1 }
}
$Installer = (Resolve-Path $Installer).Path
if (-not $TryApp) { $TryApp = @("try-app.mjs", "..\try-app.mjs") | ForEach-Object { Join-Path $PSScriptRoot $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1 }
$null = New-Item -ItemType Directory -Force $Pictures
$TryPage = Join-Path $PSScriptRoot "try-windows-app.mjs"
Write-Host "PowerShell $($PSVersionTable.PSVersion) on $([Environment]::OSVersion.VersionString)"

# What a person with these tools has, with something of their own in each.
Write-Text $ClaudeDesktop '{"mcpServers":{"mine":{"command":"C:\\tools\\mine.exe"}}}'
Write-Text $ClaudeCode '{"mcpServers":{"mine":{"command":"mine"}}}'
Write-Text $ClaudeHooks '{"model":"mine"}'
Write-Text $Cursor '{"mcpServers":{"mine":{"command":"mine"}}}'
Write-Text $Codex "[mcp_servers.mine]`ncommand = 'C:\tools\mine.exe'`n"

if ($Administrator) {
  $null = New-Item -Force $PortKey
  $null = New-ItemProperty -Force $PortKey -Name "onemory-desktop.exe" -Value $PortArgument
} else {
  $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = $PortArgument
}

try {
  Write-Host "`nInstalling"
  Check ((Invoke-Program $Installer @("/S") 300) -eq 0) "the installer ends well, without a question and without an administrator"
  foreach ($File in $Desktop, $Node, (Join-Path $App "engine\onemory.mjs"), (Join-Path $App "engine\mcp-stdio.mjs"), (Join-Path $App "uninstall.exe")) {
    Check (Test-Path $File) "$File is there"
  }
  $Says = (Get-Item $Desktop).VersionInfo
  Check ($Says.ProductName -eq "Onemory" -and (-not $Version -or $Says.ProductVersion -eq $Version)) "the app says it is $($Says.ProductName) $($Says.ProductVersion)"
  Check ((Test-Path $Link) -and (New-Object -ComObject WScript.Shell).CreateShortcut($Link).TargetPath -eq $Desktop) "the Start menu leads to it"
  Check ((Get-Value $UninstallKey "DisplayVersion") -eq $Says.ProductVersion) "Windows lists it among the installed apps"
  Check ($null -ne (Get-ItemProperty "HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}", "HKCU:\Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -ErrorAction SilentlyContinue)) "WebView2 is there"

  Write-Host "`nThe memory by itself"
  & $Node $TryApp $App $Says.ProductVersion
  Check ($LASTEXITCODE -eq 0) "try-app.mjs is content"
  $null = Wait-Until 30 { -not (Get-Running "onemory-desktop") -and -not (Get-WebViews) }

  Write-Host "`nThe first start"
  Start-App
  Save-Picture "1-welcome"
  & $Node $TryPage $Port first
  Check ($LASTEXITCODE -eq 0) "the app does what its buttons say"
  Save-Picture "2-settings"
  if (-not (Wait-Until 20 { Test-Healthy })) { throw "the memory does not run in $Data" }
  Check $true "the memory runs, in $Data"
  $Server = Get-Server
  $Engine = Get-CimInstance Win32_Process -Filter "ProcessId = $($Server.pid)"
  $Parent = Get-Running "onemory-desktop" | Select-Object -First 1
  Check ($Engine.ParentProcessId -eq $Parent.Id) "it is the app that runs it"
  Check ((Get-Process -Id $Server.pid).MainWindowHandle -eq 0) "it has no window"
  $Listens = @(Get-NetTCPConnection -OwningProcess $Server.pid -State Listen | ForEach-Object LocalAddress | Sort-Object -Unique)
  Check ("$Listens" -eq "127.0.0.1") "it listens to this computer only ($Listens), so no firewall asks"
  $Acl = (Get-Acl (Join-Path $Data "token")).Access | ForEach-Object { $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } | Sort-Object -Unique
  $Mine = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  Check (-not @($Acl | Where-Object { $_ -notin $Mine, "S-1-5-18", "S-1-5-32-544" })) "only this person, the administrators and Windows can read the key"
  $null = Invoke-Memory "/capture" @{ content = "The bicycle lock opens with the year of the first moon landing."; source = "try" }
  Check ((Invoke-Memory "/count").count -ge 1) "it holds a memory"

  & $Node $TryPage $Port memory
  Check ($LASTEXITCODE -eq 0) "the memory opens in a window of its own"
  Save-Picture "3-memory" 1000

  Write-Host "`nThe tools"
  $Entry = (Get-Content -Raw $ClaudeDesktop | ConvertFrom-Json).mcpServers
  Check ($Entry.mine -and $Entry.onemory.command -eq $Node -and (Test-Path $Entry.onemory.args[0])) "Claude Desktop is told to start $($Entry.onemory.command) $($Entry.onemory.args)"
  foreach ($File in $ClaudeCode, $Cursor) {
    $Entry = (Get-Content -Raw $File | ConvertFrom-Json).mcpServers
    Check ($Entry.mine -and $Entry.onemory.url -eq "$($Server.url)/mcp") "$File has the address, and kept what was there"
  }
  $Text = Get-Content -Raw $Codex
  Check ($Text.Contains("C:\tools\mine.exe") -and $Text.Contains("[mcp_servers.onemory]")) "$Codex has it, and kept what was there"
  $Hooks = Get-Content -Raw $ClaudeHooks | ConvertFrom-Json
  $Hook = $Hooks.hooks.SessionStart[0].hooks[0].command
  Check ($Hooks.model -eq "mine" -and $Hook) "Claude Code gets a hook: $Hook"
  $HookInput = '{"session_id":"try","hook_event_name":"SessionStart","source":"startup","cwd":"C:\\"}'
  $Script = Join-Path $env:TEMP "onemory-hook.cmd"
  Write-Text $Script "@$Hook`r`n"
  $HookInput | & cmd.exe /d /c $Script | Out-Null
  Check ($LASTEXITCODE -eq 0) "the hook runs in cmd"
  $HookInput | & powershell.exe -NoProfile -Command $Hook | Out-Null
  Check ($LASTEXITCODE -eq 0) "the hook runs in PowerShell"
  $Bash = Join-Path $env:ProgramFiles "Git\bin\bash.exe"
  if (Test-Path $Bash) {
    Write-Text (Join-Path $env:TEMP "onemory-hook.sh") "$Hook`n"
    $HookInput | & $Bash (Join-Path $env:TEMP "onemory-hook.sh") | Out-Null
    Check ($LASTEXITCODE -eq 0) "the hook runs in Git Bash"
  }
  $Run = Get-Value $RunKey "Onemory"
  Check ($Run -and $Run.Contains($Desktop) -and $Run.Contains("--at-login")) "it opens at login: $Run"

  Write-Host "`nA second start, and an end by force"
  $Second = Start-Process -FilePath $Desktop -PassThru
  Check ($Second.WaitForExit(20000)) "a second Onemory gives way to the first"
  Check ((Get-Running "onemory-desktop").Count -eq 1) "one Onemory runs"
  $OldPid = (Get-Server).pid
  Get-Running "onemory-desktop" | Stop-Process -Force
  Check (Wait-Until 15 { -not (Get-Process -Id $OldPid -ErrorAction SilentlyContinue) }) "the memory ends when the app is killed"
  Check (-not (Test-Path (Join-Path $Data "server.json"))) "and closes its files before it does"

  Write-Host "`nQuick restarts"
  # Many, because it was a matter of milliseconds whether the window came at all.
  $Came = 0
  foreach ($Time in 1..12) {
    Start-App
    if (Wait-Until 25 { Get-Dashboard }) { $Came++ }
    if ($Time -lt 12) { Get-Running "onemory-desktop" | Stop-Process -Force }
  }
  Check ($Came -eq 12) "the memory was in the window after $Came of 12 quick restarts"
  Stop-App

  Write-Host "`nA memory at another address"
  # Another program has the usual port when Onemory starts, and has gone when the memory starts again.
  $Other = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 4277)
  $Other.Start()
  Start-App
  $Window = Wait-Until 60 { Get-Dashboard }
  $Before = Get-Server
  Check ($Window -and $Before.url -notmatch ":4277$") "the memory is in the window, at $($Before.url)"
  $Other.Stop()
  Stop-Process -Id $Before.pid -Force
  $After = Wait-Until 60 { $Now = Get-Server; if ($Now.pid -ne $Before.pid -and (Test-Healthy)) { $Now } }
  Check ($After.url -match ":4277$") "started again, it is at $($After.url)"
  if ($After.url -ne $Before.url) { Check (Wait-Until 30 { Get-Dashboard $Window.Handle }) "and in a new window at that address" }
  Stop-App

  Write-Host "`nA window that cannot open"
  # A file where WebView2 wants its folder. It says so itself, in a message of its own process, and our window stays
  # empty until somebody presses OK there.
  $WebFolder = Join-Path $env:LOCALAPPDATA "dev.onemory.desktop\EBWebView"
  Rename-Item $WebFolder "EBWebView-kept"
  Write-Text $WebFolder "in the way"
  Start-App
  $Theirs = Wait-Until 60 { Get-WebViewMessage }
  Check $Theirs "WebView2 says what is wrong: $($Theirs.Title)"
  Check (Wait-Until 20 { Test-Healthy }) "the memory runs all the same"
  $null = Save-Screen "4-message-of-webview2"
  Start-Sleep -Seconds 4
  if ($Theirs) { [TryScreen]::Close($Theirs.Handle) }
  $Ours = Wait-Until 20 { Get-Message }
  Check $Ours "then Onemory says it too: $($Ours.Title)"
  Start-Sleep -Seconds 2
  Check (-not (Get-WebViewMessage)) "and WebView2 does not say it again"
  Check (-not (Get-AppWindow | Where-Object { $_.Kind -eq "Tauri Window" })) "no empty window stays"
  Check ($Ours -and [TryScreen]::Sees($Ours.Handle, $Ours.Left + $Ours.Width / 2, $Ours.Top + $Ours.Height / 2)) "its message is before the other windows"
  $null = Save-Screen "5-message"
  Check (Wait-Until 20 { -not (Get-WebViews) }) "nothing of WebView2 stays"
  Remove-Item $WebFolder
  Rename-Item (Join-Path $env:LOCALAPPDATA "dev.onemory.desktop\EBWebView-kept") "EBWebView"
  if ($Ours) { [TryScreen]::Close($Ours.Handle) }
  Start-App
  Check (Wait-Until 40 { Get-Dashboard }) "when the way is free, opening Onemory again shows the memory"
  Stop-App

  Write-Host "`nInstalling over a running app"
  Start-App
  Check (Wait-Until 60 { Test-Healthy }) "it starts again with the memory on"
  Stop-Process -Id (Get-Server).pid -Force
  Check (Wait-Until 60 { Test-Healthy }) "a memory that ends by itself is started again"
  # Claude Desktop keeps one of these for as long as it is open.
  $Bridge = Start-Process -FilePath $Node -ArgumentList "-e", "setInterval(Date,1000)" -PassThru -WindowStyle Hidden
  Check ((Invoke-Program $Installer @("/S") 300) -eq 0) "the installer ends well while Onemory and a tool use the app"
  Check ($Bridge.HasExited -and -not (Get-Running "onemory-desktop")) "it closed both"
  Check ((& $Node --version) -match "^v\d+") "the new files are whole"
  Check ((Get-Value $RunKey "Onemory") -eq $Run) "it still opens at login"
  Start-App
  Check (Wait-Until 60 { Get-Dashboard }) "the app starts after the update, with the memory in the window"
  Save-Picture "6-after-update" 1000
  Check ((Invoke-Memory "/count").count -ge 1) "and the memory is still there"

  Write-Host "`nUninstalling while it runs"
  # Uninstalling takes the app's log away.
  $KeptLog = Join-Path $Pictures "onemory.log"
  Copy-Item (Join-Path $App "logs\onemory.log") $KeptLog -ErrorAction SilentlyContinue
  $null = Invoke-Program (Join-Path $App "uninstall.exe") @("/S") 300
  # It goes on in a copy of itself.
  Check (Wait-Until 180 { -not (Test-Path $UninstallKey) }) "Windows no longer lists it"
  Check (Wait-Until 30 { -not (Test-Path $App) }) "the app is gone from $App"
  if (Test-Path $App) { Get-ChildItem -Recurse -Force $App | Select-Object -First 20 -ExpandProperty FullName }
  Check (-not (Get-Running "onemory-desktop") -and -not (Get-Running "onemory-node")) "nothing of it runs"
  Check (-not (Get-Value $RunKey "Onemory")) "it no longer opens at login"
  Check (-not (Test-Path $Link)) "it is gone from the Start menu"
  foreach ($File in $ClaudeDesktop, $ClaudeCode, $Cursor, $Codex, $ClaudeHooks) {
    $Text = Get-Content -Raw $File
    Check ($Text.Contains("mine") -and -not $Text.Contains("onemory")) "$File is as it was before Onemory"
  }
  Check ((Test-Path (Join-Path $Data "memory.db")) -and (Test-Path (Join-Path $Data "token"))) "the memories are still in $Data"
} catch {
  Check $false "it went on to the end: $_ $($_.ScriptStackTrace)"
} finally {
  if ($Administrator) { Remove-Item -Recurse -Force $PortKey -ErrorAction SilentlyContinue }
}

if ($script:Failed) {
  $null = Save-Screen "9-at-the-end"
  Get-Windows | ForEach-Object { Write-Host "window '$($_.Title)', $($_.Kind), $($_.Width) x $($_.Height)" }
  # The app has no log when it had nothing to say. It takes keys and addresses out of it. The memory in here is the one made above.
  foreach ($Log in $KeptLog, (Join-Path $App "logs\onemory.log"), (Join-Path $Data "logs\onemory.log")) {
    if ($Log -and (Test-Path $Log)) { Write-Host "`n$Log"; Get-Content $Log -Tail 60 } else { Write-Host "`nThere is no $Log" }
  }
  Write-Host "`n$($script:Failed) FAILED"
  exit 1
}
Write-Host "`nEverything ok"
exit 0
