class_name EnemySpawn
extends Marker3D
@export var room_id: StringName
@export var group: StringName = &"any"            ## configurations pick whole groups, so layouts stay coherent
@export var posture: StringName = &"stand"        ## stand, sit, lean, crouch, guard
@export var patrol: Array[Marker3D] = []
@export var weight := 1.0
