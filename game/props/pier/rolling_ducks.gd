class_name PierRollingDucks
extends PierRollingGame
## The duck pond. Tin ducks go round a tub of water, each with a wire loop on its
## head and a number underneath. The hook hangs on a string, so it swings.

enum Phase { FISH, LIFT, SHOW, BACK }

const STRAIGHT := 0.45 # Half the length of the straight sides.
const MIDDLE := 0.425 # From the island's middle line to mid-channel.
const HALF := 0.225 # Half the channel's width.
const WATER := 0.62
const LOOP := 0.168 # Height of a duck's wire loop over the water.
const STRING := 0.36
const HIGH := 1.26 # Where the rod's tip is, up and down.
const LOW := 1.147
const REACH_NEAR := 0.05
const HAND := Vector3(0.42, 1.12, 1.02)
## What is painted under the ducks, which is what they pay.
const NUMBERS: Array[int] = [1, 1, 1, 2, 2, 2, 2, 3, 3, 5, 8, 12]
const HINT := "[Mouse]  Move the rod     Hold [Click] or [Space]  Lower the hook"

class Duck:
	var along := 0.0
	var side := 0.0
	var pace := 0.15
	var number := 1
	var away := false # Hooked.

var ducks: Array[Duck] = []
var phase := Phase.FISH
var aim := Vector2(0, 0.42)
var hook := Vector3.ZERO

var _flock: MultiMeshInstance3D
var _caught: MeshInstance3D
var _number: Label3D
var _rod: Node3D
var _tip_ring: MeshInstance3D
var _string: MeshInstance3D
var _barb: MeshInstance3D
var _water: ShaderMaterial
var _hook_speed := Vector3.ZERO
var _tip := Vector3(0, HIGH, 0.42)
var _held: Duck
var _from := Transform3D.IDENTITY
var _told := false
var _clock := 0.0
var _time := 0.0
var _splash := 9.0
var _near := false
var _lapping: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	var mesh := make_duck()
	_flock = PierRollingMold.crowd(mesh, NUMBERS.size())
	add_child(_flock)
	for i: int in NUMBERS.size():
		var duck := Duck.new()
		duck.along = _round() * i / NUMBERS.size()
		duck.side = randf_range(-0.6, 0.6)
		duck.pace = randf_range(0.12, 0.17)
		ducks.append(duck)
	_shuffle()
	_caught = part(mesh, Vector3.ZERO)
	_caught.hide()
	_number = words("1", 0.052, Vector3(0, -0.0132, 0), Color("a8382a"), "bold", _caught)
	_number.rotation = Vector3(PI / 2.0, 0, 0)
	_make_water()
	_make_rod()
	_lapping = loop("loop_pier_rolling_pond", Vector3(0, WATER, 0), -15.0, 9.0)
	open_desk("Hook a duck", Vector3(2.0, 0.8, 1.2), Vector3(0, 0.85, 0.05))
	desk.hint = HINT
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	# Ducks swim only while somebody could see them.
	var eyes := VisibleOnScreenNotifier3D.new()
	eyes.aabb = AABB(Vector3(-1.2, 0.4, -0.7), Vector3(2.4, 0.8, 1.4))
	add_child(eyes)
	eyes.screen_entered.connect(_wake)
	eyes.screen_exited.connect(_doze)
	_place_ducks()
	set_process(false)


func _wake() -> void:
	_near = true
	_lapping.play(randf() * 3.0)
	set_process(true)


func _doze() -> void:
	_near = false
	if not desk.in_use():
		_lapping.stop()
		set_process(false)


func _begin() -> void:
	look_from(Vector3(0, 1.62, 1.12), Vector3(0, 0.72, 0.1), 3.0, true)
	desk.field_of_view = 62.0
	phase = Phase.FISH
	hook = _tip - Vector3.UP * STRING
	_hook_speed = Vector3.ZERO
	for thing: Node3D in [_rod, _string, _barb]:
		thing.show()
	set_process(true)


## Leaving with a duck on the hook puts it back in the water.
func _stop() -> void:
	if _held != null:
		_let_go()
	for thing: Node3D in [_rod, _string, _barb]:
		thing.hide()
	if not _near:
		_doze()


func _on_pressed(event: InputEvent) -> void:
	_aim_at(aim + dots(event) * 0.0013)
	if phase == Phase.SHOW and _clock > 0.7 and is_press(event):
		_clock = 99.0


func _aim_at(at: Vector2) -> void:
	aim = Vector2(clampf(at.x, -1.05, 1.05), clampf(at.y, -0.62, 0.62))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_clock += delta
	if _splash < 4.0:
		_splash += delta
		var ring: Vector3 = _water.get_shader_parameter(&"splash")
		_water.set_shader_parameter(&"splash", Vector3(ring.x, ring.y, _splash))
	_swim(delta)
	if desk.in_use():
		_aim_at(aim + desk.stick() * 0.7 * delta)
		_fish(delta)
		move_camera(delta)
	_place_ducks()


func _swim(delta: float) -> void:
	for i: int in ducks.size():
		var duck := ducks[i]
		if duck.away:
			continue
		var ahead := ducks[(i + 1) % ducks.size()]
		var room := fposmod(ahead.along - duck.along, _round())
		var pace := duck.pace
		if room < 0.17 and not ahead.away: # Bumps the one in front along.
			pace *= clampf((room - 0.11) / 0.06, 0.0, 1.0)
			ahead.along += delta * 0.03
		duck.along = fposmod(duck.along + pace * delta, _round())
		duck.side = clampf(duck.side + sin(_time * 0.37 + i * 2.1) * 0.05 * delta, -0.62, 0.62)


func _fish(delta: float) -> void:
	var lowered := phase == Phase.FISH and is_firing()
	var goal := Vector3(aim.x, LOW if lowered else HIGH, aim.y)
	if phase == Phase.SHOW:
		goal = Vector3(aim.x * 0.5, HIGH + 0.12, aim.y)
	_tip = _tip.lerp(goal, 1.0 - exp(-7.0 * delta))
	# A weight on a string: it falls, and the string only pulls.
	var steps := 4
	for i: int in steps:
		var part_of := delta / steps
		_hook_speed += Vector3.DOWN * 9.8 * part_of
		_hook_speed *= 1.0 - 2.2 * part_of
		hook += _hook_speed * part_of
		var away := hook - _tip
		if away.length() > STRING:
			away = away.normalized()
			hook = _tip + away * STRING
			_hook_speed -= away * maxf(_hook_speed.dot(away), 0.0)
	match phase:
		Phase.FISH:
			if lowered:
				_try_to_hook()
		Phase.LIFT:
			_caught.position = hook - _caught.basis * Vector3(0, LOOP - 0.006, 0)
			_caught.rotation.y += delta * 1.5
			if _clock > 0.75:
				phase = Phase.SHOW
				_clock = 0.0
				_from = _caught.transform
				sound("pier_rolling_drip", hook, -10.0)
		Phase.SHOW:
			# Up before the eyes, bottom first.
			var eye := transform.affine_inverse() * desk.view.global_transform
			var face := Transform3D(eye.basis * Basis(Vector3.RIGHT, 0.12 - PI / 2.0), eye * Vector3(0, 0.0, -0.36))
			_caught.transform = _from.interpolate_with(face, smoothstep(0.0, 0.6, _clock))
			if _clock > 0.55 and not _told:
				_tell_number()
			if _clock > 2.6:
				_let_go()
	_place_rod()


func _try_to_hook() -> void:
	for duck: Duck in ducks:
		if duck.away:
			continue
		var top := _duck_place(ducks.find(duck)) * Vector3(0, LOOP, 0.028)
		if Vector2(top.x - hook.x, top.z - hook.z).length() < 0.033 and absf(top.y - hook.y) < REACH_NEAR:
			catch_duck(duck)
			return


func catch_duck(duck: Duck) -> void:
	_held = duck
	duck.away = true
	_caught.transform = _duck_place(ducks.find(duck))
	_caught.show()
	_number.text = str(duck.number)
	_ripple(_caught.position)
	sound("pier_rolling_hook", hook, -6.0)
	sound("pier_rolling_splash", hook, -9.0, 1.15)
	phase = Phase.LIFT
	_clock = 0.0
	_told = false


func _tell_number() -> void:
	_told = true
	sound("pier_rolling_duck", _caught.position, -6.0)
	pay_out("ducks", _held.number, _held.number)
	desk.say_hint("Number %d. Best so far is %d.     [Click]  Fish again     [Esc]  Leave" % [_held.number, best])
	if _held.number == 12:
		say("duck_twelve")


## The duck goes back in and every number moves to another duck.
func _let_go() -> void:
	_held.away = false
	_caught.hide()
	var at := _duck_place(ducks.find(_held)).origin
	_held = null
	_ripple(at)
	sound("pier_rolling_splash", at, -7.0)
	_shuffle()
	phase = Phase.FISH
	disarm()
	desk.say_hint(HINT)


func _shuffle() -> void:
	var numbers := NUMBERS.duplicate()
	numbers.shuffle()
	for i: int in ducks.size():
		ducks[i].number = numbers[i]


func _ripple(at: Vector3) -> void:
	_splash = 0.0
	_water.set_shader_parameter(&"splash", Vector3(at.x, at.z, 0.0))


## Length of the way round, in mid-channel.
static func _round() -> float:
	return STRAIGHT * 4.0 + TAU * MIDDLE


## A point on the way round, `out` meters from the island's middle line, and the
## way the water goes there.
static func _path(along: float, out: float) -> Transform3D:
	var bend := PI * MIDDLE
	along = fposmod(along, _round())
	var at := Vector3.ZERO
	var angle := 0.0 # Of the way outward from +Z.
	if along < STRAIGHT * 2.0:
		at = Vector3(-STRAIGHT + along, 0, 0)
	elif along < STRAIGHT * 2.0 + bend:
		at = Vector3(STRAIGHT, 0, 0)
		angle = (along - STRAIGHT * 2.0) / MIDDLE
	elif along < STRAIGHT * 4.0 + bend:
		at = Vector3(STRAIGHT - (along - STRAIGHT * 2.0 - bend), 0, 0)
		angle = PI
	else:
		at = Vector3(-STRAIGHT, 0, 0)
		angle = PI + (along - STRAIGHT * 4.0 - bend) / MIDDLE
	var basis := Basis(Vector3.UP, angle)
	return Transform3D(basis, at + basis.z * out)


func _duck_place(i: int) -> Transform3D:
	var duck := ducks[i]
	var place := _path(duck.along, MIDDLE + duck.side * (HALF - 0.075))
	place.origin.y = WATER + sin(_time * 1.9 + i * 1.7) * 0.005 - 0.004
	var sway := Vector3(sin(_time * 1.3 + i) * 0.05, PI / 2.0 + sin(_time * 0.5 + i * 2.3) * 0.35, sin(_time * 1.7 + i * 0.9) * 0.06)
	return Transform3D(place.basis * Basis.from_euler(sway), place.origin)


func _place_ducks() -> void:
	for i: int in ducks.size():
		var place := _duck_place(i)
		if ducks[i].away:
			place = place.scaled_local(Vector3.ONE * 0.001)
		_flock.multimesh.set_instance_transform(i, place)


func _place_rod() -> void:
	_stretch(_rod, HAND, _tip)
	_stretch(_string, _tip, hook + Vector3.UP * 0.02)
	_barb.position = hook


## Turns a part that is 1 long, lying along -Z, into one from here to there.
static func _stretch(thing: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var up := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.FORWARD
	thing.transform = Transform3D(Basis.looking_at(way, up) * Basis.from_scale(Vector3(1, 1, way.length())), from)


func _make_rod() -> void:
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0.011, 0), Vector2(0.012, 0.3), Vector2(0.006, 0.8), Vector2(0.004, 1.0)], Vector3.ZERO, "#9a7a4c r0.6", Vector3(-90, 0, 0), 8)
	for i: int in 5: # Bamboo.
		mold.ring(0.011 - 0.0015 * i, 0.002, Vector3(0, 0, -0.12 - i * 0.2), "#6d5434 r0.7", Vector3(90, 0, 0), 8)
	mold.lathe([Vector2(0.015, 0), Vector2(0.015, 0.16)], Vector3.ZERO, "#8f3d31 r0.9", Vector3(-90, 0, 0), 8)
	_rod = part(mold.mesh(), Vector3.ZERO)
	_string = part(PierRollingMold.new().rod(0.0016, 1.0, Vector3.ZERO, "#cfc6b0 r0.9", Vector3(-90, 0, 0), 5).mesh(), Vector3.ZERO)
	var bent: Array[Vector3] = [Vector3(0, 0.03, 0), Vector3(0, 0.006, 0)]
	for i: int in 8:
		var angle := PI * i / 7.0
		bent.append(Vector3(0, -0.012 * sin(angle), 0.012 - 0.012 * cos(angle)))
	bent.append(Vector3(0, 0.008, 0.025))
	_barb = part(PierRollingMold.new().tube(bent, 0.0026, "#b9b3a4 r0.35 m0.9").ball(Vector3.ONE * 0.016, Vector3(0, 0.034, 0), "#a8382a r0.4", Vector3.ZERO, 8).mesh(), Vector3.ZERO)
	for thing: Node3D in [_rod, _string, _barb]:
		thing.hide()


func _make_water() -> void:
	const AROUND := 72
	const ACROSS := 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in AROUND + 1:
		var along := _round() * i / AROUND
		for j: int in ACROSS + 1:
			var share := 2.0 * j / ACROSS - 1.0
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(along, share))
			tool.add_vertex(_path(minf(along, _round() - 0.0001), MIDDLE + share * HALF).origin)
	for i: int in AROUND:
		for j: int in ACROSS:
			var a := i * (ACROSS + 1) + j
			for corner: int in [0, ACROSS + 1, 1, 1, ACROSS + 1, ACROSS + 2]:
				tool.add_index(a + corner)
	_water = ShaderMaterial.new()
	_water.shader = preload("res://game/props/pier/rolling_water.gdshader")
	tool.set_material(_water)
	part(tool.commit(), Vector3(0, WATER, 0))


## A tin duck whose paint has seen many summers. It floats with its keel at 0.
static func make_duck() -> ArrayMesh:
	const YELLOW := "#c9a040 r0.45 m0.15"
	const DARKER := "#a87d2c r0.5 m0.15"
	var mold := PierRollingMold.new()
	mold.ball(Vector3(0.094, 0.07, 0.136), Vector3(0, 0.026, -0.004), YELLOW)
	mold.rod(0.032, 0.007, Vector3(0, -0.009, 0), "#d8cfb8 r0.6", Vector3.ZERO, 16) # Where the number is.
	mold.lathe([Vector2(0.026, 0), Vector2(0.016, 0.03), Vector2(0, 0.045)], Vector3(0, 0.036, -0.052), YELLOW, Vector3(-52, 0, 0), 10)
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.016, 0.044, 0.078), Vector3(0.044 * side, 0.034, -0.008), DARKER, Vector3(12, 0, -8 * side), 10)
		mold.ball(Vector3(0.012, 0.014, 0.01), Vector3(0.022 * side, 0.106, 0.05), "#e6ddc8 r0.4", Vector3.ZERO, 8)
		mold.ball(Vector3(0.007, 0.009, 0.007), Vector3(0.0248 * side, 0.106, 0.053), "#17120f r0.3", Vector3.ZERO, 6)
	mold.lathe([Vector2(0.03, 0), Vector2(0.022, 0.03), Vector2(0.02, 0.05)], Vector3(0, 0.046, 0.026), YELLOW, Vector3.ZERO, 12)
	mold.ball(Vector3(0.058, 0.056, 0.062), Vector3(0, 0.1, 0.03), YELLOW)
	mold.ball(Vector3(0.03, 0.009, 0.034), Vector3(0, 0.097, 0.066), "#b5622c r0.5", Vector3(-8, 0, 0), 10)
	mold.ball(Vector3(0.026, 0.007, 0.026), Vector3(0, 0.091, 0.062), "#9a4f22 r0.5", Vector3(6, 0, 0), 10)
	mold.ring(0.019, 0.0024, Vector3(0, 0.147, 0.028), "#8d8a80 r0.35 m0.9", Vector3(90, 0, 0), 14)
	return mold.mesh()
