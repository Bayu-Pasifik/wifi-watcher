# PRD: WiFi Watcher

Aplikasi desktop Windows (Flutter) untuk memantau dan mengatur perangkat yang terhubung ke WiFi rumah. Router target: ZTE ZXHN F672Y (Indihome).

## 1. Masalah
Pengguna tidak tahu siapa saja yang memakai WiFi rumah, dan tidak punya cara mudah untuk mengenali perangkat asing atau memutusnya. Halaman admin router Indihome sulit dipakai dan menu-nya terbatas.

## 2. Tujuan
- Melihat semua perangkat yang terhubung ke jaringan rumah dengan nama, IP, MAC, dan vendor.
- Memberi label sendiri pada perangkat agar mudah dikenali.
- Mendapat notifikasi saat perangkat baru yang tidak dikenal masuk.
- Memblokir perangkat dari aplikasi (bergantung hasil uji kelayakan router).

## 3. Bukan tujuan (v1)
- Versi mobile atau macOS/Linux.
- Pembatasan bandwidth, parental control, atau pemantauan trafik.
- ARP spoofing atau teknik apa pun yang mengganggu perangkat lain tanpa lewat router.
- Memantau jaringan milik orang lain. Aplikasi ditujukan untuk jaringan rumah milik pengguna sendiri.

## 4. Pengguna
Satu pengguna: pemilik jaringan rumah, memakai satu PC Windows 11 yang terhubung ke jaringan yang sama.

## 5. Kebutuhan fungsional
| ID | Kebutuhan | Fase |
|----|-----------|------|
| F1 | Scan subnet aktif (ping sweep + tabel ARP) dan tampilkan IP dan MAC | 1 |
| F2 | Resolusi nama perangkat (reverse DNS, NetBIOS/mDNS sebagai cadangan) | 1 |
| F3 | Lookup vendor dari MAC memakai database OUI offline | 1 |
| F4 | Label dan catatan buatan pengguna per MAC, disimpan lokal | 1 |
| F5 | Tandai perangkat sebagai "dikenal"; MAC baru dianggap "asing" | 1 |
| F6 | Scan berkala di background (interval bisa diatur, default 2 menit) | 1 |
| F7 | Notifikasi Windows saat perangkat asing muncul | 1 |
| F8 | Tray icon; menutup jendela menyembunyikan ke tray; opsi jalan saat Windows start | 1 |
| F9 | Riwayat: kapan perangkat pertama dan terakhir terlihat | 1 |
| F10 | Blokir/buka blokir perangkat lewat MAC filter router | 2 |
| F11 | Simpan kredensial router dengan aman (Windows Credential Manager) | 2 |

## 6. Kebutuhan non-fungsional
- Scan /24 selesai kurang dari 15 detik.
- Aplikasi di tray memakai CPU mendekati nol di luar saat scan.
- Semua data tersimpan lokal; tidak ada telemetri atau layanan cloud.
- Kredensial router tidak pernah disimpan sebagai teks biasa.
- UI berbahasa Indonesia.

## 7. Risiko dan asumsi
- **Blokir (F10) belum terbukti layak.** ZTE F672Y tidak punya API resmi, dan akun sticker (user) mungkin tidak punya menu MAC filter. Fase 2 dimulai dengan uji kelayakan; kalau gagal, F10 dikeluarkan atau memakai akun admin/router pengganti.
- Perangkat dengan MAC acak (private address) bisa terlihat sebagai perangkat baru setiap berpindah jaringan.
- Perangkat tidur atau memblokir ping bisa terlewat.
- Guest network atau AP isolation tidak terlihat dari scan.
- Update firmware Indihome bisa merusak integrasi router.

## 8. Kriteria sukses
- Semua perangkat yang tampil di halaman admin router juga tampil di aplikasi.
- HP baru yang masuk memicu notifikasi dalam satu interval scan.
- Aplikasi tetap berjalan di tray setelah jendela ditutup.
- (Fase 2) Perangkat uji yang diblokir kehilangan koneksi, dan kembali normal setelah blokir dibuka.
