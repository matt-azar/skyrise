extends Prop
## A cabinet of small drawers, each with a label and something in it.

const ACROSS := 6
const DOWN := 4
const SIZE := Vector2(0.215, 0.15)
const FIRST := Vector3(-0.5625, 1.29, 0.17)
const OUT := 0.17

var open: Array = []

var _trays: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _facts: Array = []


func _ready() -> void:
	remember()
	_facts = Building.read_json("res://data/security/workshop.json").drawers
	var dice := RandomNumberGenerator.new()
	for i: int in ACROSS * DOWN:
		dice.seed = i * 71 + 5
		var tray := pivot(_home(i))
		_trays.append(tray)
		rounded(Vector3(SIZE.x, SIZE.y, 0.018), 0.004, Vector3(0, 0, 0), "#4f7566 r0.45", tray)
		box(Vector3(SIZE.x - 0.02, 0.004, 0.24), Vector3(0, -0.06, -0.125), "#3a5148 r0.6", tray)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.004, 0.07, 0.24), Vector3(side * (SIZE.x / 2.0 - 0.012), -0.028, -0.125), "#3a5148 r0.6", tray)
		box(Vector3(0.17, 0.042, 0.002), Vector3(0, 0.03, 0.01), "#e6dcbc r0.7", tray)
		words(_facts[i][0], 0.0165, Vector3(0, 0.03, 0.0118), Color("1c2422"), "typed", tray).visibility_range_end = 4.0
		rounded(Vector3(0.07, 0.014, 0.018), 0.005, Vector3(0, -0.025, 0.016), "brass", tray)
		if String(_facts[i][0]) != "SPARE":
			var color: String = ["#b9bdb8 r0.3 m0.8", "#c8a24a r0.35 m0.7", "#1a1c1b r0.4", "#a03a2a r0.4", "#cfe0dc r0.1 a0.5"][dice.randi() % 5]
			for piece: int in 7:
				var at := Vector3(dice.randf_range(-0.07, 0.07), -0.048, dice.randf_range(-0.21, -0.05))
				if i % 3 == 0:
					cylinder(0.006, 0.02, at, color, tray).rotation = Vector3(PI / 2.0, dice.randf_range(0, 3), 0)
				elif i % 3 == 1:
					ball(0.012, at, color, tray)
				else:
					cylinder(0.014, 0.008, at, color, tray)
		_handles.append(handle("", Vector3(SIZE.x - 0.01, SIZE.y - 0.01, 0.05), Vector3(0, 0, 0.02), _pull.bind(i), tray))
	_show()


func _home(which: int) -> Vector3:
	return FIRST + Vector3((which % ACROSS) * 0.225, -(which / ACROSS) * 0.16, 0)


func _pull(_player: Player, which: int) -> void:
	if which in open:
		open.erase(which)
	else:
		open.append(which)
		Captions.say(self, _facts[which][1])
	sound("security_workshop_drawer", _home(which), -9.0, randf_range(0.95, 1.1))
	create_tween().tween_property(_trays[which], "position:z", FIRST.z + (OUT if which in open else 0.0), 0.3).set_trans(Tween.TRANS_SINE)
	_handles[which].prompt = "Shut the drawer" if which in open else "Open the drawer"


func _show() -> void:
	for i: int in _trays.size():
		_trays[i].position.z = FIRST.z + (OUT if i in open else 0.0)
		_handles[i].prompt = "Shut the drawer" if i in open else "Open the drawer"


func capture() -> Array:
	return open.duplicate()


func restore(state: Variant) -> void:
	open.clear()
	for which: Variant in state as Array:
		open.append(int(which))
	_show()
