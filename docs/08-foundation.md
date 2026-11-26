# 08 — Foundation for staff, delivery and cloud (release 1.4)

Status: building (owner said go 2026-11-26). Step 1 done: `uid` on 28 tables
+ `made_on` on 9 document tables (schema v32), filled at open with change
notes off, unique index; fixtures 1.1.3–1.3.0 upgrade. No new screens for
the owner except "Made on …" on bills and entries.

## Why
Today a record (item, bill, purchase…) is known by a number that each
device counts up for itself. A helper's new item is no. 12 on the helper and
no. 15 on the main; sync keeps a translation table for one Wi-Fi exchange.
That holds for one main and helpers on the same Wi-Fi. It does not hold for
what comes next:
- **Staff logins (1.5)** and **delivery (1.6)**: every entry must say who made
  it and on which device, for the audit and for cash on delivery.
- **Cloud (2.0)**: entries travel later, through a server, between several
  devices that were offline — numbers that differ per device cannot be
  matched safely there.
- **Fault 4** (master plan §6): a helper must delete only what the main
  confirmed, and show anything the main could not take in.

## What changes

### A. Permanent id on every record
- Every table that travels between devices gets `uid`: 24 random hex
  characters, made once when the row is made, the same on every device,
  never reused. Tables: items, conversions, unit prices, suppliers,
  customers, recipes and their lines and costs, aliases, channels,
  expenses; sales and lines, purchases and lines and charges, returns /
  credit notes, payments (both ways), production runs and lines, stock
  counts, lots, stock movements.
- Schema v32. Existing rows get their uid at the upgrade. A helper's own
  copy is replaced by the main's book at its next sync, so the main's uids
  win everywhere within one sync.
- The row numbers stay (screens and reports keep working); `uid` is what
  devices use to talk about a record.

### B. Entries name records by uid — ✅ built (step 2)
How it was built (2026-11-26): each entry keeps its old fields and gains
`_uids` = {table: {helper's id: uid}} for every record it points at or
makes. The main first finds those records by uid (instead of trusting
numbers or its notes of earlier exchanges), applies the entry as before,
then gives the records it made the helper's uids. A row insert whose uid is
already on the main updates that row. A 1.3 main ignores `_uids`, so no
protocol bump was needed (mixed versions work as before).

(Original plan:) Entries name records by uid (sync protocol 3)
- A helper's entry (bill, purchase, edit…) carries the uid of every record it
  points at (item, customer, supplier, batch, bill being returned…) and the
  uids of the records it creates.
- The main finds records by uid and keeps the helper's uids for new records,
  so nothing is translated and a resent entry finds what the first one made.
- Entries from a helper still on 1.3 (protocol 2) keep working the old way.
  A helper newer than its main is told to update the main (as now).

### C. Per-entry confirmation — ✅ built (step 3)
Built: the main's reply lists `taken` (outbox uids taken in, now or before)
and `held` (everything it holds back from that device: uid, kind, number,
reason). The helper takes in the book only when every entry it sent is in
one of the two; otherwise it keeps everything and tries again. It keeps the
`held` list as read-only notices (`sync_log` keys `held:<uid>`, replaced at
each sync): Home says "… not taken in by the main device — fix it on the
main", Devices lists them. A main before 1.4 sends neither: as before.

(Original plan:) Per-entry confirmation
- The main answers each sync with the uids of the entries it took in and
  those it could not ("Needs attention", with the reason).
- The helper removes only confirmed entries from its outbox and shows the
  others on its own Home too ("1 bill not taken in by the main: stock was
  short — see Devices"), instead of only on the main.
- With Wi-Fi this changes nothing visible; it is what makes the cloud and
  "sync by file" safe later.

### D. Made on — ✅ built (step 4)
Built: `made_on` is set on every bill, purchase, payment (both ways),
return / credit / debit note, batch, stock count and expense: this device,
or — while the main takes in a helper's entry, also on a later retry — that
helper. Bill, purchase and batch details show "Made on Counter PC" when the
business uses more than one device.

(Original plan:) Made on
- Every bill, purchase, payment, return, batch and count keeps the device
  it was made on (`made_on` = the device id). Bill and entry details show
  "Made on Counter PC". In 1.5 the staff member joins it ("Made by Ravi on
  Counter PC").

### E. Not in 1.4: sending only changes
The main still sends the whole book on a sync (about 200 KB today; it is
skipped when nothing changed). Sending only the changes needs a change log
on the main and belongs with the cloud (2.0), where the book travels over
the internet. 1.4 keeps that door open: with uids, a change is "row X
changed", the same on every device.

## Steps (each tested; old books from every release upgrade)
1. Schema v32: `uid` on every listed table, filled for existing rows,
   unique; `made_on` on documents. Migration test with books from 1.1.3 to
   1.3.0.
2. Protocol 3: entries carry uids; the main resolves by uid; a mixed test
   (1.3 helper ↔ 1.4 main) and the sync stress test pass.
3. Confirmation: the main replies per entry; the helper keeps and shows
   what was not taken in.
4. "Made on" in bill, purchase and entry details.

## Safety
- Upgrade order stays: **main device first**, then helpers.
- Before installing 1.4 on a device, take a backup (the install scripts do).
- The sync stress test (3 devices, random bills/returns/counts/edits with
  lost replies) must pass unchanged, plus new cases for resends by uid.
