# 00 — Master plan (architecture + roadmap)

The one place for direction, architecture and the roadmap. Started
2026-11-18 with the owner. **Change this file when a decision changes, and
date it.** `05-roadmap.md` is the history of finished work; new roadmap items
go here.

Background research (read only when needed):
- `reports/Mumbai food software market plan.md` — market, pricing, cloud vs offline, marketing
- `reports/Universal modular product strategy.md` — industries, modules, multi-location GST, architecture gaps
- `research_notes/…` — the detailed notes behind both reports

Backup taken before this plan: `~/Softwares/rieki-backups/2026-11-18_v1.1.4/`
(full git history bundle + working tree, keys excluded; MD5SUMS inside; HEAD 1f1e2e5, app 1.1.4+6).
(`reports/` and `research_notes/` exist only on the Linux PC — not in git.)

---

## Status now (updated 2026-11-27 — keep this section current)

**Live:** **1.5.0 (vc 10, schema v33)** — sent to Play production
2026-11-27 (Google review; `tool/play_release.py`), Linux 1.5.0 on
rieki.app/downloads, website (staff logins, units, price suggestions), GitHub
pushed. Contains 1.3 (units with own price R1b, price suggestion R8a, hold
bill, helper bill-discount sync fix), 1.4 (permanent uids, per-entry
confirmation, made on — docs/08), 1.5 (staff logins, rights, ask-the-owner,
Activity, made by — docs/09), English-only wording, phone "More" fix for
cashiers. **Before:** 1.2.0 (vc 8, v29), 1.1.5 (vc 7, v28).
Windows build works on the owner's PC (not published yet).

**Devices:** Pixel 10 Pro = **main** (owner's phone, book "Nisargalahari
Foods"); PC (Linux) and Pixel 6a = helpers. PC timezone fixed to IST.
Backups of each before every install in ~/Documents (`rieki-*-backup-*`).

**Built since 1.5.0 (not released yet, on master):** background serving on
Android (foreground service SyncKeepAliveService — the main phone answers
with the screen off; **Play Console foreground-service declaration needed
before the next Play release**), device names in sync (generic names become
the phone model), several companies in one Rieki (docs/11; one Pro per
company, Free = 1 company), and **2.0 cloud** (docs/10):
server 0.3.0 live at cloud.rieki.app on the shared VPS (mailbox API,
Firebase token check, PostgreSQL + LISTEN/NOTIFY, tests incl. against the
real database); app side built and tested end to end (turn on, recovery
code, sync through the cloud away from the shop Wi-Fi, hand-over, restore on
a new phone). The cloud card stays hidden until the login exists.

**Cloud status (2026-11-27):** server 0.4.0 live; Android login (mobile
OTP / Google, Firebase app com.gajangi.rieki in kazesend-1ebd9, all SHA
keys) done; tried on the 10 Pro ("Test Cloud" company, main) + PC (helper):
sealed copies, PC joined, bills both ways over mobile data. Accuracy under
load verified by `app/test/cloud_stress_test.dart` (docs/10). Real books
stay off the cloud while it is on the shared VPS.

**Pending, in order:**
1. **Release 2.0** (cloud + background serving + companies + device names):
   privacy page, website and Play Data safety text for the cloud (drafts
   from Claude); **owner: Play Console foreground-service declaration**
   (Connected device) and Data safety form; version bump; Play + Linux +
   website after the owner's "yes, push it".
2. Decide where real businesses' cloud runs: own small VPS (stage 1,
   docs/10) before any real or paying book goes on the cloud; optional
   admin status page (counts only).
3. Owner to confirm worked examples SU1 and PS1 (docs/03) → golden cases.
4. Windows zip from the owner's PC → Download page.
5. Decide: a second company's Pro (Play allows one subscription per account
   — separate product or licence file, docs/11).
6. 1.6 Delivery and cash on delivery (uses Delivery role, made_by).
7. 1.7 Charts and dashboard.
Later: Licence v2, variants (size/colour), WhatsApp bill share, Razorpay
buying, iOS; cloud stage 1 (own VPS) before paying cloud customers.
Deferred by owner: desktop photo / scanned-PDF bill reading (2026-11-26:
Android only for now; plan if revived — Linux Tesseract, Windows built-in
OCR, same `BillWord` → `readBill` pipeline). Guided practice tour: tried and
removed (2026-11-22) — guidance stays static (setup "How you will use Rieki"
+ Home checklist).

**Cloud — decided 2026-11-27** (§2, docs/10): optional and off by default,
mobile OTP / Google login through Firebase (project kazesend-1ebd9 for now),
the main device keeps the master book and the cloud only relays, end-to-end
encryption from the start, the shared VPS for now (own VPS before paying
cloud customers), scaling by stages (docs/10).

---

## 1. Vision and promise

**Buy → Make → Pack → Sell → Know real profit.** Highly accurate stock and
cost, simple enough for a shop owner, works fully offline.

Selling point (owner, 2026-11-18): **accuracy**. Rivals show wrong closing
stock (seen at a 12-shop restaurant POS customer: opening 5, sold 2, closing 9;
late deductions; 1 billed, 2 deducted). Rieki: *Opening + In − Out = Closing,
every time, with proof.* Do not name rivals in marketing.

Do **not** advertise accuracy until Phase 0 passes.

## 2. Decisions log

| Date | Decision |
|---|---|
| 2026-11-18 | Fully offline operation **plus cloud sync** (later). Cloud work starts only after a separate discussion. |
| 2026-11-18 | Server direction: PostgreSQL on a **separate** Debian VPS (not the shared one), Docker, `sync.rieki.app` hostname, off-site backups (pgBackRest), no Redis at the start. |
| 2026-11-18 | Encryption is a late stage, but the design must not block end-to-end encryption (server orders and stores events by id/sequence, never needs to read contents). |
| 2026-11-18 | **Modular inside, focused outside**: one app, modules switched per business; sell to food makers first, expand by gates. |
| 2026-11-18 | Modules agreed: always-on base + Billing, Stock, Making, Costing, Labels, Credit; Team and Locations later. Owner can change modules any time in **Settings → Features**. More features can be added as modules later. |
| 2026-11-18 | UI must feel light: show only what the customer chose. Powerful onboarding and guidance for everyone; protect against human mistakes. |
| 2026-11-18 | Languages and country taxes: design for them now (India tax first); all world languages, taxes and countries later. |
| 2026-11-19 | **No Indian regional languages** (Hindi, Marathi, state languages). Languages come only with selling to other countries (Europe etc.), together with their country packs (Phase 6). English only until then. |
| 2026-11-18 | Pricing: charge for **scale, not modules** (Free already has every module on one device). Free ₹0 · Pro ₹3,499/yr (₹399/mo) · Business ₹6,999/yr (₹799/mo) · extra location +₹2,499 · extra device +₹999 — all incl. GST. Existing subscribers keep ₹1,999/₹249. **Not yet approved for release** — accountant must confirm GST position first. |
| 2026-11-22 | Guided practice tour with example data removed; onboarding guidance stays static (setup flow + Home checklist). Released 1.1.5. |
| 2026-11-26 | Bill reading from photos / scanned PDFs stays **Android only** for now (desktop shows "use the phone"). Code on private GitHub; Windows builds on the owner's Windows PC. |
| 2026-11-26 | **Android first.** The phone is the main app and Play is the main way to get paid (Pro subscription already built). Windows/Linux are companions (counter / office PC) linked by Wi-Fi sync; desktop Pro by licence file issued by hand (payment by UPI/bank) until rieki.app online buying is worth building. Website and Play text say so. |
| 2026-11-26 | **Price stays Pro ₹1,999/yr (₹249/mo), 14-day trial** for now. The 2026-11-18 Pro ₹3,499 / Business ₹6,999 plan is on hold until there are paying businesses. Ask the accountant whether ₹1,999 is GST-inclusive. |
| 2026-11-26 | **Cloud starts on the shared VPS** (147.93.154.254: 4 vCPU, 7.8 GB, load ~0.1; disk 80% used — clean up first, with owner OK per item) with limits: own Postgres database + user, own API service with a memory cap, only Rieki's folder/nginx file, backups off the server. **Move to its own VPS** (2 vCPU / 4 GB / 80 GB, India region, e.g. DigitalOcean Bangalore) before real customer books go to the cloud, at ~200 businesses, or when RAM/disk passes 85%. Replaces "separate VPS from day one" (2026-11-18). |
| 2026-11-26 | Staff logins / roles / delivery person are **Pro only** (Free = owner alone). Charts and dashboard move after Team and Delivery (1.7). |
| 2026-11-26 | **No industry list in the app.** Wide audience (any business that deals in goods, GST or Bill of Supply), like myBillBook; costing stays free (our edge). Setup asks how you work (buy & sell / make / both) + switches (stock, I sell food = FSSAI rules, expiry, serial/IMEI, warranty, credit, labels); items get one "What is this item?" type; words picked from a list (Recipe / Formula / BOM / Design). Industry names only on the website. Design: docs/04. |
| 2026-11-27 | **Cloud decisions (owner):** cloud sync is **optional, off by default** (offline Wi-Fi sync stays free and the default; privacy page, Play data safety, website and rule 8 change in the same release); owner login by **mobile number + OTP** (needs an SMS provider with DLT registration), other devices join by QR; **the main device keeps the master stock, the cloud only relays** encrypted entries (same model as Wi-Fi); **real books only after end-to-end encryption** (test businesses first). E-way bill / IRN: record numbers now, portals later. Starts on the shared VPS with limits (2026-11-26), own VPS before real books. |
| 2026-11-27 | **Cloud login provider (owner):** Firebase Authentication (phone OTP — Google sends the SMS, no DLT registration of our own — and Google sign-in), as already working in KazeHR. **For now the existing Firebase project `kazesend-1ebd9` is shared**; the owner creates a separate Rieki project in a few days and Rieki moves to it before real businesses use the cloud. Keys stay in ~/AndroidKeys, never in git. Firebase starts in the app only when a business turns cloud on (no network calls otherwise). |

## 3. Who we sell to (in order, each with a gate)

| Stage | Sell to | Gate to move on (estimates) |
|---|---|---|
| 0 | Current users | Phase 0 accuracy tests all pass |
| 1 | Owner-run sweet & farsan makers (Mumbai/MMR, face to face) | 50 paying; 40% weekly active at day 90 |
| 2 | + bakery, pickle, masala makers | 150 paying; 70% renewal; support < 8 h/week |
| 3 | Food repackers → caterers (production) → dairy & beverage | 400 paying; each segment 30 paying in 6 months |
| 4 | Candles, soap → cosmetics (after compliance review) | 1,000 paying |
| 5 | Trade pilots: hardware → agri inputs → garments | Each: 10 interviews, 5 prototype users, 3 paid pre-orders, ≥80% workflow already served |
| 6 | Any small business (optional) | 1,500 paying; support hire; channel payback < 12 months |

Avoid for now: pharmacy, jewellery, dine-in restaurants (tables/KOT), clinics.
Stop rule: a gate missed two quarters in a row → stop expanding, fix the stage.
Locations module gate: ≥10 paying customers ask, 5 agree in writing to ₹6,999.

## 4. Architecture

### 4.1 Architecture at 1.1.4 (schema v26; now 1.1.5, v28 — see Status now)

```
Screens (Flutter: Android, Windows, Linux)            app/lib/features (36 files)
   ↓
Services (sales, stock, production, returns, sync)   app/lib/data
   ↓
rieki_core — all maths, exact Rationals, golden tests packages/rieki_core
   ↓
SQLite per device (Drift, 33 tables)                 app/lib/data/db.dart
   ↕
Wi-Fi sync: one main book + helpers (outbox replay)  app/lib/sync, docs/07
```

Strong: exact maths, append-only ledger with FIFO/FEFO lots, full offline,
one codebase, signed offline licences, encrypted LAN sync.
Weak: sync faults (§6), local ids differ between devices, single location
everywhere, no users/roles, English only, food logic and words leak into
shared code (`label.dart`, `india.dart` cleanFssai, screen words, food as the
fallback pack, state defaults to 27).

### 4.2 Target

```
Screens — built from a screen registry; each screen belongs to a module
   ↓  (hidden when the module is off; never deletes data)
Guides & checks layer — "complete this first", warnings, onboarding
   ↓
Services
   ↓
rieki_core
   ├─ engine: money, units, ledger (+ location later), costing, pricing
   ├─ modules: list, dependencies, entitlements (plan limits)
   ├─ tax: TaxRegime interface → India GST pack first (country packs later)
   └─ packs: industry presets = words, units, fields, labels rules, defaults
   ↓
SQLite per device — permanent uids on records (later), location columns (later)
   ↕
Sync: same outbox events over Wi-Fi now, over cloud later (PostgreSQL relay)
```

Project rules stay: all maths in core (rule 2), append-only ledger (rule 4),
no industry code in core (rule 5), privacy rule 8 changes only by owner decision.

### 4.3 Modules

| Module | Contains | Needs |
|---|---|---|
| Base (always) | Business, items, customers, tax, backup, settings | — |
| Billing | Bills, payments, returns, printing, discounts | Base |
| Stock | Purchases, batches, expiry, counts, stock reports | Base |
| Making | Recipes, production batches, wastage | Stock, Costing |
| Costing | Real cost, margins, profit reports, price suggestions | Base (purchase prices) |
| Labels | Packing labels, barcodes | Base (+ Making for ingredients) |
| Credit | Customer and supplier dues, reminders | Billing or Stock |
| Team (later) | Staff PIN, permissions, audit by person | Permanent ids |
| Locations (later) | Branches/godowns, transfers, per-location stock & numbering | Permanent ids; cloud for different networks |

Rules: a module switches on what it needs; switching off only hides; existing
books get every module they already use; Free = any modules on 1 device.
Billing without Stock uses non-stock lines (R11a) — never negative stock
(`ledger.dart` settle is unfinished).

### 4.4 Onboarding and guidance

- Onboarding asks plain questions, not settings: *What do you do? (only bills / buy & sell ready goods / make & sell) · Track stock? · Know real profit? · Print packing labels? · Credit customers?* → "Your Rieki is ready: …". Goal: first real bill or recipe in 5 minutes. Advanced things appear when needed (e.g. second shop → Locations).
- **Complete this first**: every task shows a checklist of what is missing with a direct fix button (e.g. batch: recipe ✓, ingredient price ✗ [Add price], stock short ✗ [Add purchase] → Start locked). After fixing, return to the same screen with nothing lost. Build on the Home checklist and "?" help.
- **Human-error protection**, three levels:
  - Stop (records would be wrong): sell beyond stock, missing GST, duplicate supplier bill, wrong FY date.
  - Warn (unusual): price below cost, quantity 10× usual, g vs kg slip, expired batch, discount above limit.
  - Recover: cancel/reverse with reason, history kept, nothing silently deleted.
  - Few warnings — stop only for wrong data.
- Test with 5 real owners using it without help; fix where they get stuck.

### 4.5 Languages

- **Owner decision 2026-11-19: no Hindi / Marathi / state languages.** English only in India. Languages arrive with other countries (Europe etc.) in Phase 6, per country pack.
- When that starts: move every screen string into translation files (Flutter `gen-l10n`, ARB), help texts and pack words included; language per printed document; locale number/date/currency formatting; fonts per script.
- Until then: keep new screen text in one place per screen (easy to move later), no string building that breaks in other languages.

### 4.6 Country taxes

- Core gets a `TaxRegime` interface: tax lines per item/date/parties, invoice rules (number length, required fields, words), rounding, return summaries.
- **India GST** becomes the first regime (CGST+SGST/IGST, composition, HSN, dated rates — rates changed 22 Sep 2025, so rates are data with dates, not code).
- Country pack = tax regime + currency + number format + invoice rules + accounting export. Later candidates: VAT (UAE/GCC), UK VAT, US sales tax (hardest), Nepal/Sri Lanka. Only when there is demand.
- Golden tests per regime, owner/accountant-verified.

### 4.7 Sync and cloud (cloud = later, after discussion)

- Keep one main book + outbox (FIFO needs one order). Cloud carries the same sealed events; Wi-Fi stays as fallback; billing never waits for internet.
- Before cloud: permanent ids, per-entry confirmation (helper deletes only confirmed entries — fixes fault 4), protocol version in messages, send changes not the whole book.
- Server: PostgreSQL on separate Debian VPS; API stateless in Docker; `business_id` on every row; config in Git; secrets in env; pgBackRest continuous + daily off-site, 7 daily / 4 weekly / 12 monthly; monthly restore test. Growth: 1 VPS (≤1k businesses) → split API/DB → 2+ API + standby (+Redis if needed) → Patroni cluster. Migration: build from Git, restore, replicate, short pause, promote, move DNS, keep old 7 days.
- Rule 8, website, privacy policy, Play listing + Data safety, in-app notice all change in the same release as cloud.

## 5. Roadmap

Status: ✅ done · 🔨 doing · ⏳ next · ○ later

### Release roadmap from 2026-11-26 (the order to work in)

Each release: tests → phone test (6a) → owner check → Play only on the
owner's "yes, push it" → Linux/Windows packages → website update on the VPS
(`tool/deploy_website.sh`, touches only /var/www/rieki). The phases further
below keep the detail; this list is the order.

**1.2 — Shops and Windows** ⏳ next
- ✅ **Business switches instead of industries** (docs/04): core switches +
  item types + word choice (tests) → schema v29 + migration test (a book
  from each old pack) → one-screen setup → item form "What is this item?"
  (stock class under More options) → Settings → Features switches + words.
- ✅ Items list for shops "Buy ₹6 · Sell ₹10".
- ✅ Pairing a computer without a camera (it shows its QR, the main phone scans).
- ✅ Sync within seconds: after each helper entry, and when the main book
  changes (`/wait`); main shows last sync per device (docs/07).
- Phone tests on the 6a + owner walk-through of setup / item form / Features.
- ✅ Sync edge cases (§6) and smoother sync: no "wait, syncing" refusals, no
  false "changed while syncing", unchanged book not resent; devices renamed
  on the main (tap the name).
- Besan Ladoo repair on the desktop book (owner's yes, app closed, backup first).
- ✅ (2026-11-26, deployed) Website: "Android first" (phone is the main app, PC is the companion via
  Wi-Fi sync) on home + download; Windows download with SHA256 (owner brings
  the zip); pricing page confirms ₹1,999 and how desktop buyers get a licence.
- ✅ Play: 8 screenshots led by a shop (Shree Traders), feature graphic for
  small businesses, listing text + 1.2 release notes in branding/play/LISTING.md
  (not uploaded).
- ✅ Version 1.2.0 (build 8): Play bundle (upload key) and Linux packages
  built in app/build — **not uploaded / not published**; waits for the owner's
  walk-through and "yes, push it". Still open: Windows zip (owner's Windows
  PC), 6a update, GitHub push (owner said not now).

**1.3 — Selling better**
- ✅ Second selling unit with its own price (docs R1b, schema v30
  `item_unit_prices`, synced): item form "Also sold by" (asks what 1 box
  holds), billing tile shows every price and asks the unit on tap, items list
  shows them.
- ✅ Price update suggestion when cost goes up (docs R8a): after posting a
  purchase, "Costs went up — check your prices" for bought items and the
  products made from them; keeps the margin, rounds up; owner ticks.
- ✅ Hold bill: "Hold" parks the bill on this device (schema v31
  `held_bills`, never synced, kept through take-ins), "Held (n)" resumes or
  deletes; resuming holds the open bill first.
- ✅ Fix (bug since bill discounts, R9a): a helper's bill-level discount was
  not in the sync format, so the main took the bill in without it. Now sent
  (`billDisc`, `billDiscPct`); older devices send none = as before.
  **Update the main device first.**

**1.4 — Foundation (Phase 4 step 1, no cloud)**
- ✅ Built 2026-11-26 (steps 1–4 of docs/08): permanent `uid` on
  every synced record (v32), entries carry uids (`_uids`, main resolves and
  adopts them), per-entry confirmation + helper shows what the main held
  back, "Made on" on documents. Not installed yet; release with 1.5.
- Design: **docs/08-foundation.md**: permanent `uid` on
  every synced record (schema v32), entries name records by uid (protocol 3),
  per-entry confirmation (fault 4), "Made on" device on documents. Sending
  only changes moves to 2.0 (cloud).
- Migration test fixture for the schema change. Needed by 1.5, 1.6 and cloud.

**1.5 — Team: staff logins and rights (offline, Pro only)**
- ✅ Built 2026-11-26 (docs/09): roles/rights in core, staff + approvals
  (synced, PBKDF2 PINs), made_by on documents, "Who is using Rieki?" +
  idle lock, menus by right, Settings → Team (configurable discount limit),
  profit hidden without the right, ask-the-owner for big discounts and bill
  changes, Activity, "Made by … on …". Schema v33. Not installed yet.
- Staff with name + PIN + role; auto-lock; quick switch user.
- Roles (owner can tick rights): Owner, Manager, Cashier, Store/production,
  Delivery. Rights: bill, discount above limit, cancel/return, see cost &
  profit, change prices/items, purchases/stock/production, reports/export,
  settings/staff/backup/Pro. Above a cashier's limit → asks owner PIN.
- Audit log: who did what and when, on every device.
- Licence v2: devices + staff in the licence (old licences stay valid).
  Staff logins are **Pro only** (owner 2026-11-26): Free = the owner alone.

**1.6 — Delivery and cash on delivery**
- Order for delivery from a bill: customer, address, phone, amount to collect.
- Delivery person (role from 1.5) sees only their own orders: address, call,
  map link, amount; marks Delivered / Not delivered / part returned; records
  what was collected (cash or UPI).
- **COD cash is "with the delivery person"** until handed over: the bill is
  paid by the customer, but the cash sits in a per-person *cash in hand*
  balance. At handover the owner/cashier counts it and confirms → moves to
  the shop's cash; short/excess shown and recorded, never silently fixed.
- Delivery report: per person per day — orders, delivered, collected,
  handed over, still to hand over.
- Without cloud the delivery phone syncs when back on the shop Wi-Fi; live
  status while out needs cloud (2.x).

**1.7 — See your business (charts and reports)** (owner 2026-11-26: later, after delivery)
- Home dashboard: today's sales, profit, cash / UPI / credit; 7-day trend.
- Reports with charts: sales by product (donut), payment modes (donut),
  where money goes (materials / expenses / GST), top 10 by profit (bars),
  monthly sales vs expenses (bars), stock value, who owes most (oldest first).
- One Reports page: Today / Week / Month / custom; PDF/share per report.
- Numbers from `rieki_core` only; charts drawn on the device (`fl_chart`,
  offline, no network). Mock-up page for the owner first.

**2.0 — Cloud, step by step** (only after the owner's 5 cloud decisions, §2)
- Rule 8, privacy page, Play Data safety, website, in-app notice change in the
  same release; cloud is opt-in, offline stays free and default.
- Server on the shared VPS with limits (§2, 2026-11-26): own database + user,
  API with memory cap, disk cleanup first, backups off the server.
- Owner account by mobile OTP; one owner → several businesses (each GSTIN /
  shop fully separate, `business_id` on every row); devices join by QR from
  the main device; staff keep device PINs (no cloud accounts).
- Order: encrypted cloud backup → owner phone view (reports from anywhere,
  staff activity) → full cloud sync (delivery phones live while out).
- Move to its own VPS before real customer books are in the cloud.

**Later** ○ — counter hardware (weighing scale, Bluetooth printer), CMP-08;
maker strength (Phase 3); locations (Phase 5); online Pro buying on
rieki.app (Razorpay → licence by email); iOS after Android has paying users;
other countries (Phase 6).

**Business track (alongside)** — accountant: is ₹1,999 GST-inclusive, who
remits GST on Play sales; first 5 paying businesses; owner interviews.

### Phase 0 — Accuracy and safety (🔨 doing)
1. ✅ Safety net: real books from releases 1.1.3 (v23) and 1.1.4 (v26) upgrade to exactly today's tables with data kept (`test/migration_releases_test.dart`; add a fixture per schema-changing release); ledger check inside the sync stress test.
2. ✅ Fix fault 1 (count replay) — schema v27 `postedAt`, R22a. Also fixed fault 5 (found while testing): a helper entry that arrives after a later count is balanced out, not taken off twice (`stock_counts` table).
3. ✅ Fix fault 2 — ids kept per entry in `sync_log.ids` and reloaded on resend (no generation needed).
4. ✅ Fix fault 3 — merged row changes go under the last uid, with `also` = earlier uids.
5. ✅ Sync stress test (`test/sync_stress_test.dart`, main + 2 helpers, 2 seeds): random bills/returns/counts/edits on 2–3 devices with dropped replies at every step; invariants after each round.
6. ✅ Stock Proof (R23a): item screen shows In − Out = closing with a ✓ check, every entry with its document and the balance after it.
7. ✅ Privacy page + Play Data safety note + 06-strategy now say the network is used only for Wi-Fi sync between own devices (owner approved 2026-11-18). Website not deployed yet — goes with the release.
8. ✅ Release 1.1.5 (vc 7) — 2026-11-22: Play production (in review), Linux packages on rieki.app/downloads, website (makers, shops and traders).

### Phase 1 — Modules and onboarding (🔨 doing)
1. ✅ Food cleanup (rule 5): `LabelRules` pack data (food = FSSAI: licence 14 digits, veg mark, ingredients, allergens, use-by; others = basic label); `cleanLicenceNo(s, digits)` replaces cleanFssai; Labels module for every industry; bills/labels print the pack's licence name; setup asks the state (no 27 default; a GSTIN fills it); Home/Items words from the pack. DB column `businesses.fssai_no` kept as the licence number (name only).
2. ✅ Module registry (`rieki_core/lib/src/modules.dart`: needs, switch on/off with dependents, defaults per pack) + `businesses.modules` (schema v27; null = pack defaults, so old books keep everything) + menu, Home steps/tiles/actions, label buttons, credit bills follow modules; Settings → Features. 
3. ✅ Onboarding step "What you need" (profit? packing labels? udhaar?) → `modulesFromAnswers` in core; last step shows "Your Rieki is ready: …". Existing books keep every module (null = defaults).
4. ✅ "Complete this first" (`widgets/needs_first.dart`): batch screen lists each short ingredient with [Add purchase] [Count stock], Record locked until ready, draft kept. Billing short stock: [Record batch] (only with Making) [Add purchase] (bought items) [Count stock]. Purchase needs nothing first. Use NeedsFirst for any new task screen.
5. ✅ Human-error checks (`rieki_core/lib/src/checks.dart`): bills warn on price below cost (Costing on), 10× the usual quantity (median of ≥3 past lines), expired batch — orange notes + "Check before saving"; bills dated after today are refused (helper bills keep their date). Purchases warn on a rate ≥3× or ≤⅓ of last time (g/kg slip), next to the existing duplicate-bill, e-invoice-total and no-expiry checks. Also (2026-11-19): discount above half the bill (warn); purchase dated after today or in another financial year (warn). With Costing off, profit is hidden in billing, bill list, Reports (P&L, break-even, ROI, margins) and the day-wise summary. Desktop menu scrolls on short windows.
6. ✅ Items not kept in stock (`items.trackStock`, `sale_lines.stocked`, R11a) and Billing without Stock: onboarding asks "Do you keep stock?" (non-makers); Billing no longer needs Stock. Stock-only (no Billing) also possible via Features.
7. Licence v2 (plan, device and location limits, offline) — keeps old licences valid.
8. ✅ (2026-11-19/21, from owner testing) Unit change converts stock (R26: same value, lots kept, refused with guidance when it can't convert); prices typed **inclusive or exclusive of GST** (R26a, Settings → GST with a picture; schema v28); veg/non-veg chips keep the FSSAI mark visible; resellers get **Shop / trading (any goods)** with no food questions (food resellers: Food & grocery shop, FSSAI kept); shop help texts and wording; billing shows a shop's new items at once (priceless = "Set price"); shop journey test on the phone (`integration_test/shop_flow_test.dart`).
9. ✅ (2026-11-22) Setup's last step shows **How you will use Rieki** (`widgets/how_it_works.dart`): the everyday flow for this business as numbered steps, in the Home checklist's order (maker: add → recipe → purchase → batch → sell → profit; shop: add → purchase → sell → profit; billing only: add → sell). A guided practice tour with example data was tried and removed at the owner's request (git 4e1c7df) — keep guidance static and in the real book.
10. ✅ (2026-11-22, owner's customer walk-through on the 6a, maker and shop) Purchase asks before Back discards a bill, keeps the cursor on its line, fills the last rate (or the item's cost), shows item matches above the keyboard; every price box (recipe wizard and recipe costing too) types inclusive/exclusive of GST as Settings says (R26a) and margin chips show the margin the rounded price really gives; costs in paise (`inrCost`), big gram stock in kg (`qtyInUnit`), "per piece" (`unitWord`); setup says why Continue is grey and the state list is searchable; Home's New bill stands out only once something has a price; item form shows profit, hides a maker's raw-material selling price behind a link, and a shop gets no kind toggle.

### Phase 2 — Counter strength
Staff PIN + roles + audit log
(after permanent ids), hold bill, weighing scale + weight barcodes, direct
Bluetooth ESC/POS printer, CMP-08 report, GST preset check with CA.

### Phase 3 — Maker strength
Advance orders → production plan, dealer/wholesale price lists,
quotation/challan, purchase orders, nutrition panel (optional).

### Phase 4 — Permanent ids and cloud (after separate discussion)
Permanent uids, per-entry confirmation, protocol versions, delta sync;
then cloud backup → owner phone view → cloud sync; rule 8 + public text changes.

### Phase 5 — Locations
Location in engine (default location for old rows, never rewrite ledger),
transfers (dispatch → in transit → receive, shortage), numbering per location
within 16 chars, per-location prices/reorder/reports. GST: same GSTIN =
delivery challan; different GSTIN = tax invoice (Rule 28). CA confirms before coding.

### Phase 6 — Next segments and countries
Presets per §3 gates; country packs per §4.6 on demand — each with its
languages (§4.5: strings to ARB first), tax regime, currency and formats.

### Business track (parallel)
30 owner interviews, 50-shop billing audit, supplier/CA/FoSTaC partners,
₹25k 90-day budget (ads only after 5 paying), accountant: GST registration +
who remits GST on Play sales. See the market report §90-day plan.

## 6. Known sync faults (runtime-proven 2026-11-18) and fix design

Probe: two books (main + helper) in one test, real services. All in today's
Wi-Fi sync (multi-device only); fault 4 only in a delayed/cloud flow.

| # | Case | Correct | Got |
|---|---|---|---|
| 1 | Helper counts 90 (book 100), then main sells 5, then sync | 85 | 90 |
| 2 | Reply lost; helper made Barfi (id 2) earlier, main meanwhile made Peda (id 2); helper bills 1 Barfi; resend | Barfi 9, Peda 10 | Barfi 10, Peda 9 |
| 3 | Reply lost; helper edits price again (20 → 25); resend | ₹25 | ₹20 |
| 4 | Helper takes a book made before main applied its bill | bill kept | bill gone from helper |
| 5 | Helper sells 3 (unsynced), owner counts 95 on main, then sync | 95 | 92 (sale taken twice) |

Causes and fixes (code in `app/lib/data/sync_service.dart`, `stock_service.dart`, `sync/link.dart`):

1. **Count** replays the counted total (`recordCount` sets stock = counted).
   Fix: the count must apply *as of when it was counted*: adjustment =
   counted − (main stock as of count time), so later sales stay on top.
   Movement `at` is the document date (can be backdated), so add a
   wall-clock `postedAt` to stock movements (schema v27; old rows null →
   treat as before any count). Helper sends `countedAt`. Calculation helper
   lives in core. Test both orders (sale before count, sale after count).
2. **Id map** (`ids` in `replay`) lives only for one call; on resend the
   already-done entries are skipped, so later entries use raw helper ids.
   Fix: persist the map on main (new table `sync_id_map(device, gen, table,
   helperId, mainId)`, written in the same transaction as the entry). Each
   book main sends carries a random **generation**; the helper stores it
   (`this_device.bookGen`) and sends it with its outbox; main loads the map
   for (device, gen). Unmapped ids mean "main's id as of that book" (ids are
   AUTOINCREMENT, never reused). A row `insert` already in the map becomes an
   update (no duplicates on resend).
3. **Merged row changes** in `prepare()` keep the *first* outbox row's uid;
   main skips it as done. Fix: keep the first row's position (order matters
   for references) but use the *last* change's uid; with fix 2, a repeated
   insert becomes an update.
4. Wi-Fi `/sync` replays then snapshots, so not reachable today. Before cloud:
   helper deletes only entries main confirmed; the separate path where a
   problem entry leaves the helper (kept only in main's "Needs attention")
   must show clearly on the helper too.

Fault 5 fix: every count is kept in `stock_counts` (even with no difference;
a helper always sends its counts). After main takes in a helper entry that
happened at t, its movements on an item with a count after t are balanced by
an adjustment at that count's time. Limitation: device clocks must roughly
agree (phones and PCs use network time).

Also from code reading: ✅ "Stop syncing" now counts unsynced entries and offers
"Sync first"; ✅ sync protocol version (`syncProtocol` = 2 in link.dart; a main
refuses a newer helper with "update the main device"). ✅ (2026-11-26) A
normal sync no longer refuses saving: the take-in checks, inside its own
transaction, for entries saved meanwhile — then nothing changes and the next
sync follows 2 s later (a resend is safe); no "changed while syncing" error.
Edits during a hand-over stay refused for its few seconds, on purpose, with a
plain message. An unchanged main book is not sent again ("same"). Release note for 1.1.5: update the
main device first (a 1.1.4 main does not know merged row changes).

## 7. Working rules for the next sessions

- Tests are the contract: `dart test` in core, `flutter test` in app; golden values never changed to pass.
- After each change: tests → commit → build Linux + APK → install on Pixel (`tool/phone_test.sh`, always `--no-uninstall`) → restart desktop.
- No Play publish without the owner's "yes, push it". No cloud code before the cloud discussion.
- Be concise; owner prefers low-usage, step-by-step work.
