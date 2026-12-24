class_name DinerShowRack
extends Prop
## Tonight's reels, standing in a wire rack. Take one to a projector, and bring it back.
## The rack never runs dry: a can that got lost is back the next time somebody looks.

const ACROSS := 4
const STEP := Vector2(0.335, 0.36)
const LOW := 0.92

var _slots: Array[Interactable] = []
var _cans: Array[Node3D] = []
var _in: Array[bool] = []
var _holds: Array[String] = []


func _ready() -> void:
	remember()
	for id: String in DinerShow.EVENING:
		if not DinerShow.DRAWN.has(id):
			_holds.append(id)
	if Feature.is_here(DinerShow.BORROWED):
		_holds.append(DinerShow.BORROWED)
	for i: int in _holds.size():
		var at := Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * STEP.x, LOW + (2 - floori(float(i) / ACROSS)) * STEP.y + 0.16, 0.1)
		var slot := handle("", Vector3(0.31, 0.32, 0.12), at, _use.bind(i))
		var tilt := pivot(Vector3.ZERO, slot)
		tilt.rotation.x = deg_to_rad(74)
		var can := DinerShowReels.can(_holds[i])
		can.position.y = -0.02
		tilt.add_child(can)
		_slots.append(slot)
		_cans.append(can)
		_in.append(true)
	Blocks.light_from_probes(self)
	_update()


func slot_of(id: String) -> Interactable:
	return _slots[_holds.find(id)] if id in _holds else null


func _use(player: Player, i: int) -> void:
	var carried := DinerShowReels.carried(self)
	var back := _holds.find(carried)
	if back >= 0:
		Hands.of(player).discard()
		_in[back] = true
	if back != i:
		_in[i] = false
		Hands.of(player).take(DinerShowReels.held(_holds[i]))
	sound("film_can", _slots[i].position, -10.0)
	_update()


func _update() -> void:
	for i: int in _holds.size():
		_cans[i].visible = _in[i]
		_slots[i].prompt = ("Take " if _in[i] else "Return ") + DinerShow.title_of(_holds[i])


func capture() -> Variant:
	return _in


func restore(state: Variant) -> void:
	for i: int in _in.size(): # Whatever was carried off came home.
		_in[i] = true
	_update()
