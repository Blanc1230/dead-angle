"""Cloth simulation for sheets, blankets, bags and tarpaulins. The start shape may already be folded; the rest shape is always the flat cloth."""
from wkit import *
def collider(fn, info=None):
	"""Runs a builder on a scratch prop and returns its geometry as a mesh object for collisions."""
	q = P("tmp", dict(mount="floor", surface="fabric")); fn(q); c = q.cur; me = bpy.data.meshes.new("col"); me.from_pydata(c.v, [], c.f); ob = bpy.data.objects.new("col", me); bpy.context.collection.objects.link(ob); return ob
def boxcol(size, at, rot=(0, 0, 0)): return collider(lambda q: q.box(size, at, bevel=min(size) * .2, rot=rot))
def cloth(p, mat, w, d, start, cols, res=.032, frames=50, stiff=9, bend=.12, mass=.22, air=1.2, selfcol=False, friction=14, dist=.006, gravity=1.0, pin=None, pressure=0.0, grow=0.0, smooth=1, ratio=1.0, thick=0.0, uvscale=1.0, wear=0, keep=False, mask=None, quality=11):
	"""start(u, v) gives the first position of the cloth point (u*w, v*d). Returns the settled vertex positions; adds the mesh to p unless keep."""
	nx, ny = max(4, round(w / res)), max(4, round(d / res)); k = nx + 1; vs = [start(i / nx, j / ny) for j in range(ny + 1) for i in range(nx + 1)]; g = 1 + grow; fs = [[j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(ny) for i in range(nx) if not mask or mask((i + .5) / nx, (j + .5) / ny)]
	me = bpy.data.meshes.new("cloth"); me.from_pydata(vs, [], fs); ob = bpy.data.objects.new("cloth", me); sc = bpy.context.scene; bpy.context.collection.objects.link(ob); ob.shape_key_add(name="start"); rk = ob.shape_key_add(name="rest"); rk.data.foreach_set("co", [c for j in range(ny + 1) for i in range(nx + 1) for c in (i / nx * w * g, j / ny * d * g, 0)]); rk.value = 0
	if pin:
		vg = ob.vertex_groups.new(name="pin"); idx = [j * k + i for j in range(ny + 1) for i in range(nx + 1) if pin(i / nx, j / ny)]; vg.add(idx, 1.0, "REPLACE")
	sc.gravity = (0, 0, -9.81 * gravity); sc.use_gravity = gravity > 0; sc.frame_start = 1; sc.frame_end = frames; m = ob.modifiers.new("c", "CLOTH"); s = m.settings; s.quality = quality; s.mass = mass; s.air_damping = air; s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .35; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 6; s.shear_damping = 5; s.bending_damping = .6; s.rest_shape_key = rk
	if pressure: s.use_pressure = True; s.uniform_pressure_force = pressure
	if pin: s.vertex_group_mass = "pin"; s.pin_stiffness = 4
	c = m.collision_settings; c.use_collision = True; c.distance_min = dist; c.collision_quality = 3; c.use_self_collision = selfcol; c.self_distance_min = dist; c.self_friction = 6; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
	for o in cols: cm = o.modifiers.new("col", "COLLISION"); o.collision.thickness_outer = dist; o.collision.cloth_friction = friction; o.collision.damping = .7; o.collision.use_culling = False
	for f in range(1, frames + 1): sc.frame_set(f)
	dg = bpy.context.evaluated_depsgraph_get(); ev = ob.evaluated_get(dg); em = ev.to_mesh(); out = np.empty(len(em.vertices) * 3, np.float32); em.vertices.foreach_get("co", out); out = out.reshape(-1, 3); ev.to_mesh_clear(); sc.frame_set(1)
	bpy.data.objects.remove(ob)
	if not np.isfinite(out).all(): raise RuntimeError("cloth exploded")
	for _ in range(smooth):
		G = out.reshape(ny + 1, nx + 1, 3); Q = G.copy(); Q[1:-1, 1:-1] = G[1:-1, 1:-1] * .5 + (G[:-2, 1:-1] + G[2:, 1:-1] + G[1:-1, :-2] + G[1:-1, 2:]) * .125
		for e in (np.s_[0, 1:-1], np.s_[-1, 1:-1], np.s_[1:-1, 0], np.s_[1:-1, -1]):  # hems are smooth lines too
			a = G[e[0], :] if isinstance(e[0], int) else G[:, e[1]]; Q[e] = a[1:-1] * .5 + (a[:-2] + a[2:]) * .25
		out = Q.reshape(-1, 3)
	p.lift = .004  # cloth lying on the floor must not share its plane
	if keep: return out, fs, (nx, ny)
	uv = [(i / nx * w * uvscale, j / ny * d * uvscale) for j in range(ny + 1) for i in range(nx + 1)]; emit(p, out, fs, uv, mat, thick, ratio, wear); return out, fs, (nx, ny)
def emit(p, v, fs, uv, mat, thick=0.0, ratio=1.0, wear=0):
	bm = bmesh.new(); vs = [bm.verts.new(tuple(map(float, q))) for q in v]; lay = bm.loops.layers.uv.new()
	for f in fs:
		q = bm.faces.new([vs[i] for i in f])
		for l, i in zip(q.loops, f): l[lay].uv = uv[i]
	if thick:
		bm.normal_update(); r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
	if ratio < 1:
		me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(ob); d = ob.modifiers.new("d", "DECIMATE"); d.ratio = ratio; ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); bm = bmesh.new(); bm.from_mesh(ev.to_mesh()); ev.to_mesh_clear(); bpy.data.objects.remove(ob)
	p.add(bm, mat, wear=wear)
def drop(w, d, at, noise=.02, rot=0.0, seed=0, freq=4.0):
	"""Flat start above the target with a gentle ripple."""
	from mathutils import noise as mn; a = math.radians(rot); ca, sa = math.cos(a), math.sin(a)
	def f(u, v): x, y = (u - .5) * w, (v - .5) * d; return (at[0] + x * ca - y * sa, at[1] + x * sa + y * ca, at[2] + noise * mn.noise(Vector((x * freq + seed, y * freq, seed))))
	return f
def crumpled(w, d, at, squeeze=(1, 1), amp=.05, waves=(6, 4), rot=0.0, seed=0):
	"""Start shape pushed together in x and y, the surplus standing up as irregular folds."""
	from mathutils import noise as mn; a = math.radians(rot); ca, sa = math.cos(a), math.sin(a)
	def f(u, v): x, y = (u - .5) * w * squeeze[0], (v - .5) * d * squeeze[1]; n = mn.noise(Vector((u * waves[0] + seed, v * waves[1], seed))) + .5 * mn.noise(Vector((u * waves[0] * 2.3, v * waves[1] * 2.1 + seed, seed + 3))); return (at[0] + x * ca - y * sa, at[1] + x * sa + y * ca, at[2] + amp * (1 + n))
	return f
