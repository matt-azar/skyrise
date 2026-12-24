class_name RomeCapitolClock
extends Prop
## A water clock that strikes, though that has not been invented. It keeps whatever
## hour the player gives it. At noon the bird of night comes and sits on top.

const DIAL := Vector3(0, 1.84, 0.125)
const PERCH := Vector3(0, 2.57, 0.13)
const NUMERALS: Array[String] = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
const NOTICE := 0.6

var hour := 3
var has_owl := false

var _hand: Node3D
var _wheel: Node3D
var _owl: Node3D
var _neck: Node3D
var _voice: Voice
var _striking := 0
var _noticed := 0.0
var _watch: Timer
var _coming := false


func _ready() -> void:
	var face: Array[Vector2] = [Vector2(0.4, 0), Vector2(0.41, 0.02), Vector2(0.38, 0.035), Vector2(0.36, 0.022), Vector2(0, 0.022)]
	lathe(face, DIAL - Vector3(0, 0, 0.012), "#d8cbb0 r0.5").rotation.x = PI / 2.0
	for i: int in 12:
		var way := TAU * i / 12.0
		var numeral := words(NUMERALS[i], 0.066, DIAL + Vector3(sin(way) * 0.295, cos(way) * 0.295, 0.016), Color("3a1a14"), "serif_bold")
		numeral.visibility_range_end = 12.0
	_hand = pivot(DIAL + Vector3(0, 0, 0.022))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.014, -0.07), Vector2(-0.01, 0.12), Vector2(-0.03, 0.15), Vector2(0, 0.235), Vector2(0.03, 0.15), Vector2(0.01, 0.12), Vector2(0.014, -0.07)]), 0.006, Blocks.material(RomeCapitol.BRONZE)), Vector3.ZERO, _hand)
	ball(0.022, Vector3.ZERO, RomeCapitol.GOLD, _hand)
	_wheel = pivot(Vector3(0.0, 0.86, 0.54))
	var rim := PackedVector3Array()
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.12)
	var spokes: Array = [[Shapes.tube(rim, 0.012, Blocks.material(RomeCapitol.GOLD), 7), Transform3D.IDENTITY], [Shapes.sphere(Vector3(0.05, 0.05, 0.06), Blocks.material(RomeCapitol.GOLD), 10), Transform3D.IDENTITY]]
	for i: int in 3:
		spokes.append([Blocks.rounded_mesh(Vector3(0.23, 0.014, 0.01), 0.004, RomeCapitol.GOLD), Transform3D(Basis(Vector3.BACK, PI * i / 3.0), Vector3.ZERO)])
	part(RomeCapitol.joined(spokes), Vector3.ZERO, _wheel)
	handle("Turn the clock on an hour", Vector3(0.34, 0.34, 0.16), Vector3(0, 0.86, 0.56), func(_player: Player) -> void: turn_on())
	_make_owl()
	_voice = Voice.add_to(self, PERCH)
	var trickle := loop("loop_rome_capitol_water", Vector3(0, 1.2, 0.3), -20.0, 7.0)
	trickle.play()
	_watch = Timer.new()
	_watch.wait_time = 0.2
	_watch.timeout.connect(_look_at_owl)
	add_child(_watch)
	remember()
	_show()


func turn_on() -> void:
	hour = hour % 12 + 1
	sound("rome_capitol_wheel", _wheel.position, -4.0)
	var move := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.tween_property(_hand, ^"rotation:z", _hand.rotation.z - wrapf(_hand.rotation.z + TAU * hour / 12.0, 0.0, TAU), 0.5)
	move.tween_property(_wheel, ^"rotation:z", _wheel.rotation.z - PI / 3.0, 0.5)
	_strike()
	if hour == 12:
		_bring_owl()
	elif has_owl:
		_send_owl()


func _strike() -> void:
	_striking += 1
	var mine := _striking
	await get_tree().create_timer(0.8, false).timeout
	for i: int in hour:
		if mine != _striking:
			return
		sound("rome_capitol_strike", DIAL, -7.0)
		await get_tree().create_timer(0.75, false).timeout


func _bring_owl() -> void:
	if _coming or has_owl:
		return
	_coming = true
	await get_tree().create_timer(1.5, false).timeout
	await _unseen()
	_coming = false
	if hour == 12:
		has_owl = true
		_show()
		sound("hotel_owl", PERCH, -4.0)


func _send_owl() -> void:
	await _unseen()
	if hour != 12:
		has_owl = false
		_show()


func _unseen() -> void:
	var rome := Rome.of(self)
	while rome != null and rome.is_watched(to_global(PERCH + Vector3(0, 0.2, 0.05))):
		await get_tree().create_timer(0.3, false).timeout


func _show() -> void:
	_owl.visible = has_owl
	_hand.rotation.z = -TAU * hour / 12.0
	_noticed = 0.0
	if has_owl:
		_watch.start()
	else:
		_watch.stop()


## It turns its head to follow the player, but never while they look straight at it.
func _look_at_owl() -> void:
	var camera := get_viewport().get_camera_3d()
	var rome := Rome.of(self)
	if camera == null or rome == null:
		return
	var there := to_global(PERCH + Vector3(0, 0.25, 0.05))
	var way := there - camera.global_position
	var watched := way.length() < 9.0 and rome.is_watched(there)
	if not watched:
		var flat := to_local(camera.global_position) - PERCH
		_neck.rotation.y = clampf(atan2(flat.x, flat.z), -1.9, 1.9)
	if watched and way.normalized().dot(-camera.global_basis.z) > 0.93:
		_noticed += _watch.wait_time
		if _noticed >= NOTICE and not RomeCapitol.seen(self).has("owl"):
			sound("hotel_owl", PERCH, -2.0)
			RomeCapitol.saw(self, "owl", _voice)


func capture() -> Dictionary:
	return {"hour": hour, "owl": has_owl}


func restore(state: Dictionary) -> void:
	hour = clampi(int(state.get("hour", hour)), 1, 12)
	has_owl = bool(state.get("owl", false)) and hour == 12
	_show()


func _make_owl() -> void:
	_owl = pivot(PERCH)
	var brown := Blocks.material("#5d452f r1")
	var pale := Blocks.material("#a88d66 r1")
	var dark := Blocks.material("#2f2118 r1")
	var body: Array = [
		[Shapes.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.075, 0.03), Vector2(0.1, 0.1), Vector2(0.098, 0.17), Vector2(0.075, 0.25), Vector2(0.05, 0.28)]), brown, 18, Vector2(1, 0.92)), Transform3D.IDENTITY],
		[Shapes.sphere(Vector3(0.14, 0.2, 0.1), pale, 14), Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0.048))],
	]
	for side: float in [-1.0, 1.0]:
		body.append([Shapes.sphere(Vector3(0.05, 0.24, 0.13), dark, 12), Transform3D(Basis(Vector3.BACK, 0.14 * side), Vector3(0.092 * side, 0.13, -0.01))])
		for toe: int in 3:
			body.append([Shapes.tube(PackedVector3Array([Vector3(0.035 * side, 0.02, 0.05), Vector3(0.035 * side + 0.014 * (toe - 1), 0.008, 0.085)]), 0.006, Blocks.material("#b98f3a r0.6"), 5), Transform3D.IDENTITY])
	for row: int in 5:
		for i: int in 4:
			body.append([Shapes.sphere(Vector3(0.014, 0.026, 0.008), brown, 6), Transform3D(Basis.IDENTITY, Vector3(-0.045 + i * 0.03 + 0.006 * (row % 2), 0.06 + row * 0.032, 0.094 - 0.12 * absf(-0.045 + i * 0.03) - 0.003 * absf(row - 2.0)))])
	part(RomeCapitol.joined(body), Vector3.ZERO, _owl)
	_neck = pivot(Vector3(0, 0.27, 0.005), _owl)
	var head: Array = [[Shapes.sphere(Vector3(0.17, 0.15, 0.15), brown, 18), Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0))],
			[Shapes.prism(PackedVector2Array([Vector2(-0.011, 0.012), Vector2(0.011, 0.012), Vector2(0, -0.026)]), 0.014, Blocks.material("#1d1712 r0.5")), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.032, 0.086))]]
	for side: float in [-1.0, 1.0]:
		var gaze := Transform3D(Basis(Vector3.UP, 0.32 * side) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.036 * side, 0.052, 0.064))
		head.append([Shapes.lathe(PackedVector2Array([Vector2(0.042, 0), Vector2(0.038, 0.012), Vector2(0.024, 0.008), Vector2(0, 0.008)]), pale, 18), gaze])
		head.append([Shapes.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.02, 0.014), Vector2(0, 0.017)]), Blocks.material("#e8a317 r0.15 g0.25"), 16), gaze])
		head.append([Shapes.lathe(PackedVector2Array([Vector2(0.012, 0.01), Vector2(0.01, 0.0185), Vector2(0, 0.02)]), Blocks.material("#080605 r0.1"), 12), gaze])
		head.append([Shapes.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.014, 0.035), Vector2(0, 0.07)]), dark, 8), Transform3D(Basis(Vector3.BACK, -0.45 * side), Vector3(0.052 * side, 0.092, 0.0))])
	part(RomeCapitol.joined(head), Vector3.ZERO, _neck)
