# DESIGN: WiFi Watcher

## 1. Arsitektur
Flutter Windows desktop, tiga lapisan:
- **Presentation**: widget dan state (Riverpod, dikonfirmasi di T0.2).
- **Domain**: model `Device`, `ScanResult`, use case `RunScan`, `MarkKnown`, `BlockDevice`.
- **Data**: `NetworkScanner` (ping, ARP, resolver), `OuiDatabase`, `DeviceRepository` (penyimpanan lokal), `RouterClient` (fase 2), `SecretStore`.

```
lib/
  main.dart
  app/            (tema, routing, DI)
  features/
    devices/      (list, detail, controller)
    settings/
    router/       (fase 2)
  core/
    scanner/      (subnet, ping_sweep, arp_parser, name_resolver)
    oui/
    storage/
    notifications/
    tray/
assets/oui.csv
docs/
```

## 2. Model data
`Device`: `mac` (kunci, huruf besar, format `AA:BB:CC:DD:EE:FF`), `label`, `note`, `vendor`, `hostname`, `lastIp`, `known` (bool), `blocked` (bool), `firstSeen`, `lastSeen`, `online` (turunan dari scan terakhir).

## 3. Alur scan
1. Ambil interface aktif dan subnet.
2. Kirim probe ke setiap host (konkurensi terbatas, timeout pendek) agar tabel ARP terisi.
3. Jalankan `arp -a`, parse baris dinamis pada interface itu, abaikan broadcast dan multicast.
4. Resolusi nama secara paralel dengan timeout.
5. Gabungkan dengan penyimpanan: MAC baru memicu event "asing", MAC yang tidak muncul beberapa scan berturut-turut ditandai offline.
6. Perbarui UI dan kirim notifikasi bila perlu.

## 4. Alur blokir (fase 2)
UI memanggil `BlockDevice(mac)`, yang memeriksa bahwa MAC bukan milik PC ini, memanggil `RouterClient.block`, lalu memperbarui status. `RouterClient` menangani login, token, dan sesi kedaluwarsa dengan login ulang otomatis.

## 5. Layar
1. **Daftar perangkat** (utama): header dengan ringkasan ("7 online, 1 asing"), tombol *Scan sekarang*, kolom pencarian, filter (Semua / Online / Asing / Diblokir). Tabel: status titik, label atau hostname, IP, MAC, vendor, terakhir terlihat. Baris perangkat asing diberi aksen warna dan lencana "Baru".
2. **Detail perangkat**: panel samping. Edit label dan catatan, saklar "Dikenal", riwayat pertama/terakhir terlihat, tombol Blokir (fase 2).
3. **Pengaturan**: interval scan, jalan saat Windows start, notifikasi on/off, ekspor/impor data, bagian router (fase 2).
4. **Tray menu**: Buka, Scan sekarang, Jeda pemantauan, Keluar.
5. **Notifikasi**: "Perangkat baru: Samsung (AA:BB:...)" dengan aksi *Tandai dikenal* dan *Buka*.

## 6. Gaya visual
- Material 3, tema terang dan gelap mengikuti Windows.
- Warna utama sky blue; merah/oranye hanya untuk perangkat asing dan blokir.
- Tata letak padat tapi bernapas; tabel dengan tinggi baris 48px; font sistem (Segoe UI).
- Keadaan kosong, memuat, dan error dirancang untuk setiap layar (misal "Tidak ada koneksi ke jaringan").

## 7. Keputusan teknis yang dikunci di T0.2
Paket UI/tray/notifikasi, penyimpanan (JSON ringan atau SQLite), state management, dan cara membaca `arp -a` versus memanggil API Windows (`GetIpNetTable` lewat FFI) jika parsing teks terbukti rapuh karena bahasa Windows.
