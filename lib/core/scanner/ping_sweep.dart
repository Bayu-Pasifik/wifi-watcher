import 'dart:async';
import 'dart:io';

import 'arp_parser.dart';
import 'subnet.dart';

/// Memancing tabel ARP Windows dengan mengirim datagram UDP kecil ke setiap
/// host. Balasan tidak diperlukan: Windows melakukan ARP request lebih dulu,
/// sehingga perangkat yang hidup masuk ke tabel ARP walau memblokir ping.
Future<void> probeHosts(
  List<String> hosts, {
  Duration settle = const Duration(milliseconds: 2500),
}) async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  try {
    for (final ip in hosts) {
      socket.send(const [0], InternetAddress(ip), 9);
    }
    await Future<void>.delayed(settle);
  } finally {
    socket.close();
  }
}

Future<String> _readArpTable() async {
  final r = await Process.run('arp', ['-a']);
  return r.stdout as String;
}

/// Memindai [subnet] dan mengembalikan perangkat yang terlihat di tabel ARP.
Future<List<ArpEntry>> scanSubnet(SubnetInfo subnet) async {
  final hosts = subnet.hosts();
  final allowed = {...hosts, subnet.localIp};
  await probeHosts(hosts);
  final entries = parseArp(await _readArpTable(), inSubnet: allowed.contains);
  // Ulangi sekali untuk perangkat yang lambat membalas ARP.
  await probeHosts(
    hosts.where((h) => !entries.any((e) => e.ip == h)).toList(),
    settle: const Duration(milliseconds: 1500),
  );
  return parseArp(await _readArpTable(), inSubnet: allowed.contains);
}
