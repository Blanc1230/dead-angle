"""Writes docs/assets/characters.json from the source list."""
import json, os
import build_avatar as av, build_motion as bm
H = os.path.dirname(os.path.abspath(__file__)); out = []
RB = dict(creator='Microsoft (Rocketbox Studios)', license='MIT', license_file='docs/licenses/Microsoft-Rocketbox_MIT.txt', attribution='Microsoft Rocketbox Avatar Library, Copyright (c) 2020 Microsoft, MIT License')
S = json.load(open(f'{H}/sources.json')); byname = {v[0]: k for k, v in av.AV.items()}
for a, f in S['avatars'].items():
    k = byname[a]; m = 'Curved subdivision of the silhouette, new skeleton with twist bones, weights remapped, roughness and tint masks derived from the specular and colour maps, textures recompressed'
    if a in ('Police_Male_02', 'Police_Male_06', 'Security_Female_01'): m += '; every police, S.W.A.T. and security marking and the badge painted out; pistol removed'
    # single parts of an avatar that another one wears: the sewn cap of the denim man, the head under the balaclava
    also = {'denim': ', game/assets/characters/cap_outdoor.res, game/assets/characters/cap_sweat.res', 'heavy': ', game/assets/characters/bala.res'}.get(k, '')
    if k == 'denim': m += '; his cap also cut out, scaled and set on two other heads'
    if k == 'heavy': m += '; his head also used on its own with a balaclava painted on'
    out.append(dict(name=f'Rocketbox avatar {a}', source_url='https://github.com/microsoft/Microsoft-Rocketbox/tree/master/' + f[0]['url'].split('/master/')[1].split('/Export/')[0], modifications=m, project_path=f'game/assets/characters/{k}*.res, game/assets/characters/tex/{k}_*.webp' + also, **RB))
out.append(dict(name='Rocketbox animations: ' + ', '.join(sorted(bm.USED['rocketbox'])), source_url='https://github.com/microsoft/Microsoft-Rocketbox/tree/master/Assets/Animations', modifications='Transferred to our skeleton, cut into loops, feet cleaned', project_path='game/assets/characters/clips.res', **RB))
out.append(dict(name='Mesh2Motion human animations: ' + ', '.join(sorted(bm.USED['mesh2motion'])), creator='Mesh2Motion contributors, Quaternius', source_url='https://github.com/Mesh2Motion/mesh2motion-assets', license='CC0-1.0', license_file='docs/licenses/Mesh2Motion_CC0-1.0.txt', attribution='None required. Courtesy credit: Mesh2Motion, Quaternius', modifications='Retargeted to our skeleton; single poses combined with recorded sway', project_path='game/assets/characters/clips.res'))
out.append(dict(name='100STYLE Dataset: ' + ', '.join(sorted(bm.USED['style100'])), creator='Ian Mason, Sebastian Starke, Taku Komura', source_url='https://zenodo.org/records/8127870', license='CC-BY-4.0', license_url='https://creativecommons.org/licenses/by/4.0/', license_file='docs/licenses/CC-BY-4.0.txt', attribution='"100STYLE Dataset" by Ian Mason, Sebastian Starke and Taku Komura (https://zenodo.org/records/8127870), licensed under CC BY 4.0. Changes: gait cycles were cut out, averaged, retargeted and stretched.', modifications='Gait cycles cut out, averaged, retargeted to our skeleton, stride lengthened, feet cleaned', project_path='game/assets/characters/clips.res'))
out.append(dict(name='Opponent gear (plate carriers, chest rigs, belts, headsets) and detail textures', creator='DEAD ANGLE', source_url='source/characters/build_gear.py, source/characters/details.py', license='Original work', attribution='', modifications='', project_path='game/assets/characters/gear_*.res, game/assets/characters/tex/kit_gear_*.webp, game/assets/characters/tex/detail_*.webp'))
json.dump(out, open(os.path.normpath(f'{H}/../../docs/assets/characters.json'), 'w'), indent=1, ensure_ascii=False); print(len(out), 'entries')
