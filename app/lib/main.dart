import 'package:path_provider/path_provider.dart';
import 'dart:io';

import 'package:flutter/material.dart';

import 'data/companies.dart';
import 'sync/android_login.dart';
import 'sync/keep_alive.dart';
import 'features/team/team_screens.dart' show TeamGate;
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

/// The companies on this device (docs/11-companies.md); [main] loads them.
Companies companies = Companies.defaults(Directory.systemTemp);

void useCompany(Company c) {
  AppDatabase.bookFileName = c.file;
  AppDatabase.backupFolderName = c.backupFolder;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpOcr();
  SyncKeepAlive.loadModel(); // the phone's model, for its default device name
  AndroidOwnerLogin.setUp(); // cloud login, if this build has it (docs/10); starts no Firebase
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  companies = await Companies.load(dir);
  useCompany(companies.current);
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
  late RiekiStore store = _open();

  /// The company that was open before "Add a company", to go back to.
  String? _before;

  RiekiStore _open() {
    final s = RiekiStore(AppDatabase());
    // The list shows each company by its business name.
    s.addListener(() {
      final n = s.business?.name;
      if (n != null && n.isNotEmpty && identical(s, store)) companies.rename(companies.currentId, n);
    });
    return s;
  }

  /// Closes the open company's book and opens [id]'s (docs/11-companies.md).
  Future<void> switchCompany(String id) async {
    if (id == companies.currentId) return;
    // Devices of the company open now must not reach the other one.
    await sync.server.stop();
    final old = store;
    old.dispose();
    await old.db.close();
    await companies.select(id);
    useCompany(companies.current);
    setState(() => store = _open());
    await sync.attach();
  }

  /// A new, empty company: setup asks for its details.
  Future<void> addCompany() async {
    _before = companies.currentId;
    final c = await companies.add();
    await switchCompany(c.id);
  }

  /// Setup of a new company left before it was finished: back to the one
  /// that was open, and the empty company is forgotten.
  bool get canLeaveSetup => _before != null || companies.list.length > 1;
  Future<void> leaveSetup() async {
    final empty = companies.currentId;
    final back = _before ?? companies.list.firstWhere((c) => c.id != empty).id;
    _before = null;
    if (store.business != null) return;
    await switchCompany(back);
    final dir = await getApplicationSupportDirectory();
    await companies.forgetEmpty(empty, dir);
  }

  /// Wi-Fi sync between this business's devices.
  late final SyncController sync = SyncController(
    store: () => store,
    swapBook: takeBook,
    // Each company's cloud settings sit next to its book (docs/10-cloud.md).
    cloudFile: () async => File('${await AppDatabase.databaseFilePath()}.cloud'),
  );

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
    setState(() => store = _open());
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
    if (mounted) setState(() => store = _open());
  }

  @override
  void dispose() {
    sync.dispose();
    play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RiekiApp(key: ObjectKey(store), store: store);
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
      // With a team (docs/09), nobody uses Rieki without saying who they are.
      child: store.business == null ? const SetupWizard() : const TeamGate(child: AppShell()),
    );
  }
}
