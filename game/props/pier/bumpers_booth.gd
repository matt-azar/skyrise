class_name PierBumpersBooth
extends Prop
## The operator's desk at the bumper cars: a knife switch that runs a round with
## nobody driving, a switch for the bulbs, a bell and the round's clock.

const DESK := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.94, -0.342), Vector3(0, 0.342, 0.94)), Vector3(0, 1.06, 0.13)) # Its board leans back.

var switch: Interactable

var _ride: PierBumpersRide
var _blade: Node3D
var _toggle: Node3D
var _hand: Node3D
var _needle: Node3D
var _clapper: Node3D
var _lens: MeshInstance3D


func _ready() -> void:
	var desk := pivot(DESK.origin)
	desk.basis = DESK.basis
	# The knife switch lies between its jaws.
	_blade = pivot(Vector3(-0.42, -0.06, 0.02), desk)
	for x: float in [-0.045, 0.045]:
		box(Vector3(0.016, 0.17, 0.006), Vector3(x, 0.085, 0), "#96663c r0.35 m0.9", _blade)
	rounded(Vector3(0.13, 0.03, 0.022), 0.008, Vector3(0, 0.165, 0), "#1f1a18 r0.5", _blade)
	cylinder(0.016, 0.1, Vector3(0, 0.215, 0), "#7d2b22 r0.45", _blade)
	BarMesh.merge(_blade)
	switch = handle("Run a round", Vector3(0.24, 0.36, 0.2), Vector3(-0.42, 0.04, 0.05), _throw, desk)
	_toggle = pivot(Vector3(-0.17, -0.02, 0.02), desk)
	cylinder(0.009, 0.06, Vector3(0, 0.03, 0), "#a8874a r0.4 m0.7", _toggle)
	ball(0.014, Vector3(0, 0.062, 0), "#1f1a18 r0.4", _toggle)
	handle("Switch the bulbs", Vector3(0.14, 0.2, 0.14), Vector3(-0.17, 0.0, 0.05), _light, desk)
	var still := pivot(Vector3.ZERO, desk)
	_dial(Vector3(0.04, 0.0, 0.0), 0.075, still)
	_dial(Vector3(0.28, 0.035, 0.0), 0.1, still)
	for i: int in 7:
		var turn := lerpf(-0.95, 0.95, i / 6.0)
		box(Vector3(0.003, 0.012, 0.001), Vector3(0.04 - sin(turn) * 0.062, -0.005 + cos(turn) * 0.062, 0.0335), "#26211d r0.6", still).rotation.z = turn
	for i: int in 9:
		var turn := -TAU * i / 9.0
		if i % 3 != 0:
			box(Vector3(0.003, 0.014, 0.001), Vector3(0.28 - sin(turn) * 0.082, 0.035 + cos(turn) * 0.082, 0.0335), "#26211d r0.6", still).rotation.z = turn
			continue
		words(str(i * 10), 0.021, Vector3(0.28 - sin(turn) * 0.076, 0.035 + cos(turn) * 0.076, 0.0338), Color("26211d"), "sign", desk)
	words("VOLTS", 0.014, Vector3(0.04, -0.035, 0.0338), Color("26211d"), "sign", desk)
	words("ROUND, SECONDS", 0.017, Vector3(0.28, -0.085, 0.0145), Color("d9ccaa"), "sign", desk)
	words("CARS", 0.024, Vector3(-0.42, -0.135, 0.0145), Color("d9ccaa"), "sign", desk)
	words("BULBS", 0.02, Vector3(-0.17, -0.085, 0.0145), Color("d9ccaa"), "sign", desk)
	for y: float in [-0.06, 0.1]: # The switch's hinge and jaws
		for x: float in [-0.045, 0.045]:
			box(Vector3(0.026, 0.028, 0.03), Vector3(-0.42 + x, y, 0.02), "#96663c r0.35 m0.9", still)
	BarMesh.merge(still)
	_needle = pivot(Vector3(0.04, -0.005, 0.034), desk)
	box(Vector3(0.004, 0.075, 0.002), Vector3(0, 0.034, 0), "#7d2b22 r0.6", _needle)
	_hand = pivot(Vector3(0.28, 0.035, 0.034), desk)
	box(Vector3(0.007, 0.085, 0.002), Vector3(0, 0.036, 0), "#26211d r0.6", _hand)
	_lens = ball(0.02, Vector3(0.28, -0.13, 0.024), "#5d2219 r0.3", desk)
	# The bell hangs from the roof with a cord.
	_clapper = pivot(Vector3(0.62, 2.12, 0.1))
	tube([Vector3(0, 0, 0), Vector3(0.004, -0.35, 0.01), Vector3(0, -0.62, 0.02)], 0.005, "#b3a78c r0.95", _clapper)
	ball(0.02, Vector3(0, -0.63, 0.02), "#a8503f r0.8", _clapper)
	handle("Ring the bell", Vector3(0.2, 0.75, 0.2), Vector3(0, -0.36, 0.02), _ring, _clapper)
	FloorManager.when_complete(_find)


func _dial(at: Vector3, radius: float, desk: Node3D) -> void:
	for spec: Array in [[radius + 0.01, 0.03, "#8a6f3c r0.45 m0.7"], [radius, 0.032, "#d9ccaa r0.6"]]:
		cylinder(spec[0], spec[1], at + Vector3.BACK * (float(spec[1]) / 2.0), spec[2], desk).rotation.x = PI / 2.0


func _find() -> void:
	_ride = get_tree().get_first_node_in_group(PierBumpersRide.GROUP) as PierBumpersRide
	if _ride != null:
		_ride.changed.connect(_update)
		_update()


func _throw(_player: Player) -> void:
	if _ride == null:
		return
	if _ride.is_running():
		_ride.stop()
	else:
		_ride.start()


func _light(_player: Player) -> void:
	sound("click", Vector3(-0.17, 1.1, 0.2), -6.0)
	if _ride != null:
		_ride.set_lit(not _ride.is_lit)


func _ring(_player: Player) -> void:
	sound("pier_bell", _clapper.position, -3.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for turn: float in [0.2, -0.12, 0.06, 0.0]:
		tween.tween_property(_clapper, "rotation:z", turn, 0.18)


func _update() -> void:
	var is_on := _ride.is_running()
	switch.prompt = "Stop the cars" if is_on else "Run a round"
	var goal := 0.05 if is_on else 1.35
	if absf(_blade.rotation.x - goal) > 0.1:
		var tween := create_tween().set_parallel()
		tween.tween_property(_blade, "rotation:x", goal, 0.16)
		tween.tween_property(_needle, "rotation:z", -0.55 if is_on else 0.85, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		(_lens.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#e0563a r0.3 g2.2" if is_on else "#5d2219 r0.3"))
	_hand.rotation.z = -TAU * (1.0 - _ride.time_left / PierBumpersRide.ROUND) if is_on else 0.0
	_toggle.rotation.x = 0.5 if _ride.is_lit else 2.3
