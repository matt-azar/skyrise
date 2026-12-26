class_name PierPlayEel
extends Prop
## The electric eel: take a brass ring along a bent copper wire without letting the two touch.
## A touch gives a shock and throws the ring back to the last lamp it passed. The painted eel
## behind lies along the wire, and its head waits at the end.

const EYE := Vector3(0, 1.5, 1.12)
const FOCUS := Vector3(0, 1.4, 0.0)
const RING := 0.034
const WIRE := 0.0065
const CLEAR := RING - WIRE - 0.004 # How far from the ring's middle the wire may lie.
const MOUSE := 0.00065 # Meters for each dot.
const BY_KEYS := 0.13 # Meters a second.
const POINTS: Array[Vector3] = [
	Vector3(-0.83, 1.08, -0.05), Vector3(-0.8, 1.26, -0.05), Vector3(-0.72, 1.52, -0.05), Vector3(-0.56, 1.66, -0.05), Vector3(-0.42, 1.52, -0.05),
	Vector3(-0.38, 1.28, -0.05), Vector3(-0.26, 1.12, -0.05), Vector3(-0.08, 1.17, -0.05), Vector3(0.08, 1.36, -0.07), Vector3(0.16, 1.58, -0.082),
	Vector3(0.06, 1.74, -0.082), Vector3(-0.1, 1.68, -0.05), Vector3(-0.12, 1.5, 0), Vector3(0.03, 1.36, 0.03), Vector3(0.24, 1.26, 0),
	Vector3(0.38, 1.36, -0.04), Vector3(0.42, 1.58, -0.05), Vector3(0.54, 1.72, -0.05), Vector3(0.68, 1.62, -0.04), Vector3(0.7, 1.42, 0), Vector3(0.71, 1.25, 0.03),
]
const SAMPLES := 20 # For each piece of the wire.
const LAMPS: Array[float] = [0.19, 0.38, 0.57, 0.77]
const HOME := 0.02
const COPPER := "#b8683c r0.28 m0.85"
const BRASS := "#c8a35a r0.28 m0.85"
const DULL := "#4a3a24 r0.3"
const LIT := "#ffb04a r0.3 g3.0"
const GREEN := "#8dffb0 r0.3 g3.2"
const HINT := "[Mouse] or [W] [A] [S] [D]  Move the ring along the wire"
## Tickets by the number of shocks.
const PRIZES: Array[int] = [15, 10, 7, 5, 4]

## The fewest shocks on the way to the head, or -1.
var best := -1
var shocks := 0
## How far along the wire the ring is, from 0 to 1.
var along := HOME
var at := Vector2.ZERO # The ring's middle.
var is_done := false

var _station: PropStation
var _wire := PackedVector3Array()
var _ring: Node3D
var _lamps: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _passed := 0
var _back := 0.0 # Seconds of being thrown back.
var _from := HOME
var _time := 0.0
var _flash: OmniLight3D
var _hum: AudioStreamPlayer3D
var _sparks: PierThrowingGame.Bits
var _slate: Label3D
var _rest := 0.0
var _jolt := 0.0


func _ready() -> void:
	remember()
	for i: int in (POINTS.size() - 1) * SAMPLES + 1:
		var piece := mini(i / SAMPLES, POINTS.size() - 2)
		var t := (i - piece * SAMPLES) / float(SAMPLES)
		_wire.append(POINTS[piece].cubic_interpolate(POINTS[piece + 1], POINTS[maxi(piece - 1, 0)], POINTS[mini(piece + 2, POINTS.size() - 1)], t))
	_build_wire()
	_build_eel()
	_build_ring()
	_build_words()
	_flash = lamp(Vector3(0, 1.4, 0.3), Color("9fc4ff"), 0.0, 2.5)
	_hum = loop("loop_pier_wheel_clockwork", Vector3(0, 0.5, 0.15), -20.0, 6.0)
	_sparks = PierThrowingGame.Bits.new()
	add_child(_sparks)
	_station = station("Take the ring", HINT, Vector3(1.85, 0.95, 0.42), Vector3(0, 1.42, 0.02), EYE, FOCUS)
	_station.field_of_view = 66.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			move(Vector2(motion.screen_relative.x, -motion.screen_relative.y) * MOUSE * Settings.mouse_sensitivity))
	_go_home()
	_show_best()
	set_process(false)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", -1))
	_show_best()


# --- Building ---

func _build_wire() -> void:
	var art := BowlingAssembly.new()
	var path: Array[Vector3] = [Vector3(_wire[0].x, 0.95, _wire[0].z)]
	for i: int in range(0, _wire.size(), 3):
		path.append(_wire[i])
	art.tube(path, WIRE, COPPER, 10)
	# Rubber on the first of it, where the ring rests, and posts at both ends.
	var sleeve: Array[Vector3] = [Vector3(_wire[0].x, 0.97, _wire[0].z), _wire[0], _wire[int(_wire.size() * 0.012)]]
	art.tube(sleeve, 0.0095, "#17130f r0.7", 10)
	art.lathe([Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0.02, 0.02), Vector2(0.018, 0.045), Vector2(0, 0.05)], Vector3(_wire[0].x, 0.95, _wire[0].z), BRASS, Vector3.ZERO, 20)
	part(art.build(), Vector3.ZERO)


## The eel's body is a painted band along the wire, cut from board, each part of it a little
## nearer than the last, so that it can cross itself.
func _build_eel() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.85
	tool.set_material(paint)
	const ACROSS: Array[float] = [-1.0, -0.72, -0.7, -0.15, 0.55, 0.58, 1.0]
	var colors: Array[Color] = [Color("c9a05a"), Color("c9a05a"), Color("6d7a4a"), Color("566844"), Color("35503f"), Color("22352f"), Color("22352f")]
	var last := _wire.size() - 1
	for i: int in _wire.size():
		var t := i / float(last)
		var way := (_wire[mini(i + 1, last)] - _wire[maxi(i - 1, 0)])
		var side := Vector3(-way.y, way.x, 0).normalized()
		var wide := 0.012 + 0.056 * smoothstep(0.0, 0.45, t) - 0.008 * smoothstep(0.85, 1.0, t)
		var depth := lerpf(-0.147, -0.112, t)
		for k: int in ACROSS.size():
			var out := ACROSS[k] * wide
			if k == ACROSS.size() - 1: # The fin along its back
				out += wide * (0.35 + 0.12 * sin(i * 0.9)) * smoothstep(0.1, 0.3, t) * smoothstep(1.0, 0.9, t)
			var bright := 1.0 + (0.14 if (i / 7 + k) % 3 == 0 else 0.0)
			tool.set_color(colors[k] * bright)
			tool.set_normal((Vector3.BACK + side * ACROSS[k] * 0.7).normalized())
			tool.add_vertex(Vector3(_wire[i].x, _wire[i].y, depth) + side * out)
	for i: int in last:
		for k: int in ACROSS.size() - 1:
			var a := i * ACROSS.size() + k
			var b := a + ACROSS.size()
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	part(tool.commit(), Vector3.ZERO)
	# The head is carved, and looks down at whoever plays.
	var end := _wire[last]
	var art := BowlingAssembly.new()
	var skin := "#566844 r0.6"
	art.ball(Vector3(0.15, 0.2, 0.1), Vector3(end.x, end.y - 0.02, -0.08), skin, Vector3.ZERO, 24)
	art.ball(Vector3(0.135, 0.13, 0.12), Vector3(end.x, end.y - 0.1, -0.06), "#6d7a4a r0.6", Vector3.ZERO, 24)
	art.ball(Vector3(0.12, 0.045, 0.09), Vector3(end.x, end.y - 0.128, -0.03), "#5a1d1a r0.7", Vector3(12, 0, 0), 20)
	art.ball(Vector3(0.115, 0.035, 0.1), Vector3(end.x, end.y - 0.158, -0.035), "#c9a05a r0.6", Vector3(16, 0, 0), 20)
	for side: float in [-1.0, 1.0]:
		art.ball(Vector3(0.05, 0.05, 0.03), Vector3(end.x + side * 0.042, end.y + 0.0, -0.035), "#e2d2aa r0.5", Vector3.ZERO, 16)
		for tooth: int in 3:
			art.lathe([Vector2(0.006, 0), Vector2(0.0, 0.018)], Vector3(end.x + side * (0.012 + tooth * 0.015), end.y - 0.121 + tooth * 0.002, 0.004 - tooth * 0.006), "#e2d2aa r0.5", Vector3(180, 0, 0), 6)
		var fin := PackedVector2Array([Vector2(0, 0.03), Vector2(0, -0.03), Vector2(side * 0.09, -0.05), Vector2(side * 0.07, -0.01), Vector2(side * 0.095, 0.03)] if side < 0.0 else [Vector2(0, -0.03), Vector2(0, 0.03), Vector2(0.095, 0.03), Vector2(0.07, -0.01), Vector2(0.09, -0.05)])
		art.prism(fin, 0.012, Vector3(end.x + side * 0.06, end.y - 0.03, -0.1), "#22352f r0.7")
		var eye := ball(0.014, Vector3(end.x + side * 0.042, end.y + 0.0, -0.022), "#17130f r0.3")
		_eyes.append(eye)
	art.lathe([Vector2(0.018, 0), Vector2(0.02, 0.012), Vector2(0.012, 0.024), Vector2(0, 0.027)], end + Vector3(0, -0.014, 0), BRASS, Vector3.ZERO, 16) # What the ring has to touch
	art.tube([end, Vector3(end.x, end.y - 0.02, 0.0), Vector3(end.x, end.y - 0.05, -0.05)], WIRE, COPPER, 8)
	part(art.build(), Vector3.ZERO)
	for share: float in LAMPS:
		var i := int(share * last)
		var way := (_wire[i + 1] - _wire[i - 1])
		var out := Vector3(-way.y, way.x, 0).normalized() * 0.105
		var cup := lathe([Vector2(0.024, 0), Vector2(0.024, 0.012), Vector2(0.014, 0.018)], Vector3(_wire[i].x + out.x, _wire[i].y + out.y, -0.152), BRASS)
		cup.rotation.x = PI / 2.0
		_lamps.append(ball(0.017, Vector3(_wire[i].x + out.x, _wire[i].y + out.y, -0.125), DULL))


func _build_ring() -> void:
	_ring = pivot(Vector3.ZERO)
	var hoop: Array[Vector3] = []
	for i: int in 25:
		hoop.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * RING)
	var art := BowlingAssembly.new()
	art.tube(hoop, 0.004, BRASS, 8)
	part(art.build(), Vector3.ZERO, _ring).name = "Hoop"
	var arm := BowlingAssembly.new()
	arm.tube([Vector3(0, -0.026, 0.024), Vector3(0, -0.045, 0.05), Vector3(0, -0.07, 0.09)], 0.004, BRASS, 8)
	arm.lathe([Vector2(0, 0), Vector2(0.012, 0.004), Vector2(0.015, 0.05), Vector2(0.011, 0.09), Vector2(0.013, 0.105), Vector2(0, 0.11)], Vector3(0, -0.106, 0.142), "#7a3a2a r0.4", Vector3(55 - 90 + 180, 0, 0), 16)
	arm.tube([Vector3(0, -0.14, 0.19), Vector3(0.02, -0.26, 0.2), Vector3(0.05, -0.42, 0.1)], 0.004, "#2a2420 r0.9", 6)
	part(arm.build(), Vector3.ZERO, _ring).name = "Arm"


func _build_words() -> void:
	var art := BowlingAssembly.new()
	art.text("THE ELECTRIC EEL", 0.085, Vector3(0, 0.255, 0.184), "#e2d2aa r0.7", "deco")
	art.text("TAKE THE RING TO HIS HEAD", 0.034, Vector3(0, 0.185, 0.184), "#e2d2aa r0.7", "sign")
	part(art.build(), Vector3.ZERO)
	var card := pivot(Vector3(0.66, 0.55, 0.186))
	card.rotation.z = -0.03
	rounded(Vector3(0.36, 0.2, 0.006), 0.003, Vector3.ZERO, "#cdbd96 r0.95", card)
	words("FEWEST SHOCKS", 0.034, Vector3(0, 0.055, 0.0045), Color("2a1c12"), "sign_light", card)
	_slate = words("-", 0.1, Vector3(0, -0.03, 0.0045), Color("a8503f"), "hand", card)
	var other := pivot(Vector3(-0.66, 0.55, 0.186))
	other.rotation.z = 0.02
	rounded(Vector3(0.36, 0.2, 0.006), 0.003, Vector3.ZERO, "#cdbd96 r0.95", other)
	words("DO NOT TOUCH\nTHE WIRE", 0.042, Vector3(0, 0.0, 0.0045), Color("2a3752"), "sign_light", other)


# --- Playing ---

func _begin() -> void:
	_go_home()
	_hum.play()
	_time = 0.0
	set_process(true)
	sound("pier_story_switch", Vector3(0, 0.6, 0.2), -8.0)
	_say()


func _end() -> void:
	_hum.stop()
	_go_home()
	_station.view.transform = Transform3D(Basis.looking_at(FOCUS - EYE), EYE - _station.position)


func _go_home() -> void:
	shocks = 0
	along = HOME
	is_done = false
	_passed = 0
	_back = 0.0
	at = _flat(HOME)
	for one: MeshInstance3D in _lamps + _eyes:
		one.material_override = null
	_place_ring()


func _spot(share: float) -> Vector3:
	var place := clampf(share, 0.0, 1.0) * (_wire.size() - 1)
	var i := mini(int(place), _wire.size() - 2)
	return _wire[i].lerp(_wire[i + 1], place - i)


func _flat(share: float) -> Vector2:
	var spot := _spot(share)
	return Vector2(spot.x, spot.y)


## Moves the ring by this much. It can't leave the wire, and it can touch it on the way.
func move(by: Vector2) -> void:
	if is_done or _back > 0.0 or not _station.in_use():
		return
	var steps := clampi(ceili(by.length() / 0.004), 1, 40)
	for i: int in steps:
		at += by / steps
		_follow()
		var off := at - _flat(along)
		if off.length() > CLEAR and along > HOME + 0.004:
			_shock(off)
			return
		at = _flat(along) + off.limit_length(CLEAR)
		_pass_lamps()
		if along >= 0.995:
			_finish()
			return


## Finds the part of the wire inside the ring, near where it was.
func _follow() -> void:
	var one := 1.0 / (_wire.size() - 1)
	var from := along
	var nearest := INF
	for i: int in range(-10, 11):
		var share := clampf(from + i * one * 0.5, HOME, 1.0)
		var away := at.distance_squared_to(_flat(share))
		if away < nearest:
			nearest = away
			along = share


func _pass_lamps() -> void:
	while _passed < LAMPS.size() and along > LAMPS[_passed]:
		_lamps[_passed].material_override = Blocks.material(LIT)
		sound("pier_story_lamp_step", _lamps[_passed].position, -8.0, 0.9 + _passed * 0.12)
		_passed += 1


func _shock(off: Vector2) -> void:
	shocks += 1
	_from = along
	_back = 0.75
	_jolt = 1.0
	var spot := _spot(along) + Vector3(off.x, off.y, 0).normalized() * WIRE
	_sparks.burst(spot, Color("cfe4ff"), 0.8)
	_flash.position = spot + Vector3(0, 0, 0.08)
	_flash.light_energy = 3.0
	sound("pier_bumpers_spark", spot, 0.0)
	sound("pier_rolling_buzzer", spot, -12.0, 1.5)
	_say()


func _finish() -> void:
	is_done = true
	_rest = 2.6
	along = 1.0
	at = _flat(1.0)
	for eye: MeshInstance3D in _eyes:
		eye.material_override = Blocks.material(GREEN)
	_flash.position = _wire[-1] + Vector3(0, 0, 0.15)
	_flash.light_energy = 1.5
	sound("pier_rolling_chime", _wire[-1], 0.0)
	var record := best < 0 or shocks < best
	if record:
		best = shocks
		_show_best()
	_station.say_hint("%d shock%s%s" % [shocks, "" if shocks == 1 else "s", ". That is the best yet." if record else "      Best  %d" % best])
	Pier.pay(self, "eel", PRIZES[mini(shocks, PRIZES.size() - 1)])
	fact("pier_eel")


func _say() -> void:
	_station.say_hint(HINT + "      Shocks  %d" % shocks + ("      Best  %d" % best if best >= 0 else ""))


func _show_best() -> void:
	_slate.text = str(best) if best >= 0 else "-"


func _process(delta: float) -> void:
	_time += delta
	_sparks.tick(delta)
	_flash.light_energy = move_toward(_flash.light_energy, 0.9 if is_done else 0.0, delta * 9.0)
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	if _back > 0.0:
		_back = maxf(_back - delta, 0.0)
		var goal := LAMPS[_passed - 1] + 0.004 if _passed > 0 else HOME
		along = lerpf(goal, _from, smoothstep(0.05, 0.6, _back))
		at = _flat(along)
	elif is_done:
		_rest -= delta
		if _rest <= 0.0:
			_go_home()
			_say()
	elif _station.in_use():
		var stick := _station.stick()
		var by := Vector2(stick.x, -stick.y) * BY_KEYS * delta
		# The nearer his head, the more the current shakes the hand.
		var shake := 0.012 * smoothstep(0.3, 1.0, along) * delta
		by += Vector2(sin(_time * 7.3), cos(_time * 5.9)) * shake
		if by != Vector2.ZERO:
			move(by)
	elif _flash.light_energy <= 0.0 and not _sparks.visible:
		set_process(false)
	_place_ring()
	if _station.in_use():
		var look := FOCUS + Vector3(at.x * 0.12, (at.y - 1.4) * 0.2, 0)
		var jump := Vector3(sin(_time * 71.0), cos(_time * 83.0), 0) * 0.02 * _jolt
		_station.aim(global_transform * Transform3D(Basis.looking_at(look + jump - EYE), EYE + Vector3(at.x * 0.1, 0, 0)))


## The hoop stands square to the wire, and its handle always hangs toward the player.
func _place_ring() -> void:
	var spot := _spot(along)
	_ring.position = Vector3(at.x, at.y, spot.z)
	var way := (_spot(along + 0.004) - _spot(along - 0.004)).normalized()
	var right := way.cross(Vector3.BACK)
	right = right.normalized() if right.length_squared() > 0.001 else Vector3.RIGHT
	(_ring.get_node(^"Hoop") as Node3D).basis = Basis(right, way, right.cross(way))
	var arm := _ring.get_node(^"Arm") as Node3D
	# It holds the hoop's near edge.
	var near := right.cross(way) * RING
	if near.z < 0.0:
		near = -near
	arm.position = near - Vector3(0, -0.026, 0.024)
	arm.rotation.z = lerpf(arm.rotation.z, -at.x * 0.35, 0.2)


## For pictures: partway along, with two lamps lit.
func show_off() -> void:
	along = 0.5
	at = _flat(along)
	_pass_lamps()
	_place_ring()
