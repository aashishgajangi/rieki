/// Rieki Pro: who gets what, decided offline (docs/06-strategy.md,
/// "Pro contents" and "How Pro is sold and controlled").
///
/// Free: everything on one device, a few bill reads a month, basic exports.
/// Pro: up to [proDevices] devices with Wi-Fi sync, unlimited bill reading,
/// accountant exports. Data is never locked when Pro ends.
library;

const freeDevices = 1;
const proDevices = 3;
const freeBillReadsPerMonth = 10;

/// Reminder before Pro ends, and the grace after it.
const remindBefore = Duration(days: 30);
const grace = Duration(days: 15);

/// A Google Play subscription is re-confirmed whenever Rieki can ask the Play
/// Store app; without that, a confirmation counts for this long.
const playConfirmationValid = Duration(days: 35);

enum ProPlan { free, pro, grace }

class ProStatus {
  final ProPlan plan;

  /// When Pro (or the grace) ends; null on Free.
  final DateTime? until;

  /// How many devices may sync.
  final int devices;

  /// 'play', 'licence' or '' (free).
  final String source;

  const ProStatus(this.plan, this.until, this.devices, this.source);

  static const free = ProStatus(ProPlan.free, null, freeDevices, '');

  bool get isPro => plan != ProPlan.free;

  /// Show "Pro ends on …" (inside the reminder window, or in grace).
  bool remind(DateTime now) =>
      until != null && (plan == ProPlan.grace || until!.difference(now) <= remindBefore);
}

/// What the book knows about Pro. [proUntil] is the licence expiry, or for
/// Play the last confirmation + [playConfirmationValid].
class ProRecord {
  final String source;
  final DateTime proUntil;
  final int devices;
  const ProRecord(this.source, this.proUntil, this.devices);
}

/// The plan at [now]. [lastSeen] is the latest time Rieki has already seen
/// on this book: a clock set back before it can't bring an expired Pro back.
ProStatus proStatus({required DateTime now, ProRecord? record, DateTime? lastSeen}) {
  if (record == null) return ProStatus.free;
  final t = (lastSeen != null && lastSeen.isAfter(now)) ? lastSeen : now;
  final devices = record.devices < freeDevices ? freeDevices : record.devices;
  if (!t.isAfter(record.proUntil)) return ProStatus(ProPlan.pro, record.proUntil, devices, record.source);
  final graceEnd = record.proUntil.add(grace);
  if (!t.isAfter(graceEnd)) return ProStatus(ProPlan.grace, graceEnd, devices, record.source);
  return ProStatus.free;
}

/// Bill reads left this month on Free (null = unlimited).
int? billReadsLeft(ProStatus s, int usedThisMonth) =>
    s.isPro ? null : (freeBillReadsPerMonth - usedThisMonth).clamp(0, freeBillReadsPerMonth);

/// "2026-11": the month a bill read counts in.
String monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
