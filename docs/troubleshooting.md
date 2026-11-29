# 🌳 Pohon Troubleshooting Printer Sharing

Panduan ini dipakai kalau printer tidak muncul, koneksi gagal, atau cetak tidak keluar.
Mulai dari **pemeriksaan cepat** sebelum mengubah apa pun — aman dan read-only.

```powershell
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor -Server NAMA-HOST
```

## Pohon keputusan

```mermaid
flowchart TD
    A[Mulai: printer tidak muncul / cetak gagal] --> B[1. Jalankan -Doctor di PC bermasalah]
    B --> C{Hasil DOCTOR ada FAIL?}
    C -- ya --> D{Layanan Print Spooler berhenti?}
    D -- ya --> D1[Start-Service Spooler, lalu ulangi]
    D -- tidak --> E{Konektivitas host / port 445 FAIL?}
    E -- ya --> E1[HOST: profil jaringan Private + firewall SMB2 aktif]
    E1 --> E2[KLIEN: cek nama host & ping, lalu -Doctor -Server HOST]
    E -- tidak --> F{Error 0x0000011b / 0x00000bc4?}
    C -- tidak --> F
    F -- ya --> G[HOST > menu 4 PERBAIKAN, baca ringkasan, lalu terapkan]
    G --> G1{Perlu kembali ke kondisi lama?}
    G1 -- ya --> G2[HOST > menu 5 ROLLBACK; cek verifikasi akhir]
    G1 -- tidak --> H
    F -- tidak --> H{Printer shared terlihat di HOST?}
    H -- tidak --> H1[HOST > menu 1 > 2 Bagikan printer]
    H -- ya --> I{Printer host terlihat dari KLIEN?}
    I -- tidak --> I1[KLIEN > menu 2 > 1 Lihat daftar host]
    I -- ya --> J{Printer terpasang di KLIEN?}
    J -- tidak --> J1[KLIEN > menu 2 > 2 Sambung; gunakan profil terakhir bila ada]
    J -- ya --> K{Halaman uji berhasil?}
    K -- tidak --> K1[Menu 10 UJI CETAK + cek printer default & driver]
    K -- ya --> L[Selesai - simpan laporan jika perlu]
```

## Cuplikan layar (output asli)

### Menu utama

```text
============================================================
                 PRINTER SHARING TOOLKIT  v1.0.0
============================================================
  OS ini : Windows 10 64-bit
  Printer dibagikan : ip2770

   1. HOST      - Bagikan printer dari PC ini
   2. KLIEN     - Sambungkan ke printer yang dibagikan
   3. DIAGNOSA  - Cek masalah sharing (read-only)
   4. PERBAIKAN - Fix kompatibilitas Windows 7
   5. ROLLBACK  - Kembalikan pengaturan host
   6. LOG       - Lihat log & backup terakhir
   7. BANTUAN   - Panduan singkat & buka README
   8. BAHASA    - Ganti bahasa (ID/EN)
   9. STATUS    - Ringkasan kondisi PC ini
  10. UJI CETAK - Kirim halaman uji ke printer
   0. KELUAR
```

### Hasil `-Doctor`

```text
  DOCTOR - Pemeriksaan cepat (read-only)
  [WARN] Hak Administrator : Operasi share/perbaikan/rollback butuh Administrator.
  [OK  ] Sistem operasi : Windows 10 64-bit
  [OK  ] Layanan Print Spooler : berjalan

 OK=15  WARN=0  FAIL=0  SKIP=1
 Tidak ada kegagalan kritis.

  DOCTOR selesai: 2 OK, 1 peringatan, 0 gagal.
```

### Verifikasi akhir setelah operasi

```text
  VERIFIKASI AKHIR
  [OK]   Printer "Canon iP2700 series" sekarang dibagikan.
```

## Gejala → tindakan cepat

| Gejala | Kemungkinan | Tindakan dari menu |
| --- | --- | --- |
| `0x0000011b` saat connect | Update security printer Microsoft | HOST → `4` PERBAIKAN |
| `0x00000bc4` / driver tidak bisa diinstal | Kebijakan Point and Print | HOST → `4` PERBAIKAN |
| `0x80070035` / host tidak ditemukan | SMB1/SMB2, firewall, atau NetBIOS | Jalankan `-Doctor -Server HOST`; HOST → `1` → `2` (aktifkan NetBIOS untuk Win7) |
| Printer Win7 32-bit tidak terpasang | Konflik arsitektur driver | KLIEN → `5` mode LocalPort + `.inf` 32-bit |
| Printer hilang setelah reboot | Share tidak persisten | HOST → `9` STATUS, lalu `1` → `2` ulang |
| Spooler berhenti | Layanan printer mati | `-Doctor` lalu `Start-Service Spooler` |
| Ragu setelah perbaikan | Perubahan registry belum sesuai harapan | HOST → `5` ROLLBACK (verifikasi otomatis) |

## Kirim laporan ke IT support

1. Jalankan `Menu.ps1 -Doctor -Server NAMA-HOST`, atau menu `3` DIAGNOSA lalu jawab **y** saat ditanya simpan laporan.
2. File tersimpan di `%ProgramData%\PrinterShare\logs\diagnosa-<waktu>.txt`.
3. Sertakan juga versi toolkit (menu `9`) dan versi Windows dari hasil `-Doctor`.

Versi English: [troubleshooting.en.md](troubleshooting.en.md).
