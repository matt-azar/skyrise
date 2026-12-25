extends Prop
## Biscuit's tank. He hides when somebody looks, so the wheel turns only unseen.

const WHEEL := Vector3(0.17, 0.17, 0.0)
const DISH := Vector3(-0.2, 0.05, 0.1)
const EARSHOT := 9.0

var pellets := 0

var _wheel: Node3D
var _squeak: AudioStreamPlayer3D
var _food: Array[MeshInstance3D] = []
var _unseen := 0.0
var _turning := false


func _ready() -> void:
	remember()
	_wheel = pivot(WHEEL)
	for side: float in [-0.035, 0.035]:
		var path: Array[Vector3] = []
		for i: int in 25:
			path.append(Vector3(cos(TAU * i / 24.0) * 0.115, sin(TAU * i / 24.0) * 0.115, side))
		tube(path, 0.003, SchoolKit.CHROME, _wheel)
	for i: int in 24:
		var a := TAU * i / 24.0
		box(Vector3(0.002, 0.002, 0.07), Vector3(cos(a), sin(a), 0) * 0.115, SchoolKit.CHROME, _wheel)
	for i: int in 3:
		box(Vector3(0.226, 0.004, 0.002), Vector3(0, 0, -0.035), SchoolKit.CHROME, _wheel).rotation.z = PI * i / 3.0
	for i: int in 3:
		var one := cylinder(0.008, 0.02, DISH + Vector3((i - 1) * 0.02, 0.008, (i % 2) * 0.012), "#8a6a3c r0.95")
		one.rotation = Vector3(PI / 2.0, i * 1.1, 0)
		_food.append(one)
	handle("Drop in a pellet", Vector3(0.74, 0.46, 0.44), Vector3(0, 0.22, 0), func(_player: Player) -> void:
		if pellets == _food.size():
			Captions.say(self, "The dish is full.")
			return
		pellets += 1
		sound("school_hop", DISH, -16.0, 2.0)
		_show())
	_show()


func capture() -> Variant:
	return pellets


func restore(state: Variant) -> void:
	pellets = int(state)
	_show()


func is_turning() -> bool:
	return _turning


func _show() -> void:
	for i: int in _food.size():
		_food[i].visible = i < pellets


func _process(delta: float) -> void:
	var player := SchoolKit.player(self)
	var near := player != null and player.global_position.distance_to(global_position) < EARSHOT
	if not near or SchoolKit.is_watched(self, to_global(WHEEL)):
		_unseen = 0.0
		if _turning:
			_turning = false
			_squeak.stop()
			if near:
				fact("school_habitat")
		return
	_unseen += delta
	if _unseen > 4.0 and not _turning:
		_turning = true
		if _squeak == null:
			_squeak = loop("loop_school_wheel", WHEEL, -15.0, EARSHOT + 2.0)
		_squeak.play()
	if _turning:
		_wheel.rotation.z += delta * 6.0
		if _unseen > 9.0 and pellets > 0:
			pellets = 0
			_show()
