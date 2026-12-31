"""tools/bl source/kit/preview.py <map> <out dir> [mark,mark]   fast clay pictures of the kit geometry from the camera marks (no Godot needed)"""
import bpy, json, math, os, sys
a = sys.argv[sys.argv.index("--") + 1:]; R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); d = f"{R}/build/world/{a[0]}"; D = json.load(open(d + "/map.json")); out = os.path.join(os.getcwd(), a[1]); os.makedirs(out, exist_ok=True); want = a[2].split(",") if len(a) > 2 else None
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=d + "/geometry.glb"); sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.render.resolution_x, sc.render.resolution_y = 960, 540; sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "RANDOM"; sh.show_cavity = True; sh.cavity_type = "BOTH"; sh.show_backface_culling = True
cd = bpy.data.cameras.new("c"); c = bpy.data.objects.new("c", cd); sc.collection.objects.link(c); sc.camera = c; cd.clip_start = 0.03; cd.sensor_fit = "VERTICAL"
for m in D["entities"]["cameras"]:
    if want and m["name"] not in want: continue
    x, y, z = m["pos"]; c.location = (x, -z, y); c.rotation_euler = (math.radians(90 + m["pitch"]), 0, math.radians(m["yaw"])); cd.angle_y = math.radians(m["fov"]); sc.render.filepath = f"{out}/{m['name']}.jpg"; sc.render.image_settings.file_format = "JPEG"; bpy.ops.render.render(write_still=True)
