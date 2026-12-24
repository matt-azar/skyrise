class_name DinerTray
extends Held
## A steel tray with up to six dishes. `data` is {"dishes": [each dish's data]}.

const ID := &"diner_tray"
const MOST := 6
const SIZE := Vector2(0.52, 0.36)

var _spots: Array[Node3D] = []


func _init(contents: Dictionary = {}) -> void:
	super(ID, "Tray", Vector3(SIZE.x, 0.05, SIZE.y))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.36, -0.58))
	data = contents
	data.get_or_add("dishes", [])
	mass = 1.2
	show_it()


func dishes() -> Array:
	return data.dishes


## False if the tray is full.
func add(dish: Dictionary) -> bool:
	if dishes().size() >= MOST:
		return false
	dishes().append(dish)
	show_it()
	return true


## Takes the last dish off. Empty if there is none.
func take_last() -> Dictionary:
	if dishes().is_empty():
		return {}
	var dish: Dictionary = dishes().pop_back()
	show_it()
	return dish


## Lets the dishes slide a little, in meters along the tray.
func slide(amount: Vector2) -> void:
	for i: int in _spots.size():
		_spots[i].position = _place(i) + Vector3(amount.x, 0, amount.y)


func _place(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.165, 0.013, -0.08 if i < 3 else 0.085)


func show_it() -> void:
	for child: Node in get_children():
		child.free()
	_spots.clear()
	var steel := Blocks.material("#c3c8cb r0.28 m0.9")
	var bed := Blocks.add_mesh(self, "Bed", Blocks.rounded_mesh(Vector3(SIZE.x, 0.012, SIZE.y), 0.005, "#c3c8cb r0.28 m0.9"), Vector3(0, 0.006, 0))
	bed.material_override = steel
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(self, "Long", Blocks.box_mesh(Vector3(SIZE.x, 0.022, 0.008), "#c3c8cb r0.28 m0.9"), Vector3(0, 0.018, side * SIZE.y / 2.0))
		Blocks.add_mesh(self, "Short", Blocks.box_mesh(Vector3(0.008, 0.022, SIZE.y), "#c3c8cb r0.28 m0.9"), Vector3(side * SIZE.x / 2.0, 0.018, 0))
	var words: Array[String] = []
	for i: int in dishes().size():
		var spot := Node3D.new()
		spot.position = _place(i)
		spot.scale = Vector3.ONE * 0.72
		add_child(spot)
		_spots.append(spot)
		DinerFood.draw(spot, dishes()[i])
		words.append(String((dishes()[i] as Dictionary).get("title", Diner.item(dishes()[i].get("item", "")).get("title", "Plate"))).to_lower())
	title = "Tray" if words.is_empty() else "Tray: " + ", ".join(words)
	if is_inside_tree():
		Blocks.light_from_probes(self)
