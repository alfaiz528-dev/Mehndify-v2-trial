# Mehndify

A premium marketplace connecting mehndi artists with customers. Next.js
(App Router) + TypeScript + Tailwind + Framer Motion + Supabase.

## What's in this scaffold

This is a **structural scaffold**, not a finished app: the architecture,
routing, database schema, design system, and business-logic contracts
(commission math, payment provider abstraction) are all real and wired
together. Many pages render with clearly-marked placeholder data (search
`TODO` in the codebase) where a real Supabase query should go — that's
deliberate, so the shape of the app is reviewable before every screen is
fully built out.

### Folder structure

```
src/
  app/
    (marketing)/         landing page + marketing layout (public header)
    (auth)/               login, signup/customer, signup/artist, forgot-password
    explore/              browse all artists, filters
    search/                search results
    artists/[slug]/       public artist profile (Instagram-style)
    booking/[artistId]/   multi-step booking flow
    dashboard/customer/   customer account: orders, wishlist, messages, reviews
    dashboard/artist/     artist account: bookings, portfolio, analytics, payments
    admin/                 admin panel: users, artists, bookings, disputes, CMS
    api/                   route handlers (bookings, messages, search, webhooks)
  components/
    ui/                    design-system primitives (Button, ...)
    landing/               hero, featured artists, trending designs, footer
    artist/                artist card, explore filters
    dashboard/             shared dashboard shell/sidebar
  lib/
    supabase/              client.ts (browser), server.ts (SSR + service role),
                            middleware.ts (session refresh)
    payments/               provider-agnostic payment adapter (see below)
    validations/            zod schemas (artist registration, booking)
    utils.ts                cn() class helper, INR formatter
  types/
    database.ts             placeholder — replace via `supabase gen types`
    domain.ts                shared domain types (ArtistSummary, PortfolioItem, ...)
supabase/
  migrations/0001_init.sql  full schema: tables, enums, RLS policies
```

### Design system

Tokens live in `tailwind.config.ts`: forest green (primary), champagne
(secondary/gold, used sparingly), warm ivory (background), henna brown
(accent). Typefaces: Fraunces (display), Inter (body), JetBrains Mono
(labels/prices/timestamps) — configured in `src/app/layout.tsx`.

The one signature motif is the hero's self-drawing henna line
(`src/components/landing/hero.tsx`) — everything else stays quiet by
design so that motif and the artwork itself stay the visual focus.

### Payments — provider-agnostic by design

Business logic never calls a gateway SDK directly. It only calls
`getPaymentProvider()` from `src/lib/payments/index.ts`, which returns
whichever adapter matches `PAYMENT_PROVIDER` in your env:

- **`manual`** (default, implemented): displays your test UPI ID /
  deep-link for the customer to pay by hand; an admin confirms the
  transaction from `/admin/payments`. This is for early development only.
- **`razorpay`** / **`cashfree`** (not yet implemented): add
  `src/lib/payments/providers/razorpay.ts` implementing the
  `PaymentProvider` interface from `./types.ts`, register it in the
  `switch` in `index.ts`, and set `PAYMENT_PROVIDER=razorpay`. No other
  file changes.

Commission math (`splitBookingAmount()` in the same file) is the single
source of truth for the 30/70 split, used identically by the booking API
route, artist dashboard, and admin reporting.

### Database & RLS

`supabase/migrations/0001_init.sql` is a complete schema: profiles,
artists, portfolio_items, bookings, transactions, payouts, reviews,
conversations/messages, notifications, disputes, coupons, cms_blocks —
with Row Level Security enabled on every table. Policies follow one rule
throughout: public marketplace data (artist profiles, portfolios, reviews)
is readable by anyone; anything involving money, private messages, or
personal documents is restricted to the participants or an admin.

Run it against a fresh Supabase project, then generate types:

```bash
npx supabase gen types typescript --project-id <id> > src/types/database.ts
```

## Getting started

```bash
npm install
cp .env.example .env.local   # fill in Supabase + payment values
npm run dev
```

## Suggested build order from here

1. Apply the migration to a real Supabase project; generate types.
2. Wire Supabase Storage for artist verification uploads and portfolio media.
3. Replace placeholder data in `explore`, `search`, and the artist profile
   page with real queries (all marked `TODO`).
4. Add auth guards to the three dashboard layouts (`dashboard/customer`,
   `dashboard/artist`, `admin`) — currently unguarded stubs.
5. Wire Supabase Realtime into the messages pages for live chat.
6. Swap the manual payment provider for Razorpay Route or Cashfree Split
   once you're ready to automate payouts.
