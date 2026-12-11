
-- WASM MARKET DATABASE

create extension if not exists pgcrypto;

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid not null references public.categories(id),
  title text not null,
  description text default '',
  price numeric(12,2) not null check (price >= 0),
  city text not null,
  status text not null default 'pending'
    check (status in ('pending','approved','rejected')),
  created_at timestamptz default now()
);

create table if not exists public.listing_images (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id) on delete cascade,
  image_url text not null,
  created_at timestamptz default now()
);

insert into public.categories (name) values
('السيارات'), ('العقارات'), ('الأجهزة'), ('الأثاث'),
('المواشي'), ('الإلكترونيات'), ('الخدمات'), ('متنوعات')
on conflict (name) do nothing;

alter table public.categories enable row level security;
alter table public.listings enable row level security;
alter table public.listing_images enable row level security;

create policy "Categories public read"
on public.categories for select to anon, authenticated
using (true);

create policy "Approved listings public read"
on public.listings for select to anon, authenticated
using (status = 'approved' or auth.uid() = seller_id);

create policy "Users submit own pending listings"
on public.listings for insert to authenticated
with check (auth.uid() = seller_id and status = 'pending');

create policy "Visible listing images read"
on public.listing_images for select to anon, authenticated
using (
  exists (
    select 1 from public.listings l
    where l.id = listing_id
    and (l.status = 'approved' or l.seller_id = auth.uid())
  )
);

create policy "Owners add listing images"
on public.listing_images for insert to authenticated
with check (
  exists (
    select 1 from public.listings l
    where l.id = listing_id and l.seller_id = auth.uid()
  )
);

grant usage on schema public to anon, authenticated;
grant select on public.categories to anon, authenticated;
grant select on public.listings, public.listing_images to anon, authenticated;
grant insert on public.listings, public.listing_images to authenticated;
