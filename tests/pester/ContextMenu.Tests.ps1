# Set-ContextMenu.ps1 (the extra right-click entries, since 2.4.15) in a sandbox with the fake registry: what it adds,
# that every command runs DomainOS-Menu.ps1 without a console window, and that -Restore (what Undo calls) removes
# exactly its own keys and nothing else.
BeforeAll { . (Join-Path $PSScriptRoot 'Harness.ps1') }

Describe 'Set-ContextMenu.ps1' {
    BeforeEach { Reset-DosWorld; $script:sb = New-DosSandbox; $script:cm = Join-Path $script:sb.Exe 'Set-ContextMenu.ps1' }
    AfterEach { Remove-DosSandbox $script:sb }

    It 'adds the file, folder and desktop entries, each running DomainOS-Menu.ps1 through conhost --headless' {
        $r = Invoke-DosScript $script:cm
        $r.Code | Should -Be 0 -Because $r.Out
        $cls = 'HKCU\Software\Classes'
        foreach ($k in '*\shell\DomainOS.Hash', '*\shell\DomainOS.Unblock', 'Directory\shell\DomainOS.AdminTerminal', 'Directory\Background\shell\DomainOS.AdminTerminal', 'Directory\shell\DomainOS.Hidden', 'Directory\Background\shell\DomainOS.Hidden') {
            Test-DosRegKey "$cls\$k\command" | Should -BeTrue -Because "$k is added"
            $c = Get-DosRegValue "$cls\$k\command" '(default)'
            $c | Should -Match 'conhost\.exe" --headless' -Because 'no console window flashes'
            $c | Should -Match 'Domain OS[\\/]DomainOS-Menu\.ps1" -Action (Hash|Unblock|AdminTerminal|Hidden)'
            Get-DosRegValue "$cls\$k" 'MUIVerb' | Should -Not -BeNullOrEmpty
        }
        Get-DosRegValue "$cls\*\shell\DomainOS.Hash\command" '(default)' | Should -Match '-Path "%1"$'
        Get-DosRegValue "$cls\Directory\Background\shell\DomainOS.AdminTerminal\command" '(default)' | Should -Match '-Path "%V"$'
        Test-DosRegKey "$cls\Directory\shell\DomainOS.AdminTerminal" | Should -BeTrue
        (Get-DosRegValues "$cls\Directory\shell\DomainOS.AdminTerminal").Contains('HasLUAShield') | Should -BeTrue -Because 'the shield shows it asks for administrator rights'
        $d = "$cls\DesktopBackground\Shell\DomainOS"
        Get-DosRegValue $d 'MUIVerb' | Should -Be 'Domain OS'
        (Get-DosRegValues $d).Contains('SubCommands') | Should -BeTrue -Because 'the entries come from its own shell subkey'
        foreach ($s in 'a.RestartExplorer', 'b.CloseHung', 'c.Toolbox') { Test-DosRegKey "$d\shell\$s\command" | Should -BeTrue -Because "$s is in the Domain OS submenu" }
        Get-DosRegValue "$d\shell\c.Toolbox\command" '(default)' | Should -Match 'DomainScheduler\.exe"$'
        Test-Path -LiteralPath (Join-Path $script:sb.Data 'Undo\contextmenu.flag') | Should -BeTrue -Because 'Undo finds what to remove by this mark'
    }
    It '-Restore (Undo) removes exactly its own keys; other programs'' entries and the classic-menu switch stay' {
        Set-DosRegValue 'HKCU\Software\Classes\*\shell\7-Zip' 'MUIVerb' 'String' '7-Zip'
        Set-DosRegValue 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '' 'String' ''
        (Invoke-DosScript $script:cm).Code | Should -Be 0
        $r = Invoke-DosScript $script:cm @{ Restore = $true }
        $r.Code | Should -Be 0 -Because $r.Out
        @($global:DosReg.Keys | Where-Object { $_ -match '\\domainos\.|\\shell\\domainos' }).Count | Should -Be 0 -Because 'every DomainOS key is gone'
        Test-DosRegKey 'HKCU\Software\Classes\*\shell\7-Zip' | Should -BeTrue
        Test-DosRegKey 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' | Should -BeTrue
        Test-Path -LiteralPath (Join-Path $script:sb.Data 'Undo\contextmenu.flag') | Should -BeFalse
    }
    It 'Undo-DomainOS.ps1 calls it with -Restore when the mark is there' {
        $u = Get-Content -Raw (Join-Path $script:sb.Exe 'Undo-DomainOS.ps1')
        $u | Should -Match "contextmenu\.flag"
        $u | Should -Match "Invoke-Restore \`$cmScript"
    }
}
