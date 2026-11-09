import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/sync/link.dart';
import 'package:rieki/sync/sync_controller.dart';
import 'package:rieki_core/rieki_core.dart';

// Real Wi-Fi test, phone side (see tool/sync_live_test.sh). Uses its own
// temporary book; the phone's Rieki data is not touched.
const offerText = String.fromEnvironment('OFFER');

Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

class Device {
  final String path;
  late AppDatabase db;
  late RiekiStore store;
  late SyncController ctl;
  Device(this.path);
  Future<void> open() async {
    db = AppDatabase(NativeDatabase(File(path)));
    store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle(20);
    }
  }

  Future<void> start() async {
    await open();
    ctl = SyncController(store: () => store, swapBook: _swap, auto: false);
    await ctl.attach();
  }

  Future<void> _swap(File book, DeviceRow me) async {
    await SyncService.stampDevice(book, me);
    store.dispose();
    await db.close();
    await book.copy(path);
    await book.delete();
    await open();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('phone joins the PC over Wi-Fi, bills, syncs, takes over as main', (tester) async {
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      final offer = PairingOffer.decode(offerText);
      expect(offer, isNotNull, reason: 'pass --dart-define=OFFER=<code from the PC>');
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/live_phone.sqlite');
      if (f.existsSync()) f.deleteSync();
      final phone = Device(f.path);
      await phone.start();

      await phone.ctl.join(offer!, name: 'Test phone', safetyCopy: false);
      await settle(300);
      expect(phone.store.business?.name, 'Live Test Bakers');
      expect(phone.store.device!.seriesCode, 'A');
      final ladoo = phone.store.items.firstWhere((i) => i.name == 'Ladoo').id;
      expect(phone.store.inventory.onHand('$ladoo'), di(50));

      await phone.store.salesSvc.post(
        SaleDraft()
          ..lines.add(SaleLineDraft()
            ..itemId = ladoo
            ..qty = di(3)
            ..unit = 'pcs'
            ..price = di(15)
            ..gstRate = di(5))
          ..paid[PayMode.upi] = di(45),
      );
      await phone.ctl.syncNow();
      await settle(300);
      expect(phone.ctl.lastError, isNull);
      expect(await phone.store.sync.pending(), isEmpty);
      expect(phone.store.inventory.onHand('$ladoo'), di(47));

      await phone.ctl.makeThisMain();
      await settle(500);
      expect(phone.store.device!.role, DeviceRole.main);
      expect(phone.ctl.server.running, isTrue);

      // Keep serving until the PC (now a helper) has sent its bill.
      final fy = financialYear(DateTime.now());
      final end = DateTime.now().add(const Duration(minutes: 5));
      while (!phone.store.sales.any((s) => s.invoiceNo == 'INV/$fy/0001')) {
        if (DateTime.now().isAfter(end)) fail('PC bill did not arrive');
        await settle(250);
      }
      expect(phone.store.inventory.onHand('$ladoo'), di(45));
      await settle(3000); // let the PC finish reading the reply
      phone.ctl.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 12)));
}
