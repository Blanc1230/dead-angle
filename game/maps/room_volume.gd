class_name RoomVolume
extends Node3D
## Axis-aligned (in local space) acoustic and gameplay volume of one room.
@export var room_id: StringName
@export var name_key: StringName
@export var size := Vector3(4, 3, 4)            ## centred on the node
@export var reverb: StringName = &"room_medium"  ## AudioDirector reverb preset
@export var ambience: StringName = &""           ## AudioDirector room loop
@export var exterior := false
@export var base_light := 0.6                    ## visibility with the lights on
@export var dark_light := 0.12                   ## visibility with the lights off
var lights_on := true
func contains(p: Vector3) -> bool:
	var l := to_local(p); return absf(l.x) <= size.x * 0.5 and absf(l.y) <= size.y * 0.5 and absf(l.z) <= size.z * 0.5
func volume() -> float: return size.x * size.y * size.z
func visibility() -> float: return base_light if lights_on else dark_light
