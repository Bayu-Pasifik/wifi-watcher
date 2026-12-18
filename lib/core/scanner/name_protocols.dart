import 'dart:convert';
import 'dart:typed_data';

// Pembentuk dan parser paket untuk NetBIOS (NBSTAT) dan mDNS (PTR).
// Murni fungsi tanpa I/O supaya mudah diuji.

/// Query NBSTAT NetBIOS (UDP 137): "tanyakan semua nama milik host ini".
Uint8List buildNbstatQuery({int id = 0x1234}) {
  final b = BytesBuilder()
    ..add([id >> 8, id & 255, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
  // Nama "*" + 15 byte nol, disandikan nibble demi nibble ke 'A'..'P'.
  final raw = [0x2A, ...List.filled(15, 0)];
  final encoded = [
    for (final byte in raw) ...[0x41 + (byte >> 4), 0x41 + (byte & 15)],
  ];
  b
    ..addByte(32)
    ..add(encoded)
    ..addByte(0)
    ..add([0x00, 0x21, 0x00, 0x01]); // type NBSTAT, class IN
  return b.toBytes();
}

/// Mengambil nama komputer (suffix 0x00, bukan grup) dari balasan NBSTAT.
String? parseNbstatResponse(Uint8List d) {
  try {
    if (d.length < 12) return null;
    final qd = (d[4] << 8) | d[5];
    final an = (d[6] << 8) | d[7];
    if (an == 0) return null;
    var o = 12;
    for (var i = 0; i < qd; i++) {
      o = readName(d, o).next + 4;
    }
    o = readName(d, o).next + 10; // nama, type, class, ttl, rdlength
    if (o >= d.length) return null;
    final count = d[o++];
    for (var i = 0; i < count; i++) {
      if (o + 18 > d.length) return null;
      final name = ascii.decode(d.sublist(o, o + 15), allowInvalid: true).trim();
      final suffix = d[o + 15];
      final flags = (d[o + 16] << 8) | d[o + 17];
      o += 18;
      final isGroup = flags & 0x8000 != 0;
      if (suffix == 0 && !isGroup && name.isNotEmpty) return name;
    }
  } catch (_) {}
  return null;
}

/// Query mDNS PTR untuk alamat [ip] (unicast, bit QU menyala).
Uint8List buildMdnsPtrQuery(String ip) {
  final name = '${ip.split('.').reversed.join('.')}.in-addr.arpa';
  final b = BytesBuilder()..add([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
  for (final label in name.split('.')) {
    b
      ..addByte(label.length)
      ..add(ascii.encode(label));
  }
  b
    ..addByte(0)
    ..add([0x00, 0x0C, 0x80, 0x01]); // PTR, class IN + QU
  return b.toBytes();
}

/// Mengambil nama host dari record PTR di balasan mDNS (tanpa akhiran `.local`).
String? parseMdnsPtrResponse(Uint8List d) {
  try {
    if (d.length < 12) return null;
    final qd = (d[4] << 8) | d[5];
    final records = ((d[6] << 8) | d[7]) +
        ((d[8] << 8) | d[9]) +
        ((d[10] << 8) | d[11]);
    var o = 12;
    for (var i = 0; i < qd; i++) {
      o = readName(d, o).next + 4;
    }
    for (var i = 0; i < records; i++) {
      o = readName(d, o).next;
      final type = (d[o] << 8) | d[o + 1];
      final rdLength = (d[o + 8] << 8) | d[o + 9];
      o += 10;
      if (type == 12) {
        final name = readName(d, o).name;
        return name.replaceFirst(RegExp(r'\.local\.?$', caseSensitive: false), '');
      }
      o += rdLength;
    }
  } catch (_) {}
  return null;
}

/// Membaca nama DNS di posisi [offset], termasuk kompresi pointer.
({String name, int next}) readName(Uint8List d, int offset) {
  final labels = <String>[];
  var o = offset;
  var next = -1;
  var hops = 0;
  while (true) {
    if (o >= d.length || hops > 20) throw const FormatException('nama rusak');
    final len = d[o];
    if (len == 0) {
      if (next < 0) next = o + 1;
      break;
    }
    if (len & 0xC0 == 0xC0) {
      if (next < 0) next = o + 2;
      o = ((len & 0x3F) << 8) | d[o + 1];
      hops++;
      continue;
    }
    labels.add(utf8.decode(d.sublist(o + 1, o + 1 + len), allowMalformed: true));
    o += len + 1;
  }
  return (name: labels.join('.'), next: next);
}
