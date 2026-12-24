extends Prop
## A first-aid box on the wall. The door opens, and there is more in it than a
## closed gym should need.

var open := false
var bandages := 5

var _door: Node3D
var _rolls: Array[Node3D] = []
var _lid: Interactable
var _take_one: Interactable


func _ready() -> void:
	remember()
	_door = pivot(Vector3(-0.19, 1.45, 0.13))
	rounded(Vector3(0.38, 0.46, 0.018), 0.006, Vector3(0.19, 0, 0.009), "#f6f3ea r0.35", _door)
	box(Vector3(0.05, 0.16, 0.002), Vector3(0.19, 0.03, 0.019), "#3f8f5f r0.5", _door)
	box(Vector3(0.16, 0.05, 0.002), Vector3(0.19, 0.03, 0.019), "#3f8f5f r0.5", _door)
	words("FIRST AID", 0.032, Vector3(0.19, -0.13, 0.0195), Color("1c2b4a"), "round", _door)
	cylinder(0.012, 0.02, Vector3(0.345, 0, 0.026), "chrome", _door).rotation.x = PI / 2.0
	for i: int in 5:
		var roll := pivot(Vector3(-0.13 + i * 0.062, 1.283, 0.07))
		cylinder(0.026, 0.05, Vector3.ZERO, "#efe6d2 r0.95", roll)
		_rolls.append(roll)
	_lid = handle("Open", Vector3(0.38, 0.46, 0.05), Vector3(0.19, 0, 0.02), _toggle, _door)
	_take_one = handle("Take a bandage", Vector3(0.36, 0.2, 0.1), Vector3(0, 1.32, 0.06), _take)
	_take_one.enabled = false


func capture() -> Dictionary:
	return {"open": open, "bandages": bandages}


func restore(state: Dictionary) -> void:
	open = bool(state.open)
	bandages = int(state.bandages)
	_door.rotation.y = -1.95 if open else 0.0
	_show()


func _toggle(_player: Player) -> void:
	open = not open
	sound("gym_hall_box", Vector3(0, 1.45, 0.1), -8.0, 1.0 if open else 0.85)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -1.95 if open else 0.0, 0.4)
	_show()


func _show() -> void:
	for i: int in 5:
		_rolls[i].visible = i < bandages
	_lid.prompt = "Close" if open else "Open"
	_take_one.enabled = open and bandages > 0


func _take(player: Player) -> void:
	bandages -= 1
	var held := Held.new(&"bandage", "Bandage", Vector3(0.055, 0.055, 0.055))
	cylinder(0.026, 0.05, Vector3(0, 0.025, 0), "#efe6d2 r0.95", held)
	held.verb = "Wrap your hands"
	held.on_use = func(by: Player) -> void:
		Hands.of(by).discard()
		GymHallRig.chalk()
		sound("gym_hall_strap", to_local(by.global_position), -8.0, 1.3)
		by.hint_changed.emit("Wrapped hands tire more slowly")
	Hands.of(player).take(held)
	sound("gym_hall_brush", Vector3(0, 1.3, 0.1), -10.0)
	_show()
