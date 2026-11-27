import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../main.dart' show AppHost, companies;
import '../../pro/pro_screen.dart' show needPro;

/// Settings → Companies (docs/11-companies.md): each company is its own
/// book. Adding one needs Rieki Pro on the company open now.
class CompaniesScreen extends StatelessWidget {
  const CompaniesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Companies')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Each company has its own book: GSTIN, bill series, items, stock, customers, team, devices and backups. '
            'Nothing is shared between them. Each company has its own Rieki Pro.',
            style: t.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          for (final c in companies.list)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(child: Text((c.name.isEmpty ? '?' : c.name).characters.first.toUpperCase())),
                title: Text(c.name.isEmpty ? 'New company' : c.name),
                subtitle: Text(c.id == companies.currentId ? 'Open now' : 'Tap to switch'),
                trailing: c.id == companies.currentId ? Icon(Icons.check_circle, color: t.colorScheme.primary) : const Icon(Icons.chevron_right),
                onTap: c.id == companies.currentId
                    ? null
                    : () async {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        await AppHost.of(context)?.switchCompany(c.id);
                      },
              ),
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () async {
              if (!await needPro(context, 'A second company needs Rieki Pro (each company has its own).')) return;
              if (!context.mounted) return;
              final host = AppHost.of(context);
              Navigator.of(context).popUntil((r) => r.isFirst);
              await host?.addCompany();
            },
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Add a company'),
          ),
          if (!store.pro.isPro) ...[
            const SizedBox(height: 8),
            Text('Free includes one company. Rieki Pro adds more.', style: t.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Home: "Company ▾" to switch, when there is more than one.
class CompanySwitcher extends StatelessWidget {
  const CompanySwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    if (companies.list.length < 2) return const SizedBox.shrink();
    final current = companies.current;
    return ActionChip(
      avatar: const Icon(Icons.swap_horiz, size: 18),
      label: Text('${current.name.isEmpty ? 'New company' : current.name} ▾'),
      onPressed: () async {
        final id = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final x in companies.list)
                  ListTile(
                    leading: Icon(x.id == companies.currentId ? Icons.check_circle : Icons.business_outlined),
                    title: Text(x.name.isEmpty ? 'New company' : x.name),
                    onTap: () => Navigator.pop(c, x.id),
                  ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Manage companies'),
                  onTap: () => Navigator.pop(c, '#manage'),
                ),
              ],
            ),
          ),
        );
        if (id == null || !context.mounted) return;
        if (id == '#manage') {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CompaniesScreen()));
        } else {
          await AppHost.of(context)?.switchCompany(id);
        }
      },
    );
  }
}
