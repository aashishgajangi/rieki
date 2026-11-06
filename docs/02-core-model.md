# 02 — Core model (industry-neutral)

Every industry is expressed with these building blocks only.

## Unit
- `Dimension`: mass, volume, count, length, area.
- Standard units have a fixed factor to their dimension base
  (mass→g, volume→ml, count→pcs, length→mm, area→sq mm).
- **Item conversions** are per item and may cross dimensions:
  `1 bag = 50 kg` (flour), `1 l = 0.91 kg` (oil density), `1 box = 12 pcs`.
- Every item has one **stock unit**. All ledger quantities are in stock units.

## Item
- `kind`: purchased | manufactured | both
- `stockUnit`, conversions, `tracking`: none | batch | serial
- `expiryTracked` / `warrantyTracked` flags (switched on by pack)
- `gstRate`, `hsn`, categories, variant attributes (later)

## Stock ledger (append-only)
`StockMovement { item, lot, qty (signed, stock unit), unitCost?, type, ref, at }`
- types: purchase, production_in, consumption, sale, wastage, adjustment,
  return_in, return_out, transfer, reversal
- Every inbound movement creates a **cost layer (lot)**. Items with
  tracking=none still get internal lots so costing is uniform.
- Outbound movements consume lots; the cost of an outbound movement is the
  actual cost of the lots consumed. See `03-costing-rules.md`.

## Purchase bill
Header (supplier, date, bill no, GST scheme context), lines (item, qty, unit,
rate, discount, GST rate, tax-inclusive flag, batch/expiry), bill-level
charges (freight, loading, other) and bill-level discount.
Posting a bill → one purchase movement per line at **landed unit cost**.

## Formula (Recipe / BOM / Formula — name comes from the pack)
`Formula { output item, expected output qty+unit, lines[], direct costs[] }`
- line: item (purchased or manufactured), net qty + unit, wastage %
- direct costs: per batch (e.g. gas, labour for the batch) or per output unit
  (e.g. packing pouch)
- Manufactured inputs are costed through their own formula (sub-recipes).
  Cycles are rejected.

## Production run
Planned (formula × batches) → actual issued lines (editable) → actual good
output. Posting creates consumption + production_in movements; output unit
cost = actual input cost + direct costs ÷ actual good output. Variance report
compares standard vs actual.

## Overheads
`OverheadPool { name, monthly amount }` (rent, salaries, electricity…)
allocated by a basis (units, kg, labour minutes, or revenue share).

## Price rule
markup % | margin % | fixed price; per channel (retail, wholesale, online
with commission % + fixed fee); rounding rule; GST inclusive/exclusive.

## Sale invoice
Lines with tax-inclusive or exclusive price, GST split by place of supply,
round-off line, payments (cash, UPI, card, credit).
