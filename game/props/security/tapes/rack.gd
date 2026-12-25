extends Prop
## Pigeonholes with a reel for each floor, or the ones from cameras no longer in use.
## A reel handed in anywhere goes back to its own hole.

@export var lost := false

const ROWS := 5 # As in tools/floors/security/room_tapes.py, like the columns.
const PITCH := 0.33
const ROW := 0.4

## Punched labels, kept with their reels.
var labels: Dictionary = {}

var _across := 10
var _entries: Array[Dictionary] = []
var _reels: Dictionary[String, Node3D] = {}
var _holes: Dictionary[String, Interactable] = {}


func _ready() -> void:
	add_to_group(SecurityTapes.RACKS)
	remember()
	if lost:
		_across = 6
	_entries = SecurityTapes.lost() if lost else SecurityTapes.floors(self)
	if not lost:
		words("LAST NIGHT", 0.13, Vector3(0, 2.4, 0.037), Color("e0a040"), "sign")
	for i: int in _entries.size():
		_make_hole(i)
	FloorManager.when_complete(_check)


func _place(i: int) -> Vector3:
	var row := i / _across
	return Vector3((i % _across - (_across - 1) / 2.0) * PITCH, (1.01 if lost else 0.21 + (ROWS - 1 - row) * ROW), 0.05)


func _make_hole(i: int) -> void:
	var entry := _entries[i]
	var id: String = entry.id
	if i >= _across * (1 if lost else ROWS):
		push_warning("The tape rack is too small")
		return
	var hole := handle("Take tape %s" % entry.number, Vector3(0.3, 0.34, 0.2), _place(i) + Vector3(0, 0.17, 0.06), _use.bind(id))
	hole.name = "Hole" + id.to_pascal_case()
	_holes[id] = hole
	_put(id)


func _use(player: Player, id: String) -> void:
	var held := Hands.of(player).item
	var carried := SecurityTapes.id_of(held)
	if carried.begins_with("splice:"):
		Hands.of(player).discard()
		sound("security_tapes_snip", Vector3(0, 1.2, 0), -6.0)
		Captions.say(self, "The spliced tape has no slot here. You put it in the bin.")
		return
	if not carried.is_empty():
		if carried == id or has_reel(id):
			_file(player, held)
		if carried == id:
			return
	if has_reel(id):
		take(player, id)
	elif not carried.is_empty():
		_file(player, held)
	else:
		Captions.say(self, "The tape for this slot has been taken out.")


func take(player: Player, id: String) -> void:
	_remove(id)
	sound("security_tapes_slide", _holes[id].position, -6.0)
	Hands.of(player).take(SecurityTapes.held(self, id, {"label": labels.get(id, "")}))


func has_reel(id: String) -> bool:
	return _reels.has(id)


func _file(player: Player, held: Held) -> void:
	var was_erased: bool = held.data.erased
	Hands.of(player).discard()
	sound("security_tapes_slide", Vector3(0, 1.2, 0), -6.0, 0.85)
	for rack: Node in get_tree().get_nodes_in_group(SecurityTapes.RACKS):
		rack.call(&"accept", held)
	if was_erased:
		Captions.say(self, "The tape is blank. It will be used again tonight.")


## Takes a reel in if it belongs here.
func accept(held: Held) -> void:
	var id := SecurityTapes.id_of(held)
	if _holes.has(id) and not has_reel(id):
		if String(held.data.label).is_empty():
			labels.erase(id)
		else:
			labels[id] = held.data.label
		_put(id)


func _put(id: String) -> void:
	var i := _entries.find_custom(func(entry: Dictionary) -> bool: return entry.id == id)
	var reel := SecurityTapes.reel(_entries[i], labels.get(id, ""))
	add_child(reel)
	reel.position = _place(i)
	reel.rotation.x = -0.06
	_reels[id] = reel
	_holes[id].prompt = "Take tape %s" % _entries[i].number
	Blocks.light_from_probes(reel)


func _remove(id: String) -> void:
	if _reels.has(id):
		_reels[id].queue_free()
		_reels.erase(id)
		_holes[id].prompt = "Put a tape back"


## Reels left in a machine, or carried here from another floor, aren't on the shelf.
func _check() -> void:
	if not is_inside_tree():
		return
	for id: String in SecurityTapes.out(self):
		_remove(id)


func capture() -> Dictionary:
	return {"labels": labels.duplicate()}


func restore(state: Dictionary) -> void:
	labels = (state.get("labels", {}) as Dictionary).duplicate()
	for id: String in _reels.keys():
		if labels.has(id):
			_remove(id)
			_put(id)
	FloorManager.when_complete(_check)
