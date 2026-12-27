# Temporary: holds the app's WebView2 folder with other arguments than the app's, as a different version would.
param([string]$Library, [int]$Seconds)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -Path "$Library\Microsoft.Web.WebView2.Core.dll"
$Pump = { param($Task) while (-not $Task.IsCompleted) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 }; $Task.GetAwaiter().GetResult() }
$Form = New-Object Windows.Forms.Form; $null = $Form.Handle
$Options = New-Object Microsoft.Web.WebView2.Core.CoreWebView2EnvironmentOptions "--disable-features=SomethingElse"
$Environment = & $Pump ([Microsoft.Web.WebView2.Core.CoreWebView2Environment]::CreateAsync($null, "$env:LOCALAPPDATA\dev.onemory.desktop", $Options))
$Controller = & $Pump ($Environment.CreateCoreWebView2ControllerAsync($Form.Handle))
"held" | Set-Content "$env:TEMP\held.txt"
$End = (Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $End) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 }
$Controller.Close()
