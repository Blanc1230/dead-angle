class_name DoorFocus
extends Interactable
## Focus volume that travels with a door leaf and speaks for its door.
var door: Door
var leaf: DoorLeaf
func can_interact(_by: Node) -> bool: return enabled and door.usable
func get_prompt(by: Node) -> StringName: return door.prompt_for(by)
func interact(by: Node) -> void: door.use(by, leaf); super(by)
