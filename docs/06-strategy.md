# 06 — Strategy and release decisions

Decided with the owner on 2026-11-08. Change this file when a decision changes,
and note the date.

## Positioning: private by design (owner, 2026-11-08)

**No ads. No tracking. No internet. Your business data stays 100% on your own
devices.** Device-to-device sync uses the local network only.

This is Rieki's main promise, for every business that does not want its
recipes, costs, margins and supplier prices on someone else's server. It must
stay *provably* true, so it is enforced in the build, not just promised:

- The Android release app has **no internet permission** (removed in
  `android/app/src/release/AndroidManifest.xml`). Anyone can check this in the
  phone's app info. Its only permission is the camera (scanning, bill photos).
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
| Platforms | **Android, Windows, Linux.** Apple later (see below). |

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
2. Play signing key + App Bundle build.
3. Simple rieki.app site: home, privacy policy, terms.
4. Play listing → closed beta.
5. Same Wi-Fi sync (with per-device invoice series).
6. Pro plan: licence + Play Billing, after beta feedback on what goes in Pro.
7. Microsoft Store, Linux .deb.
8. Hindi/Marathi; Apple.
