extends Node
## Switches off live lamps that cannot be seen from the room the camera is in. The table was made with rays when the map was
## built (doors taken as open), so nothing visible is ever left out. Fifty lamps shrink to about a dozen, and people who
## move on another floor no longer make hidden lamps redraw their shadows.
@export var lamps: Array[Node3D] = []           ## holders, one per lamp; the lamp itself stays under the control of its switch
@export var seen: Dictionary[StringName, PackedInt32Array] = {}
const EVERY := 0.1
var _wait := 0.0
var _room: StringName = &""
var _all := true
func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = EVERY; var cam := get_viewport().get_camera_3d(); var map := get_parent() as MapRoot
	if cam == null or map == null: show_for(&"")
	else: var r := map.room_at(cam.global_position); if r: show_for(r.room_id)
## An unknown room shows everything.
func show_for(room: StringName) -> void:
	if room == _room and not (_all and seen.has(room)): return
	_room = room; _all = not seen.has(room)
	if _all: for l in lamps: l.visible = true
	else:
		var on := seen[room]
		for i in lamps.size(): lamps[i].visible = i in on
func shown() -> int: return lamps.filter(func(l: Node3D) -> bool: return l.visible and (l.get_child(0) as Light3D).visible).size()
