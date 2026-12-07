-- Schoonmaaklijst: één keer uitvoeren in Supabase → SQL Editor → New query → Run.
-- De tabel is niet direct leesbaar; de app werkt alleen via de twee functies hieronder,
-- en alleen met de lange geheime code uit de link.

create table if not exists public.schoonmaak_dagen (
  huis       text  not null,
  datum      date  not null,
  data       jsonb not null default '{}'::jsonb,
  bijgewerkt timestamptz not null default now(),
  primary key (huis, datum)
);
alter table public.schoonmaak_dagen enable row level security;
revoke all on public.schoonmaak_dagen from anon, authenticated;

create or replace function public.sm_lees(p_huis text)
returns table (datum date, data jsonb)
language sql security definer set search_path = public as $$
  select d.datum, d.data from schoonmaak_dagen d
  where d.huis = p_huis and length(p_huis) >= 20 and d.datum > current_date - 180
  order by d.datum;
$$;

create or replace function public.sm_schrijf(p_huis text, p_datum date, p_data jsonb)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if length(p_huis) < 20 then raise exception 'ongeldige code'; end if;
  if pg_column_size(p_data) > 100000 then raise exception 'te veel gegevens'; end if;
  insert into schoonmaak_dagen (huis, datum, data, bijgewerkt)
  values (p_huis, p_datum, p_data, now())
  on conflict (huis, datum) do update set data = excluded.data, bijgewerkt = now();
end $$;

revoke all on function public.sm_lees(text) from public;
revoke all on function public.sm_schrijf(text, date, jsonb) from public;
grant execute on function public.sm_lees(text) to anon, authenticated;
grant execute on function public.sm_schrijf(text, date, jsonb) to anon, authenticated;
