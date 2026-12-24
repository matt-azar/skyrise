class_name RestStopWriting
extends ActivityStation
## A page the player writes on with the keyboard. `page` makes the document for
## what has been typed so far, and `done` tells the finished words.
##
## The origin is the middle of the page, which lies flat with its top toward -Z.

signal done(words: String)

var shape := Vector2(0.24, 0.17)
var page := Callable()
var longest := 40

var typed := ""

var _sheet: SubViewport


func _ready() -> void:
	hint = "Type      [Enter]  Done      [Esc]  Leave it"
	Blocks.add_shape(self, "Shape", Vector3(shape.x, 0.05, shape.y), Vector3.ZERO)
	view = Marker3D.new()
	add_child(view)
	view.transform = Transform3D(Basis.looking_at(Vector3(0, -1, -0.35).normalized(), Vector3.UP), Vector3(0, 0.33, 0.13))
	field_of_view = 48.0
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(800, roundi(800 * shape.y / shape.x))
	_sheet.disable_3d = true
	add_child(_sheet)
	var plane := PlaneMesh.new()
	plane.size = shape
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _sheet.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _sheet.get_texture()
	paper.emission_energy_multiplier = 0.12
	paper.roughness = 0.75
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = paper
	Blocks.add_mesh(self, "Page", plane, Vector3(0, 0.002, 0)).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	draw()


func draw() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	_sheet.add_child(DocumentPage.new(page.call(typed + ("_" if player != null else "")), 0))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _begin() -> void:
	typed = ""
	draw()


func _finish() -> void:
	typed = ""
	if is_inside_tree():
		draw()


func _station_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		var words := typed.strip_edges()
		if not words.is_empty():
			Sounds.play(self, "pen_scratch", Vector3.ZERO, -8.0)
			done.emit(words)
		leave()
		return
	if key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif key.unicode >= 32 and typed.length() < longest:
		typed += char(key.unicode)
		if not key.echo:
			Sounds.play(self, "pen_scratch", Vector3.ZERO, -22.0, randf_range(1.2, 1.5))
	draw()
