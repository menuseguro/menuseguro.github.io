-- ==========================================================================
-- MenúSeguro · actualización 5 (valoraciones de los restaurantes, nota sobre 10)
-- Supabase → SQL Editor → New query → pega esto → Run. Se puede ejecutar más de una vez.
--
--   · Cada cliente con cuenta (correo confirmado) puede poner UNA nota del 1 al 10
--     a cada restaurante, y cambiarla o borrarla cuando quiera.
--   · El dueño no puede valorar su propio restaurante con esa misma cuenta.
--   · Nadie puede ver quién ha puesto cada nota: solo se publican los totales,
--     y la media no aparece hasta que hay 3 valoraciones.
-- ==========================================================================
create table if not exists public.ratings (
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  user_id       uuid not null default auth.uid() references auth.users(id) on delete cascade,
  score         smallint not null check (score between 1 and 10),
  tags          text[] not null default '{}'
                check (cardinality(tags) <= 6 and tags <@ array['comida','trato','alergenos','rapido','precio','sitio']),
  created_at    timestamptz not null default now(),
  primary key (restaurant_id, user_id)
);
create index if not exists ratings_user_idx on public.ratings(user_id);

alter table public.ratings enable row level security;
revoke all on public.ratings from anon, authenticated;
grant select, insert, update, delete on public.ratings to authenticated;

drop policy if exists "valoraciones: ver la propia"    on public.ratings;
drop policy if exists "valoraciones: crear la propia"  on public.ratings;
drop policy if exists "valoraciones: cambiar la propia" on public.ratings;
drop policy if exists "valoraciones: borrar la propia" on public.ratings;
create policy "valoraciones: ver la propia" on public.ratings for select using (user_id = auth.uid());
create policy "valoraciones: borrar la propia" on public.ratings for delete using (user_id = auth.uid());
create policy "valoraciones: crear la propia" on public.ratings for insert with check (
  user_id = auth.uid()
  and not coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false)
  and not exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner = auth.uid()));
create policy "valoraciones: cambiar la propia" on public.ratings for update using (user_id = auth.uid()) with check (
  user_id = auth.uid()
  and not coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false)
  and not exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner = auth.uid()));

-- Resumen público. dist = cuántas notas hay de 9-10, 7-8, 5-6, 3-4 y 1-2.
create or replace function public.ratings_summary(rids uuid[])
returns table (restaurant_id uuid, dishes int, n int, avg numeric, dist int[], tags jsonb)
language sql stable security definer set search_path = '' as $$
  select r.id,
    (select count(*)::int from public.dishes d where d.restaurant_id = r.id and btrim(d.name) <> ''),
    s.n,
    case when s.n >= 3 then s.media end,
    case when s.n >= 3 then s.dist end,
    case when s.n >= 3 then (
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
