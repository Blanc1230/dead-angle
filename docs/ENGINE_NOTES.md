# Engine notes: Godot 4.8 on Metal (researched against source and release notes; items marked PROVEN were run on this Mac)

- PROVEN lightmap baking from the command line: `tools/gd editor -- -- --bake=res://path/scene.scn` (editor plugin `addons/da_tools`). Two rooms: 2.1 s with warm shader caches, 40 s the first time.
- PROVEN navigation paths are empty until `NavigationServer3D.map_get_iteration_id(map) >= 2`, about 4 physics frames after a map enters the tree.
- PROVEN scripts started with `-s` cannot see autoloads. Write tool scripts as `extends Node` with `func run()` and start them with `tools/gd tool [-w] res://x.gd`.
- PROVEN `tools/gd export` builds a validly ad-hoc signed arm64 app without Xcode.

## 0. Downloads and install | verified 
 4.8 ships separate per-architecture macOS editors. The full export template archive is 1.35 GB, but macos.zip inside it can be fetched alone (118 MB) with an HTTP range request. 
 HOW: Editor: https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_macos.arm64.zip (66,346,009 bytes; the binary is 130 MB unpacked).
SHA512: 3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5

Templates archive: https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz (1,351,038,273 bytes; it is a plain zip).
The raw-deflate data of templates/macos.zip is bytes 848789161-967003618:
  curl -L -r 848789161-967003618 -o macos.deflate '<tpz url>'
  python3 -c "import zlib,sys;d=zlib.decompressobj(-15);o=open('macos.zip','wb');b=open('macos.deflate','rb').read();x=d.decompress(b)+d.flush();o.write(x);print(hex(zlib.crc32(x)),len(x))"
Expect crc 0xf04fb5bc and length 118562250. SHA512-SUMS only covers the whole .tpz, so this CRC is the only check for the partial download.

Install to: ~/Library/Application Support/Godot/export_templates/4.8.stable/macos.zip. The lookup is <export_templates_dir>/GODOT_VERSION_FULL_CONFIG/macos.zip. 

## 0. project.godot written by hand | verified 
 Several 4.8 'defaults' are only written by the Project Manager when it creates a project. A hand-written project.godot silently gets GodotPhysics3D, no multi-bounce AO and stretch mode 'disabled'. 
 HOW: EditorNode::get_initial_settings() writes these, so set them explicitly:

config_version=5
[application]
config/features=PackedStringArray("4.8", "Forward Plus")
[display]
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
[physics]
3d/physics_engine="Jolt Physics"
[rendering]
renderer/rendering_method="forward_plus"
lights_and_shadows/multi_bounce_occlusion/enabled=true
textures/vram_compression/import_etc2_astc=true

The import_etc2_astc line is not a new-project default; it is REQUIRED for arm64 export. rendering/rendering_device/driver.macos already defaults to "metal". 

## 1. Rendering: AreaLight3D (4.7+) | verified 
 AreaLight3D is a rectangular realtime light with texture and PCSS-style shadows. It works with LightmapGI. It is the most expensive light type: in Forward+, one visible area light adds cost to ALL rendered objects. 
 HOW: Properties: area_size (Vector2), area_range (5.0), area_attenuation (1.0; use 2.0 for inverse-square), area_normalize_energy (true), area_texture (sides should be multiples of 128 or powers of two), light_size (0.0 turns PCSS off).

Limits: no projector, no visible mesh (add your own emissive quad), shadows are computed as if from a point light, and light leaks behind occluders placed close in front.

Suggested use: place area lights for windows and fluorescent panels, bake them with light_bake_mode = BAKE_STATIC, then hide them at runtime so no area light is visible in play. 

## 1. Rendering: SSR, SSAO, SSIL, contact shadows | verified 
 SSR was rewritten in 4.6 (handles roughness, half or full resolution). Reflections of MOVING objects lag, because reprojection only accounts for camera motion. The 4.8 contact shadows work on DirectionalLight3D ONLY, so they do nothing for omni, spot or area lights indoors. 
 HOW: Environment: ssr_enabled, ssr_max_steps=64, ssr_fade_in=0.15, ssr_fade_out=2.0, ssr_depth_tolerance=0.5.
Project: rendering/environment/screen_space_reflection/half_size=true (default; false gives full resolution).

SSAO: ssao_enabled, ssao_radius, ssao_intensity, plus rendering/lights_and_shadows/multi_bounce_occlusion/enabled=true (Forward+ only, small cost).
SSIL: ssil_enabled, ssil_radius, ssil_intensity.

Contact shadows: rendering/lights_and_shadows/contact_shadow/enabled, plus shadow_length and surface_thickness; per light, shadow_contact_shadows_allow and shadow_contact_shadows_blur.

Pair SSR with ReflectionProbe (box_projection=true, interior=true, update_mode=UPDATE_ONCE), one per room. 

## 1. Rendering: tonemapping, glow, HDR output | verified 
 AgX is Environment.TONE_MAPPER_AGX (4) with its own white and contrast controls. Glow defaults changed in 4.6. HDR (EDR) output works on macOS since 4.7, but not together with Filmic/ACES, Soft Light glow or LUT colour correction. 
 HOW: env.tonemap_mode = Environment.TONE_MAPPER_AGX
env.tonemap_agx_white = 16.29   # default
env.tonemap_agx_contrast = 1.25  # default
env.tonemap_exposure = 1.0

Glow defaults since 4.6: blend mode Screen (1), glow_intensity 0.3, glow_levels/2=0.8, /3=0.4, /4=0.1.

LUT grading uses adjustment_enabled + adjustment_color_correction (Texture3D) and is SDR only.

HDR output: rendering/viewport/hdr_2d=true + display/window/hdr/request_hdr_output=true; read Window.get_output_max_linear_value().

Also enable rendering/anti_aliasing/quality/use_debanding for dark interiors. 

## 1. Rendering: antialiasing, MetalFX, VRS | verified 
 MetalFX spatial and temporal are available on Metal, and temporal is only usable from 4.8 on. SMAA 1x exists. VRS is not supported by the Metal driver, so ignore it. 
 HOW: rendering/scaling_3d/mode.macos: 3 = MetalFX Spatial, 4 = MetalFX Temporal (0 bilinear, 1 FSR1, 2 FSR2.2, 5 nearest). At runtime use Viewport.scaling_3d_mode.
rendering/scaling_3d/scale=0.67 to 0.77 on the Retina panel. MetalFX Temporal at 1.0 acts as TAA.
Query RenderingDevice.limit_get(RenderingDevice.LIMIT_METALFX_TEMPORAL_SCALER_MIN_SCALE) for the lowest allowed scale.

SMAA: rendering/anti_aliasing/quality/screen_space_aa=2, smaa_edge_detection_threshold=0.05.
TAA: use_taa; docs warn of artifacts on particles and skinned meshes.

Suggested start: MetalFX Temporal with TAA off. Offer SMAA + MSAA 2x as the no-ghosting option.

VRS: the driver clears TEXTURE_USAGE_VRS_ATTACHMENT_BIT with the comment 'No VRS support for Metal'. 

## 1. Rendering: GI options, decals, occlusion, viewmodel | verified 
 LightmapGI is the best quality/performance option for static interiors. VoxelGI.bake() is callable from script, unlike LightmapGI. Occluder baking has no script binding, so occluders have to be built by hand. The weapon viewmodel needs no SubViewport. 
 HOW: VoxelGI.bake(from_node=null, create_visual_debug=false) is a scriptable fallback, but it has open light-leak reports.

Occlusion culling: rendering/occlusion_culling/use_occlusion_culling=true, then create OccluderInstance3D nodes with BoxOccluder3D or ArrayOccluder3D for walls. OccluderInstance3D exposes only bake_mask and bake_simplification_distance, not the bake itself. The occluder must fully cover the object's AABB.

Decals: rendering/textures/decals/filter=3 (default); always set distance_fade_enabled. Every decal is a clustered element (see the Metal finding).

Viewmodel materials (BaseMaterial3D): use_z_clip_scale=true with z_clip_scale, and use_fov_override=true with fov_override. Issue #119845 reports a lag spike when Z Clip Scale is combined with a SubViewport that has a camera.

Texture streaming (4.8): rendering/textures/streaming/enabled, memory_budget_enabled, memory_budget_mb. 

## 1. Metal performance on 4.8.0 | verified 
 The cost of 'Render 3D Cluster Elements' grows with the number of visible omni/spot/area lights, decals and reflection probes, and with render resolution. Two mitigations are available today. 
 HOW: 1) Keep the visible clustered-element count low. Bake lights, then hide fill lights at runtime; use distance_fade_enabled on lights and decals; cap bullet-hole decals; use occluders; keep scaling_3d/scale below 1.

2) Try GODOT_MTL_SYNC_MODE=none, which restores native hazard tracking. For a Finder-launched .app, put this in application/additional_plist_content:
<key>LSEnvironment</key><dict><key>GODOT_MTL_SYNC_MODE</key><string>none</string></dict>
LSEnvironment only applies to LaunchServices launches (Finder, open), not to running the binary directly.

Measure with: Godot --path . --gpu-profile

Published cluster timings, 48 elements, before -> after PR #126600: M4 Max 0.96 -> 0.19 ms; M1 Max 4.95 -> 0.45 ms; M5 Max 0.28 -> 0.17 ms (different tester, and overall FPS was worse with the PR on that M5). 

## 2. LightmapGI: is bake() exposed? | verified 
 No. LightmapGI.bake is C++ only (its bind line is commented out) and there is no --bake command-line option. But LightmapGIEditorPlugin binds _bake(), so an editor plugin can trigger the exact code the button runs. --headless cannot bake: the dummy renderer's bake_render_uv2 returns an empty array, which gives BAKE_ERROR_CANT_CREATE_IMAGE. 
 HOW: How the button works in 4.8:
- LightmapGIEditorPlugin is a direct child of EditorNode.
- Its Button (text 'Bake Lightmaps') sits in CONTAINER_SPATIAL_EDITOR_MENU; pressed -> plugin._bake().
- _bake() calls _bake_select_file(""). The target node is whatever was last passed to edit(), so call EditorInterface.edit_node(lightmap) first.
- If light_data is null or has no res:// path, bake returns BAKE_ERROR_NO_SAVE_PATH and an EditorFileDialog (child of the Button, filter *.lmbake) opens. Its file_selected signal calls _bake_select_file(path).
- To avoid the dialog, either assign a saved .lmbake first, or emit file_selected yourself.
- The bake runs synchronously and prints 'Done baking lightmaps in ...' even when it fails. Errors appear only as an editor warning dialog. 

## 2. LightmapGI: scripted bake plugin | likely 
 This editor plugin should bake from the command line with a real (non-headless) editor window. It follows from the source but has NOT been executed; test it on a tiny scene first. 
 HOW: addons/bake_cli/plugin.gd (enable it in [editor_plugins]):
@tool
extends EditorPlugin
func _enter_tree():
	if "--bake-lightmaps" in OS.get_cmdline_user_args(): _run.call_deferred()
func _run():
	var t := get_tree()
	while EditorInterface.get_resource_filesystem().is_scanning(): await t.process_frame
	for i in 30: await t.process_frame
	var scene := "res://levels/level.tscn"
	EditorInterface.open_scene_from_path(scene)
	for i in 10: await t.process_frame
	var root := EditorInterface.get_edited_scene_root()
	var lm: LightmapGI = root.find_children("*", "LightmapGI", true, false)[0]
	var path := scene.get_basename() + ".lmbake"
	if lm.light_data == null:
		ResourceSaver.save(LightmapGIData.new(), path)
		lm.light_data = load(path)
	EditorInterface.edit_node(lm)
	await t.process_frame
	var p = t.root.find_children("*", "LightmapGIEditorPlugin", true, false)[0]
	p.call("_bake")
	print("users=", lm.light_data.get_user_count() if lm.light_data else -1)
	EditorInterface.save_scene()
	t.quit()

Run: Godot --editor --path <proj> -- --bake-lightmaps
Success check: get_user_count() > 0 and a fresh <level>.exr next to the .lmbake.
Fallback: find the EditorFileDialog under the Bake button and call dlg.file_selected.emit(path). 

## 2. LightmapGI: bake requirements | verified 
 The node collector has strict rules that silently skip geometry. The most likely trap for a generated level is node ownership: any child whose owner is null is skipped along with its whole subtree. 
 HOW: A MeshInstance3D is baked only if:
- node.owner is set (use scene_root);
- gi_mode == GeometryInstance3D.GI_MODE_STATIC;
- it is visible in the tree;
- EVERY triangle surface has UV2 and normals;
- it is a sibling or descendant of the LightmapGI node.

Set mesh.lightmap_size_hint: if it is (0,0) the mesh gets only 64x64 texels. Final size = size_hint * GeometryInstance3D.gi_lightmap_texel_scale * LightmapGI.texel_scale.

PrimitiveMesh: add_uv2=true. Imported scenes: meshes/light_baking=2 (Static Lightmaps) and meshes/lightmap_texel_size (0.2 default).

Lights: BAKE_DISABLED is skipped and editor_only is skipped, but HIDDEN lights are still baked.

Output: <name>.lmbake plus <name>.exr (imported as 2d_array_texture), and <name>_shadow.png for shadowmasks. 

## 2. LightmapGI: quality settings, lights, emissives | verified 
 Every setting is a plain property. All four light types, including AreaLight3D with textures, and emissive materials are baked. Lights set to Static lose specular highlights unless directional=true and specular_intensity>0 (4.8 only). 
 HOW: lm.quality = LightmapGI.BAKE_QUALITY_HIGH      # LOW/MEDIUM/HIGH/ULTRA = 32/128/512/2048 rays
lm.supersampling = true; lm.supersampling_factor = 2
lm.bounces = 4; lm.bounce_indirect_energy = 1.0
lm.directional = true; lm.specular_intensity = 1.0
lm.use_denoiser = true; lm.denoiser_strength = 0.1; lm.denoiser_range = 10
lm.interior = true                              # or environment_mode = ENVIRONMENT_MODE_DISABLED
lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_16
lm.texel_scale = 1.0; lm.max_texture_size = 16384
lm.shadowmask_mode                              # directional lights only

Denoiser: rendering/lightmapping/denoising/denoiser 0 = JNLM (built in, compute), 1 = OIDN (needs an external binary set in the editor setting filesystem/tools/oidn/oidn_denoise_path). Stay on 0.

BAKE_STATIC lights: cheapest, but dynamic characters cast no realtime shadow onto baked surfaces.
BAKE_DYNAMIC (default): direct light and shadows stay realtime, only bounces are baked.

Suggested mix: Static for fill and area lights, Dynamic for 2-4 hero lights per room, Disabled for muzzle flash and flashlight. 

## 2. LightmapGIData from Cycles-baked textures | likely 
 The API allows it, but the class docs say the resource 'is not meant to be created manually'. Textures and users are easy to fill in. Light probes are the hard part: without them dynamic characters get no baked indirect light. 
 HOW: var d := LightmapGIData.new()
d.lightmap_textures = [tex_array]            # Texture2DArray or CompressedTexture2DArray, linear HDR
d.set_uses_spherical_harmonics(false)        # directional needs Godot's packed 4-slice SH layout
d.add_user(lm.get_path_to(mesh_node), Rect2(uv_offset, uv_scale), slice_index, -1)
ResourceSaver.save(d, "res://levels/level.lmbake"); lm.light_data = d

Probes sit in the hidden property probe_data. It needs ALL of: bounds, points, tetrahedra, bsp, sh (9 Colors per point), interior, baked_exposure.

Safer hybrid: bake once in Godot to get probes, users and atlas rects, then replace the pixels of <level>.exr with Cycles output composited into the same rects and reimport.

I did not determine the brightness convention between Cycles and Godot lightmaps; calibrate against a white test patch. Recommendation: use Godot's own lightmapper unless its quality proves insufficient. 

## 3. ArrayMesh.lightmap_unwrap | verified 
 Editor-only. The xatlas module builds only for the editor and the method is flagged METHOD_FLAG_EDITOR. In exported games the callback is null and the call returns ERR_UNCONFIGURED. 
 HOW: In a @tool or editor script:
var err := array_mesh.lightmap_unwrap(node.global_transform, 0.1)   # texel size in metres; only the scale of the transform is used
It rebuilds all surfaces, writes UV2 and sets lightmap_size_hint. It fails with ERR_UNAVAILABLE on meshes with blend shapes. Save the mesh as a .res or .mesh file afterwards. 

## 4. IK: TwoBoneIK3D and modifiers | verified 
 The 4.6+ framework has TwoBoneIK3D, FABRIK3D, CCDIK3D, JacobianIK3D, SplineIK3D, LookAtModifier3D, AimModifier3D and others. They are SkeletonModifier3D nodes placed as children of Skeleton3D. TwoBoneIK3D holds several chains, each addressed by an index, and needs both a target and a pole node. 
 HOW: var ik := TwoBoneIK3D.new(); skeleton.add_child(ik)
ik.set_setting_count(1)          # or ik.setting_count = 1
ik.set_root_bone_name(0, "LeftUpperArm")
ik.set_middle_bone_name(0, "LeftLowerArm")   # must be a child of the root bone
ik.set_end_bone_name(0, "LeftHand")          # must be a child of the middle bone
ik.set_target_node(0, ik.get_path_to(target))
ik.set_pole_node(0, ik.get_path_to(pole))
ik.set_pole_direction(0, SkeletonModifier3D.SECONDARY_DIRECTION_MINUS_Z)
ik.active = true; ik.influence = 1.0

The pole direction must not be colinear with the bone's forward vector.

LookAtModifier3D: bone_name, target_node, forward_axis, primary_rotation_axis, use_secondary_rotation, use_angle_limitation, duration, relative (default became false in 4.7). 

## 4. IK gotchas | verified 
 Modified poses only exist while modifiers are being processed, and 4.8.0 has a bug when one modifier touches the same bone twice. 
 HOW: - Read the final pose inside the skeleton_updated or modification_processed signal. Outside that, get_bone_global_pose returns the pre-modifier pose.
- Custom modifiers: override _process_modification_with_delta(delta); _process_modification is deprecated. Never apply influence yourself.
- Skeleton3D.modifier_callback_mode_process: 0 physics, 1 idle (default), 2 manual with advance(delta).
- Bug in 4.8.0, fix #126422 merged and tagged for 4.8.x: if one modifier updates a bone more than once (two settings sharing a bone), the influence blend is wrong. Use one TwoBoneIK3D per limb.
- Issue #125673 reports TwoBoneIK3D leaking memory when freed. Pool enemies rather than spawning and freeing them.
- Modifiers run in child order. 

## 4. Ragdolls | verified 
 PhysicalBoneSimulator3D is itself a SkeletonModifier3D, so ragdolls blend with animation through influence. The physical-bone methods on Skeleton3D are deprecated. 
 HOW: Structure: Skeleton3D > PhysicalBoneSimulator3D > PhysicalBone3D (each with a CollisionShape3D and bone_name).

sim.physical_bones_start_simulation()              # or pass an Array[StringName] for partial
sim.physical_bones_stop_simulation()
hit_bone.apply_impulse(impulse, offset)

Joints: JOINT_TYPE_CONE for shoulders, hips and neck (swing 20-90 deg, twist 20-45 deg); JOINT_TYPE_HINGE for elbows and knees with the angular limit on. The default pin joint crumples. Skip fingers and utility bones.

The editor's 'Create Physical Skeleton' is a menu action, so generate the bodies from script. With Jolt, joint softness/bias/relaxation values are ignored with a warning. 

## 5. Physics: Jolt settings | verified 
 Jolt is no longer experimental since 4.6 and is the default for projects made in the Project Manager, but it must be named explicitly in a hand-written project file. Its defaults suit an FPS. 
 HOW: physics/3d/physics_engine="Jolt Physics"
physics/common/physics_ticks_per_second=120      # suggested for a 120 Hz panel
physics/common/physics_interpolation=true        # if ticks differ from the refresh rate; call reset_physics_interpolation() after teleports
physics/jolt_physics_3d/simulation/use_enhanced_internal_edge_removal=true  # default
physics/jolt_physics_3d/motion_queries/use_enhanced_internal_edge_removal=true  # default
physics/jolt_physics_3d/queries/enable_ray_cast_face_index=true  # only if surface type is looked up by face; ConcavePolygonShape3D uses about 25% more memory

Bullet rays can slip exactly along shared triangle edges of a ConcavePolygonShape3D (#124689). Use BoxShape3D or ConvexPolygonShape3D for walls and floors, not trimeshes.

Never use negative scale on collision bodies (#126151). 

## 5. CharacterBody3D stairs | likely 
 There is still no built-in step-up in 4.8. floor_snap_length handles going down; going up needs ramps or a manual step test. 
 HOW: Best for level geometry you control: invisible ramp colliders over stairs, with floor_max_angle around 46 deg and floor_snap_length = 0.3 to 0.5.

Generic step-up, before move_and_slide(), when is_on_floor() and there is horizontal motion (standard recipe, not executed here):
var step := 0.35
var fwd := Vector3(velocity.x, 0, velocity.z) * delta
var up_xf := global_transform.translated(Vector3.UP * step)
if test_move(global_transform, fwd) and not test_move(global_transform, Vector3.UP * step) and not test_move(up_xf, fwd):
	var r := KinematicCollision3D.new()
	if test_move(up_xf.translated(fwd), Vector3.DOWN * step, r) and r.get_normal().angle_to(Vector3.UP) <= floor_max_angle:
		global_position.y += step + r.get_travel().y

Smooth the camera height separately so steps do not jolt the view. 

## 6. Navigation: baking | verified 
 Navmeshes bake fully from script, at runtime or in tool scripts, and headless should be fine because it is CPU work. region_bake_navigation_mesh and map_force_update are deprecated. 
 HOW: var nm := NavigationMesh.new()
nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS   # default is 2 = both; colliders are far cheaper
nm.agent_radius = 0.4; nm.agent_height = 1.8; nm.agent_max_climb = 0.4
nm.cell_size = 0.1; nm.cell_height = 0.1
region.navigation_mesh = nm
region.bake_navigation_mesh(false)     # true = background thread, then await region.bake_finished

Lower-level route: NavigationServer3D.parse_source_geometry_data(nm, data, root) on the main thread, then bake_from_source_geometry_data_async(nm, data, callback).

cell_size and cell_height must match navigation/3d/default_cell_size and default_cell_height (0.25 default), so change both. agent_radius should be a multiple of cell_size.

Map sync is asynchronous (navigation/world/map_use_async_iterations=true): wait for NavigationServer3D.map_changed, or a couple of physics frames, before the first query. 

## 6. Navigation: doors and avoidance | verified 
 The cleanest door setup is one NavigationRegion3D per room, not touching each other, joined by a NavigationLink3D per doorway that you toggle or price. 
 HOW: link.start_position / link.end_position (local, on each side of the door); link.bidirectional = true
link.enabled = false     # locked door: ignored by pathfinding
link.enter_cost = 5.0    # closed but openable: AI prefers open routes
link.navigation_layers   # e.g. only some enemies may open doors

React in NavigationAgent3D.link_reached(details): play the open animation, wait, then continue. Ends snap to the navmesh within navigation/3d/default_link_connection_radius (1.0 m).
Alternative: a thin NavigationRegion3D in the doorway with enabled / enter_cost / travel_cost.

Avoidance (RVO): agent.avoidance_enabled=true, set agent.velocity every physics frame, move in velocity_computed(safe_velocity). Reduce neighbor_distance (50 m default) to about 5 and max_neighbors to 5. Avoidance ignores walls, so disable it in tight doorways if agents jam. 

## 7. Audio: 3D sound, reverb, occlusion, HRTF | verified 
 Area3D reverb buses work, but AudioStreamPlayer3D.area_mask has defaulted to 0 (off) since 4.7, so reverb zones silently do nothing until it is set. There is no built-in occlusion and no HRTF. 
 HOW: player.area_mask = 1     # REQUIRED for reverb or bus override
area.reverb_bus_enabled = true; area.reverb_bus_name = &"ReverbRoom"; area.reverb_bus_amount = 0.4; area.reverb_bus_uniformity = 0.5

Bus effect AudioEffectReverb: room_size, damping, spread, predelay_msec, predelay_feedback, hipass, wet, dry. Use dry=0 on a send bus.

Distance: attenuation_model, unit_size (10), max_distance, attenuation_filter_cutoff_hz (5000; 20500 = off), attenuation_filter_db (-24), panning_strength, audio/general/3d_panning_strength (0.5).

Occlusion, do it yourself: raycast listener to source at 5-10 Hz, then tween volume_db and lower attenuation_filter_cutoff_hz to about 800, or switch to a low-pass bus.

HRTF: none in engine. A third-party GDExtension, godot-steam-audio 0.3.1, has a macOS build (30,748,573 bytes: https://github.com/stechyo/godot-steam-audio/releases/download/0.3.1/godot-steam-audio-macos-v0.3.1.zip). Its licence and 4.8 compatibility were NOT checked. 

## 7. Audio latency on macOS | verified 
 The default 15 ms request gives 512 frames, about 10.7 ms at 48 kHz. AudioStreamPlayer3D.play() also waits for the next physics frame. New in 4.8, CoreAudio stops after a few silent seconds. 
 HOW: audio/driver/output_latency=5 -> closest power of two = 256 frames, about 5.3 ms at 48 kHz (buffer = closest_power_of_2(latency * mix_rate / 1000)). Go back to 10 if it crackles.
audio/driver/mix_rate is ignored on macOS; the device rate is used.

Play the player's own gunshots through non-positional AudioStreamPlayer (max_polyphony 4-8) to skip the physics-frame wait; use AudioStreamPlayer3D for everyone else.

Keep a quiet ambience loop playing so the device never sleeps; the first sound after a sleep has to restart the output unit.

Do not base timing on AudioServer.get_time_since_last_mix(): 4.8 regression #126727.

Keep audio/driver/enable_input=false unless the microphone is needed, to avoid a permission prompt. 

## 8. Mouse input on macOS | verified 
 macOS mouse input is NOT raw in Godot: it uses NSEvent deltaX/deltaY, so the system pointer acceleration applies. The delta is also multiplied by the largest screen scale (2.0 with a Retina panel attached). macOS 26 can additionally batch mouse events once per display refresh, which causes visible jitter. 
 HOW: Input.use_accumulated_input = false
Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _unhandled_input(e):
	if e is InputEventMouseMotion:
		var d: Vector2 = e.screen_relative / DisplayServer.screen_get_max_scale()
		yaw -= d.x * sens; pitch = clampf(pitch - d.y * sens, -1.54, 1.54)

Use screen_relative, not relative (relative is scaled by the stretch mode). Dividing by screen_get_max_scale() keeps sensitivity stable when displays change.

Jitter fix, in application/additional_plist_content:
<key>NSApplicationUpdateCycleEnabled</key><false/>
For the editor build: defaults write org.godotengine.godot NSApplicationUpdateCycleEnabled -bool NO

Tell players to turn off System Settings > Mouse > Advanced > Pointer acceleration. True raw deltas would need a native extension. 

## 8. Frame pacing | verified 
 On Metal there are really only two V-Sync modes: Mailbox and Adaptive behave exactly like Enabled. The MacBook Pro's own panel runs at up to 120 Hz, so 144 Hz only matters on an external display. 
 HOW: display/window/vsync/vsync_mode=1 (Enabled) for tear-free output. Lowest latency: 0 (Disabled) plus application/run/max_fps just below what the GPU sustains.
rendering/rendering_device/vsync/swapchain_image_count=3 (Metal caps at 3); frame_queue_size=2 (default).
Rotate the camera in _process or _input, never in _physics_process.
Read DisplayServer.screen_get_refresh_rate() instead of assuming 144.

One ~280 ms stall a few seconds after launch is a known macOS accessibility issue (#126494) when an accessibility client such as Zoom is active. Hide it behind the menu or loading screen. 

## 9. macOS export without Xcode | verified 
 macos.zip is the only template file needed. It holds separate release/debug binaries for arm64 and x86_64. Ad-hoc signing works without Xcode, either built in or with /usr/bin/codesign (present on this Mac). arm64 export fails unless ETC2/ASTC import is enabled. 
 HOW: export_presets.cfg (minimum; missing options should take their defaults):
[preset.0]
name="macOS"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/Game.app"
[preset.0.options]
export/distribution_type=1
binary_format/architecture="arm64"
application/icon="res://icon_1024.png"
application/bundle_identifier="com.example.game"
application/app_category="Action-games"
application/short_version="1.0"
application/version="1.0"
application/min_macos_version_arm64="14.00"
display/high_res=true
codesign/codesign=1
notarization/notarization=0
shader_baker/enabled=false

codesign values: 0 off, 1 built-in ad hoc, 2 rcodesign, 3 codesign (empty identity = ad hoc).

First: Godot --headless --path . --import
Then:  Godot --headless --path . --export-release "macOS" build/Game.app   (create build/ beforehand)

Icon: .icns, .png, .webp or .svg; a 1024x1024 PNG is converted to .icns by the exporter. application/liquid_glass_icon needs Apple's asset compiler, so leave it empty.

'Ad-hoc signature' and 'Notarization is disabled' messages are warnings, not errors. 

## 9. Launching the .app | likely 
 An ad-hoc signed .app exported on this Mac should open with a Finder double-click, because Gatekeeper only blocks files that carry the quarantine attribute, and a local export does not get one. The same app sent to another Mac will be blocked until the user approves it. 
 HOW: Check: codesign -dv --verbose=2 build/Game.app ; xattr -lr build/Game.app | grep quarantine   (expect nothing)
Test a real LaunchServices launch with: open build/Game.app

On another Mac: System Settings > Privacy & Security > Open Anyway, or xattr -dr com.apple.quarantine Game.app. Distribution without warnings needs a paid Apple Developer ID and notarization.

Editing Info.plist or any file in the bundle after export breaks the signature. Put changes in application/additional_plist_content, or re-sign: codesign -s - -f --deep Game.app 

## 9. Shader baker and first-launch compile time | verified 
 The baker is useful but fragile. Without it, a cold first launch can take minutes: users report about 135 s and 3.5 min on M4 Pro and M2 Pro with 4.7.x. With the default min macOS of 13.00, baked exports can crash at startup. The defect is still in the 4.8-stable source. A user with Command Line Tools only confirmed the workaround on 4.7.2. 
 HOW: To bake safely:
1) application/min_macos_version_arm64="14.00" or higher
2) rm -rf .godot/exported before EVERY baked export (stale containers are re-packed)
3) shader_baker/enabled=true
4) export WITHOUT --headless; headless silently skips baking
5) test with a clean cache: delete the app's user:// shader_cache and its Metal cache under $(getconf DARWIN_USER_CACHE_DIR)

Without Xcode there is no 'metal' compiler (confirmed here: xcrun cannot find it), so only shader source is baked, with one harmless warning. Shaders still compile on first run, but the slower translation step is skipped. In 4.8.0 even Xcode users get source only (#126543).

Crash signature: 'Not enough bytes for uniform in shader container'. TAA being on is what made it fatal in one analysis.

Either way, show a loading screen on first launch that renders one frame of every material, light type and effect. Watch the Pipeline Compilations monitors; 'Draw' should stay at 0. 

## 10. Movie Maker | verified 
 There are three built-in writers, all with audio. OGV works only in editor builds; AVI and PNG+WAV also work in exported games. 
 HOW: Godot --path . --write-movie out.ogv --fixed-fps 60 --resolution 1920x1080 --quit-after 3600

.ogv: Theora + Vorbis, recommended by the docs.
.avi: MJPEG + uncompressed PCM, 4 GB limit.
.png: lossless frame sequence + a .wav of the same name.

Settings: editor/movie_writer/video_quality (0.75), mix_rate (48000, must be divisible by fps), speaker_mode, disable_vsync, ogv/audio_quality, ogv/encoding_speed.

Relative paths resolve against the project folder. It is not realtime and you hear nothing while recording. End with SceneTree.quit(), not Ctrl+C, or the file is not finalised. No MP4/H.264 writer; macOS QuickTime may not open .ogv, so convert elsewhere or use Blender's video tools. 

## 11. Breaking changes 4.3 to 4.8: scenes, scripts, nodes | verified 
 The changes most likely to bite a 4.3 programmer are silent default changes rather than errors. 
 HOW: - 4.4: every .gd and .gdshader gets a sidecar .uid file. Keep it, commit it, move it with the script. CSG now needs manifold meshes. Curve enforces its min/max range.
- 4.5: Resource.duplicate(true) no longer copies external resources; use duplicate_deep(). Navigation regions sync asynchronously. Jolt Area3D always detects static bodies.
- 4.6: MeshInstance3D.skeleton defaults to NodePath("") instead of ".."; set it when creating skinned meshes in code. .tscn files gain unique node IDs and drop load_steps (hand-written scenes without them still load). Glow defaults changed; volumetric fog is brighter. Jolt is the new-project default. AnimationPlayer names are StringName.
- 4.7: AudioStreamPlayer3D.area_mask is 0. LookAtModifier3D.relative is false. Mouse and keyboard event.device is no longer 0 (InputEvent.DEVICE_ID_MOUSE / DEVICE_ID_KEYBOARD). An override of a typed-return method inherits the return type and needs an explicit return. BlendSpace sync became sync_mode. WorldBoundaryShape3D plane.d sign flips under Jolt.
- 4.8: Alt+Enter and Ctrl+Cmd+F toggle fullscreen by default (display/window/size/enable_toggle_fullscreen_shortcut). Node3D._enter_world/_exit_world removed. Image.compress() takes a profile argument instead of the ASTC format. Generic6DOFJoint3D.FLAG_ENABLE_MOTOR 

## 11. Breaking changes: GDScript and shaders | verified 
 4.8's GDScript is stricter, and shaders are mostly compatible. 
 HOW: GDScript 4.8: bare strings used as comments are rejected (#121833); self.free() is an error (#123316); a script cannot extend its own inner class (#121171); new warning onready_with_cast for '@onready var x = $Node as Type' (#123248); type annotations need constant metatypes (#113101).
Check scripts from the CLI: Godot --headless --path . --check-only --script res://x.gd

Shaders 4.8: bool constants convert implicitly to float/int; a struct may not share a name with an existing function (#121661); new uniform hints no_storage and no_editor. The depth buffer is resolved after the transparent pass only when a CompositorEffect sets access_resolved_depth=true.
VisualShader LinearToSRGB no longer clamps (4.7). 

PITFALLS
- Nothing here was run in Godot: the 66 MB editor exceeded the 60 MB research limit. Test the lightmap bake plugin, the export preset and the Finder launch on a trivial scene before building on them.
- Generated levels: every node must have node.owner = scene_root before baking or saving. LightmapGI silently skips any ownerless child together with its whole subtree.
- Lightmap baking needs a real editor window. With --headless it fails with BAKE_ERROR_CANT_CREATE_IMAGE.
- The bake prints 'Done baking lightmaps' even when it failed. Check light_data.get_user_count() and the .exr timestamp instead of the log.
- Hidden lights are still baked. Use light_bake_mode = BAKE_DISABLED to exclude a light, not visible = false.
- Do not mirror meshes with negative scale: they lose bounced light in LightmapGI (#125975) and break Jolt motion tests (#126151). Mirror the geometry in Blender and apply the transform.
- A WorldEnvironment CameraAttributes exposure_multiplier changes lightmap brightness (#126155). Bake at exposure 1.0, or set environment_mode = Disabled for interiors.
- A light set to BAKE_STATIC gets no realtime shadows from characters onto baked floors. Keep key lights on BAKE_DYNAMIC or characters will look like they float.
- Every visible light, decal and reflection probe adds to the slow cluster pass in 4.8.0 on Metal. Cap bullet-hole decals and give everything a distance fade.
- The 4.8 contact shadows do not work with omni, spot or area lights, so do not plan indoor grounding around them.
- arm64 export fails unless rendering/textures/vram_compression/import_etc2_astc=true. Set it before the first import to avoid reimporting every texture. Set compress/high_quality on hero textures to get ASTC 4x4 instead of ETC2.
- Shader baker: never combine it with the default min macOS 13.00, never trust a --headless export to have baked, and delete .godot/exported before each baked export.
- First launch without baked shaders can sit on a blank window for minutes. Always test with an empty user:// folder, not just on the development machine's warm cache.
- Loading hundreds of resources with ResourceLoader.load_threaded_request() can deadlock 4.8.0 on a cold shader cache (#126500, reproduced with the macOS release template). Load one scene at a time, or keep the number of concurrent requests small.
- Reverb zones do nothing until AudioStreamPlayer3D.area_mask is set; it has defaulted to 0 since 4.7.
- A hand-written project.godot without physics/3d/physics_engine="Jolt Physics" runs on GodotPhysics3D.
- Mouse sensitivity doubles when a Retina display is attached unless you divide by DisplayServer.screen_get_max_scale().
- GODOT_MTL_SYNC_MODE set through LSEnvironment is ignored when the binary is started directly from Terminal, so benchmark with 'open Game.app' or export the variable by hand.
- Use one TwoBoneIK3D node per limb in 4.8.0. Two settings sharing a bone break influence blending until the fix (#126422) ships.
- Use box or convex colliders for walls and floors. Rays can slip through shared triangle edges of trimesh colliders in both physics engines (#124689).
- The editor can run much slower than an exported build on 4.8.0 (#126371, unresolved, includes a MacBook Air M3 report). Judge performance on an exported release build.

## 13. Found while the finished game was reviewed (31 December 2026) | verified here

- **Ctrl + left button.** `-[GodotContentView mouseDown:]` turns a left click into a right click while Control is held. `DisplayServer.mouse_get_button_state()` still tells the truth. `player_input.gd` asks it from such a click until both buttons are up again.
- **Trackpad and Magic Mouse.** Scrolling arrives as `InputEventPanGesture`, not as a wheel button.
- **A click on a menu entry can fire the weapon.** Buttons that act on the press change the game state in the same frame in which `Input.is_action_just_pressed()` is still true. Whoever starts playing must wait until the button has come up once.
- **Temporal enlargement erases rain.** MetalFX and TAA average several pictures; something that is never twice in the same place disappears. Rain drops, sparks and tracers have to start brighter while a temporal method is active. What stays in its place (splashes) must not.
- **Lights with a size draw discs.** The built-in highlight of a lamp with `light_size` or of a spot is a hard white shape on flat glossy glass. Panes and shards have their own `light()` function for that reason.
- **Light probes and headless runs.** Without a window the renderer returns empty arrays for `LightmapGIData` probes. Saving a `.lmbake` from such a run destroys the light of everything that moves. Use `game/maps/_build/forget_light.gd` in a window.
- **GDScript, one-line `if`.** `if a: x; if b: y` followed by `elif` or `else` on the next line binds to the inner `if`. Two effects of the game were silently wrong because of that. Write such a branch as a block.
- **GDScript, one-line functions.** In `f = func() -> int: return 1; g()` the call of `g()` belongs to the function and never runs.
- **Hand and picture.** Polling the input in `_process` shows a movement of the mouse in the picture of the same frame (measured: 0 frames of delay in 24 trials, `tools/qa rules --only="same frame"`).

