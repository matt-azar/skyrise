class_name VaultBoxWall
extends Prop
## A bank of safe deposit boxes, all drawn at once. Every one answers when tried.
## Those named in data/basement_vault/boxes.json need the guard's lock turned
## (VaultGuardLock) and their own key in hand. Of the rest, one in eleven is not
## locked at all.

const BOXES := "res://data/basement_vault/boxes.json"
const PLANE := 0.32 # How far the fronts stand out from the wall.
const DOOR := 0.012
const CARCASS := "#2a2723 r0.6 m0.5"

@export var columns := 14
@export var rows := 14
@export var first := 401
@export var box_width := 0.27
@export var box_height := 0.135
@export var bottom := 0.32
@export var metal := Color(0.62, 0.5, 0.33)
@export var polish := 0.34

## The number of each open box.
var opened: Array[int] = []

var _fronts: MultiMeshInstance3D
var _handle: Interactable
var _out: Dictionary[int, Node3D] = {}
var _looked := -1

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(BOXES)
	return _data


func _ready() -> void:
	remember()
	add_to_group(&"vault_box_walls")
	var wide := columns * box_width
	var high := rows * box_height
	box(Vector3(wide, high, PLANE - 0.02), Vector3(0, bottom + high / 2.0, (PLANE - 0.02) / 2.0), CARCASS)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.05, bottom + high + 0.08, PLANE + 0.03), Vector3(side * (wide / 2.0 + 0.025), (bottom + high + 0.08) / 2.0, (PLANE + 0.03) / 2.0), "vault_bronze")
	box(Vector3(wide + 0.1, 0.08, PLANE + 0.05), Vector3(0, bottom + high + 0.04, (PLANE + 0.05) / 2.0), "vault_bronze")
	box(Vector3(wide, bottom, PLANE + 0.02), Vector3(0, bottom / 2.0, (PLANE + 0.02) / 2.0), "marble_black")
	BarMesh.merge(self)
	Blocks.add_shape(self, "Solid", Vector3(wide + 0.1, bottom + high + 0.08, PLANE), Vector3(0, (bottom + high + 0.08) / 2.0, PLANE / 2.0))
	_fronts = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _front_mesh()
	many.instance_count = columns * rows
	_fronts.multimesh = many
	_fronts.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_fronts)
	for i: int in columns * rows:
		many.set_instance_custom_data(i, Color(first + i, 0, 0, 0))
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, _place(i)))
	_handle = handle("", Vector3(wide, high, 0.02), Vector3(0, bottom + high / 2.0, PLANE + 0.012), func(_player: Player) -> void: try_box(pointed()))


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	for number: Variant in state as Array:
		_open(int(number), true)


func has_box(number: int) -> bool:
	return number >= first and number < first + columns * rows


## Where a box's front is, in this prop's terms.
func spot(number: int) -> Vector3:
	return _place(number - first)


## The number of the box the player looks at, or -1.
func pointed() -> int:
	var at := VaultKit.gaze(self, PLANE)
	var column := floori((at.x + columns * box_width / 2.0) / box_width)
	var row := rows - 1 - floori((at.y - bottom) / box_height)
	return first + row * columns + column if at.is_finite() and column >= 0 and column < columns and row >= 0 and row < rows else -1


func try_box(number: int) -> void:
	if number < 0:
		return
	if number in opened:
		_shut(number)
		return
	var entry: Dictionary = data().boxes.get(str(number), {})
	if entry.is_empty():
		if number % 11 == 4:
			_open(number)
		else:
			_refuse(number, ["Shut, and it means it.", "Two locks. Neither is yours.", "Locked. It rings hollow.", "Locked. Something shifts inside."][number % 4])
	elif not VaultGuardLock.is_turned(self):
		_refuse(number, "The guard's lock is still set. That key comes first.")
	elif Hands.has(self, "vault_key") and _key_number() == number:
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).discard()
		Facts.put(VaultKey.USED % number)
		sound("vault_key", spot(number), -4.0)
		_open(number)
	elif Hands.has(self, "vault_key"):
		_refuse(number, "Key %d does not fit box %d." % [_key_number(), number])
	else:
		_refuse(number, "Box %d. The guard's half is open. It wants its own key." % number)


func _physics_process(_delta: float) -> void:
	if not VaultKit.near(self, columns * box_width / 2.0 + 3.0):
		return
	var number := pointed()
	if number == _looked and not Hands.has(self, "vault_key"):
		return
	_looked = number
	if number < 0:
		_handle.prompt = ""
	elif number in opened:
		_handle.prompt = "Close box %d" % number
	elif _key_number() == number:
		_handle.prompt = "Unlock box %d" % number
	else:
		_handle.prompt = "Try box %d" % number


func _key_number() -> int:
	var held := Hands.carried(self)
	return int(held.data["box"]) if held != null and held.data.has("box") else -1


func _refuse(number: int, says: String) -> void:
	sound("hotel_locked", spot(number), -12.0, randf_range(0.95, 1.15))
	Captions.say(self, says)


func _open(number: int, instant := false) -> void:
	if not has_box(number) or number in opened:
		return
	opened.append(number)
	_looked = -1
	var at := spot(number)
	_fronts.multimesh.set_instance_transform(number - first, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), at))
	var made := pivot(at)
	_out[number] = made
	box(Vector3(box_width - 0.012, box_height - 0.012, 0.002), Vector3(0, 0, -0.003), "#060606 r1", made)
	var hinge := pivot(Vector3(-box_width / 2.0 + 0.004, 0, 0.002), made)
	var front := MultiMeshInstance3D.new()
	front.multimesh = MultiMesh.new()
	front.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	front.multimesh.use_custom_data = true
	front.multimesh.mesh = _front_mesh()
	front.multimesh.instance_count = 1
	front.multimesh.set_instance_custom_data(0, Color(number, 0, 0, 0))
	front.position.x = box_width / 2.0 - 0.004
	hinge.add_child(front)
	var tray := pivot(Vector3(0, -box_height / 2.0 + 0.014, 0), made)
	_build_tray(tray, number)
	if not instant:
		sound("vault_box_open", at, -5.0)
		var entry: Dictionary = data().boxes.get(str(number), {})
		Captions.say(self, String(entry.get("says", _plain_words(number))), 5.0)
		var tween := create_tween()
		tween.tween_property(hinge, "rotation:y", deg_to_rad(-118), 0.4).set_trans(Tween.TRANS_SINE)
		tween.tween_property(tray, "position:z", 0.2, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		hinge.rotation.y = deg_to_rad(-118)
		tray.position.z = 0.2


func _shut(number: int) -> void:
	opened.erase(number)
	_looked = -1
	sound("vault_box_shut", spot(number), -6.0)
	if _out.has(number):
		_out[number].queue_free()
		_out.erase(number)
	_fronts.multimesh.set_instance_transform(number - first, Transform3D(Basis.IDENTITY, spot(number)))
	if data().boxes.has(str(number)): # The key turns up on its hook again.
		Facts.put(VaultKey.USED % number, false)


func _plain_words(number: int) -> String:
	var plain: Array = data().plain
	return String(plain[(number * 7) % plain.size()])


## A tin tray, and what was left in it.
func _build_tray(tray: Node3D, number: int) -> void:
	var wide := box_width - 0.03
	var deep := 0.24
	box(Vector3(wide, 0.004, deep), Vector3(0, 0, -deep / 2.0 + 0.04), "#4c5250 r0.45 m0.6", tray)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.004, 0.03, deep), Vector3(side * wide / 2.0, 0.015, -deep / 2.0 + 0.04), "#4c5250 r0.45 m0.6", tray)
	box(Vector3(wide, 0.03, 0.004), Vector3(0, 0.015, 0.04), "#4c5250 r0.45 m0.6", tray)
	BarMesh.merge(tray)
	var entry: Dictionary = data().boxes.get(str(number), {})
	if entry.has("doc"):
		var page := (load("res://game/props/document.tscn") as PackedScene).instantiate() as Document
		page.name = "Page%d" % number
		page.text = "basement_vault/" + String(entry.doc)
		page.scale = Vector3.ONE * 0.62
		tray.add_child(page)
		page.position = Vector3(0.0, 0.008, -0.045)
		page.collision_layer = Interactable.LAYER
	if entry.has("thing"):
		_thing(tray, String(entry.thing))
	Blocks.light_from_probes(tray)


func _thing(tray: Node3D, what: String) -> void:
	var at := Vector3(wide_side(), 0.004, 0.0)
	match what:
		"corn":
			lathe([Vector2(0, 0), Vector2(0.014, 0.01), Vector2(0.017, 0.05), Vector2(0.008, 0.12), Vector2(0, 0.13)], at + Vector3(0, 0.016, 0.03), "#d9a531 r0.5", tray).rotation.x = -PI / 2.0
		"coins":
			for i: int in 9:
				cylinder(0.011, 0.002, at + Vector3(randf_range(-0.02, 0.02), 0.002 + i * 0.001, randf_range(-0.06, 0.02)), "#c9a24a r0.3 m1", tray)
		"watch":
			cylinder(0.022, 0.007, at + Vector3(0, 0.005, -0.02), "hotel_brass", tray)
			cylinder(0.019, 0.001, at + Vector3(0, 0.009, -0.02), "#efe7cf r0.4 g0.1", tray)
		"mask":
			box(Vector3(0.09, 0.035, 0.006), at + Vector3(-0.02, 0.016, -0.03), "#1b1b1e r0.4", tray)
			for side: float in [-1.0, 1.0]:
				ball(0.011, at + Vector3(-0.02 + side * 0.021, 0.018, -0.026), "#efe6d0 r0.6", tray)
		"card":
			box(Vector3(0.05, 0.001, 0.075), at + Vector3(-0.02, 0.003, -0.03), "#f2ead6 r0.5", tray)
			box(Vector3(0.012, 0.0012, 0.012), at + Vector3(-0.02, 0.0034, -0.03), "#a02c28 r0.5", tray)
		"fork":
			for side: float in [-1.0, 1.0]:
				box(Vector3(0.004, 0.004, 0.07), at + Vector3(side * 0.008, 0.006, -0.05), "steel", tray)
			box(Vector3(0.02, 0.004, 0.004), at + Vector3(0, 0.006, -0.015), "steel", tray)
			box(Vector3(0.005, 0.005, 0.04), at + Vector3(0, 0.006, 0.006), "steel", tray)
		"umbrella":
			lathe([Vector2(0, 0), Vector2(0.012, 0.02), Vector2(0.016, 0.1), Vector2(0.004, 0.16)], at + Vector3(-0.03, 0.018, 0.03), "#23402f r0.8", tray).rotation.x = -PI / 2.0
		"ice":
			rounded(Vector3(0.05, 0.045, 0.05), 0.006, at + Vector3(-0.02, 0.024, -0.03), "#dff2f8 r0.05 a0.45", tray)
		"sandwich":
			rounded(Vector3(0.075, 0.035, 0.06), 0.008, at + Vector3(-0.01, 0.02, -0.04), "#d8cfae r0.8", tray)
			cylinder(0.008, 0.045, at + Vector3(-0.01, 0.012, 0.012), "#a03028 r0.4", tray).rotation.z = PI / 2.0


func wide_side() -> float:
	return box_width / 2.0 - 0.045


func _place(index: int) -> Vector3:
	@warning_ignore("integer_division")
	var row := index / columns
	return Vector3((index % columns + 0.5) * box_width - columns * box_width / 2.0, bottom + (rows - row - 0.5) * box_height, PLANE - DOOR / 2.0)


func _front_mesh() -> Mesh:
	return BarMesh.shared("vault box %s %s %s %s" % [box_width, box_height, metal, polish], func() -> Mesh:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(box_width - 0.003, box_height - 0.003, DOOR)
		var material := ShaderMaterial.new()
		material.shader = load("res://game/props/basement/vault/box_door.gdshader") as Shader
		material.set_shader_parameter(&"digits", load(VaultKit.PICTURES + "digits.png"))
		material.set_shader_parameter(&"metal", metal)
		material.set_shader_parameter(&"polish", polish)
		material.set_shader_parameter(&"size", Vector2(box_width - 0.003, box_height - 0.003))
		mesh.material = material
		return mesh)
