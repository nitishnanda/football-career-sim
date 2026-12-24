"""Writes data/logos.json: {club name: API-Football team id}, from data/apif_world.json. Run again whenever the club list changes."""
import json, os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ids = {c['name']: c['id'] for c in json.load(open(root + '/data/apif_world.json', encoding='utf8'))}
clubs = [c['name'] for c in json.load(open(root + '/data/world.json', encoding='utf8'))['clubs']]
missing = [n for n in clubs if n not in ids]
json.dump({n: ids[n] for n in clubs if n in ids}, open(root + '/data/logos.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
print(len(clubs) - len(missing), 'clubs with a logo id; missing:', missing or 'none')
