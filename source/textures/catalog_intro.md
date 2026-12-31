# Material catalogue
Shared surfaces, decals and skies. Tuned only in `source/textures/materials_table.py`; `make_materials.py` writes the `.tres` files.

## How to use
- Mesh **UVs are in metres**. Each material knows its own tile size. No tangents needed. Planks, board marks and vinyl sheets run along V.
- **Colliders** take `metadata/surface` from the material.
- **Dirt follows height.** Grime near the skirting, touched areas around 1.1 m and the two-tone band of `wall_ward_green` measure from the storey floor. Upper storeys: `mesh.set_instance_shader_parameter(&"floor_y", 3.4)`. `&"age"` (0 to 3, default 1) makes one mesh cleaner or dirtier.
- **Vertex colour is optional**; white means nothing. R below 1 = grime and soft occlusion in corners, G below 1 = worn edge, B below 1 = wet.
- `edge_wear` shows on smooth-shaded bevels only.
- Rooms with visible tile or panel layouts: `cell_origin` (metres) on a duplicated material shifts the grid so that joints start at a corner.
- `glass_frosted`, `glass_reeded` read the screen: opaque things behind them blur with distance, other transparent things behind them vanish. Clear glass panes need no thickness in the shader; use `glass_edge` on the narrow sides.
- Lightmaps: everything bakes with its real colour. The baker sees meshes at the origin, so height effects in the *bounce light* are approximate.

## Skies and skylines (`res://materials/sky/`)
`skyline_dusk|night|predawn.tscn` (class `Skyline`), `sky_*.tres` (Sky) and `environment_*.tres` (Environment with that sky, AgX).
- Origin = street level in the middle of a free plot; the first towers stand about 80 m away, the last at 3 km. For the 38th floor put the scene at `y = -150`.
- `heading` (degrees) turns the city, its reflections, haze and sun together. Never rotate or scale the node. `skyline.apply_to(environment)` sets the sky turned the same way, `skyline.sun_direction()` points towards the sun (`light.look_at_from_position(dir, Vector3.ZERO)`).
- At heading 0 the sunset glow of `dusk` lies at 224 degrees clockwise from -Z (behind and to the left of a camera that looks along -Z). `heading = -150` brings it in front of windows that face -Z; the tall cluster stands ahead and to the right at heading 0.
- `free_radius` (metres) removes the near towers and street lights, for a villa outside the city: 500 with the scene at `y = -40` to `-60`.
- **The camera needs `far = 5000`.** The towers light themselves, take no shadows and are skipped by the baker. Measured cost of the city: 0.7 to 0.9 ms GPU at 1920 x 1080 (M5, two other windows open).

## Rebuilding
`python source/textures/fetch.py textures|hdri|models`, `pack.py`, `decals.py`, `make_materials.py`, `tools/gd import`, `tools/gd tool -w res://qa/tools/materials_skyline_build.gd`; props: `tools/bl source/textures/props_convert.py`, `props_pack.py`, `tools/gd import`, `tools/gd tool res://qa/tools/materials_props_build.gd`; this file: `make_docs.py`. Checks: `materials_verify.gd`, `materials_albedo.gd` (what the baker sees), `materials_perf.gd`, pictures `materials_sheet.gd [--view=close]`.
