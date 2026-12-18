import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_watcher/core/scanner/subnet.dart';

void main() {
  group('SubnetInfo', () {
    test('/24 menghasilkan 253 host tanpa IP sendiri', () {
      const s = SubnetInfo(
          interfaceName: 'Wi-Fi', localIp: '192.168.1.10', prefixLength: 24);
      final hosts = s.hosts();
      expect(s.cidr, '192.168.1.0/24');
      expect(hosts.length, 253);
      expect(hosts.first, '192.168.1.1');
      expect(hosts.last, '192.168.1.254');
      expect(hosts.contains('192.168.1.10'), isFalse);
    });

    test('/22 menghasilkan 1021 host', () {
      const s = SubnetInfo(
          interfaceName: 'Ethernet', localIp: '10.0.5.9', prefixLength: 22);
      expect(s.cidr, '10.0.4.0/22');
      expect(s.hosts().length, 1021);
    });
  });

  group('pickBestInterface', () {
    test('memilih Wi-Fi dibanding adapter virtual', () {
      final r = pickBestInterface([
        (name: 'vEthernet (WSL)', ip: '172.20.0.1'),
        (name: 'Wi-Fi', ip: '192.168.1.7'),
      ]);
      expect(r?.ip, '192.168.1.7');
    });

    test('mengabaikan link-local dan IP publik', () {
      expect(
        pickBestInterface([
          (name: 'Ethernet', ip: '169.254.3.4'),
          (name: 'Ethernet 2', ip: '8.8.8.8'),
        ]),
        isNull,
      );
    });
  });

  test('isPrivateIpv4', () {
    expect(isPrivateIpv4('172.16.0.1'), isTrue);
    expect(isPrivateIpv4('172.32.0.1'), isFalse);
    expect(isPrivateIpv4('192.168.100.1'), isTrue);
  });
}
