-- ==========================================================================
-- MenúSeguro · actualización 6 (la nota sale desde la primera valoración)
-- Supabase → SQL Editor → New query → pega esto → Run. Se puede ejecutar más de una vez.
-- Solo cambia cómo se calcula el resumen: no toca restaurantes, platos, cuentas ni notas.
-- ==========================================================================
-- Resumen público. dist = cuántas notas hay de 9-10, 7-8, 5-6, 3-4 y 1-2.
create or replace function public.ratings_summary(rids uuid[])
returns table (restaurant_id uuid, dishes int, n int, avg numeric, dist int[], tags jsonb)
language sql stable security definer set search_path = '' as $$
  select r.id,
    (select count(*)::int from public.dishes d where d.restaurant_id = r.id and btrim(d.name) <> ''),
    s.n,
    case when s.n >= 1 then s.media end,
    case when s.n >= 1 then s.dist end,
    case when s.n >= 1 then (
      select coalesce(jsonb_agg(jsonb_build_object('k', t.k, 'n', t.c) order by t.c desc, t.k), '[]'::jsonb)
      from (select u.k, count(distinct v.user_id)::int as c
            from public.ratings v cross join lateral unnest(v.tags) as u(k)
            where v.restaurant_id = r.id group by u.k) t) end
  from public.restaurants r
  cross join lateral (
    select count(*)::int as n, round(pg_catalog.avg(v.score), 1) as media,
      array[count(*) filter (where v.score >= 9),
            count(*) filter (where v.score in (7,8)),
            count(*) filter (where v.score in (5,6)),
            count(*) filter (where v.score in (3,4)),
            count(*) filter (where v.score <= 2)]::int[] as dist
    from public.ratings v where v.restaurant_id = r.id) s
  where r.id = any (rids[1:30]);
$$;
revoke all on function public.ratings_summary(uuid[]) from public;
grant execute on function public.ratings_summary(uuid[]) to anon, authenticated;
