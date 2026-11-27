# Google Play — Rieki listing and form answers

> Store default language is **en-US** (the listing lives there). Rieki Pro:
> subscription `rieki_pro`, base plan `yearly` ₹1,999 (IN), offer
> `free-trial-14` (14 days free, new subscribers) — created via the API 2026-11-10.

Files in this folder: `icon-512.png`, `feature-graphic.png` (1024×500),
`screenshots/` (8 framed 1080×1920, upload in file-name order 1 → 8: a shop first, then a maker; demo data; regenerate: `python3 -I branding/play/make_art.py` after the "play store" screenshot tests — both the bakery and the shop set). Upload bundle:
`app/build/app/outputs/bundle/release/app-release.aab` (build with
`tool/build_play.sh`).

## Create app
- App name: **Rieki – Costing & GST Billing** (29 of 30 characters)
- Default language: **English (India) – en-IN**
- App or game: **App** · Free or paid: **Free**

## Main store listing
**Short description** (80 max):

> GST billing, stock & real profit for shops, traders & makers. Offline. Private.

(Before 1.2: "Costing, stock & GST billing for makers and shops. Works offline. No tracking.")

**Full description** (1.2, 2026-11-26 — Android first, any business that sells goods):

> GST billing, stock and real profit — on your phone.
>
> Rieki is made for small businesses in India that sell goods: grocery stores, hardware, mobiles and electronics, stationery, garments, gifts, traders and wholesalers — and makers who need the true cost of what they make, like bakeries, sweet shops, snack, pickle and spice makers.
>
> No industry to pick. Tell Rieki how you work — buy and sell, make, or both — and tick what applies: stock, expiry dates, serial numbers, warranty, credit customers, food (FSSAI) labels. It shows only that.
>
> PRIVATE BY DESIGN
> • Works fully offline. Rieki talks only to your own phones and computers on your Wi-Fi (to keep them in sync) — never the internet.
> • No account, no sign-up. Your costs, margins and customers stay on your phone.
> • No ads, no tracking, no data collection.
>
> GST BILLING FOR ANY SHOP
> • CGST + SGST or IGST worked out for you, with HSN codes
> • Not registered or on composition? Bills come out as a Bill of Supply
> • Sell by kg, gram, litre, piece, dozen or box — to the paisa, or give a box its own price
> • Hold a bill and serve the next customer
> • Customers, credit, returns and credit notes; print or share as PDF
>
> YOUR MARGIN ON EVERY ITEM
> • Buy and sell price side by side, from what you really paid
> • When a purchase costs more, Rieki suggests prices that keep your margin
> • Purchases from the supplier's bill: read a PDF or a photo on your phone, every line checked
> • Freight and other charges added to the cost of the goods
>
> STOCK YOU CAN TRUST
> • Live stock value, batches and expiry dates, serial numbers
> • Stock count that shows exactly what is short
>
> FOR MAKERS: THE TRUE COST
> • Recipes with ingredients, wastage, sub-recipes, packing, gas and labour
> • True cost per piece or per kg, and the price for the margin you want
> • Production batches: stock moves by itself
>
> STAFF LOGINS (PRO)
> • Each person logs in with their own PIN: owner, manager, cashier, store, delivery
> • Cashiers bill without seeing cost or profit; big discounts and bill changes need the owner's PIN
> • Every bill says who made it and on which device; see who did what each day
>
> PHONE FIRST, COMPUTER WHEN YOU WANT (PRO)
> • Add a computer at the counter or a second phone: they stay in step over your shop's Wi-Fi within seconds
> • A computer without a camera shows a code; your phone scans it
>
> PROFIT EVERY DAY
> • Today's sales and profit after the cost of goods
> • Profit and loss, and exports for your accountant
>
> Free for one device. Rieki Pro (₹1,999 a year, first 14 days free) adds up to 3 devices, unlimited bill reading and accountant exports.
>
> Rieki is a business tool: always have your accountant check your GST returns.
>
> 利益 (rieki) means "profit".

- App icon: `icon-512.png` · Feature graphic: `feature-graphic.png`
- Phone screenshots: the 8 files in `screenshots/` (in file-name order 1 → 8)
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
| Data safety → collects or shares user data? | **No** (nothing leaves the business's own devices; the network permission is used only for Wi-Fi sync between them) |
| Data safety → security practices | Not applicable (no data collected) |
| Advertising ID | No, the app does not use an advertising ID |

## Releases
1. **Internal testing** → Testers: create an email list (your testers' Gmail addresses) → Create release → upload the .aab → keep **Google Play App Signing** on (default) → release notes → Save → Review → **Start rollout**. Copy the **join link** and send it to testers. Available within minutes to a few hours.
2. **Production** → Countries/regions: **India** → Create release → **Add from library** (the same bundle) → release notes → Review → **Send for review**. New apps are typically reviewed in a few days, sometimes up to 7+.

**Release notes (v1.0.0):**

> First release of Rieki: recipe costing, purchases with bill reading from PDFs and photos, stock and production, GST billing, profit and loss. Works fully offline.

**Release notes (v1.2.0)** — draft, owner to approve:

> • No industry to pick: tell Rieki how you work and tick what applies
> • Items show your buy and sell price; one simple choice of item type
> • Selling by gram, ml or box now charges exactly what the shelf price says
> • Phone and computer stay in step within seconds; a computer without a camera can join by showing its own code
> • A warning when a device's clock is not on India time

**Release notes (v1.5.0)** — owner said "push it" 2026-11-27:

> • Staff logins (Pro): each person has a PIN and a role; cashiers do not see profit; big discounts need the owner's PIN; see who did what
> • Sell one item in two units, each with its own price (kg and box)
> • Hold a bill and serve the next customer
> • Price suggestions when costs go up
> • Bill discounts now reach the main device; sync is safer

