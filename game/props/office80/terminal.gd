extends Prop
## A Tessera terminal: a picture tube, a keyboard as thick as a dictionary, and
## a cable. The origin is where it rests on a desk.

const KEYS := "res://data/office80/keyboard.json"
const KEY_HEIGHT := 0.0095
const KEYBOARD := Vector3(0, 0.0445, 0.215)
const KEYBOARD_TILT := 0.105
const FACE := Vector3(0, 0.232, 0.052)
const LEAN := 0.1
const TINTS := {"amber": "ff9e10", "green": "62f08a"}

@export_enum("amber", "green") var phosphor := "amber"

var screen: Office80Screen

var _keys: MultiMesh
var _places: Array[Transform3D] = []
var _by_label: Dictionary[String, int] = {}


func _ready() -> void:
	screen = Office80Screen.new()
	screen.name = "Screen"
	screen.tint = Color(String(TINTS[phosphor]))
	screen.position = FACE
	screen.rotation.x = -LEAN
	add_child(screen)
	_make_keyboard()
	# The keyboard can be pointed at too.
	Blocks.add_shape(screen, "Reach", Vector3(0.44, 0.08, 0.2), screen.transform.affine_inverse() * (KEYBOARD + Vector3.UP * 0.01))
	screen.key_pressed.connect(_press)
	var glow := lamp(Vector3(0, 0.23, 0.2), screen.tint, 0.16, 0.9)
	glow.light_specular = 0.0
	glow.distance_fade_begin = 8.0
	glow.distance_fade_length = 3.0


func _make_keyboard() -> void:
	var layout := Building.read_json(KEYS)
	var unit := float(layout.unit)
	var board := pivot(KEYBOARD)
	board.rotation.x = KEYBOARD_TILT
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.use_colors = true
	_keys.mesh = _key_cap(unit)
	_keys.instance_count = (layout.keys as Array).size()
	for i: int in _keys.instance_count:
		var key: Array = layout.keys[i] # x, z, width, dark, label
		var stretch := (float(key[2]) * unit - 0.0022) / (unit - 0.0022)
		var place := Transform3D(Basis.from_scale(Vector3(stretch, 1, 1)), Vector3(key[0], 0, key[1]))
		_places.append(place)
		_keys.set_instance_transform(i, place)
		_keys.set_instance_color(i, Color("6d5a48") if int(key[3]) == 1 else Color("d9cfb4"))
		var label: String = {"ENTER": "Enter", "BACK": "Backspace", "": "Space", "SHIFT": "Shift", "TAB": "Tab", "ESC": "Escape",
				"-": "Minus", "=": "Equal", "[": "BracketLeft", "]": "BracketRight", "\\": "BackSlash", ";": "Semicolon", "'": "Apostrophe",
				",": "Comma", ".": "Period", "/": "Slash"}.get(key[4], key[4])
		_by_label.get_or_add(label, i)
	var caps := MultiMeshInstance3D.new()
	caps.multimesh = _keys
	caps.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	caps.visibility_range_end = 14.0
	board.add_child(caps)
	var print_on := QuadMesh.new()
	print_on.size = Vector2(layout.size[0], layout.size[1])
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = load("res://art/textures/office80_keys.png")
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.roughness = 0.6
	print_on.material = ink
	var legends := part(print_on, Vector3(0, KEY_HEIGHT + 0.0002, 0), board)
	legends.rotation.x = -PI / 2.0
	legends.visibility_range_end = 4.0


## A key with sloping sides.
func _key_cap(unit: float) -> ArrayMesh:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.55
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var low := (unit - 0.0022) / 2.0
	var high := low - 0.0024
	var rings: Array = []
	for ring: Vector2 in [Vector2(low, 0), Vector2(high, KEY_HEIGHT)]:
		rings.append([Vector3(-ring.x, ring.y, -ring.x), Vector3(ring.x, ring.y, -ring.x), Vector3(ring.x, ring.y, ring.x), Vector3(-ring.x, ring.y, ring.x)])
	for side: int in 4:
		var next := (side + 1) % 4
		var way: Vector3 = [Vector3(0, 0.25, -1), Vector3(1, 0.25, 0), Vector3(0, 0.25, 1), Vector3(-1, 0.25, 0)][side]
		Shapes._quad(tool, [rings[0][side], rings[0][next], rings[1][next], rings[1][side]] as Array[Vector3], [way.normalized(), way.normalized(), way.normalized(), way.normalized()] as Array[Vector3])
	Shapes._quad(tool, [rings[1][0], rings[1][1], rings[1][2], rings[1][3]] as Array[Vector3], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP] as Array[Vector3])
	return tool.commit()


func _press(label: String) -> void:
	var i: int = _by_label.get(label, -1)
	if i < 0:
		return
	_keys.set_instance_transform(i, _places[i].translated(Vector3.DOWN * 0.0035))
	await get_tree().create_timer(0.08).timeout
	_keys.set_instance_transform(i, _places[i])
