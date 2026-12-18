# HANDOVER: WiFi Watcher

Dokumen serah terima agar pekerjaan bisa dilanjutkan di sesi baru. Terakhir diperbarui setelah T1.3 (commit `eef891c`).

## 1. Ringkasan proyek
Aplikasi Flutter (Windows desktop) untuk melihat perangkat yang terhubung ke WiFi rumah, memberi label, memberi notifikasi perangkat asing, dan (fase 2) memblokir lewat router ZTE ZXHN F672Y (Indihome). Spesifikasi lengkap ada di `PRD.md`, `DESIGN.md`, dan `TASKS.md` di folder yang sama.

- Repo: `https://github.com/Bayu-Pasifik/wifi-watcher` (branch `main`, remote `origin`)
- Folder kerja: `D:\Coding\windows\wifi-watcher` (project Flutter ada di akar repo)
- Cara kerja yang disepakati: kerjakan satu task per satu, uji, centang di `docs/TASKS.md`, lalu commit dan push ke `main`.

## 2. Status task
| Task | Status | Catatan |
|------|--------|---------|
| T0.1 `flutter doctor` | Selesai | Flutter 3.50.0, Dart 3.14.0, VS Build Tools 2022, semua hijau |
| T0.2 Pilihan paket | Selesai | Dikunci di `DESIGN.md` bagian 7 |
| T0.3 Scaffold project | Selesai | `flutter create` di dalam repo, struktur folder `lib/` sesuai DESIGN |
| T1.1 Deteksi subnet | Selesai | Diuji: `Wi-Fi 192.168.1.5`, `192.168.1.0/24`, cocok dengan Windows |
| T1.2 Ping sweep + ARP | Selesai | Diuji: 5 perangkat, cocok dengan daftar admin router (dikonfirmasi pengguna) |
| T1.3 Resolver nama | Selesai | Lihat batasan di bagian 5 |
| T1.4 sampai T1.13 | Belum | Berikutnya: **T1.4 database OUI** |
| Fase 2 (T2.x) | Belum | Dimulai dengan uji kelayakan T2.1 |

## 3. Kode yang sudah ada
Semua di `lib/core/scanner/` dengan tes di `test/`.

- `subnet.dart`: `detectSubnet()` memilih interface privat terbaik (Wi-Fi/Ethernet didahulukan, adapter virtual seperti WSL, VMware, VPN diturunkan), membaca panjang prefix lewat `Get-NetIPAddress` (cadangan /24, prefix dibatasi minimal /22). `SubnetInfo.hosts()` menghasilkan daftar host tanpa IP sendiri.
- `arp_parser.dart`: `parseArp()` membaca `arp -a` tanpa bergantung bahasa Windows (kolom tipe tidak dibaca), membuang broadcast dan multicast, mendukung filter subnet. `normalizeMac()` menghasilkan `AA:BB:CC:DD:EE:FF`.
- `ping_sweep.dart`: `scanSubnet()` mengirim datagram UDP kecil ke port 9 di setiap host agar Windows melakukan ARP, menunggu 2,5 detik, membaca tabel ARP, lalu mengulang sekali untuk host yang belum muncul.
- `name_protocols.dart`: builder dan parser paket NBSTAT (NetBIOS) dan mDNS PTR, termasuk kompresi nama DNS. Murni tanpa I/O.
- `name_resolver.dart`: `resolveName()` dan `resolveNames()` menjalankan mDNS, NetBIOS, dan reverse DNS paralel (timeout 2 detik, konkurensi 16). Prioritas hasil: mDNS, NetBIOS, DNS.

`lib/main.dart` masih bawaan `flutter create` (aplikasi counter). Folder `lib/app`, `lib/features/*`, `lib/core/{oui,storage,notifications,tray}`, dan `assets/` baru berisi `.gitkeep`.

## 4. Dependensi terpasang
`flutter_riverpod` (riverpod 3.5.0), `tray_manager` 0.9.2, `window_manager` 0.7.2, `launch_at_startup`, `path_provider`. Belum dipasang: `local_notifier` (atau cadangan `flutter_local_notifications`), `flutter_secure_storage` (fase 2).

Perhatian: `tray_manager` dan `window_manager` versi ini memakai API native baru (`TrayIcon.create()`, `Menu.create()`, `WindowManager.instance.getCurrent()`, `WindowCloseRequestedEvent` dengan `event.request.cancel()`). API lama (`trayManager`, `setPreventClose`, `onWindowClose`) hanya ada lewat `legacy.dart`. Baca README paket atau sumbernya sebelum menulis kode tray dan jendela.

## 5. Temuan dan batasan penting
- **Hasil scan jaringan rumah (referensi uji):** `192.168.1.1` (router ZTE, MAC `14:4D:67:0C:DB:E8`), `.2`, `.3`, `.6`, `.8`, dan PC ini di `192.168.1.5`. PC sendiri tidak muncul di tabel ARP-nya, jadi perlu ditambahkan manual sebagai "PC ini".
- **Resolver nama:** hanya reverse DNS yang terbukti pada perangkat nyata (PC ini terbaca `DESKTOP-HHMLNAV`). Lima perangkat lain tidak membalas NetBIOS maupun mDNS (wajar untuk router, Android, IoT), dan PC ini juga tidak membalas NetBIOS. Parser NBSTAT dan mDNS baru diuji dengan paket buatan sendiri, belum dengan responder sungguhan (iPhone/Mac atau PC Windows lain dengan NetBIOS aktif akan menjadi uji yang baik). Nama perangkat akan banyak bergantung pada vendor OUI (T1.4) dan label buatan pengguna (T1.9).
- **Windows Firewall aktif** di semua profil. Belum diketahui apakah ia memengaruhi balasan UDP ke `dart.exe`. Perlu diperhatikan saat menguji di build rilis.
- **Fase 2 berisiko:** pengguna hanya punya akun sticker (user) di router. Menu MAC filter mungkin tidak tersedia untuk akun itu. T2.1 adalah uji kelayakan sebelum menulis kode blokir. ARP spoofing tidak dipakai.
- **Aturan penting fase 2:** jangan pernah memblokir MAC PC ini (T2.7).

## 6. Cara menjalankan dan menguji
```powershell
cd D:\Coding\windows\wifi-watcher
flutter analyze
flutter test                      # 16 tes pada saat dokumen ini ditulis
flutter build windows --debug     # build lolos di T0.3
flutter run -d windows
```
Untuk mencoba scanner tanpa UI, buat skrip sementara `tool_probe.dart` di akar repo yang memanggil `detectSubnet()`, `scanSubnet()`, dan `resolveNames()`, jalankan dengan `dart run tool_probe.dart`, lalu hapus filenya (jangan di-commit).

## 7. Langkah berikutnya
1. **T1.4**: database OUI. Bundel file OUI sebagai asset di `assets/`, loader dengan indeks, fungsi `vendorOf(mac)`. Perhatikan MAC acak (bit locally administered: byte pertama `& 0x02`) dan tampilkan sebagai "MAC pribadi/acak" alih-alih vendor palsu. Contoh: `AA:DB:BF:B2:CB:90` dan `92:83:07:4E:97:07` di jaringan ini adalah MAC acak.
2. T1.5 sampai T1.7: penyimpanan JSON di `%APPDATA%`, layanan scan berkala dengan diff, dan unit test tambahan.
3. T1.8 sampai T1.12: UI, notifikasi, tray, pengaturan.
4. T1.13: uji end-to-end, lalu mulai fase 2.

## 8. Catatan kerja
- Commit memakai baris `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` di akhir pesan.
- Git di Windows menampilkan peringatan `LF will be replaced by CRLF`; ini tidak berbahaya.
- Jangan commit file sementara (`tool_probe.dart`) maupun folder `build/`.
- `gh` CLI ada di `D:\program\gh\bin\gh.exe` (tidak ada di PATH PowerShell secara default).
