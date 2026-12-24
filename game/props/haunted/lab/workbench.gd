class_name HauntedLidBench
extends HauntedProp
## The coffin maker's bench: six nails to drive in a lid, a plane, and a vise
## with a handle.

const TOP := 0.88
const NAILS := 6
const BLOWS := 3

var driven: Array[int] = [3, 3, 0, 0, 0, 0]

var _nails: Array[Node3D] = []
var _hammer: Node3D
var _plane: Node3D
var _curls: Node3D
var _screw: Node3D
var _planed := 0
var _tight := false
var _moving := false


func _ready() -> void:
	remember()
	for i: int in NAILS:
		var nail := pivot(_nail_at(i))
		cylinder(0.0022, 0.05, Vector3(0, 0.0, 0), "haunted_iron", nail)
		cylinder(0.007, 0.003, Vector3(0, 0.026, 0), "haunted_iron", nail)
		_nails.append(nail)
	_hammer = pivot(Vector3(-0.62, TOP + 0.03, 0.2))
	_hammer.rotation = Vector3(PI / 2.0, 0.5, 0)
	lathe([Vector2(0, -0.13), Vector2(0.013, -0.125), Vector2(0.012, -0.02), Vector2(0.009, 0.12), Vector2(0, 0.125)], Vector3.ZERO, "haunted_wood", _hammer)
	rounded(Vector3(0.1, 0.026, 0.026), 0.005, Vector3(0.012, 0.125, 0), "haunted_iron", _hammer)
	handle("Drive a nail", Vector3(0.95, 0.12, 0.5), Vector3(-0.28, TOP + 0.09, 0.02), func(_by: Player) -> void: strike())
	_plane = pivot(Vector3(0.36, TOP + 0.055, 0.0))
	_curls = pivot(Vector3(0.55, TOP, 0.24))
	handle("Plane the board", Vector3(0.62, 0.2, 0.3), Vector3(0.56, TOP + 0.09, -0.02), func(_by: Player) -> void: _shave())
	_make_plane()
	_screw = pivot(Vector3(0.94, TOP - 0.1, 0.38))
	var bar := cylinder(0.008, 0.22, Vector3.ZERO, "haunted_iron", _screw)
	bar.rotation.z = 0.0
	for side: float in [-1.0, 1.0]:
		ball(0.013, Vector3(0, side * 0.11, 0), "haunted_iron", _screw)
	handle("Turn the vise", Vector3(0.2, 0.26, 0.16), _screw.position, func(_by: Player) -> void:
		_tight = not _tight
		sound("creak", _screw.position, -16.0, 1.4)
		create_tween().tween_property(_screw, ^"rotation:z", TAU * 1.5 if _tight else 0.0, 0.8)
		create_tween().tween_property(_screw, ^"position:z", 0.33 if _tight else 0.38, 0.8))
	_show()


static func _nail_at(i: int) -> Vector3:
	return Vector3([-0.66, -0.66, -0.28, -0.28, 0.08, 0.08][i], TOP + 0.09, [-0.13, 0.13][i % 2] * [0.8, 0.8, 1.2, 1.2, 0.8, 0.8][i])


func _make_plane() -> void:
	rounded(Vector3(0.22, 0.045, 0.055), 0.006, Vector3(0, 0, 0), "haunted_wood", _plane)
	rounded(Vector3(0.05, 0.07, 0.022), 0.008, Vector3(-0.07, 0.045, 0), "haunted_wood", _plane)
	ball(0.016, Vector3(0.075, 0.035, 0), "haunted_wood", _plane)
	box(Vector3(0.006, 0.075, 0.04), Vector3(0.0, 0.04, 0), "#a8acb0 r0.25 m1", _plane).rotation.z = 0.6


func strike() -> void:
	var next := -1
	for i: int in NAILS:
		if driven[i] < BLOWS:
			next = i
			break
	if next < 0:
		sound("hotel_knock_back", Vector3(-0.3, TOP, 0), -8.0)
		Captions.say(self, "Six nails, all flush. From inside: a very quiet knock.")
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			driven = [3, 3, 0, 0, 0, 0]
			_show())
		return
	if _moving:
		return
	_moving = true
	var home := _hammer.transform
	var above := _nails[next].position + Vector3(-0.012, 0.08, 0.12)
	var blow := create_tween()
	blow.tween_property(_hammer, ^"position", above + Vector3(0, 0.12, 0), 0.12)
	blow.parallel().tween_property(_hammer, ^"rotation", Vector3(-0.9, PI, 0), 0.12)
	blow.tween_property(_hammer, ^"rotation", Vector3(-1.6, PI, 0), 0.07)
	blow.parallel().tween_property(_hammer, ^"position", above, 0.07)
	blow.tween_callback(func() -> void:
		driven[next] += 1
		sound("haunted_lab_hammer", _nails[next].position, -7.0, 0.95 + 0.08 * driven[next])
		_show())
	blow.tween_property(_hammer, ^"transform", home, 0.25)
	blow.tween_callback(func() -> void: _moving = false)


func _shave() -> void:
	if _moving:
		return
	_moving = true
	sound("haunted_lab_plane", _plane.position, -9.0, randf_range(0.95, 1.05))
	var push := create_tween()
	push.tween_property(_plane, ^"position:x", 0.74, 0.55).set_trans(Tween.TRANS_SINE)
	push.tween_callback(func() -> void:
		_planed += 1
		if _curls.get_child_count() < 16:
			var spiral: Array[Vector3] = []
			for k: int in 12:
				spiral.append(Vector3(cos(k * 0.75) * (0.008 + k * 0.0016), 0.024 + sin(k * 0.75) * (0.008 + k * 0.0016), k * 0.003))
			var curl := tube(spiral, 0.0028, "#dcb880 r0.9", _curls)
			curl.position = Vector3(randf_range(-0.22, 0.24), 0.0, randf_range(-0.05, 0.1))
			curl.rotation.y = randf() * TAU
		if _planed == 8:
			Captions.say(self, "Smooth as a condolence."))
	push.tween_property(_plane, ^"position:x", 0.36, 0.4).set_trans(Tween.TRANS_SINE)
	push.tween_callback(func() -> void: _moving = false)


func _show() -> void:
	for i: int in NAILS:
		_nails[i].position.y = _nail_at(i).y - 0.0145 * driven[i]


func capture() -> Variant:
	return Array(driven)


func restore(state: Variant) -> void:
	for i: int in NAILS:
		driven[i] = int((state as Array)[i])
	_show()
