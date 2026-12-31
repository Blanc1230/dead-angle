class_name DifficultyData
extends Resource
## Every number the difficulty system may change. The custom panel edits a duplicate of one.
@export var id: StringName
@export var name_key: StringName
@export var desc_key: StringName
@export_group("Opponents")
@export_range(0.4, 1.6) var population := 1.0
@export_range(0.3, 1.6) var awareness := 1.0           ## detection build-up speed
@export_range(6.0, 45.0) var sight_range := 26.0
@export_range(0.3, 1.8) var hearing := 1.0
@export_range(0.12, 1.5) var reaction_mean := 0.55     ## seconds from recognition to action
@export_range(0.02, 0.6) var reaction_jitter := 0.2
@export_range(0.0, 1.0) var decision_quality := 0.5    ## chance to pick the best option
@export_range(0.5, 12.0) var aim_error_deg := 4.0      ## initial error; settles while tracking
@export_range(0.2, 3.0) var aim_settle_time := 1.1
@export_range(2.0, 60.0) var memory_seconds := 18.0
@export_range(0.0, 1.0) var communication := 0.5
@export_range(0.0, 1.0) var investigation := 0.6
@export_range(0.5, 1.5) var damage_to_player := 1.0
@export_group("Player")
@export_range(0.4, 2.0) var ammo_factor := 1.0
@export_range(0, 4) var utilities := 2
@export_range(0.0, 1.0) var recovery := 0.4            ## share of lost health that regenerates
@export var show_enemy_direction := true               ## damage direction indicator
@export var allow_crosshair := true
@export var force_hud: StringName = &""                ## "", minimal, immersive
@export_range(0.5, 2.5) var score_factor := 1.0
