## 📌 Ringkasan
**Tamu-FastCheck Versi 2** adalah aplikasi manajemen daftar undangan, generator QR Code offline, pemindai Check-In kamera *real-time*, dan Layar Sambutan (`?display=1`) berbasis single-file HTML (`index.html`) dengan dukungan server lokal ringan untuk Windows & macOS.

Saat ini fitur inti (Check-In, Card Ringkasan Kategori, Generator QR & Cetak A4, Template Excel `.xls`, Kustomisasi Logo/Banner Layar Sambutan, serta Dual-Mode Server HTTP/HTTPS) sudah berjalan. Issue ini dibuat untuk mencatat peningkatan dan penyempurnaan teknis pada versi berikutnya.

---

## 🚀 Daftar Peningkatan (Enhancements)

### 1. Fallback Decoder QR Kamera Lintas Browser
- **Kondisi saat ini:** Pemindaian kamera menggunakan native `BarcodeDetector` API (berjalan optimal di Chrome/Edge). Pada browser yang belum mendukung `BarcodeDetector` (mis. Firefox atau beberapa versi Safari), operator harus memakai input manual / Scanner USB.
- **Target:** Menyematkan *pure-JS QR decoder* ringan secara lokal sebagai *fallback* otomatis agar pemindaian kamera berjalan di semua browser tanpa CDN.

### 2. Sinkronisasi Real-Time via WebSocket / SSE
- **Kondisi saat ini:** Mode multi-perangkat menggunakan *polling* `GET /api/state` setiap `1500ms` ke `event_data.json`.
- **Target:** Menambahkan dukungan Server-Sent Events (SSE) atau WebSocket agar pembaruan antar perangkat panitia dan Layar Sambutan terjadi seketika (*instant push*) dengan trafik jaringan lebih hemat.

### 3. Dukungan Import Langsung File `.xlsx`
- **Kondisi saat ini:** Import mendukung *copy-paste* langsung dari Excel, unggah `.csv`/`.txt`/`.json`, serta menyediakan unduhan template `.xls` (SpreadsheetML).
- **Target:** Mendukung pembacaan file `.xlsx` secara langsung dari input file tanpa perlu *copy-paste* atau *Save As CSV*.

### 4. Kemudahan Sertifikat HTTPS Lokal (Tanpa Peringatan Browser)
- **Kondisi saat ini:** Mode HTTPS lokal (`Start-Server-HTTPS-Windows.bat` / `Start-Server-HTTPS-Mac.command`) menggunakan *self-signed certificate* pada port `8080`, sehingga perangkat HP perlu menekan **Advanced → Proceed** saat akses pertama.
- **Target:** Menyediakan opsi integrasi sertifikat lokal tepercaya (seperti `mkcert` opsional) untuk lingkungan produksi venue.

---

## ✅ Checklist Rilis v2 (Sudah Selesai)
- [x] Mode Offline 1 Perangkat (`localStorage`) & Mode Server Lokal Multi-Perangkat (`event_data.json`)
- [x] Card Ringkasan Kategori (`REGULER`, `VIP`, `SPEAKER`, `MEDIA`, `PANITIA`) + filter klik
- [x] Generator Undangan QR 100% Offline, Download PNG, & Copy Teks WhatsApp
- [x] Cetak Kartu QR Kertas A4 (3 kolom, latar putih, garis bantu potong, warna pada badge)
- [x] Template Import Excel (`.xls`) langsung dari pop-up Import
- [x] Kustomisasi Logo (`240×80 px`) & Banner (`1280×240 px`) pada Layar Sambutan (`?display=1`)
- [x] Server Lokal Zero-Install untuk Windows (PowerShell) & macOS (Python 3)

---
**Author:** [@mamangkhalim](https://github.com/mamangkhalim)
