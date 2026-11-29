-- =====================================================================
-- TRIPSY - RPC save_itinerary
--
-- Menyimpan SATU itinerary lengkap (header + preferensi + hari + stop)
-- dalam satu transaksi. Dipakai oleh:
--   * aplikasi Flutter (buat / ubah itinerary manual)
--   * Edge Function generate-itinerary (hasil AI)
--
-- SECURITY INVOKER: berjalan sebagai user pemanggil, jadi seluruh RLS di
-- tabel itinerary tetap berlaku (user hanya bisa menulis miliknya sendiri).
-- Idempotent: aman dijalankan ulang di SQL Editor.
--
-- Bentuk JSON masukan (p):
-- {
--   "id": "uuid",                      -- opsional; kosong = itinerary baru
--   "trip_name": "Bali",
--   "budget": 5000000,
--   "ai_generated": false,
--   "preferences": {
--     "destination": "Bali", "start_date": "2026-12-01",
--     "end_date": "2026-12-03", "people_count": 2,
--     "travel_purpose": "Liburan", "extras": {}
--   },
--   "days": [
--     { "trip_date": "2026-12-01", "weather_summary": "28° Cerah",
--       "location": null,
--       "items": [
--         { "id": "uuid", "time_slot": "08:00", "activity": "Sarapan",
--           "category": "food", "description": "", "location": null,
--           "estimated_cost": 50000 }
--       ] }
--   ]
-- }
-- =====================================================================

create or replace function public.save_itinerary(p jsonb)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid    uuid := auth.uid();
  v_id     uuid := coalesce(nullif(p ->> 'id', '')::uuid, gen_random_uuid());
  v_prefs  jsonb := coalesce(p -> 'preferences', '{}'::jsonb);
  v_day    jsonb;
  v_item   jsonb;
  v_day_id uuid;
  v_day_no int := 0;
  v_item_no int;
begin
  if v_uid is null then
    raise exception 'Harus login untuk menyimpan itinerary'
      using errcode = '28000';
  end if;

  -- 1. header (RLS memastikan id milik orang lain tidak bisa ditimpa)
  insert into public.itineraries (id, user_id, trip_name, budget, ai_generated)
  values (
    v_id,
    v_uid,
    coalesce(nullif(p ->> 'trip_name', ''), v_prefs ->> 'destination', 'Trip'),
    nullif(p ->> 'budget', '')::numeric,
    coalesce((p ->> 'ai_generated')::boolean, false)
  )
  on conflict (id) do update
    set trip_name    = excluded.trip_name,
        budget       = excluded.budget,
        ai_generated = excluded.ai_generated;

  -- 2. preferensi (1:1)
  insert into public.itinerary_preferences (
    itinerary_id, destination, start_date, end_date,
    travel_purpose, people_count, travel_companion, active_hours, extras
  )
  values (
    v_id,
    v_prefs ->> 'destination',
    (v_prefs ->> 'start_date')::date,
    (v_prefs ->> 'end_date')::date,
    v_prefs ->> 'travel_purpose',
    coalesce((v_prefs ->> 'people_count')::int, 1),
    v_prefs ->> 'travel_companion',
    v_prefs ->> 'active_hours',
    coalesce(v_prefs -> 'extras', '{}'::jsonb)
  )
  on conflict (itinerary_id) do update
    set destination      = excluded.destination,
        start_date       = excluded.start_date,
        end_date         = excluded.end_date,
        travel_purpose   = excluded.travel_purpose,
        people_count     = excluded.people_count,
        travel_companion = excluded.travel_companion,
        active_hours     = excluded.active_hours,
        extras           = excluded.extras;

  -- 3. hari & stop: ganti seluruhnya (item ikut terhapus via cascade)
  delete from public.itinerary_days where itinerary_id = v_id;

  for v_day in
    select value from jsonb_array_elements(coalesce(p -> 'days', '[]'::jsonb))
  loop
    v_day_no := v_day_no + 1;

    insert into public.itinerary_days (
      itinerary_id, trip_date, sort_order, location, weather_summary
    )
    values (
      v_id,
      (v_day ->> 'trip_date')::date,
      v_day_no,
      v_day ->> 'location',
      v_day ->> 'weather_summary'
    )
    returning id into v_day_id;

    v_item_no := 0;
    for v_item in
      select value from jsonb_array_elements(coalesce(v_day -> 'items', '[]'::jsonb))
    loop
      v_item_no := v_item_no + 1;

      insert into public.itinerary_day_items (
        id, day_id, time_slot, activity, location, category,
        description, estimated_cost, sort_order
      )
      values (
        coalesce(nullif(v_item ->> 'id', '')::uuid, gen_random_uuid()),
        v_day_id,
        nullif(v_item ->> 'time_slot', ''),
        coalesce(nullif(v_item ->> 'activity', ''), 'Aktivitas'),
        nullif(v_item ->> 'location', ''),
        coalesce(nullif(v_item ->> 'category', ''), 'activity'),
        nullif(v_item ->> 'description', ''),
        coalesce((v_item ->> 'estimated_cost')::numeric, 0),
        v_item_no
      );
    end loop;
  end loop;

  return v_id;
end;
$$;

revoke all on function public.save_itinerary(jsonb) from public, anon;
grant execute on function public.save_itinerary(jsonb) to authenticated;
