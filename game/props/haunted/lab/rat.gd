class_name HauntedRat
extends HauntedProp
## A rat with a front door. It crosses the floor along the wall, and answers a
## knock. `path` is where it runs, from its door, as [x, z] pairs.

@export var path: Array = [[0.0, 0.1], [0.9, 0.16], [2.4, 0.2]]

var _rat: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _door: Node3D
var _eyes: Node3D
var _along := 0.0
var _way := 0.0
var _wait := 14.0
var _lengths: Array[float] = []


func _ready() -> void:
	_door = pivot(Vector3(-0.055, 0.0, 0.012))
	part(HauntedShapes.prism(_arch(0.055, 0.14), 0.008, Blocks.material("#4a1c22 r0.6")), Vector3(0.055, 0, 0), _door)
	ball(0.006, Vector3(0.092, 0.06, 0.008), "haunted_brass", _door)
	words("W. RAT", 0.014, Vector3(0.055, 0.1, 0.005), Color("e8d8a8"), "serif", _door)
	_eyes = pivot(Vector3(0, 0.045, 0.006))
	for side: float in [-1.0, 1.0]:
		ball(0.0045, Vector3(side * 0.013, 0, 0), "#ffc070 g2", _eyes)
	_eyes.visible = false
	_rat = pivot(Vector3.ZERO)
	var fur := "#3a322c r0.95"
	part(HauntedShapes.sphere(Vector3(0.075, 0.07, 0.15), Blocks.material(fur)), Vector3(0, 0.045, 0), _rat)
	part(HauntedShapes.sphere(Vector3(0.048, 0.045, 0.075), Blocks.material(fur)), Vector3(0, 0.05, 0.085), _rat)
	ball(0.006, Vector3(0, 0.047, 0.124), "#c88880 r0.5", _rat)
	for side: float in [-1.0, 1.0]:
		var ear := part(HauntedShapes.sphere(Vector3(0.022, 0.024, 0.006), Blocks.material("#8a6058 r0.8")), Vector3(side * 0.018, 0.075, 0.07), _rat)
		ear.rotation.y = side * 0.4
		ball(0.004, Vector3(side * 0.016, 0.056, 0.108), "#0c0806 r0.1", _rat)
		for z: float in [-0.04, 0.05]:
			var leg := pivot(Vector3(side * 0.026, 0.026, z), _rat)
			rounded(Vector3(0.012, 0.028, 0.02), 0.004, Vector3(0, -0.012, 0.004), "#b08078 r0.8", leg)
			_legs.append(leg)
	_tail = pivot(Vector3(0, 0.035, -0.07), _rat)
	tube([Vector3(0, 0, 0), Vector3(0.01, -0.015, -0.06), Vector3(-0.012, -0.024, -0.12), Vector3(0.014, -0.027, -0.19)] as Array[Vector3], 0.0035, "#b08078 r0.8", _tail)
	_rat.visible = false
	for i: int in path.size() - 1:
		_lengths.append(_spot(i).distance_to(_spot(i + 1)))
	handle("Knock on the small door", Vector3(0.2, 0.2, 0.12), Vector3(0, 0.08, 0.03), _knock)


static func _arch(half: float, high: float) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(-half, 0), Vector2(half, 0)])
	for i: int in 9:
		line.append(Vector2(cos(PI * i / 8.0) * half, high - half + sin(PI * i / 8.0) * half))
	return line


func _spot(i: int) -> Vector3:
	return Vector3(path[i][0], 0.0, path[i][1])


func _knock(_by: Player) -> void:
	sound("hotel_knock", Vector3(0, 0.1, 0), -18.0, 2.0)
	if _way != 0.0:
		Captions.say(self, "Out. A tiny card: BACK SHORTLY.")
		return
	await get_tree().create_timer(0.7).timeout
	_eyes.visible = true
	sound("haunted_lab_squeak", Vector3(0, 0.05, 0), -14.0)
	Captions.say(self, ["He looks you over. He has seen taller.", "He is not at home to anybody.", "He offers you some cheese. He was only being polite."][randi() % 3])
	create_tween().tween_property(_door, ^"rotation:y", 1.3, 0.2)
	await get_tree().create_timer(2.4).timeout
	create_tween().tween_property(_door, ^"rotation:y", 0.0, 0.12)
	sound("hotel_lib_slot", Vector3(0, 0.05, 0), -16.0, 1.5)
	await get_tree().create_timer(0.15).timeout
	_eyes.visible = false


## Runs out, stops at the end to wash, and runs home.
func run() -> void:
	if _way != 0.0:
		return
	_way = 1.0
	_along = 0.0
	_rat.visible = true
	sound("haunted_lab_scurry", Vector3(0, 0.05, 0), -14.0)
	create_tween().tween_property(_door, ^"rotation:y", 1.5, 0.15)


func _process(delta: float) -> void:
	if not HauntedLab.is_near(self, 14.0):
		return
	if _way == 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(25.0, 60.0)
			run()
		return
	if _wait < 0.0: # Washing.
		_wait += delta
		_rat.rotation.x = -0.25 + 0.05 * sin(Time.get_ticks_msec() / 60.0)
		if _wait >= 0.0:
			_rat.rotation.x = 0.0
			_way = -1.0
			_wait = randf_range(25.0, 60.0)
			sound("haunted_lab_scurry", _rat.position, -14.0)
		return
	_along += _way * delta * 1.5
	var total: float = _lengths.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	if _along >= total and _way > 0.0:
		_along = total
		_wait = -randf_range(1.5, 3.5)
	elif _along <= 0.0:
		_way = 0.0
		_rat.visible = false
		create_tween().tween_property(_door, ^"rotation:y", 0.0, 0.12)
		return
	var left := _along
	for i: int in _lengths.size():
		if left <= _lengths[i] or i == _lengths.size() - 1:
			var way := _spot(i + 1) - _spot(i)
			_rat.position = _spot(i) + way.normalized() * left + Vector3(0, 0.004 * absf(sin(_along * 40.0)), 0)
			_rat.rotation.y = atan2(way.x, way.z) + (PI if _way < 0.0 else 0.0)
			break
		left -= _lengths[i]
	for i: int in _legs.size():
		_legs[i].rotation.x = 0.7 * sin(_along * 60.0 + PI * (i % 2))
	_tail.rotation.y = 0.35 * sin(_along * 18.0)
