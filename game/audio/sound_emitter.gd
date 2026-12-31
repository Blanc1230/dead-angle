class_name SoundEmitter
extends Marker3D
## A place in a map that hums, drips or rattles. Only the few loudest near the listener get a voice.
## Loops: loop_vent loop_fridge loop_tap loop_drip loop_ballast loop_pump loop_plastic loop_server loop_printer loop_computer
## loop_lift loop_gutter loop_foliage loop_glass_rain loop_fire. Any other id is repeated at random intervals.
@export var sound: StringName = &"loop_vent"
@export var volume_db := 0.0
@export var pause_min := 8.0          ## only for sounds that are not loops
@export var pause_max := 30.0
@export var enabled := true
func _enter_tree() -> void:
	if not Engine.is_editor_hint(): AudioDirector.register_emitter(self)
func _exit_tree() -> void:
	if not Engine.is_editor_hint(): AudioDirector.unregister_emitter(self)
