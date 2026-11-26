import 'num.dart';

/// docs/09-team.md — staff logins (1.5, Rieki Pro): roles, rights, when the
/// owner must approve, the discount limit and PIN rules. Pure rules; the
/// app keeps people, hashes PINs and asks.

/// Stored by name — append new values at the end.
enum Role { owner, manager, cashier, store, delivery }

/// What a person may do. Stored by name — append new values at the end.
enum Right {
  /// Make bills and receive money.
  bill,

  /// Give a discount above the business's limit.
  bigDiscount,

  /// Cancel or edit a bill, take a return.
  changeBills,

  /// See cost, margin and profit.
  seeProfit,

  /// Add or change items and prices.
  editItems,

  /// Purchases, suppliers, supplier payments.
  purchases,

  /// Stock counts, write-offs, production.
  stock,

  /// Reports and accountant export.
  reports,

  /// Settings, team, devices, backup, Pro.
  settings,
}

const roleLabel = {
  Role.owner: 'Owner',
  Role.manager: 'Manager',
  Role.cashier: 'Cashier',
  Role.store: 'Store / production',
  Role.delivery: 'Delivery',
};

const rightLabel = {
  Right.bill: 'Make bills, receive money',
  Right.bigDiscount: 'Discount above the limit',
  Right.changeBills: 'Cancel or edit a bill, take a return',
  Right.seeProfit: 'See cost, margin and profit',
  Right.editItems: 'Add or change items and prices',
  Right.purchases: 'Purchases, suppliers, supplier payments',
  Right.stock: 'Stock counts, write-offs, production',
  Right.reports: 'Reports, accountant export',
  Right.settings: 'Settings, team, devices, backup, Pro',
};

/// What each role starts with (the owner can tick more or fewer per person,
/// except for the owner, who always has everything).
Set<Right> roleRights(Role r) => switch (r) {
      Role.owner => Right.values.toSet(),
      Role.manager => Right.values.toSet()..remove(Right.settings),
      Role.cashier => {Right.bill},
      Role.store => {Right.purchases, Right.stock},
      Role.delivery => {Right.bill},
    };

/// Rights that, when a person lacks them, can be allowed once by the owner
/// or a manager typing their PIN ("Ask the owner") — for someone who bills.
const askableRights = {Right.bigDiscount, Right.changeBills};

enum Access { yes, ask, no }

/// May [role] with [rights] do [right] now?
Access access(Role role, Set<Right> rights, Right right) {
  if (role == Role.owner || rights.contains(right)) return Access.yes;
  if (askableRights.contains(right) && rights.contains(Right.bill)) return Access.ask;
  return Access.no;
}

/// Can this person approve an "Ask the owner" request?
bool canApprove(Role role) => role == Role.owner || role == Role.manager;

/// The discount on a bill (line + bill discounts, against the bill before
/// any discount) is above the business's limit: it needs [Right.bigDiscount].
bool discountAboveLimit({required Rational gross, required Rational discount, required Rational limitPct}) {
  if (discount <= zero || gross <= zero) return false;
  return discount * hundred / gross > limitPct;
}

/// Rights stored as text: "bill,purchases".
String rightsToText(Set<Right> r) => [for (final x in Right.values) if (r.contains(x)) x.name].join(',');

Set<Right> rightsFromText(String s) {
  final byName = {for (final x in Right.values) x.name: x};
  return {
    for (final p in s.split(','))
      if (byName[p.trim()] != null) byName[p.trim()]!,
  };
}

/// Null when [pin] is a usable PIN, else what is wrong with it.
String? pinProblem(String pin) {
  if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) return 'Use 4 to 6 digits';
  if (RegExp(r'^(\d)\1+$').hasMatch(pin)) return 'Not all the same digit';
  if ('0123456789'.contains(pin) || '9876543210'.contains(pin)) return 'Not a simple run like 1234';
  return null;
}

/// Wrong PINs: after [maxTries] in a row, wait [wait] before trying again.
class PinGuard {
  static const maxTries = 5;
  static const wait = Duration(minutes: 1);
  int _wrong = 0;
  DateTime? _until;

  /// How long to wait before the next try (zero: try now).
  Duration waitLeft(DateTime now) {
    final u = _until;
    if (u == null || !now.isBefore(u)) return Duration.zero;
    return u.difference(now);
  }

  void wrong(DateTime now) {
    _wrong++;
    if (_wrong >= maxTries) {
      _wrong = 0;
      _until = now.add(wait);
    }
  }

  void right() {
    _wrong = 0;
    _until = null;
  }
}

/// One entry for the activity view (docs/09 step 5).
enum ActivityKind { bill, returnNote, purchase, payment }

class ActivityEntry {
  /// Staff uid who made it; null = no one logged in (owner alone, or before 1.5).
  final String? by;
  final ActivityKind kind;
  final Rational amount;

  /// Bills: the discount given (line + bill discounts).
  final Rational discount;

  /// Bills: cancelled later; purchases: reversed.
  final bool cancelled;
  ActivityEntry(this.by, this.kind, this.amount, {Rational? discount, this.cancelled = false}) : discount = discount ?? zero;
}

/// What one person did in a period. Cancelled bills count separately and
/// not in the total or the discount.
class PersonActivity {
  final String? by;
  int bills = 0, cancelledBills = 0, returns = 0, purchases = 0, payments = 0;
  Rational billTotal = zero, discount = zero, returnTotal = zero, purchaseTotal = zero, paymentTotal = zero;
  PersonActivity(this.by);

  bool get isEmpty => bills + cancelledBills + returns + purchases + payments == 0;
}

Map<String?, PersonActivity> activityByPerson(Iterable<ActivityEntry> entries) {
  final out = <String?, PersonActivity>{};
  for (final e in entries) {
    final p = out[e.by] ??= PersonActivity(e.by);
    switch (e.kind) {
      case ActivityKind.bill:
        if (e.cancelled) {
          p.cancelledBills++;
        } else {
          p.bills++;
          p.billTotal += e.amount;
          p.discount += e.discount;
        }
      case ActivityKind.returnNote:
        p.returns++;
        p.returnTotal += e.amount;
      case ActivityKind.purchase:
        if (!e.cancelled) {
          p.purchases++;
          p.purchaseTotal += e.amount;
        }
      case ActivityKind.payment:
        if (!e.cancelled) {
          p.payments++;
          p.paymentTotal += e.amount;
        }
    }
  }
  return out;
}
