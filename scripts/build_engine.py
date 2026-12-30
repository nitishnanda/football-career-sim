"""Writes ios/App/engine.html: the game data and the engine with no website code, for the iPhone app's hidden web view. Swift talks to GAME (src/56-bridge.js)."""
import glob, json, os

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
read = lambda p: open(p, encoding='utf8').read()
W = json.loads(read(root + '/data/world.json'))
# the same extra data as scripts/build.py. Badge ids are always in: the app's ShowLogos flag decides whether logos are drawn
for key, name in (('rating', 'rating'), ('wages', 'wages'), ('hist', 'historical'), ('euro', 'euro'), ('winners', 'winners'), ('managers', 'managers'), ('logos', 'logos'), ('nations', 'nations'), ('comps', 'comps'), ('boards', 'boards')): W[key] = json.loads(read(f'{root}/data/{name}.json'))
src = sorted(glob.glob(root + '/src/[0-4][0-9]-*.js')) + [root + '/src/' + f for f in ('54-pack.js', '55-migrate.js', '56-bridge.js')]
js = 'const REAL=' + json.dumps(W, ensure_ascii=False, separators=(',', ':')) + ';\n' + '\n'.join(read(f) for f in src)
if '</script' in js.lower(): raise SystemExit('the engine contains </script, which would end the page early')
os.makedirs(root + '/ios/App', exist_ok=True)
open(root + '/ios/App/engine.html', 'w', encoding='utf8').write('<!doctype html>\n<html lang="en"><head><meta charset="utf-8"><title>Engine</title></head><body><script>' + js + '</script></body></html>\n')
print('built ios/App/engine.html', os.path.getsize(root + '/ios/App/engine.html'), 'bytes from', len(src), 'files')
