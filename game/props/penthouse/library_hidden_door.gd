@tool
extends Door
## The bookcase that is a door. It opens when the right book is tilted, or from
## behind by its handle. Its origin is the middle of the opening on the floor,
## and it swings toward +Z, about the front edge of its left side.

const Shelves := preload("res://game/props/penthouse/library_shelves.gd")
const Case := preload("res://game/props/penthouse/library_case.gd")
const LEAF := "res://game/props/generated/library_case_leaf.tscn" # Loaded late, as it is made from data.
const WIDE := 1.186
const TALL := 2.285
const DEEP := 0.26
const HINGE := Vector3(-0.593, 0, 0.17)
const SWUNG := deg_to_rad(-112.0)
const SWING_SECONDS := 2.4

## The book that opens it, and some that do not: [title, row, middle, color].
@export var key: Array = ["On Drafts", 3, 0.17, "#8a6a3e"]
@export var tilts: Array = []

var _book: Node3D
var _back: Interactable
var _close: Interactable


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position = HINGE
	add_child(_hinge)
	var middle := Vector3(WIDE / 2.0, 0, -HINGE.z)
	Blocks.add_shape(_hinge, "LeafShape", Vector3(WIDE, TALL, DEEP - 0.05), middle + Vector3(0, TALL / 2.0, 0.015))
	var leaf := (load(LEAF) as PackedScene).instantiate() as Node3D
	leaf.position = middle
	_hinge.add_child(leaf)
	if Engine.is_editor_hint():
		return
	add_to_group(FloorManager.PERSIST)
	var taken: Array = [[key[1], key[2], 0.05]]
	for book: Array in tilts:
		taken.append([book[1], book[2], 0.045])
	Shelves.fill(leaf, 16, range(6), taken)
	Shelves.fill(self, 17, [6, 7, 8], []) # These stay where they are.
	for i: int in tilts.size():
		Case.add_tilting(leaf, tilts[i], i)
	# The right one is worn pale at the top and stands a little proud.
	var size := Vector3(0.042, 0.24, 0.17)
	_book = Shelves.single(leaf, key[0], key[3], size, Vector3(key[2], Shelves.ROWS[int(key[1])], Shelves.FRONT + 0.016))
	Blocks.add_mesh(_book, "Worn", Blocks.rounded_mesh(Vector3(0.036, 0.02, 0.012), 0.005, "#b99a68 r0.9"), Vector3(0, size.y - 0.006, -0.008))
	_handle = Interactable.new()
	_handle.position = Vector3(0, size.y / 2.0, 0)
	_book.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", Vector3(0.06, size.y, 0.08), Vector3.ZERO)
	_handle.used.connect(_on_used)
	_back = Interactable.new()
	_back.prompt = "Push the wall"
	_back.position = middle + Vector3(0.35, 1.05, -DEEP / 2.0 + 0.02)
	_hinge.add_child(_back)
	Blocks.add_shape(_back, "Shape", Vector3(0.3, 0.4, 0.16), Vector3.ZERO)
	_back.used.connect(_on_used)
	_close = Interactable.new() # The whole front, once it stands open.
	_close.prompt = "Close the bookcase"
	_close.position = middle + Vector3(0, 1.0, 0.0)
	_hinge.add_child(_close)
	Blocks.add_shape(_close, "Shape", Vector3(WIDE, 0.5, DEEP + 0.06), Vector3.ZERO)
	_close.used.connect(_on_used)
	Blocks.light_from_probes(self)
	_show()


func open(_from: Variant = null, instant := false) -> void:
	_swing(true, SWUNG, instant)


func capture() -> Variant:
	return SWUNG if is_open else 0.0


func restore(state: Variant) -> void:
	_swing(not is_zero_approx(float(state)), SWUNG if not is_zero_approx(float(state)) else 0.0, true)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	is_open = opening
	_show()
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0 # It passes through the player instead of trapping them.
	if instant:
		_hinge.rotation.y = angle
		_settle()
		return
	_tween = create_tween()
	if opening:
		Sounds.play(_book, "penthouse_library_tilt", Vector3.ZERO, -6.0)
		_tween.tween_property(_book, "rotation:x", Case.TILT, 0.3).set_trans(Tween.TRANS_SINE)
		_tween.tween_interval(0.35)
	_tween.tween_callback(func() -> void: Sounds.play(self, "penthouse_library_swing", Vector3(0, 0.8, 0.2), -6.0))
	_tween.tween_property(_hinge, "rotation:y", angle, SWING_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_book, "rotation:x", 0.0, 0.5).set_delay(0.3)
	_tween.tween_callback(_settle)


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return at.z > -DEEP - 0.36 and at.z < 0.36 and at.x > -0.36 and at.x < WIDE + 0.36 and absf(at.y) < 2.0


func _show() -> void:
	if _handle == null or _back == null:
		return
	_handle.prompt = "Tilt \"%s\"" % key[0]
	_handle.enabled = not is_open
	_back.enabled = not is_open
	_close.enabled = is_open
	_close.collision_layer = Interactable.LAYER if is_open else 0 # Or it would hide the books.
