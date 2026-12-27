extends Prop
## An oak stand beside the Dean's chair for a vase of flowers from the sacristy.

var stems: Array = ["lily", "rose", "fern", "lily", "rose", "rose", "fern"]

var _top: Node3D
var _touch: Interactable


func _ready() -> void:
	remember()
	_top = pivot(Vector3(0, 0.93, 0))
	_touch = handle("", Vector3(0.38, 0.75, 0.38), Vector3(0, 0.95, 0), _used)
	_show()


func _process(_delta: float) -> void:
	if CathedralCloister.near(self, 3.5):
		_ask()


func _ask() -> void:
	_touch.prompt = "Take the flowers" if not stems.is_empty() else "Stand the flowers here" if Hands.has(self, CathedralCloisterFlowers.ID) else "Look at the empty stand"


func _used(player: Player) -> void:
	if not stems.is_empty():
		Hands.of(player).take(CathedralCloisterFlowers.make(stems))
		stems = []
	elif Hands.has(self, CathedralCloisterFlowers.ID):
		stems = (Hands.of(player).item.data["stems"] as Array).duplicate()
		Hands.of(player).discard()
	else:
		Captions.say(self, "Flowers are arranged in the sacristy, through the screen.")
		return
	sound("clink", Vector3(0, 0.95, 0), -14.0, 0.8)
	_show()


func _show() -> void:
	if stems.is_empty():
		for child: Node in _top.get_children():
			child.queue_free()
	else:
		CathedralCloisterFlowers.arrange(_top, stems)
	_ask()


func capture() -> Dictionary:
	return {"stems": stems}


func restore(state: Dictionary) -> void:
	stems = (state.get("stems", []) as Array).filter(func(kind: Variant) -> bool: return CathedralCloisterFlowers.KINDS.has(kind))
	_show()
