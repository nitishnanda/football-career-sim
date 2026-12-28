"""Build data/euro.json: the clubs from nine more countries that fill the European competitions, with their real squads and managers for every
season from 2013/14 to 2025/26, and how many places each country really had. Same source as build_historical.py (read-only).

  clubs    [name, country, badge id or 0]                       the engine's club id is 1000 + the index
  players  [name, position, year of birth, nationality]
  seasons  {season: {club index: [ground, manager, [player index, market value in EUR m, minutes, ...]]}}
  places   {season: {ucl / uel / uecl: {country: places}}}      what is left of 32, 36 or 48 belonged to countries we do not have

Run with: python3 -I scripts/build_euro.py
"""
import collections, json, math, os, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_historical as H
from euro_names import NAMES, BADGES

ROOT, SEASONS = H.ROOT, H.SEASONS
NINE = {'PO1': 'Portugal', 'NL1': 'Netherlands', 'BE1': 'Belgium', 'TR1': 'Turkey', 'GR1': 'Greece', 'SC1': 'Scotland', 'DK1': 'Denmark', 'UKR1': 'Ukraine', 'RU1': 'Russia'}
COUNTRY = dict(NINE, GB1='England', ES1='Spain', L1='Germany', IT1='Italy', FR1='France')
COMPS = {'CL': 'ucl', 'EL': 'uel', 'UCOL': 'uecl'}
SPARE, SQUAD = 6, 24   # clubs a season beyond the places, so that the last ones in are not always the same; players a club


def places():
    dom = {r[i['club_id']]: r[i['domestic_competition_id']] for r, i in H.rd('clubs.csv')}
    seen = collections.defaultdict(set)
    for r, i in H.rd('games.csv'):
        c = COMPS.get(r[i['competition_id']])
        if c and int(r[i['season']]) in SEASONS and 'roup' in r[i['round']]:
            seen[int(r[i['season']]), c] |= {r[i['home_club_id']], r[i['away_club_id']]}
    out = {}
    for (s, c), ids in sorted(seen.items()):
        assert len(ids) in (32, 36, 48), (s, c, len(ids))
        n = collections.Counter(COUNTRY[dom[x]] for x in ids if dom.get(x) in COUNTRY)
        out.setdefault(str(s), {})[c] = dict(n.most_common(), size=len(ids))
    return out


def level(season, p):   # the rating the engine gives a market value (addReal)
    return 65 + .9 * math.log(max(p['v'], .05) / 5) / .155 - max(0, 24 - (season - p['by'])) * .9 + (3 if p['pos'] == 'GK' else 0)


def main():
    P = places()
    with tempfile.TemporaryDirectory() as tmp:
        H.LEAGUES, H.OUT_RAW = list(NINE), tmp
        H.stage1_extract()
        raw = {(k, s): json.load(open('%s/%s_%d.json' % (tmp, k, s), encoding='utf-8'))['clubs'] for k in NINE for s in SEASONS}
    clubs, players, out = {}, {}, {}
    for s in SEASONS:
        # a man who moved in January is only at the club he played most for, and one in the five big leagues that season is only there
        best = {}
        for k in ('GB1', 'ES1', 'L1', 'IT1', 'FR1'):
            for c in json.load(open('%s/data/hist/%s_%d.json' % (ROOT, k, s), encoding='utf-8'))['clubs']:
                for p in c['players']: best[p['n']] = (1e9, None)
        for k in NINE:
            for c in raw[k, s]:
                for p in c['players']: best[p['n']] = max(best.get(p['n'], (0, '')), (p['mn'], c['name']), key=lambda x: x[0])
        L = []
        for k in NINE:
            for c in raw[k, s]:
                sq = sorted((p for p in c['players'] if best[p['n']][1] == c['name']), key=lambda p: -level(s, p) - p['mn'] / 400)[:SQUAD]
                if len(sq) >= 14: L.append((sum(sorted((level(s, p) for p in sq), reverse=True)[:14]) / 14, NINE[k], c, sq))
        L.sort(key=lambda x: -x[0])
        own = collections.Counter(); all_ = 0
        for v in P[str(s)].values():
            all_ += v['size']
            for c, n in v.items():
                if c != 'size': own[c] += n
        banned = own['Russia'] == 0   # out of Europe since 2022
        L = [x for x in L if not (banned and x[1] == 'Russia')]
        want = all_ - sum(own[c] for c in ('England', 'Spain', 'Germany', 'Italy', 'France')) + SPARE
        rank = collections.Counter(); keep = []
        for x in L:
            rank[x[1]] += 1
            if rank[x[1]] <= own[x[1]] + 1: keep.append(x)
        keep += [x for x in L if x not in keep][:max(0, want - len(keep))]
        out[str(s)] = {}
        for _, country, c, sq in keep:
            if c['name'] not in NAMES: print('NO NAME', country, repr(c['name']))
            ci = clubs.setdefault((NAMES.get(c['name'], c['name']), country), len(clubs)); row = []
            for p in sq:
                row += [players.setdefault((p['n'], p['pos'], p['by'], {'Türkiye': 'Turkey'}.get(p['nat'], p['nat'])), len(players)), p['v'], p['mn']]
            assert str(ci) not in out[str(s)], c['name']
            out[str(s)][str(ci)] = [c['ground'], c['mgr'], row]
        print(s, 'places', all_, 'of ours', want - SPARE, 'clubs', len(keep), 'banned Russia' if banned else '')
    d = dict(clubs=[[n, c, BADGES.get(n, 0)] for n, c in clubs], players=[list(p) for p in players], seasons=out, places=P)
    path = os.path.join(ROOT, 'data', 'euro.json')
    json.dump(d, open(path, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(len(clubs), 'clubs,', len(players), 'players,', round(os.path.getsize(path) / 1e3), 'KB')


if __name__ == '__main__':
    main()
