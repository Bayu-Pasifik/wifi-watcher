import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_watcher/core/scanner/arp_parser.dart';

const _english = '''

Interface: 192.168.1.5 --- 0x12
  Internet Address      Physical Address      Type
  192.168.1.1           aa-bb-cc-00-11-22     dynamic
  192.168.1.7           10-20-30-40-50-60     dynamic
  192.168.1.255         ff-ff-ff-ff-ff-ff     static
  224.0.0.22            01-00-5e-00-00-16     static
''';

const _indonesian = '''
Antarmuka: 192.168.1.5 --- 0x12
  Alamat Internet       Alamat Fisik          Jenis
  192.168.1.1           aa-bb-cc-00-11-22     dinamis
  192.168.1.9           de-ad-be-ef-00-01     dinamis
  239.255.255.250       01-00-5e-7f-ff-fa     statis
''';

void main() {
  test('parse keluaran Inggris, buang broadcast dan multicast', () {
    final e = parseArp(_english);
    expect(e.map((x) => x.ip), ['192.168.1.1', '192.168.1.7']);
    expect(e.first.mac, 'AA:BB:CC:00:11:22');
  });

  test('parse keluaran Windows berbahasa Indonesia', () {
    final e = parseArp(_indonesian);
    expect(e.map((x) => x.ip), ['192.168.1.1', '192.168.1.9']);
  });

  test('filter subnet membuang IP interface lain', () {
    final e = parseArp(_english, inSubnet: (ip) => ip == '192.168.1.7');
    expect(e.length, 1);
    expect(e.single.mac, '10:20:30:40:50:60');
  });

  test('normalizeMac', () {
    expect(normalizeMac('aa-bb-cc-dd-ee-ff'), 'AA:BB:CC:DD:EE:FF');
    expect(normalizeMac('aabb.ccdd.eeff'), 'AA:BB:CC:DD:EE:FF');
    expect(normalizeMac('xyz'), isNull);
  });

  test('IP duplikat antar interface hanya diambil sekali', () {
    final e = parseArp('$_english\n$_english');
    expect(e.length, 2);
  });
}
