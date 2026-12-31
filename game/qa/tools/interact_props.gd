extends Node3D
## Loose objects, supplies, mission items, switch and curtain.  tools/gd tool -w res://qa/tools/interact_props.gd
const OUT := "res://../docs/qa/tmp/interact/"
const D := preload("res://qa/tools/interact_doors.gd")
var cam := Camera3D.new()
func look(from: Vector3, to: Vector3, fov: float, n: String, frames := 16) -> void:
	cam.global_position = from; cam.look_at(to); cam.fov = fov; for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func run() -> void:
	var wall := StandardMaterial3D.new(); wall.albedo_color = Color(0.55, 0.55, 0.52); wall.roughness = 0.85; var floor_m := StandardMaterial3D.new(); floor_m.albedo_color = Color(0.20, 0.195, 0.185); floor_m.roughness = 0.45
	D._slab(self, Vector3(0, -0.1, 0), Vector3(14, 0.2, 10), floor_m, &"concrete"); D._slab(self, Vector3(0, 1.5, -3), Vector3(14, 3.0, 0.2), wall, &"plaster"); D._slab(self, Vector3(0, 0.38, -1.6), Vector3(3.4, 0.76, 0.7), wall, &"wood")
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.10, 0.11, 0.12); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.8, 0.85); env.ambient_light_energy = 0.35; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true; env.ssil_enabled = true; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var key := SpotLight3D.new(); key.position = Vector3(1.8, 2.9, 1.2); key.spot_range = 8; key.spot_angle = 60; key.light_energy = 5.0; key.light_size = 0.15; key.light_color = Color(1, 0.94, 0.85); key.shadow_enabled = true; add_child(key); key.look_at(Vector3(0, 0.6, -1.6)); var rp := ReflectionProbe.new(); rp.size = Vector3(14, 4, 10); rp.position.y = 1.6; rp.interior = true; add_child(rp)
	add_child(cam); cam.current = true; var kinds := ["bottle", "can", "mug", "book", "tray"]
	for i in 5: var q: PhysicsProp = (load("res://interact/physics_prop.tscn") as PackedScene).instantiate(); q.kind = kinds[i]; q.position = Vector3(-1.1 + i * 0.32, 0.765, -1.55 + 0.06 * (i % 2)); q.rotation.y = i * 0.7; add_child(q)
	for i in 2: var q: PhysicsProp = (load("res://interact/physics_prop.tscn") as PackedScene).instantiate(); q.kind = ["carton", "bin"][i]; q.position = Vector3(-2.4 + i * 0.6, 0, -1.5); q.rotation.y = 0.3; add_child(q)
	var items: Array[Node3D] = []
	for i in 3: var k: Pickup = (load("res://interact/pickup.tscn") as PackedScene).instantiate(); k.kind = ["ammo", "medical", "utility"][i]; k.position = Vector3(0.42 + i * 0.36, 0.76, -1.5); k.rotation.y = -0.35; add_child(k); items.append(k)
	for i in 2: var m: MissionItem = (load("res://interact/mission_item.tscn") as PackedScene).instantiate(); m.kind = ["document_case", "data_drive"][i]; m.position = Vector3(2.5 + i * 0.5, 0, -1.2 + i * 0.35); add_child(m); items.append(m)
	var room := RoomVolume.new(); room.room_id = &"x"; add_child(room); var sw: LightSwitch = (load("res://interact/light_switch.tscn") as PackedScene).instantiate(); sw.gangs = 2; sw.room = room; sw.lights = [key]; sw.position = Vector3(-3.0, 1.2, -2.9); add_child(sw)
	await look(Vector3(-0.45, 1.25, -0.35), Vector3(-0.45, 0.82, -1.55), 50, "props_table", 90); await look(Vector3(0.75, 1.15, -0.65), Vector3(0.78, 0.82, -1.5), 42, "props_pickups"); await look(Vector3(2.6, 0.85, 0.0), Vector3(2.68, 0.06, -1.1), 42, "props_items"); await look(Vector3(-2.2, 1.0, 0.1), Vector3(-2.15, 0.14, -1.5), 42, "props_floor"); await look(Vector3(-2.75, 1.32, -2.45), Vector3(-3.0, 1.2, -2.9), 40, "props_switch")
	var c: Curtain = (load("res://interact/curtain.tscn") as PackedScene).instantiate(); c.position = Vector3(-0.2, 0, 1.6); add_child(c); var back := OmniLight3D.new(); back.position = Vector3(-0.6, 1.6, 0.4); back.light_energy = 2.2; back.omni_range = 5; back.shadow_enabled = true; add_child(back); await look(Vector3(0.9, 1.6, 4.0), Vector3(-0.2, 1.15, 1.6), 52, "curtain_rest", 30)
	var b := CharacterBody3D.new(); b.collision_layer = Layers.PLAYER; b.collision_mask = 0; var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.8; cs.shape = cap; cs.position.y = 0.9; b.add_child(cs); var bm := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.24; cm.height = 1.75; bm.mesh = cm; bm.position.y = 0.88; b.add_child(bm); b.position = Vector3(-0.3, 0, 0.8); add_child(b); await get_tree().physics_frame
	for i in 40: b.position.z += 0.016; await get_tree().physics_frame
	await look(Vector3(0.9, 1.6, 4.0), Vector3(-0.2, 1.15, 1.6), 52, "curtain_push", 12); b.position.z = -3.0; Fx.impact(Vector3(-0.7, 1.3, 1.6), Vector3(0, 0, 1), &"fabric", c.get_node("Body")); await look(Vector3(0.9, 1.6, 4.0), Vector3(-0.2, 1.15, 1.6), 52, "curtain_shot", 10); c.toggle(null); await get_tree().create_timer(1.4).timeout; await look(Vector3(0.9, 1.6, 4.0), Vector3(-0.2, 1.15, 1.6), 52, "curtain_open", 6)
	sw.set_on(false); await look(Vector3(-0.45, 1.25, 2.2), Vector3(-0.45, 0.82, -1.55), 60, "props_dark")
