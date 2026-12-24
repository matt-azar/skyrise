class_name LibMapsOwnFrame
extends Prop
## An empty frame by the door, for a map the player has drawn at the drafting
## table. The back is at z = 0.

const SIZE := Vector2(1.0, 0.7)

var _view: SubViewport
var _drawing: LibMapsDrawing
var _sheet: MeshInstance3D
var _station: PropStation
var _note: Label3D


func _ready() -> void:
	part(LibMapsFrame.border(SIZE, false), Vector3.ZERO)
	_view = SubViewport.new()
	_view.size = Vector2i(1500, 1050)
	_view.disable_3d = true
	add_child(_view)
	_drawing = LibMapsDrawing.new()
	_drawing.size = Vector2(1500, 1050)
	_view.add_child(_drawing)
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = LibMaps.paint(_view.get_texture())
	_sheet = part(quad, Vector3(0, 0, 0.02))
	_note = words("Kept for you.\nE. H.", 0.05, Vector3(0, 0, 0.022), Color("a58e66"), "hand")
	_station = station("Look at your map", "", Vector3(SIZE.x, SIZE.y, 0.04), Vector3(0, 0, 0.02), Vector3(0, 0, 0.95), Vector3.ZERO)
	var viewer := LibMapsViewer.new()
	viewer.picture = _view.get_texture()
	viewer.words = {"title": "Your own map", "about": "The only copy", "note": "Hung where the damp will not get it. I have checked it against the island, and prefer yours."}
	add_child(viewer)
	viewer.serve(_station)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(refresh)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"maps_drawn":
				refresh())
	refresh()


func refresh() -> void:
	var library := Lanthorn.of(self)
	var book: Dictionary = library.memory.get("maps", {}) if library != null else {}
	var hung := int(book.get("hung", -1))
	var is_full := hung >= 0 and hung < (book.get("sheets", []) as Array).size()
	_sheet.visible = is_full
	_note.visible = not is_full
	_station.enabled = is_full
	if is_full:
		_drawing.marks = book.sheets[hung]
		_drawing.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
