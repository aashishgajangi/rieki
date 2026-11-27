# 10 — Cloud sync (release 2.0)

Status: building. Step 1 done 2026-11-27: https://cloud.rieki.app/health live on the shared VPS (`tool/deploy_cloud.sh`; systemd service capped at 384 MB / 50% CPU, user www-data; own database `rieki_cloud`; no Docker on the shared VPS — Docker with the own server later). Server mailbox API (0.2.0) live 2026-11-27 — see **API** below; app side next. Owner's decisions (master plan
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
  key. The owner keeps a **recovery code** (shown once when cloud is turned
  on: 24 words / a QR to print or save). Login + recovery code restores the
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
| `GET /v1/book` (`If-None-Match: <version>` → 304) | device | take in the book |
| `POST /v1/entries` {entries: [{uid, sealed}]} | device | send entries (same uid twice = one copy) |
| `GET /v1/entries?after=<seq>` | main | new entries to take in |
| `POST /v1/acks` {taken: [{device, uid}], held: [{device, uid, note}]} | main | outcome per entry (note sealed) |
| `GET /v1/decided`, `POST /v1/forget` {uids} | device | outcomes of my entries; drop them once seen (a held entry is re-sent from the outbox, as on Wi-Fi) |
| `GET /v1/wait?since=<changes>` | device | answers when the business's change counter moves (≤ 25 s), via LISTEN/NOTIFY |
Tests: `cloud/test/api_test.dart` (in-memory store, test signing key);
`cloud/test/pg_store_test.dart` against PostgreSQL when `RIEKI_TEST_DB` is
given (run through an SSH tunnel, throwaway `test-pg-…` businesses).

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
6. Privacy page / Play data safety / website / rule 8 updated with the
   release that turns any of this on for customers.
