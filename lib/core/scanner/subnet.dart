import 'dart:io';

/// Jaringan IPv4 lokal yang akan dipindai.
class SubnetInfo {
  const SubnetInfo({
    required this.interfaceName,
    required this.localIp,
    required this.prefixLength,
  });

  final String interfaceName;
  final String localIp;
  final int prefixLength;

  static int _toInt(String ip) {
    final p = ip.split('.').map(int.parse).toList();
    return (p[0] << 24) | (p[1] << 16) | (p[2] << 8) | p[3];
  }

  static String _fromInt(int v) =>
      '${(v >> 24) & 255}.${(v >> 16) & 255}.${(v >> 8) & 255}.${v & 255}';

  int get _mask =>
      prefixLength == 0 ? 0 : (0xFFFFFFFF << (32 - prefixLength)) & 0xFFFFFFFF;

  String get networkAddress => _fromInt(_toInt(localIp) & _mask);

  String get cidr => '$networkAddress/$prefixLength';

  /// Semua alamat host (tanpa alamat jaringan dan broadcast, tanpa IP sendiri).
  List<String> hosts() {
    final network = _toInt(localIp) & _mask;
    final broadcast = network | (~_mask & 0xFFFFFFFF);
    final self = _toInt(localIp);
    return [
      for (var a = network + 1; a < broadcast; a++)
        if (a != self) _fromInt(a),
    ];
  }

  @override
  String toString() => '$interfaceName $localIp ($cidr)';
}

/// Alamat privat RFC 1918 (bukan link-local 169.254.x.x).
bool isPrivateIpv4(String ip) {
  final p = ip.split('.').map(int.parse).toList();
  return p[0] == 10 ||
      (p[0] == 172 && p[1] >= 16 && p[1] <= 31) ||
      (p[0] == 192 && p[1] == 168);
}

/// Memilih alamat lokal terbaik dari daftar (nama interface, IP).
/// Interface virtual (VPN, Hyper-V, WSL, VirtualBox, Docker) diberi prioritas rendah.
({String name, String ip})? pickBestInterface(
  Iterable<({String name, String ip})> candidates,
) {
  const virtualHints = [
    'vethernet',
    'virtual',
    'vmware',
    'vbox',
    'wsl',
    'docker',
    'hyper-v',
    'loopback',
    'tailscale',
    'zerotier',
    'vpn',
  ];
  int score(({String name, String ip}) c) {
    final n = c.name.toLowerCase();
    var s = 0;
    if (virtualHints.any(n.contains)) s -= 10;
    if (n.contains('wi-fi') || n.contains('wlan') || n.contains('wireless')) {
      s += 2;
    }
    if (n.contains('ethernet')) s += 1;
    return s;
  }

  final list = candidates.where((c) => isPrivateIpv4(c.ip)).toList();
  if (list.isEmpty) return null;
  list.sort((a, b) => score(b).compareTo(score(a)));
  return list.first;
}

/// Mendeteksi subnet jaringan aktif. Panjang prefix dibaca dari Windows;
/// kalau gagal, dipakai /24.
Future<SubnetInfo?> detectSubnet() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
  );
  final best = pickBestInterface([
    for (final i in interfaces)
      for (final a in i.addresses) (name: i.name, ip: a.address),
  ]);
  if (best == null) return null;
  final prefix = await _readPrefixLength(best.ip) ?? 24;
  // Batasi agar scan tidak meledak di jaringan besar (/22 = 1022 host).
  return SubnetInfo(
    interfaceName: best.name,
    localIp: best.ip,
    prefixLength: prefix < 22 ? 22 : prefix,
  );
}

Future<int?> _readPrefixLength(String ip) async {
  try {
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      "(Get-NetIPAddress -IPAddress '$ip' -AddressFamily IPv4).PrefixLength",
    ]).timeout(const Duration(seconds: 8));
    if (r.exitCode != 0) return null;
    final v = int.tryParse((r.stdout as String).trim());
    return (v != null && v >= 8 && v <= 30) ? v : null;
  } catch (_) {
    return null;
  }
}
