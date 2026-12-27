@tool
class_name HauntedStudyBookcase
extends Door
## The bookcase in the library's east wall that is a door. It opens when all
## four busts look at what suits them, when "A Short Way In" is pulled, or from
## behind by its handle. Its origin is the middle of the opening on the floor.

const Shelves := preload("res://game/props/penthouse/library_shelves.gd")
const LEAF := "res://game/props/generated/haunted_study_leaf.tscn" # Loaded late, as it is made from data.
const GROUP := &"haunted_study_bookcase"
const WIDE := 1.36
const TALL := 2.285
const DEEP := 0.26
const HINGE := Vector3(-0.68, 0, 0.17)
const SWUNG := deg_to_rad(-112.0)
const SWING_SECONDS := 3.2
const KEY := "A Short Way In"
const KEY_AT := Vector2(0.17, 3) # Where it stands along its row, and the row.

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
	var unseen := Node3D.new() # HauntedHouse panels the first child of every door. This isn't that kind.
	unseen.name = "NoPanels"
	unseen.hide()
	add_child(unseen)
	move_child(unseen, 0)
	add_to_group(FloorManager.PERSIST)
	add_to_group(GROUP)
	Shelves.fill(leaf, 116, range(6), [[int(KEY_AT.y), KEY_AT.x, 0.05]]).multimesh.mesh = BoundBooks.shelved()
	Shelves.fill(self, 117, [6, 7, 8], []).multimesh.mesh = BoundBooks.shelved() # These stay where they are.
	var size := Vector3(0.042, 0.24, 0.17)
	_book = Shelves.single(leaf, KEY, "#8a6a3e", size, Vector3(KEY_AT.x, Shelves.ROWS[int(KEY_AT.y)], Shelves.FRONT + 0.03))
	(_book.get_child(0) as MeshInstance3D).mesh = BoundBooks.shelved()
	Blocks.add_mesh(_book, "Worn", Blocks.rounded_mesh(Vector3(0.036, 0.02, 0.012), 0.005, "#c9b080 r0.9"), Vector3(0, size.y - 0.006, -0.008))
	_handle = Interactable.new()
	_handle.prompt = "Pull \"%s\"" % KEY
	_handle.position = Vector3(0, size.y / 2.0, 0)
	_book.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", Vector3(0.07, size.y, 0.1), Vector3.ZERO)
	_handle.used.connect(_on_used)
	_back = Interactable.new()
	_back.prompt = "Push the back of the bookcase"
	_back.position = middle + Vector3(0.35, 1.05, -DEEP / 2.0 + 0.02)
	_hinge.add_child(_back)
	Blocks.add_shape(_back, "Shape", Vector3(0.4, 0.5, 0.16), Vector3.ZERO)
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
	var opened := not is_zero_approx(float(state))
	_swing(opened, SWUNG if opened else 0.0, true)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	var was := is_open
	is_open = opening
	_show()
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0 # It passes through the player instead of trapping them.
	if instant:
		_hinge.rotation.y = angle
		_settle()
		return
	if opening and not was:
		HauntedStudy.tell(self, &"bookcase", {"open": true})
	_tween = create_tween()
	if opening:
		Sounds.play(_book, "penthouse_library_tilt", Vector3.ZERO, -6.0)
		_tween.tween_property(_book, ^"rotation:x", deg_to_rad(24.0), 0.3).set_trans(Tween.TRANS_SINE)
		_tween.tween_interval(0.5)
	_tween.tween_callback(func() -> void: Sounds.play(self, "penthouse_library_swing", Vector3(0, 0.8, 0.2), -4.0, 0.8))
	_tween.tween_property(_hinge, ^"rotation:y", angle, SWING_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_book, ^"rotation:x", 0.0, 0.5).set_delay(0.3)
	_tween.tween_callback(_settle)


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return at.z > -DEEP - 0.36 and at.z < 0.36 and at.x > -0.36 and at.x < WIDE + 0.36 and absf(at.y) < 2.0


func _show() -> void:
	if _handle == null or _back == null or _close == null:
		return
	_handle.enabled = not is_open
	_back.enabled = not is_open
	_close.enabled = is_open
	_close.collision_layer = Interactable.LAYER if is_open else 0 # Or it would hide the books.
