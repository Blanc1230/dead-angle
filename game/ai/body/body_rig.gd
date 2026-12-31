class_name BodyRig
extends RefCounted
## The skeleton all opponents share. Every bone has an identity rest rotation in model space (facing -Z), so a bone's
## model rotation is its rotation away from the A-pose. The order equals source/characters/rig.py.
enum { HIPS, SPINE1, SPINE2, SPINE3, NECK, HEAD, JAW, EYE_L, EYE_R, LID_L, LID_R }
## Offsets inside one side's block of 25 bones; left starts at 11, right at 36.
enum { CLAV, DELT, ARM, FORE, TWIST, HAND, THUMB, INDEX = 9, MIDDLE = 12, RING = 15, PINKY = 18, THIGH = 21, CALF, FOOT, TOE }
const SIDE := [11, 36]
const DIR := "res://assets/characters/"
static var clips: AnimationLibrary
static var bones: Array = []                    ## [name, parent, joint]
static var info: Dictionary = {}                ## clip name -> {T, stride, length}
static var _skins: Dictionary = {}
static func ready() -> void:
	if clips: return
	clips = load(DIR + "clips.res"); bones = clips.get_meta(&"bones"); info = clips.get_meta(&"info")
static func make_skeleton() -> Skeleton3D:
	ready(); var s := Skeleton3D.new(); s.name = "S"
	for b: Array in bones: s.add_bone(b[0])
	s.add_bone(&"aux0"); s.add_bone(&"aux1")
	for i in bones.size():
		if bones[i][1] != &"": s.set_bone_parent(i, s.find_bone(bones[i][1]))
	return s
## Moves the joints to those of an avatar and returns the matching skin.
static func fit(s: Skeleton3D, joints: PackedVector3Array, key: StringName) -> Skin:
	for i in joints.size():
		var p := s.get_bone_parent(i); s.set_bone_rest(i, Transform3D(Basis.IDENTITY, joints[i] - (joints[p] if p >= 0 else Vector3.ZERO)))
	for i in s.get_bone_count(): s.set_bone_pose_position(i, s.get_bone_rest(i).origin); s.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	if not _skins.has(key):
		var k := Skin.new(); k.set_bind_count(joints.size())
		for i in joints.size(): k.set_bind_bone(i, i); k.set_bind_pose(i, Transform3D(Basis.IDENTITY, -joints[i]))
		_skins[key] = k
	return _skins[key]
