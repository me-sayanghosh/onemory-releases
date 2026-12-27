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
Add-Type -AssemblyName System.Drawing
Add-Type -Namespace Try -Name Screen -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out RECT rect);
public struct RECT { public int Left, Top, Right, Bottom; }
'@
$null = [Try.Screen]::SetProcessDPIAware()
function Save-Picture([string]$Name) {
  $Shown = Wait-Until 30 { Get-Running "onemory-desktop" | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1 }
  if (-not $Shown) { Check $false "a window is there for the picture $Name"; return }
  $null = [Try.Screen]::SetForegroundWindow($Shown.MainWindowHandle)
  Start-Sleep -Seconds 3
  $Rect = New-Object Try.Screen+RECT
  $null = [Try.Screen]::GetWindowRect($Shown.MainWindowHandle, [ref]$Rect)
  $Size = New-Object Drawing.Size(($Rect.Right - $Rect.Left), ($Rect.Bottom - $Rect.Top))
  $Picture = New-Object Drawing.Bitmap($Size.Width, $Size.Height)
  $Graphics = [Drawing.Graphics]::FromImage($Picture)
  $Graphics.CopyFromScreen($Rect.Left, $Rect.Top, 0, 0, $Size)
  $Picture.Save((Join-Path $Pictures "$Name.png"), [Drawing.Imaging.ImageFormat]::Png)
  # One colour all over is a window that shows nothing.
  $Colours = @{}
  for ($x = 10; $x -lt $Size.Width; $x += 23) { for ($y = 40; $y -lt $Size.Height; $y += 23) { $Colours[$Picture.GetPixel($x, $y).ToArgb()] = 1 } }
  Check ($Colours.Count -gt 5) "the window shows something, see $Name.png ($($Size.Width) x $($Size.Height), $($Colours.Count) colours)"
  $Graphics.Dispose(); $Picture.Dispose()
}
function Start-App {
  $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--remote-debugging-port=$Port"
  try { Start-Process -FilePath $Desktop } finally { Remove-Item Env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS }
}

# Before anything: this is no place to run it when somebody uses Onemory here.
foreach ($Path in $App, $Data, $Settings) {
  if (Test-Path $Path) { Write-Host "FAILED  $Path is there already. This is for a computer where Onemory never was"; exit 1 }
}
$Installer = (Resolve-Path $Installer).Path
if (-not $TryApp) { $TryApp = @("try-app.mjs", "..\try-app.mjs") | ForEach-Object { Join-Path $PSScriptRoot $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1 }
$null = New-Item -ItemType Directory -Force $Pictures
Write-Host "PowerShell $($PSVersionTable.PSVersion) on $([Environment]::OSVersion.VersionString)"

# What a person with these tools has, with something of their own in each.
Write-Text $ClaudeDesktop '{"mcpServers":{"mine":{"command":"C:\\tools\\mine.exe"}}}'
Write-Text $ClaudeCode '{"mcpServers":{"mine":{"command":"mine"}}}'
Write-Text $ClaudeHooks '{"model":"mine"}'
Write-Text $Cursor '{"mcpServers":{"mine":{"command":"mine"}}}'
Write-Text $Codex "[mcp_servers.mine]`ncommand = 'C:\tools\mine.exe'`n"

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
  Get-Running "onemory-desktop" | Stop-Process -Force

  Write-Host "`nThe first start"
  Start-App
  Save-Picture "1-welcome"
  & $Node (Join-Path $PSScriptRoot "try-windows-app.mjs") $Port first
  Check ($LASTEXITCODE -eq 0) "the app does what its buttons say"
  Check (Test-Healthy) "the memory runs, in $Data"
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
  Save-Picture "2-memory"
  $OldPid = (Get-Server).pid
  Get-Running "onemory-desktop" | Stop-Process -Force
  Check (Wait-Until 15 { -not (Get-Process -Id $OldPid -ErrorAction SilentlyContinue) }) "the memory ends when the app is killed"
  Check (-not (Test-Path (Join-Path $Data "server.json"))) "and closes its files before it does"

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
  Check (Wait-Until 60 { Test-Healthy }) "the app starts after the update"
  Check ((Invoke-Memory "/count").count -ge 1) "and the memory is still there"

  Write-Host "`nUninstalling while it runs"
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
}

if ($script:Failed) {
  # The app takes keys and addresses out of its log. The memory in here is the one made above.
  foreach ($Log in (Join-Path $App "logs\onemory.log"), (Join-Path $Data "logs\onemory.log")) {
    if (Test-Path $Log) { Write-Host "`n$Log"; Get-Content $Log -Tail 60 }
  }
  Write-Host "`n$($script:Failed) FAILED"
  exit 1
}
Write-Host "`nEverything ok"
exit 0
