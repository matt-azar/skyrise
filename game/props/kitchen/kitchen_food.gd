class_name KitchenFood
extends Held
## Something to eat or drink from the fridge, the cupboards or the vending
## machine. Wrapped things are opened first. Some are better hot.

var spec: Dictionary

var _shell: MeshInstance3D
var _closed: MeshInstance3D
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
			_shell = _part("tub", _tub)
			_closed = _part("lid", _lid)
			_food = _part("fill", _fill)
		"bag":
			_shell = _part("bag", _bag)
		"bar":
			_closed = _part("bar", _bar)
			_shell = _part("wrapper", _wrapper)
			_food = _part("stub", _stub)
			_food.position.y = size.y * 0.5
		"can":
			_shell = _part("can", _can)
		"bottle":
			_shell = _part("bottle", _bottle)
			_closed = _part("cap", _cap)
		"carton":
			_shell = _part("carton", _carton)
		"box":
			_shell = _part("box", _carton_box)
		"sandwich":
			_closed = _part("wrap", _wrap)
			_food = _part("sandwich", _sandwich)
		"cup":
			_shell = _part("cup", _cup)
			_closed = _part("foil", _foil)
			_food = _part("soup", _soup)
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
		Captions.say(self, "Frozen solid. Your teeth advise against it.")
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

func _part(part_name: String, build: Callable) -> MeshInstance3D:
	var node := Kitchen.model("%s/%s" % [id, part_name], build)
	add_child(node)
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


func _tub(root: Node3D) -> void:
	const WALL := 0.002
	var clear := "#e6eaea r0.15 a0.38"
	Kitchen.box(root, Vector3(size.x, WALL, size.z), Vector3(0, WALL / 2.0, 0), clear)
	for side: float in [-1.0, 1.0]:
		Kitchen.box(root, Vector3(size.x, size.y * 0.9, WALL), Vector3(0, size.y * 0.45, side * (size.z - WALL) / 2.0), clear)
		Kitchen.box(root, Vector3(WALL, size.y * 0.9, size.z - WALL * 2), Vector3(side * (size.x - WALL) / 2.0, size.y * 0.45, 0), clear)
	# Masking tape to write on.
	Kitchen.box(root, Vector3(size.x * 0.86, float(spec.get("tape", 0.032)), 0.001), Vector3(0, float(spec.get("note_at", size.y * 0.5)), size.z / 2.0 + 0.0008), "#ece3c4 r0.9")


func _lid(root: Node3D) -> void:
	Kitchen.soft_box(root, Vector3(size.x + 0.006, size.y * 0.13, size.z + 0.006), 0.003, Vector3(0, size.y * 0.935, 0), _color(1) + " r0.4")


func _fill(root: Node3D) -> void:
	Kitchen.soft_box(root, Vector3(size.x - 0.006, size.y * 0.62, size.z - 0.006), 0.006, Vector3(0, size.y * 0.33, 0), _color() + " r0.45")
	var random := RandomNumberGenerator.new()
	random.seed = hash(String(id))
	for i: int in 16:
		var lump := random.randf_range(0.012, 0.024)
		Kitchen.ball(root, Vector3(lump, lump * 0.6, lump), Vector3(random.randf_range(-0.42, 0.42) * size.x, size.y * 0.64, random.randf_range(-0.4, 0.4) * size.z),
				_color(2 + i % (spec.colors.size() - 2)) + " r0.5", 8)


func _bag(root: Node3D) -> void:
	Kitchen.put(root, Kitchen.bag(size, _color() + " r0.32"), Vector3.ZERO)
	var face := size.z / 2.0
	Kitchen.disc(root, size.x * 0.33, 0.001, Vector3(0, size.y * 0.56, face + 0.0015), _color(1) + " r0.4", Vector3(PI / 2.0, 0, 0))
	_brand(root, size.y * 0.56, face + 0.0035, size.x * 0.58)
	Kitchen.print_on(root, spec.get("small", ""), size.y * 0.05, Vector3(0, size.y * 0.24, face * 0.86 + 0.004), _color(1), "sign", size.x * 0.7)


func _brand(root: Node3D, height: float, out: float, width: float) -> void:
	var lines := String(spec.get("brand", spec.name)).split("\n")
	var tall := minf(0.03, width * 0.32)
	for i: int in lines.size():
		Kitchen.print_on(root, lines[i], tall, Vector3(0, height + ((lines.size() - 1) / 2.0 - i) * tall * 0.95, out), _color(2), String(spec.get("font", "bold")), width)


func _bar(root: Node3D) -> void:
	Kitchen.soft_box(root, Vector3(size.x, size.y * 0.88, size.z), 0.006, Vector3(0, size.y * 0.5, 0), _color() + " r0.3")
	for end: float in [0.03, 0.97]:
		Kitchen.box(root, Vector3(size.x * 1.04, size.y * 0.06, 0.002), Vector3(0, size.y * end, 0), _color(1) + " r0.3")
	_sideways_brand(root)


func _sideways_brand(root: Node3D) -> void:
	var made := Kitchen.print_on(root, spec.get("brand", spec.name), size.x * 0.62, Vector3(0, size.y * 0.5, size.z / 2.0 + 0.0008), _color(2), String(spec.get("font", "bold")), size.y * 0.78)
	made.rotation.z = PI / 2.0


func _wrapper(root: Node3D) -> void:
	Kitchen.soft_box(root, Vector3(size.x, size.y * 0.46, size.z), 0.005, Vector3(0, size.y * 0.25, 0), _color() + " r0.3")
	for side: float in [-1.0, 1.0]:
		Kitchen.box(root, Vector3(size.x * 0.9, size.y * 0.2, 0.0012), Vector3(0, size.y * 0.44, side * size.z * 0.95), _color(1) + " r0.3", Vector3(side * 0.9, 0, 0))


func _stub(root: Node3D) -> void:
	Kitchen.soft_box(root, Vector3(size.x * 0.84, size.y * 0.44, size.z * 0.8), 0.005, Vector3(0, size.y * 0.2, 0), String(spec.get("inside", "#4a2a18")) + " r0.5")


func _can(root: Node3D) -> void:
	var out := size.x / 2.0
	Kitchen.turned(root, [Vector2(0, 0.004), Vector2(out * 0.7, 0.004), Vector2(out * 0.78, 0), Vector2(out, 0.012)], "#b8bcc0 r0.25 m0.9")
	Kitchen.turned(root, [Vector2(out, 0.012), Vector2(out, size.y * 0.3)], _color() + " r0.25 m0.3")
	Kitchen.turned(root, [Vector2(out, size.y * 0.3), Vector2(out, size.y * 0.36)], _color(1) + " r0.25 m0.3")
	Kitchen.turned(root, [Vector2(out, size.y * 0.36), Vector2(out, size.y * 0.9)], _color() + " r0.25 m0.3")
	Kitchen.turned(root, [Vector2(out, size.y * 0.9), Vector2(out * 0.84, size.y * 0.985), Vector2(out * 0.82, size.y), Vector2(out * 0.78, size.y * 0.98), Vector2(0, size.y * 0.98)], "#b8bcc0 r0.25 m0.9")
	Kitchen.box(root, Vector3(0.012, 0.0015, 0.02), Vector3(0, size.y * 0.985, 0.004), "#d0d4d8 r0.2 m0.9")
	# Flat words sit just clear of the curve.
	var lines := String(spec.get("brand", spec.name)).split("\n")
	for i: int in lines.size():
		Kitchen.print_on(root, lines[i], 0.017, Vector3(0, size.y * 0.62 - i * 0.019, out + 0.0012), _color(2), String(spec.get("font", "bold")), size.x * 0.62)


func _bottle(root: Node3D) -> void:
	var out := size.x / 2.0
	Kitchen.turned(root, [Vector2(0, 0.004), Vector2(out * 0.85, 0), Vector2(out, 0.008), Vector2(out, size.y * 0.58), Vector2(out * 0.9, size.y * 0.66),
			Vector2(out * 0.4, size.y * 0.8), Vector2(out * 0.38, size.y * 0.94), Vector2(0, size.y * 0.94)], _color() + " r0.08 a0.82")
	Kitchen.turned(root, [Vector2(out + 0.0008, size.y * 0.16), Vector2(out + 0.0008, size.y * 0.5)], _color(1) + " r0.8")
	var lines := String(spec.get("brand", spec.name)).split("\n")
	for i: int in lines.size():
		Kitchen.print_on(root, lines[i], 0.015, Vector3(0, size.y * 0.33 + ((lines.size() - 1) / 2.0 - i) * 0.017, out + 0.002), _color(2), String(spec.get("font", "bold")), size.x * 0.62)


func _cap(root: Node3D) -> void:
	Kitchen.disc(root, size.x * 0.215, size.y * 0.09, Vector3(0, size.y * 0.955, 0), _color(2) + " r0.4")


func _carton(root: Node3D) -> void:
	var body := size.y * 0.78
	Kitchen.box(root, Vector3(size.x, body, size.z), Vector3(0, body / 2.0, 0), _color() + " r0.5")
	Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-size.z / 2.0, 0), Vector2(size.z / 2.0, 0), Vector2(0.002, size.y * 0.16), Vector2(-0.002, size.y * 0.16)]),
			size.x, Blocks.material(_color() + " r0.5")), Vector3(0, body, 0), Vector3(0, PI / 2.0, 0))
	Kitchen.box(root, Vector3(size.x, size.y * 0.07, 0.004), Vector3(0, size.y * 0.965, 0), _color() + " r0.5")
	Kitchen.box(root, Vector3(size.x + 0.001, size.y * 0.12, size.z + 0.001), Vector3(0, size.y * 0.1, 0), _color(1) + " r0.5")
	_brand(root, size.y * 0.5, size.z / 2.0 + 0.001, size.x * 0.82)


func _carton_box(root: Node3D) -> void:
	Kitchen.box(root, size, Vector3(0, size.y / 2.0, 0), _color() + " r0.6")
	Kitchen.box(root, Vector3(size.x + 0.001, size.y * 0.18, size.z + 0.001), Vector3(0, size.y * 0.14, 0), _color(1) + " r0.6")
	_brand(root, size.y * 0.66, size.z / 2.0 + 0.001, size.x * 0.84)
	Kitchen.print_on(root, spec.get("small", ""), minf(size.y * 0.09, 0.016), Vector3(0, size.y * 0.14, size.z / 2.0 + 0.0015), _color(mini(3, spec.colors.size() - 1)), "sign", size.x * 0.84)


func _triangle(root: Node3D, depth: float, out: float, paint: String) -> void:
	var half := size.x / 2.0
	Kitchen.put(root, Shapes.prism(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(-half, size.y)]), depth, Blocks.material(paint)), Vector3(0, 0, out))


func _sandwich(root: Node3D) -> void:
	var slice := size.z * 0.28
	for side: float in [-1.0, 1.0]:
		_triangle(root, slice, side * size.z * 0.33, "#e9d9b0 r0.9")
	_triangle(root, size.z * 0.2, -size.z * 0.08, _color() + " r0.6")
	_triangle(root, size.z * 0.14, size.z * 0.1, _color(1) + " r0.6")


func _wrap(root: Node3D) -> void:
	_triangle(root, size.z * 1.06, 0.0, "#e6ecec r0.1 a0.25")
	Kitchen.box(root, Vector3(size.x * 0.56, 0.032, 0.001), Vector3(-size.x * 0.12, 0.028, size.z * 0.535), "#ece3c4 r0.9")


func _cup(root: Node3D) -> void:
	var out := size.x / 2.0
	Kitchen.turned(root, [Vector2(0, 0.003), Vector2(out * 0.72, 0), Vector2(out * 0.96, size.y * 0.96), Vector2(out, size.y * 0.97), Vector2(out, size.y), Vector2(out * 0.92, size.y),
			Vector2(out * 0.7, 0.006), Vector2(0, 0.006)], _color() + " r0.6")
	Kitchen.turned(root, [Vector2(out * 0.78, size.y * 0.2), Vector2(out * 0.832, size.y * 0.4)], _color(1) + " r0.6")
	var lines := String(spec.get("brand", spec.name)).split("\n")
	for i: int in lines.size():
		var words := Kitchen.print_on(root, lines[i], size.y * 0.17, Vector3(0, size.y * (0.76 - i * 0.18), out * 0.94), _color(2), String(spec.get("font", "bold")), size.x * 0.58)
		words.rotation.x = 0.1


func _foil(root: Node3D) -> void:
	Kitchen.disc(root, size.x * 0.5, 0.0015, Vector3(0, size.y + 0.0008, 0), "#c8ccd0 r0.3 m0.8")


func _soup(root: Node3D) -> void:
	var out := size.x / 2.0
	Kitchen.turned(root, [Vector2(out * 0.68, 0.008), Vector2(out * 0.88, size.y * 0.8), Vector2(0, size.y * 0.8)], String(spec.get("inside", "#e8d8b0")) + " r0.25")
