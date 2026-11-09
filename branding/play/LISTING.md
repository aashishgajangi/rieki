# Google Play — Rieki listing and form answers

> **Pending (sync release):** the PRIVATE BY DESIGN line below is the new
> text for the release that adds Wi-Fi sync. Play still shows the old line
> ("does not even have permission to use the internet") — push the new one
> with that release, after the owner's "yes, push it". Same change on rieki.app.

Files in this folder: `icon-512.png`, `feature-graphic.png` (1024×500),
`screenshots/` (6 framed 1080×1920, demo data; regenerate: `python3 -I branding/play/make_art.py` after the "play store" screenshot test). Upload bundle:
`app/build/app/outputs/bundle/release/app-release.aab` (build with
`tool/build_play.sh`).

## Create app
- App name: **Rieki – Costing & GST Billing** (29 of 30 characters)
- Default language: **English (India) – en-IN**
- App or game: **App** · Free or paid: **Free**

## Main store listing
**Short description** (80 max):

> Recipe costing, purchases, stock & GST billing. Works offline. No tracking.

**Full description:**

> Know what every product really costs.
>
> Rieki is costing, purchases, stock, production and GST billing for small food businesses — bakeries, sweet shops, snack and namkeen makers, dry-fruit packers, cloud kitchens and small traders.
>
> PRIVATE BY DESIGN
> • Works fully offline. Rieki talks only to your own phones and computers on your Wi-Fi (to keep them in sync) — never the internet.
> • No account, no sign-up. Your recipes, costs and customers stay on your phone.
> • No ads, no tracking, no data collection.
>
> RECIPE COSTING TO THE PAISA
> • Ingredients, wastage, sub-recipes, packing, gas and labour
> • True cost per piece or per kg, worked out exactly
> • Selling price for the margin or markup you want
>
> PURCHASES FROM THE BILL ITSELF
> • Read a supplier bill from a PDF or a photo — on your phone
> • Every line checked: quantity × rate = amount, and the bill total
> • Remembers how each supplier names your items
> • Freight and other charges added to the cost of the goods
>
> STOCK AND PRODUCTION
> • Record production batches; stock moves by itself
> • Batches and expiry dates
> • Raw material, packing and finished goods kept apart
> • Stock count that shows exactly what is short
>
> GST BILLING
> • CGST + SGST or IGST worked out for you, with HSN codes
> • Customers, credit, returns and credit notes
> • Print or share bills as PDF
>
> PROFIT EVERY DAY
> • Today's sales and profit after the cost of goods
> • Profit and loss, and exports for your accountant
>
> Free for one device. Your data never leaves your device unless you share a backup or a bill yourself.
>
> Rieki is a business tool: always have your accountant check your GST returns.
>
> 利益 (rieki) means "profit".

- App icon: `icon-512.png` · Feature graphic: `feature-graphic.png`
- Phone screenshots: the 6 files in `screenshots/` (in order 1 → 6)
- Category: **Business** · Tags: Accounting, Inventory, Invoicing (pick what Play offers)
- Contact email: **support@rieki.app** (set up Cloudflare Email Routing first)
- Website: **https://rieki.app**
- Privacy policy: **https://rieki.app/privacy**

## App content (Policy → App content)
| Form | Answer |
|---|---|
| Privacy policy | https://rieki.app/privacy |
| Ads | **No**, my app does not contain ads |
| App access | **All functionality is available without special access** (no login) |
| Content rating | Category **"All other app types"**; answer **No** to every question (no violence, sexual content, gambling, user interaction/chat, location sharing, purchases of digital goods). Expected rating: Everyone / 3+ |
| Target audience | **18 and over** only. Not designed for children |
| News app | No |
| Health apps | My app does not have health features |
| Financial features | **My app doesn't provide any financial features** (it is bookkeeping/billing for the owner's own business: no loans, banking, payments, investing or crypto) |
| Government app | No |
| Data safety → collects or shares user data? | **No** (nothing leaves the device; the release app has no internet permission) |
| Data safety → security practices | Not applicable (no data collected) |
| Advertising ID | No, the app does not use an advertising ID |

## Releases
1. **Internal testing** → Testers: create an email list (your testers' Gmail addresses) → Create release → upload the .aab → keep **Google Play App Signing** on (default) → release notes → Save → Review → **Start rollout**. Copy the **join link** and send it to testers. Available within minutes to a few hours.
2. **Production** → Countries/regions: **India** → Create release → **Add from library** (the same bundle) → release notes → Review → **Send for review**. New apps are typically reviewed in a few days, sometimes up to 7+.

**Release notes (v1.0.0):**

> First release of Rieki: recipe costing, purchases with bill reading from PDFs and photos, stock and production, GST billing, profit and loss. Works fully offline.
