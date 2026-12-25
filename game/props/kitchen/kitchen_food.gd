class_name KitchenFood
extends Held
## Something to eat or drink from the fridge, the cupboards or the vending
## machine. Wrapped things are opened first. Some are better hot.

## The sizes the models were made at.
const TUB := Vector3(0.18, 0.08, 0.13)
const BOTTLE := Vector3(0.062, 0.21, 0.062)
const POT := Vector3(0.09, 0.1, 0.09)
const FILLINGS: Dictionary[String, String] = {"curry": "FillCurry", "salad": "FillSalad", "soup": "FillSoup", "snowball": "Snowball",
		"yogurt": "PotCream", "ice_cream": "PotIce", "noodles": "PotNoodles"}

var spec: Dictionary

var _shell: Node3D
var _closed: Node3D
var _food: Node3D


func _init(food: String = "apple") -> void:
	spec = Kitchen.data().food[food]
	var wide: Array = spec.size
	super(StringName("food:" + food), spec.name, Vector3(wide[0], wide[1], wide[2]))
	data = {"bites": int(spec.get("bites", 4)), "open": not _is_wrapped(), "hot": false}
	pose = Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, 0.15), Vector3(0.17, -0.2 - size.y * 0.6, -0.48))
	on_use = _use
	match String(spec.shape):
		"apple", "cake":
			_add_model()
		"tub":
			_shell = _part("tub", _tape, "Tub", TUB, {"clear": "#e6eaea r0.15 a0.38"})
			_closed = _part("lid", Callable(), "Lid", TUB, {"c1": _color(1) + " r0.4"})
			_food = _part("fill", Callable(), FILLINGS[food], TUB)
		"bag":
			_shell = _part("bag", _bag_words, "Bag", Vector3(0.12, 0.165, 0.055), {"c0": _color() + " r0.32"})
		"bar":
			const BAR := Vector3(0.046, 0.15, 0.022)
			var foil := {"c0": _color() + " r0.3", "c1": _color(1) + " r0.3"}
			_closed = _part("bar", _bar_words, "Bar", BAR, foil)
			_shell = _part("wrapper", Callable(), "Wrapper", BAR, foil)
			_food = _part("stub", Callable(), "Stub", BAR, {"c0": String(spec.get("inside", "#4a2a18")) + " r0.45"})
			_food.position.y = size.y * 0.44
		"can":
			_shell = _part("can", _round_words.bind(0.017, size.y * 0.6, size.x / 2.0 + 0.0012), "Can", Vector3(0.066, 0.12, 0.066),
					{"c0": _color() + " r0.25 m0.3", "c1": _color(1) + " r0.25 m0.3"})
		"bottle":
			_shell = _part("bottle", _round_words.bind(0.015, size.y * 0.33, size.x / 2.0 + 0.0002), "Bottle", BOTTLE, {"clear": _color() + " r0.08 a0.82", "c1": _color(1) + " r0.5"})
			_closed = _part("cap", Callable(), "Cap", BOTTLE, {"c0": _color(2) + " r0.4"})
		"carton":
			_shell = _part("carton", _carton_words, "Carton", Vector3(0.075, 0.2, 0.075), {"c0": _color() + " r0.5", "c1": _color(1) + " r0.5"})
		"box":
			var tin := String(spec.empty) == "tin"
			_shell = _part("box", _box_words, "Tin" if tin else "Box", Vector3(0.2, 0.07, 0.13) if tin else Vector3(0.17, 0.26, 0.06),
					{"c0": _color() + (" r0.35 m0.3" if tin else " r0.6"), "c1": _color(1) + " r0.5"})
		"sandwich":
			_closed = _part("wrap", _wrap)
			_food = _part("sandwich", Callable(), "Sandwich", Vector3(0.12, 0.12, 0.05))
		"cup":
			_shell = _part("cup", _pot_words, "Pot", POT, {"c0": _color() + " r0.6", "c1": _color(1) + " r0.6"})
			_closed = _part("foil", Callable(), "Foil", POT)
			_food = _part("soup", Callable(), FILLINGS[food], POT)
	if spec.has("note"): # Somebody wrote on it.
		var note := Label3D.new()
		note.text = spec.note
		note.font = Lettering.font("hand")
		note.font_size = 48
		note.pixel_size = float(spec.get("note_size", 0.018)) / 48.0
		note.line_spacing = -14.0
		note.modulate = Color("20242c")
		note.outline_size = 0
		note.shaded = true
		note.double_sided = false
		note.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		note.position = Vector3(float(spec.get("note_x", 0.0)), float(spec.get("note_at", size.y * 0.5)), size.z / 2.0 + 0.0022)
		add_child(note)
	show_state()


func _is_wrapped() -> bool:
	return not String(spec.shape) in ["apple", "cake"]


func can_heat() -> bool:
	return data.bites > 0


func heat() -> void:
	data.hot = true
	data.erase("tasted") # It tastes different now.
	show_state()


func go_cold() -> void:
	data.hot = false
	show_state()


func _use(player: Player) -> void:
	var left: int = data.bites
	if left <= 0:
		return
	var drinks: bool = spec.get("drink", false)
	if not data.open:
		data.open = true
		Sounds.play(player.camera, String(spec.get("opens", "wrapper")), Vector3(0, -0.15, -0.35), -8.0, randf_range(0.95, 1.05))
		show_state()
		return
	if spec.get("frozen", false) and not data.hot:
		Sounds.play(player.camera, "click", Vector3(0, -0.1, -0.3), -8.0, 0.7)
		Captions.say(self, "It is frozen solid.")
		return
	if not data.get("tasted", false):
		data.tasted = true
		Captions.say(self, spec.get("hot_taste", spec.taste) if data.hot else spec.taste)
	data.bites = left - 1
	if not spec.get("silent", false):
		Sounds.play(player.camera, "slurp" if drinks else "bite", Vector3(0, -0.1, -0.3), float(spec.get("loud", -8.0)), randf_range(0.9, 1.1))
	if left == 1:
		data.hot = false
		Facts.announce(&"device_used", "ate:" + String(id).get_slice(":", 1))
		if not _is_wrapped() or String(spec.shape) == "sandwich":
			Hands.of(player).discard()
			return
	show_state()


## Makes the look and the words match `data`.
func show_state() -> void:
	var left: int = data.bites
	var share := float(left) / float(int(spec.get("bites", 4)))
	var opened: bool = data.open
	if _closed != null:
		_closed.visible = not opened
	match String(spec.shape):
		"bar":
			_shell.visible = opened
			_food.visible = opened and left > 0
			_food.scale.y = maxf(share, 0.05)
		"tub", "cup":
			_food.visible = left > 0
			_food.scale.y = maxf(share, 0.05)
		"sandwich", "apple", "cake":
			_food.scale = Vector3.ONE * (0.55 + 0.45 * share)
		"bag":
			_shell.scale = Vector3(1, 1, 0.35 + 0.65 * share)
	var called: String = spec.name
	if left <= 0:
		title = "Empty " + String(spec.get("empty", "wrapper"))
		verb = ""
	else:
		title = called if not data.hot else "Hot " + (called.to_lower() if spec.get("plain", false) else called)
		verb = "Open" if not opened else "Drink" if spec.get("drink", false) else "Eat"
	if data.hot and left > 0:
		if not has_node(^"Steam"):
			Kitchen.warm(self, size.y)
	else:
		Kitchen.cool(self)
	var hands := get_parent() as Hands
	if hands != null and hands.item == self:
		hands.describe()


# Looks. Each is built once and shared by every copy.

## Words are printed on by `build`. `shape` is the model beneath them.
func _part(part_name: String, build: Callable, shape := "", drawn := Vector3.ONE, paints: Dictionary = {}) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	if build.is_valid():
		node.add_child(Kitchen.model("%s/%s" % [id, part_name], build))
	if not shape.is_empty():
		Kitchen.shaped(node, shape, size / drawn, paints)
	return node


func _add_model() -> void:
	_food = (load(FoodCourt.MODELS + ("food_apple_01/food_apple_01.gltf" if spec.shape == "apple" else "carrot_cake/carrot_cake.gltf")) as PackedScene).instantiate() as Node3D
	_food.scale = Vector3.ONE * float(spec.get("scale", 1.0))
	var holder := Node3D.new()
	holder.add_child(_food)
	add_child(holder)
	_food = holder
	Blocks.light_from_probes(self)


func _color(which := 0) -> String:
	return spec.colors[which]


# Masking tape to write on.
func _tape(root: Node3D) -> void:
	Kitchen.box(root, Vector3(size.x * 0.8, float(spec.get("tape", 0.032)), 0.001), Vector3(0, float(spec.get("note_at", size.y * 0.5)), size.z / 2.0 + 0.0008), "#ece3c4 r0.9")


func _bag_words(root: Node3D) -> void:
	var face := size.z * 0.555 # The model bulges a little past its size.
	Kitchen.disc(root, size.x * 0.33, 0.001, Vector3(0, size.y * 0.56, face + 0.0015), _color(1) + " r0.4", Vector3(PI / 2.0, 0, 0))
	_brand(root, size.y * 0.56, face + 0.0035, size.x * 0.58)
	Kitchen.print_on(root, spec.get("small", ""), size.y * 0.05, Vector3(0, size.y * 0.24, face * 0.86 + 0.004), _color(1), "sign", size.x * 0.7)


func _brand(root: Node3D, height: float, out: float, width: float) -> void:
	var lines := String(spec.get("brand", spec.name)).split("\n")
	var tall := minf(0.03, width * 0.32)
	for i: int in lines.size():
		Kitchen.print_on(root, lines[i], tall, Vector3(0, height + ((lines.size() - 1) / 2.0 - i) * tall * 0.95, out), _color(2), String(spec.get("font", "bold")), width)


func _bar_words(root: Node3D) -> void:
	var made := Kitchen.print_on(root, spec.get("brand", spec.name), size.x * 0.56, Vector3(0, size.y * 0.5, size.z / 2.0 + 0.0008), _color(2), String(spec.get("font", "bold")), size.y * 0.5)
	made.rotation.z = PI / 2.0


## Flat words sit just clear of a curve.
func _round_words(root: Node3D, tall: float, middle: float, out: float) -> void:
	var lines := String(spec.get("brand", spec.name)).split("\n")
	for i: int in lines.size():
		Kitchen.print_on(root, lines[i], tall, Vector3(0, middle + ((lines.size() - 1) / 2.0 - i) * tall * 1.12, out), _color(2), String(spec.get("font", "bold")), size.x * 0.62)


func _carton_words(root: Node3D) -> void:
	_brand(root, size.y * 0.46, size.z / 2.0 + 0.001, size.x * 0.82)


func _box_words(root: Node3D) -> void:
	var out := size.z * (0.504 if String(spec.empty) == "tin" else 0.531) + 0.0008
	_brand(root, size.y * (0.4 if String(spec.empty) == "tin" else 0.6), out, size.x * 0.84)
	Kitchen.print_on(root, spec.get("small", ""), minf(size.y * 0.09, 0.016), Vector3(0, size.y * 0.142, out), _color(mini(3, spec.colors.size() - 1)), "sign", size.x * 0.84)


func _wrap(root: Node3D) -> void:
	var half := size.x / 2.0
	Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(-half, size.y)]), size.z * 1.06, Blocks.material("#e6ecec r0.1 a0.25")), Vector3.ZERO)
	Kitchen.box(root, Vector3(size.x * 0.56, 0.032, 0.001), Vector3(-size.x * 0.12, 0.028, size.z * 0.524), "#ece3c4 r0.9")


func _pot_words(root: Node3D) -> void:
	var out := size.x / 2.0
	var lines := String(spec.get("brand", spec.name)).split("\n")
	for i: int in lines.size():
		var words := Kitchen.print_on(root, lines[i], size.y * 0.17, Vector3(0, size.y * (0.74 - i * 0.18), out * 0.94), _color(2), String(spec.get("font", "bold")), size.x * 0.5)
		words.rotation.x = 0.1
