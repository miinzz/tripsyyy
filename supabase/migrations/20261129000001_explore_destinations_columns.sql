-- =====================================================================
-- TRIPSY - Kolom tambahan untuk halaman Jelajahi (Explore)
--
-- Menambahkan kolom yang dibutuhkan oleh ExploreRepository &
-- ExploreDestination (`title`, `subtitle`, `maps_url`, `photos`,
-- `details`, `is_published`, `sort_order`) ke tabel `public.destinations`.
-- Idempotent: aman dijalankan ulang di SQL Editor.
-- =====================================================================

alter table public.destinations
  add column if not exists title text,
  add column if not exists subtitle text,
  add column if not exists maps_url text,
  add column if not exists photos jsonb not null default '[]'::jsonb,
  add column if not exists details jsonb not null default '[]'::jsonb,
  add column if not exists is_published boolean not null default true,
  add column if not exists sort_order int not null default 0;

create index if not exists idx_dest_published_sort
  on public.destinations (is_published, sort_order, created_at);

-- Isi title & subtitle dari name / city, province untuk baris yang sudah ada
update public.destinations
set
  title = coalesce(title, name),
  subtitle = coalesce(
    subtitle,
    nullif(concat_ws(', ', city, province), '')
  )
where title is null or subtitle is null;
