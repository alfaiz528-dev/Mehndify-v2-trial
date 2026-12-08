-- ============================================================================
-- Mehndify — Initial schema
-- Run against a fresh Supabase project. Assumes `auth.users` (built-in).
-- ============================================================================

create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- Enums
-- ----------------------------------------------------------------------------
create type user_role as enum ('customer', 'artist', 'admin');
create type service_mode as enum ('home', 'salon', 'studio');
create type design_style as enum ('bridal','arabic','indo_arabic','minimal','traditional','modern','festival','custom');
create type verification_status as enum ('unverified', 'pending', 'verified', 'rejected');
create type booking_status as enum ('pending','confirmed','in_progress','completed','cancelled','disputed');
create type payment_status as enum ('pending','paid','refunded','failed');
create type payout_status as enum ('pending','processing','paid','failed');

-- ----------------------------------------------------------------------------
-- Profiles (1:1 with auth.users). role determines which dashboard applies.
-- ----------------------------------------------------------------------------
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role user_role not null default 'customer',
  full_name text not null,
  avatar_url text,
  phone text,
  city text,
  state text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- Artists — extends profiles with marketplace-specific fields.
-- ----------------------------------------------------------------------------
create table artists (
  id uuid primary key references profiles(id) on delete cascade,
  portfolio_cover_url text,
  bio text,
  countries_covered text[] default '{}',
  years_experience int not null default 0,
  instagram_handle text,
  price_min numeric(10,2),
  price_max numeric(10,2),
  languages text[] default '{}',
  available_days text[] default '{}', -- e.g. {mon,tue,wed}
  travel_availability boolean not null default false,
  home_service boolean not null default false,
  salon_service boolean not null default false,
  studio_service boolean not null default false,

  -- Payout details (encrypt at rest via Supabase Vault in production;
  -- never expose these columns through a public-facing select policy).
  upi_id text,
  bank_account_number text,
  ifsc_code text,
  account_holder_name text,

  government_id_url text,
  verification_selfie_url text,
  verification_status verification_status not null default 'pending',

  commission_percent numeric(5,2) not null default 30.00,
  commission_accepted_at timestamptz, -- must be set before going live

  is_premium boolean not null default false,
  is_featured boolean not null default false,

  follower_count int not null default 0,
  rating_avg numeric(3,2) not null default 0,
  rating_count int not null default 0,
  profile_view_count int not null default 0,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index artists_city_idx on profiles (city) where role = 'artist';
create index artists_verification_idx on artists (verification_status);
create index artists_featured_idx on artists (is_featured) where is_featured = true;

-- ----------------------------------------------------------------------------
-- Portfolio items (photos/videos with metadata used for filtering).
-- ----------------------------------------------------------------------------
create table portfolio_items (
  id uuid primary key default uuid_generate_v4(),
  artist_id uuid not null references artists(id) on delete cascade,
  media_url text not null,
  media_type text not null check (media_type in ('photo','video')),
  style design_style not null,
  occasion text,
  price numeric(10,2),
  time_required_minutes int,
  difficulty text check (difficulty in ('simple','moderate','intricate')),
  like_count int not null default 0,
  created_at timestamptz not null default now()
);

create index portfolio_artist_idx on portfolio_items (artist_id);
create index portfolio_style_idx on portfolio_items (style);

-- ----------------------------------------------------------------------------
-- Social graph: follows, likes, wishlist/saves
-- ----------------------------------------------------------------------------
create table follows (
  follower_id uuid not null references profiles(id) on delete cascade,
  artist_id uuid not null references artists(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, artist_id)
);

create table saved_artists (
  customer_id uuid not null references profiles(id) on delete cascade,
  artist_id uuid not null references artists(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (customer_id, artist_id)
);

create table portfolio_likes (
  customer_id uuid not null references profiles(id) on delete cascade,
  portfolio_item_id uuid not null references portfolio_items(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (customer_id, portfolio_item_id)
);

-- ----------------------------------------------------------------------------
-- Bookings
-- ----------------------------------------------------------------------------
create table bookings (
  id uuid primary key default uuid_generate_v4(),
  customer_id uuid not null references profiles(id),
  artist_id uuid not null references artists(id),
  portfolio_item_id uuid references portfolio_items(id),

  service_mode service_mode not null,
  scheduled_date date not null,
  scheduled_time time not null,
  location_address text,
  notes text,

  amount numeric(10,2) not null,
  commission_percent numeric(5,2) not null,
  commission_amount numeric(10,2) not null,
  artist_payout_amount numeric(10,2) not null,

  status booking_status not null default 'pending',
  payment_status payment_status not null default 'pending',

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index bookings_customer_idx on bookings (customer_id);
create index bookings_artist_idx on bookings (artist_id);
create index bookings_status_idx on bookings (status);

-- ----------------------------------------------------------------------------
-- Payments — every transaction record, provider-agnostic (see lib/payments).
-- ----------------------------------------------------------------------------
create table transactions (
  id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references bookings(id),
  provider text not null default 'manual', -- 'manual' | 'razorpay' | 'cashfree'
  provider_reference text,                  -- gateway order/payment id
  amount numeric(10,2) not null,
  commission_amount numeric(10,2) not null,
  artist_payout_amount numeric(10,2) not null,
  status payment_status not null default 'pending',
  raw_payload jsonb,
  created_at timestamptz not null default now()
);

create table payouts (
  id uuid primary key default uuid_generate_v4(),
  artist_id uuid not null references artists(id),
  transaction_id uuid not null references transactions(id),
  amount numeric(10,2) not null,
  status payout_status not null default 'pending',
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- Reviews (only from customers with a completed booking — enforced by RLS
-- insert policy below, not just app logic).
-- ----------------------------------------------------------------------------
create table reviews (
  id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null unique references bookings(id),
  customer_id uuid not null references profiles(id),
  artist_id uuid not null references artists(id),
  rating int not null check (rating between 1 and 5),
  comment text,
  photo_urls text[] default '{}',
  artist_reply text,
  artist_reply_at timestamptz,
  created_at timestamptz not null default now()
);

create index reviews_artist_idx on reviews (artist_id);

-- ----------------------------------------------------------------------------
-- Messaging
-- ----------------------------------------------------------------------------
create table conversations (
  id uuid primary key default uuid_generate_v4(),
  customer_id uuid not null references profiles(id),
  artist_id uuid not null references artists(id),
  last_message_at timestamptz,
  created_at timestamptz not null default now(),
  unique (customer_id, artist_id)
);

create table messages (
  id uuid primary key default uuid_generate_v4(),
  conversation_id uuid not null references conversations(id) on delete cascade,
  sender_id uuid not null references profiles(id),
  content text,
  image_url text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index messages_conversation_idx on messages (conversation_id, created_at);

-- ----------------------------------------------------------------------------
-- Notifications
-- ----------------------------------------------------------------------------
create table notifications (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references profiles(id) on delete cascade,
  type text not null, -- 'booking' | 'message' | 'review' | 'payout' | 'system'
  title text not null,
  body text,
  link text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index notifications_user_idx on notifications (user_id, read_at);

-- ----------------------------------------------------------------------------
-- Admin: disputes, coupons, CMS blocks
-- ----------------------------------------------------------------------------
create table disputes (
  id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references bookings(id),
  raised_by uuid not null references profiles(id),
  reason text not null,
  status text not null default 'open' check (status in ('open','under_review','resolved','rejected')),
  resolution_notes text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table coupons (
  id uuid primary key default uuid_generate_v4(),
  code text not null unique,
  discount_percent numeric(5,2),
  discount_flat numeric(10,2),
  max_uses int,
  used_count int not null default 0,
  valid_from timestamptz not null default now(),
  valid_until timestamptz,
  is_active boolean not null default true
);

create table cms_blocks (
  key text primary key, -- e.g. 'landing_hero_headline'
  value jsonb not null,
  updated_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- updated_at triggers
-- ----------------------------------------------------------------------------
create or replace function set_updated_at() returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_profiles_updated_at before update on profiles
  for each row execute function set_updated_at();
create trigger trg_artists_updated_at before update on artists
  for each row execute function set_updated_at();
create trigger trg_bookings_updated_at before update on bookings
  for each row execute function set_updated_at();

-- ============================================================================
-- Row Level Security
-- ============================================================================
alter table profiles enable row level security;
alter table artists enable row level security;
alter table portfolio_items enable row level security;
alter table follows enable row level security;
alter table saved_artists enable row level security;
alter table portfolio_likes enable row level security;
alter table bookings enable row level security;
alter table transactions enable row level security;
alter table payouts enable row level security;
alter table reviews enable row level security;
alter table conversations enable row level security;
alter table messages enable row level security;
alter table notifications enable row level security;
alter table disputes enable row level security;
alter table coupons enable row level security;
alter table cms_blocks enable row level security;

-- Helper: is the current user an admin?
create or replace function is_admin() returns boolean as $$
  select exists (
    select 1 from profiles where id = auth.uid() and role = 'admin'
  );
$$ language sql security definer stable;

-- Profiles: readable by anyone (public artist/customer display name), only
-- the owner or an admin can write.
create policy "profiles_select_all" on profiles for select using (true);
create policy "profiles_update_own" on profiles for update using (auth.uid() = id or is_admin());
create policy "profiles_insert_own" on profiles for insert with check (auth.uid() = id);

-- Artists: public read (marketplace browsing); owner/admin write. Payout
-- columns are still technically selectable here — production should split
-- them into a separate table with a stricter policy or a view that omits them.
create policy "artists_select_all" on artists for select using (true);
create policy "artists_update_own" on artists for update using (auth.uid() = id or is_admin());
create policy "artists_insert_own" on artists for insert with check (auth.uid() = id);

create policy "portfolio_select_all" on portfolio_items for select using (true);
create policy "portfolio_write_own" on portfolio_items for all
  using (auth.uid() = artist_id or is_admin())
  with check (auth.uid() = artist_id or is_admin());

create policy "follows_select_all" on follows for select using (true);
create policy "follows_write_own" on follows for all
  using (auth.uid() = follower_id) with check (auth.uid() = follower_id);

create policy "saved_select_own" on saved_artists for select using (auth.uid() = customer_id);
create policy "saved_write_own" on saved_artists for all
  using (auth.uid() = customer_id) with check (auth.uid() = customer_id);

create policy "likes_select_all" on portfolio_likes for select using (true);
create policy "likes_write_own" on portfolio_likes for all
  using (auth.uid() = customer_id) with check (auth.uid() = customer_id);

-- Bookings: visible to the customer, the artist involved, or an admin.
create policy "bookings_select_participants" on bookings for select
  using (auth.uid() = customer_id or auth.uid() = artist_id or is_admin());
create policy "bookings_insert_customer" on bookings for insert
  with check (auth.uid() = customer_id);
create policy "bookings_update_participants" on bookings for update
  using (auth.uid() = customer_id or auth.uid() = artist_id or is_admin());

-- Transactions/payouts: participants + admin only, no public read.
create policy "transactions_select_participants" on transactions for select
  using (
    is_admin() or exists (
      select 1 from bookings b where b.id = transactions.booking_id
      and (b.customer_id = auth.uid() or b.artist_id = auth.uid())
    )
  );
create policy "payouts_select_own" on payouts for select
  using (auth.uid() = artist_id or is_admin());

-- Reviews: public read; insert only by the customer on a completed booking.
create policy "reviews_select_all" on reviews for select using (true);
create policy "reviews_insert_customer" on reviews for insert
  with check (
    auth.uid() = customer_id
    and exists (
      select 1 from bookings b where b.id = booking_id
      and b.customer_id = auth.uid() and b.status = 'completed'
    )
  );
create policy "reviews_reply_artist" on reviews for update
  using (auth.uid() = artist_id or is_admin());

-- Messaging: only the two participants.
create policy "conversations_select_participants" on conversations for select
  using (auth.uid() = customer_id or auth.uid() = artist_id);
create policy "conversations_insert_participants" on conversations for insert
  with check (auth.uid() = customer_id or auth.uid() = artist_id);

create policy "messages_select_participants" on messages for select
  using (
    exists (
      select 1 from conversations c where c.id = conversation_id
      and (c.customer_id = auth.uid() or c.artist_id = auth.uid())
    )
  );
create policy "messages_insert_participants" on messages for insert
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from conversations c where c.id = conversation_id
      and (c.customer_id = auth.uid() or c.artist_id = auth.uid())
    )
  );

create policy "notifications_select_own" on notifications for select
  using (auth.uid() = user_id);
create policy "notifications_update_own" on notifications for update
  using (auth.uid() = user_id);

-- Admin-only tables
create policy "disputes_select_participants" on disputes for select
  using (auth.uid() = raised_by or is_admin());
create policy "disputes_admin_write" on disputes for update using (is_admin());
create policy "disputes_insert_participants" on disputes for insert
  with check (
    exists (
      select 1 from bookings b where b.id = booking_id
      and (b.customer_id = auth.uid() or b.artist_id = auth.uid())
    )
  );

create policy "coupons_select_active" on coupons for select using (is_active or is_admin());
create policy "coupons_admin_write" on coupons for all using (is_admin()) with check (is_admin());

create policy "cms_select_all" on cms_blocks for select using (true);
create policy "cms_admin_write" on cms_blocks for all using (is_admin()) with check (is_admin());
