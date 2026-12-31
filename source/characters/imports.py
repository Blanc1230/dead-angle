"""Writes the Godot import settings next to the character textures (ASTC 4x4, mipmaps, normal maps as two channels)."""
import glob, os, sys
T = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/characters/tex'))
for f in sorted(glob.glob(T + '/*.webp')):
    if os.path.exists(f + '.import') and '--force' not in sys.argv: continue
    k = os.path.basename(f)[:-5].rsplit('_', 1)[-1]; hair = '_hair_' in f
    p = {'compress/mode': 2, 'compress/high_quality': 'true', 'compress/normal_map': 1 if k == 'n' else 2, 'mipmaps/generate': 'true', 'mipmaps/preserve_alpha_test_coverage': 'true' if hair else 'false', 'mipmaps/alpha_test_threshold': 0.45, 'roughness/mode': 1, 'process/fix_alpha_border': 'false', 'process/premult_alpha': 'false', 'detect_3d/compress_to': 0}
    open(f + '.import', 'w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/characters/tex/%s"\n\n[params]\n\n' % os.path.basename(f) + '\n'.join(f'{a}={b}' for a, b in p.items()) + '\n')
