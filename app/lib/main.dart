import 'package:flutter/material.dart';

import 'data/db.dart';
import 'data/store.dart';
import 'features/setup/setup_wizard.dart';
import 'shell.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(RiekiApp(store: RiekiStore(AppDatabase())));
}

class RiekiApp extends StatelessWidget {
  final RiekiStore store;
  const RiekiApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      child: MaterialApp(
        title: 'Rieki — 利益',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (!store.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: store.business == null ? const SetupWizard() : const AppShell(),
    );
  }
}
