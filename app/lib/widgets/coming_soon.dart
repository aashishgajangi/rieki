import 'package:flutter/material.dart';

class ComingSoon extends StatelessWidget {
  final String title;
  final String subtitle;
  final String milestone;
  const ComingSoon(this.title, this.subtitle, this.milestone, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.construction_outlined, size: 48, color: t.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: t.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(subtitle, style: t.textTheme.bodyMedium),
          const SizedBox(height: 12),
          Chip(label: Text('Planned in $milestone')),
        ],
      ),
    );
  }
}
