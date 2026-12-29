"""Build data/managers.json: the real manager of each club at the start of each season, from the season article on Wikipedia as it
stood on 25 August of that year (its "Personnel and kits" table). A club that cannot be matched is left out, and the game makes a name up.
  {season: {club index in data/world.json: name}}     also prints what was and was not found
Run with: python3 scripts/build_managers.py
"""
import json, os, re, sys, time, unicodedata
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wiki

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
W = json.load(open(ROOT + '/data/world.json', encoding='utf8'))
efl = lambda n: lambda y: ('EFL ' if y >= 2016 else 'Football League ') + n
# (country, season article name by season)
PAGES = [('England', lambda y: 'Premier League'), ('England', efl('Championship')), ('England', lambda y: ('EFL ' if y >= 2016 else 'Football ') + 'League One'), ('England', lambda y: ('EFL ' if y >= 2016 else 'Football ') + 'League Two'),
         ('Spain', lambda y: 'La Liga'), ('Spain', lambda y: 'Segunda División'), ('Germany', lambda y: 'Bundesliga'),
         ('Germany', lambda y: '2. Bundesliga'), ('Germany', lambda y: '3. Liga'), ('Italy', lambda y: 'Serie A'), ('Italy', lambda y: 'Serie B'),
         ('France', lambda y: 'Ligue 1'), ('France', lambda y: 'Ligue 2'), ('France', lambda y: 'Championnat National')]

norm = lambda s: re.sub(r'[^a-z0-9]', '', unicodedata.normalize('NFKD', s).encode('ascii', 'ignore').decode().lower())
JUNK = r'\b(fc|cf|afc|sc|ac|as|us|ss|ssc|rc|cd|ud|sd|sv|vfb|vfl|tsg|fsv|spvgg|calcio|football|club|1\.|de|the)\b'
short = lambda s: norm(re.sub(JUNK, ' ', re.sub(r'\s*\(.*?\)', '', s.lower())))

def clean(cell):
    cell = re.sub(r'<ref[^>]*/>|<ref.*?</ref>|<!--.*?-->|<sup.*?</sup>', '', cell, flags=re.S)
    cell = re.sub(r'\{\{(?:flagicon|flag icon|fbaicon|flag)\b[^{}]*\}\}', '', cell, flags=re.I)
    for _ in range(4):   # templates sit inside one another
        cell = re.sub(r'\{\{sortname\|([^|{}]*)\|([^|{}]*)[^{}]*\}\}', r'\1 \2', cell, flags=re.I)
        cell = re.sub(r'\{\{sort\|[^|{}]*\|([^{}]*)\}\}', r'\1', cell, flags=re.I)
        cell = re.sub(r'\{\{(?:nobreak|nowrap|small|nwr)\s*\|([^{}]*)\}\}', r'\1', cell, flags=re.I)
        cell = re.sub(r'\{\{(?!sort|nobreak|nowrap|small|nwr)[^{}]*\}\}', '', cell, flags=re.I)
    cell = re.sub(r'^[\s|{]*(?:[\w-]+\s*=\s*"[^"]*"\s*)+\|', '', cell).strip(' |')
    links = re.findall(r'\[\[([^\]|]+)(?:\|([^\]]*))?\]\]', cell)
    text = re.sub(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]', r'\1', cell)
    text = re.sub(r"\'\'\'?|<[^>]+>|\[http\S+ ?|\]", ' ', text)
    return re.sub(r'\s+', ' ', text).strip(), [l[0] for l in links if not l[0].startswith(('File:', 'Image:'))]

def cells(row):
    """[(content, how many columns it covers)]"""
    out = []
    for line in row.split('\n'):
        line = line.strip()
        if not line or line.startswith(('|+', '|}', '{|')):
            continue
        if line[0] in '|!':
            for c in re.split(r'\|\||!!', line[1:]):
                span = re.match(r'[^\[\{|]*colspan\s*=\s*"?(\d+)', c)
                # drop a style="..." prefix, but not the pipe inside a link or template
                m = re.match(r'^[^\[\{|]*=[^\[\{|]*\|(?!\|)', c)
                out.append((c[m.end():] if m else c, int(span.group(1)) if span else 1))
        elif out:
            out[-1] = (out[-1][0] + ' ' + line, out[-1][1])
    return out

def personnel(text):
    """[(link targets, team, manager)] from every table with a team and a manager column"""
    found = []
    for table in re.findall(r'\{\|.*?\n\|\}', text, flags=re.S):
        rows = re.split(r'\n\|-[^\n]*', table)
        head = None
        for at, row in enumerate(rows):
            h, col = [], 0
            for c, span in cells(row):
                h.append((clean(c)[0].lower(), col, span))
                col += span
            team = next((x for x in h if re.match(r'(team|club)\b', x[0])), None)
            man = next((x for x in h if re.search(r'manager|head coach|^coach|trainer', x[0])), None)
            if team and man:
                head = (team[1], man[1], man[2])
                break
        if not head or any(re.search(r'outgoing|incoming|replaced', x[0]) for x in h):
            continue
        for row in rows[at + 1:]:
            c = [x for x, span in cells(row) for _ in range(span)]
            if len(c) <= max(head[:2]):
                continue
            t, links = clean(c[head[0]])
            # with a flag in one column and the name in the next, the name is the first that is not empty
            m = next((v for v in (clean(x)[0] for x in c[head[1]:head[1] + head[2]]) if v), '')
            m = re.split(r' \(| and | ?/ ?|;|,| & ', m)[0].strip(' *†‡')
            if t and m and not re.search(r'vacant|tbd|^tba|^-|^–|[{}|=\[\]]', m, re.I) and 2 < len(m) < 40:
                found.append((links, t, m))
    return found

def revision(title, stamp):
    f = os.path.join(wiki.CACHE, 'mgr ' + title + ' ' + stamp[:10] + '.txt')
    if os.path.exists(f):
        return open(f, encoding='utf8').read()
    text = wiki.fetch_at(title, stamp) or ''
    open(f, 'w', encoding='utf8').write(text)
    time.sleep(2)
    return text

def match(links, text, clubs):
    for i, c in clubs:
        if any(norm(l) == norm(c['title']) for l in links):
            return i
    for key in [text] + links:
        k = short(key)
        hit = [i for i, c in clubs if k and k in (short(c['name']), short(c['title']))]
        if len(hit) == 1:
            return hit[0]
    for key in [text] + links:   # "Cardiff City" for Cardiff, when only one club fits
        k = short(key)
        hit = [i for i, c in clubs for n in {short(c['name']), short(c['title'])} if k and n and (k.startswith(n) or n.startswith(k))]
        if len(set(hit)) == 1:
            return hit[0]
    return None

def main():
    out, miss, UNMATCHED = {}, [], set()
    for y in range(2013, 2026):
        season = {}
        for country, name in PAGES:
            title = f'{y}–{str(y + 1)[2:]} {name(y)}'
            clubs = [(i, c) for i, c in enumerate(W['clubs']) if next(d for d in W['divisions'] if d['short'] == c['div'])['country'] == country]
            text = None
            for stamp in (f'{y}-08-25T00:00:00Z', f'{y}-10-01T00:00:00Z'):
                text = revision(title, stamp)
                if text and personnel(text):
                    break
            rows = personnel(text) if text else []
            n = 0
            for links, t, m in rows:
                i = match(links, t, clubs)
                if i is None:
                    UNMATCHED.add(country + ': ' + t)
                elif str(i) not in season:
                    season[str(i)] = m
                    n += 1
            print(f'{title}: {len(rows)} rows, {n} matched', flush=True)
            if not rows:
                miss.append(title)
        out[str(y)] = season
    json.dump(out, open(ROOT + '/data/managers.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
    print('no table:', miss)
    print('unmatched:', sorted(UNMATCHED))
    for y, s in out.items():
        print(y, len(s))

main()
