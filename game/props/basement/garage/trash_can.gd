extends Prop
## An open trash can. It only offers itself to somebody carrying something.

const RIM := Vector3(0, 0.88, 0)

var _mouth: Interactable


func _ready() -> void:
	_mouth = handle("Throw away", Vector3(0.6, 0.16, 0.6), RIM, _throw)
	_mouth.collision_layer = 0


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_mouth.collision_layer = 0 if held == null else Interactable.LAYER
	if held != null:
		_mouth.prompt = "Throw away " + held.title.to_lower()


func _throw(player: Player) -> void:
	if Hands.of(player).item == null:
		return
	sound("click", RIM, -6.0, 0.45)
	Hands.of(player).discard()
