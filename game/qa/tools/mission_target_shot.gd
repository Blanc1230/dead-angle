extends Node
## Pictures of the steel training target, standing, hit and lying. tools/gd tool -w res://qa/tools/mission_target_shot.gd
func run() -> void:
	var m: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(m); Game.map = m
	var t := TrainingTarget.new(); t.position = Vector3(-8.5, 0, 3.2); t.rotation.y = PI * 0.93; add_child(t); var t2 := TrainingTarget.new(); t2.position = Vector3(-10.5, 0, 5.0); t2.rotation.y = PI * 1.1; add_child(t2)
	var c := Camera3D.new(); add_child(c); c.fov = 50; c.position = Vector3(-7.6, 1.55, 6.3); c.look_at(Vector3(-8.7, 0.95, 3.4)); c.make_current()
	for i in 60: await get_tree().process_frame
	await _save("target_up"); var d := DamageInfo.new(); d.amount = 5.0
	for q: Vector3 in [Vector3(0.03, 0.40, 0), Vector3(-0.06, 0.47, 0), Vector3(0.10, 0.30, 0), Vector3(0.01, 0.80, 0)]: d.position = t.get(&"_plate").to_global(q); t.take_damage(d)
	c.position = Vector3(-8.35, 1.35, 4.5); c.look_at(Vector3(-8.5, 1.05, 3.2))
	for i in 40: await get_tree().process_frame
	await _save("target_hits"); d.amount = 80.0; t.take_damage(d)
	for i in 14: await get_tree().process_frame
	await _save("target_falling")
	for i in 90: await get_tree().process_frame
	await _save("target_down")
func _save(n: String) -> void:
	await RenderingServer.frame_post_draw; var dir := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/mission"); DirAccess.make_dir_recursive_absolute(dir); get_viewport().get_texture().get_image().save_png(dir.path_join(n + ".png"))
