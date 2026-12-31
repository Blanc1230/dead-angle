#!/bin/zsh
# Rebuilds every opponent asset from the original sources. Steps can be run one by one; raw files are deleted at the end.
set -e
cd ${0:h}; PY=$PWD/../../tools/venv/bin/python; RAW=$PWD/../../downloads/characters; B=$RAW/build
$PY fetch.py motion; $PY fetch.py fbx                                   # verified downloads (sources.json)
$PY masters.py                                                          # one avatar at a time: TGA -> lossless WebP, TGA deleted
../../tools/bl dump_avatar.py $B/npz $RAW/avatars/*/*.fbx               # geometry, weights, joints
../../tools/bl dump_rest.py $B/rest_male.npz $RAW/avatars/Male_Adult_07/Male_Adult_07.fbx
../../tools/bl dump_motion.py $B/mot_rb $RAW/motion/rocketbox_motion/*.fbx
../../tools/bl dump_motion.py $B/mot_m2m $RAW/motion/mesh2motion/*.blend
$PY build_motion.py                                                     # clips.bin (prints foot slip per gait)
$PY build_avatar.py; $PY details.py; $PY build_gear.py                  # meshes, textures, gear
$PY imports.py; $PY register.py
cd ../..; tools/gd import; tools/gd tool -t 300 res://qa/tools/characters_build.gd   # .res files with LODs, animation library
[[ "$1" == "--clean" ]] && rm -rf $RAW/avatars $RAW/motion $RAW/masters
