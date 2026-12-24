class_name Document
extends ActivityStation
## A note, letter, form or plaque. Using it holds it up to the eyes, and A and D
## turn its pages. The words are in data/documents/<file>.json, named "file/id".
##
## The origin is the middle of the page. A lying page faces up with its top
## toward -Z; a standing one faces +Z.

const FOLDER := "res://data/documents/"
const LIFT_SECONDS := 0.3

@export var text := ""
@export var lying := true
@export var title := ""
## Stays where it is while read, like a sign on a wall.
@export var fixed := false

var data: Dictionary = {}
var page := 0

var _paper: MeshInstance3D
var _sheet: SubViewport
var _home: Transform3D
var _tween: Tween

static var _files: Dictionary[String, Dictionary] = {}


static func find(id: String) -> Dictionary:
	var file := id.get_slice("/", 0)
	if not _files.has(file):
		_files[file] = Building.read_json(FOLDER + file + ".json")
	return _files[file].get(id.get_slice("/", 1), {})


func _init() -> void:
	super()
	event_name = &"item_read"


func _ready() -> void:
	data = find(text)
	if data.is_empty():
		push_error("No document called " + text)
		return
	prompt = "Read " + (title if not title.is_empty() else String(data.get("name", "note")))
	var shape := size()
	var mesh := QuadMesh.new()
	mesh.size = shape
	var material := StandardMaterial3D.new()
	material.roughness = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true # A little glow keeps small print readable.
	material.emission_energy_multiplier = float(data.get("glow", 0.12))
	_sheet = SubViewport.new()
	_sheet.size = DocumentPage.pixels(data)
	_sheet.disable_3d = true
	material.albedo_texture = _sheet.get_texture()
	material.emission_texture = _sheet.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material = material # Once it is all set, or Godot compiles a shader for each step.
	_paper = MeshInstance3D.new()
	_paper.name = "Paper"
	_paper.mesh = mesh
	_paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if lying:
		_paper.rotation.x = -PI / 2.0
		_paper.position.y = 0.002
	add_child(_paper)
	_home = _paper.transform
	Blocks.add_shape(self, "Shape", Vector3(shape.x, 0.04, shape.y) if lying else Vector3(shape.x, shape.y, 0.04),
			Vector3.ZERO)
	add_child(_sheet)
	_draw_page()


func size() -> Vector2:
	var shape: Array = data.get("size", [0.21, 0.28])
	return Vector2(shape[0], shape[1])


func turn(step: int) -> bool:
	var next := page + step
	if next < 0 or next >= (data.pages as Array).size():
		return false
	page = next
	_draw_page()
	Sounds.play(self, "page", Vector3.ZERO, -10.0, randf_range(0.95, 1.05))
	return true


func use(by: Player) -> void:
	var many := (data.pages as Array).size() > 1
	hint = ("[A] [D]  Turn pages      " if many else "") + "[Esc]  " + ("Step away" if fixed else "Put down")
	var away := maxf(size().y, size().x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	if fixed:
		if view == null:
			view = Marker3D.new()
			add_child(view)
		view.transform = _home * Transform3D(Basis.IDENTITY, Vector3(0, 0, away))
	super(by)
	if player != null and not fixed:
		var held := by.camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -away))
		_lift(global_transform.affine_inverse() * held)


func _finish() -> void:
	if not fixed:
		_lift(_home)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"interact") and not turn(1):
		leave()


func _lift(to: Transform3D) -> void:
	if not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	Sounds.play(self, "page", Vector3.ZERO, -14.0, 1.1)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	var from := _paper.transform
	_tween.tween_method(func(part: float) -> void:
		_paper.transform = from.interpolate_with(to, part), 0.0, 1.0, LIFT_SECONDS)


func _draw_page() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	_sheet.add_child(DocumentPage.new(data, page))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
