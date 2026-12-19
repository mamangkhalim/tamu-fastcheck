========================================================================
TAMU-FASTCHECK VERSI 2
========================================================================
Aplikasi manajemen daftar undangan, pembuatan QR Code undangan,
pemindaian Check-In kamera real-time, dan Layar Sambutan acara
(Welcome Display) yang ringan, offline-first, dan mendukung mode
1 perangkat maupun multi-perangkat (Windows & macOS) tanpa perlu
install database atau XAMPP.

Dikembangkan oleh: https://github.com/mamangkhalim

------------------------------------------------------------------------
FITUR UTAMA
------------------------------------------------------------------------
1. Meja Check-In & Live Counter
   - Statistik kehadiran real-time + progress bar, termasuk Card
     Ringkasan per Kategori (REGULER, VIP, SPEAKER, MEDIA, PANITIA)
     yang dapat diklik untuk memfilter tabel.
   - Pencarian cepat (tekan / di keyboard), tambah tamu Walk-In,
     tandai pengambilan Souvenir/Kit, dan dukungan Scanner QR USB
     maupun Scan QR Kamera.

2. Daftar Undangan & Generator QR (100% Offline)
   - Membuat QR Code unik otomatis untuk setiap tamu tanpa internet.
   - Download PNG kartu undangan (siap kirim via WhatsApp) &
     Copy Teks Undangan WA.
   - Cetak Massal Kertas A4 berlatar putih dengan desain kompak
     3 kolom (QR, Nama, Instansi, Badge Kategori berwarna, Nomor Kursi,
     dan garis putus-putus bantu potong).

3. Layar Sambutan (?display=1)
   - Jendela tampilan terpisah untuk monitor/LED meja registrasi yang
     otomatis menyapa tamu saat Check-In.
   - Mendukung Logo Acara (maks. 240 x 80 px) dan Banner Custom
     (1280 x 240 px) yang otomatis disesuaikan ukurannya.

4. Import & Export Data
   - Download Template Excel (.xls) langsung dari pop-up Import.
   - Import dari Excel (copy-paste), file .csv, atau .json
     (tersedia file uji sample_undangan_50.csv).
   - Export rekap kehadiran akhir acara ke .csv.

------------------------------------------------------------------------
DAFTAR FILE DALAM FOLDER INI
------------------------------------------------------------------------
- index.html                      : Aplikasi utama (100% offline-ready)
- Start-Server-Windows.bat        : Server lokal Windows mode HTTP (8080)
- Start-Server-HTTPS-Windows.bat  : Server lokal Windows mode HTTPS
                                    (8080 untuk kamera HP + 8081 HTTP
                                    untuk laptop server)
- server_windows.ps1              : Skrip engine server PowerShell Windows
- Start-Server-Mac.command        : Server lokal macOS mode HTTP
- Start-Server-HTTPS-Mac.command  : Server lokal macOS mode HTTPS
- server_mac.py                   : Skrip engine server Python macOS
- template_import_tamu.xls        : Template Excel daftar undangan
- sample_undangan_50.csv          : Data contoh 50 tamu acak
- README.txt                      : Panduan penggunaan ini

------------------------------------------------------------------------
CARA PENGGUNAAN
------------------------------------------------------------------------

[MODE A] 1 PERANGKAT (OFFLINE STANDALONE)
Cocok jika hanya menggunakan 1 laptop di meja registrasi (dan 1 layar
sambutan di monitor kedua):
1. Klik dua kali file "index.html" untuk membukanya di Chrome/Edge.
2. Status di bagian atas akan bertuliskan:
   "MODE 1 PERANGKAT (OFFLINE)".
3. Semua data tersimpan otomatis di browser (localStorage).


[MODE B] MULTI-PERANGKAT / BANYAK PANITIA (LIVE SYNC VIA WI-FI LOKAL)
Cocok jika banyak HP/tablet panitia ingin melakukan Check-In, memantau
daftar hadir secara live, atau scan QR dari kamera HP dalam 1 jaringan
Wi-Fi yang sama (tanpa butuh kuota internet).

LANGKAH 1 (Khusus Windows): Buka Port 8080 di Windows Firewall
Agar HP/perangkat lain di Wi-Fi yang sama dapat terhubung ke laptop
server, jalankan perintah ini SEKALI SAJA melalui PowerShell
(klik kanan Start -> Terminal / PowerShell -> Run as Administrator):

New-NetFirewallRule -DisplayName "Tamu-FastCheck Server 8080" -Direction Inbound -LocalPort 8080 -Protocol TCP -Action Allow

(Jika muncul pop-up Windows Security Alert saat menjalankan server,
pastikan klik "Allow access".)

LANGKAH 2: Jalankan Server Lokal
- Di Windows (Direkomendasikan untuk Scan Kamera HP):
  Klik dua kali "Start-Server-HTTPS-Windows.bat".
  Server akan menampilkan 2 alamat akses:
  * Di Laptop Server    : http://localhost:8081
                          (tanpa peringatan SSL, kamera tetap aktif)
  * Di HP/Tablet Panitia: https://<IP-LAPTOP>:8080
                          (contoh: https://192.168.10.177:8080)
  (Jika tidak membutuhkan kamera di HP, Anda juga bisa memakai
  "Start-Server-Windows.bat" mode HTTP biasa.)

- Di macOS:
  Klik dua kali "Start-Server-HTTPS-Mac.command" (atau
  "Start-Server-Mac.command" untuk HTTP).
  (Jika macOS meminta izin eksekusi pertama kali, buka Terminal di
  folder ini lalu jalankan:
  chmod +x Start-Server-Mac.command Start-Server-HTTPS-Mac.command)

LANGKAH 3: Hubungkan HP Panitia
1. Pastikan laptop server dan semua HP panitia terhubung ke
   Wi-Fi / Router / Hotspot yang sama.
2. MATIKAN Data Seluler (4G/5G) dan VPN di HP (sisakan Wi-Fi saja)
   agar HP tidak salah rute atau mengalami ERR_ADDRESS_UNREACHABLE.
3. Saat membuka https://<IP-LAPTOP>:8080 di Chrome HP dan muncul
   peringatan "Sambungan Anda tidak pribadi" (karena sertifikat lokal),
   ketuk "Lanjutan (Advanced)" -> "Lanjutkan ke situs (Proceed)".
4. Pastikan indikator di atas aplikasi berubah menjadi:
   "MODE SERVER LOKAL (LIVE SYNC)".
   Semua data tamu otomatis tersimpan di file "event_data.json".

------------------------------------------------------------------------
PANDUAN SINGKAT FITUR
------------------------------------------------------------------------
1. Pengetesan Import 50 Tamu / Template Excel:
   Klik "Import Excel/CSV" -> klik "Download Template Excel (.xls)"
   atau klik "Pilih File .CSV / .JSON" lalu pilih "sample_undangan_50.csv"
   -> klik "Proses Import".

2. Cetak Kartu QR (A4):
   Buka tab "Daftar Undangan & Generator QR" -> klik "Cetak Semua
   (PDF / A4)". Pada dialog Print browser, centang "Background graphics"
   agar warna badge kategori ikut tercetak.

3. Kustomisasi Layar Sambutan:
   Buka tab "Pengaturan Acara & Layar Sambutan" untuk mengubah Nama
   Acara, Tanggal, Lokasi, serta mengunggah Logo dan Banner Custom,
   lalu klik tombol "Layar Sambutan" di pojok kanan atas.
========================================================================
