class_name MissionConfig
extends RefCounted
const MODES: Array[StringName] = [&"clearance", &"recovery", &"survival"]
var map_id: StringName = &"residence"
var mode: StringName = &"clearance"
var difficulty: DifficultyData
var primary: StringName = &"tern9"
var secondary: StringName = &"lode9"
var utility: StringName = &"flash"
var rng_seed := 0
var training := false
func duplicate_config() -> MissionConfig:
	var c := MissionConfig.new()
	c.map_id = map_id; c.mode = mode; c.difficulty = difficulty; c.primary = primary
	c.secondary = secondary; c.utility = utility; c.rng_seed = rng_seed; c.training = training
	return c
