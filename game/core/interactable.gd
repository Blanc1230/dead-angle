class_name Interactable
extends Area3D
## Anything the player can focus and use. Put it on a node whose shape is the focus volume.
signal used(by: Node)
@export var prompt_key: StringName = &"PROMPT_USE"
@export var hold_seconds := 0.0
@export var enabled := true
func _init() -> void:
	collision_layer = Layers.INTERACT; collision_mask = 0; monitoring = false
func can_interact(_by: Node) -> bool: return enabled
func get_prompt(_by: Node) -> StringName: return prompt_key
func interact(by: Node) -> void: used.emit(by)
