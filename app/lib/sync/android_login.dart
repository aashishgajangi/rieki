import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cloud_login.dart';

/// The owner's cloud login on Android (docs/10-cloud.md): mobile OTP or
/// Google through Firebase (android/…/OwnerLoginChannel.kt). Firebase starts
/// only inside [idToken] and is signed out again once the token is taken.
class AndroidOwnerLogin implements OwnerLogin {
  static const _ch = MethodChannel('rieki/owner_login');

  /// Sets [OwnerLogin.instance] when this build has the Firebase settings.
  static Future<void> setUp() async {
    if (!Platform.isAndroid) return;
    try {
      if (await _ch.invokeMethod<bool>('available') == true) OwnerLogin.instance = AndroidOwnerLogin();
    } catch (_) {
      // No login in this build.
    }
  }

  @override
  Future<String?> idToken(BuildContext context) async {
    try {
      return await showDialog<String>(context: context, barrierDismissible: false, builder: (_) => const _LoginDialog());
    } finally {
      try {
        await _ch.invokeMethod('signOut');
      } catch (_) {}
    }
  }
}

String _why(Object e) {
  if (e is PlatformException) {
    final m = e.message ?? '';
    if (m.contains('network')) return 'No internet connection. Check it and try again.';
    if (m.contains('blocked') || m.contains('too many')) return 'Too many tries. Wait a while, then try again.';
    if (m.contains('format') || m.contains('invalid phone')) return 'That mobile number is not right.';
    return m.isEmpty ? 'Sign-in did not work. Try again.' : m;
  }
  return '$e';
}

enum _Step { choose, phone, code }

class _LoginDialog extends StatefulWidget {
  const _LoginDialog();
  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  final phone = TextEditingController();
  final code = TextEditingController();
  var step = _Step.choose;
  var busy = false;
  String? error;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  String get _number => '+91${phone.text.replaceAll(RegExp(r'\D'), '')}';

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => error = _why(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _done(String? token) {
    if (token != null && token.isNotEmpty && mounted) Navigator.pop(context, token);
  }

  Future<void> _google() => _run(() async => _done(await AndroidOwnerLogin._ch.invokeMethod<String>('google')));

  Future<void> _send({bool again = false}) => _run(() async {
    final digits = phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) throw 'Enter the 10-digit mobile number.';
    final token = await AndroidOwnerLogin._ch.invokeMethod<String>('sendCode', {'phone': _number, 'resend': again});
    if (token != null) return _done(token); // Android confirmed the number itself
    if (mounted) setState(() => step = _Step.code);
  });

  Future<void> _verify() => _run(() async {
    if (code.text.trim().length < 6) throw 'Enter the 6-digit code from the SMS.';
    _done(await AndroidOwnerLogin._ch.invokeMethod<String>('verify', {'code': code.text.trim()}));
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final body = switch (step) {
      _Step.choose => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Your login links the cloud copy to you, so only you can turn it on, remove devices or restore it.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: busy ? null : () => setState(() => step = _Step.phone),
            icon: const Icon(Icons.sms_outlined),
            label: const Text('Mobile number (OTP)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: busy ? null : _google, icon: const Icon(Icons.account_circle_outlined), label: const Text('Google account')),
        ],
      ),
      _Step.phone => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: phone,
            autofocus: true,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91 ', counterText: ''),
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 6),
          Text('We send a 6-digit code by SMS.', style: t.textTheme.bodySmall),
        ],
      ),
      _Step.code => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Code sent to +91 ${phone.text}.'),
          const SizedBox(height: 8),
          TextField(
            controller: code,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: '6-digit code', counterText: ''),
            onSubmitted: (_) => _verify(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: busy ? null : () => _send(again: true), child: const Text('Send the code again')),
          ),
        ],
      ),
    };
    return AlertDialog(
      title: const Text('Sign in for the cloud'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            body,
            if (busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: TextStyle(color: t.colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        if (step == _Step.phone) FilledButton(onPressed: busy ? null : _send, child: const Text('Send code')),
        if (step == _Step.code) FilledButton(onPressed: busy ? null : _verify, child: const Text('Sign in')),
      ],
    );
  }
}
