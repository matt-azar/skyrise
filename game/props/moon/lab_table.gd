class_name MoonLabTable
extends Prop
## The sorting table. Rocks from the hands or the bag are laid out here, and picked up one at a time.

const TOP := 0.905

var _spots: Dictionary[String, Node3D] = {}
var _put: Interactable
var _rocks: MoonLabRocks


func _ready() -> void:
	_put = handle("Look over the sorting table", Vector3(2.4, 0.1, 1.0), Vector3(0, 0.86, 0), func(player: Player) -> void: _lay_down(player))
	words("AS FOUND", 0.03, Vector3(-0.52, 0.904, 0.45), Color("33413a"), "sign").rotation.x = -PI / 2.0
	words("CUT", 0.03, Vector3(0.52, 0.904, 0.45), Color("33413a"), "sign").rotation.x = -PI / 2.0
	FloorManager.when_complete(_join)


func _join() -> void:
	_rocks = MoonLabRocks.of(self)
	if _rocks == null:
		return
	_rocks.changed.connect(_show)
	_rocks.hands_changed.connect(_describe)
	_show()
	_describe()


func _describe() -> void:
	var has := _rocks.carried()
	_put.prompt = "Look over the sorting table" if has.is_empty() else ("Lay it on the sorting table" if has.size() == 1 else "Empty the bag onto the table")


func _lay_down(player: Player) -> void:
	var has := _rocks.carried()
	if has.is_empty():
		var n := _spots.size()
		Captions.say(self, "Nothing to sort. The rocks are all outside." if n == 0 else "%d on the table, %d in the case. The notebook says which is which." % [n, _rocks.in_case()])
		return
	for id: String in has:
		_rocks.take_from(player, id)
		_rocks.put(id, MoonLabRocks.TABLE)
	sound("moon_lab_rock", Vector3(0, TOP, 0), -6.0)


func _take(player: Player, id: String) -> void:
	if _rocks.where[id] == MoonLabRocks.TABLE and _rocks.give(player, id):
		sound("clink", Vector3(0, TOP, 0), -10.0, 0.8)


## Whole rocks to the left, cut ones to the right, each always in its own place.
func _show() -> void:
	for spot: Node3D in _spots.values():
		spot.queue_free()
	_spots.clear()
	for i: int in _rocks.ids.size():
		var id := _rocks.ids[i]
		if _rocks.where[id] != MoonLabRocks.TABLE:
			continue
		var half := 0.52 if _rocks.is_cut[id] else -0.52
		var at := Vector3(half + (i % 5 - 2) * 0.195, TOP, (i / 5 - 1) * 0.25)
		var spot := pivot(at)
		spot.rotation.y = 0.9 if _rocks.is_cut[id] else i * 1.3 # Sawn faces are turned to the light.
		var look := _rocks.model(id)
		look.scale = Vector3.ONE * 0.74
		spot.add_child(look)
		handle("Take the " + _rocks.title(id).to_lower(), Vector3(0.18, 0.15, 0.2), Vector3(0, 0.08, 0), _take.bind(id), spot)
		_spots[id] = spot
