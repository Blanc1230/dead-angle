class_name WorldStage
## Offscreen 1920x1080 view with the player's quality settings, shown in no window. The real window shrinks to a
## small tile in a corner, because macOS throttles a window that another test window covers completely.
static func open(host: Node, size := Vector2i(1920, 1080)) -> SubViewport:
	var root := host.get_viewport(); var w := host.get_window(); var v := SubViewport.new(); v.size = size; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.handle_input_locally = false
	for p: StringName in [&"scaling_3d_mode", &"scaling_3d_scale", &"msaa_3d", &"screen_space_aa", &"use_taa", &"use_debanding", &"positional_shadow_atlas_size", &"texture_mipmap_bias", &"anisotropic_filtering_level", &"mesh_lod_threshold"]: v.set(p, root.get(p))
	v.use_occlusion_culling = true; v.positional_shadow_atlas_quad_0 = root.positional_shadow_atlas_quad_0; v.audio_listener_enable_3d = false; host.add_child(v)
	root.disable_3d = true; w.unresizable = false; w.min_size = Vector2i.ZERO; w.size = Vector2i(256, 144); w.borderless = true; w.always_on_top = true; w.position = DisplayServer.screen_get_usable_rect().position + Vector2i(8 + 270 * (OS.get_process_id() % 6), 8)
	Engine.max_fps = 0        # a capped picture leaves the GPU idle, it lowers its clock and every pass looks twice as dear
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true); return v
## Waits n rendered frames. When macOS reports the window as covered the engine stops drawing, so draw by hand then.
static func frames(t: SceneTree, n: int) -> void:
	for i in n:
		var before := Engine.get_frames_drawn(); await t.process_frame
		if Engine.get_frames_drawn() == before: RenderingServer.force_draw(false)
