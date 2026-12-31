class_name WeaponData
extends Resource
## Fictional, internally balanced weapon parameters. One .tres per weapon in data/weapons.
enum Mode { SEMI, AUTO, BURST, PUMP }
@export_group("Identity")
@export var id: StringName
@export var display_name := ""
@export var class_key: StringName       ## translation key, e.g. WCLASS_SMG
@export var desc_key: StringName
@export var slot := 1
@export var model: PackedScene
@export_group("Ballistics")
@export var damage := 34.0
@export var pellets := 1
@export var pellet_spread_deg := 0.0
@export var damage_falloff_start := 18.0
@export var damage_falloff_end := 45.0
@export var min_damage_factor := 0.6
@export var penetration := 0.35         ## 0..1, fraction of thin materials it passes
@export var rounds_per_minute := 720.0
@export var modes: Array[Mode] = [Mode.SEMI, Mode.AUTO]
@export var magazine := 30
@export var spare_magazines := 4
@export var suppressed := false
@export var loudness_m := 60.0          ## distance at which AI can hear it in open air
@export_group("Handling")
@export var mass_kg := 3.4
@export var length_m := 0.75            ## stock to muzzle; drives wall avoidance
@export var ads_time := 0.24
@export var ads_fov_factor := 0.82
@export var draw_time := 0.55
@export var holster_time := 0.35
@export var reload_time := 2.1
@export var reload_empty_time := 2.8
@export var per_shell_reload := false
@export var shell_time := 0.62
@export var move_speed_factor := 0.97
@export var hip_spread_deg := 1.1
@export_group("Recoil")
@export var kick_back := 0.030          ## metres of rearward travel
@export var kick_up_deg := 1.6          ## weapon pitch
@export var kick_side_deg := 0.55       ## random yaw range
@export var kick_roll_deg := 1.4
@export var camera_climb_deg := 0.42    ## real aim change that the player corrects
@export var camera_side_deg := 0.12
@export var recovery := 0.55            ## 0..1 share of climb that settles back
@export var spring_stiffness := 190.0
@export var spring_damping := 17.0
@export_group("View model")
@export var hip_position := Vector3(0.13, -0.16, -0.32)
@export var hip_rotation_deg := Vector3.ZERO
@export var sight_eye_distance := 0.16
