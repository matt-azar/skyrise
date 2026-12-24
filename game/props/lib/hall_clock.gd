class_name LibHallClock
extends Prop
## The great clock on the gallery's edge. The library may never close, so the clock may
## never strike twelve. Wound, it goes from five to midnight as far as half a minute to,
## and waits there. When nobody looks, it is five to again.

const FIRST := -5.0 ## Minutes to midnight.
const LAST := -0.5
const PACE := 1.0 / 24.0 ## Of its minutes in one of ours, to be watched going.
const MIDDLE := Vector3(0, 0.6, 0)
const HEARD := 16.0

var minute := FIRST
var going := false

var _hands: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _crank: Node3D
var _beat: Timer
var _beats := 0


func _ready() -> void:
	remember()
	var black := "#1b1a19 r0.5"
	for i: int in 2:
		var long := 0.33 if i == 0 else 0.49
		var hand := pivot(MIDDLE + Vector3(0, 0, 0.13 + i * 0.008))
		var shape := PackedVector2Array([Vector2(-0.012, -0.1), Vector2(0.012, -0.1), Vector2(0.02 - i * 0.006, long * 0.6), Vector2(0.034 - i * 0.012, long * 0.72), Vector2(0, long), Vector2(-0.034 + i * 0.012, long * 0.72), Vector2(-0.02 + i * 0.006, long * 0.6)])
		part(Shapes.prism(shape, 0.004, Blocks.material(black)), Vector3.ZERO, hand)
		_hands.append(hand)
	cylinder(0.03, 0.03, MIDDLE + Vector3(0, 0, 0.14), "#c39a4a r0.35 m0.85").rotation.x = PI / 2.0
	const NUMERALS: Array[String] = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i: int in 12:
		var turn := TAU * i / 12.0
		var numeral := words(NUMERALS[i], 0.13, MIDDLE + Vector3(sin(turn) * 0.43, cos(turn) * 0.43, 0.1235), Color("1b1a19"), "serif_bold")
		numeral.rotation.z = -turn
		numeral.visibility_range_end = 30.0
	words("OPEN TO WHOEVER IS AWAKE", 0.085, Vector3(0, -0.2, 0.167), Color("d8b15a"), "serif_bold")
	# The works, for whoever is on the gallery
	for one: Array in [[Vector3(-0.2, 0.68, -0.09), 0.2, 30, "#b08c46 r0.35 m0.85"], [Vector3(0.105, 0.8, -0.09), 0.12, 18, "#c9a050 r0.35 m0.85"], [Vector3(0.18, 0.46, -0.09), 0.23, 34, "#a07c3a r0.35 m0.85"], [Vector3(-0.21, 0.35, -0.09), 0.1, 15, "#c9a050 r0.35 m0.85"], [Vector3(0.0, 0.6, -0.125), 0.075, 12, "#8f9296 r0.3 m0.9"]]:
		var wheel := pivot(one[0])
		part(_wheel(one[1], one[2], one[3]), Vector3.ZERO, wheel)
		_wheels.append(wheel)
	_crank = pivot(Vector3(0.18, 0.46, -0.12))
	part(Ironwork.join([
		[Ironwork.rod(Vector3.ZERO, Vector3(0, 0, -0.07), 0.014, "#8f9296 r0.3 m0.9"), Vector3.ZERO],
		[Ironwork.box(Vector3(0.028, 0.17, 0.014), 0.0, "#8f9296 r0.3 m0.9"), Vector3(0, 0.07, -0.07)],
		[Ironwork.rod(Vector3(0, 0.14, -0.07), Vector3(0, 0.14, -0.15), 0.017, "#5a3a22 r0.6"), Vector3.ZERO],
	] as Array[Array]), Vector3.ZERO, _crank)
	handle("Wind the clock", Vector3(1.2, 1.1, 0.2), Vector3(0, 0.58, -0.2), func(_player: Player) -> void: wind())
	_beat = Timer.new()
	_beat.wait_time = 1.0
	_beat.timeout.connect(_tick)
	add_child(_beat)
	_set_hands()


## A toothed wheel with spokes, facing -Z and +Z.
func _wheel(radius: float, teeth: int, paint: String) -> ArrayMesh:
	var pieces: Array[Array] = [[Ironwork.box(Vector3(radius * 1.8, radius * 0.16, 0.012), 0.0, paint), Vector3.ZERO], [Ironwork.box(Vector3(radius * 0.16, radius * 1.8, 0.012), 0.0, paint), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, 0, -0.016), Vector3(0, 0, 0.03), radius * 0.17, paint), Vector3.ZERO]]
	var step := TAU / teeth
	for i: int in teeth:
		var turn := Basis(Vector3.BACK, i * step)
		pieces.append([Ironwork.box(Vector3(radius * 0.16, radius * step * 1.04, 0.016), 0.0, paint), Transform3D(turn, turn * Vector3(radius * 0.92, 0, 0))])
		pieces.append([Ironwork.box(Vector3(radius * 0.1, radius * step * 0.45, 0.016), 0.0, paint), Transform3D(turn, turn * Vector3(radius * 1.03, 0, 0))])
	return Ironwork.join(pieces)


func wind() -> void:
	sound("lib_hall_clock_wind", _crank.position, -5.0)
	create_tween().tween_property(_crank, "rotation:z", TAU * 3.0, 2.0).as_relative().set_trans(Tween.TRANS_SINE)
	if going:
		Captions.say(self, "Fully wound.", 2.0)
		return
	going = true
	_beat.start()


## Five to midnight again, and stopped.
func fall_back() -> void:
	going = false
	minute = FIRST
	_beat.stop()
	_set_hands()


func _tick() -> void:
	_beats += 1
	var was := minute
	minute = minf(minute + _beat.wait_time * PACE, LAST)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var away := player.global_position.distance_to(global_position) if player != null else 99.0
	if away < HEARD:
		sound("lib_hall_clock_tick", MIDDLE, -15.0, 1.0 if _beats % 2 == 0 else 0.93)
	if minute == LAST and was < LAST:
		sound("lib_hall_clock_breath", MIDDLE, -4.0)
		if away < HEARD:
			Captions.say(self, "It gathers itself to strike, and thinks better of it.", 3.5)
	elif minute == LAST:
		var library := Lanthorn.of(self)
		if away > 25.0 or (library != null and not library.is_watched(to_global(MIDDLE + Vector3(0, 0, 0.2))) and _beats % 8 == 0):
			fall_back()
			return
	_set_hands()


func _set_hands() -> void:
	# At the last it trembles on the spot.
	var shown := minute + (0.03 if minute == LAST and _beats % 2 == 0 else 0.0)
	_hands[0].rotation.z = -TAU * (12.0 + shown / 60.0) / 12.0
	_hands[1].rotation.z = -TAU * shown / 60.0
	for i: int in _wheels.size():
		_wheels[i].rotation.z = _beats * (0.06 if i % 2 == 0 else -0.09)


func capture() -> Variant:
	return {"minute": minute, "going": going}


func restore(state: Variant) -> void:
	minute = clampf(float((state as Dictionary).get("minute", FIRST)), FIRST, LAST)
	going = bool((state as Dictionary).get("going", false))
	if going:
		_beat.start()
	_set_hands()
