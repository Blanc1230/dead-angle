class_name ReverbSends
extends Node3D
## Per-voice reverb routing. AudioStreamPlayer3D can only reach a reverb bus through an Area3D, and one that has an
## area always takes its dry bus from that area as well. So this node owns a few areas that cover the whole world, each on
## its own physics bit; a voice picks its (dry bus, reverb) pair by its area_mask, independent of where it seems to be.
const FIRST_BIT := 10                 ## bits 10..31 are not used by core/layers.gd
const COUNT := 22
## preset -> [reverb bus, send, share that fills the room evenly, decay s (measured), used as the tail of shots]
const PRESETS := {
	&"room_small": [&"RvSmall", 0.55, 0.55, 0.4, &"small"], &"room_soft": [&"RvSoft", 0.35, 0.45, 0.25, &"small"], &"room_medium": [&"RvMedium", 0.6, 0.6, 0.7, &"medium"], &"room_large": [&"RvLarge", 0.7, 0.7, 1.5, &"large"], &"corridor": [&"RvCorridor", 0.75, 0.5, 1.1, &"corridor"],
	&"tile": [&"RvTile", 0.8, 0.65, 0.9, &"small"], &"stairwell": [&"RvStairwell", 0.9, 0.7, 2.2, &"large"], &"garage": [&"RvGarage", 0.8, 0.7, 2.0, &"large"], &"outdoor": [&"RvOutdoor", 0.25, 0.3, 0.8, &"outdoor"],
}
const ALIAS := {&"exterior": &"outdoor", &"outside": &"outdoor", &"room_dead": &"room_soft", &"tile_small": &"tile", &"tile_large": &"tile", &"bathroom": &"tile", &"stair": &"stairwell", &"stairs": &"stairwell", &"hall_hard": &"room_large", &"hall": &"room_large", &"room_hard": &"room_medium", &"ward": &"room_medium", &"office": &"room_medium", &"open_office": &"room_large", &"server": &"room_small", &"": &"room_medium"}
var _areas: Array[Area3D] = []
var _keys: Array[StringName] = []
var _users := PackedInt32Array()
var _stamp := PackedInt32Array()
var _clock := 0
var _amount := PackedFloat32Array()
var _gain := {}                       ## dry bus -> user volume, because the send leaves the voice before the bus fader

static func preset(id: StringName) -> StringName: return id if PRESETS.has(id) else ALIAS.get(id, &"room_medium")
static func of_room(r: RoomVolume) -> StringName: return &"room_medium" if r == null else (&"outdoor" if r.exterior else preset(r.reverb))
static func decay(p: StringName) -> float: return PRESETS[p][3]
static func tail(p: StringName) -> StringName: return PRESETS[p][4]

func _init() -> void:
	name = "ReverbSends"; _users.resize(COUNT); _stamp.resize(COUNT); _amount.resize(COUNT); var box := BoxShape3D.new(); box.size = Vector3.ONE * 6000.0
	for i in COUNT:
		var a := Area3D.new(); a.monitoring = false; a.monitorable = false; a.collision_mask = 0; a.collision_layer = 1 << (FIRST_BIT + i); var s := CollisionShape3D.new(); s.shape = box; a.add_child(s); add_child(a); _areas.append(a); _keys.append(&"")

## Returns a slot index for this pair and counts the voice as its user. -1: no reverb, use the plain bus.
func acquire(bus: StringName, p: StringName, wet_db: float) -> int:
	_clock += 1; var key := StringName("%s|%s|%d" % [bus, p, roundi(wet_db)]); var idle := -1; var same_bus := -1
	for i in COUNT:
		if _keys[i] == key: _users[i] += 1; _stamp[i] = _clock; return i
		if _users[i] == 0 and (idle < 0 or _stamp[i] < _stamp[idle]): idle = i
		if same_bus < 0 and String(_keys[i]).begins_with(String(bus) + "|"): same_bus = i
	if idle < 0:
		if same_bus >= 0: _users[same_bus] += 1
		return same_bus
	var a := _areas[idle]; var d: Array = PRESETS[p]; a.audio_bus_override = true; a.audio_bus_name = bus; a.reverb_bus_enabled = true; a.reverb_bus_name = d[0]; _amount[idle] = clampf(d[1] * db_to_linear(wet_db), 0.0, 1.0); a.reverb_bus_amount = _amount[idle] * float(_gain.get(bus, 1.0)); a.reverb_bus_uniformity = d[2]
	_keys[idle] = key; _users[idle] = 1; _stamp[idle] = _clock; return idle

func set_bus_gain(bus: StringName, linear: float) -> void:
	_gain[bus] = linear
	for i in COUNT: if _areas[i].audio_bus_name == bus and _keys[i] != &"": _areas[i].reverb_bus_amount = _amount[i] * linear

func release(slot: int) -> void: if slot >= 0: _users[slot] = maxi(0, _users[slot] - 1)
static func mask(slot: int) -> int: return 1 << (FIRST_BIT + slot) if slot >= 0 else 0
