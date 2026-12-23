class_name Office80FileBox
extends Prop
## A cardboard file box. Its folders can be leafed through, read and taken. The
## shelves make one when a box is pulled out, and it can stand on a table alone.
## The origin is the middle of its underside, and its label faces +Z.

const TILT := 0.42
const FIELD := 50.0

@export var code := "4-C-12"
@export_range(0, 3) var design := 0

## The number of its typed label, or -1 for the note written in the data.
var label := -1
## How high it sits on a shelf. Below 0 it stands on something and stays put.
var shelf_height := -1.0

var current := 0
var reading := false

var _station: PropStation
var _handle: Interactable
var _box: Node3D
var _lid: Node3D
var _folders: Array[Dictionary] = []
var _nodes: Array[Node3D] = []
var _page := 0
var _sheet: Node3D
var _model: Node3D
var _tween: Tween


func _ready() -> void:
	collision_layer = 0 if shelf_height >= 0.0 else 1
	Blocks.add_shape(self, "Shape", Office80Goods.BOX, Vector3.UP * Office80Goods.BOX.y / 2.0)
	_folders = Office80Records.folders(code)
	_box = pivot(Vector3.ZERO)
	part(Office80Goods.box_mesh(design, label, "body"), Vector3.ZERO, _box)
	_lid = pivot(Vector3.ZERO, _box)
	part(Office80Goods.box_mesh(design, 0, "lid"), Vector3.ZERO, _lid)
	var number := MeshInstance3D.new()
	var goods := Office80Goods.new()
	goods.ticket(Transform3D(Basis.IDENTITY, Vector3(-0.112, 0.05, Office80Goods.BOX.z / 2.0 + 0.0025)), 0.05, maxi(Office80Records.parse(code).z, 1))
	number.mesh = goods.commit()
	number.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_box.add_child(number)
	if label < 0:
		var note: String = Office80Records.data().boxes.get(code, {}).get("note", code)
		var written := words(note, 0.03 if note.length() < 14 else 0.022, Vector3(0.028, 0.095, Office80Goods.BOX.z / 2.0 + 0.0035), Color("26304a"), "hand", _box)
		written.shaded = true
	_station = station("Open " + code, "", Vector3.ONE * 0.01, Vector3.ZERO, Vector3(0, 0.72, 0.34), Vector3(0, 0.16, -0.02))
	_station.collision_layer = 0
	_station.field_of_view = FIELD
	_station.began.connect(_open)
	_station.finished.connect(_close, CONNECT_DEFERRED) # Not while the floor is unloading.
	_station.pressed.connect(_key)
	_handle = handle(("Pull out " if shelf_height >= 0.0 else "Open box ") + code, Office80Goods.BOX + Vector3(0, 0.02, 0.06), Vector3(0, Office80Goods.BOX.y / 2.0, 0), open)


func open(player: Player) -> void:
	if _station.player != null or player.station != null:
		return
	# Something that came from here goes back in its place.
	var held := Hands.of(player).item
	if held != null and held.data.get("from", "") == code:
		_folders[int(held.data.folder)].erase("out")
		Hands.of(player).discard()
		Captions.say(self, "Filed.", 1.5)
	_station.use(player)


func folder_count() -> int:
	return _folders.size()


func _open() -> void:
	fact("office80.box:" + code)
	current = 0
	_handle.enabled = false
	sound("office80_box_slide", Vector3.UP * 0.1, -8.0)
	var out := Vector3.ZERO
	if shelf_height >= 0.0:
		out = Vector3(0, clampf(shelf_height, 0.72, 1.05) - shelf_height, Office80Goods.BOX.z + 0.06)
	var eye := out + Vector3(0, 0.72, 0.34)
	_station.view.transform = Transform3D(Basis.looking_at(out + Vector3(0, 0.16, -0.02) - eye), eye)
	_restart()
	_tween.tween_property(_box, ^"position", Vector3(0, 0, out.z), 0.35 if out.z > 0.0 else 0.01)
	_tween.tween_property(_box, ^"position", out, 0.25 if out.z > 0.0 else 0.01)
	_tween.tween_callback(sound.bind("office80_box_lid", Vector3.UP * 0.2, -6.0))
	_tween.tween_property(_lid, ^"position", Vector3(0.0, 0.3, 0.1), 0.25)
	_tween.tween_property(_lid, ^"position", Vector3(0.55, 0.1, 0.1), 0.2)
	# Under the box, as anyone does, or beside it on a table.
	_tween.tween_property(_lid, ^"position", Vector3(0, -0.262, 0) if out.z > 0.0 else Vector3(0.36, -0.205, 0), 0.01)
	if Office80Records.data().boxes.get(code, {}).get("model", false):
		_model = (load("res://game/props/office80/archive_model.gd") as GDScript).new() as Node3D
		_model.position = Vector3(0, 0.03, 0)
		_box.add_child(_model)
		_station.field_of_view = 40.0
		var over := out + Vector3(0, 0.68, 0.15)
		_station.view.transform = Transform3D(Basis.looking_at(out + Vector3(0, 0.05, 0.015) - over), over)
		return
	_lay_out()
	_arrange(true)
	_browse_hint()


func _close() -> void:
	_put_away_sheet()
	if not is_inside_tree():
		return
	_handle.enabled = true
	_restart()
	_tween.tween_property(_lid, ^"position", Vector3(0, 0.12, 0), 0.01)
	_tween.tween_property(_lid, ^"position", Vector3.ZERO, 0.2)
	_tween.tween_callback(sound.bind("office80_box_lid", Vector3.UP * 0.2, -8.0, 0.9))
	_tween.tween_callback(_clear)
	if _box.position.length() > 0.01:
		_tween.tween_property(_box, ^"position", Vector3(0, 0, _box.position.z), 0.2)
		_tween.tween_callback(sound.bind("office80_box_slide", Vector3.UP * 0.1, -10.0, 1.1))
	_tween.tween_property(_box, ^"position", Vector3.ZERO, 0.3)


func _restart() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)


func _clear() -> void:
	for node: Node3D in _nodes:
		node.queue_free()
	_nodes.clear()
	if _model != null:
		_model.queue_free()
		_model = null


func _key(event: InputEvent) -> void:
	if _model != null or _folders.is_empty():
		return
	var step := 0
	if event.is_action_pressed(&"right"):
		step = 1
	elif event.is_action_pressed(&"left"):
		step = -1
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		step = 1 if button == MOUSE_BUTTON_WHEEL_DOWN else (-1 if button == MOUSE_BUTTON_WHEEL_UP else 0)
	if step != 0:
		_turn(step)
	elif event.is_action_pressed(&"interact"):
		if not reading:
			_read()
		elif _page + 1 < _pages():
			_turn(1)
		else:
			_put_away_sheet()
			_browse_hint()
	elif event.is_action_pressed(&"extra") or event.is_action_pressed(Hands.USE):
		_take()


func _turn(step: int) -> void:
	if reading:
		if _page + step < 0 or _page + step >= _pages():
			return
		_page += step
		_show_page()
	else:
		if current + step < 0 or current + step >= _folders.size():
			return
		current += step
		_arrange()
		_browse_hint()
	sound("page", Vector3.UP * 0.2, -10.0, randf_range(0.9, 1.1))


func _sheet_now() -> Dictionary:
	var folder := _folders[current]
	return Office80Records.out_slip(folder.tab, code) if folder.has("out") else folder.sheet as Dictionary


func _pages() -> int:
	return (_sheet_now().pages as Array).size()


func _read() -> void:
	reading = true
	_page = 0
	sound("page", Vector3.UP * 0.2, -8.0, 0.9)
	_show_page()
	if _folders[current].has("clip"):
		Captions.say(self, "Empty. The paperclip is warm.", 5.0)


func _show_page() -> void:
	var sheet := _sheet_now()
	var old := _sheet
	var shape := OfficePaper.size_of(sheet)
	var away := maxf(shape.y, shape.x / 1.6) * 0.56 / tan(deg_to_rad(FIELD) / 2.0)
	_sheet = pivot(Vector3(0, 0, -away), _station.view)
	var folder := box(Vector3(shape.x + 0.03, shape.y + 0.02, 0.001), Vector3(-0.004, 0.004, -0.004), "#c4a670 r0.9", _sheet)
	folder.rotation.z = 0.012
	var paper := QuadMesh.new()
	paper.size = shape
	var page := OfficePaper.page_material(_sheet, sheet, _page)
	page.emission_energy_multiplier = 0.35 # The aisles are dim.
	paper.material = page
	part(paper, Vector3.ZERO, _sheet)
	if _folders[current].has("clip") and not _folders[current].has("clip_out"):
		var clip := _paperclip(_sheet)
		clip.position = Vector3(-0.06, shape.y / 2.0 - 0.006, 0.002)
	Blocks.light_from_probes(_sheet)
	if old != null:
		old.queue_free()
	var words := "[A] [D]  Turn pages      " if _pages() > 1 else ""
	var take := "Take it with you"
	if _folders[current].has("clip"):
		take = "Take the paperclip"
	_station.say_hint(words + ("" if _folders[current].has("out") else "[Q]  " + take + "      ") + "[E]  " + ("Next" if _page + 1 < _pages() else "Back in the folder"))


func _put_away_sheet() -> void:
	reading = false
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null


func _take() -> void:
	var folder := _folders[current]
	if folder.has("out"):
		return
	var player := _station.player
	if folder.has("clip"):
		if folder.has("clip_out"):
			return
		folder["clip_out"] = true
		_station.leave()
		var clip := Held.new(&"office80_paperclip", "Paperclip", Vector3(0.05, 0.01, 0.03))
		_paperclip(clip).rotation.x = -PI / 2.0
		clip.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0)), Vector3(0.06, -0.08, -0.22))
		clip.verb = "Hold"
		clip.on_use = func(by: Player) -> void: Captions.say(by, "Still warm.", 2.5)
		Hands.of(player).take(clip)
		return
	folder["out"] = true
	_station.leave()
	var held := OfficePaper.make(folder.sheet)
	held.data["from"] = code
	held.data["folder"] = current
	Hands.of(player).take(held)
	sound("page", Vector3.UP * 0.2, -8.0)


func _browse_hint() -> void:
	_station.say_hint("[A] [D]  Leaf through      [E]  Read      [Q]  Take it with you")


func _paperclip(parent: Node3D) -> Node3D:
	var clip := pivot(Vector3.ZERO, parent)
	var path: Array[Vector3] = []
	for corner: Vector3 in [Vector3(0.0035, -0.006, 0), Vector3(0.0035, 0.009, 0), Vector3(-0.0035, 0.009, 0), Vector3(-0.0035, -0.013, 0), Vector3(0.0045, -0.013, 0), Vector3(0.0045, 0.013, 0), Vector3(-0.0025, 0.013, 0), Vector3(-0.0025, -0.005, 0)]:
		path.append(corner)
	tube(path, 0.0006, "#c4c8cc r0.3 m0.4", clip)
	return clip


## Stands the folders in the box.
func _lay_out() -> void:
	_clear()
	var manila: Array[String] = ["#cdb27c r0.9", "#c4a56c r0.9", "#d2bb88 r0.9"]
	for i: int in _folders.size():
		var folder := _folders[i]
		var node := pivot(Vector3(0, 0.008, 0.125 - i * 0.026), _box)
		_nodes.append(node)
		var paint := manila[i % 3]
		var tab_at := Vector3((i % 3 - 1) * 0.088, 0.226, 0)
		if folder.has("out"):
			box(Vector3(0.24, 0.235, 0.0015), Vector3(0, 0.118, 0), "#c9705a r0.9", node)
			words("OUT", 0.022, tab_at + Vector3(0, 0, 0.0015), Color("2a2622"), "bold", node).shaded = true
			continue
		box(Vector3(0.28, 0.21, 0.0015), Vector3(0, 0.105, -0.003), paint, node)
		box(Vector3(0.274, 0.206, 0.002), Vector3(0, 0.109, 0), "#ece6d4 r0.9", node)
		box(Vector3(0.28, 0.2, 0.0015), Vector3(0, 0.1, 0.003), paint, node)
		rounded(Vector3(0.088, 0.034, 0.0016), 0.0008, tab_at - Vector3(0, 0.004, 0.003), paint, node)
		var tab := String(folder.tab)
		var written := words(tab, 0.0125 if tab.length() < 13 else 0.0095, tab_at + Vector3(0, 0, -0.0015), Color("2a2622"), "typed", node)
		if folder.has("hand"):
			written.font = Lettering.font("hand")
			written.pixel_size *= 1.5
		written.shaded = true
	var bulk := Office80Goods.new()
	for i: int in 5: # A solid wad of older papers at the back.
		bulk.block(Transform3D(Basis.IDENTITY, Vector3(0, 0.008, -0.065 - i * 0.023)), Vector3(0.275, 0.19 + 0.012 * (i % 3), 0.018), Office80Goods.CARD, Office80Goods.PAGES, Color("c9ae78"))
	var wad := pivot(Vector3.ZERO, _box)
	part(bulk.commit(), Vector3.ZERO, wad)
	_nodes.append(wad)


func _arrange(instant := false) -> void:
	for i: int in _folders.size():
		var node := _nodes[i]
		var up := 0.055 if i == current else 0.0
		var lean := 0.2 if i < current else (-0.17 if i == current else -0.2)
		if instant:
			node.position.y = 0.008 + up
			node.rotation.x = lean
		else:
			var move := node.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			move.tween_property(node, ^"position:y", 0.008 + up, 0.16)
			move.tween_property(node, ^"rotation:x", lean, 0.18)
