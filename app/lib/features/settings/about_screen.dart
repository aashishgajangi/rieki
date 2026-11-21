import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/store.dart';
import '../../theme.dart';
import '../../version.dart';
import '../../pro/pro_screen.dart';

/// Opens [url] in the browser — only when the person taps it. Rieki itself
/// never connects to the internet.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: url));
    messenger.showSnackBar(SnackBar(content: Text('Copied $url — open it in your browser')));
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final store = AppScope.of(context);
    final pro = store.pro;
    final platform = Platform.isAndroid ? 'Android' : (Platform.isWindows ? 'Windows' : (Platform.isLinux ? 'Linux' : Platform.operatingSystem));
    Widget link(IconData icon, String title, String subtitle, String url) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: () => openLink(context, url),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('About Rieki')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/icon.png', width: 88, height: 88)),
                const SizedBox(height: 12),
                Text('Rieki', style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text('利益 — "profit"', style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 10),
                SelectableText('Version $appVersion (build $appBuild) · $platform', style: t.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  pro.isPro ? 'Rieki Pro' : 'Free plan',
                  style: t.textTheme.bodyMedium?.copyWith(color: pro.isPro ? RiekiColors.profit : null, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Text(
                  'Costing, purchases, stock, production and GST billing for small makers, shops and traders. '
                  'Works offline — your data stays on your own devices.',
                  textAlign: TextAlign.center,
                  style: t.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                link(Icons.public, 'rieki.app', 'Website · downloads · pricing', 'https://rieki.app'),
                const Divider(height: 1),
                link(Icons.business_outlined, 'Made by Gajangi Technologies', 'gajangi.com', 'https://www.gajangi.com'),
                const Divider(height: 1),
                link(Icons.mail_outline, 'Help & support', 'support@rieki.app', 'mailto:support@rieki.app?subject=Rieki%20$appVersion'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                link(Icons.privacy_tip_outlined, 'Privacy policy', 'No account, no ads, no tracking', 'https://rieki.app/privacy'),
                const Divider(height: 1),
                link(Icons.description_outlined, 'Terms of use', 'rieki.app/terms', 'https://rieki.app/terms'),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Rieki Pro'),
                  subtitle: Text(pro.isPro ? 'Your plan' : 'More devices, unlimited bill reading, accountant exports'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showPro(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.code),
                  title: const Text('Open-source licences'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Rieki',
                    applicationVersion: '$appVersion ($appBuild)',
                    applicationLegalese: '© Gajangi Technologies',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '© ${DateTime.now().year} Gajangi Technologies. Made in India.',
            textAlign: TextAlign.center,
            style: t.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
