-- =====================================================================
-- TRIPSY - Ulasan destinasi berbasis Wikipedia (place_reviews)
--
-- Data destinasi (nama, deskripsi, foto, koordinat) TIDAK disimpan di
-- database: aplikasi mengambilnya langsung dari Wikipedia bahasa
-- Indonesia. Yang disimpan hanya ulasan user (rating + komentar), dikaitkan
-- ke artikel lewat ID halaman Wikipedia (wiki_lang + wiki_page_id).
--
-- Menggantikan destination_reviews (yang terikat ke tabel destinations).
-- Tabel lama dibiarkan agar migration awal tetap bisa dijalankan ulang.
--
-- Idempotent: aman dijalankan ulang di SQL Editor.
-- =====================================================================

create table if not exists public.place_reviews (
  id           uuid primary key default gen_random_uuid(),
  wiki_lang    text not null default 'id' check (wiki_lang ~ '^[a-z]{2,3}$'),
  wiki_page_id bigint not null check (wiki_page_id > 0),
  -- judul artikel saat diulas, untuk ditampilkan (mis. "Ulasan saya")
  wiki_title   text not null check (char_length(wiki_title) between 1 and 300),
  user_id      uuid not null references public.profiles (id) on delete cascade,
  rating       smallint not null check (rating between 1 and 5),
  comment      text check (comment is null or char_length(comment) <= 2000),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (user_id, wiki_lang, wiki_page_id)   -- satu ulasan per user per tempat
);

create index if not exists idx_place_reviews_page
  on public.place_reviews (wiki_lang, wiki_page_id, created_at desc);
create index if not exists idx_place_reviews_user
  on public.place_reviews (user_id, created_at desc);

drop trigger if exists trg_place_reviews_updated on public.place_reviews;
create trigger trg_place_reviews_updated
  before update on public.place_reviews
  for each row execute function public.set_updated_at();

-- ---- hak akses ------------------------------------------------------
alter table public.place_reviews enable row level security;

revoke all on public.place_reviews from anon, authenticated;
grant select on public.place_reviews to anon, authenticated;
grant insert (wiki_lang, wiki_page_id, wiki_title, user_id, rating, comment)
  on public.place_reviews to authenticated;
grant update (wiki_title, rating, comment)
  on public.place_reviews to authenticated;
grant delete on public.place_reviews to authenticated;

drop policy if exists "place_reviews_read_public" on public.place_reviews;
create policy "place_reviews_read_public" on public.place_reviews
  for select to anon, authenticated using (true);

drop policy if exists "place_reviews_insert_own" on public.place_reviews;
create policy "place_reviews_insert_own" on public.place_reviews
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "place_reviews_update_own" on public.place_reviews;
create policy "place_reviews_update_own" on public.place_reviews
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "place_reviews_delete_own" on public.place_reviews;
create policy "place_reviews_delete_own" on public.place_reviews
  for delete to authenticated using ((select auth.uid()) = user_id);

-- ---- ringkasan rating untuk banyak destinasi sekaligus ---------------
-- Flutter: supabase.rpc('place_ratings', params: {'p_page_ids': [123, 456]})
-- Hanya mengembalikan destinasi yang sudah punya ulasan.
create or replace function public.place_ratings(
  p_page_ids bigint[],
  p_lang text default 'id'
)
returns table (wiki_page_id bigint, rating_avg numeric, review_count int)
language sql
stable
security invoker
set search_path = ''
as $$
  select r.wiki_page_id,
         round(avg(r.rating)::numeric, 1) as rating_avg,
         count(*)::int as review_count
  from public.place_reviews r
  where r.wiki_lang = p_lang
    and r.wiki_page_id = any (p_page_ids)
  group by r.wiki_page_id;
$$;

revoke all on function public.place_ratings(bigint[], text) from public;
grant execute on function public.place_ratings(bigint[], text)
  to anon, authenticated;
