# gifto

**Working name:** Cadeaux et échanges. No final product name is chosen.

A public app for wishlists, gift reservations, later shared purchases, and later gift-exchange events. Platforms (from the pilot): Android, iPhone, and the web. Inspirations: Tricount (several interconnected people, shared expenses) and Pikkado (wishlists, gift exchanges).

## Problem

Friends and family already juggle gift ideas in chats, shared notes, and memory. Two people buy the same thing. The recipient accidentally learns what was reserved. A group that chips in on one gift tracks who paid in a separate tool, or not at all. Later in the year, the same people still draw names by hand and struggle to exclude couples or last year’s pairing. The pieces exist in different apps; they are not one place that protects the surprise.

## Users

- **From the start:** the app is public. A person aged 14 or over can create an account with an email address or with Google, Apple, or Facebook. This release does not offer accounts to users under 14. Michael is the first user, not a private-pilot-only audience.
- **List owner:** a person who keeps one or more wishlists and shares them with people they choose.
- **Gift-giver:** a connection who opens a shared list, reserves a wish, and later may chip in with others.
- **Later:** organizers of birthdays and gift-exchange events (date, target amount, date poll, draw with exclusions). Under-14 users with parental or tutor consent (US-GFT-34) are also later, not this release.

## Vision

A single app, on a phone or on the web, where people share wishlists, reserve gifts without spoiling the surprise, and — in later releases — split a purchase and settle balances, then run events and a fair draw. The person who reserves chooses what the recipient sees. Lists are private until their owner shares them.

## Scope

### MVP (current)

Wishlists and reservations first, plus the minimum accounts and connections those need.

- Create an account (email, plus Google, Apple, and Facebook sign-in) and use it on Android, iPhone, and the web.
- Invite a connection, share a list with specific connections, and revoke that access.
- Create and update wishlists; add wishes with optional notes and one or more links to any external product URL (no merchant restriction).
- Reserve a wish so nobody else takes it; cancel a reservation.
- The reserver chooses what the recipient sees: nothing, “reserved” without a name, or the full reservation.
- Public-launch obligations treated as product needs, not technical choices: privacy defaults, account deletion, a way to report abuse, a privacy policy and terms acknowledged at sign-up, and compliance with any age-related legal or store obligations that verification confirms (no arbitrary age is set).

### Release 2 (not MVP)

Record who participates in a shared gift purchase and for how much, and track balances of who owes whom (Tricount style), including a recorded settlement. A gift card may carry an optional amount in a currency chosen by its creator, defaulting from that user’s currency preference. There is no currency conversion.

### Release 3 (not MVP)

Events with a date and a target amount, recurring events, a date poll, and a gift draw with exclusions (couple, previous draw, and the like). The person who creates the event or draw chooses its currency, defaulting from their preference.

### Out of scope

- Notifications (revisit later if needed; a reservation on the recipient’s own list must never trigger one).
- Link previews for wish URLs (a link only has to open).
- Named groups of people (connections plus per-list sharing are enough for the MVP).
- Chat or messaging inside the app.
- A public directory or search of other people’s lists.
- Accounts for users under 14 with parental or tutor consent (US-GFT-34, Won’t / future). This release does not support those accounts.

### Wish amounts

Amounts are optional, non-negative values from 0 to 99,999,999.9999
inclusive, with at most four fractional digits. They are stored as an integer
number of ten-thousandths of one currency unit, regardless of the currency's
ISO minor-unit scale; fractional values are not restricted by currency. No
floating-point arithmetic or conversion is performed.
An amount captures its currency when saved; changing the profile preference
does not change existing amounts. When no preference is set, choose a currency
explicitly. In the API, `amount` is an object containing integer `tenThousandths`
and optional `currency`; omission of `amount` on PATCH preserves it, while
`"amount": null` clears it. An omitted or null currency uses the existing
amount's currency or, for a new amount, the profile preference.

The earlier, unpublished preview used `minorUnits` for hundredths. Its amount
documents are not automatically migrated and must be converted (multiply by
100 and rename to `tenThousandths`) before use. They fail deserialization
rather than being silently interpreted as zero. Older wishes with no amount
remain compatible.

## Tracking and agent setup

Work is tracked in [GitHub Issues](https://github.com/wetwicky/gifto/issues). Labels and the issue-to-backlog mapping are in [docs/agents/issue-tracker.md](docs/agents/issue-tracker.md).

Agent conventions are in [AGENTS.md](AGENTS.md).

Release process and limitations are in [docs/releases.md](docs/releases.md).
