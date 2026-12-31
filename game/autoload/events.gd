extends Node
## Global signal bus. Systems talk through these signals and never reach into each other.
@warning_ignore_start("unused_signal")
# --- world
signal noise(position: Vector3, loudness_m: float, kind: StringName, source: Node) ## kind: shot, impact, step, door, glass, voice, object, decoy
signal overheard(position: Vector3, loudness_m: float, kind: StringName, source: Node) ## the same for what only the player listens to: step of an opponent, voice before an assault (INF: no wall swallows it)
signal door_changed(door: Node, opened: bool, by: Node)
signal glass_broken(position: Vector3, by: Node)
signal light_switched(room_id: StringName, on: bool, by: Node)
signal flash_detonated(position: Vector3, radius: float, by: Node)
# --- player
signal player_spawned(player: Node)
signal player_damaged(info: DamageInfo, health: float)
signal player_died(info: DamageInfo)
signal player_room_changed(room_id: StringName)
signal player_state(state: Dictionary)            ## stance, lean, sprint, light, health
signal focus_changed(interactable: Interactable, prompt: StringName)
signal interact_progress(fraction: float)
# --- weapon
signal weapon_changed(data: WeaponData)
signal weapon_fired(data: WeaponData, by: Node)
signal ammo_changed(in_magazine: int, spare_rounds: int, chambered: bool)
signal fire_mode_changed(mode: int)
signal utility_changed(id: StringName, count: int)
signal hit_registered(zone: StringName, killed: bool)
signal shot_missed()
# --- enemies
signal enemy_spawned(enemy: Node)
signal enemy_state_changed(enemy: Node, state: StringName)
signal enemy_died(enemy: Node, info: DamageInfo)
signal enemy_said(enemy: Node, line_key: StringName)
# --- mission
signal mission_started(config: MissionConfig)
signal objective_updated(text_key: StringName, done: int, total: int, position: Variant)
signal wave_changed(wave: int, total: int, resting: bool, seconds: float)
signal mission_finished(result: Dictionary)
signal subtitle(text_key: StringName, seconds: float)
# --- application
signal game_state_changed(state: int)
signal loading_progress(fraction: float, stage_key: StringName)
@warning_ignore_restore("unused_signal")
