#Requires -Version 2.0
<#
.SYNOPSIS
    Menu interaktif Printer Sharing Toolkit (dwibahasa ID/EN).

.DESCRIPTION
    Pembungkus ramah pengguna untuk seluruh script toolkit:
    HOST (bagikan), KLIEN (sambung), DIAGNOSA, PERBAIKAN, ROLLBACK,
    LOG, BANTUAN, dan ganti BAHASA.

    Jalankan lewat Menu.cmd (otomatis meminta hak Administrator).

    Kompatibel PowerShell 2.0 (Windows 7) sampai 5.1+ (Windows 10/11).

.NOTES
    Script ini HANYA memanggil script asli di folder host\, client\, dan tools\.
    Script asli tidak diubah, jadi tetap bisa dipakai manual seperti sebelumnya.

    Saat di-dot-source (untuk pengujian), menu tidak dijalankan; hanya
    fungsi dan variabelnya yang dimuat.

    Mode non-interaktif (Batch C):
      Menu.ps1 -Doctor                       pemeriksaan cepat (read-only)
      Menu.ps1 -Action status                ringkasan kondisi PC
      Menu.ps1 -Action report -Server HOST   laporan diagnosa ke file
      Menu.ps1 -Action help                  daftar opsi CLI
    Config opsional: %ProgramData%\PrinterShare\config.txt (key=value).
#>
param(
    [switch]$Doctor,
    [string]$Action = '',
    [string]$Language = '',
    [string]$Server = '',
    [string]$Share = '',
    [string]$ConfigPath = ''
)

$ErrorActionPreference = 'Continue'

# ---------------------------------------------------------------------------
# Lokasi script (PowerShell 2.0 tidak punya variabel otomatis PSScriptRoot)
# ---------------------------------------------------------------------------
$Script:Root = Split-Path -Parent $MyInvocation.MyCommand.Definition

# Mode CLI tidak boleh menunggu Enter, agar aman dipakai di scheduled task.
$Script:NonInteractive = $false
$Script:ExitCode = 0
$Script:Config = $null
if ($ConfigPath -ne '') { $Script:ConfigPath = $ConfigPath }
else { $Script:ConfigPath = Join-Path $env:ProgramData 'PrinterShare\config.txt' }
$Script:ProfilePath = Join-Path $env:ProgramData 'PrinterShare\last-connection.txt'
$Script:LogDir = Join-Path $env:ProgramData 'PrinterShare\logs'

# Versi aplikasi (dibaca dari file VERSION)
$Script:Version = '1.0.0'
$Script:VersionFile = Join-Path $Script:Root 'VERSION'
if (Test-Path -LiteralPath $Script:VersionFile) {
    try {
        $firstLine = Get-Content -LiteralPath $Script:VersionFile | Select-Object -First 1
        if ($firstLine) { $Script:Version = ([string]$firstLine).Trim() }
    }
    catch { }
}

# ---------------------------------------------------------------------------
# Bahasa (ID / EN)
# ---------------------------------------------------------------------------
$Script:Lang = 'id'
$Script:LangFile = Join-Path $env:ProgramData 'PrinterShare\lang.txt'

$Script:Strings = @{
    id = @{
        title          = 'PRINTER SHARING TOOLKIT'
        osLine         = 'OS ini'
        shareStatus    = 'Printer dibagikan'
        statusNone     = 'belum ada'
        itemHost       = 'HOST      - Bagikan printer dari PC ini'
        itemClient     = 'KLIEN     - Sambungkan ke printer yang dibagikan'
        itemDiag       = 'DIAGNOSA  - Cek masalah sharing (read-only)'
        itemFix        = 'PERBAIKAN - Fix kompatibilitas Windows 7'
        itemRollback   = 'ROLLBACK  - Kembalikan pengaturan host'
        itemLogs       = 'LOG       - Lihat log & backup terakhir'
        itemHelp       = 'BANTUAN   - Panduan singkat & buka README'
        itemLang       = 'BAHASA    - Ganti bahasa (ID/EN)'
        itemStatus     = 'STATUS    - Ringkasan kondisi PC ini'
        itemTestPrint  = 'UJI CETAK - Kirim halaman uji ke printer'
        itemExit       = 'KELUAR'
        choose         = 'Pilih'
        unknownChoice  = 'Pilihan tidak dikenal.'
        cancelled      = 'Dibatalkan.'
        pressEnter     = 'Tekan Enter untuk kembali ke menu'
        invalidYesNo   = 'Jawab y atau n.'
        back           = 'Kembali'

        adminWarn1     = 'PERHATIAN: menu ini belum berjalan sebagai Administrator.'
        adminWarn2     = 'Sebaiknya tutup lalu jalankan lewat Menu.cmd.'
        adminWarn3     = 'Tekan Enter untuk lanjut apa adanya'

        osWin7         = 'Windows 7'
        osWin8         = 'Windows 8/8.1 (belum resmi didukung)'
        osWin10        = 'Windows 10'
        osWin11        = 'Windows 11'

        labelPickPrinter = 'Pilih nomor, atau ketik nama printer persis (Enter = batal)'
        noPrinters       = 'Tidak ada printer terdeteksi di PC ini.'
        detectedPrinters = 'Printer yang terdeteksi:'
        outOfRange       = 'Nomor di luar rentang.'
        required         = '{0} wajib diisi.'
        qHost            = 'Nama/IP komputer host (tanpa \\ )'
        qShare           = 'Nama share printer (lihat output script host)'

        hostHeader     = 'HOST - Bagikan printer dari PC ini'
        hostScriptNote = 'Script host otomatis dipilih untuk: {0}'
        hostItemList   = 'Tampilkan daftar printer di PC ini'
        hostItemShare  = 'Bagikan printer (langkah demi langkah)'
        hostItemDry    = 'Simulasi dulu (dry-run, tidak mengubah apa pun)'
        hostItemUnshare = 'Berhenti membagikan printer (unshare)'
        dryRunNote     = 'Mode SIMULASI (dry-run): tidak ada perubahan yang diterapkan.'
        qDryRun        = 'Simulasi dulu (tidak ada perubahan)?'
        dryRunSkipped  = 'Simulasi: tidak ada perubahan yang diterapkan.'
        shareConflict  = 'Nama share "{0}" sudah dipakai printer "{1}".'
        qShareConflict = 'Tetap pakai nama share ini?'
        qShareName     = 'Nama share (opsional, Enter = otomatis dari nama printer)'
        qSmb2          = 'Aktifkan SMB2 bila dimatikan?'
        qLegacy        = 'Ada klien Windows 7 di jaringan? (menurunkan keamanan)'
        qGuest         = 'Izinkan akses tanpa password (guest)?'
        qNetbios       = 'Aktifkan NetBIOS (memudahkan Win7 menemukan PC)?'
        qEveryone      = 'Izinkan semua orang mencetak (Everyone: Print)?'
        qApply         = 'Terapkan sekarang?'
        hostNotShared  = 'Tidak ada printer yang sedang dibagikan.'
        sharedPrinters = 'Printer yang sedang dibagikan:'
        qUnshare       = 'Berhenti membagikan printer ini?'
        unshareDone    = 'Berhasil berhenti membagikan printer.'
        unshareFail    = 'Gagal berhenti membagikan printer (kode {0}).'

        clientHeader      = 'KLIEN - Sambungkan ke printer yang dibagikan'
        clientOsNote      = 'OS klien ini: {0}'
        clientItemList    = 'Lihat printer yang dibagikan di host'
        clientItemConnect = 'Sambungkan ke printer host'
        clientItemRepair  = 'Sambungkan ulang / perbaiki (Repair)'
        clientItemBatch   = 'Sambung cepat via batch (khusus Win7 64-bit)'
        clientItemLocal   = 'Mode LocalPort + driver 32-bit (khusus Win7 32-bit)'
        clientItemProfile = 'Profil koneksi terakhir (lihat/hapus)'
        onlyWin7          = 'Pilihan hanya untuk Windows 7.'
        remoteShareList   = 'Printer yang ditemukan di host:'
        remoteNone        = 'Tidak ada printer shared yang bisa dibaca otomatis.'
        qConnectFromList  = 'Sambungkan ke salah satu printer di atas?'
        qDriverInf        = 'Path file driver 32-bit (.inf)'
        driverRequired    = 'DriverInf wajib untuk mode LocalPort.'
        qSetDefault       = 'Jadikan printer default?'
        qTestPage         = 'Cetak halaman uji setelah tersambung?'
        qSaveCred         = 'Simpan kredensial (bila host minta login)?'
        qCompatFix        = 'Terapkan fix kompatibilitas RPC (error 0x0000011b)?'
        profileFound      = 'Profil terakhir: {0}'
        profileEmpty      = 'Belum ada profil koneksi terakhir.'
        qUseProfile       = 'Gunakan profil terakhir ini?'
        qClearProfile     = 'Hapus profil koneksi terakhir?'
        profileCleared    = 'Profil koneksi terakhir dihapus.'

        diagHeader  = 'DIAGNOSA - Cek masalah sharing (read-only)'
        diagNote1   = 'Kosongkan nama host bila ingin memeriksa PC ini sendiri.'
        diagNote2   = 'Jalankan di HOST dan di KLIEN untuk membandingkan hasil.'
        qServer     = 'Nama/IP host (Enter = PC ini)'
        qShareOpt   = 'Nama share printer (opsional)'
        qPrinterOpt = 'Nama printer lokal untuk cek driver (opsional)'
        qSaveReport = 'Simpan laporan diagnosa ini ke file teks?'
        reportTitle = 'Laporan diagnosa Printer Sharing Toolkit'
        reportSaved = 'Laporan tersimpan: {0}'
        reportFail  = 'Gagal menyimpan laporan: {0}'

        doctorHeader  = 'DOCTOR - Pemeriksaan cepat (read-only)'
        doctorSummary = 'DOCTOR selesai: {0} OK, {1} peringatan, {2} gagal.'

        fixHeader    = 'PERBAIKAN - Kompatibilitas Windows 7'
        fixNote1     = 'Menyetel ulang RpcAuthnLevelPrivacyEnabled dan kebijakan Point and Print'
        fixNote2     = 'pada PC ini (biasanya di HOST) untuk mengatasi error 0x0000011b'
        fixNote3     = 'dan 0x00000bc4 dari klien lama.'
        qFixLegacy   = 'Aktifkan mode kompatibel Windows 7 (menurunkan keamanan)?'
        qFixGuest    = 'Sekaligus izinkan akses tanpa password (guest)?'
        fixSummary1  = '  - RpcAuthnLevelPrivacyEnabled = 0 (mengatasi 0x0000011b)'
        fixSummary2  = '  - Kebijakan Point and Print untuk klien lama (0x00000bc4)'
        fixSummaryGuest = '  - Akses guest / tanpa password (TIDAK disarankan)'
        fixBackupNote = 'Semua nilai lama dicatat ke file backup agar bisa di-rollback.'
        qFixConfirm  = 'Terapkan ringkasan perubahan ini?'
        noChanges    = 'Tidak ada perubahan.'

        rbHeader    = 'ROLLBACK - Kembalikan pengaturan host'
        rbScript    = 'Script: {0}'
        rbNote      = 'Kosongkan path file untuk memakai cadangan terbaru.'
        qRbFile     = 'Path file backup/journal (opsional)'
        qRbConfirm  = 'Lanjutkan rollback?'

        logHeader    = 'LOG & BACKUP'
        logDir       = 'Folder: {0}'
        logEmpty     = 'Belum ada file log/backup.'
        logLatest    = 'File terbaru:'
        qOpenFolder  = 'Buka folder di Explorer?'
        qShowLog     = 'Tampilkan isi log terbaru?'
        logNone      = 'Tidak ada file log.'
        linesSuffix  = 'baris'

        helpHeader   = 'PANDUAN SINGKAT'
        helpBody     = @'
  Urutan pemakaian yang disarankan:

   1. Di PC yang tercolok printer (HOST), pilih menu 1 lalu bagikan printer.
      Catat nama PC host dan nama share yang ditampilkan.

   2. Di PC lain (KLIEN), pilih menu 2 lalu sambungkan ke host tersebut.

   3. Bila bermasalah, jalankan menu 3 (DIAGNOSA).

   4. Ingin membatalkan? Menu 4 (PERBAIKAN) atau menu 5 (ROLLBACK).

  Panduan lengkap ada di README.md.

  Tanpa menu (CLI):
   Menu.ps1 -Doctor       pemeriksaan cepat, tanpa mengubah apa pun
   Menu.ps1 -Action help  daftar semua opsi CLI
'@
        qOpenReadme  = 'Buka README di aplikasi default?'

        cliHeader   = 'MODE CLI / TANPA INTERAKSI'
        cliHelpBody = @'
  Jalankan dari Command Prompt ( PowerShell ):

    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Doctor
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action status
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action report -Server HOST
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action help

  Opsi:
    -Doctor           pemeriksaan cepat read-only (disarankan)
    -Action status    ringkasan kondisi PC
    -Action report    laporan diagnosa ke folder logs
    -Action help      tampilkan bantuan ini
    -Server HOST      nama/IP host untuk Doctor/report
    -Share NAMA       nama share untuk laporan
    -Language id|en   ganti bahasa untuk sesi ini
    -ConfigPath PATH  file config alternatif

  Config default: %ProgramData%\PrinterShare\config.txt
    Language=id
    DoctorReport=1     (simpan laporan otomatis setelah Doctor)
    DoctorStrict=1     (Doctor keluar dengan kode 1 bila ada FAIL)

  Jangan pernah simpan password di file config.
'@

        qUser          = 'Nama pengguna host (opsional, Enter = akun saat ini)'
        batchPassNote  = 'Password (bila perlu) diminta langsung oleh script batch dan tidak ditampilkan.'

        pfHeader            = 'PEMERIKSAAN AWAL'
        pfAdmin             = 'Hak Administrator'
        pfOs                = 'Sistem operasi'
        pfSpooler           = 'Layanan Print Spooler'
        pfPrinter           = 'Printer lokal'
        pfServer            = 'Konektivitas host'
        pfBackup            = 'File backup'
        pfRunning           = 'berjalan'
        pfStopped           = 'berhenti'
        pfSpoolerHint       = 'Coba jalankan: Start-Service Spooler'
        pfNotAdmin          = 'Operasi share/perbaikan/rollback butuh Administrator.'
        pfOsWin8            = 'Windows 8/8.1 belum resmi didukung.'
        pfNoPrinter         = 'Tidak ada printer lokal yang terdeteksi.'
        pfPrinterFound      = '{0} printer terdeteksi.'
        pfServerOk          = 'Port 445 (SMB) terbuka di {0}.'
        pfServerUnreachable = 'Port 445 (SMB) tidak terjangkau di {0}.'
        pfNoBackup          = 'Belum ada file backup/journal di folder log.'
        pfBackupNew         = 'Belum ada backup; script akan membuat backup baru.'
        pfBlocked           = 'Pemeriksaan awal menemukan masalah. Operasi dibatalkan.'
        pfContinueAnyway    = 'Tetap lanjutkan meski ada peringatan?'

        vfHeader           = 'VERIFIKASI AKHIR'
        vfSharedOk         = 'Printer "{0}" sekarang dibagikan.'
        vfSharedMissing    = 'Printer "{0}" belum terlihat dibagikan.'
        vfUnsharedOk       = 'Printer "{0}" tidak lagi dibagikan.'
        vfUnsharedMissing  = 'Printer "{0}" masih terlihat dibagikan.'
        vfConnectedOk      = 'Printer "{0}" terpasang di PC ini.'
        vfConnectedMissing = 'Printer "{0}" belum terpasang.'
        vfFixOk            = 'Perbaikan kompatibilitas sudah diterapkan (RpcAuthnLevelPrivacyEnabled = 0).'
        vfFixMissing       = 'Nilai registry perbaikan belum terlihat.'
        vfBackupOk         = 'Backup tersedia: {0}'
        vfBackupMissing    = 'File backup tidak ditemukan setelah operasi.'
        vfRollbackOk       = 'Rollback terverifikasi: nilai registry sesuai backup.'
        vfRollbackMissing  = 'Rollback belum terverifikasi; periksa file backup dan log.'
        vfRollbackSkipped  = 'Verifikasi registry dilewati (format backup Win7).'

        statusHeader   = 'STATUS - Ringkasan PC ini'
        stRole         = 'Peran'
        stRoleHost     = 'HOST (printer dibagikan)'
        stRoleClient   = 'KLIEN (printer terpasang dari host)'
        stAdmin        = 'Hak Administrator'
        stSpooler      = 'Print Spooler'
        stPrinters     = 'Printer lokal'
        stShared       = 'Printer dibagikan'
        stClients      = 'Koneksi printer ke host'
        stBackup       = 'Backup terakhir'
        stNetwork      = 'Profil jaringan aktif'
        stVersion      = 'Versi toolkit'
        stYes          = 'ya'
        stNo           = 'tidak'
        stUnknown      = '-'
        testPrintHeader = 'UJI CETAK - Halaman uji'
        testPrintNote   = 'Memakai printui.dll. Pastikan printer default sudah benar.'
        qTestPrint     = 'Kirim halaman uji ke printer ini?'
        testPrintDone  = 'Perintah cetak uji berhasil dikirim ke "{0}".'
        testPrintFail  = 'Gagal mengirim halaman uji (kode {0}).'

        langHeader   = 'BAHASA'
        langCurrent  = 'Bahasa saat ini: {0}'
        langName     = 'Indonesia'
        langSet      = 'Bahasa diatur ke Indonesia.'
    }
    en = @{
        title          = 'PRINTER SHARING TOOLKIT'
        osLine         = 'This OS'
        shareStatus    = 'Shared printers'
        statusNone     = 'none yet'
        itemHost       = 'HOST      - Share a printer from this PC'
        itemClient     = 'CLIENT    - Connect to a shared printer'
        itemDiag       = 'DIAGNOSE  - Check sharing problems (read-only)'
        itemFix        = 'REPAIR    - Fix Windows 7 compatibility'
        itemRollback   = 'ROLLBACK  - Restore host settings'
        itemLogs       = 'LOGS      - View recent logs & backups'
        itemHelp       = 'HELP      - Quick guide & open README'
        itemLang       = 'LANGUAGE  - Switch language (ID/EN)'
        itemStatus     = 'STATUS    - Snapshot of this PC'
        itemTestPrint  = 'TEST PRINT - Send a test page to a printer'
        itemExit       = 'EXIT'
        choose         = 'Choose'
        unknownChoice  = 'Unknown choice.'
        cancelled      = 'Cancelled.'
        pressEnter     = 'Press Enter to return to the menu'
        invalidYesNo   = 'Answer y or n.'
        back           = 'Back'

        adminWarn1     = 'WARNING: this menu is not running as Administrator.'
        adminWarn2     = 'It is better to close it and run via Menu.cmd.'
        adminWarn3     = 'Press Enter to continue anyway'

        osWin7         = 'Windows 7'
        osWin8         = 'Windows 8/8.1 (not officially supported)'
        osWin10        = 'Windows 10'
        osWin11        = 'Windows 11'

        labelPickPrinter = 'Pick a number, or type the exact printer name (Enter = cancel)'
        noPrinters       = 'No printer detected on this PC.'
        detectedPrinters = 'Detected printers:'
        outOfRange       = 'Number out of range.'
        required         = '{0} is required.'
        qHost            = 'Host name/IP (without \\ )'
        qShare           = 'Printer share name (see host script output)'

        hostHeader     = 'HOST - Share a printer from this PC'
        hostScriptNote = 'Host script auto-selected for: {0}'
        hostItemList   = 'List printers on this PC'
        hostItemShare  = 'Share a printer (step by step)'
        hostItemDry    = 'Dry-run first (changes nothing)'
        hostItemUnshare = 'Stop sharing a printer (unshare)'
        dryRunNote     = 'SIMULATION mode (dry-run): nothing is changed.'
        qDryRun        = 'Dry-run first (no changes)?'
        dryRunSkipped  = 'Dry-run: no changes were applied.'
        shareConflict  = 'Share name "{0}" is already used by printer "{1}".'
        qShareConflict = 'Keep using this share name?'
        qShareName     = 'Share name (optional, Enter = auto from printer name)'
        qSmb2          = 'Enable SMB2 if it is disabled?'
        qLegacy        = 'Any Windows 7 clients on the network? (lowers security)'
        qGuest         = 'Allow password-less access (guest)?'
        qNetbios       = 'Enable NetBIOS (helps Win7 find this PC)?'
        qEveryone      = 'Allow everyone to print (Everyone: Print)?'
        qApply         = 'Apply now?'
        hostNotShared  = 'No printer is currently shared.'
        sharedPrinters = 'Currently shared printers:'
        qUnshare       = 'Stop sharing this printer?'
        unshareDone    = 'Stopped sharing the printer.'
        unshareFail    = 'Failed to stop sharing (code {0}).'

        clientHeader      = 'CLIENT - Connect to a shared printer'
        clientOsNote      = 'This client OS: {0}'
        clientItemList    = 'List printers shared on the host'
        clientItemConnect = 'Connect to a host printer'
        clientItemRepair  = 'Reconnect / repair (Repair)'
        clientItemBatch   = 'Quick connect via batch (Win7 64-bit only)'
        clientItemLocal   = 'LocalPort mode + 32-bit driver (Win7 32-bit only)'
        clientItemProfile = 'Last connection profile (view/clear)'
        onlyWin7          = 'This option is for Windows 7 only.'
        remoteShareList   = 'Printers found on the host:'
        remoteNone        = 'No shared printer could be read automatically.'
        qConnectFromList  = 'Connect to one of the printers above?'
        qDriverInf        = 'Path to 32-bit driver file (.inf)'
        driverRequired    = 'DriverInf is required for LocalPort mode.'
        qSetDefault       = 'Set as the default printer?'
        qTestPage         = 'Print a test page after connecting?'
        qSaveCred         = 'Save credentials (if the host asks for login)?'
        qCompatFix        = 'Apply RPC compatibility fix (error 0x0000011b)?'
        profileFound      = 'Last profile: {0}'
        profileEmpty      = 'No last connection profile yet.'
        qUseProfile       = 'Reuse the last profile?'
        qClearProfile     = 'Clear the last connection profile?'
        profileCleared    = 'Last connection profile cleared.'

        diagHeader  = 'DIAGNOSE - Check sharing problems (read-only)'
        diagNote1   = 'Leave the host empty to check this PC itself.'
        diagNote2   = 'Run on both HOST and CLIENT to compare results.'
        qServer     = 'Host name/IP (Enter = this PC)'
        qShareOpt   = 'Printer share name (optional)'
        qPrinterOpt = 'Local printer name to check the driver (optional)'
        qSaveReport = 'Save this diagnostic report to a text file?'
        reportTitle = 'Printer Sharing Toolkit diagnostic report'
        reportSaved = 'Report saved: {0}'
        reportFail  = 'Failed to save report: {0}'

        doctorHeader  = 'DOCTOR - Quick health check (read-only)'
        doctorSummary = 'DOCTOR finished: {0} OK, {1} warning(s), {2} failure(s).'

        fixHeader    = 'REPAIR - Windows 7 compatibility'
        fixNote1     = 'Resets RpcAuthnLevelPrivacyEnabled and the Point and Print policy'
        fixNote2     = 'on this PC (usually the HOST) to fix errors 0x0000011b'
        fixNote3     = 'and 0x00000bc4 from legacy clients.'
        qFixLegacy   = 'Enable Windows 7 compatible mode (lowers security)?'
        qFixGuest    = 'Also allow password-less access (guest)?'
        fixSummary1  = '  - RpcAuthnLevelPrivacyEnabled = 0 (fixes 0x0000011b)'
        fixSummary2  = '  - Point and Print policy for legacy clients (0x00000bc4)'
        fixSummaryGuest = '  - Guest / password-less access (NOT recommended)'
        fixBackupNote = 'All previous values are saved to a backup file for rollback.'
        qFixConfirm  = 'Apply this summary of changes?'
        noChanges    = 'No changes.'

        rbHeader    = 'ROLLBACK - Restore host settings'
        rbScript    = 'Script: {0}'
        rbNote      = 'Leave the file path empty to use the latest backup.'
        qRbFile     = 'Backup/journal file path (optional)'
        qRbConfirm  = 'Proceed with the rollback?'

        logHeader    = 'LOGS & BACKUPS'
        logDir       = 'Folder: {0}'
        logEmpty     = 'No log/backup files yet.'
        logLatest    = 'Latest files:'
        qOpenFolder  = 'Open the folder in Explorer?'
        qShowLog     = 'Show the latest log content?'
        logNone      = 'No log file found.'
        linesSuffix  = 'lines'

        helpHeader   = 'QUICK GUIDE'
        helpBody     = @'
  Recommended order:

   1. On the PC with the printer attached (HOST), choose 1 and share it.
      Note the host PC name and the share name it prints.

   2. On the other PC (CLIENT), choose 2 and connect to that host.

   3. If something fails, run 3 (DIAGNOSE).

   4. To undo, use 4 (REPAIR) or 5 (ROLLBACK).

  The full guide is in README.md.

  Without the menu (CLI):
   Menu.ps1 -Doctor       quick read-only health check
   Menu.ps1 -Action help  list all CLI options
'@
        qOpenReadme  = 'Open README in the default app?'

        cliHeader   = 'CLI / NON-INTERACTIVE MODE'
        cliHelpBody = @'
  Run from Command Prompt ( PowerShell ):

    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Doctor
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action status
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action report -Server HOST
    powershell -ExecutionPolicy Bypass -File Menu.ps1 -Action help

  Options:
    -Doctor           quick read-only health check (recommended)
    -Action status    snapshot of this PC
    -Action report    diagnostic report into the logs folder
    -Action help      show this help
    -Server HOST      host name/IP for Doctor/report
    -Share NAME       share name for the report
    -Language id|en   language for this session only
    -ConfigPath PATH  alternate config file

  Default config: %ProgramData%\PrinterShare\config.txt
    Language=id
    DoctorReport=1     (save a report automatically after Doctor)
    DoctorStrict=1     (Doctor exits with code 1 when a check FAILs)

  Never store a password in the config file.
'@

        qUser          = 'Host user name (optional, Enter = current account)'
        batchPassNote  = 'The password (if needed) is requested by the batch script directly and is not echoed.'

        pfHeader            = 'PRE-CHECK'
        pfAdmin             = 'Administrator rights'
        pfOs                = 'Operating system'
        pfSpooler           = 'Print Spooler service'
        pfPrinter           = 'Local printer'
        pfServer            = 'Host connectivity'
        pfBackup            = 'Backup file'
        pfRunning           = 'running'
        pfStopped           = 'stopped'
        pfSpoolerHint       = 'Try: Start-Service Spooler'
        pfNotAdmin          = 'Share/repair/rollback operations require Administrator.'
        pfOsWin8            = 'Windows 8/8.1 is not officially supported.'
        pfNoPrinter         = 'No local printer detected.'
        pfPrinterFound      = '{0} printer(s) detected.'
        pfServerOk          = 'Port 445 (SMB) is open at {0}.'
        pfServerUnreachable = 'Port 445 (SMB) is unreachable at {0}.'
        pfNoBackup          = 'No backup/journal file in the log folder yet.'
        pfBackupNew         = 'No backup yet; the script will create a new one.'
        pfBlocked           = 'Pre-check found problems. Operation cancelled.'
        pfContinueAnyway    = 'Continue anyway despite warnings?'

        vfHeader           = 'FINAL VERIFICATION'
        vfSharedOk         = 'Printer "{0}" is now shared.'
        vfSharedMissing    = 'Printer "{0}" is not shown as shared yet.'
        vfUnsharedOk       = 'Printer "{0}" is no longer shared.'
        vfUnsharedMissing  = 'Printer "{0}" still appears shared.'
        vfConnectedOk      = 'Printer "{0}" is installed on this PC.'
        vfConnectedMissing = 'Printer "{0}" is not installed yet.'
        vfFixOk            = 'Compatibility fix is applied (RpcAuthnLevelPrivacyEnabled = 0).'
        vfFixMissing       = 'The fix registry value is not visible yet.'
        vfBackupOk         = 'Backup available: {0}'
        vfBackupMissing    = 'No backup file found after the operation.'
        vfRollbackOk       = 'Rollback verified: registry values match the backup.'
        vfRollbackMissing  = 'Rollback not verified; check the backup file and log.'
        vfRollbackSkipped  = 'Registry verification skipped (Win7 backup format).'

        statusHeader   = 'STATUS - Snapshot of this PC'
        stRole         = 'Role'
        stRoleHost     = 'HOST (printers shared)'
        stRoleClient   = 'CLIENT (printer installed from a host)'
        stAdmin        = 'Administrator rights'
        stSpooler      = 'Print Spooler'
        stPrinters     = 'Local printers'
        stShared       = 'Shared printers'
        stClients      = 'Printer connections to hosts'
        stBackup       = 'Latest backup'
        stNetwork      = 'Active network profile'
        stVersion      = 'Toolkit version'
        stYes          = 'yes'
        stNo           = 'no'
        stUnknown      = '-'
        testPrintHeader = 'TEST PRINT - Test page'
        testPrintNote   = 'Uses printui.dll. Make sure the default printer is correct.'
        qTestPrint     = 'Send a test page to this printer?'
        testPrintDone  = 'Test page command sent to "{0}".'
        testPrintFail  = 'Failed to send test page (code {0}).'

        langHeader   = 'LANGUAGE'
        langCurrent  = 'Current language: {0}'
        langName     = 'English'
        langSet      = 'Language set to English.'
    }
}

function T {
    param([string]$Key)
    $table = $Script:Strings[$Script:Lang]
    if ($table -and $table.ContainsKey($Key)) { return $table[$Key] }
    $fallback = $Script:Strings['id']
    if ($fallback -and $fallback.ContainsKey($Key)) { return $fallback[$Key] }
    return $Key
}

function Save-Lang {
    try {
        $dir = Split-Path -Parent $Script:LangFile
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Set-Content -LiteralPath $Script:LangFile -Value $Script:Lang -Encoding ASCII
    }
    catch { }
}

# ---------------------------------------------------------------------------
# Config unattended & profil koneksi terakhir (Batch C)
# Formatnya sengaja key=value sederhana agar bisa dibaca PowerShell 2.0.
# ---------------------------------------------------------------------------
function Get-DictValue {
    param($Map, [string]$Key)
    if ($null -eq $Map) { return '' }
    foreach ($k in @($Map.Keys)) {
        if ([string]$k -eq $Key) { return [string]$Map[$k] }
    }
    return ''
}

function Read-SettingsFile {
    param([string]$Path)
    $result = @{}
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $result }

    foreach ($line in @(Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue)) {
        $text = ([string]$line).Trim()
        if ($text -eq '' -or $text.StartsWith('#') -or $text.StartsWith(';')) { continue }
        $parts = $text -split '=', 2
        if ($parts.Count -lt 2) { continue }
        $result[$parts[0].Trim().ToLowerInvariant()] = $parts[1].Trim()
    }
    return $result
}

function Get-ConfigValue {
    param([string]$Name, [string]$Default = '')
    if ($null -eq $Script:Config) { $Script:Config = Read-SettingsFile -Path $Script:ConfigPath }
    $value = Get-DictValue $Script:Config $Name.ToLowerInvariant()
    if ($value -eq '') { return $Default }
    return $value
}

function Get-ConfigBool {
    param([string]$Name, [bool]$Default = $false)
    $value = (Get-ConfigValue $Name '').ToLowerInvariant()
    if ($value -eq '1' -or $value -eq 'true' -or $value -eq 'yes' -or $value -eq 'ya' -or $value -eq 'on') { return $true }
    if ($value -eq '0' -or $value -eq 'false' -or $value -eq 'no' -or $value -eq 'tidak' -or $value -eq 'off') { return $false }
    return $Default
}

function Get-LastConnectionProfile {
    $data = Read-SettingsFile -Path $Script:ProfilePath
    $connProfile = New-Object PSObject -Property @{
        Server    = Get-DictValue $data 'server'
        ShareName = Get-DictValue $data 'sharename'
        User      = Get-DictValue $data 'user'
        SavedAt   = Get-DictValue $data 'savedat'
    }
    return $connProfile
}

function Save-LastConnectionProfile {
    param([string]$Server, [string]$ShareName, [string]$User = '')
    # Password sengaja tidak pernah disimpan.
    if ($Server -eq '' -or $ShareName -eq '') { return $false }

    try {
        $dir = Split-Path -Parent $Script:ProfilePath
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $lines = @(
            '# Last connection profile - never store a password here.',
            ('Server=' + $Server),
            ('ShareName=' + $ShareName),
            ('User=' + $User),
            ('SavedAt=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
        )
        Set-Content -LiteralPath $Script:ProfilePath -Value $lines -Encoding UTF8
        return $true
    }
    catch { return $false }
}

function Remove-LastConnectionProfile {
    if (-not (Test-Path -LiteralPath $Script:ProfilePath -PathType Leaf)) { return $false }
    try {
        Remove-Item -LiteralPath $Script:ProfilePath -Force -ErrorAction Stop
        return $true
    }
    catch { return $false }
}

if (Test-Path -LiteralPath $Script:LangFile) {
    try {
        $savedLang = (Get-Content -LiteralPath $Script:LangFile | Select-Object -First 1)
        if ($savedLang -and ([string]$savedLang).Trim() -eq 'en') { $Script:Lang = 'en' }
    }
    catch { }
}

# ---------------------------------------------------------------------------
# Deteksi OS & arsitektur
# ---------------------------------------------------------------------------
function Get-OsFamily {
    $major = 6; $minor = 1; $build = 7601
    try {
        $os = Get-WmiObject -Class Win32_OperatingSystem -ErrorAction Stop
        $parts = ([string]$os.Version).Split('.')
        if ($parts.Length -ge 2) {
            $major = [int]$parts[0]
            $minor = [int]$parts[1]
        }
        if ($os.BuildNumber) { $build = [int]$os.BuildNumber }
    }
    catch {
        $v = [System.Environment]::OSVersion.Version
        $major = $v.Major; $minor = $v.Minor; $build = $v.Build
    }

    if ($major -eq 6 -and $minor -eq 1) { return 'Win7' }
    if ($major -eq 6 -and ($minor -eq 2 -or $minor -eq 3)) { return 'Win8' }
    if ($major -ge 10 -and $build -ge 22000) { return 'Win11' }
    return 'Win10'
}

$Script:OsFamily = Get-OsFamily

$Script:ArchBits = '64-bit'
if ($env:PROCESSOR_ARCHITECTURE -eq 'x86' -and -not $env:PROCESSOR_ARCHITEW6432) {
    $Script:ArchBits = '32-bit'
}

function Get-OsLabel {
    switch ($Script:OsFamily) {
        'Win7'  { return (T 'osWin7') }
        'Win8'  { return (T 'osWin8') }
        'Win11' { return (T 'osWin11') }
        default { return (T 'osWin10') }
    }
}

function Get-HostScript {
    switch ($Script:OsFamily) {
        'Win7'  { return (Join-Path $Script:Root 'host\Win7\01-Sharing-Win7.ps1') }
        'Win11' { return (Join-Path $Script:Root 'host\Win11\01-Sharing-Win11.ps1') }
        default { return (Join-Path $Script:Root 'host\Win10\01-Sharing-Win10.ps1') }
    }
}

function Get-ClientScript {
    switch ($Script:OsFamily) {
        'Win7'  { return (Join-Path $Script:Root 'client\Win7\02-Connect-Win7.ps1') }
        'Win11' { return (Join-Path $Script:Root 'client\Win11\02-Connect-Win11.ps1') }
        default { return (Join-Path $Script:Root 'client\Win10\02-Connect-Win10.ps1') }
    }
}

# ---------------------------------------------------------------------------
# Tampilan & input
# ---------------------------------------------------------------------------
function Write-Header {
    param([string]$Text)
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ('  ' + $Text) -ForegroundColor Cyan
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ''
}

function Pause-Menu {
    if ($Script:NonInteractive) { return }
    Write-Host ''
    [void](Read-Host ('  ' + (T 'pressEnter')))
}

function Read-YesNo {
    param([string]$Prompt, [bool]$Default = $false)
    $hint = ' [y/N]'
    if ($Default) { $hint = ' [Y/n]' }
    while ($true) {
        $a = Read-Host ($Prompt + $hint)
        if ($null -eq $a) { return $Default }
        $a = $a.Trim()
        if ($a -eq '') { return $Default }
        if ($a -match '^(y|ya|yes)$') { return $true }
        if ($a -match '^(n|no|tidak)$') { return $false }
        Write-Host ('  ' + (T 'invalidYesNo')) -ForegroundColor Yellow
    }
}

function Read-Text {
    param([string]$Prompt, [string]$Default = '')
    $p = $Prompt
    if ($Default -ne '') { $p = $Prompt + ' [' + $Default + ']' }
    $a = Read-Host $p
    if ($null -eq $a) { $a = '' }
    $a = $a.Trim()
    if ($a -eq '' -and $Default -ne '') { return $Default }
    return $a
}

# ---------------------------------------------------------------------------
# Pemanggil script asli (in-process; exit di script anak tidak menutup menu)
# ---------------------------------------------------------------------------
function Format-ToolArgs {
    param($ToolArgs)
    if ($null -eq $ToolArgs) { return '' }
    if ($ToolArgs -is [hashtable]) {
        $parts = @()
        foreach ($k in $ToolArgs.Keys) {
            $v = $ToolArgs[$k]
            if ($v -is [bool]) { if ($v) { $parts += ('-' + $k) } }
            else { $parts += ('-' + $k + ' "' + $v + '"') }
        }
        return ($parts -join ' ')
    }
    $parts = @()
    foreach ($item in $ToolArgs) { $parts += [string]$item }
    return ($parts -join ' ')
}

function Invoke-Tool {
    param([string]$Path, $ToolArgs, [scriptblock]$Verify, [switch]$NoPause)

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Host ''
        Write-Host ('  [ERROR] ' + $Path) -ForegroundColor Red
        Pause-Menu
        return
    }

    $shown = Split-Path -Leaf $Path
    $argText = Format-ToolArgs $ToolArgs
    if ($argText -ne '') { $shown = $shown + ' ' + $argText }
    Write-Host ''
    Write-Host ('  > ' + $shown) -ForegroundColor DarkGray
    Write-Host ''

    try {
        if ($ToolArgs -is [hashtable]) { & $Path @ToolArgs }
        elseif ($ToolArgs -and $ToolArgs.Count -gt 0) { & $Path @ToolArgs }
        else { & $Path }
    }
    catch {
        Write-Host ('  [ERROR] ' + $_.Exception.Message) -ForegroundColor Red
    }
    finally {
        # Pastikan transcript script host tidak "bocor" ke menu.
        try { Stop-Transcript | Out-Null } catch { }
    }

    # Verifikasi akhir opsional (#12): dijalankan sebelum jeda, agar hasilnya
    # terlihat tepat setelah operasi selesai.
    if ($Verify) {
        try { & $Verify } catch { }
    }

    if (-not $NoPause) { Pause-Menu }
}

# ---------------------------------------------------------------------------
# Printer: daftar lokal, printer yang dibagikan, status
# ---------------------------------------------------------------------------
function Get-LocalPrinterNames {
    $names = @()
    if (Get-Command Get-Printer -ErrorAction SilentlyContinue) {
        $names = @(Get-Printer -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
    }
    if ($names.Count -eq 0) {
        $names = @(Get-WmiObject -Class Win32_Printer -ErrorAction SilentlyContinue |
                   Select-Object -ExpandProperty Name)
    }
    return $names
}

function Get-SharedPrinters {
    $out = New-Object System.Collections.ArrayList
    if (Get-Command Get-Printer -ErrorAction SilentlyContinue) {
        foreach ($p in @(Get-Printer -ErrorAction SilentlyContinue)) {
            if ($p.Shared) {
                [void]$out.Add((New-Object PSObject -Property @{ Name = [string]$p.Name; ShareName = [string]$p.ShareName }))
            }
        }
    }
    else {
        foreach ($p in @(Get-WmiObject -Class Win32_Printer -ErrorAction SilentlyContinue)) {
            if ($p.Shared) {
                [void]$out.Add((New-Object PSObject -Property @{ Name = [string]$p.Name; ShareName = [string]$p.ShareName }))
            }
        }
    }
    return @($out)
}

function Get-ShareStatusText {
    $shared = @(Get-SharedPrinters)
    $names = @()
    foreach ($p in $shared) {
        if ($p.ShareName) { $names += $p.ShareName } else { $names += $p.Name }
    }
    if ($names.Count -eq 0) { return (T 'statusNone') }
    return ($names -join ', ')
}

function Select-PrinterName {
    $names = @(Get-LocalPrinterNames)
    Write-Host ''
    if ($names.Count -eq 0) {
        Write-Host ('  ' + (T 'noPrinters')) -ForegroundColor Yellow
        return $null
    }
    Write-Host ('  ' + (T 'detectedPrinters')) -ForegroundColor Cyan
    for ($i = 0; $i -lt $names.Count; $i++) {
        Write-Host ('    ' + ($i + 1) + '. ' + $names[$i])
    }
    Write-Host ''
    $a = Read-Host ('  ' + (T 'labelPickPrinter'))
    if ($null -eq $a) { return $null }
    $a = $a.Trim()
    if ($a -eq '') { return $null }
    if ($a -match '^[0-9]+$') {
        $idx = [int]$a - 1
        if ($idx -ge 0 -and $idx -lt $names.Count) { return $names[$idx] }
        Write-Host ('  ' + (T 'outOfRange')) -ForegroundColor Yellow
        return $null
    }
    return $a
}

# ---------------------------------------------------------------------------
# Pemeriksaan awal (pre-check) - #11
# ---------------------------------------------------------------------------
function Test-TcpPort {
    param([string]$Computer, [int]$Port, [int]$TimeoutMs = 1500)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect($Computer, $Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { return $false }
        $client.EndConnect($async)
        return $true
    }
    catch { return $false }
    finally { try { $client.Close() } catch { } }
}

function Test-SpoolerRunning {
    try {
        $svc = Get-Service -Name 'Spooler' -ErrorAction Stop
        return ($svc.Status -eq 'Running')
    }
    catch { return $false }
}

function Get-LatestBackupFile {
    $dir = $Script:LogDir
    if (-not (Test-Path -LiteralPath $dir)) { return $null }
    $pattern = 'backup-*.json'
    if ($Script:OsFamily -eq 'Win7') { $pattern = 'Win7-backup-*.txt' }
    $files = @(Get-ChildItem -LiteralPath $dir -Filter $pattern -ErrorAction SilentlyContinue |
               Sort-Object LastWriteTime -Descending)
    if ($files.Count -eq 0) { return $null }
    return $files[0]
}

function New-PreflightCheck {
    param([string]$Key, [string]$Status, [string]$Detail = '')
    return (New-Object PSObject -Property @{
        Key    = $Key
        Name   = (T $Key)
        Status = $Status
        Detail = $Detail
    })
}

function Test-Preflight {
    param([string]$Context = '', [string]$Server = '')

    $checks = New-Object System.Collections.ArrayList

    # 1. Hak Administrator
    if (Test-IsAdmin) {
        [void]$checks.Add((New-PreflightCheck 'pfAdmin' 'OK'))
    }
    else {
        [void]$checks.Add((New-PreflightCheck 'pfAdmin' 'WARN' (T 'pfNotAdmin')))
    }

    # 2. Sistem operasi
    if ($Script:OsFamily -eq 'Win8') {
        [void]$checks.Add((New-PreflightCheck 'pfOs' 'WARN' (T 'pfOsWin8')))
    }
    else {
        [void]$checks.Add((New-PreflightCheck 'pfOs' 'OK' ((Get-OsLabel) + ' ' + $Script:ArchBits)))
    }

    # 3. Layanan Print Spooler
    if (Test-SpoolerRunning) {
        [void]$checks.Add((New-PreflightCheck 'pfSpooler' 'OK' (T 'pfRunning')))
    }
    else {
        [void]$checks.Add((New-PreflightCheck 'pfSpooler' 'FAIL' ((T 'pfStopped') + ' - ' + (T 'pfSpoolerHint'))))
    }

    # 4. Pemeriksaan khusus per konteks
    if ($Context -eq 'Host') {
        $count = @(Get-LocalPrinterNames).Count
        if ($count -gt 0) {
            [void]$checks.Add((New-PreflightCheck 'pfPrinter' 'OK' ((T 'pfPrinterFound') -f $count)))
        }
        else {
            [void]$checks.Add((New-PreflightCheck 'pfPrinter' 'FAIL' (T 'pfNoPrinter')))
        }
    }

    if (($Context -eq 'Client' -or $Context -eq 'Diagnose') -and $Server -ne '') {
        if (Test-TcpPort -Computer $Server -Port 445) {
            [void]$checks.Add((New-PreflightCheck 'pfServer' 'OK' ((T 'pfServerOk') -f $Server)))
        }
        else {
            [void]$checks.Add((New-PreflightCheck 'pfServer' 'FAIL' ((T 'pfServerUnreachable') -f $Server)))
        }
    }

    if ($Context -eq 'Rollback' -or $Context -eq 'Repair') {
        $backup = Get-LatestBackupFile
        if ($backup) {
            [void]$checks.Add((New-PreflightCheck 'pfBackup' 'OK' $backup.Name))
        }
        elseif ($Context -eq 'Repair') {
            # Perbaikan selalu membuat backup baru, jadi ini hanya peringatan.
            [void]$checks.Add((New-PreflightCheck 'pfBackup' 'WARN' (T 'pfBackupNew')))
        }
        else {
            [void]$checks.Add((New-PreflightCheck 'pfBackup' 'FAIL' (T 'pfNoBackup')))
        }
    }

    return ,$checks
}

function Show-Preflight {
    param($Checks, [bool]$Blocking = $true)

    Write-Header (T 'pfHeader')
    $hasFail = $false
    $hasWarn = $false
    foreach ($c in @($Checks)) {
        $color = 'Green'
        if ($c.Status -eq 'WARN') { $color = 'Yellow'; $hasWarn = $true }
        elseif ($c.Status -eq 'FAIL') { $color = 'Red'; $hasFail = $true }
        $line = '  [{0,-4}] {1}' -f $c.Status, $c.Name
        if ($c.Detail -ne '') { $line = $line + ' : ' + $c.Detail }
        Write-Host $line -ForegroundColor $color
    }
    Write-Host ''

    if (-not $Blocking) { return $true }

    if ($hasFail) {
        Write-Host ('  ' + (T 'pfBlocked')) -ForegroundColor Red
        Pause-Menu
        return $false
    }
    if ($hasWarn) {
        return (Read-YesNo ('  ' + (T 'pfContinueAnyway')) $true)
    }
    return $true
}

# ---------------------------------------------------------------------------
# Verifikasi akhir (post-check) - #12
# ---------------------------------------------------------------------------
function Test-SharePresent {
    param([string]$PrinterName = '', [string]$ShareName = '', $Shared = $null)

    # $Shared dipakai tes untuk menyuplai data tanpa menyentuh printer asli.
    if ($null -eq $Shared) { $Shared = @(Get-SharedPrinters) }
    foreach ($p in @($Shared)) {
        if ($PrinterName -ne '' -and $p.Name -eq $PrinterName) { return $true }
        if ($ShareName -ne '' -and $p.ShareName -eq $ShareName) { return $true }
    }
    return $false
}

function Test-LocalPrinterMatch {
    param([string]$Name = '', [string]$ShareName = '', $Names = $null)

    if ($null -eq $Names) { $Names = @(Get-LocalPrinterNames) }
    foreach ($n in @($Names)) {
        if ($Name -ne '' -and $n -eq $Name) { return $true }
        if ($ShareName -ne '' -and $n -like ('*' + $ShareName + '*')) { return $true }
    }
    return $false
}

function Test-CompatFixApplied {
    try {
        $item = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Print' `
                                 -Name 'RpcAuthnLevelPrivacyEnabled' -ErrorAction Stop
        return ([int]$item.RpcAuthnLevelPrivacyEnabled -eq 0)
    }
    catch { return $false }
}

function Get-BackupProp {
    param($Object, [string]$Name)
    if ($null -eq $Object) { return $null }
    if ($Object -is [System.Collections.IDictionary]) {
        # JavaScriptSerializer menghasilkan Dictionary<string,object>, jadi
        # cari kuncinya lewat Keys agar aman di Hashtable maupun Dictionary.
        foreach ($key in @($Object.Keys)) {
            if ([string]$key -eq $Name) { return $Object[$key] }
        }
        return $null
    }
    return $Object.$Name
}

function Read-BackupForVerify {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }

    # Out-String dipakai karena Get-Content -Raw baru ada di PowerShell 3.0.
    $json = (Get-Content -LiteralPath $Path | Out-String)

    # PSDI: pakai cmdlet JSON bawaan bila tersedia (PS 3.0+ / PowerShell 7).
    # Cmdlet dicari lewat Verb+Noun supaya Menu.ps1 tetap lolos pemeriksa
    # kompatibilitas PS 2.0 (Windows 7 tidak punya cmdlet JSON).
    $jsonCmd = Get-Command -Verb 'ConvertFrom' -Noun 'Json' -ErrorAction SilentlyContinue
    if ($null -ne $jsonCmd) {
        try { return & $jsonCmd -InputObject $json }
        catch { }
    }

    # Fallback untuk PowerShell 2.0: JavaScriptSerializer dari .NET 3.5.
    try {
        Add-Type -AssemblyName 'System.Web.Extensions' -ErrorAction Stop
        $js = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        return $js.DeserializeObject($json)
    }
    catch { return $null }
}

function Test-RollbackApplied {
    param([string]$BackupFile, [bool]$IsWin7 = $false)

    if ($IsWin7) {
        # Backup Win7 berupa journal teks: cukup pastikan file-nya ada.
        return (Test-Path -LiteralPath $BackupFile -PathType Leaf)
    }

    $data = Read-BackupForVerify -Path $BackupFile
    if ($null -eq $data) { return $false }

    $regs = @(Get-BackupProp $data 'Registry')
    $checked = 0
    $okCount = 0
    foreach ($r in $regs) {
        $path = [string](Get-BackupProp $r 'Path')
        $name = [string](Get-BackupProp $r 'Name')
        if ($path -eq '' -or $name -eq '') { continue }
        $existed = [bool](Get-BackupProp $r 'Existed')
        $old = Get-BackupProp $r 'OldValue'
        $current = $null
        try { $current = (Get-ItemProperty -LiteralPath $path -Name $name -ErrorAction Stop).$name }
        catch { }

        $checked++
        if ($existed) {
            if ([string]$current -eq [string]$old) { $okCount++ }
        }
        else {
            if ($null -eq $current) { $okCount++ }
        }
    }

    # Backup tanpa entri registry tidak bisa diverifikasi lebih lanjut.
    if ($checked -eq 0) { return $true }
    return ($okCount -eq $checked)
}

function Write-VerifyResult {
    param([bool]$Ok, [string]$Message)
    Write-Host ''
    Write-Host ('  ' + (T 'vfHeader')) -ForegroundColor Cyan
    if ($Ok) { Write-Host ('  [OK]   ' + $Message) -ForegroundColor Green }
    else { Write-Host ('  [WARN] ' + $Message) -ForegroundColor Yellow }
}

# ---------------------------------------------------------------------------
# Kemudahan pengguna (Batch A)
# ---------------------------------------------------------------------------
function Get-RemoteShareNames {
    param([string]$Server)

    $shares = @()
    if ($Server -eq '') { return $shares }

    # 1. WMI remote (sama seperti -ListRemote pada script klien).
    try {
        $remote = @(Get-WmiObject -Class Win32_Printer -ComputerName $Server -ErrorAction Stop)
        foreach ($p in $remote) {
            if ($p.Shared -eq $true -and $p.ShareName) {
                $name = [string]$p.ShareName
                $found = $false
                foreach ($s in $shares) { if ($s -eq $name) { $found = $true; break } }
                if (-not $found) { $shares += $name }
            }
        }
    }
    catch { }

    # 2. Fallback: parsing "net view \\HOST" bila WMI diblokir firewall.
    if ($shares.Count -eq 0) {
        try {
            $lines = @(& net view ('\\' + $Server) 2>$null)
            foreach ($line in $lines) {
                if ([string]$line -match '^\s*(\S+)\s+.*\bPrint\b') {
                    $name = $Matches[1]
                    $found = $false
                    foreach ($s in $shares) { if ($s -eq $name) { $found = $true; break } }
                    if (-not $found) { $shares += $name }
                }
            }
        }
        catch { }
    }
    return $shares
}

function Select-RemoteShare {
    param($Shares)

    $items = @($Shares)
    Write-Host ''
    Write-Host ('  ' + (T 'remoteShareList')) -ForegroundColor Cyan
    for ($i = 0; $i -lt $items.Count; $i++) {
        Write-Host ('    ' + ($i + 1) + '. ' + $items[$i])
    }
    Write-Host ''
    $a = Read-Host ('  ' + (T 'labelPickPrinter'))
    if ($null -eq $a) { return '' }
    $a = ([string]$a).Trim()
    if ($a -match '^[0-9]+$') {
        $idx = [int]$a - 1
        if ($idx -ge 0 -and $idx -lt $items.Count) { return [string]$items[$idx] }
    }
    Write-Host ('  ' + (T 'outOfRange')) -ForegroundColor Yellow
    return ''
}

function Export-DiagnosticReport {
    param([string]$Server = '', [string]$ShareName = '', [string]$PrinterName = '')

    $dir = $Script:LogDir
    $path = ''
    try {
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $path = Join-Path $dir ('diagnosa-' + $stamp + '.txt')

        # Start-Transcript adalah satu-satunya cara portabel (PS 2.0) menangkap
        # output Write-Host dari script diagnosa ke dalam file.
        Start-Transcript -Path $path -ErrorAction Stop | Out-Null
        try {
            Write-Host ((T 'reportTitle') + ' v' + $Script:Version)
            Write-Host ('  ' + (T 'stVersion') + ' : ' + $Script:Version)
            Write-Host ('  ' + (T 'osLine') + '   : ' + (Get-OsLabel) + ' ' + $Script:ArchBits)
            Write-Host ('  ' + (T 'qServer') + ' : ' + $Server)
            Write-Host ''
            Write-Header (T 'pfHeader')
            # Test-Preflight mengembalikan ArrayList sebagai satu objek; jangan
            # dibungkus @() karena itu akan mengubahnya jadi array berisi array.
            $checks = Test-Preflight -Context 'Diagnose' -Server $Server
            foreach ($c in $checks) {
                $line = '  [{0}] {1}' -f $c.Status, $c.Name
                if ($c.Detail -ne '') { $line = $line + ' : ' + $c.Detail }
                Write-Host $line
            }
            Write-Host ''
            Write-Header (T 'diagHeader')

            $toolArgs = @{}
            if ($Server -ne '') { $toolArgs['Server'] = $Server }
            if ($ShareName -ne '') { $toolArgs['ShareName'] = $ShareName }
            if ($PrinterName -ne '') { $toolArgs['PrinterName'] = $PrinterName }
            $diagPath = Join-Path $Script:Root 'tools\03-Test-PrinterShare.ps1'
            & $diagPath @toolArgs
        }
        finally {
            try { Stop-Transcript | Out-Null } catch { }
        }
        Write-Host ''
        Write-Host ('  ' + ((T 'reportSaved') -f $path)) -ForegroundColor Green
    }
    catch {
        try { Stop-Transcript | Out-Null } catch { }
        Write-Host ('  ' + ((T 'reportFail') -f $_.Exception.Message)) -ForegroundColor Red
    }
    Pause-Menu
}

function Show-StatusDashboard {
    param([switch]$Plain)
    if (-not $Plain) { Clear-Host }
    Write-Header (T 'statusHeader')

    $shared = @(Get-SharedPrinters)
    $printers = @(Get-LocalPrinterNames)

    $clientCount = 0
    foreach ($p in @(Get-WmiObject -Class Win32_Printer -ErrorAction SilentlyContinue)) {
        $port = [string]$p.PortName
        if ($port.StartsWith('\\')) { $clientCount++ }
    }

    if ($shared.Count -gt 0) { $role = T 'stRoleHost' }
    elseif ($clientCount -gt 0) { $role = T 'stRoleClient' }
    else { $role = T 'stUnknown' }

    if (Test-IsAdmin) { $admin = T 'stYes' } else { $admin = T 'stNo' }
    if (Test-SpoolerRunning) { $spooler = T 'pfRunning' } else { $spooler = T 'pfStopped' }

    $network = T 'stUnknown'
    $names = @()
    if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
        foreach ($p in @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { $_.Enabled -eq $true })) {
            $names += [string]$p.Name
        }
    }
    if ($names.Count -gt 0) { $network = $names -join ', ' }
    else {
        # Fallback bila cmdlet tidak ada atau akses ditolak (user biasa).
        foreach ($line in @(& netsh advfirewall show currentprofile 2>$null)) {
            if ([string]$line -match '^\s*(\w+)\s+Profile Settings:') { $network = $Matches[1]; break }
        }
    }

    $backup = Get-LatestBackupFile
    if ($backup) { $backupText = $backup.Name + ' (' + $backup.LastWriteTime.ToString('yyyy-MM-dd HH:mm') + ')' }
    else { $backupText = T 'pfNoBackup' }

    Write-StatusRow (T 'stRole') $role
    Write-StatusRow (T 'stAdmin') $admin
    Write-StatusRow (T 'stSpooler') $spooler
    Write-StatusRow (T 'stPrinters') ([string]$printers.Count)
    Write-StatusRow (T 'stShared') (Get-ShareStatusText)
    Write-StatusRow (T 'stClients') ([string]$clientCount)
    Write-StatusRow (T 'stNetwork') $network
    Write-StatusRow (T 'stBackup') $backupText
    Write-StatusRow (T 'stVersion') $Script:Version
    Pause-Menu
}

function Write-StatusRow {
    param([string]$Label, [string]$Value)
    Write-Host ('  ' + $Label.PadRight(26) + ': ' + $Value)
}

function Send-TestPage {
    Clear-Host
    Write-Header (T 'testPrintHeader')
    Write-Host ('  ' + (T 'testPrintNote')) -ForegroundColor Gray

    $printer = Select-PrinterName
    if (-not $printer) { Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow; Pause-Menu; return }

    if (-not (Read-YesNo ('  ' + ((T 'qTestPrint') -f $printer)) $true)) {
        Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    $code = 0
    try {
        & rundll32.exe printui.dll,PrintUIEntry /k /n $printer | Out-Null
        $code = $LASTEXITCODE
    }
    catch { $code = -1 }

    Write-Host ''
    if ($code -eq 0) { Write-Host ('  ' + ((T 'testPrintDone') -f $printer)) -ForegroundColor Green }
    else { Write-Host ('  ' + ((T 'testPrintFail') -f $code)) -ForegroundColor Red }
    Pause-Menu
}

# ---------------------------------------------------------------------------
# Menu utama
# ---------------------------------------------------------------------------
function Show-MainMenu {
    Clear-Host
    if ($null -eq $Script:ShareStatus) { $Script:ShareStatus = Get-ShareStatusText }

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ('        ' + (T 'title') + '  v' + $Script:Version) -ForegroundColor Cyan
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ('  ' + (T 'osLine') + ' : ' + (Get-OsLabel) + ' ' + $Script:ArchBits) -ForegroundColor Gray
    Write-Host ('  ' + (T 'shareStatus') + ' : ' + $Script:ShareStatus) -ForegroundColor Gray
    Write-Host ''
    Write-Host ('   1. ' + (T 'itemHost'))
    Write-Host ('   2. ' + (T 'itemClient'))
    Write-Host ('   3. ' + (T 'itemDiag'))
    Write-Host ('   4. ' + (T 'itemFix'))
    Write-Host ('   5. ' + (T 'itemRollback'))
    Write-Host ('   6. ' + (T 'itemLogs'))
    Write-Host ('   7. ' + (T 'itemHelp'))
    Write-Host ('   8. ' + (T 'itemLang'))
    Write-Host ('   9. ' + (T 'itemStatus'))
    Write-Host ('  10. ' + (T 'itemTestPrint'))
    Write-Host ('   0. ' + (T 'itemExit'))
    Write-Host ''
}

# ---------------------------------------------------------------------------
# Menu HOST
# ---------------------------------------------------------------------------
function Start-HostSharing {
    param([bool]$DryRun = $false)

    Clear-Host
    Write-Header (T 'hostHeader')
    if ($DryRun) {
        Write-Host ('  ' + (T 'dryRunNote')) -ForegroundColor Yellow
        Write-Host ''
    }

    $printer = Select-PrinterName
    if (-not $printer) { Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow; Pause-Menu; return }

    $share = Read-Text ('  ' + (T 'qShareName'))

    # Cek bentrok nama share dengan printer lain yang sudah dibagikan.
    if ($share -ne '') {
        foreach ($p in @(Get-SharedPrinters)) {
            if ($p.Name -ne $printer -and $p.ShareName -eq $share) {
                Write-Host ('  ' + ((T 'shareConflict') -f $share, $p.Name)) -ForegroundColor Yellow
                if (-not (Read-YesNo ('  ' + (T 'qShareConflict')) $false)) {
                    Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
                    Pause-Menu
                    return
                }
                break
            }
        }
    }

    $toolArgs = @{ PrinterName = $printer }
    if ($share -ne '') { $toolArgs['ShareName'] = $share }

    if ($Script:OsFamily -eq 'Win7') {
        if (Read-YesNo ('  ' + (T 'qSmb2')) $false) { $toolArgs['EnableSMB2'] = $true }
    }
    else {
        $legacy = Read-YesNo ('  ' + (T 'qLegacy')) $false
        if ($legacy) {
            $toolArgs['AllowLegacyWin7'] = $true
            if (Read-YesNo ('    ' + (T 'qGuest')) $false) { $toolArgs['AllowGuest'] = $true }
            if (Read-YesNo ('    ' + (T 'qNetbios')) $false) { $toolArgs['EnableNetBios'] = $true }
        }
        if (Read-YesNo ('  ' + (T 'qEveryone')) $false) { $toolArgs['GrantEveryonePrint'] = $true }
    }

    if ($DryRun) {
        $toolArgs['WhatIf'] = $true
    }
    elseif (-not (Read-YesNo ('  ' + (T 'qApply')) $true)) {
        Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    if (-not (Show-Preflight (Test-Preflight -Context 'Host'))) { return }

    $verify = $null
    if (-not $DryRun) {
        $verify = {
            $ok = Test-SharePresent -PrinterName $printer -ShareName $share
            if ($ok) { Write-VerifyResult $true ((T 'vfSharedOk') -f $printer) }
            else { Write-VerifyResult $false ((T 'vfSharedMissing') -f $printer) }
        }
    }
    Invoke-Tool (Get-HostScript) $toolArgs $verify
    $Script:ShareStatus = $null
}

function Stop-HostSharing {
    Clear-Host
    Write-Header (T 'hostItemUnshare')

    $shared = @(Get-SharedPrinters)
    if ($shared.Count -eq 0) {
        Write-Host ('  ' + (T 'hostNotShared')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    Write-Host ('  ' + (T 'sharedPrinters')) -ForegroundColor Cyan
    for ($i = 0; $i -lt $shared.Count; $i++) {
        Write-Host ('    ' + ($i + 1) + '. ' + $shared[$i].Name + '  [' + $shared[$i].ShareName + ']')
    }
    Write-Host ''

    $a = Read-Host ('  ' + (T 'labelPickPrinter'))
    if ($null -eq $a) { return }
    $a = $a.Trim()
    if ($a -eq '' -or -not ($a -match '^[0-9]+$')) { Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow; Pause-Menu; return }

    $idx = [int]$a - 1
    if ($idx -lt 0 -or $idx -ge $shared.Count) {
        Write-Host ('  ' + (T 'outOfRange')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    $target = $shared[$idx]
    if (-not (Read-YesNo ('  ' + (T 'qUnshare')) $false)) {
        Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    if (Read-YesNo ('  ' + (T 'qDryRun')) $false) {
        Write-Host ('  ' + (T 'dryRunSkipped') + ' (' + $target.Name + ')') -ForegroundColor Yellow
        Pause-Menu
        return
    }

    if (-not (Show-Preflight (Test-Preflight -Context 'Unshare'))) { return }

    $ok = $false
    $code = ''
    if (Get-Command Set-Printer -ErrorAction SilentlyContinue) {
        try {
            Set-Printer -Name $target.Name -Shared $false -ErrorAction Stop
            $ok = $true
        }
        catch {
            $code = $_.Exception.Message
        }
    }
    else {
        if ($target.ShareName) {
            & net share $target.ShareName /delete | Out-Null
            $code = [string]$LASTEXITCODE
            if ($LASTEXITCODE -eq 0) { $ok = $true }
        }
        else {
            $code = 'no-share-name'
        }
    }

    Write-Host ''
    if ($ok) { Write-Host ('  ' + (T 'unshareDone')) -ForegroundColor Green }
    else { Write-Host ('  ' + ((T 'unshareFail') -f $code)) -ForegroundColor Red }

    $gone = -not (Test-SharePresent -PrinterName $target.Name -ShareName $target.ShareName)
    if ($gone) { Write-VerifyResult $true ((T 'vfUnsharedOk') -f $target.Name) }
    else { Write-VerifyResult $false ((T 'vfUnsharedMissing') -f $target.Name) }

    $Script:ShareStatus = $null
    Pause-Menu
}

function Show-HostMenu {
    while ($true) {
        Clear-Host
        Write-Header (T 'hostHeader')
        Write-Host ('  ' + ((T 'hostScriptNote') -f (Get-OsLabel)))
        Write-Host ''
        Write-Host ('   1. ' + (T 'hostItemList'))
        Write-Host ('   2. ' + (T 'hostItemShare'))
        Write-Host ('   3. ' + (T 'hostItemDry'))
        Write-Host ('   4. ' + (T 'hostItemUnshare'))
        Write-Host ('   0. ' + (T 'back'))
        Write-Host ''
        $c = Read-Host ('  ' + (T 'choose'))
        if ($null -eq $c) { return }
        switch ($c.Trim()) {
            '1' { Invoke-Tool (Get-HostScript) @{ ListPrinters = $true } }
            '2' { Start-HostSharing $false }
            '3' { Start-HostSharing $true }
            '4' { Stop-HostSharing }
            '0' { return }
            default { Write-Host ('  ' + (T 'unknownChoice')) -ForegroundColor Yellow }
        }
    }
}

# ---------------------------------------------------------------------------
# Menu KLIEN
# ---------------------------------------------------------------------------
function Start-Win7Batch {
    Clear-Host
    Write-Header (T 'clientItemBatch')
    Write-Host ('  ' + (T 'batchPassNote')) -ForegroundColor Gray
    Write-Host ''

    $connProfile = Get-LastConnectionProfile
    $useProfile = $false
    if ($connProfile.Server -ne '' -and $connProfile.ShareName -ne '') {
        $saved = '\\' + $connProfile.Server + '\' + $connProfile.ShareName
        Write-Host ('  ' + ((T 'profileFound') -f $saved)) -ForegroundColor Gray
        $useProfile = Read-YesNo ('  ' + (T 'qUseProfile')) $true
    }

    if ($useProfile) {
        $server = $connProfile.Server
        $share = $connProfile.ShareName
        $user = $connProfile.User
        if ($user -eq '') { $user = '-' }
    }
    else {
        $server = Read-Text ('  ' + (T 'qHost'))
        if ($server -eq '') { Write-Host ('  ' + ((T 'required') -f (T 'qHost'))) -ForegroundColor Yellow; Pause-Menu; return }

        $share = Read-Text ('  ' + (T 'qShare'))
        if ($share -eq '') { Write-Host ('  ' + ((T 'required') -f (T 'qShare'))) -ForegroundColor Yellow; Pause-Menu; return }

        # Password TIDAK ditanyakan/dioper di sini: script batch yang meminta langsung
        # (net use ... *), sehingga password tidak pernah muncul di command line.
        $user = Read-Text ('  ' + (T 'qUser'))
        if ($user -eq '') { $user = '-' }
    }

    $testStr = '-'
    if (Read-YesNo ('  ' + (T 'qTestPage')) $false) { $testStr = 'test' }
    $repairStr = '-'
    if (Read-YesNo ('  ' + (T 'clientItemRepair')) $false) { $repairStr = 'repair' }

    if (-not (Show-Preflight (Test-Preflight -Context 'Client' -Server $server))) { return }

    $unc = '\\' + $server + '\' + $share
    $cmdPath = Join-Path $Script:Root 'client\Win7\02-Connect-Win7.cmd'
    Invoke-Tool $cmdPath @($server, $share, $user, $testStr, $repairStr) {
        $ok = Test-LocalPrinterMatch -Name $unc -ShareName $share
        if ($ok) {
            [void](Save-LastConnectionProfile -Server $server -ShareName $share -User $user)
            Write-VerifyResult $true ((T 'vfConnectedOk') -f $unc)
        }
        else { Write-VerifyResult $false ((T 'vfConnectedMissing') -f $unc) }
    }
}

function Start-ClientConnect {
    param([string]$Action, [switch]$LocalPort)

    Clear-Host
    Write-Header (T 'clientItemConnect')
    $scriptPath = Get-ClientScript

    $connProfile = Get-LastConnectionProfile
    $useProfile = $false
    if ($connProfile.Server -ne '' -and $connProfile.ShareName -ne '') {
        $saved = '\\' + $connProfile.Server + '\' + $connProfile.ShareName
        Write-Host ('  ' + ((T 'profileFound') -f $saved)) -ForegroundColor Gray
        $useProfile = Read-YesNo ('  ' + (T 'qUseProfile')) $true
    }

    if ($useProfile) {
        $server = $connProfile.Server
        $share = $connProfile.ShareName
        $user = $connProfile.User
    }
    else {
        $server = Read-Text ('  ' + (T 'qHost'))
        if ($server -eq '') { Write-Host ('  ' + ((T 'required') -f (T 'qHost'))) -ForegroundColor Yellow; Pause-Menu; return }
        $share = ''
        $user = ''
    }

    if (-not (Show-Preflight (Test-Preflight -Context 'Client' -Server $server))) { return }

    if (-not $useProfile -and $Action -eq 'list') {
        Invoke-Tool $scriptPath @{ Server = $server; ListRemote = $true } -NoPause
        $remote = @(Get-RemoteShareNames -Server $server)
        if ($remote.Count -eq 0) {
            Write-Host ('  ' + (T 'remoteNone')) -ForegroundColor Yellow
            Pause-Menu
            return
        }
        if (-not (Read-YesNo ('  ' + (T 'qConnectFromList')) $false)) { return }
        $share = Select-RemoteShare -Shares $remote
        if ($share -eq '') { return }
    }
    elseif (-not $useProfile) {
        $share = Read-Text ('  ' + (T 'qShare'))
        if ($share -eq '') { Write-Host ('  ' + ((T 'required') -f (T 'qShare'))) -ForegroundColor Yellow; Pause-Menu; return }
    }

    $toolArgs = @{ Server = $server; ShareName = $share }
    if ($Action -eq 'repair') { $toolArgs['Repair'] = $true }

    if ($LocalPort) {
        $inf = Read-Text ('  ' + (T 'qDriverInf'))
        if ($inf -eq '') { Write-Host ('  ' + (T 'driverRequired')) -ForegroundColor Yellow; Pause-Menu; return }
        $toolArgs['Mode'] = 'LocalPort'
        $toolArgs['DriverInf'] = $inf
    }
    else {
        if (Read-YesNo ('  ' + (T 'qSetDefault')) $true) { $toolArgs['SetDefault'] = $true }
        if (Read-YesNo ('  ' + (T 'qTestPage')) $false) { $toolArgs['TestPage'] = $true }
        if (Read-YesNo ('  ' + (T 'qSaveCred')) $false) { $toolArgs['SaveCredential'] = $true }
        if ($Script:OsFamily -ne 'Win7') {
            if (Read-YesNo ('  ' + (T 'qCompatFix')) $false) { $toolArgs['ApplyCompatFix'] = $true }
        }
    }

    $unc = '\\' + $server + '\' + $share
    Invoke-Tool $scriptPath $toolArgs {
        $ok = Test-LocalPrinterMatch -Name $unc -ShareName $share
        if ($ok) {
            [void](Save-LastConnectionProfile -Server $server -ShareName $share -User $user)
            Write-VerifyResult $true ((T 'vfConnectedOk') -f $unc)
        }
        else { Write-VerifyResult $false ((T 'vfConnectedMissing') -f $unc) }
    }
}

function Show-ProfileMenu {
    Clear-Host
    Write-Header (T 'clientItemProfile')
    $connProfile = Get-LastConnectionProfile
    if ($connProfile.Server -eq '' -or $connProfile.ShareName -eq '') {
        Write-Host ('  ' + (T 'profileEmpty')) -ForegroundColor Yellow
    }
    else {
        $saved = '\\' + $connProfile.Server + '\' + $connProfile.ShareName
        if ($connProfile.User -ne '' -and $connProfile.User -ne '-') { $saved = $saved + '  (' + $connProfile.User + ')' }
        Write-Host ('  ' + ((T 'profileFound') -f $saved)) -ForegroundColor Cyan
        if ($connProfile.SavedAt -ne '') { Write-Host ('  ' + $connProfile.SavedAt) -ForegroundColor Gray }
    }
    Write-Host ''
    if (Read-YesNo ('  ' + (T 'qClearProfile')) $false) {
        if (Remove-LastConnectionProfile) { Write-Host ('  ' + (T 'profileCleared')) -ForegroundColor Green }
    }
    Pause-Menu
}

function Show-ClientMenu {
    while ($true) {
        Clear-Host
        Write-Header (T 'clientHeader')
        Write-Host ('  ' + ((T 'clientOsNote') -f ((Get-OsLabel) + ' ' + $Script:ArchBits)))
        Write-Host ''
        Write-Host ('   1. ' + (T 'clientItemList'))
        Write-Host ('   2. ' + (T 'clientItemConnect'))
        Write-Host ('   3. ' + (T 'clientItemRepair'))
        if ($Script:OsFamily -eq 'Win7') {
            Write-Host ('   4. ' + (T 'clientItemBatch'))
            Write-Host ('   5. ' + (T 'clientItemLocal'))
        }
        Write-Host ('   6. ' + (T 'clientItemProfile'))
        Write-Host ('   0. ' + (T 'back'))
        Write-Host ''
        $c = Read-Host ('  ' + (T 'choose'))
        if ($null -eq $c) { return }
        switch ($c.Trim()) {
            '1' { Start-ClientConnect -Action 'list' }
            '2' { Start-ClientConnect -Action 'connect' }
            '3' { Start-ClientConnect -Action 'repair' }
            '4' {
                if ($Script:OsFamily -eq 'Win7') { Start-Win7Batch }
                else { Write-Host ('  ' + (T 'onlyWin7')) -ForegroundColor Yellow }
            }
            '5' {
                if ($Script:OsFamily -eq 'Win7') { Start-ClientConnect -Action 'connect' -LocalPort }
                else { Write-Host ('  ' + (T 'onlyWin7')) -ForegroundColor Yellow }
            }
            '6' { Show-ProfileMenu }
            '0' { return }
            default { Write-Host ('  ' + (T 'unknownChoice')) -ForegroundColor Yellow }
        }
    }
}

# ---------------------------------------------------------------------------
# Menu DIAGNOSA
# ---------------------------------------------------------------------------
function Show-DiagMenu {
    Clear-Host
    Write-Header (T 'diagHeader')
    Write-Host ('  ' + (T 'diagNote1')) -ForegroundColor Gray
    Write-Host ('  ' + (T 'diagNote2')) -ForegroundColor Gray
    Write-Host ''

    $server = Read-Text ('  ' + (T 'qServer'))
    $share = Read-Text ('  ' + (T 'qShareOpt'))
    $printer = Read-Text ('  ' + (T 'qPrinterOpt'))

    $toolArgs = @{}
    if ($server -ne '') { $toolArgs['Server'] = $server }
    if ($share -ne '') { $toolArgs['ShareName'] = $share }
    if ($printer -ne '') { $toolArgs['PrinterName'] = $printer }

    # Diagnosa bersifat read-only, jadi pemeriksaan awal hanya sebagai info.
    [void](Show-Preflight (Test-Preflight -Context 'Diagnose' -Server $server) -Blocking $false)

    Invoke-Tool (Join-Path $Script:Root 'tools\03-Test-PrinterShare.ps1') $toolArgs

    if (Read-YesNo ('  ' + (T 'qSaveReport')) $false) {
        Export-DiagnosticReport -Server $server -ShareName $share -PrinterName $printer
    }
}

# ---------------------------------------------------------------------------
# Menu PERBAIKAN
# ---------------------------------------------------------------------------
function Show-FixMenu {
    Clear-Host
    Write-Header (T 'fixHeader')
    Write-Host ('  ' + (T 'fixNote1'))
    Write-Host ('  ' + (T 'fixNote2'))
    Write-Host ('  ' + (T 'fixNote3')) -ForegroundColor Gray
    Write-Host ''

    if (-not (Read-YesNo ('  ' + (T 'qFixLegacy')) $true)) {
        Write-Host ('  ' + (T 'noChanges')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    $toolArgs = @{ AllowLegacyWin7 = $true }
    $guest = Read-YesNo ('  ' + (T 'qFixGuest')) $false
    if ($guest) { $toolArgs['AllowGuest'] = $true }

    Write-Host ''
    Write-Host ('  ' + (T 'fixSummary1')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'fixSummary2')) -ForegroundColor Yellow
    if ($guest) { Write-Host ('  ' + (T 'fixSummaryGuest')) -ForegroundColor Red }
    Write-Host ('  ' + (T 'fixBackupNote')) -ForegroundColor Gray
    Write-Host ''
    if (-not (Read-YesNo ('  ' + (T 'qFixConfirm')) $false)) {
        Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    $dryRun = Read-YesNo ('  ' + (T 'qDryRun')) $false
    if ($dryRun) { $toolArgs['WhatIf'] = $true }

    if (-not (Show-Preflight (Test-Preflight -Context 'Repair'))) { return }

    $verify = $null
    if (-not $dryRun) {
        $verify = {
            $ok = Test-CompatFixApplied
            if ($ok) { Write-VerifyResult $true (T 'vfFixOk') }
            else { Write-VerifyResult $false (T 'vfFixMissing') }

            $backup = Get-LatestBackupFile
            if ($backup) { Write-VerifyResult $true ((T 'vfBackupOk') -f $backup.Name) }
            else { Write-VerifyResult $false (T 'vfBackupMissing') }
        }
    }

    Invoke-Tool (Join-Path $Script:Root 'tools\04-Fix-LegacyCompat.ps1') $toolArgs $verify
}

# ---------------------------------------------------------------------------
# Menu ROLLBACK
# ---------------------------------------------------------------------------
function Show-RollbackMenu {
    Clear-Host
    Write-Header (T 'rbHeader')

    if ($Script:OsFamily -eq 'Win7') {
        $scriptPath = Join-Path $Script:Root 'tools\05-Rollback-Win7.ps1'
        $fileParam = 'JournalFile'
        $scriptName = '05-Rollback-Win7.ps1'
    }
    else {
        $scriptPath = Join-Path $Script:Root 'tools\05-Rollback.ps1'
        $fileParam = 'BackupFile'
        $scriptName = '05-Rollback.ps1'
    }
    Write-Host ('  ' + ((T 'rbScript') -f $scriptName)) -ForegroundColor Gray
    Write-Host ('  ' + (T 'rbNote')) -ForegroundColor Gray
    Write-Host ''

    $file = Read-Text ('  ' + (T 'qRbFile'))

    if (-not (Read-YesNo ('  ' + (T 'qRbConfirm')) $false)) {
        Write-Host ('  ' + (T 'cancelled')) -ForegroundColor Yellow
        Pause-Menu
        return
    }

    $dryRun = Read-YesNo ('  ' + (T 'qDryRun')) $false
    $toolArgs = @{}
    if ($file -ne '') { $toolArgs[$fileParam] = $file }
    if ($dryRun) { $toolArgs['WhatIf'] = $true }

    if (-not (Show-Preflight (Test-Preflight -Context 'Rollback'))) { return }

    $verify = $null
    if (-not $dryRun) {
        $backupFile = $file
        if ($backupFile -eq '') {
            $latest = Get-LatestBackupFile
            if ($latest) { $backupFile = $latest.FullName }
        }
        $verify = {
            if (-not $backupFile) {
                Write-VerifyResult $false (T 'vfRollbackMissing')
                return
            }
            if ($Script:OsFamily -eq 'Win7') {
                Write-VerifyResult $true (T 'vfRollbackSkipped')
            }
            else {
                $ok = Test-RollbackApplied -BackupFile $backupFile
                if ($ok) { Write-VerifyResult $true (T 'vfRollbackOk') }
                else { Write-VerifyResult $false (T 'vfRollbackMissing') }
            }
        }
    }

    Invoke-Tool $scriptPath $toolArgs $verify
    $Script:ShareStatus = $null
}

# ---------------------------------------------------------------------------
# Menu LOG & BACKUP
# ---------------------------------------------------------------------------
function Show-LogsMenu {
    $dir = $Script:LogDir
    while ($true) {
        Clear-Host
        Write-Header (T 'logHeader')
        Write-Host ('  ' + ((T 'logDir') -f $dir)) -ForegroundColor Gray
        Write-Host ''

        $items = @()
        if (Test-Path -LiteralPath $dir) {
            $items = @(Get-ChildItem -LiteralPath $dir |
                       Where-Object { -not $_.PSIsContainer } |
                       Sort-Object LastWriteTime -Descending |
                       Select-Object -First 10)
        }

        if ($items.Count -eq 0) {
            Write-Host ('  ' + (T 'logEmpty')) -ForegroundColor Yellow
        }
        else {
            Write-Host ('  ' + (T 'logLatest')) -ForegroundColor Cyan
            foreach ($it in $items) {
                Write-Host ('    {0}  {1,9}  {2}' -f $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm'), $it.Length, $it.Name)
            }
        }

        Write-Host ''
        Write-Host ('   1. ' + (T 'qOpenFolder'))
        Write-Host ('   2. ' + (T 'qShowLog'))
        Write-Host ('   0. ' + (T 'back'))
        Write-Host ''
        $c = Read-Host ('  ' + (T 'choose'))
        if ($null -eq $c) { return }

        switch ($c.Trim()) {
            '1' {
                if (Test-Path -LiteralPath $dir) {
                    try { Start-Process -FilePath 'explorer.exe' -ArgumentList $dir } catch { }
                }
                else {
                    Write-Host ('  ' + (T 'logEmpty')) -ForegroundColor Yellow
                    Pause-Menu
                }
            }
            '2' {
                $latest = $null
                if (Test-Path -LiteralPath $dir) {
                    $latest = Get-ChildItem -LiteralPath $dir -Filter '*.log' |
                              Sort-Object LastWriteTime -Descending |
                              Select-Object -First 1
                }
                Clear-Host
                if ($latest) {
                    Write-Header $latest.Name
                    $lines = @(Get-Content -LiteralPath $latest.FullName)
                    $tail = @($lines | Select-Object -Last 40)
                    foreach ($l in $tail) { Write-Host $l }
                    Write-Host ''
                    Write-Host ('  ({0} {1})' -f $lines.Count, (T 'linesSuffix')) -ForegroundColor DarkGray
                }
                else {
                    Write-Host ('  ' + (T 'logNone')) -ForegroundColor Yellow
                }
                Pause-Menu
            }
            '0' { return }
            default { Write-Host ('  ' + (T 'unknownChoice')) -ForegroundColor Yellow }
        }
    }
}

# ---------------------------------------------------------------------------
# Menu BANTUAN
# ---------------------------------------------------------------------------
function Show-HelpMenu {
    Clear-Host
    Write-Header (T 'helpHeader')
    foreach ($line in ((T 'helpBody') -split "\r?\n")) { Write-Host $line }
    Write-Host ''

    if (Read-YesNo ('  ' + (T 'qOpenReadme')) $false) {
        $readme = Join-Path $Script:Root 'README.md'
        try { Start-Process -FilePath $readme }
        catch { Write-Host ('  ' + $readme) -ForegroundColor Gray }
    }
}

# ---------------------------------------------------------------------------
# Menu BAHASA
# ---------------------------------------------------------------------------
function Show-LangMenu {
    Clear-Host
    Write-Header (T 'langHeader')
    Write-Host ('  ' + ((T 'langCurrent') -f (T 'langName')))
    Write-Host ''
    Write-Host '   1. Indonesia'
    Write-Host '   2. English'
    Write-Host ''
    $c = Read-Host ('  ' + (T 'choose'))
    if ($null -eq $c) { return }
    switch ($c.Trim()) {
        '1' { $Script:Lang = 'id'; Save-Lang }
        '2' { $Script:Lang = 'en'; Save-Lang }
        default { return }
    }
    Write-Host ('  ' + (T 'langSet')) -ForegroundColor Green
    Start-Sleep -Seconds 1
}

# ---------------------------------------------------------------------------
# Loop utama
# ---------------------------------------------------------------------------
function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# ---------------------------------------------------------------------------
# Mode DOCTOR / CLI (Batch C)
# ---------------------------------------------------------------------------
function Invoke-Doctor {
    param([string]$Target = '', [string]$ReportShare = '')

    $Script:NonInteractive = $true
    Write-Header (T 'doctorHeader')
    Write-Host ('  ' + (T 'osLine') + ' : ' + (Get-OsLabel) + ' ' + $Script:ArchBits) -ForegroundColor Gray
    Write-Host ''

    $checks = Test-Preflight -Context 'Diagnose' -Server $Target
    $okCount = 0
    $warnCount = 0
    $failCount = 0
    foreach ($c in $checks) {
        $color = 'Green'
        if ($c.Status -eq 'WARN') { $color = 'Yellow'; $warnCount++ }
        elseif ($c.Status -eq 'FAIL') { $color = 'Red'; $failCount++ }
        else { $okCount++ }
        $line = '  [{0,-4}] {1}' -f $c.Status, $c.Name
        if ($c.Detail -ne '') { $line = $line + ' : ' + $c.Detail }
        Write-Host $line -ForegroundColor $color
    }
    Write-Host ''

    Show-StatusDashboard -Plain

    $diagArgs = @{}
    if ($Target -ne '') { $diagArgs['Server'] = $Target }
    if ($ReportShare -ne '') { $diagArgs['ShareName'] = $ReportShare }
    Invoke-Tool (Join-Path $Script:Root 'tools\03-Test-PrinterShare.ps1') $diagArgs $null -NoPause

    if (Get-ConfigBool 'DoctorReport' $false) {
        Export-DiagnosticReport -Server $Target -ShareName $ReportShare
    }

    Write-Host ''
    Write-Host ('  ' + ((T 'doctorSummary') -f $okCount, $warnCount, $failCount)) -ForegroundColor Cyan
    if ($failCount -gt 0 -and (Get-ConfigBool 'DoctorStrict' $false)) { $Script:ExitCode = 1 }
}

function Show-CliHelp {
    Write-Header (T 'cliHeader')
    foreach ($line in ((T 'cliHelpBody') -split "\r?\n")) { Write-Host $line }
}

function Start-Menu {
    $Script:ShareStatus = $null

    if (-not (Test-IsAdmin)) {
        Write-Host ''
        Write-Host ('  ' + (T 'adminWarn1')) -ForegroundColor Yellow
        Write-Host ('  ' + (T 'adminWarn2')) -ForegroundColor Yellow
        [void](Read-Host ('  ' + (T 'adminWarn3')))
    }

    while ($true) {
        Show-MainMenu
        $c = Read-Host ('  ' + (T 'choose'))
        if ($null -eq $c) { return }
        switch ($c.Trim()) {
            '1' { Show-HostMenu }
            '2' { Show-ClientMenu }
            '3' { Show-DiagMenu }
            '4' { Show-FixMenu }
            '5' { Show-RollbackMenu }
            '6' { Show-LogsMenu }
            '7' { Show-HelpMenu }
            '8' { Show-LangMenu }
            '9' { Show-StatusDashboard }
            '10' { Send-TestPage }
            '0' { return }
            default { Write-Host ('  ' + (T 'unknownChoice')) -ForegroundColor Yellow }
        }
    }
}

# Jalankan menu hanya bila TIDAK di-dot-source (agar bisa diuji).
# Mode CLI (Doctor/Action) tidak meminta input dan bisa dipakai di scheduled task.
if ($MyInvocation.InvocationName -ne '.') {
    $mode = ''
    if ($Doctor) { $mode = 'doctor' }
    elseif ($Action -ne '') { $mode = $Action.ToLowerInvariant() }

    if ($mode -ne '') {
        $Script:NonInteractive = $true
        $Script:Config = $null
        if ($Language -eq '') { $Language = Get-ConfigValue 'Language' '' }
        if ($Language -eq 'id' -or $Language -eq 'en') { $Script:Lang = $Language.ToLowerInvariant() }
    }

    switch ($mode) {
        'doctor' { Invoke-Doctor -Target $Server -ReportShare $Share }
        'status' { Show-StatusDashboard -Plain }
        'report' { Export-DiagnosticReport -Server $Server -ShareName $Share }
        'help'   { Show-CliHelp }
        default {
            if ($mode -ne '') {
                Write-Host ('  ' + (T 'unknownChoice')) -ForegroundColor Yellow
                $Script:ExitCode = 2
            }
            else {
                $Script:NonInteractive = $false
                Start-Menu
            }
        }
    }
    exit $Script:ExitCode
}
