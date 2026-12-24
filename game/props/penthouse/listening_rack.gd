extends Prop
## Records on the wall with their covers out. Any record can go in any gap.
##
## A record that got lost, on another floor or behind the couch, is back on the
## wall the next time the floor loads.

const COLUMNS := 4
const STEP := Vector2(0.37, 0.4)

var slots: Array[String] = ["flaxen_hair", "arabesque", "sarabande", "reverie", "mazurka", "", "tin_roof", "dinner_for_two"]

var _stands: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	add_to_group(PenthouseRecords.RACK)
	remember()
	for i: int in slots.size():
		var stand := pivot(Vector3((i % COLUMNS - 1.5) * STEP.x, 0.605 - i / COLUMNS * STEP.y, 0.055))
		stand.rotation.x = deg_to_rad(80)
		_stands.append(stand)
		_handles.append(handle("", Vector3(0.32, 0.32, 0.08), stand.position + Vector3(0, 0, 0.02), _use.bind(i)))
	_show()
	FloorManager.when_complete(_find_lost)


func capture() -> Variant:
	return slots


func restore(state: Variant) -> void:
	for i: int in slots.size():
		slots[i] = String(state[i])
	_show()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 8 == 0 and PenthouseRecords.is_near(self):
		_describe()


func _use(player: Player, i: int) -> void:
	var carried := PenthouseRecords.carried(self)
	var here := slots[i]
	if here.is_empty() and carried.is_empty():
		return
	if not carried.is_empty():
		Hands.of(player).discard()
	slots[i] = carried
	if not here.is_empty():
		Hands.of(player).take(PenthouseRecords.held(here))
	sound("page", _stands[i].position, -10.0, 0.75)
	_show()


func _show() -> void:
	for i: int in slots.size():
		for old: Node in _stands[i].get_children():
			old.queue_free()
		if not slots[i].is_empty():
			_stands[i].add_child(PenthouseRecords.sleeve(slots[i]))
	_describe()


func _describe() -> void:
	var carried := not PenthouseRecords.carried(self).is_empty() if is_inside_tree() else false
	for i: int in slots.size():
		_handles[i].enabled = carried or not slots[i].is_empty()
		if slots[i].is_empty():
			_handles[i].prompt = "Put the record here"
		else:
			_handles[i].prompt = ("Swap for " if carried else "Take ") + String(PenthouseRecords.find(slots[i]).title)


func _find_lost() -> void:
	if not is_inside_tree():
		return
	var known: Array[String] = slots.duplicate()
	known.append(PenthouseRecords.carried(self))
	for node: Node in get_tree().get_nodes_in_group(PenthouseRecords.PLAYER):
		known.append(String(node.get(&"disc")))
	for record: Dictionary in PenthouseRecords.RECORDS.slice(0, 8):
		if record.id not in known and slots.has(""):
			slots[slots.find("")] = record.id
	if "the_room" not in known:
		get_tree().call_group(PenthouseRecords.CABINET, &"get_back")
	_show()
