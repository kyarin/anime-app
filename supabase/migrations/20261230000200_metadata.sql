alter table public.anime
  add column premiered date,
  add column status text,
  add column score integer check (score between 0 and 100),
  add column studios text[] not null default '{}',
  add column related jsonb not null default '[]',
  add column tvmaze_id integer;

alter table public.episodes
  add column title text,
  add column thumbnail text;
