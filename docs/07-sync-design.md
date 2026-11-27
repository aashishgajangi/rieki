# Wi-Fi sync — design (agreed with owner, 2026-11-09)

Goal: a business uses Rieki on up to 3 devices (e.g. shop PC + 2 phones).
Each device works fully offline; when they are on the same Wi-Fi they bring
each other up to date. No server, no internet (see 06-strategy.md, "Wi-Fi
sync and the internet permission").

## Model: one main book, helper devices

Stock is costed FIFO from lots, so every movement must be posted in one
order on one book. Merging two independently-posted books row by row would
give wrong costs. So:

- **Main device** holds the book of record. The owner **chooses** which
  device is main when setting up (PC or phone) and can move it later.
  Shops with only phones: one phone is main, the others are helpers.
- **Helpers** (phones) keep a full copy and work offline as normal.
- What a helper records (sale bills, purchases, payments, production,
  expenses, returns, item/recipe/price edits) is also kept in an **outbox**
  as the original draft — the same draft objects the screens already post.
- **On sync:** helper sends its outbox → main posts each draft through the
  normal services (same checks, same costing) → main sends back a copy of
  the updated book → helper replaces its copy and clears the outbox.
- Anything main cannot post (e.g. an item deleted on main meanwhile) comes
  back as a clear message on the helper; nothing is lost silently.

## Owner's answers (2026-11-09)

- Mixed PCs and phones; **billing on every device**.
- Phone-only shops are common: the main phone must hold everything.
- A helper can be **away for days** (market visit, stall, second outlet):
  it keeps working offline and catches up when it is back on the main
  device's Wi-Fi. Its outbox keeps everything until then.
- **Second location** (e.g. shop + factory) with no shared Wi-Fi: live sync
  is not possible without internet. For now each location is its **own
  book with its own Pro** (owner: a second purchase is fine). Later option:
  "sync by file" — a helper exports its outbox as a file, sends it on
  WhatsApp/pen drive, main opens it (no internet in Rieki itself).

## Switching the main device (owner, 2026-11-09)

Settings → Devices → "Make this device main" on the new device, while the
current main is on the same Wi-Fi:
1. Current main first takes in any outbox the new device has.
2. It sends the complete book to the new device and marks itself helper.
3. Only when the new device confirms the book is stored does it become
   main (a two-step handover, so there are never two mains or none).
4. Other helpers learn the new main on their next sync: paired devices find
   each other on the local Wi-Fi by a local broadcast that carries only the
   business's pairing id (no names or data), so nobody re-scans a QR.
Bill series stay with each device (the phone keeps `A/`, PC keeps `INV/`).
If the old main is lost or broken: restore its latest backup on the new
device and make it main (helpers then re-pair; any outbox they hold is kept).

## Numbering

Each device has its own invoice series so numbers never clash offline:
main `INV/26-27/0001`, helper A `INV-A/26-27/0001`, helper B
`INV-B/26-27/0001`; credit/debit notes the same (`CN-A/…`, `DN-A/…`). One
letter A–Z per helper keeps numbers within GST's 16 characters. GST allows
multiple series. (Built in step 1: `seriesPrefix` in rieki_core.)

## Stock while offline

A helper's stock figures are provisional until it syncs. If two devices
sold the same last packets, main cannot take in the second bill (stock never
goes below zero). It is kept on main under "Needs attention" with the reason
and the full bill; the owner counts the shelf / records the batch, then taps
"Try again" — the bill keeps the number the customer already has.

## Pairing and security

- On main: Settings → Devices → "Add a device" shows a **QR code**
  (local address, port, one-time pairing code, certificate fingerprint).
- Phone scans it (camera already used for bills). No typing IPs.
- All traffic is TLS with the main device's own certificate, pinned by the
  fingerprint from the QR; each paired device gets its own key. Unpairing
  on main cuts a device off.
- **LAN only, enforced in code:** connect/accept only private addresses
  (10/8, 172.16/12, 192.168/16, 169.254/16, fc00::/7, fe80::/10); no DNS;
  server refuses any other peer. Tests prove a public address is refused.
- Windows will show a firewall prompt once on main ("Private networks").
- **A computer without a camera** (2026-11-26): "Join a business" shows the
  computer's own QR (local address, one-time secret); the main phone scans
  it with "Computer without camera? Scan its code" and sends its one-time
  offer there, sealed with that secret. Then pairing goes on as above.

## When devices sync (2026-11-26)

- A helper syncs on start, **2 s after each entry made on it**, and **as soon
  as the main book changes**: it keeps one `/wait` call open; the main
  answers it when its change count goes up (or after 25 s). The device list
  (last synced, pairing) is not a change, so idle devices don't sync round
  and round. Every 2 minutes stays as a fallback; "Sync now" stays on helpers.
- Saving is never refused during a normal sync: the helper's take-in checks
  inside its transaction for entries saved meanwhile (then it changes nothing
  and syncs again 2 s later). Only a hand-over pauses saving, for seconds.
- `have`: the helper sends the main's change token it holds; with nothing to
  send and nothing changed, the main answers "same" without the book.
- Device names are set on the main (tap a name) and travel with the book.
- A sale entry carries the bill discount (`billDisc`, `billDiscPct`, 1.3);
  before that a helper's bill discount was lost on the main.
- Bills parked with "Hold" (`held_bills`) belong to the device: not synced,
  kept when a helper takes in the main book (like `outbox`).
- The main only answers; it shows each device's last sync, in red after
  10 minutes. A phone as main stops answering when Android pauses Rieki in
  the background: a computer at the counter is the steadier main device
  — **built 2026-11-27 (owner: "permanent fix")**: on Android the main
  device runs `SyncKeepAliveService` (foreground service, type
  connectedDevice, notification "Rieki is sharing your book on Wi-Fi") with a
  partial wake lock and a Wi-Fi lock while it is main with paired devices;
  off on helpers. Permissions added: FOREGROUND_SERVICE,
  FOREGROUND_SERVICE_CONNECTED_DEVICE, CHANGE_WIFI_STATE (required for that
  service type; reads nothing), WAKE_LOCK, POST_NOTIFICATIONS. **Play Console:
  the owner must fill the foreground-service declaration before the next
  release.** Privacy page has a line about it.

## Licence hook

Free = 1 device, so pairing needs Pro (or the 14-day trial). The pairing
list is the device count for the licence.

## Steps

1. ✅ Database: device id, per-device series, outbox (schema v17–v20).
2. ✅ Outbox + replay on main (2026-11-09). Bills, edits, cancels, money
   received, purchases (post/edit/reverse), batches (post/reverse), returns,
   supplier returns, counts, write-offs, opening stock, supplier payments
   travel as the original entries. Items, recipes, suppliers, customers,
   channels, settings and expenses travel as rows, noted by helper-only
   SQLite triggers; helper ids are mapped to main's while replaying. Each
   entry is applied once (random uid). Problems are kept with the reason
   and can be retried or left out.
   Tests: app/test/sync_replay_test.dart.
3. ✅ Link (app/lib/sync): HTTP on the local network only (lan.dart: private
   and link-local addresses, no DNS, no proxy), bodies sealed with AES-256-GCM
   (one-time QR secret for pairing, then a key per device), UDP discovery of
   the main, two-step hand-over, saving paused during a sync.
   Tests: app/test/sync_link_test.dart (real sockets on one machine).
4. ✅ Settings → Devices & sync; "Join a business" in the setup wizard;
   home banner for entries that need attention.
5. ✅ Real Wi-Fi: tool/sync_live_test.sh — PC as main, Pixel 6a joins, bills,
   syncs, takes over as main, PC bills as helper (passed 2026-11-09).

## Before releasing sync (owner approval needed)

- The release app now declares INTERNET (local sync only). Change the Play
  listing ("does not even have permission to use the internet" → "talks
  only to your own devices on your Wi-Fi — never the internet") and the
  same lines on rieki.app (index, privacy page, FAQ) in the same release.
  branding/play/LISTING.md has the new text; push via the Play API only
  after "yes, push it".
- Data safety stays "No data collected / shared" (nothing leaves the
  business's own devices).
- Windows will ask once to allow Rieki on private networks.

## Later

- Sync by file for a second location (outbox as a file over WhatsApp/pen drive).
- Pro gating: pairing needs Pro or the 14-day trial.
