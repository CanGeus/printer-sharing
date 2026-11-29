#Requires -Version 5.1
<#
.SYNOPSIS
    Test untuk Menu.ps1 (logika menu, tanpa menjalankan menunya).

.DESCRIPTION
    Catatan soal versi Pester:

      - Pester 3.x menjalankan setiap It di scope yang sama dengan file test,
        jadi setup di top-level sudah cukup.
      - Pester 5+ menjalankan setiap It di scope terpisah, sehingga setup
        (dot-source) diulang lagi di dalam BeforeAll.
#>

$script:RepoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')

# Menu.ps1 sengaja tidak dijalankan saat di-dot-source, jadi aman dimuat di sini.
. (Join-Path $script:RepoRoot 'Menu.ps1')

if ((Get-PesterMajorVersion) -ge 5) {
    BeforeAll {
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        . (Join-Path $PSScriptRoot 'TestHelpers.ps1')
        . (Join-Path $RepoRoot 'Menu.ps1')
    }
}

Describe 'Menu.ps1 - pemuatan' {
    It 'tidak menjalankan menu saat di-dot-source' {
        Assert-NotNull (Get-Command -Name 'Start-Menu' -ErrorAction SilentlyContinue) 'Fungsi Start-Menu tidak terdefinisi.'
    }

    It 'membaca versi dari file VERSION' {
        $expected = (Get-Content -LiteralPath (Join-Path $RepoRoot 'VERSION') -TotalCount 1).Trim()
        Assert-Equal $Script:Version $expected
    }

    It 'menyimpan root di folder repositori' {
        Assert-Equal $Script:Root $RepoRoot
    }
}

Describe 'Menu.ps1 - deteksi OS' {
    It 'mengenali keluarga OS' {
        Assert-True (@('Win7', 'Win8', 'Win10', 'Win11') -contains $Script:OsFamily) ("OS tidak dikenal: " + $Script:OsFamily)
    }

    It 'menunjuk script host yang ada' {
        $p = Get-HostScript
        Assert-True (Test-Path -LiteralPath $p) ("Script host tidak ada: " + $p)
    }

    It 'menunjuk script klien yang ada' {
        $p = Get-ClientScript
        Assert-True (Test-Path -LiteralPath $p) ("Script klien tidak ada: " + $p)
    }

    It 'memberi label OS yang tidak kosong' {
        Assert-True ((Get-OsLabel).Length -gt 0)
    }
}

Describe 'Menu.ps1 - bahasa' {
    It 'menerjemahkan kunci di kedua bahasa' {
        $before = $Script:Lang
        try {
            $Script:Lang = 'id'
            Assert-Equal (T 'itemExit') 'KELUAR'
            $Script:Lang = 'en'
            Assert-Equal (T 'itemExit') 'EXIT'
        }
        finally {
            $Script:Lang = $before
        }
    }

    It 'memakai Indonesia sebagai fallback' {
        $before = $Script:Lang
        try {
            $Script:Lang = 'xx'
            Assert-Equal (T 'itemExit') 'KELUAR'
        }
        finally {
            $Script:Lang = $before
        }
    }

    It 'mengembalikan nama kunci bila kunci tidak ada' {
        Assert-Equal (T 'kunci.tidak.ada.xyz') 'kunci.tidak.ada.xyz'
    }

    It 'punya daftar kunci yang sama untuk ID dan EN' {
        $idKeys = @($Script:Strings['id'].Keys)
        $enKeys = @($Script:Strings['en'].Keys)
        $missingEn = @($idKeys | Where-Object { -not $Script:Strings['en'].ContainsKey($_) })
        $missingId = @($enKeys | Where-Object { -not $Script:Strings['id'].ContainsKey($_) })
        Assert-Equal $missingEn.Count 0 ('Kunci hilang di EN: ' + ($missingEn -join ', '))
        Assert-Equal $missingId.Count 0 ('Kunci hilang di ID: ' + ($missingId -join ', '))
    }
}

Describe 'Menu.ps1 - format argumen' {
    It 'memformat hashtable sebagai parameter bernama' {
        $s = Format-ToolArgs @{ Server = 'PC-TEST'; Repair = $true; SetDefault = $false }
        Assert-Match $s '-Server "PC-TEST"'
        Assert-Match $s '-Repair'
        Assert-NotMatch $s '-SetDefault'
    }

    It 'memformat array sebagai argumen posisional' {
        $s = Format-ToolArgs @('PC-TEST', 'SHARE-X', '-', '-', 'test', '-')
        Assert-Equal $s 'PC-TEST SHARE-X - - test -'
    }

    It 'mengembalikan teks kosong untuk argumen kosong' {
        Assert-Equal (Format-ToolArgs $null) ''
    }
}

Describe 'Menu.ps1 - printer' {
    It 'Get-LocalPrinterNames mengembalikan daftar tanpa error' {
        $names = @(Get-LocalPrinterNames)
        foreach ($n in $names) { Assert-True ($n.Length -gt 0) }
    }

    It 'Get-SharedPrinters mengembalikan objek dengan properti Name/ShareName' {
        $shared = @(Get-SharedPrinters)
        foreach ($p in $shared) {
            Assert-NotNull $p.Name
            Assert-True ($p.PSObject.Properties.Name -contains 'ShareName')
        }
    }

    It 'Get-ShareStatusText mengembalikan teks' {
        Assert-True ((Get-ShareStatusText).Length -gt 0)
    }

    It 'Test-IsAdmin mengembalikan boolean' {
        Assert-True ((Test-IsAdmin) -is [bool])
    }
}

Describe 'Menu.ps1 - pemeriksaan awal' {
    It 'mengembalikan daftar pemeriksaan untuk konteks Host' {
        $checks = Test-Preflight -Context 'Host'
        Assert-True ($checks.Count -ge 3) 'Pemeriksaan awal Host terlalu sedikit.'
        foreach ($c in $checks) {
            Assert-True (@('OK', 'WARN', 'FAIL') -contains $c.Status) ('Status tidak dikenal: ' + $c.Status)
            Assert-True ($c.Name.Length -gt 0) 'Nama pemeriksaan kosong.'
        }
    }

    It 'memeriksa konektivitas host pada konteks Client' {
        $checks = Test-Preflight -Context 'Client' -Server $env:COMPUTERNAME
        $server = @($checks | Where-Object { $_.Key -eq 'pfServer' })
        Assert-Equal $server.Count 1
    }

    It 'melewati pemeriksaan host bila Server kosong' {
        $checks = Test-Preflight -Context 'Client'
        $server = @($checks | Where-Object { $_.Key -eq 'pfServer' })
        Assert-Equal $server.Count 0
    }

    It 'memeriksa ketersediaan backup pada konteks Rollback' {
        $checks = Test-Preflight -Context 'Rollback'
        $backup = @($checks | Where-Object { $_.Key -eq 'pfBackup' })
        Assert-Equal $backup.Count 1
    }

    It 'memeriksa jumlah printer pada konteks Host' {
        $checks = Test-Preflight -Context 'Host'
        $printer = @($checks | Where-Object { $_.Key -eq 'pfPrinter' })
        Assert-Equal $printer.Count 1
    }
}

Describe 'Menu.ps1 - verifikasi akhir' {
    It 'Test-SharePresent mengembalikan boolean' {
        Assert-True ((Test-SharePresent -ShareName 'PASTI-TIDAK-ADA-XYZ') -is [bool])
    }

    It 'Test-LocalPrinterMatch mengembalikan boolean' {
        Assert-True ((Test-LocalPrinterMatch -Name 'PASTI-TIDAK-ADA-XYZ') -is [bool])
    }

    It 'Test-CompatFixApplied mengembalikan boolean' {
        Assert-True ((Test-CompatFixApplied) -is [bool])
    }

    It 'Test-SpoolerRunning mengembalikan boolean' {
        Assert-True ((Test-SpoolerRunning) -is [bool])
    }

    It 'mengenali printer yang memang sedang dibagikan' {
        $shared = @(Get-SharedPrinters)
        if ($shared.Count -gt 0) {
            Assert-True (Test-SharePresent -PrinterName $shared[0].Name -ShareName $shared[0].ShareName)
        }
    }
}

Describe 'Menu.ps1 - kemudahan pengguna' {
    It 'memiliki fungsi laporan, dashboard, dan uji cetak' {
        foreach ($name in @('Export-DiagnosticReport', 'Show-StatusDashboard', 'Send-TestPage',
                           'Get-RemoteShareNames', 'Select-RemoteShare')) {
            Assert-NotNull (Get-Command -Name $name -ErrorAction SilentlyContinue) ('Fungsi tidak ada: ' + $name)
        }
    }

    It 'Invoke-Tool mendukung -NoPause' {
        $cmd = Get-Command -Name 'Invoke-Tool'
        Assert-True ($cmd.Parameters.ContainsKey('NoPause')) 'Parameter NoPause tidak terdaftar.'
    }

    It 'Get-RemoteShareNames mengembalikan array untuk host lokal' {
        $names = @(Get-RemoteShareNames -Server $env:COMPUTERNAME)
        Assert-True ($names -is [array])
    }

    It 'Get-RemoteShareNames mengembalikan kosong bila host kosong' {
        $names = @(Get-RemoteShareNames -Server '')
        Assert-Equal $names.Count 0
    }

    It 'menu utama menampilkan item STATUS dan UJI CETAK' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'itemStatus'
        Assert-Match $c 'itemTestPrint'
    }

    It 'diagnosa menawarkan penyimpanan laporan' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'qSaveReport'
        Assert-Match $c 'diagnosa-'
    }
}

Describe 'Menu.ps1 - keandalan operasi' {
    It 'pre-check Repair memeriksa ketersediaan backup' {
        $checks = Test-Preflight -Context 'Repair'
        $backup = @($checks | Where-Object { $_.Key -eq 'pfBackup' })
        Assert-Equal $backup.Count 1
    }

    It 'Read-BackupForVerify mengembalikan null untuk file yang tidak ada' {
        Assert-False (Read-BackupForVerify -Path (Join-Path $RepoRoot 'tidak-ada.json'))
    }

    It 'Get-BackupProp membaca properti PSCustomObject dan hashtable' {
        $obj = New-Object PSObject -Property @{ Nama = 'nilai' }
        Assert-Equal (Get-BackupProp $obj 'Nama') 'nilai'
        $hash = @{ Nama = 'lain' }
        Assert-Equal (Get-BackupProp $hash 'Nama') 'lain'
    }

    It 'Test-RollbackApplied mengembalikan boolean untuk file yang tidak ada' {
        Assert-False (Test-RollbackApplied -BackupFile (Join-Path $RepoRoot 'tidak-ada.json'))
    }

    It 'Test-RollbackApplied memverifikasi backup nyata bila tersedia' {
        $dir = Join-Path $env:ProgramData 'PrinterShare\logs'
        $backup = Get-ChildItem -LiteralPath $dir -Filter 'backup-*.json' -ErrorAction SilentlyContinue |
                  Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($backup) {
            Assert-True ((Test-RollbackApplied -BackupFile $backup.FullName) -is [bool])
        }
    }

    It 'menu menawarkan dry-run dan pengecekan bentrok share' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'qDryRun'
        Assert-Match $c 'shareConflict'
        Assert-Match $c 'fixSummary1'
        Assert-Match $c 'Test-RollbackApplied'
    }
}

Describe 'Menu.ps1 - mode CLI & profil koneksi' {
    It 'menyediakan parameter Doctor dan Action' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c '\[switch\]\$Doctor'
        Assert-Match $c '\[string\]\$Action'
        Assert-Match $c '\[string\]\$ConfigPath'
        Assert-Match $c 'function Invoke-Doctor'
    }

    It 'Pause-Menu tidak menunggu input saat non-interaktif' {
        $before = $Script:NonInteractive
        try {
            $Script:NonInteractive = $true
            Pause-Menu | Out-Null
        }
        finally { $Script:NonInteractive = $before }
    }

    It 'Read-SettingsFile membaca key=value dan mengabaikan komentar' {
        $tmp = Join-Path $env:TEMP ('printersharing-settings-' + [guid]::NewGuid().ToString('N') + '.txt')
        try {
            @('# komentar', '; komentar juga', 'Language=en', 'DoctorStrict=1') |
                Set-Content -LiteralPath $tmp -Encoding ASCII
            $data = Read-SettingsFile -Path $tmp
            Assert-Equal (Get-DictValue $data 'language') 'en'
            Assert-Equal (Get-DictValue $data 'doctorstrict') '1'
        }
        finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }

    It 'Get-ConfigBool memakai nilai config dan fallback default' {
        $oldPath = $Script:ConfigPath
        $oldCache = $Script:Config
        $tmp = Join-Path $env:TEMP ('printersharing-config-' + [guid]::NewGuid().ToString('N') + '.txt')
        try {
            @('DoctorStrict=1', 'DoctorReport=0') | Set-Content -LiteralPath $tmp -Encoding ASCII
            $Script:ConfigPath = $tmp
            $Script:Config = $null
            Assert-True (Get-ConfigBool 'DoctorStrict' $false)
            Assert-False (Get-ConfigBool 'DoctorReport' $true)
            Assert-True (Get-ConfigBool 'KunciTidakAda' $true)
        }
        finally {
            $Script:ConfigPath = $oldPath
            $Script:Config = $oldCache
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }

    It 'profil koneksi tersimpan tanpa password, lalu bisa dihapus' {
        $oldPath = $Script:ProfilePath
        $tmp = Join-Path $env:TEMP ('printersharing-profile-' + [guid]::NewGuid().ToString('N') + '.txt')
        try {
            $Script:ProfilePath = $tmp
            Assert-False ((Get-LastConnectionProfile).Server -ne '')
            Assert-True (Save-LastConnectionProfile -Server 'HOST1' -ShareName 'SHARE1' -User 'user1')
            $saved = Get-LastConnectionProfile
            Assert-Equal $saved.Server 'HOST1'
            Assert-Equal $saved.ShareName 'SHARE1'
            Assert-Equal $saved.User 'user1'
            $text = (Get-Content -LiteralPath $tmp | Out-String)
            Assert-False ($text -match '(?m)^password=')
            Assert-True (Remove-LastConnectionProfile)
            Assert-False (Test-Path -LiteralPath $tmp)
        }
        finally {
            $Script:ProfilePath = $oldPath
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }

    It 'Doctor menghitung FAIL preflight dan mengikuti config DoctorStrict' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'DoctorStrict'
        Assert-Match $c 'Script:ExitCode = 1'
        Assert-Match $c "Context 'Diagnose' -Server"
    }

    It 'menu KLIEN menawarkan profil terakhir' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'clientItemProfile'
        Assert-Match $c 'qUseProfile'
        Assert-Match $c 'function Show-ProfileMenu'
    }
}

Describe 'Menu.ps1 - skenario negatif & verifikasi' {
    It 'pre-check Klien menandai host yang tidak terjangkau sebagai FAIL' {
        $checks = Test-Preflight -Context 'Client' -Server '192.0.2.1'
        $server = @($checks | Where-Object { $_.Key -eq 'pfServer' })
        Assert-Equal $server.Count 1
        Assert-Equal $server[0].Status 'FAIL'
    }

    It 'pre-check Rollback gagal bila folder log kosong' {
        $oldDir = $Script:LogDir
        $tmp = Join-Path $env:TEMP ('printersharing-emptylog-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            $Script:LogDir = $tmp
            Assert-False (Get-LatestBackupFile)

            $checks = Test-Preflight -Context 'Rollback'
            $backup = @($checks | Where-Object { $_.Key -eq 'pfBackup' })
            Assert-Equal $backup.Count 1
            Assert-Equal $backup[0].Status 'FAIL'
        }
        finally {
            $Script:LogDir = $oldDir
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'pre-check Repair hanya memberi WARN bila belum ada backup' {
        $oldDir = $Script:LogDir
        $tmp = Join-Path $env:TEMP ('printersharing-emptylog-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            $Script:LogDir = $tmp
            $checks = Test-Preflight -Context 'Repair'
            $backup = @($checks | Where-Object { $_.Key -eq 'pfBackup' })
            Assert-Equal $backup.Count 1
            Assert-Equal $backup[0].Status 'WARN'
        }
        finally {
            $Script:LogDir = $oldDir
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'Show-Preflight non-blocking tetap lanjut walau ada FAIL' {
        $checks = @((New-PreflightCheck 'pfSpooler' 'FAIL' 'uji'))
        Assert-True (Show-Preflight -Checks $checks -Blocking $false)
    }

    It 'verifikasi unshare memakai daftar printer tiruan' {
        $fake = @((New-Object PSObject -Property @{ Name = 'PRINTER_UJI'; ShareName = 'SHARE_UJI' }))
        Assert-True (Test-SharePresent -PrinterName 'PRINTER_UJI' -Shared $fake)
        Assert-True (Test-SharePresent -ShareName 'SHARE_UJI' -Shared $fake)
        Assert-False (Test-SharePresent -PrinterName 'PRINTER_UJI' -Shared @())
        Assert-False (Test-SharePresent -ShareName 'SHARE_UJI' -Shared @())
    }

    It 'verifikasi koneksi klien memakai daftar printer tiruan' {
        $names = @('\\HOST-UJI\SHARE_UJI', 'Microsoft Print to PDF')
        Assert-True (Test-LocalPrinterMatch -Name '\\HOST-UJI\SHARE_UJI' -Names $names)
        Assert-True (Test-LocalPrinterMatch -ShareName 'SHARE_UJI' -Names $names)
        Assert-False (Test-LocalPrinterMatch -ShareName 'SHARE_LAIN' -Names $names)
    }

    It 'verifikasi rollback mendeteksi nilai registry yang cocok dan yang berubah' {
        $regPath = 'HKCU:\Software\PrinterShareTests\' + [guid]::NewGuid().ToString('N')
        $tmp = Join-Path $env:TEMP ('printersharing-backup-' + [guid]::NewGuid().ToString('N') + '.json')
        try {
            New-Item -Path $regPath -Force | Out-Null
            New-ItemProperty -Path $regPath -Name 'Probe' -Value 'sebelum' -Force | Out-Null

            $entry = @{
                Path = $regPath
                Name = 'Probe'
                Existed = $true
                OldValue = 'sebelum'
            }
            $data = @{ Registry = @($entry) }
            # JavaScriptSerializer gagal di PowerShell 7 (System.Web.UI), jadi
            # fixture ditulis dengan cmdlet JSON yang ada di PS 5.1 dan PS 7.
            $data | ConvertTo-Json -Depth 5 -Compress | Set-Content -LiteralPath $tmp -Encoding UTF8

            Assert-True (Test-RollbackApplied -BackupFile $tmp)
            New-ItemProperty -Path $regPath -Name 'Probe' -Value 'sesudah' -Force | Out-Null
            Assert-False (Test-RollbackApplied -BackupFile $tmp)
        }
        finally {
            Remove-Item -LiteralPath $regPath -Recurse -Force -ErrorAction SilentlyContinue
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }

    It 'verifikasi rollback menerima journal Win7 berupa teks' {
        $tmp = Join-Path $env:TEMP ('printersharing-win7-' + [guid]::NewGuid().ToString('N') + '.txt')
        try {
            'journal win7' | Set-Content -LiteralPath $tmp -Encoding ASCII
            Assert-True (Test-RollbackApplied -BackupFile $tmp -IsWin7 $true)
            Assert-False (Test-RollbackApplied -BackupFile $tmp -IsWin7 $false)
        }
        finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }

    It 'unshare dan rollback memanggil verifikasi akhir' {
        $c = Get-Content -LiteralPath (Join-Path $RepoRoot 'Menu.ps1') -Raw
        Assert-Match $c 'Test-SharePresent -PrinterName \$target.Name -ShareName \$target.ShareName'
        Assert-Match $c 'Test-RollbackApplied -BackupFile \$backupFile'
    }
}
