class_name WeaponFire
extends RefCounted
## Ballistics. Every bullet is a chain of ray queries: impact, penetration with loss of energy, next impact.
## Reports to the world only through Events, Fx, AudioDirector, Hitbox and BreakableGlass.
const RANGE := 160.0
const MAX_SEGMENTS := 6
## Penetration budget used per metre of material. WeaponData.penetration is the budget (0..1).
const RESISTANCE := {
	&"glass": 2.0, &"paper": 0.5, &"fabric": 0.6, &"plaster": 2.1, &"wood": 3.3, &"plastic": 3.6, &"carpet": 3.0, &"vinyl": 4.0,
	&"flesh": 6.0, &"tile": 14.0, &"soil": 9.0, &"wet": 12.0, &"stone": 40.0, &"concrete": 40.0, &"metal": 55.0,
}
class Report extends RefCounted:
	var end := Vector3.ZERO               ## first surface struck
	var struck := false
	var zone: StringName = &""            ## best body zone, empty when no body was hit
	var killed := false
	var damage := 0.0
	var victims: Array[Node] = []
var spread_scale := 1.0                   ## tests set 0
var last := Report.new()
var _rng := RandomNumberGenerator.new()
var _q := PhysicsRayQueryParameters3D.new()
var _back := PhysicsRayQueryParameters3D.new()
var _h := PhysicsIntersectRayResult3D.new()
var _b := PhysicsIntersectRayResult3D.new()
var _noise_done := false
func _init() -> void:
	_q.collision_mask = Layers.BULLET; _q.collide_with_areas = true; _q.collide_with_bodies = true
	_back.collision_mask = Layers.BULLET; _back.collide_with_bodies = true
func seed_with(s: int) -> void: _rng.seed = s

## First thing a straight line meets, used to bring the bore onto the line of sight.
func sight_point(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, exclude: Array[RID]) -> Vector3:
	_q.from = origin; _q.to = origin + dir * RANGE; _q.exclude = exclude
	return _h.get_position() if space.intersect_ray_into(_q, _h) else _q.to

func body_between(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array[RID]) -> bool:
	_q.from = a; _q.to = b; _q.exclude = exclude; _q.collision_mask = Layers.HITBOX
	var found := space.intersect_ray_into(_q, _h); _q.collision_mask = Layers.BULLET; return found

## A round never starts behind something the eye is still in front of.
func wall_between(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array[RID]) -> bool:
	_q.from = a; _q.to = b; _q.exclude = exclude; _q.collision_mask = WeaponWall.MASK
	var found := space.intersect_ray_into(_q, _h); _q.collision_mask = Layers.BULLET; return found

## Sends one cartridge. dir is the exact direction of the bore; spread_deg is the cone half angle around it.
func shoot(space: PhysicsDirectSpaceState3D, data: WeaponData, from: Vector3, dir: Vector3, spread_deg: float, by: Node, exclude: Array[RID]) -> Report:
	var r := Report.new(); last = r; _noise_done = false
	for i in maxi(data.pellets, 1):
		var cone := deg_to_rad(spread_deg) * sqrt(_rng.randf())
		if data.pellets > 1: cone += deg_to_rad(data.pellet_spread_deg) * sqrt((i + _rng.randf()) / data.pellets)   # even pattern, irregular positions
		var a := _rng.randf() * TAU if data.pellets <= 1 else i * 2.39996 + _rng.randf() * 0.7
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized(); var up := side.cross(dir)
		var d := (dir + (side * cos(a) + up * sin(a)) * tan(cone * spread_scale)).normalized()
		_bullet(space, data, from, d, by, exclude, r, i)
	if r.zone != &"": Events.hit_registered.emit(r.zone, r.killed)
	else: Events.shot_missed.emit()
	return r

func _bullet(space: PhysicsDirectSpaceState3D, data: WeaponData, origin: Vector3, dir: Vector3, by: Node, exclude: Array[RID], r: Report, index: int) -> void:
	var from := origin; var budget := data.penetration; var energy := 1.0; var travelled := 0.0
	var skip: Array[RID] = exclude.duplicate(); var first := true
	for s in MAX_SEGMENTS:
		_q.from = from; _q.to = from + dir * (RANGE - travelled); _q.exclude = skip
		if not space.intersect_ray_into(_q, _h):
			if first and index == 0: r.end = _q.to
			if first and index % 3 == 0: Fx.tracer(origin, _q.to)
			return
		var p := _h.get_position(); var n := _h.get_normal(); var c := _h.get_collider(); travelled += from.distance_to(p)
		if first and index == 0: r.end = p; r.struck = true
		if first and index % 3 == 0 and travelled > 2.5: Fx.tracer(origin, p)
		first = false
		var falloff := lerpf(1.0, data.min_damage_factor, smoothstep(data.damage_falloff_start, data.damage_falloff_end, travelled))
		var damage := data.damage * falloff * energy
		if c is Hitbox: _body(space, data, c, p, n, dir, damage, by, r); return
		var surf := Surface.of(c); var rid: RID = _h.get_collider_rid()
		var node := c as Node3D
		Fx.impact(p, n, surf, node, energy, dir)
		if n.y < -0.9 and surf in Fx.CRUMBLES: Fx.dust(p, 0.6)      # a ceiling goes on trickling for a moment
		_report_impact(p, surf, by)
		if not c is RigidBody3D and (surf == &"glass" or (c is CollisionObject3D and (c as CollisionObject3D).collision_layer & Layers.GLASS)):
			var pane := _with_method(node, &"shatter")
			if pane: pane.call(&"shatter", p, dir, by)
			budget -= 0.03; energy *= 0.93; skip.append(rid); from = p + dir * 0.002
			if budget <= -0.05: return
			continue
		if c is RigidBody3D: _push(c, p, dir, damage)
		elif node and node.has_method(&"take_damage"): _strike(node, p, n, dir, damage, by, data)
		var cost_per_m: float = RESISTANCE.get(surf, 40.0); var reach := minf(budget / cost_per_m, 0.45)
		if reach < 0.002: return
		var out := _exit(space, c, p, dir, reach)
		if out.w <= 0.0: return
		var used := out.w * cost_per_m / maxf(data.penetration, 0.01); budget -= out.w * cost_per_m
		energy *= clampf(1.0 - 0.72 * used, 0.15, 0.95); travelled += out.w
		dir = (dir + Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 0.006 * used).normalized()      # it does not come out straight
		var q := Vector3(out.x, out.y, out.z); Fx.impact(q, dir, surf, node, energy * 0.7)
		from = q + dir * 0.002; skip.append(rid)

## Far side of a body: xyz position and w thickness, w = 0 when it is thicker than reach.
func _exit(space: PhysicsDirectSpaceState3D, target: Object, p: Vector3, dir: Vector3, reach: float) -> Vector4:
	var skip: Array[RID] = []
	_back.from = p + dir * reach; _back.to = p + dir * 0.0005; _back.collision_mask = Layers.BULLET & ~Layers.HITBOX
	for i in 4:
		_back.exclude = skip
		if not space.intersect_ray_into(_back, _b): return Vector4.ZERO
		if _b.get_collider() == target:
			var e := _b.get_position(); var d := p.distance_to(e)
			return Vector4(e.x, e.y, e.z, d) if d > 0.0005 else Vector4.ZERO
		skip.append(_b.get_collider_rid())
	return Vector4.ZERO

func _body(space: PhysicsDirectSpaceState3D, data: WeaponData, first: Hitbox, p: Vector3, n: Vector3, dir: Vector3, damage: float, by: Node, r: Report) -> void:
	var box := first
	if box.zone == &"arm":        # an arm in front of the chest slows a bullet, it does not stop it
		var skip: Array[RID] = [box.get_rid()]
		for i in 3:
			_back.from = p; _back.to = p + dir * 0.45; _back.exclude = skip; _back.collide_with_areas = true; _back.collision_mask = Layers.HITBOX
			var found := space.intersect_ray_into(_back, _b); _back.collide_with_areas = false
			if not found: break
			var other := _b.get_collider() as Hitbox
			if other == null or other.owner_body != box.owner_body: break
			if other.zone != &"arm": box = other; damage *= 0.82; break
			skip.append(other.get_rid())
	var who := box.owner_body; var was: bool = who != null and who.get(&"alive") == true; var fallen: bool = who != null and who.get(&"alive") == false
	var info := DamageInfo.new(); info.amount = damage; info.position = p; info.direction = dir; info.normal = n
	info.source = by; info.weapon_id = data.id; info.impulse = _impulse(damage)
	var surf: StringName = &"metal" if Surface.of(first) == &"metal" else (&"fabric" if first.zone == &"vest" else &"flesh")      # a training target is steel; a protective vest takes the round with a thud and no blood
	Fx.impact(p, n, surf, box, 1.0)
	if surf == &"flesh": Fx.blood(p, dir)
	box.hit(info); r.damage += info.amount
	if who and not r.victims.has(who): r.victims.append(who)
	if was and who.get(&"alive") == false: r.killed = true
	if not fallen and _rank(box.zone) > _rank(r.zone): r.zone = box.zone      # rounds into somebody who is dead already are no hits
	_report_impact(p, surf, by)

static func _rank(z: StringName) -> int: return [&"", &"leg", &"arm", &"vest", &"torso", &"head"].find(z)
static func _impulse(damage: float) -> float: return clampf(damage * 0.055, 0.4, 3.2)
func _push(c: RigidBody3D, p: Vector3, dir: Vector3, damage: float) -> void:
	if c.has_method(&"hit_by_bullet"): c.call(&"hit_by_bullet", p, dir, _impulse(damage)); return
	if not c.freeze: c.sleeping = false; c.apply_impulse(dir * _impulse(damage), p - c.global_position)
func _strike(node: Node3D, p: Vector3, n: Vector3, dir: Vector3, damage: float, by: Node, data: WeaponData) -> void:
	var info := DamageInfo.new(); info.amount = damage; info.position = p; info.direction = dir; info.normal = n; info.source = by; info.weapon_id = data.id; info.impulse = _impulse(damage)
	node.call(&"take_damage", info)
func _with_method(n: Node, method: StringName) -> Node:
	for i in 4:
		if n == null: return null
		if n.has_method(method): return n
		n = n.get_parent()
	return null
## One audible impact per cartridge tells the AI where rounds are landing.
func _report_impact(p: Vector3, surf: StringName, by: Node) -> void:
	if _noise_done: return
	_noise_done = true; Events.noise.emit(p, 6.0 if surf in [&"fabric", &"flesh", &"carpet", &"soil"] else 13.0, &"impact", by)
