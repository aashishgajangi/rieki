# 05 — Roadmap (history)

Finished work up to v1.1.4. **The live roadmap is in `00-master-plan.md`** (from 2026-11-18).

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
- ✅ Excel/CSV import for items: download item list → edit → import with a
  row-by-row preview (new / update / problems), all-or-nothing save;
  blank cells keep saved values; unit changes refused

## M2 — Purchase & inventory
- ✅ Purchase bill entry: live landed cost per line, freight/charges, bill
  discount, GST-inclusive rates, IGST vs CGST+SGST by supplier state,
  batch no. & expiry (auto from shelf life), price alert vs last purchase
- ✅ Posting creates lots + append-only movements in one transaction;
  reversal of unused bills; history kept
- ✅ Stock: live qty/value/avg cost, expiry alerts, batches (FEFO order),
  history, physical count (shortage/excess), write-off with reason
- ✅ Recipes cost from stock average → last purchase → typed cost (R4)
- ✅ Purchase returns; edit = reverse + re-enter (v0.15)
- ✅ Supplier price history (R20): landed ₹/unit per purchase with change,
  per-supplier last/low/high/weighted average, "cheaper elsewhere" hint;
  on the item stock page and "Items bought" on the supplier page
- ✅ **Phase A (M2.5)** — offline e-invoice QR scan (camera on phone, image
  file or paste on desktop): fills supplier (by GSTIN, creates if new), bill
  no., date; checks total vs QR (round-off < ₹1 ok), item count, buyer GSTIN,
  credit notes, GSTIN check digits. Duplicate guard (IRN or supplier + bill
  no.). "Repeat last bill from this supplier". NIC signature not verified yet.
- ✅ Phase B (R21): read digital PDF bills offline (pdfrx text layer, all
  platforms) → supplier by GSTIN (new supplier named from the bill), bill
  no., date, item lines, totals; per-line qty × rate − disc = amount and
  bill cross-checks shown before posting; supplier item-name memory
  (schema v15); bill total compared with the entered total
- ✅ Phase C (R21): photo / scanned-PDF OCR on the phone (ML Kit Latin,
  bundled, offline): camera, gallery or PDF; deskew; fixes for glued OCR
  cells, O/0 in dates and GSTINs, dots for commas, run-together qty+rate
  (only when arithmetic gives one answer). Sample bills (5 layouts × scan
  and photo) read perfectly on the owner's phone; real OCR dumps kept as
  regression tests. ⏳ Next: measure on 15–20 of the owner's real bills;
  read freight/charges lines
- ○ Phase D (optional, online): AI reading for handwritten bills
- 🔨 **Invoice photo → purchase entry** (owner request, 2026-11-06): must work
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
- ✅ Stock classes (R22): raw / packing / semi-finished / finished / traded
  (automatic, owner override); value per class on Stock; stock count
  (audit) per class with blind count, saved all-or-none; closing stock
  grouped by class in the accountant export
- ✅ New items created from bill lines (name, unit, pack size, GST, HSN)
- ⏳ Production planning (how many batches can I make with current stock?)

## M4 — Billing / POS
Owner's choices: no printer yet; sells B2C counter, B2B dealers, online and
orders → one bill screen with a **channel** field; tracks credit (udhaar).
- ✅ Core: FY invoice numbers (INV/26-27/0001, no gaps, cancelled keep
  number), profit on taxable value, credit part, amount in words (lakh/crore)
- ✅ POS: product search, qty/unit/price, customer (walk-in / new), channel,
  MRP-inclusive toggle, live GST (CGST+SGST or IGST by customer state),
  round-off, live profit, payment split cash/UPI/card + credit
- ✅ Bill of Supply (no GST) for composition / unregistered businesses
- ✅ Stock out at FEFO batch cost on sale; cancel = stock back, payments
  cancelled, number kept
- ✅ Bills list (today's sales & profit), bill detail, Share PDF / Print
- ✅ Customers: dues, ledger with running balance, receive payment
- ✅ Invoice PDF (A4, ₹ font bundled): tax summary, amount in words, due
- ✅ M4c-1 (2026-11-10, schema v24): bill paper per device — A4 / 80 mm / 58 mm roll receipt PDF;
  Print + Share use it, ⋮ menu for other sizes, Print after saving a bill; desktop remembers the
  printer (prints without dialog); phone uses Android printing (printer's print app / RawBT)
- ○ M4c-2 direct Bluetooth ESC/POS (no dialog) — after the owner picks a printer model
- ✅ Food basics (2026-11-11, schema v25): onboarding asks pure veg / non-veg / both + packed / loose /
  both + FSSAI no. (also in Settings); FSSAI no. on every bill (A4, roll, credit note); per item: veg mark
  (business default), sold as, GTIN with check digit + free in-store code (200…); scanner at billing
  (type/scan code + Enter adds the item)
- ✅ Packing labels (2026-11-11, schema v26, R25): batch → Print labels; label printer sizes + A4 sticker
  sheets; all FSSAI / Legal Metrology fields; allergens from recipe; item: pack size, MRP, storage,
  ingredients text. Camera barcode scan at billing + into item barcode.
- ○ Nutrition panel (optional per product: lab values or calculated from recipe); official FSSAI logo image
- ✅ Onboarding: Electronics hidden for new businesses (food first); existing users keep it
- ✅ Sales channels configurable by owner (no hard-coded third parties), with
  commission % + fee per bill; profit/reports net of commission
- ○ M4d advance orders/bookings; per-channel price lists
- ✅ Sales returns (credit notes); business address/phone on invoices

## UX pass 1 (2026-11-07) — owner: "onboarding and UI need to be best"
- ✅ Home: quick actions (bill, batch, purchase, money received), getting-
  started checklist with "do it" buttons, Today panel (sales, profit, to
  collect, expiring)
- ✅ "?" help on every screen in plain language (lib/widgets/help_texts.dart,
  ready for Hindi/Marathi)
- ✅ Set price from Billing/Home with margin suggestions from real cost
- ✅ Item form: basics first, advanced under "More options"
- ✅ POS hides in-between items (dough) used only inside recipes
- ○ Hindi / Marathi language; bigger-text mode; guided tour on first launch

## M5 — Costs, P&L, ROI
- ✅ Expenses & investment entry (categories, double-count warning for labour/gas)
- ✅ Reports by period (today / week / month / last month / FY):
  P&L (sales ex-GST → COGS → gross → stock losses → expenses → net),
  daily chart, break-even per month, ROI & payback, GST collected vs paid,
  profit by product / channel / customer
- ✅ Monthly bills averaged per calendar month (not scaled by days); stock
  found in counts never counted as profit (conservative) — both tested
- ✅ Export to Excel/PDF for accountant; Tally export (M6)

## Backup & restore (2026-11-07)
- ✅ Consistent snapshots (SQLite VACUUM INTO); automatic daily copy on device
  (last 7) + safety copy before every restore
- ✅ "Back up now" shares a .rieki file (WhatsApp / Drive / email); Home
  reminder when not shared for 7 days
- ✅ Restore from file or device copy: checks file type, integrity, Rieki
  tables and version; shows contents; app reloads without restart
- ✅ Tested on the owner's Pixel (real restore of own data, share sheet)

## Daily operations pack (2026-11-08)
- ✅ Business address, phone, email, UPI ID, bill note on invoices; UPI
  "scan to pay" QR with the exact amount due (decoded & verified in test)
- ✅ Low stock: owner minimum or automatic level from 30-day usage + supplier
  delivery days; suggested order qty; Stock tile/filter; Home "Stock alerts"
- ✅ "You can make N batches — X runs out first" on recipe & production
- ✅ Database upgrades made safe to re-run (add column only if missing)

## Sales returns (2026-11-08)
- ✅ Credit notes from any bill: partial/full, restock or damaged, refund or
  reduce dues, reason; credit-note PDF; reports/dues/today net of returns
- ✅ Stress test: 10 seeds × 300 random operations with invariants after each
  (found & fixed: quantity-scale mismatch stranding value in empty batches)

## Purchase returns & opening position (2026-11-08)
- ✅ Return to supplier from a bill's own batch → debit note (PDF), refund or
  adjust; freight share not recovered shown as loss; input GST net
- ✅ Opening stock screen (Stock → Opening stock; Home checklist step)
- ✅ Customer opening dues (customer form; first ledger line)
- ✅ Supplier payables (schema v12): pay in full / part / on credit when
  saving a purchase; supplier ledger with running balance; pay supplier;
  cancel payment (never deleted); opening dues; Home "To pay suppliers";
  bills from before v12 marked "assumed paid" so old data owes nothing
- ✅ Export for the accountant (Reports → Export for accountant): Excel with
  12 sheets (registers, GSTR-1/3B-shaped GST summary, HSN, P&L, payments,
  closing stock) + PDF summary; share on phone, save on desktop
- ✅ Tally export (XML, schema v13): ledgers + vouchers files, balanced
  vouchers with bill-wise refs, owner-editable ledger names ({rate} per-rate)
- ✅ Edit bills safely (schema v14): sales + purchases edited in place with
  same number, edit history, stress-tested; device E2E edits via the UI
- ✅ Stress test extended (supplier returns, opening stock); device E2E covers
  both through the screens

## Testing on device
- `integration_test/full_flow_test.dart` — full journey on a real phone with a
  temporary DB. ALWAYS run with `--no-uninstall` (default uninstall = data loss).

## Release track (decided 2026-11-08, see 06-strategy.md)
- [x] App ID `com.gajangi.rieki`, publisher Gajangi Technologies
- [x] App icon (branding/, tool/make_icons.sh); Linux release build fixed
- [x] Target Android 16 (API 36)
- [ ] Play signing key + App Bundle
- [x] rieki.app site live (2026-11-09): home, pricing, download, privacy, terms, support — static Astro on the VPS, tool/deploy_website.sh
- [ ] Play listing → closed beta (10–20 businesses)
- [x] Same Wi-Fi sync — docs/07-sync-design.md (all 5 steps done 2026-11-09; release needs listing + website text change)
- [ ] Pro ₹1,999/yr: offline licence + Play Billing
- [ ] Microsoft Store (MSIX), Linux .deb

## Owner testing round (2026-11-10, Linux + Pixel 10 Pro, not on Play yet)
- [x] GST never silently 5% (GstChoice: sold items must choose; raw materials may skip → 0%)
- [x] Sync loads the main book in place — screens no longer jump to Home
- [x] Home checklist keeps "Add more" / "Make another" on done steps
- [x] Recipe guide: "Not sure yet" pieces → estimate from weight; first batch corrects the count
- [x] Recipe screen price & profit like the guide (margin chips, "You earn ₹X"); detailed pricing folded
- [x] Purchases: no-GST bills open as No GST bill (0%); Kaju=Cashew synonyms (pack), one-letter slips,
      W-320=W320; each line shows remembered / matched by name (check) / not found; listed before posting
- [x] Production: yield explained + live yield line; "Same as recipe"; recipe learns from the batch
      (pieces count, yield %, or weighed output)
- [x] Desktop: pages start at the top (rail Row stretch)

## Inventory reports (done 2026-11-10, waiting for owner testing)
Goal: see how stock is added and where it goes, for any period.
1. [x] **Stock summary** (Reports): per item for a period — Opening | + Bought | + Made | + Returned
       (sales returns) | − Sold | − Used in production | − Returned to supplier | − Wasted/written off |
       ± Count difference | Closing; qty and ₹ value; filter by stock class; totals (opening/closing value,
       wastage ₹). Core function in rieki_core (from movements), with the check
       opening + in − out = closing to the paisa; golden-style test.
2. [x] **Movement register**: every movement, newest first — date, item, type, qty, value, source doc
       (bill / batch / invoice no.), tap to open; filter item / type / dates.
3. [x] **Leakage check**: wastage + count differences by item (₹); production actual vs recipe usage per
       raw material (e.g. ghee +3%); slow/dead stock (no movement 30+ days, ₹ stuck).
4. [x] **Export** stock summary + register as CSV/Excel with the accountant export.
   Where: Reports → Stock report, or Stock → Stock report (tabs Summary / All movements / Leakage);
   Excel sheets "Stock summary" and "Stock movements". Rules: docs/03 R23.
5. [x] Billing: bill discount ₹ flat or % (R9a). 6. [x] Day-wise summary in Reports + Excel (R24).
Then: owner tests on Linux + phone → bump version (1.1.3+) → Play only after "yes, push it";
Linux packages + LINUX_VERSION + gajangi.com version.

## M6 — Growth
- Reorder guidance, Tally XML sync, Google Drive sync, own cloud only if
  asked for, owner dashboard (web)
- Next industry packs (see 04); Hindi/Marathi; Apple

## 1.5.0 (vc 10) — released 2026-11-27
1.3: second selling unit with its own price (R1b), price suggestion when cost
goes up (R8a), hold bill, helper bill discount reaches the main (sync fix).
1.4: permanent uid on every record, entries carry uids, per-entry
confirmation with helper notices, made on (docs/08). 1.5: staff logins with
PIN and roles (Pro), rights in screens, ask-the-owner approvals, Activity,
made by (docs/09). English-only screen text. Schema v29 → v33.

