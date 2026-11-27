# 11 — Several companies in one Rieki

Status: building 2026-11-27. Owner's decisions: **one Rieki Pro per
company**; **Free has one company — more companies need Pro**.

## What the owner sees
- Settings → **Companies**: the list, **Add a company** (needs Pro on the
  company open now), and switching. Home shows "Company ▾" to switch when
  there is more than one.
- **Add a company** opens setup for the new one; "Back" returns to the
  previous company if setup is left.
- Each company is a **separate book**: its own GSTIN, state, bill series,
  items, stock, customers, team and PINs, devices and Wi-Fi sync, backups
  and Pro. Nothing is shared or mixed.

## How it is built
- Each company is its own SQLite file in the app's data folder: the first
  (today's book) stays `rieki.sqlite`; new ones are `rieki-<id>.sqlite`;
  backups per company (`backups/`, `backups-<id>/`).
- `companies.json` beside them lists the companies and which one is open.
  Missing file = one company, today's book (old installs keep working).
- Switching closes the open book and opens the other, like a restore. Sync
  and background sharing follow the open company only; the other companies'
  devices see the main as "not answering" while it shows another company.
- Cloud (docs/10): one owner login; each company its own business id and
  its own key.

## Open
- **Play allows one Rieki Pro subscription per Google account.** A second
  company's Pro needs either a second Play product (e.g. "Rieki Pro — extra
  company") or a licence file. To decide before multi-company is sold.
- A device serves sync for the company open on it; serving two companies at
  once (two mains on one phone) is later.
