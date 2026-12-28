extends Node3D
## An open book held up to the eyes, with a leaf that turns. The pages are laid
## out like any other note's.

const PAGE := Vector2(0.15, 0.21)
const TURN_SECONDS := 0.42
const TYPE := 1.5 # Books are read from farther off than notes.

var data: Dictionary = {}
## Which pair of pages is open.
var place := 0

var _slots: Dictionary[String, SubViewport] = {}
var _paints: Dictionary[String, StandardMaterial3D] = {}
var _blocks: Array[MeshInstance3D] = []
var _sheets: Array[MeshInstance3D] = []
var _leaf: Node3D
var _tween: Tween
var _color := "#6a3a62"


func open(new_data: Dictionary, at_place: int, color: String) -> void:
	data = new_data
	_color = color
	place = clampi(at_place, 0, last())
	for id: String in ["left", "right", "front", "back"]:
		var slot := SubViewport.new()
		slot.size = DocumentPage.pixels(data)
		slot.disable_3d = true
		slot.render_target_update_mode = SubViewport.UPDATE_DISABLED
		SecondView.start_dark(slot)
		add_child(slot)
		_slots[id] = slot
		var paint := StandardMaterial3D.new()
		paint.roughness = 0.8
		paint.albedo_texture = slot.get_texture()
		paint.emission_enabled = true
		paint.emission_texture = slot.get_texture()
		paint.emission_energy_multiplier = 0.3
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paints[id] = paint
	_mesh(Blocks.rounded_mesh(Vector3(PAGE.x * 2 + 0.022, PAGE.y + 0.014, 0.005), 0.002, color), Vector3(0, 0, -0.003), self)
	for side: float in [-1.0, 1.0]:
		_blocks.append(_mesh(Blocks.box_mesh(Vector3(PAGE.x, PAGE.y, 0.02), "#d9ccb0 r0.9"), Vector3(side * PAGE.x / 2, 0, 0), self))
		_sheets.append(_page("left" if side < 0 else "right", side, self))
	_leaf = Node3D.new()
	add_child(_leaf)
	_page("front", 1.0, _leaf).position.z = 0.0004
	var back := _page("back", 1.0, _leaf)
	back.rotation.y = PI
	back.position.z = -0.0004
	_leaf.visible = false
	_draw("left", place * 2)
	_draw("right", place * 2 + 1)
	_level(place)


func last() -> int:
	return ((data.pages as Array).size() - 1) / 2


static func sheet(book: Dictionary, number: int) -> DocumentPage:
	var page := DocumentPage.new(book, number)
	var type := 1.1 if number == 0 else float(book.get("type", TYPE))
	page.column.scale = Vector2.ONE * type
	page.column.size.x /= type
	return page


## Turns to another pair of pages. Returns false if there is none.
func turn_to(next: int) -> bool:
	if next < 0 or next > last() or next == place:
		return false
	if _tween != null:
		_tween.kill()
		_settle()
	var ahead := next > place
	_draw("front", (place if ahead else next) * 2 + 1)
	_draw("back", (next if ahead else place) * 2)
	_draw("left", (place if ahead else next) * 2)
	_draw("right", (next if ahead else place) * 2 + 1)
	place = next
	_leaf.visible = true
	_leaf.position.z = 0.0095
	_leaf.rotation.y = 0.0 if ahead else -PI
	Sounds.play(self, "page", Vector3.ZERO, -10.0, randf_range(0.92, 1.08))
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_leaf, "rotation:y", -PI if ahead else 0.0, TURN_SECONDS)
	_tween.tween_callback(_settle)
	return true


## The pages that can be chosen from here, for a book that asks.
func choices() -> Array[int]:
	var found: Array[int] = []
	for number: int in [place * 2, place * 2 + 1]:
		if number < (data.pages as Array).size():
			for block: Dictionary in data.pages[number]:
				if block.has("go"):
					found.append(int(block.go))
	return found


func _settle() -> void:
	_leaf.visible = false
	_draw("left", place * 2)
	_draw("right", place * 2 + 1)
	_level(place)


## The halves are as thick as what has been read and what has not.
func _level(now: int) -> void:
	var done := float(now) / maxf(last(), 1.0)
	for i: int in 2:
		var thick := 0.002 + 0.006 * (done if i == 0 else 1.0 - done)
		_blocks[i].scale.z = thick / 0.02
		_blocks[i].position.z = thick / 2
		_sheets[i].position.z = thick + 0.0005


func _draw(id: String, number: int) -> void:
	var slot := _slots[id]
	for old: Node in slot.get_children():
		old.queue_free()
	if number < (data.pages as Array).size():
		slot.add_child(sheet(data, number))
	slot.render_target_update_mode = SubViewport.UPDATE_ONCE


func _page(id: String, side: float, parent: Node3D) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = PAGE
	quad.material = _paints[id]
	return _mesh(quad, Vector3(side * PAGE.x / 2, 0, 0.01), parent)


func _mesh(mesh: Mesh, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
