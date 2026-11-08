# 06 — Strategy and release decisions

Decided with the owner on 2026-11-08. Change this file when a decision changes,
and note the date.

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

- **Local-first stays the core.** Data lives on the owner's devices; works
  without internet; we run no servers and hold no customer business data
  (keeps obligations under India's DPDP Act 2023 light).
- **Sync, in this order:**
  1. **Same Wi-Fi sync**, phone ↔ PC directly on the shop network: no
     internet, no server. **Built first.**
  2. Owner's own Google Drive as the carrier (works anywhere, still no server
     of ours).
  3. Our own cloud as a paid extra, only if owners ask for it.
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
2. Opt-in crash reports (no business data).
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
