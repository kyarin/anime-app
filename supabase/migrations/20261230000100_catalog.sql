create table public.anime (
  id integer primary key,
  title text not null,
  poster text not null,
  banner text,
  genres text[] not null,
  summary text not null,
  trend_rank integer not null,
  published boolean not null default false
);

create table public.episodes (
  anime_id integer references public.anime on delete cascade,
  season integer check (season > 0),
  number integer check (number > 0),
  aired_on date,
  primary key (anime_id, season, number)
);

alter table public.anime enable row level security;
alter table public.episodes enable row level security;
revoke all on public.anime, public.episodes from public, anon, authenticated;
grant select on public.anime, public.episodes to anon, authenticated;

create policy "Published series" on public.anime for select
  to anon, authenticated using (published);
create policy "Episodes of published series" on public.episodes for select
  to anon, authenticated using (
    exists (select 1 from public.anime where id = anime_id and published)
  );

-- Seed the original preview selection. Dates are known season finales only.
insert into public.anime (id,title,poster,banner,genres,summary,trend_rank,published) values
  (16498, 'Attack on Titan', 'bx16498-buvcRTBx4NSm.jpg', null, array['Action', 'Drama'], 'When giants breach his city’s walls, Eren joins the fight to reclaim his home.', 1, true),
  (161645, 'The Apothecary Diaries', 'bx161645-QLbzHXiYRgV2.jpg', null, array['Mystery', 'Drama'], 'Maomao puts her knowledge of poisons to work solving mysteries inside the imperial palace.', 2, true),
  (127230, 'Chainsaw Man', 'bx127230-DdP4vAdssLoz.png', null, array['Action', 'Horror'], 'Denji makes a pact with his chainsaw devil and gets a second chance at an ordinary life.', 3, true),
  (113415, 'Jujutsu Kaisen', 'bx113415-LHBAeoZDIsnF.jpg', null, array['Action', 'Supernatural'], 'Yuji enters the world of jujutsu sorcerers after swallowing a cursed object.', 4, true),
  (154587, 'Frieren: Beyond Journey’s End', 'bx154587-qQTzQnEJJ3oB.jpg', 'frieren.jpg', array['Adventure', 'Fantasy'], 'Decades after defeating the Demon King, an elven mage retraces her journey to understand the friends she outlived.', 5, true),
  (140960, 'Spy × Family', 'bx140960-Kb6R5nYQfjmP.jpg', null, array['Comedy', 'Action'], 'A spy builds a family for an undercover mission. His new daughter can read minds.', 6, true),
  (151807, 'Solo Leveling', 'bx151807-it355ZgzquUd.png', null, array['Action', 'Fantasy'], 'A hunter survives a deadly dungeon and discovers he can grow stronger with every quest.', 7, true),
  (101922, 'Demon Slayer: Kimetsu no Yaiba', 'bx101922-WBsBl0ClmgYL.jpg', null, array['Action', 'Fantasy'], 'Tanjiro searches for a way to turn his sister back into a human.', 8, true),
  (153518, 'Delicious in Dungeon', 'bx153518-IVXPDY5ph3kO.jpg', null, array['Adventure', 'Comedy'], 'Short on supplies, a rescue party cooks the monsters it encounters on the way down.', 9, true),
  (99426, 'A Place Further Than the Universe', 'bx99426-ti5BL69Ip3kZ.png', null, array['Adventure', 'Drama'], 'Four friends set their sights on an expedition to Antarctica.', 10, true);

insert into public.episodes (anime_id, season, number, aired_on)
select id, season, n, case when n = total then finale end
from (values
  (16498, 1, 25, date '2013-09-28'),
  (161645, 1, 24, date '2024-03-24'),
  (127230, 1, 12, date '2022-12-28'),
  (113415, 1, 24, date '2021-03-27'),
  (154587, 1, 28, date '2024-03-22'),
  (140960, 1, 12, date '2022-06-25'),
  (151807, 1, 12, date '2024-03-31'),
  (101922, 1, 26, date '2019-09-28'),
  (153518, 1, 24, date '2024-06-13'),
  (99426, 1, 13, date '2018-03-27'),
  (161645, 2, 24, date '2025-07-04')
) as seasons(id, season, total, finale)
cross join lateral generate_series(1, total) as n;
