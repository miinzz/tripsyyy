-- =====================================================================
-- TRIPSY - Bookmark destinasi (place_bookmarks)
--
-- Kenapa bukan `destination_bookmarks`?
--   Tabel lama itu menunjuk ke public.destinations (FK uuid). Tabel
--   destinations sudah tidak dipakai (data destinasi diambil langsung dari
--   Wikipedia) dan hanya bisa ditulis oleh service_role, jadi klien tidak
--   bisa membuat baris yang dibutuhkan FK tersebut. Tabel baru ini memakai
--   pola yang sama dengan `place_reviews`: kunci = ID halaman Wikipedia.
--
-- Selain kunci, disimpan "snapshot" ringan (judul, subjudul, foto, kategori)
-- supaya daftar Tersimpan bisa tampil tanpa memanggil Wikipedia satu per satu.
-- Tabel lama dibiarkan agar migration awal tetap bisa dijalankan ulang.
--
-- Idempotent: aman dijalankan ulang di SQL Editor.
-- =====================================================================

create table if not exists public.place_bookmarks (
  user_id      uuid   not null references auth.users (id) on delete cascade,
  wiki_lang    text   not null default 'id' check (wiki_lang ~ '^[a-z]{2,3}$'),
  wiki_page_id bigint not null check (wiki_page_id > 0),
  wiki_title   text   not null check (char_length(wiki_title) between 1 and 300),
  subtitle     text   check (subtitle  is null or char_length(subtitle)  <= 300),
  image_url    text   check (image_url is null or char_length(image_url) <= 1000),
  category     text   check (category  is null or char_length(category)  <= 40),
  created_at   timestamptz not null default now(),
  primary key (user_id, wiki_lang, wiki_page_id)   -- satu bookmark per tempat
);

create index if not exists idx_place_bookmarks_user
  on public.place_bookmarks (user_id, created_at desc);

-- ---- hak akses (privat: tiap user hanya melihat miliknya) -------------
alter table public.place_bookmarks enable row level security;

revoke all on public.place_bookmarks from anon, authenticated;
grant select, delete on public.place_bookmarks to authenticated;
grant insert (user_id, wiki_lang, wiki_page_id, wiki_title,
              subtitle, image_url, category)
  on public.place_bookmarks to authenticated;

drop policy if exists "place_bookmarks_select_own" on public.place_bookmarks;
create policy "place_bookmarks_select_own" on public.place_bookmarks
  for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "place_bookmarks_insert_own" on public.place_bookmarks;
create policy "place_bookmarks_insert_own" on public.place_bookmarks
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "place_bookmarks_delete_own" on public.place_bookmarks;
create policy "place_bookmarks_delete_own" on public.place_bookmarks
  for delete to authenticated using ((select auth.uid()) = user_id);
