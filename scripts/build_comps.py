"""data/comps.json: the API-Football league id of each competition in the game, for its badge.
Usage: python3 scripts/build_comps.py [folder with .env]"""
import json, os, sys
import apif

ROOT = os.path.join(os.path.dirname(__file__), '..')
if len(sys.argv) > 1: apif.ROOT = sys.argv[1]
# the game's name: the API's name and country
WANT = {
    'Premier League': ('Premier League', 'England'), 'Championship': ('Championship', 'England'), 'League One': ('League One', 'England'), 'League Two': ('League Two', 'England'),
    'La Liga': ('La Liga', 'Spain'), 'La Liga 2': ('Segunda División', 'Spain'), 'Primera Federación G1': ('Primera División RFEF - Group 1', 'Spain'), 'Primera Federación G2': ('Primera División RFEF - Group 2', 'Spain'),
    'Bundesliga': ('Bundesliga', 'Germany'), '2. Bundesliga': ('2. Bundesliga', 'Germany'), '3. Liga': ('3. Liga', 'Germany'),
    'Serie A': ('Serie A', 'Italy'), 'Serie B': ('Serie B', 'Italy'), 'Ligue 1': ('Ligue 1', 'France'), 'Ligue 2': ('Ligue 2', 'France'), 'Ligue 3': ('Ligue 3', 'France'),
    'FA Cup': ('FA Cup', 'England'), 'League Cup': ('League Cup', 'England'), 'EFL Trophy': ('EFL Trophy', 'England'), 'Community Shield': ('Community Shield', 'England'),
    'Copa del Rey': ('Copa del Rey', 'Spain'), 'Supercopa de España': ('Super Cup', 'Spain'), 'DFB-Pokal': ('DFB Pokal', 'Germany'), 'DFL-Supercup': ('Super Cup', 'Germany'),
    'Coppa Italia': ('Coppa Italia', 'Italy'), 'Supercoppa Italiana': ('Super Cup', 'Italy'), 'Coupe de France': ('Coupe de France', 'France'), 'Coupe de la Ligue': ('Coupe de la Ligue', 'France'), 'Trophée des Champions': ('Trophée des Champions', 'France'),
    'Champions League': ('UEFA Champions League', 'World'), 'Europa League': ('UEFA Europa League', 'World'), 'Conference League': ('UEFA Europa Conference League', 'World'), 'UEFA Super Cup': ('UEFA Super Cup', 'World'),
}
all_ = apif.get('leagues').get('response', [])
found = {(x['league']['name'], x['country']['name']): x['league']['id'] for x in all_}
out = {n: found[k] for n, k in WANT.items() if k in found}
for n, k in WANT.items():
    if k not in found:
        print('unconfirmed', n, k, 'near:', sorted((x['league']['id'], x['league']['name']) for x in all_ if x['country']['name'] == k[1])[:60])
json.dump(out, open(os.path.join(ROOT, 'data/comps.json'), 'w'), indent=1, ensure_ascii=False)
print(len(out), 'of', len(WANT), '(leagues seen: %d)' % len(all_))
