# 01 — Product spec

## Problem
Small businesses don't know their true cost per unit, so prices are guessed,
profit leaks through wastage, price rises and overheads, and P&L/ROI is only
known (if ever) when the accountant closes the year.

## Promise
"Know your real cost and profit on every product, every day — even offline."

## Who (in order)
1. Food manufacturers: bakery, snacks/namkeen, sweets, pickles, masala.
2. Resellers / retail (core minus production).
3. Restaurants & cloud kitchens (stock deducted at sale).
4. Cosmetics/soap/candles/ayurveda, garments, electronics assembly, furniture…

## Positioning vs market
| They | Gap we fill |
|---|---|
| Tally / Busy / Marg: accounting-first, dated UI | Costing-first, modern UI; we *post to* Tally instead of replacing it |
| Vyapar / myBillBook: billing-first | Real production & recipe costing |
| Petpooja: restaurant-only | Batch manufacturing + all industries |
| Craftybase / Katana / MRPeasy: USD, cloud-only, no GST | Indian, offline-first, GST, Tally |

## Principles
- **Accuracy first.** Deterministic engine, exact arithmetic, golden tests.
- **Honest numbers.** Show contribution margin (always accurate) separately
  from full cost (depends on overhead allocation). Show markup *and* margin.
- **Plan vs actual.** Recipes are standards; production records actuals;
  stock counts reveal variance. That is how approximate recipes become accurate.
- **Offline-first.** Every device has its own database and works without internet.
- **Proud UI.** Calm, premium, fast. Every number explainable with one tap
  ("how was this calculated?").
- **AI assists, never calculates.** AI drafts inputs (invoice photo → purchase
  draft) and explains; the engine computes. Users confirm before posting.

## Modules (v1 scope in bold)
1. **Setup**: business type, GST scheme (regular / composition / unregistered),
   state, industry pack.
2. **Items & units**: purchased / manufactured / both; unit conversions;
   tracking: none / batch(+expiry) / serial(+warranty).
3. **Suppliers & purchases**: landed cost (freight, discounts, GST rules),
   batch/expiry, price history, lead time.
4. **Recipes / BOM**: sub-recipes, wastage, expected output, live cost rollup.
5. **Production**: planned vs actual consumption and output, variance.
6. **Pricing**: markup/margin, channel prices (commission), rounding, MRP check.
7. **POS / billing**: GST invoice, thermal print, UPI, offline.
8. **Costs & P&L**: overhead pools & allocation, P&L, break-even, ROI, payback.
9. Reorder guidance (avg daily usage × lead time + safety stock).
10. Tally sync (XML over HTTP :9000), AI invoice capture, cloud sync, owner
    web/mobile dashboard, more industry packs.

## Out of scope (v1)
Full double-entry accounting & GST return filing (Tally does this),
e-invoice IRN (only > ₹5 cr turnover; design for it), payroll.
