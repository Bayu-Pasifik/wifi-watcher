import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_watcher/core/scanner/name_protocols.dart';

void main() {
  test('query NBSTAT berbentuk benar', () {
    final q = buildNbstatQuery();
    expect(q.length, 50);
    expect(q[12], 32);
    expect(ascii.decode(q.sublist(13, 15)), 'CK'); // "*" disandikan
    expect(ascii.decode(q.sublist(15, 45)), 'A' * 30);
    expect(q.sublist(46), [0x00, 0x21, 0x00, 0x01]);
  });

  test('parse balasan NBSTAT: ambil nama unik, lewati grup', () {
    Uint8List entry(String n, int suffix, int flags) => Uint8List.fromList([
          ...ascii.encode(n.padRight(15)),
          suffix,
          flags >> 8,
          flags & 255,
        ]);
    final b = BytesBuilder()
      ..add([0x12, 0x34, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 0]) // header, 1 answer
      ..addByte(32) // nama jawaban penuh seperti balasan Windows asli
      ..add(ascii.encode('CK${'A' * 30}'))
      ..addByte(0)
      ..add([0, 0x21, 0, 1, 0, 0, 0, 0, 0, 0]) // type, class, ttl, rdlength
      ..addByte(3)
      ..add(entry('WORKGROUP', 0x00, 0x8400)) // grup
      ..add(entry('DESKTOP-ABC', 0x00, 0x0400)) // unik
      ..add(entry('DESKTOP-ABC', 0x20, 0x0400));
    expect(parseNbstatResponse(b.toBytes()), 'DESKTOP-ABC');
  });

  test('query mDNS memuat nama in-addr.arpa terbalik', () {
    final q = buildMdnsPtrQuery('192.168.1.7');
    expect(readName(q, 12).name, '7.1.168.192.in-addr.arpa');
    expect(q.sublist(q.length - 4), [0x00, 0x0C, 0x80, 0x01]);
  });

  test('parse balasan mDNS PTR', () {
    final b = BytesBuilder()..add([0, 0, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 0]);
    for (final l in '7.1.168.192.in-addr.arpa'.split('.')) {
      b
        ..addByte(l.length)
        ..add(ascii.encode(l));
    }
    b
      ..addByte(0)
      ..add([0, 12, 0, 1, 0, 0, 0, 120]);
    final rdata = BytesBuilder();
    for (final l in 'Bayus-iPhone.local'.split('.')) {
      rdata
        ..addByte(l.length)
        ..add(ascii.encode(l));
    }
    rdata.addByte(0);
    b
      ..add([0, rdata.length])
      ..add(rdata.toBytes());
    expect(parseMdnsPtrResponse(b.toBytes()), 'Bayus-iPhone');
  });

  test('paket rusak tidak melempar exception', () {
    expect(parseNbstatResponse(Uint8List.fromList([1, 2, 3])), isNull);
    expect(parseMdnsPtrResponse(Uint8List.fromList([0, 0, 0, 0, 0, 1])), isNull);
  });
}
