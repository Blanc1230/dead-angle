"""Writes sources.json (urls, sizes, checksums) from the repository listings fetched during research. Run once."""
import json, sys
R = sys.argv[1]
t = {x['path']: x for x in json.load(open(R + '/tree.json'))['tree']}
d = json.load(open(R + '/m2ma.json')); m = {x['path']: x for x in (d['tree'] if 'tree' in d else d)}
RB = 'https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/master/'
M2 = 'https://raw.githubusercontent.com/Mesh2Motion/mesh2motion-assets/main/'
AV = ['Male_Adult_07', 'Wood_Male_01', 'Delivery_Male_01', 'Police_Male_06', 'Male_Adult_05', 'Male_Adult_18', 'Police_Male_02', 'Security_Female_01', 'Male_Adult_12', 'Male_Adult_20', 'Business_Male_04', 'Female_Adult_07']
out = {'avatars': {}, 'rocketbox_motion': [], 'mesh2motion': [], 'style100': []}
for a in AV:
    fbx = next(p for p in t if p.endswith(f'/Export/{a}.fbx')); base = fbx.split('/Export/')[0]
    f = [fbx] + sorted(p for p in t if p.startswith(base + '/Textures/') and p.endswith('.tga'))
    out['avatars'][a] = [{'url': RB + p, 'size': t[p]['size'], 'blob': t[p]['sha']} for p in f]
RBM = '''m_idle_breathe_01 m_idle_breathe_02 m_idle_neutral_01 m_idle_neutral_02 m_idle_neutral_03 m_idle_neutral_05 m_idle_look_around_01 m_idle_look_around_02 m_idle_look_around_03 m_idle_nervous_01 m_idle_waiting_01
m_crouch_idle m_sit_chair_breathe_01 m_sit_chair_idle_neutral_01 m_sit_chair_idle_look_around m_sit_chair_idle_relaxed_01 m_listen_door m_try_door_inwards m_walk_neutral_01 m_walk_slow_01 m_walk_stroll_01 m_run_neutral_01 m_run_slow_01 m_walk_fast_01 m_walk_fast_02 m_run_fast_01 m_run_neutral_02 m_idle_neutral_06 m_idle_neutral_08 m_turn_left_90 m_turn_right_90'''.split()
for a in RBM:
    p = next(p for p in t if p.endswith('/' + a + '.max.fbx')); out['rocketbox_motion'].append({'url': RB + p, 'size': t[p]['size'], 'blob': t[p]['sha'], 'name': a})
M = '''combat/reactions/death-A combat/reactions/death-B combat/reactions/death-C combat/reactions/death-d combat/reactions/death-spin_RM combat/reactions/hit-chest combat/reactions/hit-head combat/reactions/hit-knockback combat/reactions/dizzy
combat/ranged/rifle-idle combat/ranged/rifle-walk combat/ranged/rifle-run combat/ranged/rifle-reload combat/ranged/pistol-idle combat/ranged/pistol-idle-aim combat/ranged/pistol-reload idles/kneel idles/crouch-idle locomotion/crouch-walk'''.split()
for a in M:
    d, n = a.rsplit('/', 1); p = f'rigs/human/{d}/animation-human-{n}.blend'; out['mesh2motion'].append({'url': M2 + p, 'size': m[p]['size'], 'blob': m[p]['sha'], 'name': n})
want = {f'{s}_{k}' for s, ks in (('Neutral', 'FW BW SW FR BR SR ID'), ('BentKnees', 'FW BW SW FR SR BR ID'), ('Crouched', 'FW BW SW FR SR BR ID'), ('Rushed', 'FW FR'), ('Followed', 'FW')) for k in ks.split()}
for l in open(R + '/100style.txt'):
    q = l.split()
    if len(q) == 4 and '__MACOSX' not in l and q[3].endswith('.bvh') and q[3].split('/')[-1][:-4] in want:
        out['style100'].append({'name': q[3].split('/')[-1][:-4], 'packed': int(q[0]), 'size': int(q[1]), 'offset': int(q[2])})
out['style100_url'] = 'https://zenodo.org/api/records/8127870/files/100STYLE.zip/content'
json.dump(out, open('sources.json', 'w'), indent=1)
print({k: len(v) for k, v in out.items()})
