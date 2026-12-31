"""Writes the balanced .tres data files. Edit the tables here, then run: python3 source/make_data.py"""
import os
R = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game/data")
def val(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str) and v.startswith("&"): return '&"%s"' % v[1:]
    if isinstance(v, str): return '"%s"' % v
    if isinstance(v, tuple): return "Vector3(%s)" % ", ".join(map(str, v))
    if isinstance(v, list): return "Array[int]([%s])" % ", ".join(map(str, v))
    return str(v)
def write(kind, script, cls, name, fields):
    d = os.path.join(R, kind); os.makedirs(d, exist_ok=True)
    s = '[gd_resource type="Resource" script_class="%s" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://core/%s.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n' % (cls, script)
    s += "".join("%s = %s\n" % (k, val(v)) for k, v in fields.items()); open(os.path.join(d, name + ".tres"), "w").write(s)
SEMI, AUTO, BURST, PUMP = 0, 1, 2, 3
W = {
 # compact automatic: quick, flat, quiet, weak at range
 "tern9": dict(display_name="TERN 9", class_key="&WCLASS_SMG", desc_key="&WDESC_TERN9", slot=1, damage=27, damage_falloff_start=14, damage_falloff_end=36, min_damage_factor=0.5, penetration=0.2, rounds_per_minute=840, modes=[SEMI, BURST, AUTO], magazine=30, spare_magazines=4, suppressed=True, loudness_m=24, mass_kg=2.7, length_m=0.62, ads_time=0.19, ads_fov_factor=0.86, draw_time=0.46, holster_time=0.3, reload_time=1.95, reload_empty_time=2.55, move_speed_factor=0.99, hip_spread_deg=1.0, kick_back=0.015, kick_up_deg=0.82, kick_side_deg=0.36, kick_roll_deg=0.9, camera_climb_deg=0.24, camera_side_deg=0.09, recovery=0.6, spring_stiffness=430, spring_damping=22, hip_position=(0.12, -0.155, -0.30), sight_eye_distance=0.17),
 # general-purpose rifle: authoritative, slower, reaches everywhere
 "halden6": dict(display_name="HALDEN 6", class_key="&WCLASS_RIFLE", desc_key="&WDESC_HALDEN6", slot=1, damage=43, damage_falloff_start=30, damage_falloff_end=80, min_damage_factor=0.75, penetration=0.5, rounds_per_minute=680, modes=[SEMI, AUTO], magazine=30, spare_magazines=4, loudness_m=75, mass_kg=3.9, length_m=0.84, ads_time=0.27, ads_fov_factor=0.78, draw_time=0.62, holster_time=0.4, reload_time=2.25, reload_empty_time=2.95, move_speed_factor=0.95, hip_spread_deg=1.4, kick_back=0.034, kick_up_deg=1.8, kick_side_deg=0.45, kick_roll_deg=1.3, camera_climb_deg=0.5, camera_side_deg=0.16, recovery=0.5, spring_stiffness=185, spring_damping=20, hip_position=(0.135, -0.165, -0.33), sight_eye_distance=0.18),
 # compact bullpup: rifle punch in corridors, busy recoil, awkward reload
 "kitec": dict(display_name="KITE C", class_key="&WCLASS_COMPACT", desc_key="&WDESC_KITEC", slot=1, damage=37, damage_falloff_start=22, damage_falloff_end=58, min_damage_factor=0.65, penetration=0.42, rounds_per_minute=760, modes=[SEMI, AUTO], magazine=25, spare_magazines=5, loudness_m=68, mass_kg=3.2, length_m=0.66, ads_time=0.22, ads_fov_factor=0.82, draw_time=0.52, holster_time=0.34, reload_time=2.55, reload_empty_time=3.15, move_speed_factor=0.97, hip_spread_deg=1.15, kick_back=0.024, kick_up_deg=1.85, kick_side_deg=0.95, kick_roll_deg=1.8, camera_climb_deg=0.4, camera_side_deg=0.25, recovery=0.52, spring_stiffness=420, spring_damping=16.5, hip_position=(0.125, -0.16, -0.27), sight_eye_distance=0.17),
 # pump shotgun: one decisive shot, slow cycle, shell by shell
 "orsk12": dict(display_name="ORSK 12", class_key="&WCLASS_SHOTGUN", desc_key="&WDESC_ORSK12", slot=1, damage=17, pellets=9, pellet_spread_deg=2.3, damage_falloff_start=8, damage_falloff_end=24, min_damage_factor=0.3, penetration=0.1, rounds_per_minute=72, modes=[PUMP], magazine=7, spare_magazines=3, loudness_m=80, mass_kg=3.6, length_m=0.92, ads_time=0.28, ads_fov_factor=0.86, draw_time=0.66, holster_time=0.42, reload_time=0.5, reload_empty_time=0.95, per_shell_reload=True, shell_time=0.6, move_speed_factor=0.95, hip_spread_deg=1.2, kick_back=0.066, kick_up_deg=6.1, kick_side_deg=1.0, kick_roll_deg=3.0, camera_climb_deg=1.7, camera_side_deg=0.35, recovery=0.68, spring_stiffness=80, spring_damping=11.5, hip_position=(0.135, -0.165, -0.34), sight_eye_distance=0.22),
 # sidearm: fastest to hand
 "lode9": dict(display_name="LODE P9", class_key="&WCLASS_PISTOL", desc_key="&WDESC_LODE9", slot=2, damage=31, damage_falloff_start=12, damage_falloff_end=32, min_damage_factor=0.5, penetration=0.18, rounds_per_minute=420, modes=[SEMI], magazine=15, spare_magazines=3, loudness_m=58, mass_kg=0.95, length_m=0.24, ads_time=0.16, ads_fov_factor=0.9, draw_time=0.32, holster_time=0.24, reload_time=1.55, reload_empty_time=1.95, move_speed_factor=1.0, hip_spread_deg=1.3, kick_back=0.018, kick_up_deg=5.2, kick_side_deg=0.8, kick_roll_deg=1.6, camera_climb_deg=0.55, camera_side_deg=0.18, recovery=0.7, spring_stiffness=640, spring_damping=27, hip_position=(0.09, -0.15, -0.38), sight_eye_distance=0.38),
}
for k, v in W.items(): write("weapons", "weapon_data", "WeaponData", k, dict(id="&" + k, **v))
D = [
 ("recruit",      0.60, 0.55, 23, 0.70, 1.05, 0.30, 0.25, 7.5, 2.0,  9, 0.20, 0.35, 0.45, 1.50, 3, 0.75, True,  True,  "&",          0.70),
 ("regular", 0.80, 0.80, 28, 0.90, 0.78, 0.24, 0.45, 5.6, 1.5, 15, 0.45, 0.55, 0.52, 1.20, 3, 0.50, True, True, "&", 1.00),
 ("professional", 0.90, 0.90, 31, 1.00, 0.71, 0.21, 0.62, 5.25, 1.4, 22, 0.62, 0.68, 0.55, 1.00, 2, 0.33, True, True, "&", 1.30),
 ("veteran", 1.00, 1.00, 34, 1.15, 0.62, 0.18, 0.80, 4.6, 1.2, 34, 0.80, 0.85, 0.63, 0.85, 2, 0.10, False, False, "&minimal", 1.65),
 ("realism", 1.10, 1.10, 37, 1.25, 0.58, 0.16, 0.90, 4.4, 1.1, 45, 0.90, 0.95, 0.76, 0.75, 1, 0.00, False, False, "&immersive", 2.00),
]
F = "population awareness sight_range hearing reaction_mean reaction_jitter decision_quality aim_error_deg aim_settle_time memory_seconds communication investigation damage_to_player ammo_factor utilities recovery show_enemy_direction allow_crosshair force_hud score_factor".split()
for r in D: write("difficulties", "difficulty_data", "DifficultyData", r[0], dict(id="&" + r[0], name_key="&DIFF_" + r[0].upper(), desc_key="&DIFFDESC_" + r[0].upper(), **dict(zip(F, r[1:]))))
for i, (m, t, a, b) in enumerate([("residence", "23:40", 5, 12), ("ward17", "04:17", 8, 18), ("level38", "17:35", 10, 22), ("training", "00:00", 3, 6)]):
    U = m.upper(); write("maps", "map_info", "MapInfo", m, dict(id="&" + m, name_key="&MAP_" + U, desc_key="&MAPDESC_" + U, architecture_key="&MAPARCH_" + U, conditions_key="&MAPCOND_" + U, time_of_day=t, scene_path=f"res://maps/{m}/{m}.scn", preview_path=f"res://assets/ui/previews/{m}.png", enemies_min=a, enemies_max=b, order=i))
