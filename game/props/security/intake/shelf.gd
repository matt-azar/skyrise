class_name SecurityShelf
extends Node3D
## Things that can be taken from their places and put back. A shelf in
## data/security/<file>.json lists them as [thing, [x, y, z], yaw].

signal changed

var here: Array = []
## Shut behind a door, nothing can be taken.
var open := true

var _things: Array[String] = []
var _places: Array[Node3D] = []
var _handles: Array[Interactable] = []


static func add(parent: Node3D, list: Array, is_open := true) -> SecurityShelf:
	var made := SecurityShelf.new()
	parent.add_child(made)
	for entry: Array in list:
		made._add(entry[0], Vector3(entry[1][0], entry[1][1], entry[1][2]), float(entry[2]) if entry.size() > 2 else 0.0)
	made.open = is_open
	made._show()
	return made


func set_open(now: bool) -> void:
	open = now
	_show()


## Every one of them is in its place again.
func fill() -> void:
	here.fill(true)
	_show()


func put_state(state: Array) -> void:
	for i: int in mini(state.size(), here.size()):
		here[i] = bool(state[i])
	_show()


func _add(thing: String, at: Vector3, yaw: float) -> void:
	var place := Node3D.new()
	place.position = at
	place.rotation_degrees.y = yaw
	add_child(place)
	place.add_child(_look_of(thing))
	var size := SecurityThings.size_of(thing)
	var handle := Interactable.new()
	handle.position = at + Vector3.UP * size.y / 2.0
	handle.rotation_degrees.y = yaw
	add_child(handle)
	Blocks.add_shape(handle, "Shape", size.max(Vector3.ONE * 0.07) + Vector3.ONE * 0.012, Vector3.ZERO)
	handle.used.connect(_use.bind(here.size()))
	handle.name = "Thing%d" % here.size()
	here.append(true)
	_things.append(thing)
	_places.append(place)
	_handles.append(handle)


static func _look_of(thing: String) -> Node3D:
	var about := SecurityThings.spec(thing)
	if String(about.get("kind", "")) == "mug":
		return BreakMug.shape(about.get("mark", ""), about.get("color", "#e8dcc0"))
	return SecurityThings.model(thing)


func _use(player: Player, which: int) -> void:
	var hands := Hands.of(player)
	if here[which]:
		here[which] = false
		hands.take(SecurityThings.held(_things[which]))
	elif _fits(which):
		hands.discard()
		here[which] = true
	else:
		return
	Sounds.play(self, SecurityThings.spec(_things[which]).get("put", "rustle"), _places[which].position, -14.0, randf_range(0.9, 1.1))
	_show()
	changed.emit()


func _fits(which: int) -> bool:
	var held := Hands.carried(self)
	return held != null and String(held.data.get("thing", "")) == _things[which]


func _show() -> void:
	for i: int in here.size():
		_places[i].visible = here[i]
	_refresh()
	set_process(open and false in here) # Only then can something be put back.


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	for i: int in here.size():
		var title := String(SecurityThings.spec(_things[i]).title).to_lower()
		_handles[i].enabled = open and (here[i] or is_inside_tree() and _fits(i))
		_handles[i].collision_layer = Interactable.LAYER if _handles[i].enabled else 0
		_handles[i].prompt = ("Take the " if here[i] else "Put back the ") + title
