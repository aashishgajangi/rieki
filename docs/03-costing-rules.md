# 03 — Costing rules (source of truth for all maths)

If code and this file disagree, this file wins (or is updated after the owner agrees).

## R0. Number handling
- Money, quantities and rates are exact decimals (`Decimal` / `Rational`).
- **Stored scales:** money totals → 2 dp (paise); unit costs and lot values →
  6 dp; quantities → 6 dp in the stock unit.
- **Rounding mode:** half-up (0.005 → 0.01) everywhere unless stated.
- Round only at: posting a lot value, invoice tax lines, invoice totals,
  display. Everything in between stays exact.

## R1. Units
- Same dimension: standard factors (1 kg = 1000 g, 1 l = 1000 ml, 1 dozen = 12 pcs).
- Different dimension or packaging: item conversion (`1 bag = 50 kg`,
  `1 l = 0.92 kg`). A conversion defined for one unit applies to all units of
  that unit's dimension (define `1 l = 0.92 kg`, then `500 ml` works too).
- Missing conversion = error. The engine never guesses.
- Packaging unit names match whatever their capitals ("Box" = "box").
- Selling in another unit (2026-11-26): the shelf price per stock unit, in
  paise as set (incl. GST when prices are typed with GST), is converted
  exactly and kept at 6 decimals — never rounded to paise per gram. ₹475/kg →
  ₹0.475/g → 250 g = **₹118.75** (R9 rounds only the line amount).

## R1b. Selling units with their own price (1.3, 2026-11-26)
- An item can be sold in more units than its stock unit, each with **its own
  price** (kaju kept in kg: ₹475/kg, and a 250 g box at ₹130 — not the
  ₹118.75 the conversion gives). Stored before GST like every price
  (`item_unit_prices`); a unit without its own price follows R1.
- The unit must convert to the stock unit (standard units, or an item
  conversion such as `1 box = 250 g`): stock and cost of goods always move in
  the stock unit (2 boxes = 0.5 kg out, cost 0.5 × cost per kg).
- Example SU1 (tested; owner to confirm before it becomes golden): ₹475/kg incl. 5%, box ₹130 incl. 5%, 1 box = 250 g, cost
  ₹400/kg → 2 boxes = **₹260.00**, stock −0.5 kg, cost of goods **₹200**.

## R2. Purchase landed cost
For each line:
1. `gross = qty × rate` (if the rate is tax-inclusive: `gross = qty × rate ÷ (1 + gst)`)
2. `taxable = gross − line discount − share of bill discount`
3. `gst = taxable × gst rate`
4. Bill charges (freight, loading…) are shared across lines **by taxable
   value**. The last line absorbs the rounding remainder so shares add up exactly.
5. **Landed value**
   - GST regular (input credit available): `taxable + charge share`
   - Composition / unregistered / item marked "no ITC": `taxable + gst + charge share`
6. `landed unit cost = landed value ÷ qty in stock unit`

Golden P1 (regular): maida 10 bags × ₹1,500 (1 bag = 50 kg), sugar 2 bags ×
₹2,100 (50 kg), GST 5% both, freight ₹300.
Freight share: maida 300 × 15,000/19,200 = 234.375; sugar 65.625.
→ maida **₹30.46875/kg**, sugar **₹42.65625/kg**; bill payable ₹20,460.00.

Golden P2 (composition): same bill → maida (15,750 + 234.375)/500 =
**₹31.96875/kg**, sugar (4,410 + 65.625)/100 = **₹44.75625/kg**.

## R3. Inventory valuation — batch actual cost (FIFO)
- Every inbound creates a lot holding `remaining qty` and `remaining value`.
- Outbound picks lots: **FEFO** (earliest expiry first) for expiry-tracked
  items, otherwise **FIFO** (earliest received). The user may pick a lot manually.
- Cost of taking `q` from a lot = `value × q ÷ qty` (rounded to 6 dp); taking
  the whole remainder takes the whole remaining value, so no paisa is ever lost.
- Negative stock: blocked by default. If allowed in settings, the shortfall is
  costed at the last known unit cost and flagged **estimated**.

Golden V1: lot A 100 kg @ ₹30, lot B 50 kg @ ₹33. Issue 120 kg → **₹3,660**
(100×30 + 20×33). Left: 30 kg worth ₹990. Average before issue: ₹31/kg.

## R4. Cost basis for planning (recipes, price suggestions)
Unit cost of a purchased input = weighted average of on-hand lots →
else last landed purchase cost → else standard cost entered by the user →
else **error "missing cost for X"** (never zero).

## R5. Formula (recipe/BOM) cost
- **Wastage % = share of the issued quantity that is lost.**
  `issued = net ÷ (1 − wastage)`. 850 g usable onion at 15% wastage → issue
  1,000 g. (Not `net × 1.15`, which gives 977.5 g — a common error.)
- `material cost = Σ issued qty × unit cost`
- Direct costs: per batch (fixed amount) + per output unit × expected output.
- `formula cost = material + direct`; `unit cost = formula cost ÷ expected output`.
- Manufactured inputs use their own formula's unit cost (recursive). Cycles → error.
- Scaling to N batches multiplies quantities; per-batch costs multiply by N.

Golden F1 — Dough (expected output 16 kg). Costs: maida ₹30/kg, sugar
₹42/kg, yeast ₹200/kg, salt ₹20/kg, oil ₹150/l.
| Input | Net | Wastage | Cost |
|---|---|---|---|
| Maida | 10 kg | 2% | 10 ÷ 0.98 × 30 = 306.122449 |
| Sugar | 800 g | – | 33.60 |
| Yeast | 200 g | – | 40.00 |
| Salt | 150 g | – | 3.00 |
| Oil | 500 ml | – | 75.00 |
| Mixer power (per batch) | | | 10.00 |
Total **₹467.72**, per kg **₹29.2327**.

Golden F2 — Bread loaf (expected 40 pcs): dough 16 kg (467.722449), pouch
40 × ₹1.50 = 60, label ₹0.50/unit = 20, gas ₹80/batch, labour ₹200/batch.
Total **₹827.72**, per loaf **₹20.6931**.

## R5a. Batch output, yield and pieces
- **Ingredient weight** = Σ net quantities converted to grams (volumes via the
  item's density conversion). Items with no weight (e.g. pouches in pcs) are
  left out and listed.
- **Output mode "From ingredients"** (default for new recipes):
  `output = ingredient weight × yield %` (100% = nothing lost).
- **Output mode "Weighed"**: the user enters the real output. The app shows
  `implied yield = output ÷ ingredient weight` and warns when it is above
  100% (water or an ingredient missing) or below 60% (probably a typo).
- **Piece weight** (`1 pcs = 30 g`): pieces per batch = ⌊output g ÷ piece g⌋
  with leftover grams shown; cost per piece = cost per stock unit × conversion.
- **Output mode "Counted pieces"** (hand-made items: ladoo, modak, cookies):
  output = pieces counted. **Cost per piece = batch cost ÷ pieces** — exact
  and independent of yield. Weight per piece is only estimated as
  `ingredient weight × yield % ÷ pieces` (used for per-kg prices). An explicit
  piece weight set by the user overrides the estimate.
- Yield guidance (estimate, no published measurement found): fats (ghee, oil)
  and sugar do not evaporate; flours lose part of their moisture when roasted
  (besan is sold at ≤ 8–11% moisture); add handling loss. Besan ladoo ≈ 96–98%;
  start at 97% and replace with a weighed batch.
- Output in pieces without a piece weight is an error — never guessed.
- **Count not known yet (first batch)**: the recipe guide asks for the rough
  weight of one piece and estimates pieces per batch = ⌊ingredient weight g ÷
  piece g⌋ (at least 1). It is a starting estimate, shown as such. When a
  production run of a piece recipe records a different count per batch, the
  app offers to use it: output qty becomes the real count and packing lines
  (stock class packing) scale by new ÷ old, so per-piece packing stays per piece.
- A missing cost (empty) is an error; a cost of ₹0 (e.g. water) is allowed.

Golden F3 — **Besan ladoo (owner's recipe, please verify)**: besan 1 kg @ ₹120,
sugar 750 g @ ₹90/kg, ghee 600 g @ ₹999/kg, raisin 1 g @ ₹650/kg.
Ingredient weight **2.351 kg**; materials **₹787.55**; at 100% yield
cost **₹334.9851/kg**; 30 g ladoo → **₹10.0496 each**, **78 pieces + 11 g**.
(Entering "1 kg" as weighed output gives an implied yield of 42.54% and a
warning — that was the mistake in the first screenshot.)
At 97% yield: **₹345.3455/kg**. Counted 80 ladoos: **₹9.844375 each**
(787.55 ÷ 80), est. **28.51 g** each.

## R6. Production actuals
- Planned quantities = recipe × batches, including wastage (issued qty).
- The user edits what was **actually used** and the **actual output**.
- Actual input cost comes from the lots actually consumed (R3, FEFO/FIFO).
- Direct costs: per-batch amounts × batches; per-unit amounts × actual output.
- **Batch unit cost = (actual input cost + direct costs) ÷ actual output** —
  this is the cost of the new finished-goods lot.
- Per input: quantity variance = (actual − planned qty) × planning cost;
  price variance = actual cost − actual qty × planning cost.
- Output % = actual ÷ planned output. Unit cost variance = actual − standard.
- Sub-recipes not in stock can be made in the same step: a child run produces
  exactly the shortfall, then the parent consumes it at its real cost.
- A run can be reversed only while its output lot is unused.

Golden PR-L1 — **ladoo batch (owner's recipe, please verify)**: stock besan
₹120/kg, sugar ₹90/kg, ghee ₹999/kg, raisin ₹650/kg. Used ghee 620 g instead
of 600 g, counted 80 pieces → batch **₹807.53**, **₹10.094125 per ladoo**
(recipe standard ₹9.844375), ghee quantity variance **₹19.98**.

## R7. Overheads and full cost
- `rate = Σ monthly overhead pools ÷ planned monthly basis` (basis = units,
  kg, labour minutes…).
- `overhead per unit = rate × basis per unit`; `full cost = unit cost + overhead per unit`.
- Always show **contribution = price − variable cost** separately: it does not
  depend on allocation.
- Break-even units = ⌈fixed costs ÷ contribution per unit⌉.

Golden O1: overheads ₹1,00,000/month, planned 5,000 kg → ₹20/kg; loaf 0.4 kg
→ ₹8. Loaf full cost 20.6931 + 8 = **₹28.6931**. At price ₹30 (ex-GST):
contribution **₹9.3069**, break-even **10,745 loaves/month**.

## R8. Pricing
- Markup: `price = cost × (1 + m)`. Margin: `price = cost ÷ (1 − g)`.
  The UI always shows both percentages for any price.
- Channel with commission `c` and fixed fee `f`, target net `n`:
  `price = (n + f) ÷ (1 − c)`.
- Rounding rule (₹1, ₹5, ending in 9…) rounds **up** by default so margin is
  never cut silently; the achieved margin after rounding is shown.
- Prices are ex-GST unless marked GST-inclusive (MRP).

Golden PR1: cost 20.693061, margin 30% → 29.561516 → rounded up to ₹1 =
**₹30** (achieved margin 31.02%). Markup 30% → 26.900980 → **₹27**.
Online: commission 25%, fee ₹5, target net 29.561516 → **₹46.082021**.

## R8a. Price suggestion when cost goes up (1.3, 2026-11-26)
- After a purchase bill is posted, every priced item whose full cost (R7:
  purchase cost, or recipe cost — so products made from what was bought too)
  went **up** gets a suggestion: the price that keeps the margin it had,
  `price = new cost ÷ (1 − old margin)`, rounded **up** to ₹1 (R8). With prices
  typed including GST the customer price is the round rupee and the stored
  price is worked back from it (R26a); if storing would cut the margin by a
  fraction, it steps up one more rupee. The margin is never cut.
- No suggestion when the cost went down, the item had no margin, or the
  margin fell by less than 1 point. The owner ticks which prices to update;
  nothing changes on its own.
- Example PS1 (tested; owner to confirm): bread ₹30 before GST, cost
  ₹20.693061 → ₹22: margin 31.02% → 26.67%; suggested **₹32**.

## R9. GST on sales invoice
- Intra-state: CGST = SGST = round(taxable × rate/2) each. Inter-state:
  IGST = round(taxable × rate).
- Tax-exclusive line: `taxable = round(qty × price − discount)`.
- Tax-inclusive line: `gross = round(qty × price)`, `taxable = round(gross ÷ (1 + rate))`,
  `tax = gross − taxable`; intra-state: CGST = round(tax/2), SGST = tax − CGST.
- Invoice total = Σ taxable + Σ tax, then round to the nearest rupee
  (half-up) with a visible round-off line.

Golden G1 (intra-state): 3 × ₹30 @5% (exclusive) → taxable 90.00, CGST 2.25,
SGST 2.25; 2 × ₹45.50 @12% → 91.00, CGST 5.46, SGST 5.46; 1 × ₹50 @5%
inclusive → taxable 47.62, CGST 1.19, SGST 1.19. Sum 246.42, round-off −0.42,
**total ₹246.00**.

## R10. Reorder guidance
`avg daily usage` over the last N days (default 30) of consumption + sales.
`reorder point = avg × (lead days + safety days)`;
when on-hand ≤ reorder point suggest `avg × (lead + safety + cover days) − on-hand`.
Not shown until at least 14 days of history exist.

- If the owner sets a **minimum stock**, it is the alert level and the
  suggested order tops stock up to 2 × the minimum.
- Lead days come from the supplier of the item's last purchase (default 2);
  safety 2 days; cover 7 days.

Golden RO1: avg 40 kg/day, lead 3, safety 2, cover 7, on-hand 150 kg →
reorder point 200 kg, suggest **330 kg**.

## R11. Sales
- Invoice numbers: PREFIX/FY/0001 per Indian financial year (Apr–Mar), no
  gaps; a cancelled bill keeps its number.
- Only GST-regular businesses charge GST; composition/unregistered issue a
  Bill of Supply without tax.
- Place of supply = customer's state (walk-in = own state) → CGST+SGST or IGST.
- Cost of goods = actual cost of the batches sold (FEFO, R3).
- **Profit = taxable value − cost of goods** (GST is not income).

- Sales channels are owner-defined (Settings). Optional commission % on the
  value before GST + fixed fee per bill → `commission`, stored on the bill;
  profit after commission = taxable − cost of goods − commission. Reports
  show "Channel commissions" as a separate deduction.

Golden S1: 80 ladoos × ₹15 + 5% → ₹1,260.00; cost ₹807.53; profit ₹392.47.
With a 10% + ₹5 channel: commission ₹125.00 → profit ₹267.47.

## R11a. Items not kept in stock (and Billing without Stock)

An item can be set to **not track stock** (a service, something made to
order). A bill line for it moves no stock; its cost of goods = the item's own
cost per stock unit × quantity (6 dp), or ₹0 when no cost is set. The line
remembers that it took no stock, so a return of it puts nothing back.
Such items cannot be bought into stock or used in a batch (switch tracking on
first). While the **Stock module is off**, every bill line works this way;
switching Stock on again asks the owner to count the shelf.

## R12. Profit & loss, break-even, ROI
- Gross profit = sales (ex-GST) − cost of goods sold.
- Stock losses = write-offs + count shortages (stock values). **Stock found in
  a count is never counted as profit** (it is often opening stock) — conservative.
- Net profit = gross profit − stock losses − expenses.
- **Do not enter as expenses what recipes already include as direct costs**
  (e.g. batch labour, gas) — it would be counted twice.
- Break-even sales = fixed expenses ÷ (gross profit ÷ sales).
- ROI % = net profit ÷ capital invested × 100 (for the period shown);
  payback months = capital ÷ average monthly net profit (none if ≤ 0).
- Monthly figures scale a period by 30.4375 ÷ days.

Golden R12-1: sales ₹30,000, COGS ₹20,188.25, losses ₹201.88, expenses
₹21,500 → gross ₹9,811.75 (32.71%), net −₹11,890.13. Break-even ₹65,737.51
a month (= 4,383 ladoos at ₹15).

## R6a. Batches possible
Whole batches from current stock = min over ingredients of ⌊available ÷ need
per batch⌋ (need includes wastage). A sub-recipe ingredient (dough) counts its
stock plus what its own recipe can make from stock. The ingredient with the
smallest ratio is shown as "runs out first".

## R13. Sales returns (credit notes)
- Credit note numbers CN/FY/0001, gap-free. Returned qty ≤ sold − returned.
- Each amount (taxable, CGST, SGST, IGST, cost, stock qty) is returned in
  proportion to quantity, rounded (money 2 dp, qty 6 dp); **the return that
  completes a line takes exactly what is left**, so all returns of a line add
  up to the original. When the whole bill is returned, the credit-note total
  equals what is left of the bill total (round-off absorbs the difference).
- Good items go back to stock at their original cost (earliest expiry of the
  batches the bill used); damaged items don't — their cost stays in COGS.
- Money back: refund (cash/UPI/card) or, for customers, reduce their dues.
- A bill with returns cannot be cancelled. Reports are net of returns.

## R3a. Ledger quantity scale (stress-test finding)
Quantities are rounded to 6 dp when they enter the stock ledger, so what is
calculated is exactly what the database stores (no value stranded in empty
batches after restart).

## R14. Opening position (starting with Rieki)
- **Opening stock**: what is on the shelf on day one, with cost per unit and
  expiry → movement type `opening`. A known cost (used for planning like a
  purchase) but **never income or loss** in reports.
- **Customer opening dues**: amount owed before Rieki; first line of the
  ledger; included in dues.
- Supplier opening dues / payables: not tracked yet (planned).

## R15. Purchase returns (debit notes)
- DN/FY/0001, gap-free. Goods leave **from that bill's own batch**, at that
  batch's cost; returnable = min(bought − returned, still left in the batch).
- Taxable and GST returned in proportion (exact-remainder rule as R13).
- Supplier gives back taxable + GST. **Loss = stock value out − cost recovered**
  (recovered = taxable, + GST when GST was part of cost) — usually the freight
  share; shown under stock losses. Input GST in reports is net of debit notes.
- A bill with supplier returns cannot be reversed.

Golden R15: P1 bill, return 1 bag maida → refund ₹1,575.00 (1,500 + 75);
stock out ₹1,523.4375 (50 kg × 30.46875); loss ₹23.4375 (freight share).

## R16. Supplier payables
- Owed to a supplier = opening due + Σ payable of non-reversed bills
  − Σ non-cancelled payments − Σ debit notes settled as "adjust".
  (Debit notes settled as "refund" don't change the balance: the supplier
  paid back cash.)
- When saving a bill: nothing chosen = paid in full in cash; part payment
  allowed; paid > payable is refused; anything unpaid needs a supplier.
- Payments are never deleted, only cancelled. Reversing a bill cancels its
  payments.
- Upgrade to v12: every existing bill gets a payment equal to its payable,
  noted "Assumed paid (before payments were tracked)".

Golden R16: bill ₹420 on credit → owe ₹420; pay ₹120 → owe ₹300.

## R17. Export for the accountant
- One Excel workbook per period (month, GST quarter Apr–Jun/Jul–Sep/Oct–Dec/
  Jan–Mar, financial year, or chosen dates): Summary, Profit & Loss, Sales,
  Sale items, Credit notes, Purchases, Debit notes, GST summary, Expenses,
  Money received, Paid to suppliers, Closing stock. Plus a one-page PDF summary.
- Every money cell is rounded to paise per row; every total is the sum of the
  rows shown, so sheets tie out (GST summary = Sales − Credit notes, etc.).
  Numbers are written as exact decimal text, never via floating point.
- Cancelled invoices stay in the Sales register with zero amounts and status
  "Cancelled" (needed for the documents-issued table). Reversed purchase
  bills are left out.
- Purchase GST is stored as one exact amount: rounded to paise, then split
  CGST = half rounded (half away from zero), SGST = rest (₹2.25 → 1.13 + 1.12);
  inter-state bills → all IGST.
- ITC claimable = GST on lines marked ITC-eligible, only for regular-scheme
  businesses, grouped by GST rate within each bill and each group rounded to
  paise; debit notes reverse ITC for their eligible lines the same way.
  (Same figure in Excel and Tally.)
- Type of supply: GSTIN → B2B; else inter-state and invoice total above
  ₹1,00,000 (₹2,50,000 before 1 Aug 2024) → B2CL; else B2CS.
- HSN summary groups by HSN + stock unit + rate, quantity in stock units,
  net of returns. GST to pay = output tax − ITC (an estimate; set-off order
  is the accountant's job).
- Closing stock = Σ ledger movements up to period end (qty and value at cost).

Golden R17 (app/test/export_test.dart): sales 1,575 (B2B) + 224 (B2CS) +
1,26,000 (B2CL, IGST 6,000), one cancelled, CN 315 → outward taxable
1,21,400, tax 6,084. Purchases 3,150 + 930.22 (IGST 41.92, ITC 16.67) + 47.25
(1.13 + 1.12), DN 315 → ITC 153.92; GST to pay 5,930.08.

## R18. Tally export (XML)
- Two files per period: ledgers (masters) and vouchers; import ledgers first.
  Accounting vouchers only (no stock items, no opening balances).
- Vouchers: Sales (cancelled invoices left out), Credit Note, Purchase
  (reversed bills left out), Debit Note, Receipt (money received; supplier
  refund on a "refund" debit note, into Cash), Payment (to suppliers, refunds
  on credit notes, expenses and investments).
- Each voucher: party line first; other lines merged by ledger and rounded to
  paise; any difference goes to Round Off, so every voucher balances exactly.
  Sales / credit note round-off equals the document's own round-off.
- Purchase lines: claimable GST (R17) to Input CGST/SGST (split per R17) or
  Input IGST; non-claimable GST is added to the Purchase ledger; charges to
  "Freight Inward".
- Tally signs: debit = ISDEEMEDPOSITIVE Yes with a negative AMOUNT; credit =
  No with a positive AMOUNT. Bill-wise references: New Ref on sales/purchases,
  Agst Ref on returns and payments against a bill, On Account otherwise.
  Walk-in customers ("Cash Sales") and supplier-less purchases ("Cash
  Purchases") are not bill-wise.
- Ledger names are owner-editable (Businesses.tallyLedgers, schema v13);
  "{rate}" in a name gives one ledger per GST rate (CGST/SGST use half the
  rate). A customer and supplier with the same name get separate ledgers
  ("Name (supplier)").
- Not exported: channel commissions (no document), stock movements, opening
  dues. Importing the same period twice can duplicate vouchers.

Golden R18 (app/test/export_test.dart): the R17 month gives Sales voucher
Shree Sweets Dr 1,575 / Sales Cr 1,500 / Output CGST Cr 37.50 / SGST Cr
37.50; Surat Oils purchase Cr 930.22 / Purchase Dr 863.55 / Input IGST Dr
16.67 / Freight Dr 50; Output tax ledgers total 6,084 and Input 153.92 =
the Excel GST summary.

## R19. Editing a saved bill
- Sales and purchase bills are edited in place: same id, same invoice / bill
  number. A snapshot of the old bill (lines, payments, totals, reason) goes to
  the edit history (Revisions table, schema v14).
- Stock: the old bill's movements are reversed (append-only ledger, dated at
  the old bill date), then the new lines move stock again. Cancel, returns and
  reversal only use movements not already reversed.
- Payments taken with the bill are cancelled (kept) and replaced by the edit
  screen's payments; later receipts / supplier payments are untouched.
- Refused (nothing written): cancelled / reversed bills; bills with returns
  (credit or debit notes); a sale moved to another financial year (its number
  belongs to that year); not enough stock; paid more than the bill; unpaid
  part without a customer / supplier; a purchase whose stock is already used.

## R20. Supplier price history

Every purchase bill line (bills that are not reversed; an edited bill counts
only in its current form) is one price point. Prices are compared as
**landed cost per stock unit** = line landed value ÷ stock quantity, the same
cost the price alert on the purchase screen uses (R2): after discounts, with
its share of freight/charges, plus GST that cannot be claimed. Lines with
zero stock quantity are ignored. All values stay exact; only the display
rounds (₹ to 2 decimals, or 4 for small per-g/ml costs; % to 1 decimal).

- **Change** on each purchase = (this − previous) ÷ previous × 100, where
  previous is the purchase just before it from *any* supplier (by bill date,
  then entry order).
- **Per supplier**: last cost and date, lowest, highest, times bought, total
  quantity, and the **average = total landed value ÷ total quantity**
  (weighted by quantity, not a plain average of prices).
- **Cheaper elsewhere**: if another supplier's *last* cost is below the
  latest purchase, show saving % = (latest − theirs) ÷ latest × 100.

Worked example (maida, per kg):

| Date | Supplier | Qty | Landed ₹ | ₹/kg | Change |
|---|---|---|---|---|---|
| 1 Oct | Mill A | 500 | 16,000 | 32.00 | — |
| 10 Oct | Trader B | 100 | 3,450 | 34.50 | +7.8% |
| 20 Oct | Mill A | 250 | 8,250 | 33.00 | −4.3% |
| 20 Oct (later) | (none) | 10 | 300 | 30.00 | −9.1% |

Mill A average = 24,250 ÷ 750 = ₹32.33/kg (not (32+33)/2). Overall 32 → 30
= −6.25%. If Trader B is then bought at ₹35/kg, Mill A's last ₹33 is
cheaper by (35 − 33) ÷ 35 = 5.7%.

## R21. Reading a bill (PDF or photo)

Offline only. A PDF's text layer (or on-device OCR of a photo) gives words
with positions; `readBill` turns them into a *suggested* purchase entry.
Nothing is posted without the owner reviewing every field.

- **Supplier GSTIN**: the first valid GSTIN that is not the business's own.
  OCR mix-ups (O/0, I/1, S/5, B/8, Z/2) are fixed only at positions where the
  GSTIN layout demands a digit or a letter, and only if the check character
  then matches. No match → "not found", never a guess.
- **Bill no. / date**: value after the label on the same line, or just
  below it (boxed layouts). Dates are read day-first (05/10/2026 = 5 Oct).
- **Item rows**: columns from the table heading (Description, HSN, Qty,
  Unit/per, Rate, Disc, GST %, Amount); a row is checked with
  **qty × rate − discount = amount** (within ₹1 on big lines, but only
  0.2% of the amount and at least 5 paise on small ones: 1 × 10 is not 9). If the columns don't add
  up but another combination of the row's numbers does, that one is used
  and the line is still marked as checked; otherwise the line is flagged.
  Without a recognisable heading, any line whose numbers multiply out is an
  item ("Besan 5 kg x 90 = 450"). Wrapped descriptions join the line above.
- **GST rate per line**: from the line's GST % if printed, else from the
  bill (total tax ÷ taxable value, snapped to the nearest slab within 0.3).
- **Cross-checks shown to the owner**: every line's arithmetic; lines add up
  to the taxable value (±₹1); taxable + GST (+ round-off) = bill total
  (±₹1, or ±5 paise when a round-off is printed); CGST = SGST.
- Amounts: Indian (1,23,456.50) or Western grouping; "(-)0.40" is negative;
  ₹, Rs., /- ignored. "12,34" is rejected as malformed.
- **Added 2026-11-09 (real photos):**
  - Two rate columns (incl. and excl. tax): the one that makes qty × rate =
    amount is used. A "Gross Amt" column is the value before discount
    (discount = gross − amount). A discount as big as the amount is a
    misread and is dropped — never posted.
  - Tally quantities "30- 0 KG" mean 30 kg. The serial number and sizes in
    the item name ("10 Kg") are not used as qty/rate. Garbled numbers such
    as "1.275 09" (₹1,275.09) are tried only when arithmetic then confirms
    exactly one reading. A short note under an item ("1 BAG TOUCH") joins
    its description.
  - **Amount in words** ("Rupees Nine Thousand Three Hundred Seventy Two
    Only", lakh/crore, paise; one OCR slip per word allowed): becomes the
    bill total when the same figure is printed or the bill adds up to it;
    "Tax Amount (in words)" corrects CGST/SGST (or IGST) the same way. A
    round-off printed without its figure is the remainder under ₹1.
  - The **supplier's GSTIN is never one printed in the buyer's box** ("Bill
    to", "Buyer", "Consignee", "Ship to"; not "Buyer's Order No"), even when
    the seller's own GSTIN is unreadable. The seller's **PAN** (labelled
    "PAN") is read; a known supplier whose GSTIN contains it is matched.
  - Bill number by financial-year form ("26-27/11786") when its label is not
    read; OCR look-alikes in the day of a date ("G-NOV-26" → 6 Nov).
  - In the app, each line read from a bill shows the bill's own figures
    ("Bill says: 30 kg × ₹1,011.00 = ₹30,330.00") and turns red when the line
    as entered no longer matches.

- **No GST on the bill** (`chargesNoGst`): no CGST/SGST/IGST amount and no
  line rate read, and the line amounts add up to the total (±₹1) — or, with
  no seller GSTIN, nothing to compare. The draft then becomes a No GST bill:
  every line 0%, no input credit; items' own rates are never filled in. A
  GST bill whose tax could not be read is not taken as tax-free.
- **Matching bill text to items**: a remembered text (same supplier first)
  wins and is shown as "same as an earlier bill"; otherwise the word score
  (≥ 60 and a clear winner). Words also match their abbreviation, a
  one-letter slip in words of 4+ letters with the same first letter
  ("kaaju", "suger"), the industry pack's synonyms ("kaju" = "cashew",
  "badam" = "almond") and grades written apart ("W-320" = "W320"). A name
  match is shown "check this" on the line and listed before posting; the
  owner's choice is remembered on posting.

## R22. Stock classes and stock audit

Inventory is reported and counted in classes (AS-2 / Schedule III):
**Raw materials, Packing materials, Semi-finished (WIP), Finished goods,
Traded goods.** The owner can set the class per item; otherwise:

- made here (or made & bought): used in another recipe → semi-finished,
  else finished goods;
- bought: category containing "pack" → packing materials; used in a recipe →
  raw materials; sold as it is (has a selling price or sales) → traded goods;
  otherwise raw materials.

**Stock count (audit)**: count one class at a time (optionally hiding the
book quantity — blind count). Only items with a typed count are changed;
the differences are saved together in one transaction (all or none) as
count adjustments (R3): shortage out at batch cost (FEFO/FIFO), extra in at
the current planning cost. An item with no known cost stops the whole save.

## R22a. A count taken in later (Wi-Fi sync)

A count made on a helper reaches the main device later. It applies *as of
when it was counted*: adjustment = counted − (stock from movements posted at
or before the count time). Movements posted after it (a sale on another
device) stay on top. Example: book 100, helper counts 90, then main sells 5,
then sync → 85 (not 90). If main sold the 5 before the count → 90.
Every movement carries the wall-clock time it was posted (schema v27; a
helper's entries keep the helper's time); older rows count as "before".

**Closing stock** in the accountant export is grouped by class with a
subtotal per class; each item is rounded to paise first, so the subtotals
add up exactly to the total.

## R23. Stock report (where stock came from and went)

Built only from the stock ledger (`stockSummary` in rieki_core), for a period
start ≤ date < end:

- **At start** = every movement before the period start (qty and value).
- Each movement in the period goes to one flow: Bought (purchase), Made
  (production in), Returned by customers (sales return), Starting stock
  entered (opening), Sold, Used in production, Returned to supplier,
  Written off (wastage), Stock count difference (count found more or less).
- A **reversal** (cancelled or edited bill, batch, sale) counts in the flow it
  undoes, so a cancelled purchase nets out of Bought.
- **At end** = at start + all flows. This equals the ledger's on-hand
  quantity and value at the period end exactly (tested).
- Values are at cost (the batch cost the ledger used), not at selling price.
- **Lost** = value written off + count shortages. A count excess does not
  cancel out wastage.
- **Not moving**: stock on hand at period end whose last movement is 30 or
  more days before the period end; sorted by value stuck.
- **Production vs recipe**: per material, the sum over the period's batches
  (not reversed) of actual − recipe quantity, valued at the actual cost per
  unit paid in those batches.
- Excel (accountant export): "Stock summary" (per item, grouped by stock
  class; value totals are sums of rounded rows, and the end total equals the
  Closing stock sheet) and "Stock movements" (every movement, oldest first,
  with its source document).

## R23a. Stock proof (one item)

Tap an item in Stock: every movement behind its stock, oldest at the
bottom, each with its document (bill, purchase, batch, return, count,
write-off, opening) and the **balance after it**. On top: In (all + rows) −
Out (all − rows) = closing. Closing must equal the ledger's on-hand; if it
ever does not, the screen says so in red (it is a bug — report it).

## R9a. Bill discount (sales)

- The cashier gives a discount on the whole bill: **₹ flat** or **% of the
  bill**. The bill amount is the sum of line amounts (qty × price, as entered:
  incl. GST for MRP-style prices). A percent is rounded to paise. A discount
  below zero, over 100 %, or over the bill is refused.
- The discount is shared over the lines in proportion to each line's amount,
  rounded to paise; the largest line takes the remainder so shares add up
  exactly. Each share is stored as that line's discount, so GST is charged on
  the discounted price (GST Act s.15(3): discount shown on the invoice).
- Printed bill: "Discount given (in the rates above)". On edit, the bill comes
  back with its discount as ₹ flat.

## R24. Day-wise summary

Per calendar day with any activity: bills (not cancelled), billed incl. GST,
the R12 profit & loss for that day (sales net of returns, cost, commission,
stock lost, expenses, net profit), money received by mode (bill payments and
dues paid), money paid out by mode (suppliers + expenses), purchase bills
entered, and cash drawer change = cash in − cash out. Also an Excel sheet
"Day-wise" in the accountant export.

## R25. Packing labels (FSSAI / Legal Metrology)

From data Rieki already has; confirm the final label with the business's
FSSAI consultant.
- **Ingredients**: the recipe's ingredients (packing materials left out),
  heaviest first by weight going in; unknown weights last; a sub-recipe
  lists its own ingredients in brackets. The owner may type their own text.
- **Allergens** ("Contains"): FSSAI list (gluten, milk, tree nuts, peanut,
  egg, soy, fish, crustacean, sulphite). The product's own setting wins;
  else gathered from its recipe — each ingredient's setting, else a guess
  from its name (food pack word list). "None" can be chosen explicitly.
- **Net quantity** of one pack (qty + g/kg/ml/l/pcs).
- **MRP** (incl. all taxes): the owner's MRP, else selling price per stock
  unit × stock units in the pack × (1 + GST), to paise.
- **Unit sale price** (Legal Metrology 2022): under 1 kg / 1 l → ₹ per g / ml;
  over → per kg / l; by count → per piece when more than one; not printed
  when the pack is exactly 1 kg / 1 l / 1 piece. Rounded to paise.
- **Batch**, **packed on** (batch date), **use by** = batch expiry, else
  packed on + shelf-life days.
- Maker (legal name or name) + address, FSSAI licence no., customer care
  (phone / email), storage text, veg / non-veg mark, barcode (GTIN; EAN-13 /
  EAN-8 / UPC-A when the check digit is right, else Code 128).
- Paper: one label per page (label printer 50×25, 75×50, 100×50, 100×75 mm)
  or A4 sticker sheets (12 / 21 / 65), with "start at sticker no." for a
  used sheet. Small labels (50×25, 65-per-sheet) carry name, mark, net qty,
  MRP, unit price, batch, dates, FSSAI no. and barcode.

## R26. Changing an item's stock unit

Stock quantities carry no unit of their own: they are in the item's stock
unit. Renaming the unit (kg → pcs) without converting would read 99 kg as
99 pcs at the kg cost, so a unit change on an item with stock converts it:

- 1 old unit = *factor* new units, found from standard links (kg ↔ g) and the
  item's conversions (1 pcs = 50 g → 1 kg = 20 pcs).
- Each open lot leaves in the old unit (`unitChangeOut`) and comes back in the
  new one (`unitChangeIn`) with qty × factor at the **same value**; expiry,
  batch number and dates are kept. The ledger only grows; old bills keep
  their units. Example: 99 kg worth ₹34,189.20 → 1,980 pcs worth ₹34,189.20.
- The last unit cost restarts from the `unitChangeIn` (earlier receipts are
  in the old unit). In the stock report the change is its own line,
  "Unit changed", with zero value.
- Cost per unit, the selling price and the low-stock alert are converted when
  the owner did not change them in the same edit (price ÷ factor, alert ×
  factor, rounded to 6 decimals); a recipe's overhead per unit too.
- Refused, with what to do: stock but no way to convert (add a conversion or
  count to 0), stock below zero (count first), a recipe that would no longer
  convert, or on a helper device (change it on the main device; sync helpers
  first).

## R26a. Selling prices typed including GST

Prices are always **stored before GST**; costing, margins and profit use that.
Settings → GST "Selling prices I type include GST" (on by default) changes
only typing and showing: typed ₹35 at 5% is stored as
round6(35 ÷ 1.05) = 33.333333, and the bill price round2(33.333333 × 1.05) =
₹35.00 again — exact for every rate and any paise price. Profit per piece is
worked out on ₹33.33. A GST-registered (regular) business cannot issue a bill
without GST on a taxable item; composition gives a Bill of Supply, exempt items
use 0 %.
