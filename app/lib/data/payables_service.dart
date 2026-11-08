import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';

/// What the business owes suppliers (docs R16).
class PayablesService {
  final AppDatabase db;
  final RiekiStore store;
  PayablesService(this.db, this.store);

  /// Opening due + bills − payments − returns adjusted against future bills.
  Rational outstanding(int supplierId) {
    final s = store.suppliers.where((x) => x.id == supplierId).firstOrNull;
    final bills = sumOf(
      store.purchaseBills.where((b) => b.supplierId == supplierId && !b.reversed).map((b) => b.payable),
    );
    final paid = sumOf(
      store.supplierPayments.where((p) => p.supplierId == supplierId && !p.cancelled).map((p) => p.amount),
    );
    final adjusted = sumOf(
      store.debitNotes.where((n) => n.supplierId == supplierId && n.settlement == 'adjust').map((n) => n.total),
    );
    return (s?.openingDue ?? zero) + bills - paid - adjusted;
  }

  Rational paidOnBill(int billId) =>
      sumOf(store.supplierPayments.where((p) => p.billId == billId && !p.cancelled).map((p) => p.amount));

  Rational get totalOwed => sumOf(store.suppliers.map((s) => maxR(outstanding(s.id), zero)));

  Future<int> pay(int supplierId, Rational amount, PayMode mode, {String note = '', DateTime? date, int? billId}) {
    if (amount <= zero) throw ArgumentError('Amount must be above zero');
    return db
        .into(db.supplierPayments)
        .insert(
          SupplierPaymentsCompanion.insert(
            date: date ?? DateTime.now(),
            supplierId: Value(supplierId),
            billId: Value(billId),
            amount: amount,
            mode: mode,
            note: Value(note),
          ),
        );
  }

  /// Payments are never deleted — a mistaken one is marked cancelled.
  Future<void> cancelPayment(int paymentId) => (db.update(
    db.supplierPayments,
  )..where((p) => p.id.equals(paymentId))).write(const SupplierPaymentsCompanion(cancelled: Value(true)));
}
