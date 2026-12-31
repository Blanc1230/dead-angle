"""Downloads the raw third-party files listed in sources.json and verifies size and checksum.
  python fetch.py motion | python fetch.py fbx | python fetch.py avatar <Name>"""
import concurrent.futures as cf, hashlib, json, os, struct, sys, time, urllib.request, zlib
H = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.normpath(os.path.join(H, '../../downloads/characters'))
S = json.load(open(os.path.join(H, 'sources.json')))
def get(url, rng=None):
    h = {'User-Agent': 'asset-fetch/1.0'}
    if rng: h['Range'] = f'bytes={rng[0]}-{rng[1]}'
    for k in range(4):
        try: return urllib.request.urlopen(urllib.request.Request(url, headers=h), timeout=120).read()
        except Exception as e:
            if k == 3: raise
            time.sleep(2 + 3 * k)
def blob(f, folder):
    dst = os.path.join(folder, f['url'].rsplit('/', 1)[1])
    ok = lambda d: len(d) == f['size'] and hashlib.sha1(b'blob %d\0' % len(d) + d).hexdigest() == f['blob']
    if os.path.exists(dst) and ok(open(dst, 'rb').read()): return dst
    d = get(f['url'])
    if not ok(d): raise SystemExit('checksum mismatch ' + f['url'])
    open(dst, 'wb').write(d); return dst
def style(f, folder):
    dst = os.path.join(folder, f['name'] + '.bvh')
    if os.path.exists(dst) and os.path.getsize(dst) == f['size']: return dst
    r = get(S['style100_url'], (f['offset'], f['offset'] + f['packed'] + 2000)); m, = struct.unpack('<H', r[8:10]); crc, = struct.unpack('<I', r[14:18]); fl, = struct.unpack('<H', r[6:8])
    nl, el = struct.unpack('<HH', r[26:30]); s = 30 + nl + el; d = r[s:s + f['packed']]; d = zlib.decompress(d, -15) if m == 8 else d
    if fl & 8: crc, = struct.unpack('<I', r[s + f['packed']:][4:8] if r[s + f['packed']:][:4] == b'PK\x07\x08' else r[s + f['packed']:][:4])
    if len(d) != f['size'] or zlib.crc32(d) != crc: raise SystemExit('checksum mismatch ' + f['name'])
    open(dst, 'wb').write(d); return dst
if __name__ == '__main__':
    if sys.argv[1] == 'motion':
        jobs = []
        with cf.ThreadPoolExecutor(6) as ex:
            for k, fn in (('rocketbox_motion', blob), ('mesh2motion', blob), ('style100', style)):
                d = os.path.join(RAW, 'motion', k); os.makedirs(d, exist_ok=True); jobs += [ex.submit(fn, f, d) for f in S[k]]
            for j in jobs: j.result()
        print('motion files', len(jobs))
    else:
        only_fbx = sys.argv[1] == 'fbx'
        for a in sys.argv[2:] or S['avatars']:
            d = os.path.join(RAW, 'avatars', a); os.makedirs(d, exist_ok=True)
            with cf.ThreadPoolExecutor(4) as ex: r = list(ex.map(lambda f: blob(f, d), S['avatars'][a][:1] if only_fbx else S['avatars'][a]))
            print(a, len(r), 'files ok', flush=True)
