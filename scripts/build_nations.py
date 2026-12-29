"""data/nations.json: the API-Football team id of each senior men's national team, for its badge.
Usage: python3 scripts/build_nations.py [folder with .env]"""
import json, os, re, sys, time
import apif

ROOT = os.path.join(os.path.dirname(__file__), '..')
if len(sys.argv) > 1: apif.ROOT = sys.argv[1]
names = re.findall(r"\['([A-Za-z ]+)','\w+'\]", re.search(r'const NATS=(.*);', open(os.path.join(ROOT, 'src/10-data.js')).read()).group(1))
asked = {'South Korea': 'South%20Korea', 'Turkey': 'T%C3%BCrkiye'}   # the API's own names
same = {'Turkey': 'Türkiye'}
out = {}
for n in names:
    for wait in (0, 30, 65):   # over the per-minute limit the answer is empty
        time.sleep(wait)
        r = apif.get('teams', name=asked.get(n, n))
        if r.get('response'): break
    else: print(n, r.get('errors'))
    teams = [x['team'] for x in r.get('response', [])]
    # the senior men: flagged national, and the name has no U23, W or such behind it
    found = [t for t in teams if t['national'] and t['name'].replace('-', ' ') == same.get(n, n)]
    if len(found) == 1: out[n] = found[0]['id']
    else: print('unconfirmed', n, [(t['id'], t['name'], t['national']) for t in teams])
json.dump(out, open(os.path.join(ROOT, 'data/nations.json'), 'w'), indent=1)
print(len(out), 'of', len(names))
