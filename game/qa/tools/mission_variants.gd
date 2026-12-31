extends Node
## Which feature makes the engine ask for new shader variants of everything in the tree? 16 different materials stand in a
## small scene, then features appear one after the other. tools/gd tool -w res://qa/tools/mission_variants.gd
var _last := 0
func _count() -> int: return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)) + int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
func _say(what: String) -> void:
	for i in 8: await get_tree().process_frame
	var n := _count(); print("VARIANTS %-34s +%d" % [what, n - _last]); _last = n
func _box(m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var b := MeshInstance3D.new(); b.mesh = BoxMesh.new(); b.material_override = m; add_child(b); b.position = at; return b

func run() -> void:
	for c in get_tree().root.get_children(): if c.name == "Warmup": c.queue_free()
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0, 12); cam.make_current(); await _say("empty scene")
	for i in 16:
		var m := StandardMaterial3D.new(); m.emission_enabled = i & 1; m.normal_enabled = i & 2; m.clearcoat_enabled = i & 4; m.rim_enabled = i & 8; m.ao_enabled = i & 16; m.anisotropy_enabled = i & 32; _box(m, Vector3(i % 8 - 4, i / 8 - 3, 0) * 1.2)
	await _say("16 materials")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; cam.environment = e; await _say("environment")
	e.ssao_enabled = true; await _say("ambient occlusion")
	e.ssr_enabled = true; await _say("reflections (SSR)")
	e.ssil_enabled = true; await _say("SSIL")
	e.volumetric_fog_enabled = true; await _say("volumetric fog")
	e.volumetric_fog_enabled = false; e.ssil_enabled = false
	var o := OmniLight3D.new(); o.shadow_enabled = true; o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; o.position.z = 4; add_child(o); await _say("omni, dual paraboloid shadow")
	var o2 := OmniLight3D.new(); o2.shadow_enabled = true; o2.omni_shadow_mode = OmniLight3D.SHADOW_CUBE; o2.position.z = 5; add_child(o2); await _say("omni, cube shadow")
	var sp := SpotLight3D.new(); sp.shadow_enabled = true; sp.position.z = 5; add_child(sp); await _say("spot shadow")
	var d := DirectionalLight3D.new(); d.shadow_enabled = true; add_child(d); await _say("sun")
	var r := ReflectionProbe.new(); r.size = Vector3(20, 20, 20); r.interior = true; add_child(r); await _say("reflection probe, once"); await _say("  a moment later")
	var skin := StandardMaterial3D.new(); skin.subsurf_scatter_enabled = true; skin.subsurf_scatter_strength = 0.2; _box(skin, Vector3(0, 5, 0)); await _say("skin")
	var v := get_viewport(); print("scaling ", v.scaling_3d_mode, " ", v.scaling_3d_scale, " taa ", v.use_taa, " msaa ", v.msaa_3d)
	v.use_taa = not v.use_taa; await _say("TAA turned round"); v.use_taa = not v.use_taa
	var b := EnemyBody.obtain(); add_child(b); b.build(0, &"cautious", &"halden6", RandomNumberGenerator.new()); await _say("opponent"); await _say("  a moment later")
	var p: Node = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); await _say("player"); await _say("  a moment later")
	print("TOOL done")
