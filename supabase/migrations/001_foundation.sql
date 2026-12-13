-- Run once in a new Supabase project. No live payments or automatic credit issuance.
begin;
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text check (char_length(display_name)<=80),
 created_at timestamptz not null default now()
);
create table public.card_catalog (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 description text,
 active boolean not null default false
);
create table public.card_inventory (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id),
 card_id uuid not null references public.card_catalog(id),
 physical_serial text unique,
 acquired_at timestamptz not null default now()
);
create table public.wallet_ledger (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id),
 bucket text not null check(bucket in ('cash','promo','buyback')),
 amount_cents bigint not null check(amount_cents <> 0),
 reference text not null unique,
 created_at timestamptz not null default now()
);
create table public.payment_requests (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id),
 kind text not null check(kind in ('deposit','withdrawal')),
 amount_cents bigint not null check(amount_cents > 0),
 status text not null default 'disabled' check(status in ('disabled','pending','settled','failed')),
 provider_reference text unique,
 created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
alter table public.card_catalog enable row level security;
alter table public.card_inventory enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.payment_requests enable row level security;
revoke all on public.profiles,public.card_catalog,public.card_inventory,public.wallet_ledger,public.payment_requests from anon,authenticated;
grant select on public.profiles,public.card_inventory,public.wallet_ledger,public.payment_requests to authenticated;
grant select on public.card_catalog to anon,authenticated;
create policy own_profile on public.profiles for select to authenticated using (auth.uid()=id);
create policy active_catalog on public.card_catalog for select to anon,authenticated using (active);
create policy own_inventory on public.card_inventory for select to authenticated using (auth.uid()=owner_id);
create policy own_ledger on public.wallet_ledger for select to authenticated using (auth.uid()=user_id);
create policy own_payments on public.payment_requests for select to authenticated using (auth.uid()=user_id);
commit;
-- Server-side posting, idempotency, reconciliation, identity checks, reserves,
-- admin authorization and provider approval must be implemented before live use.
