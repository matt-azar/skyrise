extends Prop
## A dish for metal things, beside the metal detector.

const SPOT := Vector3(0, 0.93, 0)

var inside: Held

var _handle: Interactable


func _ready() -> void:
	_handle = handle("", Vector3(0.42, 0.2, 0.32), SPOT + Vector3(0, 0.07, 0), _use)
	_handle.name = "Dish"
	_refresh()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var out := inside
	inside = null
	if out != null:
		remove_child(out)
	if hands.item != null and hands.item.size.x < 0.45:
		inside = hands.give()
		add_child(inside)
		inside.transform = Transform3D(Basis.IDENTITY, SPOT)
		Blocks.light_from_probes(inside)
	if out != null:
		hands.take(out)
	sound("clink", SPOT, -10.0, 0.8)
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var held := Hands.carried(self)
	if inside == null:
		_handle.prompt = "Look in the dish" if held == null else "Put the %s in the dish" % held.title.to_lower()
	else:
		_handle.prompt = "Take the " + inside.title.to_lower()
	_handle.enabled = inside != null or held != null
