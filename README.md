<p align="center">
  <img src="docs/icon.png" alt="PowerTree GUI" width="96" />
</p>

# PowerTree GUI

Aplikasi GUI Windows untuk menghasilkan pohon folder/file (tree) dari sebuah direktori, lengkap dengan pengaturan kedalaman, pengecualian pola, preview langsung, dan ekspor ke file teks.

Dibangun dengan **Windows Forms (PowerShell)** — tanpa dependensi eksternal, berjalan di Windows PowerShell 5.1 maupun PowerShell 7.

## Fitur

- **Pilih folder** lewat dialog, ketik path, atau drag & drop ke kolom path
- **Kedalaman rekursi** dapat diatur (1–99 level)
- **Sertakan/sembunyikan file** dan **item tersembunyi** (hidden)
- **Pengecualian pola** untuk folder dan file (wildcard `*` dan `?`, pisah dengan koma)
- **Preview langsung** dengan format `tree` standar (`+---`, `\---`)
- **Ekspor**: simpan ke file (UTF-8 BOM, menimpa), salin ke clipboard, atau buka file
- **Pengaturan tersimpan otomatis di registry** (`HKEY_CURRENT_USER\Software\PowerTreeGUI`) — path folder, kedalaman, opsi, pengecualian, dan lokasi output dipulihkan saat aplikasi dibuka lagi, lengkap dengan preview otomatis jika folder sumber masih valid
- Proteksi **symlink/junction** (tidak melakukan rekursi ke reparse point)
- Folder **output otomatis mengikuti folder sumber**; file output sendiri tidak ikut ter-listing
- Enter di kolom path = perbarui preview

## Cara pakai

1. Jalankan script:
   ```powershell
   .\PowerTreeGUI.ps1
   ```
2. Pilih folder sumber (dialog, path manual, atau drag & drop).
3. Atur kedalaman, opsi file/hidden, dan pola pengecualian.
4. Klik **Perbarui Preview** (atau tekan Enter di kolom path).
5. Simpan ke file, salin ke clipboard, atau buka hasilnya.

### Pola pengecualian

| Kolom | Contoh | Keterangan |
|-------|--------|------------|
| Kecualikan folder | `Lib, .git, node_modules` | Nama folder, mendukung wildcard |
| Kecualikan file | `*.bak*, *.tmp` | Nama file, mendukung wildcard |

Default: folder `Lib` dan `.git` dikecualikan, file `*.bak*` dikecualikan.

## Konversi ke `.exe`

Menggunakan modul [ps2exe](https://www.powershellgallery.com/packages/ps2exe). Flag `-sta` **wajib** agar fitur clipboard bekerja, dan `-noConsole` agar tidak ada jendela konsol:

```powershell
Install-Module ps2exe -Scope CurrentUser
Invoke-ps2exe -InputFile .\PowerTreeGUI.ps1 -OutputFile .\PowerTreeGUI.exe -sta -noConsole
```

Repository ini juga punya **GitHub Actions workflow** (`.github/workflows/build-exe.yml`) yang:

- Membangun `PowerTreeGUI.exe` otomatis pada setiap push tag `v*` atau manual via *workflow_dispatch*
- Mengunggah hasil sebagai **artifact** build
- Melampirkan `PowerTreeGUI.exe` ke **GitHub Release** saat build dipicu oleh tag

Cara merilis versi baru:

```powershell
git tag v1.0.0
git push origin v1.0.0
```

> `.exe` sengaja tidak di-commit (lihat `.gitignore`); selalu ambil binary terbaru dari halaman Releases atau artifact CI.

### Pengaturan tersimpan

Setiap kali aplikasi ditutup, seluruh isian form disimpan ke `HKEY_CURRENT_USER\Software\PowerTreeGUI` (hanya berlaku untuk user saat ini, tidak butuh admin). Untuk mengembalikan aplikasi ke kondisi awal:

```powershell
Remove-Item -Path 'HKCU:\Software\PowerTreeGUI'
```

## Persyaratan

- Windows dengan .NET Framework (bawaan Windows 10/11)
- Windows PowerShell 5.1+ atau PowerShell 7+

## Struktur repositori

```
├── PowerTreeGUI.ps1                  # Kode sumber aplikasi
├── PowerTreeGUI.ico                  # Ikon aplikasi (dipakai saat build exe)
├── docs/icon.png                     # Ikon untuk README
├── .github/workflows/build-exe.yml   # CI: build .exe + release
└── .gitignore
```
