class_name OfficePaper
extends ActivityStation
## A sheet of paper the player can carry. F reads it. The typewriter, copier,
## printers, tubes and shredder all pass these around.
##
## A sheet is a dictionary in the same form as an entry in data/documents.

const ID := "office80_paper"
const AWAY := 0.3

var _paper: MeshInstance3D
var _sheet: SubViewport
var _data: Dictionary = {}
var _page := 0


## Makes a sheet to hand to `Hands.of(player).take`.
static func make(sheet: Dictionary) -> Held:
	var shape := size_of(sheet)
	var held := Held.new(ID, String(sheet.get("name", "sheet of paper")).capitalize(), Vector3(shape.x, 0.01, shape.y))
	held.verb = "Read"
	held.data["sheet"] = sheet
	held.mass = 0.05
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.15, 0)), Vector3(0.16, -0.24, -0.42))
	var station := OfficePaper.new()
	station._data = sheet
	held.add_child(station)
	held.on_use = func(player: Player) -> void: station.use(player)
	return held


## The sheet something is made of, or an empty dictionary if it is not paper.
static func sheet_of(held: Held) -> Dictionary:
	return held.data.get("sheet", {}) if held != null else {}


static func size_of(sheet: Dictionary) -> Vector2:
	var shape: Array = sheet.get("size", [0.21, 0.28])
	return Vector2(shape[0], shape[1])


## A page as a lit material, for showing sheets in trays and machines.
static func page_material(holder: Node, sheet: Dictionary, page := 0) -> StandardMaterial3D:
	var drawing := SubViewport.new()
	drawing.size = DocumentPage.pixels(sheet)
	drawing.disable_3d = true
	drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	drawing.add_child(DocumentPage.new(sheet, page))
	holder.add_child(drawing)
	var material := StandardMaterial3D.new()
	material.roughness = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.albedo_texture = drawing.get_texture()
	material.emission_enabled = true # A little glow keeps small print readable.
	material.emission_energy_multiplier = 0.12
	material.emission_texture = drawing.get_texture()
	return material


func _init() -> void:
	super()
	event_name = &"item_read"
	collision_layer = 0 # It is used through the hands, never by pointing.


func _ready() -> void:
	var shape := size_of(_data)
	var mesh := QuadMesh.new()
	mesh.size = shape
	_paper = MeshInstance3D.new()
	_paper.mesh = mesh
	_paper.rotation.x = -PI / 2.0
	_paper.position.y = 0.003
	_paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_paper)
	_draw_page()


func use(by: Player) -> void:
	hint = "[A] [D]  Turn pages" if (_data.pages as Array).size() > 1 else ""
	super(by)
	if player == null:
		return
	# Hands hide what is carried during an activity, so hold the page up apart.
	var shape := size_of(_data)
	var away := maxf(shape.y, shape.x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	_paper.top_level = true
	_paper.reparent(by.camera)
	_paper.top_level = false
	_paper.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, -away))


func _finish() -> void:
	if _paper.get_parent() != self and is_instance_valid(_paper):
		_paper.reparent(self)
		_paper.rotation = Vector3(-PI / 2.0, 0, 0)
		_paper.position = Vector3.UP * 0.003


func _station_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
		step = 1
	elif event.is_action_pressed(&"left"):
		step = -1
	if step == 0:
		return
	var next := _page + step
	if next >= 0 and next < (_data.pages as Array).size():
		_page = next
		_draw_page()
		Sounds.play(by_player(), "page", Vector3.ZERO, -10.0, randf_range(0.95, 1.05))
	elif event.is_action_pressed(&"interact"):
		leave()


func by_player() -> Node3D:
	return player


func _draw_page() -> void:
	if _sheet != null:
		_sheet.queue_free()
	var before := get_child_count()
	(_paper.mesh as QuadMesh).material = page_material(self, _data, _page)
	_sheet = get_child(before) as SubViewport
