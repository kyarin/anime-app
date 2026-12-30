"""Refresh the bundled catalog and generate an atomic Supabase import."""
import argparse
import json
import subprocess
import time
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import HTTPError

ROOT = Path(__file__).resolve().parents[1]
ASSET = ROOT / 'assets/catalog.json'
# AniList series ID -> TVmaze ID and additional AniList releases.
# Use explicit IDs to avoid mixing remakes and identically named series.
SERIES = {
    16498: (919, [100465, 139754]),
    161645: (67017, [200929, 170508, 186148, 218532]),
    127230: (63451, []),
    113415: (48450, [192809, 204066, 192810]),
    154587: (69956, [170068, 189513, 206425]),
    140960: (59698, [158928]),
    151807: (64632, []),
    101922: (41469, [178788, 195200, 195201]),
    153518: (69046, []),
    99426: (33934, []),
}


def fetch(url, payload=None):
    request = Request(url, data=json.dumps(payload).encode() if payload else None,
                      headers={'User-Agent': 'Peaknik/1.0', 'Content-Type': 'application/json'})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=30) as response:
                return json.load(response)
        except HTTPError as error:
            if error.code not in (429, 502, 503, 504) or attempt == 2:
                raise
            time.sleep(int(error.headers.get('Retry-After', 10)))


def anilist():
    ids = list(SERIES) + [i for _, extras in SERIES.values() for i in extras]
    query = """
    query ($ids: [Int]) {
      Page(perPage: 50) {
        media(id_in: $ids, type: ANIME) {
          ...release
          averageScore
          studios(isMain: true) { nodes { name } }
          relations { edges { node { ...release } } }
        }
      }
    }
    fragment release on Media {
      id format title { english romaji } startDate { year month day }
    }
    """
    result = fetch('https://graphql.anilist.co', {'query': query, 'variables': {'ids': ids}})
    items = {item['id']: item for item in result['data']['Page']['media']}
    if set(items) != set(ids):
        raise ValueError('Incomplete AniList response')
    return items


def related(media, extra_ids, items):
    releases = {edge['node']['id']: edge['node'] for edge in media['relations']['edges']
                if edge['node']['format'] in ('MOVIE', 'OVA', 'SPECIAL')}
    releases.update({key: items[key] for key in extra_ids})
    result = []
    for release in releases.values():
        date = release['startDate']
        title = release['title']
        result.append(dict(title=title['english'] or title['romaji'], kind=release['format'],
                           year=date['year'], id=release['id']))
    return sorted(result, key=lambda item: (item['year'] or 9999, item['id']))


def refresh(show, items):
    key = show['id']
    maze_id, extra_ids = SERIES[key]
    media = items[key]
    maze = fetch(f'https://api.tvmaze.com/shows/{maze_id}?embed=episodes')
    episodes = []
    seen = set()
    for row in maze['_embedded']['episodes']:
        if row['type'] != 'regular':
            continue
        pair = row['season'], row['number']
        if pair in seen or not all(pair):
            raise ValueError(f'Invalid episode {key}: {pair}')
        seen.add(pair)
        episodes.append(dict(season=pair[0], number=pair[1], aired_on=row['airdate'] or None,
                             title=row['name'], thumbnail=(row['image'] or {}).get('medium')))
    old = {(e['season'], e['number']) for e in show['episodes']}
    if not old.issubset(seen):
        raise ValueError(f'Review changed episode numbering for {key}: {old - seen}')
    studios = [node['name'] for node in media['studios']['nodes']]
    if key == 16498:
        studios.append('MAPPA')
    extras = related(media, extra_ids, items)
    if key == 16498 and not any('THE LAST ATTACK' in r['title'].upper() for r in extras):
        # The theatrical cut of the two finale specials is a separate edition.
        extras.append(dict(title='Attack on Titan: THE LAST ATTACK', kind='MOVIE', year=2024))
    show.update(episodes=sorted(episodes, key=lambda e: (e['season'], e['number'])),
                premiered=maze['premiered'], status=maze['status'], score=media['averageScore'],
                studios=studios, related=extras, tvmaze_id=maze_id)
    print(key, len(episodes), 'episodes', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true',
                        help='Import into the PostgreSQL database configured for psql')
    args = parser.parse_args()
    shows = json.loads(ASSET.read_text(encoding='utf8'))
    items = anilist()
    for show in shows:
        refresh(show, items)
        time.sleep(0.6)
    payload = json.dumps(shows, ensure_ascii=False, indent=2)
    # The SQL template runs as a project owner. Escape the entire JSON literal.
    template = (ROOT / 'tool/import_catalog.sql').read_text(encoding='utf8')
    sql = template.replace(':catalog_json', "'" + payload.replace("'", "''") + "'")
    output = ROOT / 'build/import_catalog.sql'
    output.parent.mkdir(exist_ok=True)
    output.write_text(sql, encoding='utf8')
    temp = ASSET.with_suffix('.tmp')
    temp.write_text(payload + '\n', encoding='utf8')
    if args.apply:
        subprocess.run(['psql', '-X', '-v', 'ON_ERROR_STOP=1', '-f', str(output)], check=True)
    temp.replace(ASSET)


if __name__ == '__main__':
    main()
