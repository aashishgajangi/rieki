import 'dart:io';

import 'package:flutter/material.dart';

import 'import/ocr.dart';

import 'data/backup_service.dart';
import 'data/sync_service.dart';
import 'sync/sync_controller.dart';
import 'pro/play_billing.dart';
import 'pro/pro_service.dart';
import 'data/db.dart';
import 'data/store.dart';
import 'features/setup/setup_wizard.dart';
import 'shell.dart';
import 'theme.dart';
import 'tour/tour.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setUpOcr();
  runApp(const AppHost());
}

/// Owns the database; can swap it after a restore without restarting the app.
class AppHost extends StatefulWidget {
  const AppHost({super.key});

  static AppHostState? of(BuildContext context) => context.findAncestorStateOfType<AppHostState>();

  @override
  State<AppHost> createState() => AppHostState();
}

class AppHostState extends State<AppHost> {
  RiekiStore store = RiekiStore(AppDatabase());

  /// Wi-Fi sync between this business's devices.
  late final SyncController sync = SyncController(store: () => store, swapBook: takeBook);

  /// The guided example (lib/tour): its own practice book while it runs.
  /// Sync, Pro and backups stay on the real book ([store]).
  final tour = TourController();
  RiekiStore? practice;

  Future<void> startPractice(TourKind kind) async {
    await endPractice();
    final path = await AppDatabase.practiceFilePath();
    _deleteBook(path);
    final p = RiekiStore(AppDatabase.practice());
    for (var i = 0; i < 100 && !p.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    await seedBusiness(p, kind);
    for (var i = 0; i < 100 && p.business == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    tour.begin(kind);
    if (mounted) setState(() => practice = p);
  }

  /// Back to the real book; the practice book is deleted.
  Future<void> endPractice() async {
    final p = practice;
    tour.end();
    if (p == null) return;
    setState(() => practice = null);
    p.dispose();
    await p.db.close();
    _deleteBook(await AppDatabase.practiceFilePath());
  }

  static void _deleteBook(String path) {
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final f = File('$path$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// Rieki Pro through Google Play (Android).
  late final PlayBilling play = PlayBilling(() => store);

  @override
  void initState() {
    super.initState();
    sync.attach();
    play.start();
    Future<void>.delayed(const Duration(seconds: 3), () async {
      try {
        await ProService(store).touch();
      } catch (_) {}
    });
    // Daily automatic copy on the device (keeps 7). Never blocks the UI.
    Future<void>.delayed(const Duration(seconds: 5), () async {
      try {
        await BackupService(store.db).autoBackupIfDue();
      } catch (_) {}
    });
  }

  /// Safety copy → close → replace the database file → reopen.
  Future<void> restoreFrom(File backup) async {
    final old = store;
    await BackupService(old.db).safetyCopy();
    final me = old.device;
    old.dispose();
    await old.db.close();
    // The restored book keeps this device's own identity (id, role, series).
    var file = backup;
    if (me != null) {
      file = await backup.copy('${Directory.systemTemp.path}/rieki-restore-${DateTime.now().millisecondsSinceEpoch}.rieki');
      await SyncService.stampDevice(file, me, forHelper: false);
    }
    await BackupService.replaceDatabaseFile(file);
    setState(() => store = RiekiStore(AppDatabase()));
    await sync.attach();
  }

  /// Sync: replace the open book with [book] (the main device's), keeping
  /// this device's identity [me]. No safety copy — the main holds the book.
  Future<void> takeBook(File book, DeviceRow me) async {
    await SyncService.stampDevice(book, me);
    final old = store;
    old.dispose();
    await old.db.close();
    await BackupService.replaceDatabaseFile(book);
    await book.delete();
    if (mounted) setState(() => store = RiekiStore(AppDatabase()));
  }

  @override
  void dispose() {
    sync.dispose();
    play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TourScope(
    tour: tour,
    child: RiekiApp(key: ObjectKey(practice ?? store), store: practice ?? store),
  );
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
