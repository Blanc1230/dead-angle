"""Fetches one avatar at a time, stores its textures as lossless WebP working masters and deletes the raw TGAs.
  python masters.py Name ...   (default: all of sources.json)"""
import glob, os, subprocess, sys
from PIL import Image
import fetch
M = os.path.join(fetch.RAW, 'masters'); os.makedirs(M, exist_ok=True)
for a in sys.argv[1:] or fetch.S['avatars']:
    d = os.path.join(fetch.RAW, 'avatars', a)
    names = [f['url'].rsplit('/', 1)[1][:-4] for f in fetch.S['avatars'][a][1:]]
    if all(os.path.exists(f'{M}/{n}.webp') for n in names): print(a, 'done'); continue
    subprocess.run([sys.executable, os.path.join(fetch.H, 'fetch.py'), 'avatar', a], check=True)
    for n in names:
        t = f'{d}/{n}.tga'; Image.open(t).save(f'{M}/{n}.webp', lossless=True, quality=40, method=2, exact=True); os.remove(t)
    print(a, len(names), 'masters', flush=True)
