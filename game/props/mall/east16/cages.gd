extends Prop
## Bird cages whose swings keep going, and doors that open.

@export var cages: Array = [[-0.4, 1.5], [0.4, 1.7]]

var open: Array = []

var _swings: Array[Node3D] = []
var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _push: Array[float] = []
var _clock := 0.0


func _ready() -> void:
	remember()
	for i: int in cages.size():
		var at := Vector3(cages[i][0], cages[i][1], 0)
		var swing := pivot(at + Vector3(0, 0.3, 0))
		for side: float in [-1.0, 1.0]:
			cylinder(0.002, 0.2, Vector3(side * 0.05, -0.1, 0), "brass", swing)
		cylinder(0.006, 0.12, Vector3(0, -0.2, 0), "wood", swing).rotation.z = PI / 2
		_swings.append(swing)
		_push.append(0.12)
		var hinge := pivot(at + Vector3(-0.05, -0.05, 0.178))
		for k: int in 5:
			cylinder(0.002, 0.13, Vector3(0.012 + k * 0.02, 0, 0), "brass", hinge)
		for y: float in [-0.065, 0.065]:
			box(Vector3(0.1, 0.005, 0.005), Vector3(0.05, y, 0), "brass", hinge)
		_doors.append(hinge)
		open.append(false)
		_handles.append(handle("Open the cage", Vector3(0.14, 0.17, 0.08), at + Vector3(0, -0.05, 0.19), func(_player: Player) -> void: _swing(i, not open[i])))
		handle("Push the swing", Vector3(0.24, 0.2, 0.24), at + Vector3(0, 0.14, 0.06), func(_player: Player) -> void:
			_push[i] = 0.7
			sound("museum_wings", at, -12.0, 1.4))


func capture() -> Array:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), open.size()):
		open[i] = bool(state[i])
		_doors[i].rotation.y = -1.8 if open[i] else 0.0


func _swing(i: int, now: bool) -> void:
	open[i] = now
	_handles[i].prompt = "Close the cage" if now else "Open the cage"
	sound("mall_latch", _doors[i].position, -10.0, 1.4)
	create_tween().tween_property(_doors[i], "rotation:y", -1.8 if now else 0.0, 0.35)
	if now:
		sound("museum_wings", _doors[i].position, -8.0, 1.2)
		Captions.say(self, "A draft goes past your ear, once around the shop, and back in.")


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _swings.size():
		_push[i] = move_toward(_push[i], 0.1, delta * 0.05)
		_swings[i].rotation.x = sin(_clock * 3.1 + i) * _push[i]
