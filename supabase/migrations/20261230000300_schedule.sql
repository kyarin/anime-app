-- Supabase Cron runs in UTC. Only the owner can invoke these routines.
begin;
create extension if not exists pg_cron;
create extension if not exists http with schema extensions;
create schema if not exists peaknik_sync;
revoke all on schema peaknik_sync from public, anon, authenticated;

create or replace function peaknik_sync.refresh_episodes()
returns integer language plpgsql security invoker set search_path = pg_catalog
as $body$
declare
  series record;
  response record;
  data jsonb;
  items jsonb;
  total integer := 0;
begin
  if not pg_try_advisory_xact_lock(729311, 1) then
    raise exception 'Episode refresh already running';
  end if;
  for series in select id, tvmaze_id from public.anime
    where published and tvmaze_id is not null order by id
  loop
    select status, content into response from extensions.http_get(
      'https://api.tvmaze.com/shows/' || series.tvmaze_id || '?embed=episodes');
    if response.status <> 200 then
      raise exception 'TVmaze HTTP % for series %', response.status, series.id;
    end if;
    data := response.content::jsonb;
    select jsonb_agg(item) into items
    from jsonb_array_elements(data #> '{_embedded,episodes}') item
    where item->>'type' = 'regular';
    if (data->>'id')::int is distinct from series.tvmaze_id or items is null
      or exists (
        select season, number from public.episodes where anime_id = series.id
        except select season, number from jsonb_to_recordset(items) as e(season int, number int)
      ) then
      raise exception 'Incomplete TVmaze data for series %', series.id;
    end if;

    insert into public.episodes as old (anime_id, season, number, title, aired_on, thumbnail)
    select series.id, season, number, name, nullif(airdate, '')::date, image->>'medium'
    from jsonb_to_recordset(items) as e(season int, number int, name text, airdate text, image jsonb)
    on conflict (anime_id, season, number) do update set
      title = coalesce(excluded.title, old.title),
      aired_on = coalesce(excluded.aired_on, old.aired_on),
      thumbnail = coalesce(excluded.thumbnail, old.thumbnail)
    where (old.title, old.aired_on, old.thumbnail) is distinct from
      (excluded.title, excluded.aired_on, excluded.thumbnail);

    update public.anime set status = coalesce(data->>'status', status),
      premiered = coalesce((data->>'premiered')::date, premiered)
    where id = series.id;
    total := total + jsonb_array_length(items);
    perform pg_sleep(0.55);
  end loop;
  return total;
end
$body$;

create or replace function peaknik_sync.refresh_metadata()
returns integer language plpgsql security invoker set search_path = pg_catalog
as $body$
declare
  ids int[];
  response record;
  items jsonb;
  query_text text := 'query ($ids:[Int]) { Page(perPage:50) {
    media(type:ANIME,id_in:$ids,sort:TRENDING_DESC) {
      id averageScore studios(isMain:true){nodes{name}}
      relations{nodes{id format title{english romaji} startDate{year}}}
    }
  }}';
begin
  if not pg_try_advisory_xact_lock(729311, 2) then
    raise exception 'Metadata refresh already running';
  end if;
  select array_agg(id order by id) into ids from public.anime where published;
  if ids is null or cardinality(ids) > 50 then
    raise exception 'Expected 1 to 50 published series';
  end if;
  select status, content into response from extensions.http_post(
    'https://graphql.anilist.co',
    jsonb_build_object('query',query_text,'variables',jsonb_build_object('ids',ids))::text,
    'application/json');
  if response.status <> 200 then
    raise exception 'AniList HTTP %', response.status;
  end if;
  items := response.content::jsonb #> '{data,Page,media}';
  if (select array_agg((m->>'id')::int order by (m->>'id')::int)
      from jsonb_array_elements(items) m) is distinct from ids then
    raise exception 'Incomplete AniList data';
  end if;

  update public.anime a set
    score = coalesce((m->>'averageScore')::int,a.score),
    trend_rank = pos,
    studios = array(
      select distinct studio from (
        select unnest(a.studios) as studio
        union all select node->>'name' from jsonb_array_elements(m #> '{studios,nodes}') node
      ) names where studio is not null order by studio
    ),
    related = coalesce((
      select jsonb_agg(release order by release->>'year',release->>'title') from (
        select old as release from jsonb_array_elements(a.related) old
        where not exists (
          select 1 from jsonb_array_elements(m #> '{relations,nodes}') r
          where r->>'id'=old->>'id' and r->>'format' in ('MOVIE','OVA','SPECIAL')
        )
        union all
        select jsonb_build_object('id',r->'id','kind',r->'format',
          'title',coalesce(r #>> '{title,english}',r #>> '{title,romaji}'),
          'year',r #> '{startDate,year}')
        from jsonb_array_elements(m #> '{relations,nodes}') r
        where r->>'format' in ('MOVIE','OVA','SPECIAL')
      ) releases
    ), '[]'::jsonb)
  from jsonb_array_elements(items) with ordinality as media(m,pos)
  where a.id = (m->>'id')::int;
  return cardinality(ids);
end
$body$;

revoke execute on all functions in schema peaknik_sync from public, anon, authenticated;
select cron.schedule('peaknik-episodes', '15 19 * * *', 'select peaknik_sync.refresh_episodes()');
select cron.schedule('peaknik-metadata', '20 19 * * *', 'select peaknik_sync.refresh_metadata()');
commit;
select jobname,schedule,active from cron.job where jobname in ('peaknik-episodes','peaknik-metadata');
