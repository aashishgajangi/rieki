# 09 — Team: staff logins, rights and who did what (release 1.5)

Status: built 2026-11-26 (steps 1–5), not installed yet. Needs 1.4.
Owner's answers: the 5 roles as below; **discount limit configurable** in
Settings → Team (starts at 5%); idle lock after 5 minutes (changeable, can
be off); cashiers do not see cost or profit (tick per person).

Decided by the owner: staff logins are **Rieki Pro only**; Free is the owner
alone (2026-11-26). Roles proposed: Owner, Manager, Cashier, Store /
production, Delivery.

## What the owner sees
- **Settings → Team** (Pro): add a person — name, a 4-digit PIN, a role.
  Each role comes with ticks the owner can change per person.
- Once a second person exists, Rieki asks **"Who is using Rieki?"** when it
  opens and after a few idle minutes (default 5, owner can change or turn
  off): tap your name, type your PIN. The top bar shows who is in; tap it to
  switch person (shop counters change hands all day).
- Something a person may not do shows **"Ask the owner"**: the owner or a
  manager types their PIN on the same screen; it is allowed once and noted.
- Every bill, purchase, payment, return, batch, count and expense records
  **who** made it, next to the device (1.4): "Made by Ravi on Counter PC".
- **Settings → Team → Activity**: what each person did, by day — bills and
  their total, discounts given, cancellations, returns, approvals.
- Pro ends → back to the owner alone; staff cannot log in; nothing is
  deleted (every record still says who made it).

## Roles and rights (owner to confirm)

| Right | Owner | Manager | Cashier | Store / production | Delivery |
|---|---|---|---|---|---|
| Make bills, receive money | ✓ | ✓ | ✓ | – | ✓ (own deliveries, 1.6) |
| Discount above the limit (default 5%) | ✓ | ✓ | ask owner | – | – |
| Cancel or edit a bill, take a return | ✓ | ✓ | ask owner | – | – |
| See cost, margin and profit | ✓ | ✓ | – | – | – |
| Add / change items and prices | ✓ | ✓ | – | – | – |
| Purchases, suppliers, supplier payments | ✓ | ✓ | – | ✓ | – |
| Stock counts, write-offs, production | ✓ | ✓ | – | ✓ | – |
| Reports, accountant export | ✓ | ✓ | own day summary | – | – |
| Settings, team, devices, backup, Pro | ✓ | – | – | – | – |

- The owner can tick or untick any right per person (except the owner's).
- "ask owner" = the action stops and asks for an owner or manager PIN.
- Exactly one owner. The owner's PIN is set when the first staff member is
  added, and is needed to open Settings → Team.

## How it is built
1. **Core** (`rieki_core`, tests): `Right` enum, role presets, the
   discount-limit check, PIN hashing rules (salted, slow hash; 4–6 digits;
   wrong PIN 5 times → wait 1 minute).
2. **Data** (schema v33): `staff` (uid, name, role, rights, PIN hash + salt,
   active) — synced, so anyone can log in on any of the business's devices;
   `made_by` (staff uid) on every document; `approvals` (who allowed what,
   for whom, when, on which device) — synced.
3. **Login**: "Who is using Rieki?" screen, idle lock, switch person; the
   person in is kept per device (never synced).
4. **Rights in the screens**: hide what a person may not use; "Ask the
   owner" where an action needs approval; every check in one place (a
   `can(Right)` on the store), never scattered conditions.
5. **Activity** screen and "Made by … on …" in bill, purchase and batch
   details; Pro gating.

## Not in 1.5
Cash drawer per person and shift closing (comes with delivery cash in
hand, 1.6); staff logging in from their own phone at home (cloud, 2.0);
fingerprint / face unlock.
