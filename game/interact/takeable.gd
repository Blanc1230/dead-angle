class_name Takeable
extends Node3D
## Shared behaviour of things that are picked up: focus volume, restrained highlight, removal.
signal taken(by: Node)
const HINT_NEAR := 3.2
const HINT_FAR := 6.0
var focus := Interactable.new()
var is_taken := false
var _meshes: Array[MeshInstance3D] = []
var _glow := 0.0
var _focused := false
static var _overlay: ShaderMaterial

func _ready() -> void:
	focus.name = "Focus"; add_child(focus); focus.used.connect(take)
	if _overlay == null: _overlay = ShaderMaterial.new(); _overlay.shader = load("res://shaders/fx_highlight.gdshader"); _overlay.set_shader_parameter(&"share", 1.0 if Settings.on_mac else 0.04)
	_build(); Events.focus_changed.connect(func(i: Interactable, _p: StringName) -> void: _focused = i == focus)
func _build() -> void: pass
func _apply(_by: Node) -> bool: return true
func _volume(centre: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; cs.shape = b; cs.position = centre; focus.add_child(cs)
func _show(mesh: Mesh, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshKit.instance(mesh, self, at); m.material_overlay = _overlay; _meshes.append(m); return m
func take(by: Node) -> void:
	if is_taken or not _apply(by): return
	is_taken = true; focus.enabled = false; focus.collision_layer = 0; taken.emit(by); set_process(false); visible = false
	if not is_queued_for_deletion(): get_tree().create_timer(0.1).timeout.connect(queue_free)
func _process(delta: float) -> void:
	var c := get_viewport().get_camera_3d(); var want := 0.0
	if c: var d := c.global_position.distance_to(global_position); want = smoothstep(HINT_FAR, HINT_NEAR, d) * (1.0 if _focused else 0.55)
	if absf(want - _glow) < 0.002: return
	_glow = move_toward(_glow, want, delta * 1.8)
	for m in _meshes: m.set_instance_shader_parameter(&"strength", _glow)
