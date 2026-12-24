class_name LibChildrenFlip
extends Prop
## Ned's flip-book, tied to the table so that it stays. Run a thumb along it and the
## drawings move. The origin is on the table, and the reader stands on the +Z side.

const SHEET := "res://art/grand_library/children/flip.webp"
const FRAMES := 32
const RATE := 11.0
const WIDE := Vector2(0.16, 0.12)

var _paint: StandardMaterial3D
var _station: PropStation
var _at := 0.0
var _shown := -1
var _held := false
var _pages: MeshInstance3D
var _leaf: Node3D


func _ready() -> void:
	box(Vector3(WIDE.x + 0.03, 0.006, WIDE.y + 0.004), Vector3(0, 0.003, 0), "#27477f r0.7")
	_pages = box(Vector3(WIDE.x + 0.022, 0.022, WIDE.y), Vector3(-0.004, 0.017, 0), "#e4d9bd r0.95")
	box(Vector3(0.018, 0.031, WIDE.y + 0.006), Vector3(-WIDE.x / 2 - 0.012, 0.0155, 0), "#a33a2c r0.7")
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load(SHEET) as Texture2D
	_paint.uv1_scale = Vector3(1.0 / 8, 1.0 / 4, 1)
	_paint.roughness = 0.9
	var quad := QuadMesh.new()
	quad.size = WIDE
	quad.material = _paint
	var top := part(quad, Vector3(0.004, 0.0287, 0))
	top.rotation.x = -PI / 2
	top.visibility_range_end = 0.0
	_leaf = pivot(Vector3(-WIDE.x / 2, 0.029, 0))
	box(Vector3(WIDE.x, 0.0006, WIDE.y), Vector3(WIDE.x / 2, 0, 0), "#f1e6c8 r0.95", _leaf)
	_leaf.visible = false
	tube([Vector3(-0.09, 0.01, -0.05), Vector3(-0.14, 0.002, -0.08), Vector3(-0.2, 0.002, -0.04), Vector3(-0.24, 0.002, -0.1)], 0.002, "#d9c9a0 r0.9")
	_station = station("Flip through Ned's book", "[Space]  Hold to let the pages run      [A] [D]  One at a time      [Esc]  Leave", Vector3(0.24, 0.08, 0.18), Vector3(0, 0.03, 0), Vector3(0, 0.3, 0.13), Vector3(0, 0.02, 0.0))
	_station.field_of_view = 46.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			show_page(_shown - 1)
		elif event.is_action_pressed(&"right"):
			show_page(_shown + 1))
	show_page(0)


func show_page(index: int) -> void:
	index = clampi(index, 0, FRAMES - 1)
	if index == _shown:
		return
	if _shown >= 0:
		sound("lib_children_flip", Vector3.ZERO, -8.0, randf_range(0.9, 1.12))
	_shown = index
	_at = index
	_paint.uv1_offset = Vector3((index % 8) / 8.0, (index / 8) / 4.0, 0)


func page() -> int:
	return _shown


func _process(delta: float) -> void:
	if not _station.in_use():
		_leaf.visible = false
		return
	if _station.is_held():
		if not _held and _shown == FRAMES - 1:
			show_page(0) # From the start again.
		_held = true
		_at = minf(_at + delta * RATE, FRAMES - 1.0)
		var at := _at
		show_page(int(_at))
		_at = at
		_leaf.visible = _shown < FRAMES - 1
		_leaf.rotation.z = fposmod(_at, 1.0) * 2.4
	else:
		_held = false
		_leaf.visible = false
