extends QABot
## The player of the recordings: walks a chosen way through a building with calm eyes, stops where the view is good and fights whoever
## he meets. It is the plain bot in everything else; only where he goes, where he looks and how fast is decided here.
## A step is [place, what he looks at from there or INF for the way ahead, seconds he stays].
const PACE := 0.60                    ## share of walking speed
const FROM := {&"level38": [Vector3(24.0, 0, 13.2), 180.0], &"residence": [Vector3(1.4, -0.05, -1.6), -163.0]}      ## where the film begins, and the yaw in degrees
const WAYS := {
	&"level38": [
		[Vector3(24.0, 0, 18.0), Vector3(24.0, 1.7, 36.0), 1.6],                  # lift lobby: the desk as a silhouette, the city behind
		[Vector3(22.6, 0, 26.6), Vector3(14.0, 1.6, 33.0), 1.4],
		[Vector3(19.2, 0, 32.6), Vector3(6.0, 1.9, 35.5), 2.2],                   # reception, into the sun
		[Vector3(16.4, 0, 27.4), Vector3(9.0, 1.5, 25.0), 0.8],
		[Vector3(13.6, 0, 22.2), Vector3(3.0, 1.5, 11.0), 2.0],                   # the open office, whole depth
		[Vector3(9.6, 0, 19.4), Vector3(0.5, 1.7, 21.0), 1.2],
		[Vector3(4.2, 0, 12.6), Vector3(14.5, 1.4, 20.5), 2.2],                   # back, with the sun on the faces
		[Vector3(8.4, 0, 8.6), Vector3(22.0, 1.5, 7.9), 1.5],
		[Vector3(17.6, 0, 7.9), Vector3(30.0, 1.5, 7.9), 1.0],
		[Vector3(24.0, 0, 7.9), Vector3(24.0, 1.5, 24.0), 2.0]],                  # the axis, back to where he came from
	&"residence": [
		[Vector3(1.7, 0, 1.4), Vector3(10.0, 1.6, 6.2), 2.0],                     # the light under the porch, across the black water
		[Vector3(9.2, 0, 6.2), Vector3(13.0, 1.5, 6.2), 0.4],
		[Vector3(12.6, 0, 6.6), Vector3(17.0, 1.6, 12.5), 2.2],                   # hall: the tree behind two layers of glass
		[Vector3(20.1, 0, 7.2), Vector3(12.0, 1.4, 12.5), 1.4],                   # the other side of the garden
		[Vector3(20.2, 0, 17.4), Vector3(27.0, 1.2, 19.6), 1.6],                  # kitchen, the refrigerator open
		[Vector3(15.6, 0, 20.9), Vector3(17.2, 1.3, 15.0), 1.8],                  # dinner for four, the garden behind
		[Vector3(10.6, 0, 19.4), Vector3(3.0, 2.6, 12.6), 2.2],                   # living room: hearth, stair, gallery
		[Vector3(5.6, 0, 20.6), Vector3(13.0, 1.6, 16.6), 1.6],
		[Vector3(3.2, 3.4, 12.75), Vector3(9.4, 0.9, 19.4), 3.6]]}                # from the gallery, over the whole room into the rain
var _way: Array
var _step := 0
var _stay := 0.0
var _turning := Vector2.ZERO
var _sway := 0.0
var _hold := 0.0

func _init() -> void:
	super(&"film"); hands.gain = 5.0; hands.max_speed = 2.8; reaction = 0.6; _way = WAYS.get(mission.config.map_id, [])
	if _way.is_empty(): return
	var from: Array = FROM[mission.config.map_id]; player.teleport(Transform3D(Basis.IDENTITY, NavigationServer3D.map_get_closest_point(nav, from[0]))); player.set_look(deg_to_rad(from[1]), 0.0); _stay = _way[0][2]

func finished() -> bool: return not _way.is_empty() and _step >= _way.size()

func _decide() -> void:
	_threat = null; _threat_walk = INF
	for f: Node3D in foes():
		var d := _walk_length(f.global_position)
		if d < _threat_walk: _threat_walk = d; _threat = f
	_consider_lean(); doing = "walk"
	if _recovering(): doing = "heal"; legs.stop()
	elif _step < _way.size(): legs.go(_way[_step][0])
	else: legs.stop()

func _pace() -> int: return 0 if _lean != 0.0 and _seen.is_empty() or hands.busy() and _threat_walk < 9.0 else 1

## Somebody is coming: the sights stay on the corner where he must appear, but nobody waits for ever.
func _ambush(delta: float) -> bool:
	var coming := super(delta) and _threat_walk < 10.0 and _hold < 5.0
	_hold = _hold + delta if coming else maxf(_hold - delta * 0.4, 0.0); return coming

func poll(delta: float) -> PlayerCommand:
	var c := super(delta); _sway += delta
	if _seen.is_empty() and legs.door == null and not c.aim: c.move *= PACE; c.sprint = false
	return c

func _use_or_look(delta: float) -> void:
	cmd.lean = _lean
	if _threat and _threat_walk < 10.0 and (_hold > 0.1 or (_threat as Enemy).state == &"engaging"): hands.look_at(_corner_or(_threat), delta, 0.8); cmd.aim = true; _turning = Vector2.ZERO; return
	if _step >= _way.size(): return
	var s: Array = _way[_step]; var near := legs.arrived or Vector2(s[0].x - feet().x, s[0].z - feet().z).length() < 0.45 and absf(s[0].y - feet().y) < 1.2; var view: Vector3 = s[1]
	if near:
		_stay -= delta
		if _stay <= 0.0: _step += 1; _think = 0.0; _stay = _way[_step][2] if _step < _way.size() else 0.0
	_glance(view if near or legs.remaining < 2.2 else legs.outlook(4.5), delta)

## Eyes of somebody who is not in a hurry: they start and stop softly.
func _glance(at: Vector3, delta: float) -> void:
	var to := at - eye(); if to.length_squared() < 0.04: return
	var want := QAHands.angles(to.normalized()); var have := QAHands.angles(player.aim_direction())
	var e := Vector2(wrapf(want.x - have.x, -PI, PI), want.y - have.y) + Vector2(sin(_sway * 0.7), sin(_sway * 1.1 + 1.0)) * 0.006; hands.error_deg = rad_to_deg(e.length())
	_turning = _turning.move_toward((e * 1.9).limit_length(1.25), 2.4 * delta); cmd.look = Vector2(-_turning.x * delta, _turning.y * delta)
