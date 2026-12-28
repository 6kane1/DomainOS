<#
  Domain OS — wallpapers: a desktop slideshow of the Domain OS pictures and one of them on the lock screen.

  What it does (for the account that installs the playbook, ordinary user settings, no policy is set):
    1. Copies the pictures to C:\Windows\Web\Wallpaper\Domain OS (every account can read them there).
    2. Saves what the desktop and the lock screen show now to %ProgramData%\Domain OS\Undo\Wallpaper\<user>
       (only the first time, so "Undo Domain OS" gets back the original, not an earlier Domain OS look).
       That folder can be read only by this account, SYSTEM and administrators: it holds a copy of the user's own
       picture. If the desktop shows a Domain OS picture already (versions 1.4.0-2.1.0 set one through
       HKCU\Control Panel\Desktop\Wallpaper), the original is the value recorded for it in the main saved state
       (Undo\state.json) before that version's first change; if none is usable, Windows' own default picture.
    3. Desktop: a slideshow of that folder through Windows' own desktop wallpaper interface (IDesktopWallpaper),
       a new picture every 10 minutes, shuffled. A theme "Domain OS" is also saved under Settings > Personalization >
       Themes, so the slideshow can be chosen again after picking something else.
    4. Lock screen: one picture of the set, through Windows' own lock screen interface (Windows.System.UserProfile.
       LockScreen). Windows Spotlight on the lock screen is switched off for that, as choosing "Picture" in Settings does.
       Windows has no supported way for a program to turn on the lock screen SLIDESHOW: it is three clicks in
       Settings > Personalization > Lock screen > Slideshow > Browse > C:\Windows\Web\Wallpaper\Domain OS.
  Everything stays changeable in Settings as usual.

  -Restore -KeepOther (an update without the option, Restore-Defaults.ps1): only while the desktop still shows a Domain OS
  picture; a wallpaper the user picked since stays, and the lock screen with it.
  2.5.8 (a test build) had a second, light set in C:\Windows\Web\Wallpaper\Domain OS Light and two theme files: both go on
  an install and on -Restore.
  Windows Spotlight on the desktop (background type 3, since 2.5.11): its switch is saved and put back too; if the desktop
  still shows a fixed picture after the next sign-in, choose it in Settings > Personalization > Background.

  Exit code (install): 0 = done; 1 = a real failure, the install stops (software.yml, handleExitCodes): the data folder
  could not be prepared, the playbook has no pictures, the current desktop could not be read and saved (then nothing is
  changed), or the desktop or lock screen picture could not be set. A lock screen picture that cannot be copied for
  Undo is only logged (Undo then gives the lock screen back to Windows Spotlight or the earlier setting).
  Lock screen on Undo (since 2.5.3): Windows Spotlight comes back unless the main saved state shows Spotlight was off
  before Domain OS (then the saved picture is set again); see the -Restore part below.
  -Restore puts back what was saved (used by "Undo Domain OS"). Saved files are used only when Domain OS wrote
  them (owner SYSTEM / Administrators / TrustedInstaller); the saved slideshow settings are written value by value
  and only under HKCU\Control Panel\Personalization\Desktop Slideshow. Exit code 1 when something was not put back
  (the saved files are then kept for the next try).
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore, [switch]$KeepOther)

$ErrorActionPreference = 'Continue'
$here = $PSScriptRoot
. (Join-Path $here 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$log = Join-Path $data 'Logs\install.log'
$dir = Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS'
$undo = Get-DomainOSUserDir 'Wallpaper'
$stateFile = Join-Path $undo 'state.json'
$dirLight = Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS Light'     # 2.5.8 only
$themesDir = Join-Path (Get-DomainOSUserFolder 'LocalApplicationData') 'Microsoft\Windows\Themes'
$themeFile = Join-Path $themesDir 'Domain OS.theme'
$spotKey = 'HKCU\Software\Microsoft\Windows\CurrentVersion\DesktopSpotlight\Settings'
$wallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
function Write-Log([string]$text) {
    try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Wallpaper] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }
    Write-Host $text
}
try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs') | Out-Null
    # The saved pictures are this account's own: only it, SYSTEM and administrators can read them (also for folders
    # written by 2.1.1, which every account could read).
    if (Test-Path -LiteralPath $undo) { New-DomainOSPrivateFolder $undo }
} catch { Write-Log "FAILED: the Domain OS data folder could not be prepared ($($_.Exception.Message)): nothing changed"; exit 1 }

# ---- Windows' desktop wallpaper interface (documented: IDesktopWallpaper, Windows 8 and later) ----------------------
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace DomainOS {
  [StructLayout(LayoutKind.Sequential)] public struct WRect { public int Left, Top, Right, Bottom; }
  [ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  public interface IDesktopWallpaper {
    void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID, [MarshalAs(UnmanagedType.LPWStr)] string wallpaper);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint monitorIndex);
    uint GetMonitorDevicePathCount();
    WRect GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
    void SetBackgroundColor(uint color);
    uint GetBackgroundColor();
    void SetPosition(int position);
    int GetPosition();
    void SetSlideshow(IntPtr items);
    IntPtr GetSlideshow();
    void SetSlideshowOptions(int options, uint slideshowTick);
    void GetSlideshowOptions(out int options, out uint slideshowTick);
    void AdvanceSlideshow([MarshalAs(UnmanagedType.LPWStr)] string monitorID, int direction);
    int GetStatus();
    void Enable([MarshalAs(UnmanagedType.Bool)] bool enable);
  }
  public static class Wallpaper {
    static readonly Guid ClsidDesktopWallpaper = new Guid("C2CF3110-460E-4fc1-B9D0-8A1C0C9CC4BD");
    static readonly Guid IidShellItem = new Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe");
    static readonly Guid IidShellItemArray = new Guid("b63ea76d-1f85-456f-a19c-48159efa858b");
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHCreateItemFromParsingName(string path, IntPtr pbc, [In] ref Guid riid, out IntPtr ppv);
    [DllImport("shell32.dll", PreserveSig = false)]
    static extern void SHCreateShellItemArrayFromShellItem(IntPtr psi, [In] ref Guid riid, out IntPtr ppv);
    public static IDesktopWallpaper Open() {
      return (IDesktopWallpaper)Activator.CreateInstance(Type.GetTypeFromCLSID(ClsidDesktopWallpaper));
    }
    // PowerShell sees the returned COM object as a plain System.__ComObject and cannot call IDesktopWallpaper's
    // methods on it (the interface has no IDispatch): every call from the script goes through these.
    public static int GetPosition() { return Open().GetPosition(); }
    public static uint GetBackgroundColor() { return Open().GetBackgroundColor(); }
    public static string GetWallpaper() { return Open().GetWallpaper(null); }
    public static void SetBackgroundColor(uint color) { Open().SetBackgroundColor(color); }
    public static void Enable(bool on) { Open().Enable(on); }
    public static void SetWallpaper(string path) { Open().SetWallpaper(null, path); }
    public static void SetPosition(int position) { Open().SetPosition(position); }
    /// <summary>Slideshow of every picture in the folder; options 1 = shuffle; tick in milliseconds.</summary>
    public static void Slideshow(string folder, int options, uint tickMs) {
      Guid iItem = IidShellItem, iArray = IidShellItemArray;
      IntPtr item, array;
      SHCreateItemFromParsingName(folder, IntPtr.Zero, ref iItem, out item);
      try {
        SHCreateShellItemArrayFromShellItem(item, ref iArray, out array);
        try {
          IDesktopWallpaper w = Open();
          w.SetSlideshow(array);
          w.SetSlideshowOptions(options, tickMs);
          w.SetPosition(4); // DWPOS_FILL
        } finally { Marshal.Release(array); }
      } finally { Marshal.Release(item); }
    }
  }
}
'@ -ErrorAction Stop

function Wait-WinRt($operation, [Type]$resultType) {
    $method = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq $(if ($resultType) { 'IAsyncOperation`1' } else { 'IAsyncAction' })
    } | Select-Object -First 1
    if ($resultType) { $method = $method.MakeGenericMethod($resultType) }
    $task = $method.Invoke($null, @($operation))
    [void]$task.Wait(30000)
    if ($resultType) { return $task.Result }
}
function Use-WinRt {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    $null = [Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime]
}
function Set-LockImage([string]$path) {
    Use-WinRt
    $file = Wait-WinRt ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
    Wait-WinRt ([Windows.System.UserProfile.LockScreen]::SetImageFileAsync($file)) $null
}

# The light pictures and the two themes of 2.5.8. Not while the desktop still shows one of them.
function Remove-LightLook {
    foreach ($n in 'Domain OS Dark.theme', 'Domain OS Light.theme') { Remove-Item -LiteralPath (Join-Path $themesDir $n) -Force -ErrorAction SilentlyContinue }
    if (-not (Test-Path -LiteralPath $dirLight)) { return }
    if ((Get-Item -LiteralPath $dirLight -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { Write-Log "$dirLight is a link: left alone"; return }
    $shown = ''; try { $shown = [string][DomainOS.Wallpaper]::GetWallpaper() } catch { }
    if ($shown.StartsWith($dirLight + '\', [StringComparison]::OrdinalIgnoreCase)) { Write-Log "The light pictures are kept: the desktop still shows one of them ($dirLight)"; return }
    Remove-Item -LiteralPath $dirLight -Recurse -Force -ErrorAction SilentlyContinue
    Write-Log "The light pictures of 2.5.8 removed ($dirLight)"
}

# ======================================== Undo ======================================================================
if ($Restore) {
    if (-not (Test-Path $stateFile)) { Write-Log 'Nothing saved: the wallpapers are left as they are'; exit 0 }
    if (-not (Test-DomainOSFile $stateFile)) { Write-Log 'The saved wallpaper state was not written by Domain OS: nothing put back'; exit 1 }
    $s = $null
    try { $s = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { }
    if (-not $s) { Write-Log 'The saved wallpaper state cannot be read: nothing put back'; exit 1 }
    if ($KeepOther) {
        $shown = ''; try { $shown = [string][DomainOS.Wallpaper]::GetWallpaper() } catch { }
        if ($shown -and -not ($shown.StartsWith($dir + '\', [StringComparison]::OrdinalIgnoreCase) -or $shown.StartsWith($dirLight + '\', [StringComparison]::OrdinalIgnoreCase))) {
            Write-Log 'The desktop no longer shows a Domain OS picture: the desktop and the lock screen are left as they are'
            exit 0
        }
    }
    $bad = 0
    # What the desktop gets must not be the copy in our own folder: Undo deletes that folder at its end, and the desktop
    # turned black at the next start (2.5.1). The file the desktop used before (the main saved state names it), when
    # it is still there; else a copy among the account's own themes. (The saved copy itself is often Windows' re-encoded
    # TranscodedWallpaper, so it is not compared with that file.)
    function Get-LastingPicture([string]$copy) {
        # The path recorded together with the copy (since 2.5.12); the main saved state has it only after versions up to 2.1.0.
        $was = [Environment]::ExpandEnvironmentVariables([string]$s.source)
        $main = Join-Path $data 'Undo\state.json'
        if (-not $was -and (Test-DomainOSFile $main)) {
            try {
                $ms = Get-Content -LiteralPath $main -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
                $was = [Environment]::ExpandEnvironmentVariables([string]($ms.registry | Where-Object { $_.path -eq 'HKCU\Control Panel\Desktop' -and $_.name -eq 'Wallpaper' -and $_.exists } | Select-Object -First 1).data)
            } catch { Write-Log "The main saved state could not be read for the wallpaper: $($_.Exception.Message)" }
        }
        if ($was -and -not $was.StartsWith($dir, [StringComparison]::OrdinalIgnoreCase) -and -not $was.StartsWith($data + '\', [StringComparison]::OrdinalIgnoreCase) -and $was -notlike '*\Themes\TranscodedWallpaper*' -and (Test-Path -LiteralPath $was -PathType Leaf)) {
            return $was
        }
        New-Item -ItemType Directory -Force -Path $themesDir | Out-Null
        $own = Join-Path $themesDir ('Wallpaper before Domain OS' + [IO.Path]::GetExtension($copy))
        Copy-Item -LiteralPath $copy -Destination $own -Force -ErrorAction Stop
        return $own
    }
    # The picture: a copy in the saved folder, or one of Windows' own pictures.
    $picture = [string]$s.picture
    if ($picture) {
        $inUndo = $picture.StartsWith($undo + '\', [StringComparison]::OrdinalIgnoreCase)
        $inWindows = $picture.StartsWith((Join-Path $env:SystemRoot 'Web') + '\', [StringComparison]::OrdinalIgnoreCase)
        if ($picture -match '\\\.\.\\' -or -not ($inUndo -or $inWindows) -or ($inUndo -and -not (Test-DomainOSFile $picture))) {
            Write-Log "The saved picture path is not used: $picture"; $picture = ''; $bad++
        }
    }
    try {
        if ($s.backgroundType -eq 1) {
            [DomainOS.Wallpaper]::SetBackgroundColor([uint32]$s.color); [DomainOS.Wallpaper]::Enable($false)
        } elseif ($picture -and (Test-Path -LiteralPath $picture)) {
            if ($picture.StartsWith($undo + '\', [StringComparison]::OrdinalIgnoreCase)) { $picture = Get-LastingPicture $picture }
            [DomainOS.Wallpaper]::SetWallpaper($picture); [DomainOS.Wallpaper]::SetPosition([int]$s.position)
        }
        if ($s.backgroundType -eq 2 -and (Test-DomainOSFile (Join-Path $undo 'slideshow.ini'))) {
            Copy-Item -LiteralPath (Join-Path $undo 'slideshow.ini') -Destination (Join-Path (Get-DomainOSUserFolder 'ApplicationData') 'Microsoft\Windows\Themes\slideshow.ini') -Force
            $reg = Join-Path $undo 'DesktopSlideshow.reg'
            if (Test-Path -LiteralPath $reg) {
                try { [void](Import-DomainOSRegFile $reg 'HKEY_CURRENT_USER\Control Panel\Personalization\Desktop Slideshow') }
                catch { $bad++; Write-Log "Slideshow settings not put back: $($_.Exception.Message)" }
            }
            Write-Log 'Desktop: the earlier slideshow settings are put back (the slideshow starts again after the next sign-in)'
        }
        $spot = Join-Path $undo 'DesktopSpotlight.reg'
        if ($s.backgroundType -eq 3 -and (Test-Path -LiteralPath $spot)) {
            try {
                [void](Import-DomainOSRegFile $spot ($spotKey -replace '^HKCU', 'HKEY_CURRENT_USER'))
                if (-not (Test-Path -LiteralPath $wallKey)) { New-Item -Path $wallKey -Force | Out-Null }
                Set-ItemProperty -LiteralPath $wallKey -Name 'BackgroundType' -Value 3 -Type DWord -ErrorAction Stop
                Write-Log 'Desktop: Windows Spotlight is switched on again (its pictures come after the next sign-in; if not: Settings > Personalization > Background > Windows Spotlight)'
            } catch { $bad++; Write-Log "Windows Spotlight on the desktop not put back: $($_.Exception.Message)" }
        }
        Write-Log 'Desktop: the earlier wallpaper is back'
    } catch { $bad++; Write-Log "Desktop wallpaper could not be put back: $($_.Exception.Message)" }
    Remove-Item -LiteralPath $themeFile -Force -ErrorAction SilentlyContinue
    Remove-LightLook
    # Lock screen (fixed in 2.5.3). What it showed before Domain OS is decided by the main saved state (Undo\state.json,
    # written before the playbook's first change): apps.yml sets RotatingLockScreenEnabled = 0 BEFORE this script
    # saves its own copy, so the copy in this script's state says "no Spotlight" on every PC; and lock.jpg is then
    # only a still of the Spotlight picture of that day. Versions up to 2.5.2 set that still as a fixed picture and
    # wrote 0 back, which left the lock screen on "Picture" for good.
    #   - Spotlight was off before (the value was there and 0): the user had a picture or a slideshow, so the saved
    #     picture is set again and the values are written as they were.
    #   - otherwise (1, not there = the Windows default, or not known): Windows Spotlight comes back. The lock screen
    #     first gets Windows' own default picture (C:\Windows\Web\Screen\img100.jpg, so no Domain OS picture stays while
    #     Spotlight loads its first one), then the two values are written as they were before Domain OS (1, or removed
    #     when they were not there); Spotlight takes over at the next sign-in or restart.
    try {
        $orig = @{}
        foreach ($n in 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled') { $orig[$n] = 'unknown' }
        foreach ($f in 'state.json', 'state.original.json') {
            $main = Join-Path $data "Undo\$f"
            if (-not (Test-DomainOSFile $main)) { continue }
            try {
                $ms = Get-Content -LiteralPath $main -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
                foreach ($n in @($orig.Keys)) {
                    $rec = @($ms.registry | Where-Object { $_.path -eq 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -and $_.name -eq $n -and -not $_.unreadable })[0]
                    if ($rec) { $orig[$n] = $(if ($rec.exists) { [int]$rec.data } else { $null }) }
                }
                break
            } catch { Write-Log "The main saved state could not be read for the lock screen: $($_.Exception.Message)" }
        }
        $spotlight = -not ($orig['RotatingLockScreenEnabled'] -is [int] -and $orig['RotatingLockScreenEnabled'] -eq 0)
        $lockCopy = Join-Path $undo 'lock.jpg'
        if (-not $spotlight -and (Test-DomainOSFile $lockCopy)) { Set-LockImage $lockCopy; Write-Log 'Lock screen: the earlier picture is back' }
        if ($spotlight) {
            $default = Join-Path $env:SystemRoot 'Web\Screen\img100.jpg'
            if (Test-Path -LiteralPath $default) {
                try { Set-LockImage $default } catch { Write-Log "Lock screen: Windows' default picture could not be set first ($($_.Exception.Message)); Spotlight replaces the picture anyway" }
            }
        }
        # (New-Item only when the key is missing: -Force on an existing registry key would recreate it empty)
        if (-not (Test-Path -LiteralPath $cdm)) { New-Item -Path $cdm -Force -ErrorAction SilentlyContinue | Out-Null }
        foreach ($n in 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled') {
            $v = $orig[$n]
            if ($v -is [string]) { $v = $(if ($spotlight) { 1 } else { 0 }) }          # not known: Spotlight on, or as the picture mode needs
            if ($null -eq $v) { Remove-ItemProperty -Path $cdm -Name $n -ErrorAction SilentlyContinue }
            else { Set-ItemProperty -Path $cdm -Name $n -Value ([int]$v) -Type DWord -ErrorAction Stop }
        }
        if ($spotlight) { Write-Log 'Lock screen: Windows Spotlight is back (the Windows default; it shows its pictures after the next sign-in or restart)' }
    } catch { $bad++; Write-Log "Lock screen could not be put back: $($_.Exception.Message)" }
    if ($bad -gt 0) { Write-Log 'Something was not put back: the saved wallpaper state is kept for the next Undo'; exit 1 }
    Rename-Item -LiteralPath $stateFile -NewName ('state-restored-{0:yyyyMMdd-HHmmss}.json' -f (Get-Date)) -ErrorAction SilentlyContinue
    exit 0
}

# ======================================== Install ===================================================================
# 1. the pictures
$src = Join-Path $here 'Wallpaper'
$pics = @(Get-ChildItem -Path $src -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.jpg', '.jpeg', '.png' } | Sort-Object Name)
if ($pics.Count -eq 0) { Write-Log 'FAILED: no pictures in the playbook (a broken build): nothing changed'; exit 1 }
New-Item -ItemType Directory -Force -Path $dir | Out-Null
# The single picture of versions up to 2.1.0 would join the slideshow: it is replaced by the new set.
Remove-Item -LiteralPath (Join-Path $dir 'DomainOS.png') -Force -ErrorAction SilentlyContinue
# The dot matrix picture left the set in 2.3.11 (two soft wave pictures came instead): an earlier install's copy would stay in the slideshow.
# Pictures of earlier sets (04-dot-matrix until 2.3.10, the ten of 2.3.11-2.4.4, the fourteen of 2.4.5-2.4.8) leave the folder, so the
# slideshow shows only this set. 2.4.9 gave the set new file names: Windows kept showing its cached copies of the old ones.
# 2.6.0 brought five new pictures instead of the fourteen of 2.4.9-2.5.18 (names with -v2).
foreach ($old in @('01-signal.jpg', '02-contours.jpg', '03-aurora.jpg', '04-soft-waves.jpg', '05-horizon.jpg', '06-iso-grid.jpg', '07-frame-time.jpg', '08-chrome-flow.jpg', '09-nebula.jpg', '10-tide.jpg', '04-dot-matrix.jpg', '01-bloom.jpg', '02-lines.jpg', '03-dawn.jpg', '04-lines-left.jpg', '05-pair.jpg', '06-lines-twin.jpg', '07-core.jpg', '08-lines-dense.jpg', '09-violet.jpg', '10-lines-wave.jpg', '11-ice.jpg', '12-lines-vertical.jpg', '13-edge.jpg', '14-lines-rose.jpg', '01-bloom-v2.jpg', '02-lines-v2.jpg', '03-dawn-v2.jpg', '04-lines-left-v2.jpg', '05-pair-v2.jpg', '06-lines-twin-v2.jpg', '07-core-v2.jpg', '08-lines-dense-v2.jpg', '09-violet-v2.jpg', '10-lines-wave-v2.jpg', '11-ice-v2.jpg', '12-lines-vertical-v2.jpg', '13-edge-v2.jpg', '14-lines-rose-v2.jpg')) {
    if (-not (Test-Path -LiteralPath (Join-Path $src $old))) { Remove-Item -LiteralPath (Join-Path $dir $old) -Force -ErrorAction SilentlyContinue }
}
foreach ($p in $pics) { Copy-Item -LiteralPath $p.FullName -Destination $dir -Force }
Write-Log ("{0} pictures copied to {1}" -f $pics.Count, $dir)

# 2. what is there now (first time only)
if (-not (Test-Path $stateFile)) {
    try { New-DomainOSPrivateFolder $undo } catch { Write-Log "FAILED: the folder for the saved wallpaper could not be prepared ($($_.Exception.Message)): nothing changed"; exit 1 }
    $state = [ordered]@{ saved = (Get-Date).ToString('o'); backgroundType = $null; picture = $null; source = $null; position = 4; color = 0; cdm = [ordered]@{} }
    # The picture may live somewhere that changes (TranscodedWallpaper, a slideshow folder): a copy is kept.
    function Save-Picture([string]$path) {
        $ext = [IO.Path]::GetExtension($path); if (-not $ext) { $ext = '.jpg' }
        $copy = Join-Path $undo ('desktop' + $ext)
        Copy-Item -LiteralPath $path -Destination $copy -Force
        return $copy
    }
    try {
        $state.backgroundType = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers' -ErrorAction SilentlyContinue).BackgroundType
        $state.position = [DomainOS.Wallpaper]::GetPosition(); $state.color = [DomainOS.Wallpaper]::GetBackgroundColor()
        $current = [string][DomainOS.Wallpaper]::GetWallpaper()
        $desk = Get-ItemProperty 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue
        # Set-Wallpapers of 2.5.8 used a second folder "Domain OS Light": both names start like this.
        $ourDir = $dir
        if ($current.StartsWith($ourDir, [StringComparison]::OrdinalIgnoreCase) -or ([string]$desk.Wallpaper).StartsWith($ourDir, [StringComparison]::OrdinalIgnoreCase)) {
            # A Domain OS picture is shown already (set by 1.4.0-2.1.0): it is not the original. The main saved state
            # recorded HKCU\Control Panel\Desktop before that version's first change.
            $state.backgroundType = 0
            $recorded = $null
            $main = Join-Path $data 'Undo\state.json'
            if (Test-DomainOSFile $main) {
                try {
                    $ms = Get-Content -LiteralPath $main -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
                    $wall = $ms.registry | Where-Object { $_.path -eq 'HKCU\Control Panel\Desktop' -and $_.name -eq 'Wallpaper' -and $_.exists } | Select-Object -First 1
                    $style = $ms.registry | Where-Object { $_.path -eq 'HKCU\Control Panel\Desktop' -and $_.name -eq 'WallpaperStyle' -and $_.exists } | Select-Object -First 1
                    $tile = $ms.registry | Where-Object { $_.path -eq 'HKCU\Control Panel\Desktop' -and $_.name -eq 'TileWallpaper' -and $_.exists } | Select-Object -First 1
                    if ($wall) { $recorded = [Environment]::ExpandEnvironmentVariables([string]$wall.data) }
                    # WallpaperStyle / TileWallpaper -> desktop position (0 center, 1 tile, 2 stretch, 3 fit, 4 fill, 5 span).
                    $map = @{ '0' = 0; '2' = 2; '6' = 3; '10' = 4; '22' = 5 }
                    if ($tile -and [string]$tile.data -eq '1') { $state.position = 1 }
                    elseif ($style -and $map.ContainsKey([string]$style.data)) { $state.position = $map[[string]$style.data] }
                    else { $state.position = 4 }
                } catch { Write-Log "The main saved state could not be read for the wallpaper: $($_.Exception.Message)" }
            }
            if ($recorded -and -not $recorded.StartsWith($ourDir, [StringComparison]::OrdinalIgnoreCase) -and $recorded -notlike '*\Themes\TranscodedWallpaper*' -and (Test-Path -LiteralPath $recorded -PathType Leaf)) {
                $state.picture = Save-Picture $recorded
                Write-Log "The desktop showed the Domain OS picture of an earlier version: the original from the saved state is kept for Undo ($recorded)"
            } else {
                $default = Join-Path $env:SystemRoot 'Web\Wallpaper\Windows\img0.jpg'
                if (Test-Path -LiteralPath $default) { $state.picture = $default; $state.position = 4 }
                Write-Log 'The desktop showed the Domain OS picture of an earlier version and the original is not known any more: Undo sets the Windows default picture'
            }
        } elseif ($current -and (Test-Path -LiteralPath $current)) {
            $state.picture = Save-Picture $current
            $state.source = [string]$desk.Wallpaper   # the user's own file: Undo shows it again if it is still there
        }
    } catch { Write-Log "FAILED: the current desktop could not be read and saved for Undo ($($_.Exception.Message)): nothing changed"; exit 1 }
    $ini = Join-Path (Get-DomainOSUserFolder 'ApplicationData') 'Microsoft\Windows\Themes\slideshow.ini'
    if (Test-Path $ini) { Copy-Item $ini (Join-Path $undo 'slideshow.ini') -Force }
    & reg.exe export 'HKCU\Control Panel\Personalization\Desktop Slideshow' (Join-Path $undo 'DesktopSlideshow.reg') /y 2>&1 | Out-Null
    if ($state.backgroundType -eq 3) {
        & reg.exe export $spotKey (Join-Path $undo 'DesktopSpotlight.reg') /y 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Log 'Windows Spotlight on the desktop: its setting could not be saved; Undo sets the picture of today' }
    }
    foreach ($n in 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled') {
        $v = (Get-ItemProperty -Path $cdm -Name $n -ErrorAction SilentlyContinue).$n
        $state.cdm[$n] = $v
    }
    try {
        Use-WinRt
        $stream = [Windows.System.UserProfile.LockScreen]::GetImageStream()
        if ($stream) {
            $in = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($stream)
            $out = [IO.File]::Create((Join-Path $undo 'lock.jpg')); $in.CopyTo($out); $out.Dispose(); $in.Dispose()
        }
    } catch { Write-Log "The current lock screen picture could not be saved: $($_.Exception.Message)" }
    $state | ConvertTo-Json -Depth 4 | Set-Content -Path $stateFile -Encoding UTF8
    Write-Log "Current wallpapers saved for Undo: $undo"
}

# 3. desktop slideshow + a theme to choose it again later
$bad = 0
try {
    [DomainOS.Wallpaper]::Slideshow($dir, 1, 600000)
    Write-Log 'Desktop: slideshow of the Domain OS pictures, a new one every 10 minutes'
} catch {
    Write-Log "Desktop slideshow could not be set ($($_.Exception.Message)): the first picture is set instead"
    try { [DomainOS.Wallpaper]::SetWallpaper((Join-Path $dir $pics[0].Name)); [DomainOS.Wallpaper]::SetPosition(4) } catch { $bad++; Write-Log "FAILED: desktop picture could not be set: $($_.Exception.Message)" }
}
try {
    New-Item -ItemType Directory -Force -Path (Split-Path $themeFile) | Out-Null
    @"
[Theme]
DisplayName=Domain OS

[Control Panel\Desktop]
Wallpaper=$(Join-Path $dir $pics[0].Name)
TileWallpaper=0
WallpaperStyle=10

[VisualStyles]
Path=%SystemRoot%\resources\Themes\Aero\Aero.msstyles
ColorStyle=NormalColor
Size=NormalSize
SystemMode=Dark
AppMode=Dark

[Slideshow]
Interval=600000
Shuffle=1
ImagesRootPath=$dir

[MasterThemeSelector]
MTSM=DABJDKT
"@ | Set-Content -Path $themeFile -Encoding Unicode
    Write-Log 'Theme "Domain OS" saved (Settings > Personalization > Themes)'
} catch { $bad++; Write-Log "FAILED: theme not saved: $($_.Exception.Message)" }

Remove-LightLook

# 4. lock screen: one picture (a file named lock*.* if there is one, otherwise the first)
$lock = @($pics | Where-Object { $_.BaseName -like 'lock*' })[0]; if (-not $lock) { $lock = $pics[0] }
try {
    if (-not (Test-Path -LiteralPath $cdm)) { New-Item -Path $cdm -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty -Path $cdm -Name 'RotatingLockScreenEnabled' -Value 0 -Type DWord
    Set-ItemProperty -Path $cdm -Name 'RotatingLockScreenOverlayEnabled' -Value 0 -Type DWord
    Set-LockImage (Join-Path $dir $lock.Name)
    Write-Log "Lock screen: $($lock.Name). Slideshow there: Settings > Personalization > Lock screen > Slideshow > Browse > $dir"
} catch { $bad++; Write-Log "FAILED: lock screen picture could not be set: $($_.Exception.Message)" }
if ($bad -gt 0) { Write-Log "FAILED: $bad part(s) of the wallpapers were not set (see above); Undo still puts back the saved look"; exit 1 }
exit 0
