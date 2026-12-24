class_name HauntedDustCover
extends HauntedAtticProp
## Something under a dust sheet. Pull the sheet off to see what. One of them has
## nothing under it. That sheet stays up, and does not always stay put.

@export_enum("horse", "statue", "chair", "nothing") var what := "horse"
@export var covers: Array = [0.7, 1.0, 0.9]
@export var falls_to: Array = [0, 0, 0.9]
## Other places on the floor for the one with nothing under it: [x, z, yaw].
@export var haunts: Array = []

const FINDINGS: Dictionary[String, String] = {
	"horse": "A rocking horse. It has been waiting its turn.",
	"statue": "A stone angel, returned by the customer. No reason given.",
	"chair": "A good chair. The seat is warm.",
}

var pulled := false
var peeks := 0

var _size: Vector3
var _sheet: MeshInstance3D
var _heap: MeshInstance3D
var _handle: Interactable
var _hidden: Array[Node3D] = [] # Left where they are, as baked light finds them by name.
var _nod: Interactable
var _swing := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	_size = Vector3(covers[0], covers[1], covers[2])
	_sheet = part(HotelCovered.drape(_size, Blocks.material("#b3a994 r1")), Vector3.ZERO)
	_handle = handle("Pull off the sheet", _size + Vector3(0.1, 0.05, 0.1), Vector3(0, _size.y / 2.0, 0), func(_by: Player) -> void: pull())
	set_process(false)
	if what == "nothing":
		_shoulders()
		HauntedHouse.behind_back(self, 21.0, Vector3(0, 1.2, 0), _wander)
		return
	_heap = part(HotelCovered.drape(Vector3(0.6, 0.12, 0.42), Blocks.material("#b3a994 r1"), 3), Vector3(falls_to[0], falls_to[1], falls_to[2]))
	for child: Node in get_children(): # The thing itself is in the prop's data.
		if child is MeshInstance3D and child != _sheet and child != _heap or child.scene_file_path != "":
			_hidden.append(child as Node3D)
	if what == "horse":
		_nod = handle("Push the rocking horse", Vector3(0.4, 0.8, 1.0), Vector3(0, 0.6, 0), func(_by: Player) -> void: _rock(0.2))
	_show()


## A head and shoulders under the cloth.
func _shoulders() -> void:
	var head := HotelCovered.drape(Vector3(0.24, 0.3, 0.26), Blocks.material("#b3a994 r1"), 5)
	part(head, Vector3(0, _size.y - 0.06, 0), _sheet)


func pull() -> void:
	if what == "nothing":
		_peek()
		return
	if pulled:
		return
	pulled = true
	sound("haunted_attic_sheet_drop", Vector3(0, _size.y, 0), -5.0)
	allow(_handle, false)
	_show_hidden(true)
	var lands := Vector3(falls_to[0], falls_to[1], falls_to[2])
	var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_sheet, ^"position", lands, 0.75)
	fall.tween_property(_sheet, ^"scale", Vector3(0.6, 0.12, 0.5), 0.75)
	fall.chain().tween_callback(func() -> void:
		_show()
		if what == "horse":
			_rock(0.12))
	Captions.say(self, FINDINGS[what])


## Lifts the cloth. There is nobody. It settles again as it was.
func _peek() -> void:
	if _sheet.position.y > 0.01:
		return
	peeks += 1
	sound("haunted_attic_sheet_drop", Vector3(0, 1, 0), -10.0, 1.3)
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(_sheet, ^"position:y", 0.62, 0.5)
	lift.tween_interval(1.3)
	lift.tween_property(_sheet, ^"position:y", 0.0, 1.4)
	Captions.say(self, ["There is nothing under it.", "There is nothing under it. It stays up all the same.", "Nothing. It leans a little toward you.", "It would rather you stopped."][mini(peeks - 1, 3)])


## Stands somewhere else, facing the player, but only unseen.
func _wander() -> void:
	var at_home := house()
	if haunts.is_empty() or at_home == null or not is_near() or at_home.is_at_peace():
		return
	var spot: Array = haunts[randi() % haunts.size()]
	var there := Vector3(spot[0], position.y, spot[1])
	var point := (get_parent() as Node3D).to_global(there)
	if at_home.distance(point) < 1.6 or at_home.is_watched(point + Vector3.UP * 1.2):
		return
	position = there
	var way := at_home.player().global_position - global_position
	rotation.y = atan2(way.x, way.z)


func _show() -> void:
	_sheet.visible = not pulled
	_heap.visible = pulled
	_show_hidden(pulled)
	allow(_handle, not pulled)
	if _nod != null:
		allow(_nod, pulled)
	for seat: Node in find_children("*", "Seat", true, false):
		(seat as Seat).enabled = pulled


func _show_hidden(on: bool) -> void:
	for thing: Node3D in _hidden:
		thing.visible = on


func _rock(by: float) -> void:
	_swing = by
	set_process(true)
	sound("creak", Vector3(0, 0.2, 0), -14.0, 1.2)


func _process(delta: float) -> void:
	_clock += delta
	_swing *= exp(-delta * 0.12)
	if _swing < 0.004:
		_swing = 0.0
		set_process(false)
	for thing: Node3D in _hidden:
		thing.rotation.x = _swing * sin(_clock * 3.1)


func capture() -> Variant:
	return pulled


func restore(state: Variant) -> void:
	pulled = bool(state)
	if what != "nothing":
		_show()
