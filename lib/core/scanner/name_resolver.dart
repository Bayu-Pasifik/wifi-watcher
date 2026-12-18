import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'name_protocols.dart';

enum NameSource { mdns, netbios, dns }

class ResolvedName {
  const ResolvedName(this.name, this.source);

  final String name;
  final NameSource source;

  @override
  String toString() => '$name (${source.name})';
}

const _timeout = Duration(seconds: 2);

/// Kirim satu datagram UDP ke [ip]:[port] dan tunggu balasan dari host itu.
Future<String?> _udpQuery(
  String ip,
  int port,
  Uint8List query,
  String? Function(Uint8List) parse,
) async {
  RawDatagramSocket? socket;
  final done = Completer<String?>();
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final sub = socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final dg = socket!.receive();
      if (dg == null || dg.address.address != ip || done.isCompleted) return;
      final name = parse(dg.data);
      if (name != null) done.complete(name);
    });
    socket.send(query, InternetAddress(ip), port);
    final result = await done.future.timeout(_timeout, onTimeout: () => null);
    await sub.cancel();
    return result;
  } catch (_) {
    return null;
  } finally {
    socket?.close();
  }
}

Future<String?> _reverseDns(String ip) async {
  try {
    final host = (await InternetAddress(ip).reverse().timeout(_timeout)).host;
    if (host == ip) return null;
    // "android-abc.lan" -> "android-abc"
    final first = host.split('.').first;
    return first.isEmpty || first == ip.split('.').first ? null : first;
  } catch (_) {
    return null;
  }
}

/// Mencari nama perangkat. Prioritas: mDNS, NetBIOS, reverse DNS.
Future<ResolvedName?> resolveName(String ip) async {
  final results = await Future.wait([
    _udpQuery(ip, 5353, buildMdnsPtrQuery(ip), parseMdnsPtrResponse),
    _udpQuery(ip, 137, buildNbstatQuery(), parseNbstatResponse),
    _reverseDns(ip),
  ]);
  const order = [NameSource.mdns, NameSource.netbios, NameSource.dns];
  for (var i = 0; i < results.length; i++) {
    final name = results[i];
    if (name != null && name.isNotEmpty) return ResolvedName(name, order[i]);
  }
  return null;
}

/// Resolusi banyak IP dengan batas konkurensi.
Future<Map<String, ResolvedName>> resolveNames(
  Iterable<String> ips, {
  int concurrency = 16,
}) async {
  final queue = ips.toList();
  final out = <String, ResolvedName>{};
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final ip = queue.removeLast();
      final r = await resolveName(ip);
      if (r != null) out[ip] = r;
    }
  }

  await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
  return out;
}
