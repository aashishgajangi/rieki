import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'stock_service.dart';
import 'store.dart';
import 'sync_service.dart';

/// Production runs (docs R6). The preview and the real posting run the very
/// same simulation; posting then writes its result in one transaction.

class RunDraft {
  final int formulaId;
  Rational batches = one;

  /// Actual used per recipe line, in that line's unit. Missing = as planned.
  final Map<int, Rational> actual = {};

  /// Actual output in the recipe's output unit. Null = as planned.
  Rational? outputQty;
  DateTime date = DateTime.now();
  DateTime? expiry;
  bool expiryEdited = false;
  String batchNo = '';
  bool makeSubRecipes = true;
  String notes = '';

  RunDraft(this.formulaId);
}

/// Result of simulating one run (and any sub-recipe runs it needed).
class RunExec {
  final FormulaRow formula;
  final FormulaCost planned;
  final RunSummary summary;
  final Rational batches;

  /// Stock available per line before this run consumed anything.
  final List<Rational> availableBefore;

  /// Quantity made by a sub-recipe run, per line (zero if none).
  final List<Rational> madeNow;
  final List<RunExec> children;
  final List<StockMovement> consumption;
  final StockMovement production;
  final String lotId;
  final Rational outputQty;
  final String outputUnit;
  final DateTime date;
  final DateTime? expiry;
  final String batchNo;

  RunExec({
    required this.formula,
    required this.planned,
    required this.summary,
    required this.batches,
    required this.availableBefore,
    required this.madeNow,
    required this.children,
    required this.consumption,
    required this.production,
    required this.lotId,
    required this.outputQty,
    required this.outputUnit,
    required this.date,
    required this.expiry,
    required this.batchNo,
  });
}

class ProductionService {
  final AppDatabase db;
  final RiekiStore store;
  ProductionService(this.db, this.store);

  /// Default expiry for an item made on [date], from its shelf life.
  DateTime? defaultExpiry(int itemId, DateTime date) {
    final it = store.item(itemId);
    if (it == null || !it.expiryTracked || it.shelfLifeDays == null) return null;
    return date.add(Duration(days: it.shelfLifeDays!));
  }

  /// B261106-2 style batch number: date + running number for that day.
  String defaultBatchNo(DateTime date, {int extra = 0}) {
    final sameDay = store.runs
        .where((r) => r.runDate.year == date.year && r.runDate.month == date.month && r.runDate.day == date.day)
        .length;
    final y = (date.year % 100).toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return 'B$y$m$d-${sameDay + 1 + extra}';
  }

  /// Planned issue quantities (stock units) per line for [batches].
  FormulaCost plan(FormulaRow f, Rational batches) =>
      FormulaCoster(store).cost(store.buildFormula(f), batches: batches);

  /// Actual quantities per line in stock units (draft values or planned).
  List<Rational> actualStockQty(RunDraft d, FormulaRow f, FormulaCost planned) {
    final lines = store.linesOf(f.id);
    return [
      for (var i = 0; i < lines.length; i++)
        d.actual.containsKey(i)
            ? store.converter(lines[i].itemId).toStock(d.actual[i]!, Units.parse(lines[i].unit))
            : planned.lines[i].issuedStockQty,
    ];
  }

  /// Default output for the draft: weighed/counted → recipe output × batches;
  /// from ingredients → actual ingredient weight × yield (docs R5a).
  Rational defaultOutputQty(RunDraft d, FormulaRow f) {
    if (f.outputMode != OutputMode.fromIngredients) return store.outputQtyOf(f) * d.batches;
    return outputForYield(inputGrams(d, f), f.yieldPct, Units.parse(f.outputUnit), store.converter(f.outputItemId));
  }

  /// Yield of this run: [outputQty] (in the recipe's output unit) as a
  /// share of the net ingredient weight used, ×100 (docs R5a). Null when
  /// the output or the ingredients have no weight.
  Rational? runYieldPct(RunDraft d, FormulaRow f, Rational outputQty) {
    final out = gramsOf(outputQty, Units.parse(f.outputUnit), store.converter(f.outputItemId));
    return YieldAnalysis(inputGrams(d, f), const [], out).impliedYieldPct;
  }

  /// Net weight of the ingredients this run uses, in grams (wastage out).
  Rational inputGrams(RunDraft d, FormulaRow f) {
    final lines = store.linesOf(f.id);
    final planned = plan(f, d.batches);
    final actual = actualStockQty(d, f, planned);
    var grams = zero;
    for (var i = 0; i < lines.length; i++) {
      final conv = store.converter(lines[i].itemId);
      // net = issued × (1 − wastage): wasted material does not end up in output
      final net = actual[i] * (one - pct(lines[i].wastagePct));
      grams += gramsOf(net, conv.stockUnit, conv) ?? zero;
    }
    return grams;
  }

  Inventory _memoryInventory() => Inventory.replay(store.lots.map(toLotInfo), store.movements.map(toMovement));

  /// Live preview — nothing is written.
  RunExec preview(RunDraft d) => _fromDraft(_memoryInventory(), d);

  RunExec _fromDraft(Inventory inv, RunDraft d) {
    final f = store.formulas.firstWhere((x) => x.id == d.formulaId);
    for (final id in [f.outputItemId, ...store.linesOf(f.id).map((l) => l.itemId)]) {
      final it = store.item(id);
      if (it != null && !it.trackStock) {
        throw ArgumentError('${it.name} is not kept in stock. Switch on "Track stock" for it (Items) to use it in a batch.');
      }
    }
    final planned = plan(f, d.batches);
    final outQty = d.outputQty ?? defaultOutputQty(d, f);
    return _simulate(
      inv,
      f,
      d.batches,
      actualStock: actualStockQty(d, f, planned),
      outputQty: outQty,
      date: d.date,
      expiry: d.expiryEdited ? d.expiry : defaultExpiry(f.outputItemId, d.date),
      batchNo: d.batchNo.trim().isEmpty ? defaultBatchNo(d.date) : d.batchNo.trim(),
      makeSubs: d.makeSubRecipes,
    );
  }

  RunExec _simulate(
    Inventory inv,
    FormulaRow f,
    Rational batches, {
    List<Rational>? actualStock,
    required Rational outputQty,
    required DateTime date,
    required DateTime? expiry,
    required String batchNo,
    required bool makeSubs,
    int depth = 0,
  }) {
    if (depth > 8) throw FormulaCycle(['too many sub-recipe levels']);
    if (batches <= zero) throw ArgumentError('Batches must be above zero');
    final planned = plan(f, batches);
    final actual = actualStock ?? [for (final l in planned.lines) l.issuedStockQty];
    final lotId = newLotId();
    final ref = 'PR:$lotId';
    final available = <Rational>[];
    final made = <Rational>[];
    final children = <RunExec>[];

    // 1. Make missing sub-recipes first (exactly the shortfall).
    for (var i = 0; i < planned.lines.length; i++) {
      final itemId = int.parse(planned.lines[i].line.itemId);
      final onHand = inv.onHand('$itemId');
      available.add(onHand);
      final sub = store.formulaForItem(itemId);
      final shortfall = actual[i] - maxR(onHand, zero);
      if (makeSubs && sub != null && shortfall > zero) {
        final perBatch = plan(sub, one).outputStockQty;
        final subOutUnit = Units.parse(sub.outputUnit);
        final child = _simulate(
          inv,
          sub,
          shortfall / perBatch,
          outputQty: shortfall * store.converter(itemId).factor(store.converter(itemId).stockUnit, subOutUnit),
          date: date,
          expiry: defaultExpiry(itemId, date),
          batchNo: '$batchNo.${children.length + 1}',
          makeSubs: true,
          depth: depth + 1,
        );
        children.add(child);
        made.add(shortfall);
      } else {
        made.add(zero);
      }
    }

    // 2. Consume ingredients from stock (FEFO/FIFO lots, docs R3).
    final consumption = <StockMovement>[];
    final costs = <Rational>[];
    for (var i = 0; i < planned.lines.length; i++) {
      if (actual[i] == zero) {
        costs.add(zero);
        continue;
      }
      final r = inv.issue(
        itemId: planned.lines[i].line.itemId,
        qty: actual[i],
        at: date,
        type: MovementType.consumption,
        ref: ref,
      );
      consumption.addAll(r.movements);
      costs.add(r.cost);
    }

    // 3. Output batch at actual cost.
    final outStock = store.converter(f.outputItemId).toStock(outputQty, Units.parse(f.outputUnit));
    final summary = summarizeRun(planned: planned, actualQty: actual, actualCost: costs, actualOutputQty: outStock);
    inv.receive(
      itemId: '${f.outputItemId}',
      qty: outStock,
      value: summary.totalCost,
      at: date,
      lotId: lotId,
      expiry: expiry,
      type: MovementType.productionIn,
      ref: ref,
    );
    return RunExec(
      formula: f,
      planned: planned,
      summary: summary,
      batches: batches,
      availableBefore: available,
      madeNow: made,
      children: children,
      consumption: consumption,
      production: inv.movements.last,
      lotId: lotId,
      outputQty: outputQty,
      outputUnit: f.outputUnit,
      date: date,
      expiry: expiry,
      batchNo: batchNo,
    );
  }

  /// Posts the run (and its sub-recipe runs). Returns the run id.
  Future<int> post(RunDraft d) => db.transaction(() async {
    final id = await _post(d);
    await store.sync.record('run', {'runId': id, 'draft': runDraftToJson(d)});
    return id;
  });

  Future<int> _post(RunDraft d) => db.transaction(() async {
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final exec = _fromDraft(inv, d);
    return _write(exec, parentRunId: null, notes: d.notes);
  });

  Future<int> _write(RunExec e, {required int? parentRunId, String notes = ''}) async {
    await db
        .into(db.lots)
        .insert(
          LotsCompanion.insert(
            id: e.lotId,
            itemId: e.formula.outputItemId,
            receivedAt: e.date,
            expiry: Value(e.expiry),
            batchNo: Value(e.batchNo),
            mfgDate: Value(e.date),
          ),
        );
    final runId = await db
        .into(db.productionRuns)
        .insert(
          ProductionRunsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
            formulaId: Value(e.formula.id),
            outputItemId: e.formula.outputItemId,
            runDate: e.date,
            batches: e.batches,
            outputQty: e.outputQty,
            outputUnit: e.outputUnit,
            outputStockQty: e.summary.actualOutputQty,
            plannedStockQty: e.summary.plannedOutputQty,
            materialCost: e.summary.materialCost,
            directCost: e.summary.actualDirectCost,
            totalCost: e.summary.totalCost,
            standardUnitCost: e.summary.standardUnitCost,
            lotId: e.lotId,
            parentRunId: Value(parentRunId),
            notes: Value(notes),
          ),
        );
    for (final l in e.summary.lines) {
      await db
          .into(db.productionRunLines)
          .insert(
            ProductionRunLinesCompanion.insert(
              runId: runId,
              itemId: int.parse(l.itemId),
              plannedQty: l.plannedQty,
              actualQty: l.actualQty,
              plannedUnitCost: l.plannedUnitCost,
              actualCost: l.actualCost,
            ),
          );
    }
    for (final c in e.children) {
      await _write(c, parentRunId: runId);
    }
    for (final m in [...e.consumption, e.production]) {
      await db
          .into(db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: Value(m.seq),
              itemId: int.parse(m.itemId),
              lotId: Value(m.lotId),
              type: m.type,
              qty: m.qty,
              value: m.value,
              at: m.at,
              postedAt: Value(store.sync.postedAt()),
              ref: Value(m.ref),
              estimated: Value(m.estimated),
            ),
          );
    }
    return runId;
  }

  /// Reverses a run and the sub-recipe runs made for it. Only possible while
  /// its output batch is unused. Nothing is written if it fails.
  Future<void> reverse(int runId) => db.transaction(() async {
    await _reverse(runId);
    await store.sync.record('run_reverse', {'runId': runId});
  });

  Future<void> _reverse(int runId) => db.transaction(() async {
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final runs = await db.select(db.productionRuns).get();
    final out = <StockMovement>[];
    final reversedIds = <int>[];

    void rev(RunRow r) {
      if (r.reversed) throw ArgumentError('This batch is already reversed');
      final ref = 'PR:${r.lotId}';
      final prod = inv.movements.firstWhere((m) => m.ref == ref && m.type == MovementType.productionIn);
      try {
        out.add(inv.reverse(prod.seq, at: DateTime.now(), ref: '$ref-R'));
      } on ArgumentError {
        throw ArgumentError(
          'Some of this batch (${store.item(r.outputItemId)?.name}) is already used or sold, so it cannot be reversed.',
        );
      }
      for (final m in inv.movements.where((m) => m.ref == ref && m.type == MovementType.consumption).toList()) {
        out.add(inv.reverse(m.seq, at: DateTime.now(), ref: '$ref-R'));
      }
      reversedIds.add(r.id);
      for (final child in runs.where((c) => c.parentRunId == r.id)) {
        rev(child);
      }
    }

    rev(runs.firstWhere((r) => r.id == runId));
    for (final m in out) {
      await db
          .into(db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: Value(m.seq),
              itemId: int.parse(m.itemId),
              lotId: Value(m.lotId),
              type: m.type,
              qty: m.qty,
              value: m.value,
              at: m.at,
              postedAt: Value(store.sync.postedAt()),
              ref: Value(m.ref),
              estimated: Value(m.estimated),
              reverses: Value(m.reverses),
            ),
          );
    }
    for (final id in reversedIds) {
      await (db.update(
        db.productionRuns,
      )..where((r) => r.id.equals(id))).write(const ProductionRunsCompanion(reversed: Value(true)));
    }
  });
}
