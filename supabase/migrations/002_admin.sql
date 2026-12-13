begin;
create table public.admin_members (
 user_id uuid primary key references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
alter table public.admin_members enable row level security;
revoke all on public.admin_members from anon, authenticated;
grant select on public.admin_members to authenticated;
create policy own_admin_membership on public.admin_members for select to authenticated using (user_id = auth.uid());
create policy admin_profiles_read on public.profiles for select to authenticated using (exists(select 1 from public.admin_members where user_id=auth.uid()));
create policy admin_catalog_read on public.card_catalog for select to authenticated using (exists(select 1 from public.admin_members where user_id=auth.uid()));
create policy admin_inventory_read on public.card_inventory for select to authenticated using (exists(select 1 from public.admin_members where user_id=auth.uid()));
create policy admin_ledger_read on public.wallet_ledger for select to authenticated using (exists(select 1 from public.admin_members where user_id=auth.uid()));
create policy admin_payments_read on public.payment_requests for select to authenticated using (exists(select 1 from public.admin_members where user_id=auth.uid()));
commit;
-- Assign the owner only through the trusted SQL editor using their verified auth.users UUID.
-- No browser role can grant administrator access or modify financial records.
