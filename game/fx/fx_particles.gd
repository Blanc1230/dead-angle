class_name FxParticles
extends Node3D
## Five persistent GPU emitters serve every combat effect. Particles are injected one by one, so firing creates
## no nodes. The emitters travel with the camera, which gives them the indirect light of the player's surroundings.
const ALL := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_ROTATION_SCALE | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM
const NO_FLOOR := -1.0e4
var _smoke: GPUParticles3D
var _chips: GPUParticles3D
var _sparks: GPUParticles3D
var _drops: GPUParticles3D
var _bits: GPUParticles3D
var spawned := 0
var density := 1.0

func _init() -> void:
	name = "Particles"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new(); quad.size = Vector2.ONE; var smoke := _material("fx_smoke")
	smoke.set_shader_parameter(&"puff", load("res://fx/tex/puff.png")); smoke.set_shader_parameter(&"wisp", load("res://fx/tex/wisp.png")); smoke.render_priority = 2
	_smoke = _emitter("Smoke", 420, 0, 0.0, quad, smoke); _chips = _emitter("Chips", 900, 1, 0.34, _chip_mesh(), _material("fx_chip")); _sparks = _emitter("Sparks", 420, 2, 0.45, quad, _material("fx_spark"))
	_drops = _emitter("Drops", 300, 2, 0.05, quad, _material("fx_drop")); _bits = _emitter("Bits", 500, 1, 0.30, _shard_mesh(), _material("fx_bit"))

func _material(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); return m

func _emitter(n: String, amount: int, mode: int, bounce: float, mesh: Mesh, mat: Material) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.name = n; p.amount = amount; p.lifetime = 30.0; p.fixed_fps = 0; p.local_coords = false; p.emitting = false; p.interpolate = false
	var sim := ShaderMaterial.new(); sim.shader = load("res://shaders/fx_sim.gdshader"); sim.set_shader_parameter(&"mode", mode); sim.set_shader_parameter(&"bounce", bounce); p.process_material = sim
	p.draw_pass_1 = mesh; p.material_override = mat; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-90, -40, -90), Vector3(180, 80, 180)); p.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(p); return p

static func _chip_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 5; var p: Array[Vector3] = []
	for i in 8: p.append(Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * 0.5 * Vector3(rng.randf_range(0.45, 1.1), rng.randf_range(0.35, 1.0), rng.randf_range(0.45, 1.1)))
	for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			for k: int in t: st.add_vertex(p[f[k]])
	st.generate_normals(); return st.commit()
static func _shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for v: Vector3 in [Vector3(-0.5, -0.3, 0), Vector3(0.1, 0.62, 0), Vector3(0.45, -0.2, 0)]: st.set_normal(Vector3.BACK); st.add_vertex(v)
	return st.commit()

func follow(p: Vector3) -> void: global_position = p

func smoke(at: Vector3, vel: Vector3, tint: Color, size0: float, size1: float, life: float, drag := 3.5, gravity := 0.0, book := 0, ground := NO_FLOOR) -> void:
	spawned += 1; var b := Basis(Vector3(size0, size1, randf() * TAU), Vector3(book, randf_range(0.10, 0.35) if book == 0 else randf() * 0.12, 0.6 if book == 0 else 0.85), Vector3.ZERO)
	_smoke.emit_particle(Transform3D(b, at), vel, tint, Color(life, drag, gravity, ground), ALL)
func chip(at: Vector3, vel: Vector3, tint: Color, size: Vector3, life: float, ground := NO_FLOOR, drag := 0.35) -> void:
	spawned += 1; _chips.emit_particle(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled_local(size), at), vel, tint, Color(life, drag, 1.0, ground), ALL)
func spark(at: Vector3, vel: Vector3, heat: float, width: float, life: float, ground := NO_FLOOR, drag := 1.6) -> void:
	spawned += 1; _sparks.emit_particle(Transform3D(Basis.from_scale(Vector3(width, 0.01, 1)), at), vel, Color(1, 1, 1, heat), Color(life, drag, 0.75, ground), ALL)
func drop(at: Vector3, vel: Vector3, tint: Color, radius: float, life: float, ground := NO_FLOOR) -> void:
	spawned += 1; _drops.emit_particle(Transform3D(Basis.from_scale(Vector3(radius, 0.01, 1)), at), vel, tint, Color(life, 0.5, 1.0, ground), ALL)
func bit(at: Vector3, vel: Vector3, size: float, life: float, ground := NO_FLOOR) -> void:
	spawned += 1; _bits.emit_particle(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled_local(Vector3(size, size * randf_range(0.5, 1.3), size)), at), vel, Color(0.8, 0.95, 0.9, 1), Color(life, 0.5, 1.0, ground), ALL)
func clear() -> void:
	for p: GPUParticles3D in [_smoke, _chips, _sparks, _drops, _bits]: p.restart(); p.emitting = false
## Number of particles to emit for a nominal count at the current quality; fractions become a chance.
func count(n: float) -> int:
	var x := n * density; return int(x) + int(randf() < x - floorf(x))
