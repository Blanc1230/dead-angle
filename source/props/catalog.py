#!/usr/bin/env python3
"""Catalogue of the villa, office and set props: python3 source/props/catalog.py writes the section in docs/PROP_CATALOG.md and
build/props_jobs.json; then  tools/gd tool -w res://qa/tools/props_shot.gd --jobs=<absolute path of build/props_jobs.json>  renders docs/catalog/props_*.png."""
import glob, json, os, sys, fcntl
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")); P = {}
for f in glob.glob(os.path.join(ROOT, "build/props/*.json")):
    j = json.load(open(f))
    if j["area"] in ("villa", "office", "sets"): P[j["id"]] = j
ORDER = {"villa": """sofa_low_3 sofa_low_corner ottoman_low lounge_chair coffee_table_stone side_table_drum rug_wool rug_wool_large rug_dark media_console tv_75 hifi_amp record_player records_leaning speaker_tower fireplace_linear log_basket floor_lamp_arc reading_lamp table_lamp_ceramic wall_lamp_bar
pendant_dome pendant_linear curtain_heavy_120 curtain_heavy_240 curtain_heavy_open curtain_tall_300 curtain_rail_300 dining_table_260 dining_chair dining_bench bar_stool kitchen_island kitchen_wall_run kitchen_tall_units fridge_open extractor_ceiling frying_pan saucepan cutting_board_veg knife_block
kettle dish_towel_hung soap_bottles plate_dinner bowl_small plate_stack wine_glass wine_glass_red wine_glass_fallen tumbler tumbler_water wine_bottle wine_bottle_open whisky_bottle candle_holder candle_lit place_setting_eaten place_setting_eaten_b place_setting_eaten_c place_setting_empty
serving_dish bread_board fruit_bowl espresso_cup vase_tall bookshelf_240 books_row_60 books_row_35 books_stack books_stack_tall coffee_table_books magazines_fan book_open letters_pile desk_study desk_lamp photo_frame_a photo_frame_b photo_frame_c chess_board
art_field_large art_ink art_strata_wide art_arcs art_photo_a art_photo_b art_photo_c sculpture_ring sculpture_plinth bed_platform_made bed_platform_unmade bed_single_guest bedside_table telephone_desk telephone_off_hook wardrobe_open wardrobe_closed suitcase_half_packed mirror_standing coat_hooks_wet
umbrella_stand shoes_pair slippers_pair bathtub_oval tub_filler washbasin_console washbasin_office toilet_wall_hung shower_glass towel_rail towels_folded towel_floor mirror_round_lit mirror_wide toilet_roll_holder bath_mat toiletries shelving_garage tool_board workbench
boiler_wall water_softener washing_machine bicycle jerrycan carton_medium carton_small carton_stack tote_dark tote_grey toolbox_red hose_coil paint_can tree_garden tree_garden_small fern_large fern_small grass_tuft grass_low broadleaf_low
planter_round planter_long planter_tree stones_garden ivy_wall""", "office": """task_chair task_chair_jacket task_chair_noarms desk_bench_2 desk_bench_4 desk_bench_6 desk_single pedestal_drawers monitor_27_a monitor_27_b monitor_27_c monitor_27_d monitor_27_e monitor_27_f monitor_27_g monitor_27_h monitor_27_off monitor_ultrawide monitors_dual_a monitors_dual_b
monitors_dual_c monitors_dual_off keyboard mouse laptop_open laptop_sleep laptop_closed docking_station headphones mug_white mug_dark mug_red paper_cup_lid paper_cup_crushed notebook_closed notebook_open sticky_pad pen_cup paper_tray papers_stack_low
papers_stack_high papers_scattered paper_ball desk_plant bag_leather backpack waste_bin coat_stand reception_desk sofa_waiting_2 sofa_waiting_3 armchair_lounge table_glass_round access_gates elevator_front security_desk meeting_table_glass conference_table conference_phone chair_conference
chair_executive desk_executive credenza whiteboard_wall whiteboard_mobile projector_screen_wall projector_ceiling display_wall_85 archive_box archive_box_open archive_shelf_roller binders_row_office filing_cabinet pantry_unit high_table coffee_machine water_cooler vending_machine_window server_rack server_rack_b
server_rack_open patch_cabinet floor_cables copier shredder lum_panel_600 lum_linear_150 lum_slot_120 lum_downlight lum_track_3 air_diffuser air_slot_120 ceiling_speaker duct_straight_200 duct_elbow duct_round_300 cable_tray_300 pipes_wall_valves air_handling_unit fire_hose_cabinet
roller_blind_half roller_blind_low roller_blind_up wall_clock_office""", "sets": " ".join(sorted(i for i in P if P[i]["area"] == "sets"))}
jobs, md = [], []; new = [i for a in ORDER for i in P if P[i]["area"] == a and i not in ORDER[a].split()]
if new: print("not in the order list (appended):", [i for i in new if not i.endswith("_off")])
TITLE = {"villa": "THE RESIDENCE and general furniture", "office": "LEVEL 38 and general office", "sets": "Ready arrangements (sets)"}
for a, txt in ORDER.items():
    ids = [i for i in txt.split() if i in P]; gone = [i for i in txt.split() if i not in P]; print("missing", gone) if gone else None; ids += [i for i in new if P[i]["area"] == a and not i.endswith("_off")]; per, cols, cell = (9, 3, "720x540") if a == "sets" else (20, 5, "480x360"); sheets = []
    for n in range(0, len(ids), per): name = f"docs/catalog/props_{a}_{n // per + 1}.png"; jobs.append({"ids": ",".join(ids[n:n + per]), "out": name, "cols": str(cols), "cell": cell, "labels": "1", "title": f"{TITLE[a]}  -  {n // per + 1}", **({} if a == "sets" else {"figure": "1"})}); sheets.append(name)
    md += [f"### {TITLE[a]}", "", "Contact sheets: " + ", ".join(f"[{os.path.basename(s)}]({s[5:]})" for s in sheets), "", "| id | size x, y, z (m) | mount | tags | tris | gi | description |", "|---|---|---|---|---|---|---|"]
    for i in ids + [k for k in new if P[k]["area"] == a and k.endswith("_off")]:
        j = P[i]; s = j.get("size")
        if a == "sets": s = None
        tris = j.get("tris") or sum(P[q["id"]]["tris"] for q in j["items"]); md.append(f"| `{i}` | {'%.2f x %.2f x %.2f' % tuple(s) if s else str(len(j['items'])) + ' items'} | {j['mount']} | {' '.join(j['tags'])} | {tris} | {j['gi']} | {j['desc']}{' (movable)' if j['movable'] else ''} |")
    md.append("")
HEAD = """## Furniture and equipment: THE RESIDENCE, LEVEL 38, sets (owner: props villa and office)

Scenes: `res://assets/models/<id>/<id>.tscn`. Front faces -Z, origin on the floor at the centre of the footprint (wall pieces: on the wall plane, room side is -Z; ceiling pieces: on the ceiling plane, everything hangs below it).
Lights are not included. Every lamp carries a `Marker3D` named `Light` with metadata `light` = `{kind omni|spot|area, kelvin, lumens, range, angle, size, down, flicker}`: put the real light there. Emissive parts already glow. `<lamp>_off` variants exist for the office luminaires.
`gi` = `static` pieces have UV2 and a lightmap size; parts that are too fine (books, clothes, cables, leaves) are separate nodes with GI mode dynamic. Movable pieces have metadata `movable`, `mass`.
Sets are ordinary scenes made of instances, so single pieces can be moved after `editable instances`. Things that open are separate nodes with the pivot in place: `fridge_open/Door`, `server_rack*/Door`, `elevator_front/DoorL|DoorR` (slide by metadata `door_travel`), `wall_clock_office/HourHand|MinuteHand`.
Rebuild: `tools/bl source/props/villa|office/<file>.py --only=<id>`, then `tools/gd tool res://qa/tools/props_build.gd --ids=<id>`. Sets: `python3 source/props/sets.py`.
"""
B, E = "<!-- BEGIN props villa office -->", "<!-- END props villa office -->"; f = os.path.join(ROOT, "docs/PROP_CATALOG.md"); lk = open(os.path.join(ROOT, "tools/.locks/catalog"), "a+"); fcntl.flock(lk, fcntl.LOCK_EX); t = open(f).read() if os.path.exists(f) else "# Prop catalogue\n\nChoose from the pictures in docs/catalog/. Each owner keeps one section.\n\n"
sec = B + "\n" + HEAD + "\n" + "\n".join(md) + "\n" + E; t = t[:t.index(B)] + sec + t[t.index(E) + len(E):] if B in t else t.rstrip() + "\n\n" + sec + "\n"; open(f, "w").write(t)
only = [a[7:].split(",") for a in sys.argv if a.startswith("--only=")]; jobs = [j for j in jobs if not only or any(o in j["out"] for o in only[0])]
json.dump(jobs, open(os.path.join(ROOT, "build/props_jobs.json"), "w")); print(len(P), "props,", len(jobs), "sheets")
