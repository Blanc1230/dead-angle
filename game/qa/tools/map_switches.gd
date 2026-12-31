extends Node
## How much light stays in a room when its switch is off? Every room with a switch is looked at from its four corners, first with
## all lights on, then with all of them off, with a fixed exposure. The share that stays belongs into maps/light_left.gd: opponents
## see the player by it. Run it again after a new bake or when lamps have changed, and compare.
## tools/gd tool -w -t 120 res://qa/tools/map_switches.gd --map=residence [--save] (pictures go to docs/qa/tmp/switches)
const Left := preload("res://maps/light_left.gd")
const CORNER := 0.36
var _view: SubViewport
var _cam: Camera3D
func run() -> void:
	var id := QA.arg("map", "residence"); var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate() as MapRoot; Game.map = m; var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/switches")
	Settings.set_value(&"graphics/upscaler", "bilinear"); Settings.set_value(&"graphics/aa", "off"); _view = WorldStage.open(self, Vector2i(480, 270)); _view.scaling_3d_scale = 1.0; _view.add_child(m)
	for i in 4: _view.set("positional_shadow_atlas_quad_%d" % i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	_cam = Camera3D.new(); _cam.fov = 75.0; _cam.near = 0.05; _cam.far = 5000.0; _view.add_child(_cam); _cam.current = true
	var env := m.environment.duplicate() as Environment; env.glow_enabled = false; env.volumetric_fog_enabled = false; _cam.environment = env
	var zones := m.get_node_or_null(^"LampZones"); if zones: zones.set_process(false)
	for n: Node3D in m.find_children("FailingTube*", "Node3D", true, false): n.set_process(false)
	await WorldStage.frames(get_tree(), 60 + m.rooms.size() * 8)                        # the reflection probes take their pictures one after the other
	var switches := m.find_children("*", "LightSwitch", true, false); var rooms: Array[RoomVolume] = []; for s: LightSwitch in switches: if s.room and not rooms.has(s.room): rooms.append(s.room)
	var seen := {}
	for on: bool in [true, false]:
		for s: LightSwitch in switches: s.set_on(on)
		await get_tree().create_timer(1.6).timeout                                        # tubes stutter before they burn
		for r in rooms: seen.get_or_add(r, []).append(await _look(m, r, zones, out.path_join("%s_%s_%s" % [id, r.room_id, "on" if on else "off"]) if QA.args.has("save") else ""))
	var table: Dictionary = Left.SHARE.get(StringName(id), {}); var line := PackedStringArray()
	for r in rooms:
		var share: float = seen[r][1] / maxf(seen[r][0], 1e-5); line.append("%s = %.2f" % [r.room_id, minf(share, 1.0)])
		print("SWITCH %s %-12s picture on %.4f off %.4f, left %3.0f %%   in the table %s   opponents %.2f -> %.2f" % [id, r.room_id, seen[r][0], seen[r][1], share * 100.0, "%3.0f %%" % (table[r.room_id] * 100.0) if table.has(r.room_id) else "nothing", r.base_light, r.dark_light])
	print("SWITCHES &\"%s\": {%s}," % [id, ", ".join(line)])

## Mean brightness of the pictures from the corners of a room, as light and not as the screen shows it.
func _look(m: MapRoot, r: RoomVolume, zones: Node, file: String) -> float:
	var map := m.get_world_3d().navigation_map; var floor_y := r.global_position.y - r.size.y * 0.5 + 0.1; var sum := 0.0; var n := 0
	if zones: zones.call(&"show_for", r.room_id)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var spot := NavigationServer3D.map_get_closest_point(map, Vector3(r.global_position.x + c.x * r.size.x * CORNER, floor_y, r.global_position.z + c.y * r.size.z * CORNER)); var eye := spot + Vector3.UP * 1.6
		var goal := Vector3(r.global_position.x - c.x * r.size.x * 0.2, floor_y + 1.0, r.global_position.z - c.y * r.size.z * 0.2)
		if m.room_at(eye) != r or eye.distance_to(goal) < 0.7: continue                  # furniture stands in this corner
		_cam.look_at_from_position(eye, goal); await WorldStage.frames(get_tree(), 5); var im := _view.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		if file and n == 0: DirAccess.make_dir_recursive_absolute(file.get_base_dir()); im.save_jpg(file + ".jpg", 0.9)
		im.resize(96, 54, Image.INTERPOLATE_BILINEAR); n += 1
		for y in 54: for x in 96: sum += im.get_pixel(x, y).srgb_to_linear().get_luminance() / 5184.0
	return sum / maxi(n, 1)
