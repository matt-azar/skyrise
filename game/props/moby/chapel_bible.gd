class_name MobyChapelBible
extends Prop
## The Bible on its projecting scroll work, open at Jonah. Two pages show at a time
## and a leaf goes over between them. The book lies on the pulpit's desk with its
## foot toward -Z, where the preacher stands.

const TEXT := "moby_chapel/bible"
const PAGE := Vector2(0.24, 0.32)
const LEAF_SECONDS := 0.8
const SUNK := 1.6 # Metres the station's own place is below the book. See _ready.

var opening := 0 ## The left page showing, always even.

var _pages: Array = []
var _data: Dictionary = {}
var _sides: Array[MeshInstance3D] = []
var _sheets: Array[SubViewport] = []
var _leaf: Node3D
var _turning: Tween


func _ready() -> void:
	remember()
	_data = Document.find(TEXT)
	_pages = _data.pages
	for side: int in 2:
		var x := (side * 2 - 1) * (PAGE.x / 2.0 + 0.004)
		var block := rounded(Vector3(PAGE.x + 0.006, 0.034, PAGE.y + 0.006), 0.006, Vector3(x, 0.027, 0), "#cfc19a r0.95")
		block.rotation.z = (side * 2 - 1) * -0.035
		var sheet := SubViewport.new()
		sheet.size = DocumentPage.pixels(_data)
		sheet.disable_3d = true
		add_child(sheet)
		_sheets.append(sheet)
		var face := QuadMesh.new()
		face.size = PAGE
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = sheet.get_texture()
		ink.roughness = 0.9
		ink.emission_enabled = true
		ink.emission_texture = sheet.get_texture()
		ink.emission_energy_multiplier = 0.1
		ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		face.material = ink
		var page := part(face, Vector3(x, 0.0452, 0))
		# Its foot is toward -Z, so it is turned about, then laid flat.
		page.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2.0)
		page.position.x = -x # As the reader sees it, left is +X.
		page.basis = Basis(Vector3.BACK, (side * 2 - 1) * 0.035) * page.basis
		_sides.append(page)
	rounded(Vector3(PAGE.x * 2 + 0.045, 0.014, PAGE.y + 0.035), 0.005, Vector3(0, 0.007, 0), "#241812 r0.7")
	tube([Vector3(0.012, 0.047, 0.165), Vector3(0.014, 0.05, 0.0), Vector3(0.02, 0.048, -0.165), Vector3(0.026, 0.02, -0.2), Vector3(0.03, -0.05, -0.215)], 0.003, "#6e2a22 r0.8")
	_leaf = pivot(Vector3(0, 0.047, 0))
	var paper := box(Vector3(PAGE.x, 0.0012, PAGE.y), Vector3(-PAGE.x / 2.0, 0, 0), "#e6dcc0 r0.95", _leaf)
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaf.hide()
	var reading := station("Turn the leaves of the Bible", "[A] [D]  Turn the leaves", Vector3(0.6, 0.12, 0.42), Vector3.ZERO, Vector3(0, 0.46, -0.10), Vector3(0, 0.03, 0.0))
	# The preacher reads from above, but the thing is found from the ground: its own place
	# is low down in the bows, and only its shape is up on the desk.
	var drop := Vector3(0, -SUNK, 0.05)
	reading.position += drop
	for piece: Node in reading.get_children():
		(piece as Node3D).position -= drop
	reading.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	_print()


func turn(way: int) -> bool:
	var next := opening + way * 2
	if next < 0 or next >= _pages.size():
		return false
	opening = next
	sound("moby_chapel_leaf", Vector3.ZERO, -8.0, randf_range(0.93, 1.07))
	if _turning != null:
		_turning.kill()
	_leaf.show()
	# Pages to come lie at -X. A leaf going forward comes over toward +X.
	var from := 0.02 if way > 0 else -PI + 0.02
	var to := -PI + 0.02 if way > 0 else 0.02
	_leaf.rotation.z = from
	_turning = create_tween()
	_turning.tween_property(_leaf, ^"rotation:z", (from + to) / 2.0, LEAF_SECONDS / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_turning.tween_callback(_print)
	_turning.tween_property(_leaf, ^"rotation:z", to, LEAF_SECONDS / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_turning.tween_callback(_leaf.hide)
	return true


func _print() -> void:
	for side: int in 2:
		for old: Node in _sheets[side].get_children():
			old.queue_free()
		if opening + side < _pages.size():
			_sheets[side].add_child(DocumentPage.new(_data, opening + side))
		_sheets[side].render_target_update_mode = SubViewport.UPDATE_ONCE


func capture() -> Variant:
	return opening


func restore(state: Variant) -> void:
	opening = clampi(int(state) / 2 * 2, 0, maxi(_pages.size() - 2, 0))
	_print()
