/// Satu entri tabel ARP.
class ArpEntry {
  const ArpEntry(this.ip, this.mac);

  final String ip;

  /// Format `AA:BB:CC:DD:EE:FF`.
  final String mac;

  @override
  String toString() => '$ip $mac';
}

/// Normalisasi MAC (`aa-bb-cc-dd-ee-ff`, `aabb.ccdd.eeff`, dll) menjadi `AA:BB:CC:DD:EE:FF`.
/// Mengembalikan null kalau bukan MAC 48-bit yang valid.
String? normalizeMac(String raw) {
  final hex = raw.replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toUpperCase();
  if (hex.length != 12) return null;
  return [for (var i = 0; i < 12; i += 2) hex.substring(i, i + 2)].join(':');
}

/// True untuk broadcast dan multicast (bit paling bawah byte pertama = 1).
bool isGroupMac(String mac) {
  final first = int.parse(mac.substring(0, 2), radix: 16);
  return first & 1 == 1;
}

final _arpLine = RegExp(
  r'^\s*(\d{1,3}(?:\.\d{1,3}){3})\s+([0-9a-fA-F]{2}(?:-[0-9a-fA-F]{2}){5})\b',
);

/// Mem-parse keluaran `arp -a`.
///
/// Parser tidak membaca kolom tipe ("dynamic", "dinamis", ...) karena
/// tergantung bahasa Windows. Entri difilter berdasarkan [inSubnet] dan
/// broadcast/multicast dibuang.
List<ArpEntry> parseArp(String output, {bool Function(String ip)? inSubnet}) {
  final seen = <String>{};
  final result = <ArpEntry>[];
  for (final line in output.split(RegExp(r'\r?\n'))) {
    final m = _arpLine.firstMatch(line);
    if (m == null) continue;
    final ip = m.group(1)!;
    final mac = normalizeMac(m.group(2)!);
    if (mac == null || isGroupMac(mac)) continue;
    if (inSubnet != null && !inSubnet(ip)) continue;
    if (seen.add(ip)) result.add(ArpEntry(ip, mac));
  }
  return result;
}
