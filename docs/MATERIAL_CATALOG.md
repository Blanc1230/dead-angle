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

## Pictures
![baked_villa.jpg](catalog/baked_villa.jpg)
![baked_ward.jpg](catalog/baked_ward.jpg)
![decals.jpg](catalog/decals.jpg)
![materials_1.jpg](catalog/materials_1.jpg)
![materials_2.jpg](catalog/materials_2.jpg)
![materials_3.jpg](catalog/materials_3.jpg)
![materials_4.jpg](catalog/materials_4.jpg)
![materials_5.jpg](catalog/materials_5.jpg)
![materials_6.jpg](catalog/materials_6.jpg)
![materials_7.jpg](catalog/materials_7.jpg)
![materials_8.jpg](catalog/materials_8.jpg)
![sky_dusk.jpg](catalog/sky_dusk.jpg)
![sky_dusk_office.jpg](catalog/sky_dusk_office.jpg)
![sky_night_villa.jpg](catalog/sky_night_villa.jpg)
![sky_predawn.jpg](catalog/sky_predawn.jpg)

## Materials
Use `load("res://materials/<name>.tres")`. `get_meta("surface")` gives the collider surface.

| name | surface | what it is | albedo / roughness as baked |
|---|---|---|---|
| concrete_board | concrete | board-marked wall, planks upright, tie holes | 0.38 / 0.71 |
| concrete_board_h | concrete | board-marked wall, planks horizontal | 0.38 / 0.71 |
| concrete_smooth | concrete | cast in smooth formwork, cloudy | 0.38 / 0.70 |
| concrete_panel | concrete | large cast panels with joints and four tie holes | 0.37 / 0.67 |
| concrete_ceiling | concrete | smooth light soffit | 0.41 / 0.60 |
| concrete_floor | concrete | power-floated and sealed floor | 0.26 / 0.40 |
| concrete_floor_rough | concrete | garage and plant room floor | 0.17 / 0.67 |
| walnut_panel | wood | veneered wall panels, satin, shadow gap | 0.07 / 0.41 |
| walnut_plain | wood | continuous veneer for furniture and doors | 0.07 / 0.43 |
| walnut_floor | wood | oiled planks along V | 0.07 / 0.43 |
| wood_espresso | wood | near-black stained oak | 0.04 / 0.46 |
| wood_oak_desk | wood | pale oak veneer for desks and panels | 0.27 / 0.46 |
| plaster_white | plaster | rolled matt white | 0.59 / 0.67 |
| plaster_warm | plaster | rolled matt warm grey-beige | 0.43 / 0.67 |
| plaster_grey | plaster | rolled matt mid grey | 0.24 / 0.67 |
| plaster_dark | plaster | charcoal accent wall | 0.04 / 0.67 |
| plaster_old | plaster | uneven older plaster with hairline cracks | 0.50 / 0.63 |
| wall_ward_green | plaster | two-tone hospital paint: green dado to 1.25 m, off-white above | 0.32 / 0.35 |
| wall_ward_white | plaster | aged off-white hospital paint | 0.47 / 0.44 |
| wall_ward_green_plain | plaster | green paint without band | 0.22 / 0.44 |
| ceiling_ward | plaster | stained plaster ceiling | 0.45 / 0.62 |
| marble_dark | stone | polished black slabs with fine veins | 0.02 / 0.12 |
| marble_dark_plain | stone | one polished slab: counters, table tops | 0.02 / 0.13 |
| marble_light | stone | honed pale marble slabs | 0.55 / 0.22 |
| marble_light_plain | stone | one pale slab | 0.55 / 0.19 |
| granite_counter | stone | dark speckled counter | 0.06 / 0.18 |
| terrazzo | stone | ground terrazzo with brass strips | 0.42 / 0.31 |
| tile_bath | tile | small glazed off-white tile, brick bond | 0.61 / 0.20 |
| tile_wet | tile | dark stoneware, wet film | 0.05 / 0.35 |
| tile_dark | tile | dark stoneware, dry | 0.06 / 0.44 |
| tile_ward | tile | old white wall tile, dirty joints | 0.55 / 0.26 |
| tile_ward_floor | tile | worn grey mosaic floor of wet rooms | 0.06 / 0.43 |
| glass_clear | glass | clean float glass, faint prints |  |
| glass_dirty | glass | neglected pane |  |
| glass_tinted | glass | grey solar glazing |  |
| glass_wired | glass | old wired safety glass |  |
| glass_frosted | glass | acid-etched: near things readable, far things dissolve |  |
| glass_reeded | glass | vertical flutes |  |
| glass_edge | glass | narrow sides of panes: polished green edge |  |
| mirror | glass | silvered mirror | 0.86 / 0.03 |
| screen_off | glass | dark display | 0.00 / 0.12 |
| lens_dark | glass | camera and sensor windows | 0.00 / 0.05 |
| light_panel_cool | plastic | lit diffuser, 4000 K |  |
| light_panel_warm | plastic | lit diffuser, 2900 K |  |
| light_panel_off | plastic | the same, dark |  |
| metal_perforated | metal | black perforated sheet, 5 mm holes: rack doors, vents | 0.02 / 0.54 |
| steel_brushed | metal | brushed stainless, grain along U | 0.43 / 0.31 |
| steel_scratched | metal | used stainless: carts, kick plates, sinks | 0.54 / 0.36 |
| steel_black | metal | black powder coat, frames | 0.02 / 0.51 |
| steel_galvanized | metal | spangled zinc: ducts, trays | 0.44 / 0.46 |
| brass_aged | metal | brass with brown patina | 0.21 / 0.39 |
| bronze_dark | metal | dark bronze anodised | 0.02 / 0.42 |
| metal_painted_grey | metal | sprayed grey enamel | 0.24 / 0.38 |
| metal_painted_white | metal | sprayed white enamel | 0.62 / 0.38 |
| paint_door_green | wood | old gloss door paint, worn at hand height | 0.16 / 0.38 |
| enamel_rusted | metal | chipped white enamel with rust | 0.49 / 0.42 |
| carpet_dark | carpet | charcoal cut pile | 0.03 / 0.80 |
| carpet_office | carpet | loop-pile tiles laid quarter-turned | 0.04 / 0.96 |
| wool_rug | carpet | pale woven wool | 0.40 / 0.80 |
| vinyl_ward | vinyl | worn sheet vinyl with welded seams along V | 0.23 / 0.38 |
| rubber_floor | vinyl | flecked rubber tile | 0.02 / 0.66 |
| ceiling_tile | plaster | mineral-fibre boards in a white T-grid | 0.65 / 0.89 |
| ceiling_tile_old | plaster | the same, yellowed and water-marked | 0.47 / 0.90 |
| asphalt_wet | wet | rain-soaked asphalt with puddles, drops falling | 0.03 / 0.39 |
| paving_wet | wet | layered stone slabs in rain | 0.06 / 0.42 |
| soil_garden | soil | damp bark and soil | 0.03 / 0.74 |
| gravel | stone | dark river gravel | 0.12 / 0.77 |
| gravel_wet | stone | the same in rain | 0.09 / 0.51 |
| moss | soil | cushion moss | 0.06 / 0.80 |
| felt_acoustic | fabric | pressed felt wall panels | 0.04 / 0.91 |
| fabric_linen | fabric | undyed linen | 0.44 / 0.80 |
| fabric_wool_grey | fabric | grey wool upholstery | 0.11 / 0.80 |
| fabric_wool_dark | fabric | charcoal wool | 0.03 / 0.80 |
| fabric_bedding | fabric | washed white cotton | 0.66 / 0.80 |
| fabric_curtain | fabric | heavy unlined drape, translucent | 0.28 / 0.82 |
| fabric_ward_curtain | fabric | pale sage privacy curtain | 0.33 / 0.82 |
| fabric_sheer | fabric | thin white voile | 0.66 / 0.82 |
| leather_black | fabric | black aniline leather | 0.01 / 0.44 |
| leather_cognac | fabric | cognac leather, waxed | 0.07 / 0.42 |
| rubber_black | plastic | black rubber | 0.02 / 0.74 |
| plastic_white | plastic | aged white housing | 0.61 / 0.47 |
| plastic_black | plastic | black textured housing | 0.02 / 0.47 |
| plastic_grey | plastic | equipment grey | 0.25 / 0.47 |
| paper | paper | uncoated paper | 0.74 / 0.86 |
| cardboard | paper | brown board | 0.24 / 0.86 |
| facade_dusk | concrete | self-lit tower facade at sunset, any box |  |
| facade_night | concrete | self-lit tower facade at night, any box |  |

## Decals
Textures in `res://assets/textures/decals/<name>_c.webp` (albedo + alpha), `_n.webp` (normal, not for all), `_orm.webp`. Size in metres = `Decal.size.x`, `Decal.size.z`.

| name | size (m) | what it is |
|---|---|---|
| leak_a | 0.7 x 1.4 | dirty water run from a pipe or joint |
| leak_b | 0.7 x 1.4 | thin grey run |
| leak_rust | 0.7 x 1.4 | rust run below metal |
| drips_wide | 1.6 x 1.6 | fine drips over a wide area, wet concrete, windows |
| damp_base | 2.4 x 0.6 | rising damp and algae at the foot of a wall, tiles along x |
| stain_ceiling_a | 1.1 x 1.1 | old water ring on a ceiling |
| stain_ceiling_b | 1.1 x 1.1 | old water ring on a ceiling |
| puddle | 0.9 x 0.9 | thin puddle on a floor |
| crack_a | 1.2 x 1.2 | branching wall crack |
| crack_b | 0.6 x 1.8 | long vertical crack from a corner of an opening |
| crack_c | 1.6 x 0.8 | stepped crack |
| chipped_plaster_a | 0.7 x 0.7 | paint and finish coat fallen off, grey render below |
| chipped_plaster_b | 0.45 x 0.45 | smaller loss |
| peeling_paint | 1.0 x 1.0 | peeling paint flakes over an older coat |
| mould_a | 1.2 x 1.2 | black mould spots |
| scuff_heels | 1.0 x 1.0 | black heel marks on vinyl |
| scuff_trolley | 1.6 x 0.5 | scrapes from beds and trolleys at bumper height, wall |
| tracks_trolley | 2.4 x 0.35 | wheel tracks of trolleys on vinyl |
| tyre_marks | 3.0 x 0.5 | tyre marks, one wheel path |
| footprints_wet | 0.55 x 1.76 | wet footprints, walking towards the top edge |
| footprints_dusty | 0.55 x 1.76 | dusty boot prints, walking towards the top edge |
| footprints_mud | 0.55 x 1.76 | muddy boot prints |
| tape_marks | 0.5 x 0.5 | adhesive left by tape and torn posters, wall |
| tape_cross | 0.4 x 0.4 | silver tape cross on glass or crates |
| grime_edge | 1.4 x 0.5 | dirt gathered along a skirting, x along the wall, dense at the lower edge |
| dust_corner | 0.9 x 0.9 | dust and lint drifted into a corner; corner = top left |
| dust_film | 1.6 x 1.6 | thin even dust film with wiped patches, floors and tables |
| hand_smear | 0.35 x 0.35 | greasy hand smears round a switch or handle |
| coffee_ring | 0.12 x 0.12 | coffee ring |
| line_floor | 2.0 x 0.1 | painted guide line for floors, repeats along x; white, tint with modulate |
| arrow_floor | 1.0 x 2.0 | worn floor arrow, white, tint with modulate |
| hazard_strip | 2.0 x 0.12 | yellow and black hazard strip, repeats along x |
| papers_scattered | 1.2 x 1.2 | scattered documents lying flat |
