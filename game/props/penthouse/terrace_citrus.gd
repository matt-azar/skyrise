extends PenthouseTerraceProp
## A lemon tree in a tub. The fruit can be picked, and even eaten.

const PLACES: Array[Vector3] = [Vector3(0.46, 1.42, 0.2), Vector3(0.18, 1.35, 0.5), Vector3(-0.32, 1.48, 0.42), Vector3(-0.5, 1.3, 0.05),
	Vector3(0.3, 1.72, 0.36), Vector3(-0.1, 1.62, 0.52), Vector3(0.52, 1.6, -0.1)]
const FACES: Array[String] = ["Very sour.", "Still sour.", "You get used to it."]

var _left: Array = range(7)
var _fruit: Array[Node3D] = []


func _ready() -> void:
	remember()
	var tree := part(PenthouseGreens.grow("crown", 5, 0.12), Vector3(0, 0.42, 0))
	tree.visibility_range_end = 45.0
	for i: int in PLACES.size():
		var hang := pivot(PLACES[i])
		var lemon := model("lemon", Vector3.DOWN * 0.03, hang)
		lemon.rotation = Vector3(1.3, i * 1.7, 0.2)
		tube([Vector3.ZERO, Vector3(-PLACES[i].x * 0.12, 0.09, -PLACES[i].z * 0.12)], 0.002, "#3a4422 r0.8", hang)
		handle("Pick a lemon", Vector3.ONE * 0.15, Vector3(0, -0.02, 0), func(player: Player) -> void:
			_left.erase(i)
			hang.hide()
			(hang.get_node(^"Pick") as Interactable).enabled = false
			sound("crack", PLACES[i], -16.0, 1.6)
			Hands.of(player).take(_lemon()), hang).name = "Pick"
		_fruit.append(hang)


func capture() -> Variant:
	return _left


## A bare tree has fruit again by the next visit.
func restore(state: Variant) -> void:
	_left = (state as Array).map(func(one: Variant) -> int: return int(one))
	if _left.size() < 2:
		_left = range(7)
	for i: int in _fruit.size():
		_fruit[i].visible = i in _left
		(_fruit[i].get_node(^"Pick") as Interactable).enabled = i in _left


func _lemon() -> Held:
	var held := Held.new(&"lemon", "Lemon", Vector3(0.07, 0.08, 0.07))
	held.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.17, -0.2, -0.42))
	model("lemon", Vector3(0, 0.045, 0), held)
	held.verb = "Bite"
	held.data = {"bites": 0}
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -12.0, 1.2)
		Captions.say(player, FACES[held.data.bites])
		held.data.bites += 1
		held.scale = Vector3.ONE * (1.0 - 0.17 * held.data.bites)
		if held.data.bites == FACES.size():
			Hands.of(player).discard()
	return held
