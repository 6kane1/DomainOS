<#
  Domain OS — gives Windows Update back its stock behaviour: feature updates, drivers from Windows Update and
  automatic restarts (Start > Domain OS > "Give Windows Update back its defaults"). Security updates were never switched off.
  The two options are also taken out of the record of chosen options (HKLM\SOFTWARE\Domain OS\Options), so Check Domain
  OS no longer expects them and the next install offers them unticked.
  What stays until Undo: no Insider builds and no feature experiments (PreviewBuilds), updates only from Microsoft's
  servers (Delivery Optimization). The text at the end says so.
  Every value is read back; exit code 1 when one is still there.
#>
$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$search = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'
$options = 'HKLM:\SOFTWARE\Domain OS\Options'
$gone = @(
    @($wu, 'TargetReleaseVersion'), @($wu, 'ProductVersion'), @($wu, 'TargetReleaseVersionInfo'), @($wu, 'ExcludeWUDriversInQualityUpdate'),
    @("$wu\AU", 'NoAutoRebootWithLoggedOnUsers'), @("$wu\AU", 'AUPowerManagement'),
    @($options, 'updates-no-feature'), @($options, 'updates-no-drivers')
)
function Test-Value([string]$key, [string]$name) { $k = Get-Item -LiteralPath $key; return [bool]($k -and $k.GetValueNames() -contains $name) }
foreach ($g in $gone) { if (Test-Value $g[0] $g[1]) { Remove-ItemProperty -LiteralPath $g[0] -Name $g[1] -Force } }
if (-not (Test-Path -LiteralPath $search)) { New-Item -Path $search -Force | Out-Null }
Set-ItemProperty -LiteralPath $search -Name 'SearchOrderConfig' -Value 1 -Type DWord
$left = @($gone | Where-Object { Test-Value $_[0] $_[1] } | ForEach-Object { "$($_[0])\$($_[1])" })
if ((Get-ItemProperty -LiteralPath $search -Name 'SearchOrderConfig').SearchOrderConfig -ne 1) { $left += "$search\SearchOrderConfig" }
if ($left.Count) {
    Write-Host "FAILED: not everything could be put back: $($left -join '; ')"
    Start-Sleep -Seconds 12
    exit 1
}
Write-Host 'Feature updates, drivers and restarts are back to the Windows defaults. Open Settings > Windows Update and press "Check for updates".'
Write-Host 'Still set by Domain OS until you run Undo Domain OS: no Insider preview builds, no feature experiments, and updates come only from Microsoft (not from other PCs).'
Start-Sleep -Seconds 10
exit 0
