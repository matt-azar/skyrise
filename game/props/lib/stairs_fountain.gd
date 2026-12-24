extends "res://game/props/tap.gd"
## A brass drinking fountain. It fills what is held under it, and runs on for a
## moment after a drink.

const JET := Vector3(0.1, 0.965, 0.3)

var _arc: Node3D
var _button: Node3D


func _ready() -> void:
	_arc = pivot(Vector3.ZERO)
	var path: Array[Vector3] = []
	for i: int in 11:
		var along := i / 10.0
		path.append(JET + Vector3(-along * 0.2, 0.07 * (1.0 - pow(along * 2.0 - 1.0, 2.0)) - along * 0.12, 0))
	tube(path, 0.0055, "#d8ecf4 r0.05 a0.5", _arc)
	_arc.hide()
	_button = pivot(Vector3(0.2, 0.93, 0.3))
	cylinder(0.014, 0.018, Vector3(0, 0.006, 0), "#c39a4a r0.3 m0.85", _button)
	_hiss = loop("loop_water_tap", JET, -18.0, 9.0)
	_handle = handle("Drink", Vector3(0.6, 0.4, 0.5), Vector3(0, 0.98, 0.3), _drink)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.prompt = "Fill the " + held.title.to_lower() if held != null and held.data.has("water") else "Drink"


func _drink(player: Player) -> void:
	if running:
		return
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
	running = true
	_arc.show()
	_button.position.y -= 0.008
	_hiss.play()
	await get_tree().create_timer(2.2, false).timeout
	running = false
	_arc.hide()
	_button.position.y += 0.008
	_hiss.stop()
