class_name HauntedTreadle
extends HauntedSleep
## A treadle sewing machine. Hold Space to work it. When nobody is near it
## works itself, and stops the moment it has company. The table is data.
##
## The origin is on the floor at the wall, and the sewer sits at +Z.

const HEAD := Vector3(0, 0.76, 0.24)
const SEAM := 14.0
const LINES: Array[String] = ["A straight seam. It would not let you sew a crooked one.", "A hem, seven feet long. Nobody has said what it is for.", "It has started on a second sleeve. There is no first."]

var speed := 0.0

var _station: PropStation
var _wheel: Node3D
var _small: Node3D
var _needle: Node3D
var _plate: Node3D
var _work: Node3D
var _noise: AudioStreamPlayer3D
var _turn := 0.0
var _sewn := 0.0
var _seams := 0
var _alone := 8.0
var _by_itself := 0.0
var _sewer: HauntedGhost


func _ready() -> void:
	_build()
	_station = station("Sew", "Hold Space to work the treadle", Vector3(0.9, 0.42, 0.34), Vector3(0, 0.92, 0.26), Vector3(-0.1, 1.24, 0.84), HEAD + Vector3(-0.06, 0.06, 0.0))
	_station.field_of_view = 58.0
	_noise = loop("loop_haunted_sleep_treadle", HEAD, -10.0, 12.0)
	# Whose work it was. Only spirit light shows her.
	var held := pivot(Vector3(0, -0.36, 0.82))
	_sewer = HauntedGhost.add_to(held, "stranger", Vector3.ZERO, PI)
	_sewer.appear(0.0, 0.7)
	HauntedVeil.over(held).seen.connect(func() -> void: Captions.say(self, "She doesn't look up. She has a great deal to do."))
	tend(11.0)


func _process(delta: float) -> void:
	var goal := 0.0
	if _station.in_use():
		goal = 1.0 if _station.is_held() else 0.0
		_by_itself = 0.0
	elif is_restless():
		var is_far := not is_close(2.6)
		_alone -= delta
		if _alone <= 0.0 and is_far:
			_alone = randf_range(18.0, 36.0)
			_by_itself = randf_range(4.0, 8.0)
		_by_itself = _by_itself - delta if is_far else 0.0
		goal = 0.8 if _by_itself > 0.0 else 0.0
	speed = move_toward(speed, goal, delta * (1.4 if goal > speed else 3.2))
	if speed > 0.02 and not _noise.playing:
		_noise.play()
	elif speed <= 0.02 and _noise.playing:
		_noise.stop()
	if speed <= 0.02:
		return
	_noise.pitch_scale = lerpf(0.45, 1.1, speed)
	_noise.volume_db = lerpf(-22.0, -8.0, speed)
	_turn += delta * speed * 2.1 * TAU
	_wheel.rotation.x = _turn
	_small.rotation.x = _turn * 4.0
	_needle.position.y = HEAD.y + 0.075 + 0.016 * sin(_turn * 4.0)
	_plate.rotation.x = 0.14 * sin(_turn)
	_sewn += delta * speed
	_work.position.z = HEAD.z + 0.1 - 0.2 * fposmod(_sewn / SEAM, 1.0)
	if _station.in_use() and floori(_sewn / SEAM) > _seams:
		_seams = floori(_sewn / SEAM)
		sound(A + "shears", HEAD, -10.0)
		say_next(LINES, _seams - 1)
	elif not _station.in_use():
		_seams = floori(_sewn / SEAM)


func _build() -> void:
	const JAPAN := "#0f0e10 r0.18"
	var head := pivot(HEAD)
	rounded(Vector3(0.4, 0.022, 0.18), 0.008, Vector3(0, 0.011, 0), JAPAN, head)
	lathe([Vector2(0.055, 0), Vector2(0.045, 0.03), Vector2(0.036, 0.1), Vector2(0.034, 0.17)] as Array[Vector2], Vector3(0.13, 0.02, 0), JAPAN, head)
	tube([Vector3(0.14, 0.2, 0), Vector3(0.08, 0.235, 0), Vector3(-0.04, 0.23, 0), Vector3(-0.13, 0.2, 0)] as Array[Vector3], 0.034, JAPAN, head)
	rounded(Vector3(0.05, 0.15, 0.055), 0.014, Vector3(-0.145, 0.165, 0), JAPAN, head)
	for side: float in [-1.0, 1.0]: # Gilt lilies along the arm.
		tube([Vector3(0.07, 0.24, side * 0.034), Vector3(0.0, 0.245, side * 0.035), Vector3(-0.07, 0.23, side * 0.034)] as Array[Vector3], 0.0022, "haunted_brass", head)
		box(Vector3(0.34, 0.001, 0.004), Vector3(0, 0.0225, side * 0.075), "haunted_brass", head)
	cylinder(0.005, 0.05, Vector3(0.06, 0.285, 0), "haunted_iron", head)
	lathe([Vector2(0.018, 0), Vector2(0.018, 0.004), Vector2(0.012, 0.006), Vector2(0.013, 0.036), Vector2(0.018, 0.038), Vector2(0.018, 0.042), Vector2(0, 0.042)] as Array[Vector2], Vector3(0.06, 0.262, 0), "#8a1c22 r0.8", head)
	tube([Vector3(0.06, 0.29, 0.012), Vector3(-0.1, 0.25, 0.03), Vector3(-0.155, 0.22, 0.032), Vector3(-0.15, 0.06, 0.012)] as Array[Vector3], 0.0009, "#a02028 r0.8", head)
	box(Vector3(0.05, 0.004, 0.1), Vector3(-0.145, 0.0235, 0), "haunted_silver", head)
	fuse(head)
	_small = pivot(HEAD + Vector3(0.195, 0.19, 0))
	var rim := pivot(Vector3.ZERO, _small)
	rim.rotation.z = PI / 2.0
	lathe([Vector2(0.03, -0.01), Vector2(0.058, -0.012), Vector2(0.062, 0), Vector2(0.058, 0.012), Vector2(0.03, 0.01)] as Array[Vector2], Vector3.ZERO, JAPAN, rim)
	box(Vector3(0.012, 0.005, 0.012), Vector3(0.015, 0, 0.045), "haunted_silver", _small)
	fuse(_small)
	_needle = pivot(HEAD + Vector3(-0.145, 0.075, 0))
	cylinder(0.0045, 0.1, Vector3(0, 0.0, 0), "haunted_silver", _needle)
	cylinder(0.0013, 0.05, Vector3(0, -0.06, 0), "haunted_silver", _needle)
	_wheel = pivot(Vector3(0.27, 0.36, 0.2))
	var big := pivot(Vector3.ZERO, _wheel)
	big.rotation.z = PI / 2.0
	lathe([Vector2(0.15, -0.012), Vector2(0.172, -0.012), Vector2(0.176, 0), Vector2(0.172, 0.012), Vector2(0.15, 0.012), Vector2(0.15, -0.012)] as Array[Vector2], Vector3.ZERO, "haunted_iron", big)
	for i: int in 6:
		var way := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0))
		tube([Vector3.ZERO, way * 0.08 + way.cross(Vector3.UP) * 0.02, way * 0.155] as Array[Vector3], 0.006, "haunted_iron", big)
	fuse(_wheel)
	_plate = pivot(Vector3(-0.02, 0.1, 0.3))
	for i: int in 7:
		box(Vector3(0.36, 0.008, 0.012), Vector3(0, 0, (i - 3) * 0.036), "haunted_iron", _plate)
	for i: int in 5:
		box(Vector3(0.012, 0.008, 0.24), Vector3((i - 2) * 0.085, 0, 0), "haunted_iron", _plate)
	fuse(_plate)
	_work = pivot(HEAD + Vector3(-0.17, 0.027, 0.1))
	part(draped(Vector2(0.24, 0.42), 0.0, 0.22, 0.004, cloth("#c8beaa r0.95"), 1.0, 18), Vector3(-0.05, 0, 0), _work)
	box(Vector3(0.004, 0.002, 0.42), Vector3(0.025, 0.006, 0.0), "#a02028 r0.9", _work)
