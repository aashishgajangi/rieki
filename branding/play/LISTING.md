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
> • Works fully offline. Out of the box Rieki talks only to your own phones and computers on your Wi-Fi, to keep them in sync.
> • No account needed. Your costs, margins and customers stay on your devices.
> • Optional Rieki Cloud is locked on your phone with a key only you have — we cannot read it.
> • No ads, no tracking, no analytics.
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
> • The main phone keeps them in step even with its screen off
>
> RIEKI CLOUD (OPTIONAL)
> • Your devices stay in step from anywhere — a phone on the road, the PC at home
> • A locked copy of your book online: a new phone gets it back with your login and recovery code
> • Locked on your phone before it leaves, with a key that never reaches us
>
> SEVERAL COMPANIES (PRO)
> • Run more than one business in one app, each with its own book; switch from Home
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
| Data safety → collects or shares user data? | **Yes — from release 2.0 (Rieki Cloud).** Until 2.0: No. See "Data safety (2.0)" below |
| Data safety → security practices | 2.0: encrypted in transit **Yes**; users can request deletion **Yes** (support@rieki.app) |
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

**Release notes (v2.0.0)** — owner said "push it" 2026-11-27:

> • Rieki Cloud (optional): your devices stay in step from anywhere, and a locked copy of your book is kept online — locked on your phone, only you can read it
> • Several companies in one app; switch from Home
> • The main phone keeps syncing with its screen off
> • Devices show their real names
> • Safer, faster sync

**Release notes (v1.5.0)** — owner said "push it" 2026-11-27:

> • Staff logins (Pro): each person has a PIN and a role; cashiers do not see profit; big discounts need the owner's PIN; see who did what
> • Sell one item in two units, each with its own price (kg and box)
> • Hold a bill and serve the next customer
> • Price suggestions when costs go up
> • Bill discounts now reach the main device; sync is safer


## Data safety (2.0, Rieki Cloud) — owner fills in Play Console → App content → Data safety
Rieki Cloud is optional and off by default. Business data is end-to-end
encrypted on the device (key never sent to us); Google's Data safety rules
do not count end-to-end encrypted data as collected — **check the "Learn
more" next to the question in the form; if in doubt, also declare
"Financial info → Other financial info" as collected, optional, App
functionality, encrypted in transit**.

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (HTTPS; the book itself is also end-to-end encrypted) |
| Do you provide a way for users to request that their data is deleted? | **Yes** — by email to support@rieki.app (the admin deletes the business; Firebase console deletes the login) |
| Personal info → **Name** | Collected (Google sign-in passes the account name to Firebase). Not shared. **Optional**. Purpose: **Account management** |
| Personal info → **Email address** | Collected (Google sign-in). Not shared. Optional. Account management |
| Personal info → **Phone number** | Collected (mobile OTP sign-in). Not shared. Optional. Account management |
| Device or other IDs | Collected (random device id + device name for cloud sync). Not shared. Optional. **App functionality** |
| Everything else (location, financial, messages, photos, contacts, app activity, web browsing, health, audio, files, calendar) | Not collected |
| Processed ephemerally? | No |
"Shared" = sent to a third party for its own use. Firebase (Google) works for us as a service provider, which Play does not count as sharing.

## App access (2.0) — reviewers must be able to try the cloud
App access → **All or some functionality is restricted** → add instructions:
> Rieki Cloud (Settings → Devices & sync → Cloud backup & sync → Turn on cloud) needs a login. Use mobile number **<test number>** and code **<test code>** (a Firebase test number; no SMS is sent). Everything else works without a login.

Owner: Firebase console → Authentication → Sign-in method → Phone →
**Phone numbers for testing** → add e.g. +91 9999 000 123 with code 123456,
then put them in the instructions above.
