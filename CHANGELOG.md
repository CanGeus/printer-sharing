# Changelog

Semua perubahan penting pada proyek ini didokumentasikan di file ini.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/),
dan proyek ini memakai [Semantic Versioning](https://semver.org/lang/id/).

## [Unreleased]

### Added

- **Menu interaktif** diperluas:
  - **LOG** - melihat daftar log/backup terbaru, membuka foldernya, dan menampilkan isi log.
  - **BANTUAN** - panduan singkat dan tombol untuk membuka README.
  - **BAHASA** - berganti bahasa Indonesia/English; pilihan disimpan.
  - **Unshare** - berhenti membagikan printer langsung dari menu HOST.
  - Status printer yang sedang dibagikan ditampilkan di header menu.
- **Pemeriksaan awal (*pre-check*)** sebelum setiap operasi: menu memeriksa hak
  Administrator, versi Windows, layanan Print Spooler, ketersediaan printer,
  konektivitas host (port 445), dan ketersediaan file backup. Bila ada masalah
  serius, operasi dibatalkan otomatis; peringatan ringan hanya meminta konfirmasi.
- **Verifikasi akhir otomatis** setelah operasi: menu memastikan hasilnya nyata
  (printer benar-benar dibagikan, terpasang di klien, atau nilai registry
  perbaikan sudah diterapkan) dan menampilkan hasilnya sebagai `[OK]`/`[WARN]`.
- **Prompt nama pengguna** pada menu KLIEN > batch Windows 7 (password tidak
  pernah ditanyakan/dioper lewat menu).
- **Ekspor laporan diagnosa** ke file teks (`diagnosa-<waktu>.txt` di folder log)
  setelah menjalankan DIAGNOSA, berisi pre-check + hasil diagnosa lengkap.
- **Menu STATUS** (`9`) - ringkasan kondisi PC: peran host/klien, hak Administrator,
  Spooler, jumlah printer, koneksi ke host, profil jaringan, backup terakhir, versi.
- **Menu UJI CETAK** (`10`) - kirim halaman uji ke printer yang dipilih dari daftar.
- **Sambung dari daftar host** - setelah KLIEN > `1` menampilkan printer shared,
  pengguna bisa menjawab `y` lalu memilih nomor printer untuk langsung menyambung.
- **Dry-run di hampir semua operasi** - unshare, perbaikan, dan rollback kini
  menawarkan simulasi seperti yang sudah ada di HOST.
- **Verifikasi rollback** - setelah rollback, nilai registry di dalam backup
  dibandingkan dengan kondisi saat ini (PowerShell 2.0 memakai
  `JavaScriptSerializer` karena `ConvertFrom-Json` tidak tersedia).
- **Cek bentrok nama share** sebelum membagikan printer.
- **Ringkasan perubahan + jaminan backup** sebelum menerapkan perbaikan
  kompatibilitas Windows 7; pre-check Repair kini juga memeriksa backup.
- **Mode DOCTOR / CLI** pada `Menu.ps1`: `-Doctor`, `-Action status|report|help`,
  `-Server`, `-Share`, `-Language`, dan `-ConfigPath`. Semua mode CLI non-interaktif
  (tidak menunggu Enter) sehingga cocok untuk *scheduled task* dan monitoring.
- **Config unattended** di `%ProgramData%\PrinterShare\config.txt` dengan kunci
  `Language`, `DoctorReport`, dan `DoctorStrict`. `DoctorStrict=1` membuat
  `-Doctor` keluar dengan kode 1 bila ada pemeriksaan `FAIL`.
- **Profil koneksi terakhir** di `%ProgramData%\PrinterShare\last-connection.txt`
  (server, share, username). Ditawarkan ulang saat KLIEN menyambung dan bisa
  dilihat/dihapus lewat menu `2` → `6`.
- **Test Pester** (`tests/`) untuk logika menu, kelengkapan struktur repositori,
  dan pemeriksa kualitas, plus runner `tests/Run-Tests.ps1`.
- **Pohon troubleshooting** (`docs/troubleshooting.md` dan versi English) berisi
  diagram alur Mermaid, cuplikan output asli menu/Doctor, dan tabel gejala → tindakan.
- **Runner coverage** (`tests/Run-Coverage.ps1`) mengukur cakupan test terhadap
  `Menu.ps1` dan menulis laporan JaCoCo `coverage.xml` dengan ambang yang bisa diatur.
- **`.editorconfig`** untuk menyeragamkan encoding, indentasi, dan akhir baris antar editor.
- CI kini juga menjalankan test Pester beserta coverage (`test` job) selain lint,
  dan mengunggah laporan sebagai artifact `coverage-jacoco`.

### Security

- **Password tidak pernah lewat command line**:
  - `client/Win7/02-Connect-Win7.cmd` tidak lagi menerima argumen password;
    bila pengguna host diisi, password diminta langsung oleh `net use ... *`
    secara tersembunyi (tidak terlihat di daftar proses).
  - `client/Win7/02-Connect-Win7.ps1 -SaveCredential` menyimpan kredensial ke
    Windows Credential Manager lewat API `CredWrite` (advapi32), menggantikan
    `cmdkey /add:... /pass:...` yang membocorkan password ke daftar proses.

### Fixed

- Test Pester kini kompatibel dengan Pester 5/6 (yang dipakai CI), bukan hanya
  Pester 3.x: setup dipindah ke `BeforeAll` karena Pester 5+ menjalankan setiap
  `It` di scope terpisah.
- CI memasang Pester pada rentang versi 5.0.0-6.99.99 agar hasilnya dapat diulang.
- Pre-check dengan konteks `Diagnose` kini ikut memeriksa konektivitas host
  (port 445) saat `-Server` diisi, sehingga mode `-Doctor`/ekspor laporan
  melaporkan kegagalan jaringan dengan benar.
- Fungsi verifikasi kini menerima data tiruan opsional (`-Shared`, `-Names`) sehingga
  skenario negatif (unshare/koneksi gagal) bisa diuji tanpa mengubah printer asli.
- Folder log dipusatkan di `$Script:LogDir` agar test pre-check negatif bisa
  memakai folder sementara tanpa menyentuh `%ProgramData%` asli.
- **CI `Pester tests & coverage` gagal di PowerShell 7**: `JavaScriptSerializer`
  tidak bisa dipakai di .NET modern (`System.Web.UI.WebResourceAttribute` tidak
  tersedia). `Read-BackupForVerify` kini memakai cmdlet JSON bawaan bila tersedia
  (dicari lewat `-Verb ConvertFrom -Noun Json` agar tetap lolos cek PS 2.0) dan
  hanya memakai `JavaScriptSerializer` sebagai fallback Windows 7. Fixture test
  juga ditulis dengan `ConvertTo-Json`.

## [1.0.0] - 2026-11-17

Rilis publik pertama.

### Added

- **Menu interaktif** `Menu.cmd` + `Menu.ps1`:
  - Launcher Command Prompt yang otomatis meminta hak Administrator (UAC).
  - Deteksi otomatis versi Windows (7 / 10 / 11) dan arsitektur (32/64-bit).
  - Menu HOST, KLIEN, DIAGNOSA, PERBAIKAN, dan ROLLBACK tanpa perlu mengetik parameter.
  - Kompatibel PowerShell 2.0 (Windows 7) sampai 5.1+ (Windows 10/11).
- **Script Host** untuk membagikan printer USB melalui SMB2 (tanpa SMB1):
  - `host/Win7/01-Sharing-Win7.ps1` (PowerShell 2.0)
  - `host/Win10/01-Sharing-Win10.ps1`
  - `host/Win11/01-Sharing-Win11.ps1` (termasuk deteksi Windows Protected Print Mode)
- **Script Klien** untuk menyambung ke printer yang dibagikan:
  - `client/Win7/02-Connect-Win7.cmd` (batch, Win7 64-bit)
  - `client/Win7/02-Connect-Win7.ps1` (mendukung mode `LocalPort` untuk Win7 32-bit)
  - `client/Win10/02-Connect-Win10.ps1`
  - `client/Win11/02-Connect-Win11.ps1`
- **Alat bantu**:
  - `tools/03-Test-PrinterShare.ps1` - diagnosa read-only.
  - `tools/04-Fix-LegacyCompat.ps1` - perbaikan kompatibilitas Windows 7.
  - `tools/05-Rollback.ps1` - rollback host Windows 10/11.
  - `tools/05-Rollback-Win7.ps1` - rollback host Windows 7.
- **Perkakas pengembangan**:
  - `tools/dev/Test-Scripts.ps1` - cek sintaks, kompatibilitas PowerShell 2.0, dan lint.
  - `PSScriptAnalyzerSettings.psd1` - konfigurasi lint.
  - CI GitHub Actions (`.github/workflows/ci.yml`).
- Dokumentasi dwibahasa `README.md` (Indonesia) dan `README.en.md` (English).
- File `LICENSE` (MIT) dan `VERSION`.

### Security

- Protokol usang **SMB1 tidak pernah diaktifkan**; hanya SMB2/SMB3.
- Opsi pelonggaran keamanan (`-AllowLegacyWin7`, `-AllowGuest`) bersifat opt-in.
- Setiap perubahan konfigurasi dicatat ke jurnal backup untuk rollback.
