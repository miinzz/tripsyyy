-- =====================================================================
-- TRIPSY - Kunci ulasan/rating agar bersifat sekali kirim (immutable)
--
-- User yang belum memberi rating dapat mengirim 1 rating per destinasi
-- (unique user_id + wiki_lang + wiki_page_id). Setelah terkirim, user
-- hanya dapat melihat ratingnya dan tidak bisa mengubah atau menghapus.
--
-- Idempotent: aman dijalankan ulang di SQL Editor.
-- =====================================================================

revoke update, delete on public.place_reviews from authenticated;

drop policy if exists "place_reviews_update_own" on public.place_reviews;
drop policy if exists "place_reviews_delete_own" on public.place_reviews;
