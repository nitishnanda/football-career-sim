"""Build data/winners.json: the real champions, cup, super cup and European winners and top scorers from 2000/01 to 2025/26, from the
infobox of each season's Wikipedia article. A season that has no article or names no winner is left out, and the game shows nothing for it.
  {competition name in the game: {season start year: [winner, ...]}}   a top scorer: "<league> top scorer": [name, goals]
Run with: python3 scripts/build_winners.py
"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wiki

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
LAST = 2025
season = lambda name, first=None: lambda y: f'{y}–{str(y + 1)[2:] if y != 1999 else "2000"} {name(y) if callable(name) else name}'
single = lambda name: lambda y: f'{y} {name(y) if callable(name) else name}'
# competition as the game names it: (article title by season start year, first season it existed)
COMPS = {
    'Premier League': (season(lambda y: 'FA Premier League' if y < 2007 else 'Premier League'), 2000),
    'Championship': (season(lambda y: 'Football League First Division' if y < 2004 else 'Football League Championship' if y < 2016 else 'EFL Championship'), 2000),
    'League One': (season(lambda y: 'Football League Second Division' if y < 2004 else 'Football League One' if y < 2016 else 'EFL League One'), 2000),
    'League Two': (season(lambda y: 'Football League Third Division' if y < 2004 else 'Football League Two' if y < 2016 else 'EFL League Two'), 2000),
    'La Liga': (season('La Liga'), 2000), 'La Liga 2': (season('Segunda División'), 2000),
    'Bundesliga': (season('Bundesliga'), 2000), '2. Bundesliga': (season('2. Bundesliga'), 2000), '3. Liga': (season('3. Liga'), 2008),
    'Serie A': (season('Serie A'), 2000), 'Serie B': (season('Serie B'), 2000),
    'Ligue 1': (season(lambda y: 'French Division 1' if y < 2002 else 'Ligue 1'), 2000), 'Ligue 2': (season(lambda y: 'French Division 2' if y < 2002 else 'Ligue 2'), 2000),
    'Ligue 3': (season('Championnat National'), 2000),
    'FA Cup': (season('FA Cup'), 2000),
    'League Cup': (season(lambda y: 'Football League Cup' if y < 2016 else 'EFL Cup'), 2000),
    'EFL Trophy': (season(lambda y: 'Football League Trophy' if y < 2016 else 'EFL Trophy'), 2000),
    'Community Shield': (single(lambda y: 'FA Charity Shield' if y < 2002 else 'FA Community Shield'), 2000),
    'Copa del Rey': (season('Copa del Rey'), 2000), 'Supercopa de España': (single('Supercopa de España'), 2000),
    'DFB-Pokal': (season('DFB-Pokal'), 2000), 'DFL-Supercup': (single('DFL-Supercup'), 2010),
    'Coppa Italia': (season('Coppa Italia'), 2000), 'Supercoppa Italiana': (single('Supercoppa Italiana'), 2000),
    'Coupe de France': (season('Coupe de France'), 2000), 'Coupe de la Ligue': (season('Coupe de la Ligue'), 2000), 'Trophée des Champions': (single('Trophée des Champions'), 2000),
    'UEFA Super Cup': (single('UEFA Super Cup'), 2000),
    'Champions League': (season('UEFA Champions League'), 2000),
    'Europa League': (season(lambda y: 'UEFA Cup' if y < 2009 else 'UEFA Europa League'), 2000),
    'Conference League': (season(lambda y: 'UEFA Europa Conference League' if y < 2024 else 'UEFA Conference League'), 2021),
}

def plain(v):
    v = re.sub(r'<ref[^>]*/>|<ref.*?</ref>|<!--.*?-->', '', v, flags=re.S)
    v = re.sub(r'\{\{(?:flagicon|flag icon|fbaicon)[^}]*\}\}', '', v, flags=re.I)
    v = re.sub(r'\{\{(?:nowrap|nobreak|small)\s*\|([^{}]*)\}\}', r'\1', v, flags=re.I)
    v = re.sub(r'\{\{(?:fb|fbc)\s*\|[^{}]*\}\}', '', v, flags=re.I)
    v = re.split(r'<br\s*/?>|\{\{(?!sort)', v)[0]
    v = re.sub(r'\{\{sortname\|([^|}]*)\|([^|}]*)[^}]*\}\}', r'\1 \2', v)
    m = re.search(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]', v)
    v = m.group(1) if m else re.sub(r"'''?|\[|\]", '', v)
    return re.sub(r'\s*\(.*?\)\s*$', '', v.replace("'''", '').replace("''", '')).strip(" *†")

def field(box, *names):
    for n in names:
        m = re.search(r'\n\s*\|\s*' + n + r'\s*=[ \t]*([^\n]*)', box, re.I)
        if m and plain(m.group(1)):
            return m.group(1)
    return None

def main():
    out, missing = {}, []
    want = {title(y): (comp, y) for comp, (title, first) in COMPS.items() for y in range(first, LAST + 1)
            if not (comp == 'Coupe de la Ligue' and y > 2019)}
    pages = wiki.fetch(list(want), section0=True)
    for t, (comp, y) in want.items():
        box = pages.get(t) or ''
        w = field(box, 'winners', 'winner', 'champions', 'champion', 'champion1', 'winner1')
        if w:
            out.setdefault(comp, {})[y] = [plain(w)]
        else:
            missing.append(t)
        league = comp in ('Premier League', 'Championship', 'League One', 'League Two', 'La Liga', 'La Liga 2', 'Bundesliga', '2. Bundesliga', 'Serie A', 'Serie B', 'Ligue 1', 'Ligue 2', 'Champions League', 'Europa League')
        top = league and field(box, 'top goalscorer', 'top scorer', 'topscorer')
        if top:
            goals = re.search(r'(\d+)\s*(?:goals?|\))', re.sub(r'<ref[^>]*/>|<ref.*?</ref>', '', top, flags=re.S))
            if not goals:
                after = re.search(r'\n\s*\|\s*(?:top goalscorer|top scorer|topscorer)\s*=(.*?)\n\s*\|\s*\w[\w ]*=', box, re.S | re.I)
                goals = after and re.search(r'(\d+)\s*goals?', after.group(1))
            if plain(top) and goals:
                out.setdefault(comp + ' top scorer', {})[y] = [plain(top), int(goals.group(1))]
    json.dump(out, open(ROOT + '/data/winners_wiki.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0, sort_keys=True)
    print('missing', len(missing), missing)
    for k, v in sorted(out.items()):
        print(k, len(v), '|', ' ; '.join(f'{y}:{x[0]}' for y, x in sorted(v.items()))[:700])

main()
