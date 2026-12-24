extends PenthouseTerraceProp
## A shelf with places for six finished pots.

@export var places := 6
@export var apart := 0.34
@export var tops: Array[float] = [1.02, 1.5]

var _pots: Array = [] # {rings, glaze} or null for each place.
var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in places:
		_pots.append(null)
		var spot := pivot(_place(i))
		_shown.append(spot)
		_handles.append(handle("", Vector3(apart * 0.94, 0.4, 0.3), Vector3(0, 0.2, 0.0), func(player: Player) -> void: _use(player, i), spot))
	_describe()


func capture() -> Variant:
	return _pots


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), places):
		_pots[i] = state[i]
		_show(i)


func _place(i: int) -> Vector3:
	var across := places / tops.size()
	return Vector3((i % across - (across - 1) / 2.0) * apart, tops[i / across], 0.0)


func _use(player: Player, i: int) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"pot" and _pots[i] == null:
		_pots[i] = {"rings": held.data.rings, "glaze": held.data.glaze}
		Hands.of(player).discard()
		sound("ice_drop", _place(i), -14.0, 0.7)
	elif _pots[i] != null and held == null:
		Hands.of(player).take(PenthousePot.held(_pots[i].rings, int(_pots[i].glaze)))
		_pots[i] = null
	_show(i)


func _show(i: int) -> void:
	var old := _shown[i].get_node_or_null(^"Pot")
	if old != null:
		_shown[i].remove_child(old)
		old.queue_free()
	if _pots[i] != null:
		var piece := PenthousePot.piece(_pots[i].rings, int(_pots[i].glaze))
		piece.name = "Pot"
		_shown[i].add_child(piece)


func _describe() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	var pot := held != null and held.id == &"pot"
	for i: int in places: # Quiet when there is nothing to put or take.
		_handles[i].enabled = (pot and _pots[i] == null) or (held == null and _pots[i] != null)
		_handles[i].prompt = "Stand the pot here" if pot else "Take the pot"


func _process(_delta: float) -> void:
	if near(3.0):
		_describe()
