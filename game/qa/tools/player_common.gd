extends Node
## Shared helpers for the player tests: a driven controller, the training map and plain result printing.
class Driver extends RefCounted:
	var cmd := PlayerCommand.new()
	var wheel := 0.0
	var notches := 0.0                   ## delivered through wheel for exactly one poll
	var once := {}                       ## fields that are true for a single poll
	func poll(_d: float) -> PlayerCommand:
		wheel = notches; notches = 0.0; var c := PlayerCommand.new()
		for k: String in ["move", "look", "sprint", "crouch", "lean", "aim", "fire_held", "interact_held"]: c.set(k, cmd.get(k))
		for k: String in once: c.set(k, once[k])
		once.clear(); return c
	func refresh_move(c: PlayerCommand) -> void: c.move = cmd.move
	func press(k: String, v: Variant = true) -> void: once[k] = v
	func still() -> void: cmd = PlayerCommand.new()
var p: Player
var d := Driver.new()
var bad := 0
func load_map(id := "training") -> MapRoot:
	var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m); Game.map = m; await ticks(4); return m
func spawn(at: Vector3, yaw := 0.0) -> Player:
	p = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); p.controller = d; place(at, yaw); await ticks(3); return p
func place(at: Vector3, yaw := 0.0) -> void: p.teleport(Transform3D(Basis(Vector3.UP, yaw), at))
func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame
func seconds(s: float) -> void: await ticks(int(ceilf(s * Engine.physics_ticks_per_second)))
func ok(name_: String, good: bool, detail := "") -> void:
	if not good: bad += 1; set_meta(&"exit_code", 1)
	print("%s  %s  %s" % ["PASS" if good else "FAIL", name_, detail])
func box(pos: Vector3, size: Vector3, surf: StringName = &"concrete", color := Color(0.5, 0.5, 0.48)) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = Layers.WORLD; b.collision_mask = 0; b.set_meta(&"surface", surf); b.position = pos
	var s := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; s.shape = bs; b.add_child(s)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; var mt := StandardMaterial3D.new(); mt.albedo_color = color; bm.material = mt; m.mesh = bm; b.add_child(m)
	add_child(b); return b
