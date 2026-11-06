# 05 — Roadmap

Status legend: ✅ done · 🔨 in progress · ⏳ next · ○ later

## M0 — Foundation
- ✅ Docs, rules (CLAUDE.md), costing rules with golden cases
- ✅ `rieki_core`: decimal maths, units, landed cost, FIFO/FEFO ledger,
  formula rollup with sub-recipes, pricing, GST invoice, overheads, reorder
- ✅ Flutter app shell: theme, adaptive navigation, live recipe-costing screen (demo data)

## M1 — Data & masters
- ✅ Local database (Drift/SQLite); decimals stored as text, never float
- ✅ Business setup wizard (type, industry pack, GST scheme, state, GSTIN check)
- ✅ Items (kind, units & conversions, tracking, expiry/warranty, GST, HSN, cost)
- ✅ Suppliers (GSTIN check, state → IGST/CGST+SGST, delivery days)
- ✅ Recipes stored in the database: add/remove ingredients, units, direct costs
- ✅ Industry packs: food, reseller, electronics (config only)
- ✅ Settings screen to edit the business profile after setup
- ⏳ Excel import for items

## M2 — Purchase & inventory
- ✅ Purchase bill entry: live landed cost per line, freight/charges, bill
  discount, GST-inclusive rates, IGST vs CGST+SGST by supplier state,
  batch no. & expiry (auto from shelf life), price alert vs last purchase
- ✅ Posting creates lots + append-only movements in one transaction;
  reversal of unused bills; history kept
- ✅ Stock: live qty/value/avg cost, expiry alerts, batches (FEFO order),
  history, physical count (shortage/excess), write-off with reason
- ✅ Recipes cost from stock average → last purchase → typed cost (R4)
- ⏳ Supplier price history screen; purchase returns; edit = reverse + re-enter
- ✅ **Phase A (M2.5)** — offline e-invoice QR scan (camera on phone, image
  file or paste on desktop): fills supplier (by GSTIN, creates if new), bill
  no., date; checks total vs QR (round-off < ₹1 ok), item count, buyer GSTIN,
  credit notes, GSTIN check digits. Duplicate guard (IRN or supplier + bill
  no.). "Repeat last bill from this supplier". NIC signature not verified yet.
- ○ Phase B: read digital PDF bills; supplier item-name memory
- ○ Phase C: photo OCR on device (ML Kit) with arithmetic cross-checks —
  measured on 15–20 real supplier bills first
- ○ Phase D (optional, online): AI reading for handwritten bills
- ○ **Invoice photo → purchase entry** (owner request, 2026-11-06): must work
  offline and be highly accurate. Needs deep research first (on-device OCR,
  table extraction from Indian GST invoices, handwritten bills, matching
  supplier item names to Rieki items, confidence scores, mandatory human
  review before posting). Not started.

## M3 — Recipes & production
- ✅ Formula editor with live cost (M1), output modes, counted pieces
- ✅ Production runs: planned vs actual per ingredient, actual output,
  FEFO consumption at real lot cost, finished-goods lot with batch no. and
  expiry from shelf life, per-line quantity/price variance, output %
- ✅ Missing sub-recipes (dough) made in the same step; reversal of unused
  batches (and their sub-batches)
- ⏳ Production planning (how many batches can I make with current stock?)

## M4 — Billing / POS  🔨 IN PROGRESS (stopped here 2026-11-06)
Owner's choices: no printer yet (support all: PDF share now, Bluetooth
thermal later); sells B2C counter, B2B dealers, online (Swiggy/Zomato/site)
and orders/events → one bill screen with a **channel** field; **track credit
(udhaar)** per customer.

Done so far:
- ✅ Core `sales.dart`: FY invoice numbers (INV/26-27/0001, no gaps,
  cancelled keep number), SaleProfit on taxable value, creditPart — tested
- ✅ DB schema v6 tables: customers, sales, sale_lines, payments
  (+ enums CustomerType, PayMode, SaleChannel). Not used by any screen yet.

Next steps (in order):
1. `SalesService`: postSale (FEFO sale movements → cost of goods, GST via
   computeInvoice, place of supply = customer state), cancelSale (reverse
   movements, keep number, cancel its payments), receivePayment, outstanding
2. Billing (POS) screen: item search/grid, qty, unit, price (MRP-inclusive
   toggle for B2C), customer (walk-in / pick / new), channel chips, payment
   split cash/UPI/card + rest on credit; live profit per bill
3. Sales list + invoice view; Customers screen with ledger & receive payment
4. Invoice PDF (bundle Roboto TTF for ₹) → share on WhatsApp / print
5. Tests incl. golden ladoo sale (80 × ₹15 + 5% = ₹1,260, profit ₹392.47)
Later: M4c Bluetooth thermal printing (ESC/POS), M4d advance orders &
per-channel price lists.

## M5 — Costs, P&L, ROI
- Overhead pools, P&L, break-even, ROI/payback dashboard

## M6 — Growth
- Reorder guidance, Excel import, Tally XML sync, AI invoice capture,
  cloud sync (PowerSync + Postgres), owner dashboard (web), Android release
- Next industry packs (see 04)
