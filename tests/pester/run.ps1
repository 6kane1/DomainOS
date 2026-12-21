# Runs the Pester tests of this folder with the Pester copy in tests/.vendor; writes NUnit XML for run-all.py.
param([string]$Out, [string[]]$Path = @($PSScriptRoot))
$ErrorActionPreference = 'Stop'
$vendor = Join-Path $PSScriptRoot '..\.vendor\Pester'
$mod = Get-ChildItem -LiteralPath $vendor -Filter Pester.psd1 -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($mod) { Import-Module $mod.FullName -Force } else { Import-Module Pester -MinimumVersion 5.0 -Force }
# The property tests (UndoRoundTrip.Tests.ps1) run their cases in background jobs: started here, before Pester, so
# they work while the other test files run; the test file collects them (alone, it starts them itself).
$prop = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'UndoRoundTrip.Tests.ps1'))
$here = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\', '/')
if (@($Path | Where-Object { $f = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $_).Path).TrimEnd('\', '/'); $f -eq $here -or $f -eq $prop }).Count -gt 0) {
    . (Join-Path $PSScriptRoot 'UndoRoundTrip.Engine.ps1')
    $global:DosPropRun = Start-DosPropRun (Get-DosPropSettings)
}
$c = New-PesterConfiguration
$c.Run.Path = $Path
$c.Run.PassThru = $true
$c.Output.Verbosity = 'Normal'
if ($Out) { $c.TestResult.Enabled = $true; $c.TestResult.OutputFormat = 'NUnitXml'; $c.TestResult.OutputPath = $Out }
$r = Invoke-Pester -Configuration $c
# No result object (Pester itself failed, e.g. writing the report) counts as a failure, never as a pass.
if (-not $r) { Write-Host 'Pester returned no result: FAILED'; exit 1 }
exit $(if ($r.FailedCount -gt 0 -or $r.FailedBlocksCount -gt 0 -or $r.FailedContainersCount -gt 0) { 1 } else { 0 })
