<#
  Domain OS — shared helpers, dot-sourced by the scripts that write or read %ProgramData%\Domain OS:
      . (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
  Copied next to the tools in Program Files\Domain OS\Tools by Install-DomainOS.ps1 -Part Tools.

  Why: the folder holds the saved state that "Undo Domain OS" and the installer later use with administrator
  (or TrustedInstaller) rights. Under ProgramData every user could create files there, so a standard account
  could plant an "original state" that an administrator would then write back. So:
    - Protect-DomainOSData gives the folder its own access list: inheritance off, SYSTEM and Administrators full
      control, Users read & execute only. Accounts are named by their SIDs (works on every display language).
      On an existing folder (an upgrade) a foreign owner or extra write rights are reset, links inside are removed.
    - Test-DomainOSFile accepts a saved file only when its owner is SYSTEM, Administrators, TrustedInstaller or an
      account in the local Administrators group (steps run "as the current user, elevated" give files the user's
      own account as owner). Files a standard account created keep that account as owner, so they are refused (and
      the refusal logged). Protect-DomainOSData gives files of administrator accounts to the Administrators group.
    - Get-DomainOSAllowList: the registry values, services and scheduled tasks Undo may restore are the ones the
      playbook's own task files can touch (plus what earlier versions touched), nothing else.
    - Import-DomainOSRegFile reads a saved .reg export value by value and writes only under the expected key,
      instead of handing the file to reg.exe import.
  Windows PowerShell 5.1 syntax only.
#>

$DomainOSData = Join-Path $env:ProgramData 'Domain OS'
$DomainOSSidSystem = 'S-1-5-18'
$DomainOSSidAdmins = 'S-1-5-32-544'
$DomainOSSidUsers = 'S-1-5-32-545'
$DomainOSSidTrustedInstaller = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
$DomainOSTrustedOwners = @($DomainOSSidSystem, $DomainOSSidAdmins, $DomainOSSidTrustedInstaller)
# Rights that let someone change a file or folder: write/append data, create files/folders, extended attributes,
# delete children, attributes, delete, change permissions, take ownership, plus GENERIC_WRITE / GENERIC_ALL.
$DomainOSWriteRights = [long]0x500D0156

# Items earlier versions of the playbook changed and this one no longer touches (checked against every released
# .apbx). Restore-Defaults.ps1 puts them back on install; Undo may restore them from a state saved by such a version.
$DomainOSLegacyServices = @(
    'DPS', 'WdiSystemHost', 'WdiServiceHost', 'TroubleshootingSvc', 'diagsvc', 'diagnosticshub.standardcollector.service',
    'wercplsupport', 'pla', 'Wecsvc',
    'OneSyncSvc', 'CloudIdSvc', 'CloudBackupRestoreSvc', 'CldFlt', 'fhsvc', 'DusmSvc', 'DSSvc', 'ShellHWDetection', 'svsvc', 'SEMgrSvc',
    'Ndu', 'bam', 'dam', 'AcpiPmi', 'acpipagr', 'acpitime', 'PRM', 'kdnic', 'intelpmt', 'Beep',
    'RetailDemo', 'Fax', 'WMPNetworkSvc', 'wisvc', 'WpcMonSvc', 'PhoneSvc', 'RemoteRegistry',
    'Spooler', 'PrintNotify', 'PrintWorkflowUserSvc', 'stisvc', 'usbprint', 'McpManagementService', 'PrintScanBrokerService',
    'PrintDeviceConfigurationService', 'bthserv', 'BTAGService', 'BthAvctpSvc',
    'TrkWks'
)
# Services an earlier version switched off for everybody (or under another tick), left alone later, and which an OPTION of
# this version can switch off again: the first version that no longer touched them. Restore-Defaults.ps1 puts one back
# only when a version older than that was applied on this PC and no ticked option switches it off now: a Spooler or
# MapsBroker the user switched off himself stays off.
$DomainOSReturnedServices = @{
    'Spooler' = '1.5.9'; 'PrintNotify' = '1.5.9'; 'PrintWorkflowUserSvc' = '1.5.9'; 'Fax' = '1.5.9'; 'MapsBroker' = '2.3.0'
}
# Services an OPTION of an earlier version switched off and no version since touches: the option, and the first version
# without it. Put back only when that option was on in such a version, so what the user switched off himself stays off.
$DomainOSOptionServices = @{ 'BcastDVRUserService' = @('svc-no-sensors', '2.5.18') }
# Tasks Domain OS does not touch, but Windows itself switches off once the policy AllowFindMyDevice = 0 is there (seen in the
# round trip on Windows of 2026-12-14: three of them stayed off after Undo). Save-State.ps1 records them, Undo switches them
# on again. They are on the allow-list through $DomainOSLegacyTasks.
$DomainOSFollowTasks = @('IntegrityCheck', 'RegisterDeviceAccountChange', 'RegisterDevicePolicyChange', 'RegisterDeviceProtectionStateChanged',
    'RegisterDeviceSettingChange', 'RegisterUserDevice' | ForEach-Object { "\Microsoft\Windows\DeviceDirectoryClient\$_" })
$DomainOSLegacyTasks = @(
    '\Microsoft\Windows\Flighting\OneSettings\RefreshCache',
    '\Microsoft\Windows\Sustainability\PowerGridForecastTask',
    '\Microsoft\Windows\ConsentUX\UnifiedConsent\UnifiedConsentSyncTask',
    '\Microsoft\Windows\DeviceDirectoryClient\IntegrityCheck',
    '\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceAccountChange',
    '\Microsoft\Windows\DeviceDirectoryClient\RegisterDevicePolicyChange',
    '\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceProtectionStateChanged',
    '\Microsoft\Windows\DeviceDirectoryClient\RegisterDeviceSettingChange',
    '\Microsoft\Windows\DeviceDirectoryClient\RegisterUserDevice',
    '\Microsoft\Windows\Diagnosis\UnexpectedCodepath',
    '\Microsoft\Windows\Hotpatch\Monitoring',
    '\Microsoft\Windows\Work Folders\Work Folders Logon Synchronization',
    '\Microsoft\Windows\Work Folders\Work Folders Maintenance Work',
    '\Microsoft\Windows\NetTrace\GatherNetworkInfo',
    # 1.6.6-2.2.4, dropped in 2.3.0
    '\Microsoft\Windows\Application Experience\PcaPatchDbTask',
    '\Microsoft\Windows\Maps\MapsToastTask'
)
$DomainOSLegacyRegistry = @(
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU', 'NoAutoRebootWithLoggedOnUsers'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU', 'AUPowerManagement'),
    # Versions 1.4.0-2.1.0 set the Domain OS wallpaper through these values.
    @('HKCU\Control Panel\Desktop', 'Wallpaper'),
    @('HKCU\Control Panel\Desktop', 'WallpaperStyle'),
    @('HKCU\Control Panel\Desktop', 'TileWallpaper'),
    # Versions 2.5.4-2.5.5 set the long DPC thresholds (REG_DWORD 50 / 2), removed in 2.5.6. A third element is the
    # DWORD Domain OS wrote: Restore-Defaults.ps1 puts such a value back only while it still holds exactly that data
    # (a value the user changed since is left alone), and a failure there never stops the install.
    @('HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Kernel', 'LongDpcRuntimeThreshold', 50),
    @('HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Kernel', 'LongDpcQueueThreshold', 2)
)
# Values a released version (test builds included) set and this one does not: path, name, type, every data Domain OS
# wrote. Restore-Defaults.ps1 puts the saved original back on an install only while the value still holds one of these
# data (so a later choice of the user stays) and only when the saved state has an entry for it. Append-only: a value that
# leaves the task files goes here. tests/data/touched-ever.txt holds everything any version touched, and
# tests/lib/areas_playbook.py fails when an item is neither in the task files nor on a list of this file.
$DomainOSDroppedRegistry = @(
    # 1.6.6-2.2.4, dropped in 2.3.0
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'HistoricalCaptureEnabled', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'AudioCaptureEnabled', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'CursorCaptureEnabled', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'MicrophoneCaptureEnabledByDefault', 'DWord', '0'),
    @('HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\SQMLogger', 'Start', 'DWord', '0'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection', 'AllowDeviceNameInTelemetry', 'DWord', '0'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection', 'DisableTelemetryOptInChangeNotification', 'DWord', '1'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat', 'DisableInventory', 'DWord', '1'),
    @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Communications', 'ConfigureChatAutoInstall', 'DWord', '0'),
    @('HKLM\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe', 'BlockedOobeUpdaters', 'String', '["MS_Outlook"]'),
    # Dropped in 2.5.16: no part of Windows 11 26300 reads them.
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat', 'AITEnable', 'DWord', '0'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports', 'PreventHandwritingErrorReports', 'DWord', '1'),
    @('HKLM\SOFTWARE\Policies\Microsoft\Windows\TabletPC', 'PreventHandwritingDataSharing', 'DWord', '1'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SilentInstalledAppsEnabled', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'PreInstalledAppsEverEnabled', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'OemPreInstalledAppsEnabled', 'DWord', '0'),
    # The look of 2.5.8 (theme-dark, theme-light), not taken over.
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'EnableTransparency', 'DWord', '1', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'ColorPrevalence', 'DWord', '0'),
    @('HKCU\Control Panel\Desktop', 'AutoColorization', 'DWord', '0'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent', 'AccentColorMenu', 'DWord', '4285951592', '4279768081'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent', 'StartColorMenu', 'DWord', '4285951592', '4279768081'),
    @('HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent', 'AccentPalette', 'Binary',
        'F5F5F700A1A1AA00A1A1AA00686E76003F3F4600111418000B0B0C00686E7600', '686E76003F3F46003F3F460011141800111418000B0B0C0008080A0011141800'),
    @('HKCU\Software\Microsoft\Windows\DWM', 'AccentColor', 'DWord', '4285951592', '4279768081'),
    @('HKCU\Software\Microsoft\Windows\DWM', 'ColorizationColor', 'DWord', '3295178358', '3289453592'),
    @('HKCU\Software\Microsoft\Windows\DWM', 'ColorPrevalence', 'DWord', '0', '1')
)
# 1.6.6-2.5.10 wrote these firewall values under ControlSet001; privacy.yml uses CurrentControlSet now (the same key on
# nearly every PC). Undo may still restore the old paths; an install does not touch them, because putting back an original
# "firewall off" there would switch the firewall off for a moment on an update.
$DomainOSUndoOnlyRegistry = @(
    @('HKLM\SYSTEM\ControlSet001\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile', 'DisableNotifications'),
    @('HKLM\SYSTEM\ControlSet001\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile', 'EnableFirewall'),
    @('HKLM\SYSTEM\ControlSet001\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile', 'DisableNotifications'),
    @('HKLM\SYSTEM\ControlSet001\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile', 'EnableFirewall')
)
# Other data earlier versions wrote for a value that is still in the task files: such a value is Domain OS's too when its
# option is unticked.
$DomainOSEarlierData = @{
    'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate|TargetReleaseVersionInfo' = @('24H2', '25H2')
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize|AppsUseLightTheme' = @('1')
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize|SystemUsesLightTheme' = @('1')
}
# Options of earlier versions that are no longer offered, as the options that set the same things now (2.5.8 had one
# choice of three looks instead of "wallpaper" and "ui-dark").
$DomainOSOptionAlias = @{ 'theme-dark' = @('wallpaper', 'ui-dark'); 'theme-light' = @('wallpaper', 'ui-dark'); 'theme-keep' = @() }

# A message goes to the calling script's log when it has one (every Domain OS script defines Write-Log).
function Write-DomainOSNote([string]$Text) {
    if (Get-Command -Name 'Write-Log' -CommandType Function -ErrorAction SilentlyContinue) { Write-Log $Text } else { Write-Host $Text }
}

function Test-DomainOSAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Starts the script again with administrator rights (UAC) and the same switches and values, -WhatIf included.
# Returns $true when the caller must exit (a new elevated copy was started, or the user declined).
function Start-DomainOSElevated([string]$Script, $Bound) {
    if (Test-DomainOSAdmin) { return $false }
    $line = "-NoProfile -ExecutionPolicy Bypass -File `"$Script`""
    if ($Bound) {
        foreach ($k in @($Bound.Keys)) {
            $v = $Bound[$k]
            if ($v -is [System.Management.Automation.SwitchParameter]) { if ($v.IsPresent) { $line += " -$k" } }
            elseif ($v -is [bool]) { if ($v) { $line += " -$k" } }
            elseif ($null -ne $v) { $line += " -$k `"$v`"" }
        }
    }
    try { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList $line -Verb RunAs | Out-Null }
    catch { Write-Host "Administrator rights are needed and were not given: nothing was changed. ($($_.Exception.Message))" }
    return $true
}

# A click into a console window starts "Select" (QuickEdit) mode and PAUSES the script until Esc: users take that for a
# hang. Undo and Check switch QuickEdit off for their own window (best effort, nothing else changes).
function Disable-DomainOSQuickEdit {
    try {
        if (-not ('DomainOS.ConMode' -as [type])) {
            Add-Type -ErrorAction Stop -Namespace DomainOS -Name ConMode -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int h);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out uint m);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, uint m);
'@
        }
        $h = [DomainOS.ConMode]::GetStdHandle(-10)   # STD_INPUT_HANDLE
        [uint32]$m = 0
        if ([DomainOS.ConMode]::GetConsoleMode($h, [ref]$m)) {
            [void][DomainOS.ConMode]::SetConsoleMode($h, [uint32](($m -band 0xFFFFFFBF) -bor 0x80))   # -ENABLE_QUICK_EDIT_MODE, +ENABLE_EXTENDED_FLAGS
        }
    } catch { }
}

function Get-DomainOSOwner([string]$Path) {
    try { return (Get-Acl -LiteralPath $Path -ErrorAction Stop).GetOwner([Security.Principal.SecurityIdentifier]).Value } catch { return $null }
}

# The owners whose files count as written by Domain OS: SYSTEM, Administrators, TrustedInstaller, and every account
# that is a member of the local Administrators group. Why the accounts: the playbook runs some steps "as the current
# user, elevated", and Windows gives files made that way the user's own account as owner (versions up to 2.1.2
# saved the whole state like that). Such an account can change anything on the PC anyway; the protection is against
# STANDARD accounts planting files, and those are never in this list. Read once per script.
$script:DomainOSAdminSids = $null
function Get-DomainOSAdminSids {
    if ($null -ne $script:DomainOSAdminSids) { return $script:DomainOSAdminSids }
    $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($x in $DomainOSTrustedOwners) { [void]$set.Add($x) }
    $listed = $false
    try {
        foreach ($m in @(Get-LocalGroupMember -SID $DomainOSSidAdmins -ErrorAction Stop)) { if ($m.SID) { [void]$set.Add($m.SID.Value) } }
        $listed = $true
    } catch { }
    if (-not $listed) {
        # Get-LocalGroupMember fails when the group holds an account it cannot resolve (e.g. a removed or Entra ID
        # account): the older WinNT interface lists the members' SIDs directly.
        try {
            $name = (New-Object Security.Principal.SecurityIdentifier($DomainOSSidAdmins)).Translate([Security.Principal.NTAccount]).Value.Split('\')[-1]
            $group = [ADSI]"WinNT://$env:COMPUTERNAME/$name,group"
            foreach ($m in @($group.Invoke('Members'))) {
                $bytes = $m.GetType().InvokeMember('objectSid', 'GetProperty', $null, $m, $null)
                if ($bytes) { [void]$set.Add((New-Object Security.Principal.SecurityIdentifier([byte[]]$bytes, 0)).Value) }
            }
        } catch { }
    }
    # The account running this script, when it runs as administrator (covers members through a domain group).
    try {
        $me = [Security.Principal.WindowsIdentity]::GetCurrent()
        if ((New-Object Security.Principal.WindowsPrincipal($me)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { [void]$set.Add($me.User.Value) }
    } catch { }
    $script:DomainOSAdminSids = $set
    return $set
}

# True when the file is there, is not a link and belongs to SYSTEM, Administrators, TrustedInstaller or an
# administrator account (Get-DomainOSAdminSids).
function Test-DomainOSFile([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    try { $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop } catch { Write-DomainOSNote "Refused $Path ($($_.Exception.Message))"; return $false }
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { Write-DomainOSNote "Refused $Path`: it is a link, not a saved file"; return $false }
    $owner = Get-DomainOSOwner $Path
    if (-not $owner -or -not (Get-DomainOSAdminSids).Contains($owner)) {
        Write-DomainOSNote "Refused $Path`: its owner ($owner) is not SYSTEM, Administrators, TrustedInstaller or an administrator account, so it was not written by Domain OS. It is left as it is and not used."
        return $false
    }
    return $true
}

function New-DomainOSRule([string]$Sid, [System.Security.AccessControl.FileSystemRights]$Rights, [bool]$Container) {
    $id = New-Object Security.Principal.SecurityIdentifier($Sid)
    $inherit = if ($Container) { [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit' } else { [System.Security.AccessControl.InheritanceFlags]::None }
    return New-Object System.Security.AccessControl.FileSystemAccessRule($id, $Rights, $inherit, [System.Security.AccessControl.PropagationFlags]::None, [System.Security.AccessControl.AccessControlType]::Allow)
}

# Ownership to Administrators. takeown.exe enables the privilege it needs; /A = the Administrators group.
function Set-DomainOSOwner([string]$Path) {
    & (Join-Path $env:SystemRoot 'System32\takeown.exe') /F $Path /A 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "could not take ownership of $Path (takeown exit code $LASTEXITCODE)" }
}

# A folder's own access list: inheritance off, SYSTEM and Administrators full control, plus $Readers with read &
# execute. Only the access list is written (the owner is not part of the object, so it is not touched).
function Set-DomainOSFolderAcl([string]$Path, [string[]]$Readers) {
    $acl = New-Object System.Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $acl.AddAccessRule((New-DomainOSRule $DomainOSSidSystem 'FullControl' $true))
    $acl.AddAccessRule((New-DomainOSRule $DomainOSSidAdmins 'FullControl' $true))
    foreach ($r in $Readers) { $acl.AddAccessRule((New-DomainOSRule $r 'ReadAndExecute, Synchronize' $true)) }
    [System.IO.Directory]::SetAccessControl($Path, $acl)
}

# Explicit entries that give anyone but SYSTEM / Administrators / TrustedInstaller write rights are removed.
function Remove-DomainOSWriteAces($Item) {
    $acl = Get-Acl -LiteralPath $Item.FullName -ErrorAction Stop
    $bad = @($acl.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) | Where-Object {
        $_.AccessControlType -eq 'Allow' -and
        ($DomainOSTrustedOwners -notcontains $_.IdentityReference.Value) -and
        (([long]$_.FileSystemRights -band $DomainOSWriteRights) -ne 0)
    })
    if ($bad.Count -eq 0) { return }
    foreach ($r in $bad) { [void]$acl.RemoveAccessRuleSpecific($r) }
    if ($Item.PSIsContainer) { [System.IO.Directory]::SetAccessControl($Item.FullName, $acl) } else { [System.IO.File]::SetAccessControl($Item.FullName, $acl) }
    Write-DomainOSNote "Write rights of other accounts removed from $($Item.FullName)"
}

# Walks the folder without following links: links are deleted, folders with a foreign owner are taken over by
# Administrators, files of an administrator account are given to the Administrators group, extra write entries are
# removed. Files of any other (standard) account are left alone: Test-DomainOSFile refuses them.
function Repair-DomainOSTree([string]$Dir) {
    foreach ($child in @(Get-ChildItem -LiteralPath $Dir -Force -ErrorAction SilentlyContinue)) {
        $p = $child.FullName
        if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            if ($child.PSIsContainer) { [System.IO.Directory]::Delete($p) } else { [System.IO.File]::Delete($p) }
            Write-DomainOSNote "A link inside the Domain OS data folder was removed: $p"
            continue
        }
        $owner = Get-DomainOSOwner $p
        if ($DomainOSTrustedOwners -notcontains $owner) {
            if ($child.PSIsContainer) {
                Set-DomainOSOwner $p
                $acl = Get-Acl -LiteralPath $p -ErrorAction Stop
                foreach ($r in @($acl.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]))) { [void]$acl.RemoveAccessRuleSpecific($r) }
                $acl.SetAccessRuleProtection($false, $false)
                [System.IO.Directory]::SetAccessControl($p, $acl)
                Write-DomainOSNote "Folder $p had the owner $owner`: ownership given to Administrators, permissions inherited again"
            } elseif ($owner -and (Get-DomainOSAdminSids).Contains($owner)) {
                # Written by an administrator account (older versions saved the state as the user, elevated):
                # the owner becomes the Administrators group and other accounts' write rights go.
                try {
                    Set-DomainOSOwner $p
                    Remove-DomainOSWriteAces (Get-Item -LiteralPath $p -Force)
                } catch { Write-DomainOSNote "File $p (owner: the administrator account $owner) could not be given to Administrators: $($_.Exception.Message); it is still used" }
            } else {
                Write-DomainOSNote "File $p has the owner $owner (not an administrator account): left as it is, never used by Domain OS"
                continue
            }
        } else {
            try { Remove-DomainOSWriteAces $child } catch { Write-DomainOSNote "Permissions of $p could not be checked: $($_.Exception.Message)" }
        }
        if ($child.PSIsContainer) { Repair-DomainOSTree $p }
    }
}

# Creates %ProgramData%\Domain OS (or repairs it) with the protected access list described at the top.
# Throws when the folder cannot be made safe; callers that change the system stop then.
function Protect-DomainOSData {
    if (-not (Test-DomainOSAdmin)) { throw 'administrator rights are needed to write the Domain OS data folder' }
    if (-not (Test-Path -LiteralPath $DomainOSData)) { New-Item -ItemType Directory -Path $DomainOSData -Force | Out-Null }
    $root = Get-Item -LiteralPath $DomainOSData -Force
    if (-not $root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "$DomainOSData is a link or a file, not a folder: refused. Remove it and run again."
    }
    $owner = Get-DomainOSOwner $DomainOSData
    if ($DomainOSTrustedOwners -notcontains $owner) {
        Set-DomainOSOwner $DomainOSData
        Write-DomainOSNote "$DomainOSData had the owner $owner`: ownership given to Administrators"
    }
    # Sub-folders with a foreign owner first, so the new inherited permissions can reach them.
    Repair-DomainOSTree $DomainOSData
    try { Set-DomainOSFolderAcl $DomainOSData @($DomainOSSidUsers) }
    catch {
        # Passing the new inherited entries down can fail on a file another account owns; the folder itself counts.
        $check = Get-Acl -LiteralPath $DomainOSData
        if (-not $check.AreAccessRulesProtected) { throw "the permissions of $DomainOSData could not be set: $($_.Exception.Message)" }
        Write-DomainOSNote "Permissions set on $DomainOSData; some files inside could not take them: $($_.Exception.Message)"
    }
}

# A folder only one account (plus SYSTEM and Administrators) can read, for that account's personal files
# (the saved wallpaper). Created inside the protected data folder.
function New-DomainOSPrivateFolder([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -ItemType Directory -Path $Path -Force | Out-Null }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "$Path is a link: refused" }
    if ($DomainOSTrustedOwners -notcontains (Get-DomainOSOwner $Path)) { Set-DomainOSOwner $Path }
    $user = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    Set-DomainOSFolderAcl $Path @($user)
}

# ---- the items the playbook can touch -------------------------------------------------------------------------
# Reads the playbook's task files the same way Save-State.ps1 always did (single-line flow style of the actions).
# kind R = registry value, S = service, T = scheduled task; with the option and what the action writes (data / type,
# start type), so Restore-Defaults.ps1 knows what belongs to an option that is no longer ticked.
# Values under HKLM\SOFTWARE\Domain OS are left out: that key is Domain OS' own record (Tasks\options.yml writes the
# chosen options there), not a Windows setting, so it is neither saved for Undo nor on Undo's allow-list.
function Get-DomainOSPlaybookItems([string]$TasksDir) {
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($yml in @(Get-ChildItem -LiteralPath $TasksDir -Filter '*.yml' -ErrorAction Stop | Sort-Object Name)) {
        foreach ($line in Get-Content -LiteralPath $yml.FullName -Encoding UTF8 -ErrorAction Stop) {
            if ($line.TrimStart().StartsWith('#')) { continue }
            $item = $null
            if ($line -match "!registryValue:\s*\{path:\s*'([^']+)',\s*value:\s*'([^']+)'") {
                if ($Matches[1] -like 'HKLM\SOFTWARE\Domain OS*') { continue }
                $item = [pscustomobject]@{ kind = 'R'; path = $Matches[1]; name = $Matches[2]; option = ''; data = ''; type = 'REG_SZ'; operation = ''; startup = $null }
            } elseif ($line -match "!service:\s*\{name:\s*'([^']+)'") {
                $item = [pscustomobject]@{ kind = 'S'; path = ''; name = $Matches[1]; option = ''; data = ''; type = ''; operation = ''; startup = $null }
            } elseif ($line -match "!scheduledTask:\s*\{path:\s*'([^']+)'") {
                $item = [pscustomobject]@{ kind = 'T'; path = $Matches[1]; name = ''; option = ''; data = ''; type = ''; operation = ''; startup = $null }
            }
            if (-not $item) { continue }
            if ($line -match "\boption:\s*'([^']+)'") { $item.option = $Matches[1] }
            if ($line -match "\bdata:\s*'([^']*)'") { $item.data = $Matches[1] }
            if ($line -match '\btype:\s*(\w+)') { $item.type = $Matches[1] }
            if ($line -match '\boperation:\s*(\w+)') { $item.operation = $Matches[1] }
            if ($line -match '\bstartup:\s*(\d)') { $item.startup = [int]$Matches[1] }
            $items.Add($item)
        }
    }
    return $items
}

# The "do not provision again" marks (Appx\AppxAllUserStore\Deprovisioned) the task files add, with their option.
# The marks versions up to 2.2.x set for apps that are kept since then (Spotify, Tips, Cortana, Maps, Mobile devices).
$DomainOSKeptApps = @('SpotifyAB.SpotifyMusic_zpdnekdrzrea0', 'Microsoft.Getstarted_8wekyb3d8bbwe', 'Microsoft.549981C3F5F10_8wekyb3d8bbwe',
    'Microsoft.WindowsMaps_8wekyb3d8bbwe', 'MicrosoftWindows.CrossDevice_cw5n1h2txyewy')
$DomainOSDeprovisionedKey = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned'
function Get-DomainOSDeprovisioned([string]$TasksDir) {
    foreach ($yml in @(Get-ChildItem -LiteralPath $TasksDir -Filter '*.yml' -ErrorAction Stop | Sort-Object Name)) {
        foreach ($line in Get-Content -LiteralPath $yml.FullName -Encoding UTF8 -ErrorAction Stop) {
            if ($line.TrimStart().StartsWith('#') -or $line -notmatch "!registryKey:\s*\{path:\s*'([^']+)\\([^'\\]+)',\s*operation:\s*add") { continue }
            if ($Matches[1] -ne $DomainOSDeprovisionedKey) { continue }
            $mark = $Matches[2]
            [pscustomobject]@{ name = $mark; option = $(if ($line -match "\boption:\s*'([^']+)'") { $Matches[1] } else { '' }) }
        }
    }
}

# A registry value's data as the task files write it: numbers unsigned decimal, binary as hex. For comparing.
function ConvertTo-DomainOSDataText([string]$Kind, $Data) {
    switch ($Kind) {
        'DWord' { return [string][BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Data), 0) }
        'QWord' { return [string][BitConverter]::ToUInt64([BitConverter]::GetBytes([long]$Data), 0) }
        'Binary' { return ((@($Data) | ForEach-Object { '{0:X2}' -f [byte]$_ }) -join '') }
        'MultiString' { return ((@($Data) | ForEach-Object { [string]$_ }) -join '\0') }
        default { return [string]$Data }
    }
}

# The allow-list as lines "R|<path>|<value>", "S|<service>", "T|<task path>": the task files plus the legacy lists.
function New-DomainOSAllowListLines([string]$TasksDir) {
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($i in Get-DomainOSPlaybookItems $TasksDir) {
        switch ($i.kind) { 'R' { $lines.Add("R|$($i.path)|$($i.name)") } 'S' { $lines.Add("S|$($i.name)") } 'T' { $lines.Add("T|$($i.path)") } }
    }
    foreach ($r in @($DomainOSLegacyRegistry) + @($DomainOSDroppedRegistry) + @($DomainOSUndoOnlyRegistry)) { $lines.Add("R|$($r[0])|$($r[1])") }
    foreach ($s in @($DomainOSLegacyServices) + @($DomainOSReturnedServices.Keys) + @($DomainOSOptionServices.Keys)) { $lines.Add("S|$s") }
    foreach ($t in $DomainOSLegacyTasks) { $lines.Add("T|$t") }
    return @($lines | Select-Object -Unique)
}

# Undo's allow-list: undo-allowlist.txt next to the script (written by Install-DomainOS.ps1 -Part Tools into
# Program Files, which only administrators can change), or built from ..\Configuration\Tasks when the script runs
# from the playbook itself. $null when neither is there.
function Get-DomainOSAllowList([string]$ScriptDir) {
    $set = @{}
    $file = Join-Path $ScriptDir 'undo-allowlist.txt'
    $tasks = Join-Path $ScriptDir '..\Configuration\Tasks'
    if (Test-Path -LiteralPath $file) {
        if (-not (Test-DomainOSFile $file)) { return $null }
        foreach ($l in Get-Content -LiteralPath $file -Encoding UTF8) { if ($l) { $set[$l] = $true } }
    } elseif (Test-Path -LiteralPath $tasks) {
        foreach ($l in New-DomainOSAllowListLines $tasks) { $set[$l] = $true }
    } else { return $null }
    return $set
}

# ---- the saved state, as it was meant ----------------------------------------------------------------------------------
# Windows PowerShell 5.1 can write an array into JSON as { "value": [ ... ], "Count": n } when the array was itself read from
# JSON (an update writes the old state again). A MultiString or Binary original could then not be put back (found by the
# random round trips, 2026-12-14). Every script that reads the state takes such arrays apart here, also in states written by
# earlier versions.
function Repair-DomainOSState($State) {
    if (-not $State) { return $State }
    function Plain($o, [string]$n) {
        while ($null -ne $o.$n -and $o.$n.PSObject.TypeNames[0] -eq 'System.Management.Automation.PSCustomObject') {
            $names = @($o.$n.PSObject.Properties | ForEach-Object { $_.Name })
            if ($names.Count -ne 2 -or $names -notcontains 'value' -or $names -notcontains 'Count') { return }
            $o.$n = @($o.$n.value)
        }
    }
    foreach ($n in @($State.PSObject.Properties | ForEach-Object { $_.Name })) { Plain $State $n }
    foreach ($r in @($State.registry)) { if ($r -and $r.PSObject.Properties['data']) { Plain $r 'data' } }
    return $State
}

# ---- scheduled tasks, read in one go ----------------------------------------------------------------------------------
# Get-ScheduledTask with a name asks the Task Scheduler every time; the list of all tasks is read once instead. When Windows
# could not list everything (one damaged task is enough), a task missing from the list is asked for by name.
function Get-DomainOSTaskTable {
    $table = @{ tasks = @{}; complete = $false }
    $problems = $null
    foreach ($t in @(Get-ScheduledTask -ErrorAction SilentlyContinue -ErrorVariable problems)) { $table.tasks["$($t.TaskPath)$($t.TaskName)"] = $t }
    $table.complete = ($table.tasks.Count -gt 0 -and -not $problems)
    return $table
}
function Get-DomainOSTask($Table, [string]$Path) {
    $t = $Table.tasks[$Path]
    if ($t -or $Table.complete) { return $t }
    $n = $Path.LastIndexOf('\')
    return (Get-ScheduledTask -TaskPath ($Path.Substring(0, $n + 1)) -TaskName ($Path.Substring($n + 1)) -ErrorAction SilentlyContinue)
}

# ---- the record for updates (Undo\upgrade.json, since 2.5.11) -----------------------------------------------------------
# machine / user   options that are on from earlier installs, for the two runs of Restore-Defaults.ps1; '*' = not known
# putBack          what Restore-Defaults.ps1 has put back (once each: a later choice of the user stays)
# seen             how many versions the saved state listed then (an older version applied since can set them again)
function New-DomainOSUpgrade { return [pscustomobject]@{ machine = @(); user = @(); putBack = @(); seen = 0 } }
function Read-DomainOSUpgrade([string]$UndoDir) {
    $u = New-DomainOSUpgrade
    $f = Join-Path $UndoDir 'upgrade.json'
    if (-not (Test-Path -LiteralPath $f) -or -not (Test-DomainOSFile $f)) { return $u }
    try { $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop } catch { return $u }
    foreach ($n in 'machine', 'user', 'putBack') { $u.$n = @(@($j.$n) | Where-Object { $_ } | ForEach-Object { [string]$_ }) }
    if ($j.seen) { $u.seen = [int]$j.seen }
    return $u
}
function Write-DomainOSUpgrade([string]$UndoDir, $Upgrade) {
    $f = Join-Path $UndoDir 'upgrade.json'
    [IO.File]::WriteAllText("$f.tmp", ($Upgrade | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false))
    Move-Item -LiteralPath "$f.tmp" -Destination $f -Force
}
# The options recorded by the last install (HKLM\SOFTWARE\Domain OS\Options); $null when there is no record.
function Get-DomainOSRecordedOptions {
    $k = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Domain OS\Options' -ErrorAction SilentlyContinue
    if (-not $k) { return $null }
    return , @($k.GetValueNames() | Where-Object { [string]$k.GetValue($_) -eq '1' })
}

# ---- saved .reg exports --------------------------------------------------------------------------------------
# Reads a file written by "reg.exe export" and writes its values, but only under $AllowedKey (the key it was
# exported from, e.g. 'HKEY_CURRENT_USER\Software\...\Taskband'). Anything unexpected (another key, a delete
# entry, an unknown value type, a line it does not understand) refuses the whole file before anything is written.
# $Check, if given, is called with (subKeyPath, valueName, kind, data) and returns $false to refuse the file.
# -ValidateOnly checks the file and writes nothing. Returns the number of values (written); throws when refused.
function Import-DomainOSRegFile([string]$Path, [string]$AllowedKey, [scriptblock]$Check, [switch]$ValidateOnly) {
    if (-not (Test-DomainOSFile $Path)) { throw "refused $Path" }
    $text = [System.IO.File]::ReadAllText($Path)   # reg.exe writes UTF-16 with a byte order mark
    $lines = $text -split "\r?\n"
    if ($lines.Count -lt 1 -or $lines[0].Trim() -ne 'Windows Registry Editor Version 5.00') { throw "$Path is not a registry export" }
    # Long hex values continue on the next line ("\" at the end; a string value always ends with its quote).
    $logical = New-Object System.Collections.Generic.List[string]
    $buf = ''
    for ($n = 1; $n -lt $lines.Count; $n++) {
        $l = $lines[$n]
        if ($buf) { $l = $l.TrimStart() }
        if ($l.EndsWith('\') -and -not $l.StartsWith('[')) { $buf += $l.Substring(0, $l.Length - 1); continue }
        $logical.Add($buf + $l); $buf = ''
    }
    if ($buf) { $logical.Add($buf) }

    $root = $AllowedKey.TrimEnd('\')
    $hive = $root.Split('\')[0]
    $base = switch ($hive) { 'HKEY_CURRENT_USER' { [Microsoft.Win32.Registry]::CurrentUser } 'HKEY_LOCAL_MACHINE' { [Microsoft.Win32.Registry]::LocalMachine } default { throw "hive $hive is not allowed" } }
    $ops = New-Object System.Collections.Generic.List[object]
    $section = $null
    foreach ($l in $logical) {
        if ($l.Trim() -eq '' -or $l.StartsWith(';')) { continue }
        if ($l -match '^\[(.+)\]\s*$') {
            $section = $Matches[1]
            if ($section.StartsWith('-')) { throw "$Path deletes a key: refused" }
            if (-not ($section -eq $root -or $section.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) -or $section -match '\\\.\.(\\|$)') { throw "$Path writes outside $root ($section): refused" }
            $ops.Add([pscustomobject]@{ key = $section.Substring($hive.Length + 1); name = $null; kind = $null; data = $null })
            continue
        }
        if (-not $section) { throw "$Path has a value outside any key: refused" }
        if ($l -match '^@=(.*)$') { $name = ''; $rest = $Matches[1] }
        elseif ($l -match '^"((?:[^"\\]|\\.)*)"=(.*)$') { $name = $Matches[1] -replace '\\(.)', '$1'; $rest = $Matches[2] }
        else { throw "$Path has a line that is not understood: refused" }
        $kind = $null; $data = $null
        if ($rest -match '^"((?:[^"\\]|\\.)*)"$') { $kind = 'String'; $data = $Matches[1] -replace '\\(.)', '$1' }
        elseif ($rest -match '^dword:([0-9a-fA-F]{8})$') { $kind = 'DWord'; $data = [BitConverter]::ToInt32([BitConverter]::GetBytes([Convert]::ToUInt32($Matches[1], 16)), 0) }
        elseif ($rest -match '^hex(\(([0-9a-fA-F]+)\))?:([0-9a-fA-F,\s]*)$') {
            $t = if ($Matches[2]) { [Convert]::ToInt32($Matches[2], 16) } else { 3 }
            $hexText = ($Matches[3] -replace '\s', '').Trim(',')
            # (assigned in two steps: an if-expression unrolls an array, and SetValue(..., Binary) refuses object[])
            [byte[]]$bytes = New-Object byte[] 0
            if ($hexText) { [byte[]]$bytes = @($hexText.Split(',') | ForEach-Object { [Convert]::ToByte($_, 16) }) }
            switch ($t) {
                3 { $kind = 'Binary'; $data = [byte[]]$bytes }
                2 { $kind = 'ExpandString'; $data = [Text.Encoding]::Unicode.GetString($bytes).TrimEnd([char]0) }
                7 { $kind = 'MultiString'; $data = [string[]]@([Text.Encoding]::Unicode.GetString($bytes).TrimEnd([char]0).Split([char]0)) }
                11 { if ($bytes.Length -ne 8) { throw "$Path has a broken QWORD: refused" }; $kind = 'QWord'; $data = [BitConverter]::ToInt64($bytes, 0) }
                4 { if ($bytes.Length -ne 4) { throw "$Path has a broken DWORD: refused" }; $kind = 'DWord'; $data = [BitConverter]::ToInt32($bytes, 0) }
                default { throw "$Path has a value type $t that is not expected: refused" }
            }
        } else { throw "$Path has a value that is not understood ($rest): refused" }
        if ($Check -and -not (& $Check ($ops[$ops.Count - 1].key) $name $kind $data)) { throw "$Path has a value that is not expected ($name): refused" }
        $ops.Add([pscustomobject]@{ key = $ops[$ops.Count - 1].key; name = $name; kind = $kind; data = $data })
    }
    if ($ValidateOnly) { return @($ops | Where-Object { $null -ne $_.name }).Count }
    # Everything checked: now written.
    $count = 0
    foreach ($op in $ops) {
        $k = $base.CreateSubKey($op.key)
        try {
            if ($null -ne $op.name) {
                $value = switch ($op.kind) { 'Binary' { ,([byte[]]$op.data) } 'MultiString' { ,([string[]]@($op.data)) } default { $op.data } }
                $k.SetValue($op.name, $value, [Microsoft.Win32.RegistryValueKind]$op.kind); $count++
            }
        } finally { $k.Close() }
    }
    return $count
}

# The link tracking service's saved registration (TrkWks.reg, written by versions 1.6.7-2.1.0 before they deleted
# the service): only its own key, and its program must be Windows' own svchost / trkwks.dll.
$DomainOSTrkWksKey = 'HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\TrkWks'
$DomainOSTrkWksCheck = {
    param($key, $name, $kind, $data)
    if ($name -eq 'ImagePath') { return ([string]$data -match '^%SystemRoot%\\System32\\svchost\.exe -k [A-Za-z]+( -p)?$') }
    if ($name -eq 'ServiceDll') { return ([string]$data -match '^%SystemRoot%\\System32\\trkwks\.dll$') }
    return $true
}

# ---- the account the playbook runs for -------------------------------------------------------------------------
# AME Wizard runs the "current user" steps with the user's TOKEN but SYSTEM's ENVIRONMENT: %USERNAME% is the computer
# account (e.g. DESKTOP-ABC$) and %APPDATA% / %LOCALAPPDATA% point into the system profile. So the account comes from
# the process token, and the user's folders from Windows' known-folder API (it follows the token, not the variables).
function Get-DomainOSUser {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $name = $id.Name.Split('\')[-1]
    return [pscustomobject]@{ Name = $name; Full = $id.Name; Sid = $id.User.Value }
}
# 'ApplicationData' (Roaming), 'LocalApplicationData', 'Desktop' …: the folder of the account in the token.
function Get-DomainOSUserFolder([string]$Which) {
    $p = [Environment]::GetFolderPath($Which)
    if (-not $p) { throw "the folder $Which of this account is unknown" }
    return $p
}
# Undo\<Kind>\<account>: the per-account backups (taskbar, Start pins, wallpapers). Versions up to 2.1.8 named the
# folder after %USERNAME%, i.e. the computer account under AME: such a folder is renamed to the account's name once,
# so Undo (which runs with the real name) finds it.
function Get-DomainOSUserDir([string]$Kind) {
    $base = Join-Path $DomainOSData "Undo\$Kind"
    $name = (Get-DomainOSUser).Name
    $dir = Join-Path $base $name
    $legacy = Join-Path $base ($env:COMPUTERNAME + '$')
    if (-not (Test-Path -LiteralPath $dir) -and ($name -ne ($env:COMPUTERNAME + '$')) -and (Test-Path -LiteralPath $legacy)) {
        try { Rename-Item -LiteralPath $legacy -NewName $name -ErrorAction Stop } catch { return $legacy }
    }
    return $dir
}

# ---- taskbar pins (saved by Set-Taskbar.ps1 for this account) ----------------------------------------------------------
# Puts the saved pins back: @{ text; error }. -OnlyWhenEmpty (an update without the option "taskbar-clean"): only while the
# taskbar is still as Domain OS left it; pins the user made since stay.
function Restore-DomainOSTaskbarPins([switch]$OnlyWhenEmpty) {
    $res = @{ text = ''; error = '' }
    $tb = Get-DomainOSUserDir 'Taskbar'
    if (-not (Test-DomainOSFile (Join-Path $tb 'saved.txt'))) { return $res }
    $pins = Join-Path (Get-DomainOSUserFolder 'ApplicationData') 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
    $bandPs = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband'
    if ($OnlyWhenEmpty) {
        # An empty taskbar: no shortcut in the folder, and the pin list (Favorites) missing or only its end mark (1 byte).
        $fav = (Get-ItemProperty -LiteralPath $bandPs -Name 'Favorites' -ErrorAction SilentlyContinue).Favorites
        if (@(Get-ChildItem -LiteralPath $pins -Filter '*.lnk' -Force -ErrorAction SilentlyContinue).Count -gt 0 -or @($fav | Where-Object { $null -ne $_ }).Count -gt 1) {
            $res.text = 'Taskbar: programs were pinned since, they stay; the pins from before Domain OS are not put back'
            return $res
        }
    }
    New-Item -ItemType Directory -Force -Path $pins | Out-Null
    foreach ($lnk in @(Get-ChildItem -LiteralPath (Join-Path $tb 'pins') -Filter '*.lnk' -Force -ErrorAction SilentlyContinue)) {
        if (Test-DomainOSFile $lnk.FullName) { Copy-Item -LiteralPath $lnk.FullName -Destination $pins -Force }
    }
    # The saved pin order is checked completely before the current one is replaced.
    $bandKey = 'HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband'
    $band = Join-Path $tb 'Taskband.reg'
    try {
        if (Test-Path -LiteralPath $band) { [void](Import-DomainOSRegFile $band $bandKey -ValidateOnly) }
        Remove-Item -LiteralPath $bandPs -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $band) { [void](Import-DomainOSRegFile $band $bandKey) }
    } catch { $res.error = $_.Exception.Message }
    Restart-DomainOSExplorer      # this session only; Windows starts Explorer again as the user, with the restored pins
    if (-not $res.error) { Remove-Item -Recurse -Force -LiteralPath $tb -ErrorAction SilentlyContinue; $res.text = 'Taskbar pins put back.' }
    return $res
}

# ---- Explorer --------------------------------------------------------------------------------------------------
# Ends Explorer of THIS session only and lets Windows start it again as the user (AutoRestartShell). It is never
# started from an elevated process (that would give an elevated desktop): if it has not come back after 10 s, a
# one-time scheduled task starts it as the signed-in user, without administrator rights.
function Restart-DomainOSExplorer {
    $session = (Get-Process -Id $PID).SessionId
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $session } | Stop-Process -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 500
        if (Get-Process -Name explorer -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $session }) { return }
    }
    $name = 'Domain OS start Explorer'
    try {
        $action = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'explorer.exe')
        $principal = New-ScheduledTaskPrincipal -UserId (Get-DomainOSUser).Full -LogonType Interactive -RunLevel Limited
        Register-ScheduledTask -TaskName $name -Action $action -Principal $principal -Force -ErrorAction Stop | Out-Null
        Start-ScheduledTask -TaskName $name -ErrorAction Stop
        Start-Sleep -Seconds 3
    } catch {
        Write-DomainOSNote "Explorer did not come back by itself and could not be started: sign out and in again ($($_.Exception.Message))"
    } finally {
        Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    }
}

# ---- opening a page once after the next sign-in -----------------------------------------------------------------
# Why not HKCU RunOnce: AME Wizard runs the "current user" steps with the user's token but SYSTEM's environment
# (%USERNAME% = the computer account), so per-user RunOnce entries did not reliably reach the person who signs in.
# Instead: a scheduled task for every member of Users (S-1-5-32-545), started at sign-in with normal rights (never
# elevated), 20 s after the desktop appears. It opens the page in the default browser once per account: a marker
# file in that account's %LOCALAPPDATA%\Domain OS remembers it (per $Marker, e.g. the version). The task expires
# after 14 days and Windows deletes it by itself; Undo removes it at once.
function Register-DomainOSOpenAtLogon([string]$TaskName, [string]$Page, [string]$Marker) {
    if (-not (Test-Path -LiteralPath $Page)) { throw "$Page is not there" }
    if ($Marker -notmatch '^[\w\.\-]+$') { throw "bad marker name '$Marker'" }
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $pageArg = $Page.Replace("'", "''")
    $cmd = "`$d = Join-Path `$env:LOCALAPPDATA 'Domain OS'; `$m = Join-Path `$d 'shown-$Marker'; " +
           "if (-not (Test-Path -LiteralPath `$m)) { New-Item -ItemType Directory -Force -Path `$d | Out-Null; " +
           "Set-Content -LiteralPath `$m -Value (Get-Date -Format o); Start-Process -FilePath '$pageArg' }"
    # Through conhost --headless: no console window at all (-WindowStyle Hidden alone still flashes one at sign-in).
    $action = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\conhost.exe') -Argument ("--headless `"$ps`" -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -Command `"" + $cmd + "`"")
    $trigger = New-ScheduledTaskTrigger -AtLogOn
    $trigger.Delay = 'PT20S'
    $trigger.EndBoundary = (Get-Date).AddDays(14).ToString('s')
    $principal = New-ScheduledTaskPrincipal -GroupId ((New-Object Security.Principal.SecurityIdentifier('S-1-5-32-545')).Translate([Security.Principal.NTAccount]).Value) -RunLevel Limited
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -DeleteExpiredTaskAfter (New-TimeSpan -Days 1) -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
    Register-ScheduledTask -TaskName $TaskName -TaskPath '\Domain OS\' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
}

# ---- hardware helpers for Check Domain OS (2.3.6; pure functions, tested in tests/pester/Common.Tests.ps1) ----------
# The speed a memory kit is sold at, read from its part number (most makers put it there: F5-6000J3038F16G,
# CMK32GX5M2B6000C36, KF560C36BBE-16 = 6000, KF556C40BB-16 = 5600, KF432C16BB/8 = 3200). 0 when the part number does not say.
# Type: SMBIOS memory type (26 = DDR4, 34 = DDR5); other types return 0.
function Get-DomainOSRamRatedSpeed([string]$PartNumber, [int]$Type) {
    if (-not $PartNumber) { return 0 }
    $pn = $PartNumber.Trim().ToUpperInvariant()
    if ($Type -eq 34) { $lo = 4800; $hi = 9600; $kf = 'KF5' } elseif ($Type -eq 26) { $lo = 2133; $hi = 5333; $kf = 'KF4' } else { return 0 }
    $best = 0
    foreach ($m in [regex]::Matches($pn, '(?<!\d)(\d{4})(?!\d)')) {
        $v = [int]$m.Groups[1].Value
        if ($v -ge $lo -and $v -le $hi -and $v -gt $best) { $best = $v }
    }
    # Kingston FURY: KF5 + two digits = hundreds (KF560 = 6000, KF556 = 5600), KF4 + two digits (KF436 = 3600)
    $k = [regex]::Match($pn, '^' + $kf + '(\d{2})C')
    if ($k.Success) { $v = [int]$k.Groups[1].Value * 100; if ($v -ge $lo -and $v -le $hi -and $v -gt $best) { $best = $v } }
    return $best
}

# PCI Express link speed code (DEVPKEY_PciDevice_CurrentLinkSpeed / MaxLinkSpeed) as text: 1 = Gen1 2.5 GT/s ... 6 = Gen6.
function ConvertTo-DomainOSPcieGen([int]$Code) {
    $gt = @{ 1 = '2.5'; 2 = '5'; 3 = '8'; 4 = '16'; 5 = '32'; 6 = '64' }
    if ($gt.ContainsKey($Code)) { return "Gen$Code ($($gt[$Code]) GT/s)" }
    return "code $Code"
}

# Advice for a WHEA-Logger event ID (corrected hardware errors); '' for an ID without its own advice.
function Get-DomainOSWheaKind([int]$Id) {
    switch ($Id) {
        19 { return 'CPU (machine check)' }
        18 { return 'CPU (fatal machine check)' }
        17 { return 'PCI Express link' }
        47 { return 'memory' }
        1 { return 'fatal hardware error' }
        default { return "WHEA event $Id" }
    }
}

# A blue screen's stop code ("0x0000001e") with its name and the usual cause, in brackets; '' for an unknown code.
function Get-DomainOSStopCodeName([string]$Code) {
    $n = 0
    try { $n = [Convert]::ToInt64(($Code -replace '^0x', ''), 16) } catch { return '' }
    $t = @{
        0x0A  = 'IRQL_NOT_LESS_OR_EQUAL: a driver, or unstable memory'
        0x1A  = 'MEMORY_MANAGEMENT: memory (XMP/EXPO, timings) or a driver'
        0x1E  = 'KMODE_EXCEPTION_NOT_HANDLED: a driver, or an unstable overclock / undervolt / memory profile'
        0x3B  = 'SYSTEM_SERVICE_EXCEPTION: a driver (often graphics or anti-cheat)'
        0x50  = 'PAGE_FAULT_IN_NONPAGED_AREA: memory or a driver'
        0x7E  = 'SYSTEM_THREAD_EXCEPTION_NOT_HANDLED: a driver'
        0x9F  = 'DRIVER_POWER_STATE_FAILURE: a driver on sleep or wake'
        0xD1  = 'DRIVER_IRQL_NOT_LESS_OR_EQUAL: a driver (often network or graphics)'
        0xEF  = 'CRITICAL_PROCESS_DIED: a damaged Windows or a failing disk'
        0x116 = 'VIDEO_TDR_FAILURE: the graphics driver or card (overclock, power limit, temperature)'
        0x117 = 'VIDEO_TDR_TIMEOUT_DETECTED: the graphics driver or card'
        0x124 = 'WHEA_UNCORRECTABLE_ERROR: hardware (processor, memory, overclock, undervolt)'
        0x133 = 'DPC_WATCHDOG_VIOLATION: a driver (storage, network, audio)'
        0x139 = 'KERNEL_SECURITY_CHECK_FAILURE: a driver or memory'
    }
    if ($t.ContainsKey([int]$n)) { return '(' + $t[[int]$n] + ')' }
    return ''
}

# ---- Domain Net (2.4.12-2.5.2, postponed and taken out of Domain OS in 2.5.3) ------------------------------------
# Takes an installed Domain Net off the PC: used by Install-DomainOS.ps1 -Part Tools on every install/update and by
# Undo. Idempotent (nothing there = nothing done) and never throws; each step goes to $Log. Steps: close DomainNet /
# domain-net, "domain-net.exe stop" (unloads its WinDivert driver), then stop and delete a driver service that is still
# registered FROM Domain Net's own folder (only a service whose file lies in Program Files\Domain OS\Net: never a driver
# of Windows or of another program), remove the task \Domain OS\Domain Net and the Start menu shortcut, delete
# Program Files\Domain OS\Net and ProgramData\Domain OS\Net (a locked file is deleted at the next restart,
# MoveFileEx delay-until-reboot). Returns the number of problems (0 = gone or never there).
function Remove-DomainOSNet([scriptblock]$Log) {
    $problems = 0
    $ErrorActionPreference = 'Continue'   # sc.exe writes to stderr; the callers run with 'Stop'
    $say = { param($t) if ($Log) { & $Log $t } }
    try {
        $netDir = Join-Path $env:ProgramFiles 'Domain OS\Net'
        $netData = Join-Path $env:ProgramData 'Domain OS\Net'
        $task = Get-ScheduledTask -TaskPath '\Domain OS\' -TaskName 'Domain Net' -ErrorAction SilentlyContinue
        $link = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS\Domain Net.lnk'
        $procs = @(Get-Process -Name 'DomainNet', 'domain-net' -ErrorAction SilentlyContinue)
        if (-not ((Test-Path -LiteralPath $netDir) -or (Test-Path -LiteralPath $netData) -or $task -or (Test-Path -LiteralPath $link) -or $procs.Count)) { return 0 }
        & $say 'Domain Net found: it is no longer part of Domain OS (2.5.3) and is removed'
        if ($procs.Count) {
            $procs | Stop-Process -Force -ErrorAction SilentlyContinue
            $procs | Wait-Process -Timeout 15 -ErrorAction SilentlyContinue
            & $say "Domain Net: $($procs.Count) running process(es) closed"
        }
        $cli = Join-Path $netDir 'domain-net.exe'
        if (Test-Path -LiteralPath $cli) {
            try {
                $p = Start-Process -FilePath $cli -ArgumentList 'stop' -PassThru -WindowStyle Hidden -ErrorAction Stop
                if ($p -and -not $p.WaitForExit(20000)) { & $say 'Domain Net: "domain-net stop" gave no answer within 20 s' } else { & $say 'Domain Net: "domain-net stop" ran (driver unloaded)' }
            } catch { & $say "Domain Net: domain-net stop could not run ($($_.Exception.Message))" }
        }
        $sc = Join-Path $env:SystemRoot 'System32\sc.exe'
        foreach ($svc in @(Get-ChildItem -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue)) {
            $img = [string](Get-ItemProperty -LiteralPath $svc.PSPath -Name 'ImagePath' -ErrorAction SilentlyContinue).ImagePath
            if ($img -and $img.IndexOf($netDir + '\', [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                & $sc stop $svc.PSChildName 2>&1 | Out-Null
                & $sc delete $svc.PSChildName 2>&1 | Out-Null
                & $say "Domain Net: its driver service $($svc.PSChildName) stopped and deleted"
            }
        }
        if ($task) { Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName 'Domain Net' -Confirm:$false -ErrorAction SilentlyContinue; & $say 'Domain Net: task \Domain OS\Domain Net removed' }
        if (Test-Path -LiteralPath $link) { Remove-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue; & $say 'Domain Net: Start menu shortcut removed' }
        foreach ($d in $netDir, $netData) {
            if (-not (Test-Path -LiteralPath $d)) { continue }
            $item = Get-Item -LiteralPath $d -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { [IO.Directory]::Delete($d); & $say "Domain Net: link $d removed (its target is left alone)"; continue }
            Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $d)) { & $say "Domain Net: $d deleted"; continue }
            # Still there: a file in use (a driver that did not unload). Deleted at the next restart.
            try {
                if (-not ('DomainOS.MoveFile' -as [type])) {
                    Add-Type -ErrorAction Stop -Namespace DomainOS -Name MoveFile -MemberDefinition '[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool MoveFileEx(string from, string to, int flags);'
                }
                $left = @(Get-ChildItem -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } -Descending)
                foreach ($x in $left) { [void][DomainOS.MoveFile]::MoveFileEx($x.FullName, [NullString]::Value, 4) }   # MOVEFILE_DELAY_UNTIL_REBOOT
                [void][DomainOS.MoveFile]::MoveFileEx($d, [NullString]::Value, 4)
                & $say "WARN Domain Net: $d is in use; $($left.Count) item(s) are deleted at the next restart"
            } catch { $problems++; & $say "WARN Domain Net: $d could not be deleted ($($_.Exception.Message)); delete it after a restart" }
        }
    } catch { $problems++; & $say "WARN Domain Net: removal stopped ($($_.Exception.Message))" }
    return $problems
}
