# Rent Ledger: Landlord Records

A rent ledger for landlords with one to ten units: payments, deposits, repairs and a statement per unit. Offline, no account, Arabic and English.

دفتر الإيجار: سجلات المالك

## What it is

Records rent payments, deposits, repairs and fees per unit, with a due date on each one, a monthly total, a per-unit total, and a PDF or CSV you can hand to an accountant. Built for the landlord with a handful of flats, not for a property company: no tenant screening, no bank connection, no monthly fee.

## Build

```
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Store identity

- Package: `com.roidnet.rentledger`
- Repo: `rentledger`
- Ads and purchases are wired but inert until their ids exist: an empty id means
  no ad is requested and billing stays unconfigured.
