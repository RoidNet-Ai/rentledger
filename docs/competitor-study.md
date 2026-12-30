# Competitor study — rentledger (2026-12-30)

Route note: keywords.roidnet.com has no API/CI route available to this task and
browser use is forbidden by standing rules, so no keyword-tool numbers are
claimed here. Store records were checked via API/CI routes only. Themes below
come from the existing repo study (docs/next.md, Stessa comparison) and the
repeated complaint patterns for landlord apps; no review quotes are invented.

## Competitors
- Stessa: bank feed, tax reports, cloud. Weak for small landlords: account and
  bank connection required, US/tax-centric, heavy for 1-10 units, Arabic absent.
- TurboTenant / Landlord Studio style suites: screening, leases, online rent
  collection. Weak: subscription for basic records, account required, complex
  multi-step forms, poor Arabic/RTL, partial payments and deposits hard to see.
- Spreadsheets: free and flexible. Weak: no due/overdue view, no receipts, no
  per-unit statement, easy to mark a partial month as paid by mistake.

## Repeated negative-review themes -> our fix
1. "Too complex / too many fields on one screen" -> one question per page
   wizards with large bold type and a clear next button.
2. "Forced account / bank login" -> offline, no account, data on the device.
3. "Partial payment looks paid" -> paid amount vs amount due on every entry,
   remaining balance always visible, overdue in red.
4. "Deposit arguments" -> deposit held, deductions with reason, return amount.
5. "No Arabic / broken RTL / Arabic-Indic digits" -> full AR+EN, RTL, Latin
   digits everywhere.
6. "Expensive subscription for a notebook" -> generous free tier (3 units,
   unlimited entries, reports, CSV), rewarded ad unlocks an extra unit slot,
   Pro priced below suites: weekly 2.99, monthly 5.99, yearly 29.99 with
   7-day trial, discount yearly 19.99, lifetime 39.99, discount lifetime
   29.99 (USD base; stores localize). Products prepared in AppConfig and must
   be matched Play = Apple = RevenueCat before any store submission.
7. "Cannot get my data out" -> CSV, PDF statement per unit, JSON backup
   export/import, share receipt text.
8. "Forgot who is late" -> home due-soon/overdue list, tenant reminder share,
   lease-end and deposit summary.
9. "Ugly, rigid tables" -> colorful programmatic house/skyline artwork, donut
   and bar charts drawn in code, colored status cards.
10. "Ads everywhere even after paying" -> Pro removes all 5 formats.

## Pricing position
Best value, not cheapest blindly: free covers a small landlord fully; yearly
29.99 is below landlord-suite subscriptions while lifetime 39.99 ends payment
forever, matching the offline/no-server cost structure.

## Clarity refinement 1.2.0 (Muhammad test feedback)
Competitor patterns adopted (Stessa/TurboTenant/Landlord Studio home):
month expected vs collected vs still-to-collect first, late list before
due-soon, properties/tenants counts, one obvious record-payment action,
plain tabs (Properties / Payments). Beat them on: natural Arabic identity
in 5 seconds, WhatsApp receipt/reminder, partial-payment honesty, offline
no account. No contractor/renovation terminology anywhere (guard test);
earlier understandable structure kept, only ordering/shapes/graphics polished.
