# 06 — Strategy and release decisions

Decided with the owner on 2026-11-08. Change this file when a decision changes,
and note the date.

## Positioning: private by design (owner, 2026-11-08)

**No ads. No tracking. No internet. Your business data stays 100% on your own
devices.** Device-to-device sync uses the local network only.

This is Rieki's main promise, for every business that does not want its
recipes, costs, margins and supplier prices on someone else's server. It must
stay *provably* true, so it is enforced in the build, not just promised:

- The Android release app declares the network permission **only for Wi-Fi
  sync** between the business's own devices (`android/app/src/release/AndroidManifest.xml`);
  `app/lib/sync/lan.dart` refuses anything but local addresses (no DNS, no
  proxy, no public IPs). Other permission: the camera (scanning, bill photos).
- Google's usage-statistics sender that ML Kit bundles is **disabled** (its
  backend removed in the main manifest). Text reading and barcode scanning
  run fully on the device with bundled models; nothing is downloaded.
- No accounts, no sign-up, no analytics, no ads, no crash reporter that sends
  automatically. A crash report, if ever added, is a file the owner can read
  and choose to share.
- Rules for future features:
  - **Wi-Fi sync:** local network only, encrypted, devices paired by the
    owner. Needs the network permission back on Android — do it deliberately
    and document what is allowed.
  - **Licences:** checked offline (signed licence file).
  - **Payments (Pro):** Google Play Billing runs inside the Play Store app;
    check that it does not need Rieki's own internet permission.
  - **Optional cloud backup/sync** (Google Drive, own cloud): only if owners
    ask, off by default, end-to-end encrypted with a key only the owner has.

## Who Rieki is for (launch)

| | Decision |
|---|---|
| Country | **India only.** GST (CGST+SGST / IGST), HSN, e-invoice QR, Tally export, ₹ with lakh/crore. Other countries later as "country packs" (tax, invoice rules, currency, accounting export), only when there is demand. |
| Businesses | **Small food makers** (bakery, sweets, snacks, dry fruits, cloud kitchens) and **small traders**: businesses that buy, make from recipes, and sell. Not for now: restaurants with tables/KOT, pharmacies, jewellery, services. |
| Language | **English.** Hindi and Marathi next, so screen text should move into translation files before the app grows much more. |
| Size | One business, one owner, 1–3 devices. Staff logins and branches later. |
| Platforms | **Android first** (main app, paid through Play), Windows and Linux as companions linked by Wi-Fi sync (owner, 2026-11-26). Apple later (see below). |

Rieki's edge over billing apps (Vyapar, myBillBook): recipe costing,
production batches, true profit per product, and reading supplier bills from
photos/PDFs, all offline.

## Product model

- **Local-only is the core** (see Positioning). Data lives on the owner's
  devices; we run no servers and hold no customer business data (keeps
  obligations under India's DPDP Act 2023 light).
- **Sync, in this order:**
  1. **Same Wi-Fi sync**, phone ↔ PC directly on the shop network: no
     internet, no server. **Built first.**
  2. Later, only if owners ask: the owner's own Google Drive or our cloud,
     off by default and end-to-end encrypted.
  - Bluetooth: not for data (slow, unreliable on desktop); printers only.
  - Before any sync: **each device gets its own invoice series** (e.g.
    INV/A/…, INV/B/…) so two devices never issue the same number. GST allows
    multiple series.

## Pricing

**Free + Pro yearly.**

| | Free | Pro: **₹1,999 / year** |
|---|---|---|
| Costing, recipes, production | ✓ | ✓ |
| Purchases, stock, stock count | ✓ | ✓ |
| Billing / POS, GST invoices | ✓ | ✓ |
| P&L, reports, backup | ✓ | ✓ |
| Devices | 1 | Several |
| Wi-Fi sync between devices | | ✓ |
| Read supplier bills from photo / PDF | | ✓ |
| Tally / accounting export | | ✓ |

- Founding beta businesses: suggested ₹999 for their first year.
- Comparison (approx., 2026): Vyapar desktop ≈ ₹3,399/yr; myBillBook
  ≈ ₹399–3,500/yr. Rieki Pro is cheaper than Vyapar's main plan and does more
  for makers.
- Exactly which features are Pro can still move after the beta; the price
  point is decided.
- **Collecting money:**
  - Android: Google Play Billing for in-app subscriptions (≈15% fee on
    subscriptions); India's user choice billing allows Razorpay/UPI as an
    alternative at a slightly lower Google fee.
  - Windows/Linux: licence keys sold from rieki.app (Razorpay).
  - Licence check must work offline (signed licence file, checked locally).

## Pro contents (decided 2026-11-09)

- **Pro only:** more devices (up to 3) with Wi-Fi sync; unlimited bill reading
  from photos/PDFs (Free: a few reads a month, number to set after testing);
  accountant exports (GSTR-ready / Tally-style). Basic PDF/CSV stays free.
- **Free keeps:** costing, recipes, production, stock, GST billing, reports,
  backup, on one device.
- **Price:** ₹1,999/year with a 14-day free trial (Play free trial).
- **Build order:** Wi-Fi sync first, then Pro payments (Play subscription +
  licence file) on top.

## How Pro is sold and controlled (decided 2026-11-08)

**On Play:** Rieki is a **free app** ("Free · In-app purchases"). Pro is an
in-app **yearly subscription through Google Play Billing**. During the beta
everything is unlocked and there is no payment code.

**One Pro per business, on all its devices** (up to 3 devices; more as an
add-on later), wherever it was bought:

| Bought on | Works on the other devices by |
|---|---|
| rieki.app (Razorpay) | A signed **licence file** emailed to the buyer; opened in Rieki on every device, Android included (the Android app must not link to buying outside Play). |
| Play (Android) | **Sync pairing:** the phone passes Google's signed proof of purchase to the PC, which checks the signature offline; refreshed on every sync, valid ~35 days without one. Or **order number:** owner enters the Google order number on rieki.app and gets a licence file by email. |
| Microsoft Store | Not used for payment; the Windows app uses the rieki.app licence (Microsoft allows own payments for apps, with no fee). |

**Control without internet:**
- Android: Rieki asks the Play Store app on the phone (kept fresh by the
  phone's own connection) and checks Google's purchase signature.
- Licence file: business name, devices, expiry, signed (e.g. Ed25519) with a
  private key only Gajangi holds; verified offline with the public key in the
  app. Editing it breaks the signature. Clock set backwards past dates Rieki
  has already seen (its own records) is treated as expired.
- Devices register when pairing, so a 3-device licence can't sync ten PCs.

**When Pro ends:** reminder 30 days before → ~15 days grace with a banner →
back to Free. **Data is never locked**: every record, report and backup
stays readable and exportable (GST records must be kept for years). Free
users who never pay are expected and welcome.

**Fees:** Play keeps 15% on subscriptions; prices shown include GST, which
Google handles for Play sales in India. Roughly ₹1,400–1,450 net per ₹1,999.

**The only server** is a small web service on rieki.app for payments and
licences (buyer email, order number, expiry). It never sees business data.
Offline apps can be cracked by a determined expert; we accept that and keep
honest buying cheap and easy rather than add online checks.

## Brand and web

- Name **Rieki** (利益, "profit"), by **Gajangi Technologies**.
- App ID `com.gajangi.rieki` (permanent once on Play).
- Icon: "22", a plant growing from the accountant's double total line
  (`branding/`, regenerate with `tool/make_icons.sh`). Final for now.
- Domain: **rieki.app** (one domain to start; rieki.in later if needed).
  Product site with download links, help, **privacy policy**, terms;
  `support@rieki.app` forwarded to the owner's mail.
- gajangi.com lists Rieki as a product and links to rieki.app.
- Register the **"Rieki" trademark** in India (classes 9 and 42).

## Publishing

| Store | Account | Status / steps |
|---|---|---|
| Google Play | Gajangi Technologies, **organisation** account (12-testers rule should not apply) | Signing key → App Bundle (.aab) → privacy policy URL, Data safety, content rating → listing + screenshots → **closed testing** with beta businesses → public. Target API 36 already met. |
| Microsoft Store | Company account, free since May 2026 | Reserve "Rieki" in Partner Center → MSIX package (built on Windows or a GitHub Windows runner) → upload; the Store signs it. |
| Linux | — | .deb download from rieki.app first; Flathub/Snap later. Release build needs `third_party/pdfrx_engine` (see its RIEKI_PATCH.md). |
| Apple | Later | $99/year. Start after Android has paying users. No Mac needed to build (cloud macOS builds, e.g. Codemagic); a real iPhone for testing. Enrol as an organisation. |

## Battle-testing before public launch

1. Closed beta: **10–20 real businesses** for 1–2 months, ideally alongside
   their current system, comparing numbers.
2. Crash reports only as files the owner chooses to send (nothing automatic).
3. Every release tested against databases from older versions.
4. Legal basics: privacy policy, terms, "check GST figures with your
   accountant" note.

## Release order (next steps)

1. Owner buys **rieki.app**; set up support email.
2. ~~Play signing key + App Bundle build~~ (done 2026-11-08: `tool/build_play.sh`).
3. Simple rieki.app site: home, privacy policy, terms.
4. Play listing → closed beta.
5. Same Wi-Fi sync (with per-device invoice series).
6. Pro plan: licence + Play Billing, after beta feedback on what goes in Pro.
7. Microsoft Store, Linux .deb.
8. Hindi/Marathi; Apple.

## Wi-Fi sync and the internet permission (decided 2026-11-09)

Android needs the INTERNET permission for any socket, even on the local
Wi-Fi. Decision: add it back for sync, and enforce **local network only in
code** — Rieki refuses any address outside private ranges (10/8, 172.16/12,
192.168/16, 169.254/16, IPv6 fc00::/7 and fe80::/10), does no DNS lookups and
never contacts a server. Public promise becomes: "Rieki only talks to your
own devices on your Wi-Fi — never the internet." Data safety stays "No data
collected". Update the Play listing, rieki.app and CLAUDE.md rule 8 in the
same release that ships sync.

## Pro — built (2026-11-10)

- Rules: `rieki_core/lib/src/pro.dart` (Free 1 device, 10 bill reads a
  month; Pro 3 devices; 30-day reminder; 15-day grace; clock-back guard).
- The Pro record lives in the book (`pro_licence`, synced), so the main
  device's Pro covers its helpers. Pairing beyond the plan's devices is
  refused; helpers stop syncing when Pro (and grace) ends — data stays.
- Gated: Add a device, bill reading after 10 a month, Excel (GST) and Tally
  exports. PDF summary, backups and every record stay free.
- Google Play: subscription id **`rieki_pro`**, yearly base plan ₹1,999,
  offer with a 14-day free trial (`app/lib/pro/play_billing.dart`). Each
  start re-confirms active purchases (valid 35 days without the Play Store).
- Licence files: `dart run tool/licence.dart issue "Business" YYYY-MM-DD
  [devices] [out]` (from app/). Private key `~/.rieki-signing/licence-key.json`
  — back it up with the upload key; never commit. Public key in
  `app/lib/pro/licence.dart`.
- TODO before selling: verify Play purchase signatures with the app's
  licensing key (Play Console → Monetization setup) once it exists.

## Plans (decided 2026-11-10)

- Rieki Pro subscription `rieki_pro` has two base plans: **yearly ₹1,999**
  (offer `free-trial-14`) and **monthly ₹249** (≈33% dearer over a year).
- Adding a plan never changes existing subscribers. A later price rise keeps
  current subscribers on their price (Play legacy price cohort).
- App 1.1.1+ shows both plans by base-plan id; 1.1.0 picks the first trial
  offer, so the monthly plan is activated only after 1.1.1 is live.
- Google may take ₹1–2 to verify UPI/card when a trial starts; it is reversed.
