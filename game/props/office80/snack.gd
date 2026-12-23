class_name Office80Snack
extends Held
## A snack from the machine, or a lunch from the fridge. F opens it, then takes
## a bite. The empty wrapper stays in the hand until it is thrown away.

const CELL := Vector2i(320, 480)
const ACROSS := 8
## Size of each shape, and how much of its cell in the sheet it covers.
const SHAPES: Dictionary[String, Array] = {
	"bag": [Vector3(0.112, 0.165, 0.055), Vector2(320, 471)],
	"pack": [Vector3(0.088, 0.115, 0.034), Vector2(320, 418)],
	"bar": [Vector3(0.05, 0.15, 0.024), Vector2(150, 450)],
	"roll": [Vector3(0.036, 0.1, 0.026), Vector2(150, 417)],
}
const BITES := 4

static var _shelf: Array = []

var bites := BITES
var opened := false

var _product: Dictionary
var _pack: MeshInstance3D
var _food: MeshInstance3D


static func products() -> Array:
	if _shelf.is_empty():
		_shelf = Office80Breaks.table("breaks_snacks").snacks
	return _shelf


static func sheet(from: Node) -> StandardMaterial3D:
	var material := Office80Breaks.printed(from, "snacks", Vector2i(CELL.x * ACROSS, CELL.y * 3), Office80SnackArt.sheet, 0.2)
	material.roughness = 0.32
	material.metallic = 0.12
	return material


static func size_of(product: Dictionary) -> Vector3:
	return SHAPES[String(product.shape)][0]


static func cell(index: int) -> Rect2:
	var covered: Vector2 = SHAPES[String(products()[index].shape)][1]
	var whole := Vector2(CELL.x * ACROSS, CELL.y * 3)
	return Rect2(Vector2(index % ACROSS, index / ACROSS) * Vector2(CELL) / whole, covered / whole)


static func mesh_of(from: Node, index: int, full := 1.0, torn := false) -> ArrayMesh:
	var product: Dictionary = products()[index]
	var bar: bool = product.shape != "bag"
	return Office80Breaks.wrapper(size_of(product), cell(index), sheet(from), full, torn, 0.28 if bar else 0.55)


static func make(from: Node, index: int) -> Office80Snack:
	var product: Dictionary = products()[index]
	var snack := Office80Snack.new(&"office80_snack", String(product.name), size_of(product))
	snack._product = product
	snack.data["snack"] = index
	snack.mass = 0.08
	snack.verb = "Open"
	snack.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.25, 0.05)), Vector3(0.17, -0.18 - size_of(product).y * 0.4, -0.4))
	snack._pack = MeshInstance3D.new()
	snack._pack.mesh = mesh_of(from, index)
	snack.add_child(snack._pack)
	snack.on_use = snack._eat
	return snack


func _eat(player: Player) -> void:
	var index: int = data.snack
	var from := player.camera
	if not opened:
		opened = true
		verb = "Eat"
		Sounds.play(from, "office80_wrapper", Vector3(0, -0.15, -0.35), -8.0)
		_show_food(index)
	else:
		bites -= 1
		Sounds.play(from, "bite" if _product.kind in ["chips", "puffs", "corn", "nuts"] else "office80_chew", Vector3(0, -0.1, -0.2), -10.0, randf_range(0.9, 1.05))
		if bites == BITES - 1:
			Captions.say(player, String(_product.line))
		_show_food(index)
		if bites <= 0:
			Facts.put("office80.snacks_eaten", int(Facts.value("office80.snacks_eaten", 0)) + 1)
			var empty := Held.new(&"office80_wrapper", "Empty wrapper", Vector3(size.x, 0.02, size.y))
			var skin := MeshInstance3D.new()
			skin.mesh = mesh_of(player, index, 0.25, true)
			empty.add_child(skin)
			skin.transform = Transform3D(Basis.from_euler(Vector3(-1.45, 0.2, 0)), Vector3(0, 0.012, size.y / 2.0))
			empty.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.17, -0.2, -0.42))
			empty.mass = 0.02
			Hands.of(player).discard()
			Hands.of(player).take(empty)
			Sounds.play(from, "office80_wrapper", Vector3(0, -0.15, -0.35), -14.0, 1.2)
			return
	Hands.of(player).describe()


## The torn pack, with what is left showing at the top.
func _show_food(index: int) -> void:
	var left := float(bites) / BITES
	var shape := size
	_pack.mesh = mesh_of(self if is_inside_tree() else _pack, index, lerpf(0.45, 0.95, left), true)
	if _food == null:
		_food = MeshInstance3D.new()
		add_child(_food)
	var paint := String(_product.food)
	if _product.shape == "bag" or _product.shape == "pack":
		var bits: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = index
		for i: int in roundi(9 * left):
			var chip := Shapes.sphere(Vector3(0.034, 0.006 if _product.kind == "chips" else 0.02, 0.028), Blocks.material(paint), 8)
			bits.append([chip, Office80Breaks.at(rng.randf_range(-0.32, 0.32) * shape.x, shape.y * lerpf(0.6, 0.94, left) + rng.randf_range(-0.01, 0.014), rng.randf_range(-0.2, 0.2) * shape.z, Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0))])
		_food.mesh = Office80Breaks.join(bits) if not bits.is_empty() else null
	else:
		var tall := shape.y * lerpf(0.35, 1.12, left)
		var lump := Blocks.rounded_mesh(Vector3(shape.x * 0.8, tall, shape.z * 0.85), 0.006, paint)
		_food.mesh = lump
		_food.position.y = tall / 2.0 + 0.004
		_pack.scale = Vector3(1, 0.62, 1)
