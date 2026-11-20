# 04 — Industry packs

A pack is **configuration only** (a JSON/Dart data file). It never adds `if
industry` code. When a pack needs something the core can't do, add a general
capability to the core and switch it on here.

## What a pack contains
- Terminology: what the app calls a formula ("Recipe", "BOM", "Formula") and
  a production run ("Batch", "Job", "Work order").
- Default units and item categories.
- Capability switches: expiry, warranty, serial numbers, variants,
  dimension units, sale-time deduction (restaurant), percentage formulas.
- Default wastage %, default GST rates per category (user-editable).
- Starter templates (sample items and formulas).
- Dashboard/report presets.

## Packs and rollout
| # | Pack | Switches on | New core capability needed |
|---|---|---|---|
| 1 | Food manufacturing | batch, expiry, wastage, recipes | — (defines the core) |
| 2 | Reseller / retail | batch optional, no production | — |
| 3 | Restaurant / cloud kitchen | recipes deducted at sale | sale-time consumption |
| 4 | Cosmetics / soap / candles / ayurveda | batch, expiry | percentage formulas |
| 5 | Garments | variants, cutting wastage | item variants (size/colour) |
| 6 | Electronics assembly | serial, warranty, exact BOM | serial tracking, alternate parts |
| 7 | Furniture / printing | dimension units | area/length costing |

## Quality bar before a pack ships
1. Owner-verified golden cases for that industry pass.
2. At least one real business has used it daily for 2 weeks.
3. Starter templates reviewed by someone from the industry.

## Words on screens

Each pack also carries the words its screens use: `formulaTerm` (Recipe / Kit / BOM),
`runTerm` (Batch / Assembly / Work order), `inputTerm` (ingredients / items /
components), `productExamples` and `runExample` (hint text in New recipe).
No screen hard-codes food words.

## Shop / trading (any goods) — pack `shop` (2026-11-19)

The default for "I resell products": buy ready goods, sell with margin. No
recipes or production, no food questions, the basic packing label, no expiry
by default, warranty available. Food resellers (grocery, sweets, dry fruits)
choose **Food & grocery shop** (pack `retail`, unchanged id), which keeps the
FSSAI number on bills and the veg / non-veg mark. Without the Making module a
bought item is "Traded goods", never "Raw materials".
