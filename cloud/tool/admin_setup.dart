// Makes the cloud admin's login (tool/cloud_admin_setup.sh runs this on the
// owner's PC): asks the password twice, makes a new authenticator secret,
// writes the two env lines to [out] (only the owner can read it) and a QR
// code to scan with Google / Microsoft Authenticator to [qr] (an SVG).
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:barcode/barcode.dart';
import 'package:rieki_cloud/admin.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: admin_setup.dart <env-out> <qr.svg>');
    exit(2);
  }
  String ask(String what) {
    stdout.write(what);
    stdin.echoMode = false;
    final v = stdin.readLineSync(encoding: utf8) ?? '';
    stdin.echoMode = true;
    stdout.writeln();
    return v;
  }

  final pw = ask('New admin password (12 or more characters): ');
  if (pw.length < 12) {
    stderr.writeln('Too short — use 12 or more characters.');
    exit(1);
  }
  if (ask('Same password again: ') != pw) {
    stderr.writeln('The two passwords differ.');
    exit(1);
  }
  final rnd = Random.secure();
  final secret = base32(Uint8List.fromList(List.generate(20, (_) => rnd.nextInt(256))));
  File(args[0]).writeAsStringSync('RIEKI_ADMIN_PASSWORD_HASH=${AdminAuth.hashPassword(pw)}\nRIEKI_ADMIN_TOTP=$secret\n');
  final uri = 'otpauth://totp/Rieki%20Cloud:admin?secret=$secret&issuer=Rieki%20Cloud&digits=6&period=30';
  File(args[1]).writeAsStringSync(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-20 -20 340 380" width="420"><rect x="-20" y="-20" width="340" height="380" fill="#fff"/>'
    '${Barcode.qrCode().toSvg(uri, width: 300, height: 300, fullSvg: false)}'
    '<text x="150" y="335" font-family="sans-serif" font-size="13" text-anchor="middle">Rieki Cloud admin · scan with your authenticator app</text></svg>',
  );
  stdout.writeln('If the QR will not scan, type this key in the app instead: $secret');
}
