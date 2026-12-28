<#
  For tests/run-all.py (area C): what Save-State.ps1 records and what Undo may restore, computed by the playbook's own
  functions (DomainOS-Common.ps1: Get-DomainOSPlaybookItems, New-DomainOSAllowListLines) on the real task files.
      pwsh -NoProfile -File Items.ps1 <Executables dir> <Tasks dir>
#>
param([string]$Exe, [string]$Tasks)
$ErrorActionPreference = 'Stop'
if (-not $env:ProgramData) { $env:ProgramData = [IO.Path]::GetTempPath() }
. (Join-Path $Exe 'DomainOS-Common.ps1')
$items = @(Get-DomainOSPlaybookItems $Tasks | ForEach-Object { [pscustomobject]@{ kind = $_.kind; path = $_.path; name = $_.name } })
$allow = @(New-DomainOSAllowListLines $Tasks)
[ordered]@{
    items = $items
    allow = $allow
    legacyServices = @($DomainOSLegacyServices)
    legacyTasks = @($DomainOSLegacyTasks)
    legacyRegistry = @($DomainOSLegacyRegistry | ForEach-Object { , @($_[0], $_[1]) })
    # entries with a third element: Restore-Defaults.ps1 puts them back only while they hold this DWORD (2.5.6)
    legacyGuarded = @($DomainOSLegacyRegistry | Where-Object { @($_).Count -ge 3 } | ForEach-Object { , @($_[0], $_[1], $_[2]) })
    # 2.5.11: dropped values (path, name, type, data ...), values only Undo touches, services that came back under an option
    dropped = @($DomainOSDroppedRegistry | ForEach-Object { , @($_ | ForEach-Object { [string]$_ }) })
    undoOnly = @($DomainOSUndoOnlyRegistry | ForEach-Object { , @($_[0], $_[1]) })
    returnedServices = $DomainOSReturnedServices
    optionServices = $DomainOSOptionServices
    keptApps = @($DomainOSKeptApps)
    earlierData = @($DomainOSEarlierData.Keys)
    optionAlias = $DomainOSOptionAlias
    # every task-file item with its option, as Restore-Defaults.ps1 reads it
    full = @(Get-DomainOSPlaybookItems $Tasks)
} | ConvertTo-Json -Depth 5 -Compress
