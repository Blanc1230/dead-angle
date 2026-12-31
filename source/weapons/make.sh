#!/bin/zsh
# Rebuilds weapon assets.  source/weapons/make.sh <raw dir> <id>...      bake.py and compose.py; <raw dir>/tex gets the textures. Then, in this order:
#   tools/bl source/weapons/world.py <id> <raw> <raw>/tex                  light version for opponents, magazine as its own node
#   tools/venv/bin/python source/weapons/solve.py <raw> [rifle pistol support under mag shell clamp]     hands on the real models -> grips.json, <raw>/poses.json
#   tools/gd tool res://qa/tools/weapons_build.gd --src=<raw> --tex=<raw>/tex --ids=<id>,<id>             meshes, materials and scenes in game/assets/weapons
#       (only new grips: copy <raw>/poses.json to game/assets/weapons/arms/, then the same call with --scene, and with --world --keeptex)
#   tools/bl source/weapons/studio.py <raw> <raw>/tex game/assets/ui/weapons 128 <id>...                  catalogue pictures, also of flash, decoy, dressing
#   tools/bl source/weapons/remeta.py <raw> <id>                           new markers, texts and metadata without baking again
here=${0:A:h}; root=$here/../..; raw=$1; shift; mkdir -p $raw
one() { local id=$1 res=4096; [[ $id == lode9 || $id == optics ]] && res=2048
  $root/tools/bl $here/bake.py $id $raw $res 2>&1 | egrep "UV|FLIP|BAKED|Error|rror:|line " ; $root/tools/venv/bin/python $here/compose.py $id $raw $raw/tex; }
for id in $@; do one $id & while (( $(jobs -r | wc -l) >= 2 )); do sleep 1; done; done; wait
