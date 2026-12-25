extends Prop
## The dessert tray that Dot carries around. One of everything, to look at and to take.

const SHOWN: Array[Dictionary] = [
	{"item": "cherry_pie", "quality": 0.95}, {"item": "sundae", "quality": 0.95}, {"item": "lemon_pie", "quality": 0.95}, {"item": "doughnut", "quality": 0.95, "icing": "pink"},
]
const SCALE := 0.8

## Which are still there.
var here: Array = [true, true, true, true]

var _spots: Array[Node3D] = []
var _takes: Array[Interactable] = []


func _ready() -> void:
	remember()
	part(DinerCounterMesh.once("dessert tray", _build), Vector3.ZERO)
	for i: int in SHOWN.size():
		var angle := i * TAU / 4.0 + PI / 4.0
		var spot := pivot(Vector3(sin(angle) * 0.115, 0.03, cos(angle) * 0.115))
		spot.scale = Vector3.ONE * SCALE
		DinerFood.draw(spot, SHOWN[i])
		_spots.append(spot)
		_takes.append(handle("Take the " + DinerCounterPlace.title_of(SHOWN[i]), Vector3(0.14, 0.11, 0.14), spot.position + Vector3(0, 0.05, 0), _take.bind(i)))
	_show()


static func _build(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.06, 0.012), Vector2(0.03, 0.02), Vector2(0.18, 0.022), Vector2(0.205, 0.026), Vector2(0.209, 0.034), Vector2(0.204, 0.036), Vector2(0.19, 0.029), Vector2(0, 0.029)], Vector3.ZERO, "chrome", Vector3.ZERO, 40)
	mesh.lathe([Vector2(0.185, 0), Vector2(0, 0.0005)], Vector3(0, 0.0296, 0), "#f7f1e2 r0.9", Vector3.ZERO, 40) # A paper doily


func capture() -> Array:
	return here.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), here.size()):
		here[i] = bool(state[i])
	_show()


func _show() -> void:
	for i: int in here.size():
		_spots[i].visible = here[i]
		DinerHopStand.enable(_takes[i], "Take the " + DinerCounterPlace.title_of(SHOWN[i]) if here[i] else "")


func _take(player: Player, which: int) -> void:
	here[which] = false
	Hands.of(player).take(DinerDish.new(SHOWN[which].duplicate(true)))
	sound("diner_counter_set", _spots[which].position, -12.0, 1.1)
	_show()
	await get_tree().create_timer(30.0, false).timeout
	if is_inside_tree():
		Diner.when_unseen(self, Vector3(0, 0.1, 0), func() -> void:
			here[which] = true
			_show())
