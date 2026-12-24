class_name MobyHoldChest
extends Prop
## A sailor's sea chest. Whose it is, what is in it and what can be read come from
## data/moby_dick/hold_chests.json, by `who`. What is inside is only made while it is open.
## It is 0.86 m wide and opens toward +Z.

const FILE := "res://data/moby_dick/hold_chests.json"
const SIZE := Vector3(0.84, 0.36, 0.42) ## Without the lid.
const FLOOR := 0.24 ## Where the belongings lie.
const LID := 0.05
const OPENED := 1.6 ## Just past upright, so that the lid clears the wall behind it.
const COLUMNS := 8

@export var who := "ishmael"

var is_open := false

var _about: Dictionary = {}
var _closed: MeshInstance3D
var _body: MeshInstance3D
var _lid: Node3D
var _picture: MeshInstance3D
var _handle: Interactable
var _inside: Node3D
var _tween: Tween

static var _crew: Dictionary = {}
static var _paint: StandardMaterial3D


static func crew() -> Dictionary:
	if _crew.is_empty():
		_crew = Building.read_json(FILE)
	return _crew


func _ready() -> void:
	_about = crew().get(who, {})
	if _about.is_empty():
		push_error("No sea chest for " + who)
		return
	var color := "#" + Color(String(_about.paint)).lerp(Color("5d4f3e"), 0.5).darkened(0.12).to_html(false) # Old paint
	# Closed, it is drawn as one piece. Open, the lid is its own.
	_closed = MobyHoldKit.show(MobyHoldKit.shared("chest closed " + color, func(kit: MobyHoldKit) -> void:
		_build_body(kit, color)
		kit.from(Transform3D(Basis.IDENTITY, Vector3(0, SIZE.y, -SIZE.z / 2.0)))
		_build_lid(kit, color)))
	add_child(_closed)
	_body = MobyHoldKit.show(MobyHoldKit.shared("chest open " + color, _build_body.bind(color)))
	add_child(_body)
	_lid = pivot(Vector3(0, SIZE.y, -SIZE.z / 2.0))
	_lid.add_child(MobyHoldKit.show(MobyHoldKit.shared("chest lid " + color, _build_lid.bind(color))))
	_picture = MeshInstance3D.new()
	_picture.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_picture.mesh = _picture_mesh(crew().keys().find(who))
	_picture.visibility_range_end = 12.0
	add_child(_picture)
	_handle = handle("", Vector3(SIZE.x, 0.24, 0.3), Vector3.ZERO, func(_player: Player) -> void: open(not is_open))
	_handle.name = "Lid"
	_show(0.0)


func _build_body(kit: MobyHoldKit, color: String) -> void:
	var wall := 0.022
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(SIZE.x, SIZE.y - 0.03, wall), Vector3(0, SIZE.y / 2.0 + 0.015, side * (SIZE.z - wall) / 2.0), color)
		kit.box(Vector3(wall, SIZE.y - 0.03, SIZE.z - wall), Vector3(side * (SIZE.x - wall) / 2.0, SIZE.y / 2.0 + 0.015, 0), color)
		# Beckets: rope handles worked over canvas, on cleats.
		kit.box(Vector3(0.026, 0.05, 0.24), Vector3(side * (SIZE.x / 2.0 + 0.012), 0.25, 0), "dark_oak")
		kit.rod([Vector3(side * 0.445, 0.25, -0.085), Vector3(side * 0.47, 0.2, -0.07), Vector3(side * 0.475, 0.17, 0), Vector3(side * 0.47, 0.2, 0.07), Vector3(side * 0.445, 0.25, 0.085)], 0.011, "rope", 7)
		for x: float in [-1.0, 1.0]:
			kit.box(Vector3(0.05, 0.05, 0.05), Vector3(x * 0.38, 0.025, side * 0.17), "dark_oak")
	kit.box(Vector3(SIZE.x + 0.02, 0.04, SIZE.z + 0.02), Vector3(0, 0.065, 0), "dark_oak")
	kit.box(Vector3(SIZE.x - 0.03, 0.01, SIZE.z - 0.03), Vector3(0, FLOOR - 0.01, 0), "linen")
	kit.box(Vector3(0.012, 0.13, SIZE.z - 0.05), Vector3(-0.36, 0.28, 0), "pine") # The till's side
	kit.box(Vector3(0.07, 0.075, 0.006), Vector3(0, 0.29, SIZE.z / 2.0 + 0.002), "iron")
	kit.box(Vector3(0.008, 0.02, 0.006), Vector3(0, 0.285, SIZE.z / 2.0 + 0.004), "dark")


func _build_lid(kit: MobyHoldKit, color: String) -> void:
	kit.box(Vector3(SIZE.x + 0.03, 0.026, SIZE.z + 0.03), Vector3(0, 0.036, SIZE.z / 2.0 + 0.005), color)
	kit.box(Vector3(SIZE.x + 0.032, 0.03, 0.02), Vector3(0, 0.014, SIZE.z + 0.012), color)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.02, 0.03, SIZE.z), Vector3(side * (SIZE.x / 2.0 + 0.008), 0.014, SIZE.z / 2.0 + 0.004), color)
		kit.box(Vector3(0.035, 0.006, 0.26), Vector3(side * 0.3, 0.021, 0.14), "iron")
		kit.rod([Vector3(side * 0.3 - 0.02, 0.0, -0.006), Vector3(side * 0.3 + 0.02, 0.0, -0.006)], 0.008, "iron", 7)
	kit.box(Vector3(0.05, 0.05, 0.006), Vector3(0, 0.008, SIZE.z + 0.024), "iron")


static func _picture_mesh(which: int) -> ArrayMesh:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load("res://art/textures/moby_hold/chests.jpg")
		_paint.albedo_color = Color(0.85, 0.83, 0.8)
		_paint.roughness = 0.75
		_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	var cell := Vector2(which % COLUMNS, which / COLUMNS)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.UP)
		tool.set_uv((cell + Vector2(0.004, 0.008) + corner * Vector2(0.992, 0.984)) / Vector2(COLUMNS, 4))
		tool.add_vertex(Vector3((corner.x - 0.5) * (SIZE.x + 0.014), 0.0496, corner.y * (SIZE.z + 0.014) - 0.002))
	return tool.commit()


func open(now: bool) -> void:
	if now == is_open:
		return
	is_open = now
	sound("moby_hold_chest_open" if now else "moby_hold_chest_close", Vector3(0, SIZE.y, 0), -6.0, 0.93 + 0.14 * absf(sin(float(who.hash() % 97))))
	if now:
		_fill()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show, -_lid.rotation.x, OPENED if now else 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	if not now:
		_tween.tween_callback(_empty)


func _show(angle: float) -> void:
	var shut := angle < 0.001
	_closed.visible = shut
	_body.visible = not shut
	_lid.visible = not shut
	_lid.rotation.x = -angle
	_picture.transform = _lid.transform
	_handle.prompt = ("Close " if is_open else "Open ") + ("the chest" if not _about.has("name") else _whose())
	# On the front and top while shut, on the raised lid while open.
	_handle.position = Vector3(0, 0.33, 0.12) if not is_open else Vector3(0, SIZE.y + 0.24, -SIZE.z / 2.0 - 0.02)
	(_handle.get_node(^"Shape") as CollisionShape3D).shape.set(&"size", Vector3(SIZE.x, 0.32, 0.36) if not is_open else Vector3(SIZE.x, 0.34, 0.16))


func _whose() -> String:
	var name_now := String(_about.name)
	return (name_now.replace("Sailor", "sailor") if not name_now.contains(" Sailor") else "the " + name_now.replace(" Sailor", " sailor").replace("the The", "the")).replace("The Old", "the old") + ("'" if name_now.ends_with("s") else "'s") + " chest"


func _fill() -> void:
	_empty()
	_inside = pivot(Vector3.ZERO)
	var kit := MobyHoldKit.new()
	for one: Array in _about.things:
		var at := Vector3(float(one[1]), FLOOR, float(one[2]))
		MobyHoldBelongings.put(kit, String(one[0]), at, sin(at.x * 40.0) * 0.3, String(one[3]) if one.size() > 3 else "")
	_inside.add_child(kit.node())
	var page := Document.new()
	page.name = "Page"
	page.text = "moby_hold/" + who
	page.position = Vector3(0.24, FLOOR + 0.125, 0.0)
	page.rotation = Vector3(0.12, -0.2, 0.05)
	_inside.add_child(page)
	var keep := handle(String(_about.keep), Vector3(0.5, 0.16, 0.36), Vector3(-0.14, FLOOR + 0.09, 0), func(_player: Player) -> void:
		sound(String(_about.sound), Vector3(0, FLOOR, 0), -6.0)
		Captions.say(self, String(_about.say)), _inside)
	keep.name = "Keep"


func _empty() -> void:
	if _inside != null:
		remove_child(_inside)
		_inside.queue_free()
		_inside = null
