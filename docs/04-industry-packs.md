# 04 — Business switches (was: Industry packs)

**Decided 2026-11-26 (owner):** Rieki has **no industry list**. Any business
that deals in goods uses the same app; what differs is handled by **modules,
business switches, item types and units** — all general. Industry names exist
only in marketing (website pages per trade for search), never in the app.
Rule 5 still holds: no `if (industry == …)` anywhere.

Status: release 1.2 — core done (`business_switches.dart`, tests prove every
old pack gives the same behaviour); schema v29 `businesses.switches` done
(null = from the old industry; 1.1.3–1.1.5 books tested); setup screen done
(4 steps: business + how you work → what applies → GST → start; saves the
switches and the closest old `packId` for devices on an older Rieki).
Item form ("What is this item?") and Settings → Features (switches,
words; industry dropdown removed) done. Phone tests and owner check next.

## 1. Modules (unchanged, `rieki_core/lib/src/modules.dart`)
Billing (always offered) · Stock · Making · Costing · Labels · Credit.
Switching on a module switches on what it needs; switching off only hides.

## 2. Business switches (new)
Saved per business; all can be changed in **Settings → Features**.

| Switch | What it turns on | Default |
|---|---|---|
| How you work: *Buy & sell* / *Make* / *Both* | Make or Both → Making + Costing modules | asked in setup |
| Keep stock | Stock module | on |
| I sell food | FSSAI licence on bills and labels, veg / non-veg mark, ingredients, allergens, use-by; food name matching on supplier bills ("kaju" = cashew); packed / loose question | off |
| Expiry dates | New items get batch + expiry tracking | on with "I sell food", else off |
| Serial / IMEI numbers | Serial tracking available on items | off |
| Warranty | Warranty months on items and bills | off |
| Credit customers (udhaar) | Credit module | asked in setup |
| Packing labels | Labels module | asked in setup |

"I sell food" is a **compliance switch** (FSSAI), not an industry: a bakery, a
kirana and a dry-fruit packer all switch it on. It replaces `LabelRules`
being chosen through a pack (food rules vs basic Legal Metrology rules).

## 3. Words — "What do you call it?" (Settings → Features)
A fixed list (no free typing, so screens and printouts stay clean):

| Choice | Formula | One run | Goes into it |
|---|---|---|---|
| **Recipe** (default) | Recipe | Batch | ingredients |
| Formula | Formula | Batch | materials |
| Bill of materials | BOM | Work order | components |
| Design | Design | Production run | materials |

Hint texts (product and run examples) become neutral ("Product A — 1 batch
makes 40 pieces") or follow the chosen words. No screen hard-codes food words.

## 4. Item types — "What is this item?" (item form)
One question replaces the separate kind + stock class choice. Stock class
stays as an override under **More options** (docs R22).

| Item type | kind | Stock class | Stock |
|---|---|---|---|
| Goods I buy and sell | purchased | traded | tracked |
| Raw material | purchased | raw material | tracked |
| Packing material | purchased | packing | tracked |
| Product I make | manufactured | finished | tracked |
| Semi-finished | manufactured | semi-finished | tracked |
| Service / no stock | purchased | — | not tracked (R11a) |

Types shown follow the modules: without Making, only *Goods I buy and sell*,
*Packing material* and *Service / no stock*. "Both" (made and bought) stays
possible under More options.

## 5. Units (unchanged engine, `units.dart`)
General dimensions: weight (mg, g, kg, quintal, tonne), volume (ml, l), count
(pcs, dozen), length (mm, cm, m, inch, ft), area (sq m, sq ft), and per-item
pack units (box = 12 pcs, bag = 50 kg). Each item has one base (stock) unit;
the unit list in the item form shows the common ones first (pcs, kg, g, l,
ml, m; a maker that sells food starts with kg, everyone else with pcs) — no
per-industry list. Makers' new items keep batches; sellers' don't (expiry
works without). Second selling unit with its own price:
release 1.3.

## 6. Setup (one screen, replaces "What do you do?" + "Which industry?")
1. Business name.
2. How do you work? Buy & sell goods · Make products · Both.
3. Tick what applies: keep stock · I sell food · expiry dates · serial / IMEI ·
   warranty · credit customers · packing labels.
   (With "I sell food": veg / non-veg / both, packed / loose / both, FSSAI no.)
4. GST details (unchanged).
5. "Your Rieki is ready" + How you will use Rieki (unchanged).

## 7. Old books (migration, schema v29)
`businesses.packId` stays (never deleted). On first open the saved pack is
turned **once** into switches; nothing else in the book changes:

| Old pack | Switches |
|---|---|
| food | I sell food, expiry, words = Recipe |
| retail (Food & grocery shop) | I sell food, expiry, warranty, words = Recipe |
| shop | warranty, words = Recipe |
| electronics | serial, warranty, words = Bill of materials |

Modules already saved stay as they are (null = defaults from the switches).
A migration test with a book from each pack proves it.

## 8. Later general capabilities (switch on, never per industry)
Item variants (size / colour) · percentage formulas · sale-time consumption
(recipes taken at sale) · area / length costing · alternate parts.
Each is a general switch when built.

## Quality bar for a new capability
1. Owner-verified golden cases pass.
2. One real business uses it daily for 2 weeks.
3. Someone from a trade that needs it has reviewed the screens.
