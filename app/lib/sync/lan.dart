import 'dart:io';
import 'dart:typed_data';

/// Rieki talks only to devices on the same local network
/// (docs/06-strategy.md, "Wi-Fi sync and the internet permission"):
/// private IPv4 ranges, link-local, and the device itself. Never a public
/// address, never a name lookup (DNS).
bool isLocalAddress(InternetAddress a) {
  final b = a.rawAddress;
  if (a.type == InternetAddressType.IPv4) {
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168) ||
        (b[0] == 169 && b[1] == 254) ||
        b[0] == 127;
  }
  if (a.type == InternetAddressType.IPv6) {
    if (a.isLoopback) return true;
    if ((b[0] & 0xfe) == 0xfc) return true; // fc00::/7 unique local
    if (b[0] == 0xfe && (b[1] & 0xc0) == 0x80) return true; // fe80::/10 link-local
    final mapped = b.sublist(0, 10).every((x) => x == 0) && b[10] == 0xff && b[11] == 0xff;
    if (mapped) return isLocalAddress(InternetAddress.fromRawAddress(Uint8List.fromList(b.sublist(12))));
  }
  return false;
}

/// "192.168.1.5:47321" → address and port, only if the host is a literal
/// local IP. Anything else (a name, a public address) is refused.
(InternetAddress, int)? parseLocal(String hostPort) {
  final i = hostPort.lastIndexOf(':');
  if (i <= 0) return null;
  final host = hostPort.substring(0, i).replaceAll('[', '').replaceAll(']', '');
  final port = int.tryParse(hostPort.substring(i + 1));
  final ip = InternetAddress.tryParse(host);
  if (ip == null || port == null || port <= 0 || port > 65535 || !isLocalAddress(ip)) return null;
  return (ip, port);
}

/// This device's addresses on the local network, best first (Wi-Fi style
/// 192.168.x before others).
Future<List<InternetAddress>> localAddresses() async {
  final all = [
    for (final n in await NetworkInterface.list(type: InternetAddressType.IPv4))
      for (final a in n.addresses)
        if (!a.isLoopback && isLocalAddress(a)) a,
  ];
  int rank(InternetAddress a) => a.rawAddress[0] == 192 ? 0 : (a.rawAddress[0] == 10 ? 1 : 2);
  return all..sort((a, b) => rank(a).compareTo(rank(b)));
}
