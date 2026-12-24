class_name WellGiant
extends MeshInstance3D
## What lives under the Well. Only ever seen in parts, because the lamp reaches
## a few meters and it is thirty-four long. It passes. It never comes closer.

signal gone

const LENGTH := 34.0
const EYE_BACK := 2.7
const SPEED := 1.75
## How far off its path starts and ends, out of the lamp's reach.
const FAR := 21.0

var passing := false
## The middle of its path, the way it goes there, and how the path bends. From
## the Well's axis at level 4.
const PASSES: Array[Dictionary] = [
	{"at": Vector3(0, -39.6, -5.3), "yaw": -90.0, "turn": -0.02, "eye": true}, # Left to right, ahead.
	{"at": Vector3(0, -38.9, -5.0), "yaw": 90.0, "turn": 0.03, "eye": true}, # Right to left.
	{"at": Vector3(-5.0, -39.8, -1.5), "yaw": -20.0, "turn": 0.07, "eye": false}, # Out of the dark and round.
	{"at": Vector3(0.6, -46.4, -1.5), "yaw": 12.0, "turn": 0.0, "eye": false}, # Underneath, going away.
	{"at": Vector3(5.6, -41.0, -3.0), "yaw": 35.0, "turn": -0.05, "eye": true}, # Low, past the right-hand glass.
]

var _look: ShaderMaterial
var _head := 0.0
var _beat := 0.0
var _shows_eye := false
var _last := -1
var _tween: Tween


func _init(material: ShaderMaterial) -> void:
	_look = material
	name = "Giant"
	mesh = _build(material)
	custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()
	set_process(false)


## Sends it by, in a way that differs from the last time.
func pass_by(which := -1) -> void:
	if passing:
		return
	if which < 0:
		which = randi() % PASSES.size()
		if which == _last:
			which = (which + 1 + randi() % (PASSES.size() - 1)) % PASSES.size()
	_last = which
	var way := PASSES[which]
	position = (way.at as Vector3) + Vector3(0, randf_range(-0.5, 0.4), 0)
	rotation = Vector3(0, deg_to_rad(float(way.yaw) + randf_range(-8.0, 8.0)), 0)
	scale = Vector3.ONE
	_look.set_shader_parameter(&"turn", way.turn)
	_look.set_shader_parameter(&"fullness", 1.0)
	_shows_eye = way.eye and randf() < 0.8
	_head = -FAR
	passing = true
	show()
	set_process(true)


## It comes up the shaft, fills it, waits, and sinks again.
func fill_shaft() -> void:
	if passing:
		return
	passing = true
	position = Vector3.ZERO
	rotation = Vector3(PI / 2.0, randf_range(-0.6, 0.6), 0)
	scale = Vector3.ONE * 0.86
	_look.set_shader_parameter(&"turn", 0.0)
	_look.set_shader_parameter(&"fullness", 0.4)
	_look.set_shader_parameter(&"catch_light", 0.0)
	_place(-14.0)
	show()
	_tween = create_tween()
	_tween.tween_method(_place, -14.0, 3.0, 24.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_place, 3.0, 2.8, 9.0)
	_tween.tween_method(_place, 2.8, -16.0, 24.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_end)


## 0 to 1: how much of the shaft it fills, for the light in the windows.
func shade() -> float:
	return smoothstep(-3.0, 2.5, _head) if passing and rotation.x > 1.0 else 0.0


## 0 to 1: how near its middle is to the bell, for the push of water.
func wake() -> float:
	return exp(-pow((_head - 9.0) / 11.0, 2.0)) if passing else 0.0


func stop() -> void:
	if _tween != null:
		_tween.kill()
	_end()


## Holds it still at one moment of a pass, for pictures.
func pose(which: int, head: float) -> void:
	pass_by(which)
	_head = head
	_shows_eye = true
	_process(0.0)
	set_process(false)


func _process(delta: float) -> void:
	_beat += delta * 0.55
	_place(_head + delta * SPEED)
	if _head > FAR + LENGTH:
		_end()


func _place(head: float) -> void:
	_head = head
	_look.set_shader_parameter(&"head", _head)
	_look.set_shader_parameter(&"beat", _beat)
	if _shows_eye:
		var near := (_head - EYE_BACK + 0.2) / 1.1
		_look.set_shader_parameter(&"catch_light", exp(-near * near))


func _end() -> void:
	if not passing:
		return
	passing = false
	_shows_eye = false
	hide()
	set_process(false)
	gone.emit()


# --- Its shape ---

## Half its width and half its height, this far behind the nose.
static func girth(back: float) -> Vector2:
	var t := back / LENGTH
	var blunt := sqrt(clampf(1.0 - pow(1.0 - minf(back / 4.2, 1.0), 2.4), 0.0, 1.0))
	var body := lerpf(1.0, 1.12, smoothstep(0.08, 0.28, t))
	var tail := pow(1.0 - smoothstep(0.3, 1.0, t), 1.15) * 0.955 + 0.045
	var round_part := 2.05 * blunt * body * tail
	return Vector2(round_part * lerpf(0.86, 0.5, smoothstep(0.35, 1.0, t)), round_part * lerpf(1.0, 1.15, smoothstep(0.4, 1.0, t)))


static func _skin(back: float, angle: float) -> Vector3:
	var size := girth(back)
	var jaw := 1.0 + 0.1 * exp(-pow((angle + 0.9) * 2.6, 2.0)) * smoothstep(5.0, 1.0, back)
	return Vector3(cos(angle) * size.x, sin(angle) * size.y * (0.92 if sin(angle) > 0.0 else 1.0), back) * Vector3(jaw, jaw, 1.0)


static func _build(material: ShaderMaterial) -> ArrayMesh:
	const RINGS := 88
	const SIDES := 26
	var kit := WellKit.new()
	for i: int in RINGS + 1:
		var back := LENGTH * pow(float(i) / RINGS, 1.35)
		for j: int in SIDES:
			var angle := TAU * j / SIDES
			var along := _skin(back + 0.05, angle) - _skin(maxf(back - 0.05, 0.0), angle)
			var around := _skin(back, angle + 0.05) - _skin(back, angle - 0.05)
			var normal := around.cross(along).normalized()
			if normal == Vector3.ZERO:
				normal = Vector3.FORWARD
			# The mouth is a long dark line, nearly shut.
			var shade := 1.0
			var side_angle := asin(clampf(sin(angle), -1.0, 1.0))
			if back < 4.4 and back > 0.05:
				shade = 1.0 - 0.75 * exp(-pow((side_angle + 0.42 - back * 0.05) * 9.0, 2.0))
			kit.add_corner(_skin(back, angle), normal, Color(shade, 1, 1, 1))
	for i: int in RINGS:
		for j: int in SIDES:
			var a := i * SIDES + j
			var b := i * SIDES + (j + 1) % SIDES
			kit.add_triangle(a, b, a + SIDES)
			kit.add_triangle(b, b + SIDES, a + SIDES)
	_fin(kit, 13.0, 33.4, 1.0, 60, 0.75)
	_fin(kit, 20.0, 33.6, -1.0, 40, 0.55)
	for side: float in [-1.0, 1.0]:
		_flipper(kit, side)
		_eye(kit, side)
	return kit.mesh(material)


## A low ribbon along its back or belly.
static func _fin(kit: WellKit, from: float, to: float, up: float, steps: int, tall: float) -> void:
	var before := -1
	for i: int in steps + 1:
		var t := float(i) / steps
		var back := lerpf(from, to, t)
		var root := girth(back).y * 0.94 * up * (0.92 if up > 0.0 else 1.0)
		var tip := root + up * tall * sin(PI * pow(t, 0.8)) * (0.85 + 0.15 * sin(i * 2.1)) + up * 0.1
		var a := kit.add_corner(Vector3(0, root, back), Vector3(1, 0.3 * up, 0).normalized(), Color(0.85, 1, 1, 1))
		var b := kit.add_corner(Vector3(0, tip, back + 0.5), Vector3(1, 0, 0), Color(0.5, 1, 1, 1))
		if before >= 0:
			kit.add_triangle(before, before + 1, a)
			kit.add_triangle(before + 1, b, a)
		before = a


static func _flipper(kit: WellKit, side: float) -> void:
	const STEPS := 10
	var before := -1
	for i: int in STEPS + 1:
		var t := float(i) / STEPS
		var out := girth(6.6).x * 0.85 + 3.4 * t
		var wide := 1.15 * (1.0 - t * 0.8) * (0.35 if i == STEPS else 1.0)
		var drop := -1.05 - 1.5 * t * t
		var a := kit.add_corner(Vector3(side * out, drop, 6.2 + 2.3 * t - wide * 0.5), Vector3(side * 0.3, 0.95, -0.2).normalized(), Color(0.95, 1, 1, 1))
		var b := kit.add_corner(Vector3(side * out, drop + 0.1, 6.2 + 2.3 * t + wide * 0.5), Vector3(side * 0.3, 0.95, 0.2).normalized(), Color(0.7, 1, 1, 1))
		if before >= 0:
			kit.add_triangle(before, before + 1, a)
			kit.add_triangle(before + 1, b, a)
		before = a


## A dome with a lid, the size of a dinner plate.
static func _eye(kit: WellKit, side: float) -> void:
	const RADIUS := 0.17
	const RINGS := 6
	const SIDES := 18
	var angle := 0.1 if side > 0.0 else PI - 0.1
	var at := _skin(EYE_BACK, angle)
	var out := Vector3(side, 0.08, -0.42).normalized()
	var place := WellKit.facing(out, at - out * 0.03)
	var first := -1
	for i: int in RINGS + 1:
		var r := float(i) / RINGS
		for j: int in SIDES:
			var turn := TAU * j / SIDES
			var lift := sqrt(maxf(1.0 - r * r * 0.8, 0.0)) * 0.11
			var point := Vector3(sin(turn) * r, 0, cos(turn) * r) * RADIUS + Vector3.UP * lift
			var normal := Vector3(sin(turn) * r, 0.75, cos(turn) * r).normalized()
			var id := kit.add_corner(place * point, place.basis * normal, Color(r, float(j) / SIDES, 0, 0))
			if first < 0:
				first = id
	for i: int in RINGS:
		for j: int in SIDES:
			var a := first + i * SIDES + j
			var b := first + i * SIDES + (j + 1) % SIDES
			kit.add_triangle(a, a + SIDES, b)
			kit.add_triangle(b, a + SIDES, b + SIDES)
	# Heavy skin around it.
	var lid: Array[Vector2] = [Vector2(RADIUS * 1.75, -0.1), Vector2(RADIUS * 1.3, 0.07), Vector2(RADIUS * 1.02, 0.085), Vector2(RADIUS * 0.9, 0.02)]
	kit.lathe(lid, place, Color(0.75, 1, 1), 1.0, 18)
