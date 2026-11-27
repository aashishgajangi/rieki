# 10 — Cloud sync (release 2.0)

Status: building. Step 1 done 2026-11-27: https://cloud.rieki.app/health live on the shared VPS (`tool/deploy_cloud.sh`; systemd service capped at 384 MB / 50% CPU, user www-data; own database `rieki_cloud`; no Docker on the shared VPS — Docker with the own server later). Server mailbox API live 2026-11-27 (0.5.0, see **API**; **Admin** below). App side built the same day (see **In the app**): turn on, sync through the cloud, hand-over, restore — tested end to end against the real server code. **Waiting for the owner's Firebase setup** (below) for the login; until then the cloud card stays hidden. Owner's decisions (master plan
§2, 2026-11-27): cloud is **optional, off by default**; owner login by
**mobile OTP (or Google)** through **Firebase Authentication** (project
`kazesend-1ebd9` shared for now, a Rieki project later); **the main device
keeps the master stock, the cloud only relays**; **real books only after
end-to-end encryption** (built in from step 1, so this holds from the start);
starts on the **shared VPS**, own VPS before paying cloud customers.

## What the owner gets
1. **Cloud backup**: the book is copied to the cloud after changes, locked
   with the business's own key — the server cannot read it. A new or lost
   phone restores it after login.
2. **The business from anywhere**: the owner's phone shows today's sales,
   stock and dues while away from the shop (a read-only copy of the book).
3. **Sync over the internet**: a second shop, a delivery phone on the road,
   the PC at home — all stay in step, as on the shop Wi-Fi today. Wi-Fi sync
   keeps working without internet; the cloud is an extra path.

## How it works
- **Same model as Wi-Fi sync** (docs/07, docs/08): helpers send entries,
  the main device takes them in through the normal services and publishes
  the book; helpers take in the book. The cloud is a **mailbox**: it keeps
  encrypted entries for the main, and the main's latest encrypted book for
  the helpers. It never applies, costs or reads anything.
- **Login (Android)**: the owner signs in on the main phone with mobile OTP
  or Google (Firebase). The server checks Firebase's ID token (Google's
  public keys) and links the business to that login. Computers and other
  phones **join by scanning a QR** from the main device (as today) — no
  login on them, so no Firebase on desktop.
- **End-to-end encryption**: the main device makes a random **business key**
  (32 bytes). It travels to other devices only inside the joining QR / the
  existing sealed Wi-Fi pairing — never to the server. Every entry and every
  book copy is sealed with it (AES-GCM, as Wi-Fi messages are). The server
  stores only sealed bytes plus routing data (business id, device id,
  sequence numbers, sizes, times).
- **Recovery**: if every device is lost, the book can only be opened with the
  key. The owner keeps a **recovery code** (shown when cloud is turned on,
  again from the main device: the key + 2 check bytes as 11 groups of 5
  letters/digits, no I/L/O/U; one wrong character is caught). Login + recovery code restores the
  book on a new phone. Without the code, nobody — including us — can open it.
- **Devices authenticate** to the server with their own device secret (made
  at joining), like Wi-Fi sync; the Firebase login is only for the owner's
  account actions (turn cloud on, restore, remove a device).
- **Instant**: devices keep one waiting request open (as `/wait` on Wi-Fi);
  the server wakes them through PostgreSQL LISTEN/NOTIFY, so it works with
  several app servers later.
- **Privacy**: Firebase and the cloud are used only by businesses that turn
  cloud on; the app makes no Firebase or cloud calls otherwise. The privacy
  page, Play data safety and website say exactly what the cloud stores
  (sealed data it cannot read, phone number for login) in the same release.

## Server
- **Dart** (same language as the app; shares the sealing code), a single
  small program in Docker, settings from environment variables, nothing kept
  on its own disk except a temp folder.
- **PostgreSQL**: `businesses` (id, owner's Firebase uid, created, plan),
  `devices` (business, device id, secret hash, name, last seen),
  `entries` (business, seq, from device, uid, sealed bytes, status),
  `books` (business, version, size, where stored). Every row has the
  business id; businesses never share rows.
- **Sealed book copies** in object storage (Cloudflare R2 / Backblaze B2) from
  stage 1; on the shared VPS a quota'd folder at first.
- **Address**: `cloud.rieki.app` through Cloudflare (proxied); the app knows
  only this name, so moving servers needs no app update.

## API (server 0.2.0, `cloud/lib/api.dart`)
Owner calls carry `Authorization: Bearer <Firebase ID token>` (checked
against Google's public keys: project, issuer, expiry, signature). Device
calls carry `X-Business`, `X-Device`, `X-Secret` (the server keeps only a
SHA-256 of the secret). Ids are 6–64 of `A–Z a–z 0–9 _ -`.
| Call | Who | What |
|---|---|---|
| `POST /v1/businesses` {business, device, secret, name} | owner | link a business to this login; this device becomes the main (restore = the new phone becomes main) |
| `GET /v1/businesses` | owner | the login's businesses, book version, devices |
| `GET /v1/owner/book?business=` | owner | latest sealed book (restore on a new phone) |
| `PUT/DELETE /v1/devices/<id>` {secret, name} | main | add / remove a joined device |
| `PUT /v1/book?version=` (bytes ≤ 32 MB) | main | publish the sealed book; last 3 kept |
| `GET /v1/book` (`?after=<version>` or `If-None-Match` → 304) | device | take in the book, only if newer than mine |
| `POST /v1/entries` {entries: [{uid, sealed}]} | device | send entries (same uid twice = one copy) |
| `GET /v1/entries?after=<seq>&limit=<n>` | main | new entries to take in, in batches (≤ 2000) |
| `POST /v1/acks` {taken: [{device, uid}], held: [{device, uid, note}]} | main | outcome per entry (note sealed) |
| `GET /v1/decided`, `POST /v1/forget` {uids} | device | outcomes of my entries; drop them once the book is taken in (a held entry stays in the main's Needs attention, as on Wi-Fi) |
| `POST /v1/main` {device} | main | hand-over: that joined device is the main from now on |
| `GET /v1/wait?since=<changes>` | device | answers when the business's change counter moves (≤ 25 s), via LISTEN/NOTIFY |
Tests: `cloud/test/api_test.dart` (in-memory store, test signing key);
`cloud/test/pg_store_test.dart` against PostgreSQL when `RIEKI_TEST_DB` is
given (run through an SSH tunnel, throwaway `test-pg-…` businesses).

## In the app (`app/lib/sync/cloud.dart`, `sync_controller.dart`)
- **Settings file** per company next to its book (`<book>.cloud`): cloud
  business id, business key, this device's id + secret, last book version,
  change count; on the main also each joined device's secret. Never in the
  book.
- **Turn on** (main, Settings → Devices & sync → Cloud): owner login →
  `POST /v1/businesses` → random business id + key → recovery code shown →
  first sealed copy uploaded.
- **Joining**: a helper's Wi-Fi sync request says which cloud business it
  has; the main's sealed reply carries the key and a secret made for that
  device (registered with `PUT /v1/devices`). So a device joins on the shop
  Wi-Fi once, then uses the cloud anywhere. Cloud off on the main → the
  reply says so and helpers drop it.
- **Main**: a sealed copy of the book a few seconds after each change; one
  `/v1/wait` open; on a change it takes in helpers' entries through the same
  `replay` as Wi-Fi (in turn with Wi-Fi requests), publishes, then confirms
  each entry (taken / held).
- **Helper**: syncs over Wi-Fi as before; when the main can't be reached
  there, the same sync goes through the cloud (and straight to the cloud for
  90 s after): sends its sealed entries; once the main decided all of them,
  takes in the main's book with the same take-in-place as Wi-Fi and reads the
  held list from it. Waiting entries stay in its outbox.
- **Hand-over** on Wi-Fi also moves the main on the cloud (`/v1/main`);
  removing a device removes it from the cloud.
- **Restore** (new phone): login → pick business → recovery code → the
  sealed copy is opened here, a safety copy of this device's book is kept,
  this device becomes the main on the cloud too.
- **Accuracy under load** (owner 2026-11-27: "no skip anything, verify"):
  - Every book copy the main gives out, Wi-Fi or cloud, carries a **stamp**
    (main's clock in ms, always above the last), taken just before the copy
    in the same queue as Wi-Fi requests and cloud take-ins — a higher stamp
    is always a newer book. A helper remembers the stamp of the book it has
    and asks the cloud only for a newer one (`GET /v1/book?after=`): an
    older copy could lack its own bills and make it reuse a bill number.
  - The main takes in, **publishes, then confirms**; a helper clears its
    outbox only when every entry it sent is decided **and** a newer book is
    there, through the same take-in-place check as Wi-Fi (anything saved
    meanwhile stays and goes next time).
  - Every step can be repeated: an entry is applied once per device + uid
    (sync log), the server keeps one copy per device + uid, a lost reply
    just means the step runs again.
  - Book copies at most 5 s after the first change, even in a busy shop;
    entries taken in batches (200 per request).
  - Verified by `app/test/cloud_stress_test.dart`: 3 devices, Wi-Fi and
    cloud mixed, ~1 in 6 cloud requests failing (half after the server did
    the work), several syncs at the same moment; afterwards every bill once
    on every device, no invoice number twice, stock = the real shelf
    everywhere, ledgers add up, nothing left waiting. Checked that the test
    fails when the "newer book only" rule is taken out.
- Seal labels bind each piece to its place: `cloud:book:<version>`,
  `cloud:entry:<uid>`, `cloud:note:<device>:<uid>`.
- Tests: `app/test/cloud_sync_test.dart` runs the real server code in-process
  (`cloud/lib/testing.dart`: in-memory store, test-signed logins).

## Owner's Firebase setup (needed for the login)
In the Firebase console, project `kazesend-1ebd9`:
1. Add an Android app, package `com.gajangi.rieki`.
2. Add its SHA-1 and SHA-256 fingerprints: the debug key (phones/testing),
   the upload key, and Play's app signing key (Play Console → App integrity).
3. Authentication → Sign-in method: Phone and Google already on (KazeHR).
4. Download its `google-services.json` and save it as
   `~/AndroidKeys/rieki-google-services.json` (not in git).
Done 2026-11-27 (all 3 SHA-1s: debug, upload, Play signing).

**Login in the app** (Android only): `OwnerLoginChannel.kt` uses the
Firebase Android SDK directly (no Flutter Firebase packages, so the Linux
and Windows builds are untouched). The settings are read at build time from
`~/AndroidKeys/rieki-google-services.json` into string resources
(`app/android/app/build.gradle.kts`); without the file there is no login
and the cloud card stays hidden. Firebase's start-up provider is removed:
Firebase starts only when the owner taps a sign-in button, and is signed
out again once the ID token is handed over. Mobile OTP (+91) or Google.
Release build checked: no new network or tracking permission (Firebase
brings `READ_GSERVICES`, a Google Play services setting read; not shown to
users). Still to do in the same release: privacy page / Play data safety /
website text (step 6).

## Admin (admin.rieki.app, server 0.5.0, `cloud/lib/admin.dart`)
For the owner running Rieki Cloud (owner chose 2026-11-27: own login, no
Cloudflare Access / card). Its own port (127.0.0.1:47401), only through
admin.rieki.app; off until a login is set with `tool/cloud_admin_setup.sh`
(run by the owner in a terminal: password ≥ 12 characters + Google /
Microsoft Authenticator; stored as a PBKDF2 hash + TOTP secret in the
service's env file on the server; rerun to reset or after losing the phone).
- **Login**: password + 6-digit code (RFC 6238, ±30 s, each code once);
  5 wrong tries lock that address 15 min, 30 in an hour lock everyone;
  12-hour session cookie (HttpOnly, Secure, SameSite=Strict); every form
  carries the session's form token; pages have no scripts, strict CSP,
  no framing, noindex.
- **Overview**: server up/version/uptime/memory/disk, businesses (active
  today / week, new), devices (seen last hour), storage, entries waiting,
  errors in 24 h and answer times, "needs attention" (main silent > 24 h,
  entries waiting > 1 h, paused), last errors (path + type only), admin
  actions log.
- **Businesses**: search by business id or the owner's login id (Firebase
  uid → phone/email in the Firebase console); per business: devices with
  last seen, locked copies, waiting entries per device.
- **Actions** (logged in `admin_log`): remove a device (locked out at once),
  pause / resume (its devices get "paused" — Wi-Fi sync keeps working),
  delete the business from the cloud (type its id to confirm).
- Never shown (the server cannot know): business names, bills, items,
  amounts. Email alerts: later (needs a mail sender).
- Tests: `cloud/test/admin_test.dart` (RFC test codes, lockout, forged
  forms, pause/resume, delete, escaping); admin SQL in `pg_store_test.dart`.

## Shared VPS (stage 0) — what is added, nothing else touched
| What | Where |
|---|---|
| Server program | `/var/www/rieki-cloud` (Docker, memory limit ~384 MB) |
| Database | database + user `rieki_cloud` in the existing PostgreSQL 17 |
| Web address | `/etc/nginx/sites-available/cloud.rieki.app` (+ enabled link) |
| Origin TLS | `/etc/ssl/rieki/cloud.pem` + key (self-signed, Cloudflare Full) |
| Sealed books | `/var/www/rieki-cloud/data` with a size cap |
No other site, app or database on the server is read or changed.
Test businesses only until the own VPS (stage 1).

## Scaling (owner asked 2026-11-27)
| Stage | When | Setup |
|---|---|---|
| 0 Shared VPS | now, test businesses | container + own DB inside the current VPS |
| 1 Own small VPS | first paying cloud customers, up to ~1–2k shops | 2 vCPU / 4 GB India; app + DB together; books in object storage; ~₹2–2.5k/month |
| 2 Split | ~2k–10k shops | 2 app servers behind Cloudflare; DB on its own server with a standby |
| 3 Larger | 10k+ | more app servers; managed / auto-failover DB; groups of shops per DB if needed |
Built in now so each step is "add a server": stateless app; business id on
every row; books in object storage; LISTEN/NOTIFY for wake-ups; Docker +
config in git + one deploy script; devices use only `cloud.rieki.app`.
Moving up: copy DB, keep in step, ~1 minute pause, switch DNS, keep the old
server 7 days. Alerts on CPU, memory, disk, response time; monthly restore
test of a backup. No Kubernetes.

## Steps
1. **Server skeleton** on the shared VPS: health check, deploy script,
   database, `cloud.rieki.app` (owner adds the DNS record).
2. **Login + business**: Firebase OTP / Google on Android, token checked on
   the server; "Turn on cloud" in Settings → Devices; business key and
   recovery code.
3. **Cloud backup**: sealed book copies after changes; restore on a new
   phone with login + recovery code.
4. **Phone view from anywhere** (read-only book on the owner's phone).
5. **Full cloud sync**: entries through the mailbox, main takes in, book out;
   devices joined by QR use the cloud when not on the shop Wi-Fi.
6. Privacy page / Play data safety / website / rule 8 updated with the (drafted 2026-11-27: website/ privacy, terms, home, support; branding/play/LISTING.md "Data safety (2.0)"; published with 2.0)
   release that turns any of this on for customers.

## Tried on real devices (2026-11-27)
Pixel 10 Pro (main, company "Test Cloud") + Linux PC (helper): turned on
with mobile OTP, sealed copies arrive seconds after each bill (server sees
random bytes only), the PC joined on Wi-Fi and received its key, bills went
both ways with the phone on mobile data. Found and fixed on the way: two
saves of the cloud settings at the same moment collided, so a joining device
never received its key.
