# TASKS: WiFi Watcher

Urutan menunjukkan ketergantungan. Setiap task punya kriteria selesai singkat.

## Fase 0: Persiapan
- [x] T0.1 Cek toolchain: `flutter doctor`, Visual Studio dengan workload Desktop C++, dukungan Windows aktif. *Selesai bila* `flutter doctor` hijau untuk Windows.
- [x] T0.2 Cek versi dan API paket lewat Context7: `window_manager`, `tray_manager`, `local_notifier`, `drift`/`sqflite_common_ffi` atau JSON, `flutter_secure_storage`, `launch_at_startup`, state management. *Selesai bila* pilihan paket dikunci di DESIGN.md.
- [ ] T0.3 `flutter create --platforms=windows wifi-watcher` di `D:\Coding\windows`. Struktur folder sesuai DESIGN.md.

## Fase 1: Scanner
- [ ] T1.1 Deteksi interface aktif, IP lokal, dan subnet. *Selesai bila* subnet terdeteksi benar di jaringan rumah.
- [ ] T1.2 Ping sweep paralel dengan batas konkurensi, lalu parser `arp -a`. *Selesai bila* hasil cocok dengan daftar admin router.
- [ ] T1.3 Resolver nama: reverse DNS, NetBIOS, mDNS, dengan timeout.
- [ ] T1.4 Database OUI: bundel sebagai asset, loader dengan indeks, fungsi `vendorOf(mac)`.
- [ ] T1.5 Penyimpanan lokal: tabel perangkat (MAC, label, catatan, dikenal, first_seen, last_seen, last_ip).
- [ ] T1.6 Layanan scan berkala: timer, diff hasil scan terhadap penyimpanan, event "perangkat baru" dan "perangkat offline".
- [ ] T1.7 Unit test: parser ARP, normalisasi MAC, lookup OUI, logika diff.
- [ ] T1.8 UI daftar perangkat (tabel, pencarian, filter online/asing), tombol scan manual.
- [ ] T1.9 UI detail perangkat: edit label dan catatan, tandai dikenal, riwayat.
- [ ] T1.10 Notifikasi Windows untuk perangkat asing, dengan aksi "Tandai dikenal".
- [ ] T1.11 Tray icon, menyembunyikan ke tray saat jendela ditutup, menu tray (Buka, Scan sekarang, Keluar).
- [ ] T1.12 Halaman pengaturan: interval scan, jalan saat Windows start, ekspor/impor data.
- [ ] T1.13 Uji manual end-to-end sesuai kriteria sukses di PRD.md. Rilis internal fase 1.

## Fase 2: Blokir
- [ ] T2.1 **Uji kelayakan**: login web admin `192.168.1.1` dengan akun sticker, cek menu MAC filter / WLAN access control. Putuskan lanjut atau ubah rencana (akun admin, router pengganti).
- [ ] T2.2 Rekam alur login (token, hash password) dan request tambah/hapus filter lewat devtools. Dokumentasikan di `docs/router-zte-f672y.md`.
- [ ] T2.3 Klien router (`RouterClient`) dengan antarmuka abstrak: `login`, `listBlocked`, `block(mac)`, `unblock(mac)`. Implementasi ZTE terpisah dari antarmuka.
- [ ] T2.4 Penyimpanan kredensial aman dan layar pengaturan router.
- [ ] T2.5 Tombol Blokir/Buka blokir di UI, dengan konfirmasi dan status di daftar.
- [ ] T2.6 Penanganan error: sesi kedaluwarsa, router tidak terjangkau, firmware berbeda.
- [ ] T2.7 Uji dengan perangkat uji: blokir lalu buka blokir, pastikan perangkat sendiri tidak terblokir tanpa sengaja (cegah blokir MAC PC ini).
