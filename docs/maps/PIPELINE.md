# World pipeline
`tools/build_map <id>` runs geometry, flora, assemble, bake, check, plan. Run parts alone with `--only=geometry,assemble,bake,check,shots,plan`; `--fast` skips the bake (only right when no lightmapped geometry changed).

| Step | Input | Output |
|---|---|---|
| geometry | `source/maps/<id>.py` with `source/kit/archkit.py`, `archparts.py`, `archprops.py` | `build/world/<id>/geometry.glb`, `map.json` |
| assemble | the two files, `game/materials/<name>.tres`, `game/assets/models/<id>/<id>.tscn`, `game/maps/<id>/environment.tres`, optional `<id>_extra.gd` (`build`, `finish`) | `game/maps/<id>/<id>.scn` |
| bake | the scene | `<id>.lmbake`, `<id>.exr` |
| check | scene and `map.json` | exit code 1 and `CHECK FAIL` lines |

## Writing a map
- Coordinates are Godot's (x east, y up, z south, metres). Declare `k.room(id, x0, z0, x1, z1, y0, y1, floor=, ceil=, wall=, walls={side: material}, open={side: True or [(a0, a1, y0, y1)]})` from inner face to inner face. Every room owns its floor, ceiling and wall faces, one lightmapped mesh per room, one probe per room.
- `k.opening`, `archparts.door`, `passage`, `glazing` cut every wall face near their plane and add chamfered reveals. A structural door opening is the clear size plus 50 x 25 mm; the Door scene brings its lining.
- Groups ending in `~` are thin or movable-looking details: no lightmap, lit by light probes.
- `light(mode=)`: `bake` (hidden in play, free), `hero` (live direct light with shadows, baked bounce; `split=0.5` bakes half of it softly), `live` (not baked, for lamps that start switched off). `switch=<room>` puts it on the wall switch of that room (`archparts.switches`).
- `archparts.decal(k, name, x, y, z, on=floor|wall|ceiling, yaw=, scale=, tint=, alpha=)` projects a mark of the material catalogue (wet footprints, leaks, tyre marks, tape). For a picture of the map itself use its `res://` path as the name and add `size=[w, h]` to the entity.
- `k.ent("marks", name=, pos=, yaw=)` makes a named `Marker3D` under `Markers` for mission logic.
- A map that others are using: `--as=<name>` assembles, bakes and checks `res://maps/<id>/<name>.scn` beside the real one.
- A room whose middle is taken by a desk or a table needs `probe_at=[x, y, z]`, otherwise its reflections are made of that table.
- Look at the geometry without Godot: `tools/bl source/kit/preview.py <id> <out dir> mark,mark`.

## Things that cost hours
- Bevels need tangents along their edge. Generated tangents can be parallel to the interpolated normal; any shader that writes `TANGENT` or `ANISOTROPY` then returns NaN and a reflection probe spreads it over the room as white. The assembler writes safe tangents.
- One visible object that moves in its vertex shader (`TIME` in `vertex()`) inside the range of a shadowed light makes that light redraw its shadow map every frame: 5000 draws instead of 250. The assembler switches off live shadows for such props; animate light energy, never its position.
- A reflection probe must reach past the walls by more than its `blend_distance`, or panes and mirrors on the wall reflect the sky.
- MultiMesh transforms are lost when a scene is saved headless. Use nodes or a merged mesh.
- While the assembler works the map is disabled, and a disabled body leaves the physics space. Rays in `finish()` work because the assembler keeps static bodies active; a rain shelter map baked without that is empty and it rains in every room. `tools/gd tool res://qa/tools/world_rain.gd --map=<id>` proves it dry.
- The engine lights a mesh from the baked light probes only when it is `GI_MODE_DYNAMIC`. Characters and weapons are created with the default and were black between the live lamps; `MapRoot` now marks everything that joins a lightmapped map.
- With the engine's default shadow atlas (tiles of four sizes) the lamps of a big house take the large tiles from each other every frame: 600 to 1300 repeated shadow draws for a still picture. `MapRoot` sets 16 equal tiles per quadrant; `res://qa/tools/world_atlas.gd` counts.
- Two doors closer than 2.6 m round a corner confuse a person as well as the bot: the second one is wanted before it can be seen.
- Nodes whose `_ready` changes saved properties (LightSwitch) must be added after the scene has left the tree.
- A lamp with a large `light_size` close to a ceiling leaks its highlight through the slab.
- `tools/venv/bin/python source/kit/audit_props.py <id>` lists props inside each other, inside walls and in front of doors. It needs only `map.json`, no engine.
- `res://qa/tools/world_people.gd` puts a person at 8 m in every important view and measures the lightness of head, torso and legs against the wall behind; `--seats` shows everybody who sits or leans.
- `res://qa/tools/world_stage.gd` renders tests into an offscreen viewport. macOS throttles a window that is completely covered by another one, so two full-size test windows starve each other.
- `res://qa/tools/world_ingame.gd` takes pictures out of a running mission with the player's own camera, weapon and interface. `--rainmark` paints every drop violet in a second picture: the quickest proof that it does not rain indoors.
- `res://qa/tools/world_menu_run.gd --minutes=10 --speed=4` leaves the real main menu alone and reports memory, slow frames, camera jumps and (with `--pictures`) the brightness at every change of a move.
- Measure with `tools/gd perf -- --fullscreen --screen 1 -- --qa=perf --map=<id>` when somebody works at the Mac: on the main display other windows cover the test and macOS stops drawing it.
