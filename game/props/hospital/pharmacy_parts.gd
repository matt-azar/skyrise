class_name HospitalPharmacyParts
extends Held
## A small enamel dish with scoops and cups of what goes into a medicine.

const MOST := 6

var parts: Array[String] = []

var _load: Node3D


func _init(with: Array[String] = []) -> void:
	super(&"hospital_pharmacy_parts", "Dish", Vector3(0.24, 0.08, 0.18))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.18, -0.3, -0.5))
	parts = with
	var node := MeshInstance3D.new()
	node.mesh = HospitalPharmacy.joined({
		"#ece9de r0.22": [[Blocks.rounded_mesh(Vector3(0.24, 0.012, 0.17), 0.005, "#ece9de r0.22"), Vector3(0, 0.006, 0)]],
		"#17307f r0.22": [[Shapes.tube(PackedVector3Array([Vector3(-0.115, 0.016, -0.08), Vector3(0.115, 0.016, -0.08), Vector3(0.115, 0.016, 0.08), Vector3(-0.115, 0.016, 0.08), Vector3(-0.115, 0.016, -0.08)]), 0.005, null, 6), Vector3.ZERO]],
	})
	add_child(node)
	_show()


func add(what: String) -> bool:
	if what in parts or parts.size() >= MOST:
		return false
	parts.append(what)
	_show()
	return true


func _show() -> void:
	title = ", ".join(PackedStringArray(parts)).capitalize() if not parts.is_empty() else "Empty dish"
	if _load != null:
		remove_child(_load)
		_load.queue_free()
	_load = Node3D.new()
	add_child(_load)
	for i: int in parts.size():
		lay(_load, parts[i], Vector3((i % 3 - 1) * 0.072, 0.012, 0.036 if i < 3 else -0.036))
	if is_inside_tree():
		Blocks.light_from_probes(_load)


## A heap of something dry, or a small cup of something wet.
static func lay(onto: Node3D, what: String, at: Vector3, size := 1.0) -> void:
	var color := "#" + HospitalPharmacy.part_color(what).to_html(false)
	var node := Node3D.new()
	node.position = at
	node.scale = Vector3.ONE * size
	onto.add_child(node)
	var heap := MeshInstance3D.new()
	node.add_child(heap)
	if HospitalPharmacy.is_wet(what):
		heap.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.026, 0.036), Vector2(0.023, 0.036), Vector2(0.017, 0.004), Vector2(0, 0.004)]), Blocks.material("#ece9de r0.22"), 14)
		var inside := MeshInstance3D.new()
		inside.mesh = Blocks.cylinder_mesh(Vector3(0.046, 0.002, 0.046), color + " r0.08")
		inside.position.y = 0.03
		node.add_child(inside)
	else:
		heap.mesh = Shapes.sphere(Vector3(0.056, 0.034, 0.05), Blocks.material(color + " r0.9"), 12)
		heap.position.y = 0.004
		for i: int in 5:
			var bit := MeshInstance3D.new()
			bit.mesh = Shapes.sphere(Vector3(0.012, 0.009, 0.011), Blocks.material(color + " r0.9"), 6)
			bit.position = Vector3(cos(i * 2.4) * 0.018, 0.017 - 0.001 * i, sin(i * 2.4) * 0.016)
			node.add_child(bit)
	for child: Node in node.get_children():
		(child as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Puts a part in the player's dish, giving them one if they have none.
static func gather(player: Player, what: String) -> bool:
	var hands := Hands.of(player)
	var dish := hands.item as HospitalPharmacyParts
	if dish == null:
		dish = new()
		hands.take(dish)
	var added := dish.add(what)
	hands.describe()
	return added
