# What rentledger does next, and why not bank import

Written after comparing this app against Stessa (the strongest app at the core
job for a landlord with one to ten units) and against the spreadsheet, which is
what the person is actually holding when they decide.

## The gap, stated honestly

We win on two things: splitting a bill between tenants so the shares sum to the
bill exactly, and showing the year - total, categories largest first, and how
many records carried a cost - without being asked. Both are about one bill and
one year.

Stessa wins on the stream: its bank feed means nobody types anything, its
reports are built for tax, and the numbers live in the cloud where a partner or
an accountant can see them. A landlord with forty transactions a month will feel
that difference on the first weekend.

## Why bank import is deliberately not on this list

The app tells every user, on its own first screen, that there is no account, no
sign-in, no analytics and no server. A bank feed needs an aggregator and almost
always a server. Chasing Stessa's feature would mean breaking a promise made in
the same breath as the pitch - and the person who chose this app over Stessa
chose it partly because of that promise.

So the gap gets closed without breaking it.

## The three, in this order

1. **Import the bank's own CSV export.** Every bank lets a person download
   transactions. One screen: pick the file, match the columns, tick the rows
   that should become records. No account, no server, no third party, and it
   removes most of the typing that Stessa removes automatically. This is the
   same work as a first run that can take three years of history, because a
   person who opens an empty app goes back to their spreadsheet.

2. **Recurring transactions.** Rent, mortgage, insurance, the same amount on
   the same day. Most of a landlord's year is the same twelve rows. A rule that
   writes them, or asks once and remembers, turns forty entries into eight.

3. **Receipt capture, on the device.** The photo never leaves the phone. Stessa
   has this; offline is an advantage here rather than a limitation.

Each of the three keeps the promise in the privacy text. None of them needs a
server, an account, or a network call that identifies the person.
