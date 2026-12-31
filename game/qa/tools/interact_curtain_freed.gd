extends Node
## A person who is freed while touching a curtain must not leave errors behind, and the cloth must come to rest.
func run() -> void:
	var c := (load("res://interact/curtain.tscn") as PackedScene).instantiate() as Node3D; add_child(c); await get_tree().physics_frame
	var b := CharacterBody3D.new(); b.collision_layer = Layers.ENEMY; var s := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.8; s.shape = cap; b.add_child(s); add_child(b)
	b.global_position = c.global_position + Vector3(0, 0.95, 0.5); await get_tree().create_timer(0.3).timeout
	b.global_position.z -= 0.35; await get_tree().create_timer(0.5).timeout
	var held: int = (c.get(&"_slot") as Dictionary).size(); b.free(); await get_tree().create_timer(3.0).timeout
	var left: int = (c.get(&"_slot") as Dictionary).size(); var ok := held == 1 and left == 0 and not c.is_processing()
	print("touching %d, left %d, asleep %s: %s" % [held, left, not c.is_processing(), "PASS" if ok else "FAIL"])
