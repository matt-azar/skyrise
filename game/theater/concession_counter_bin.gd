extends Prop
## A brass bin with a swinging flap. Holds whatever is finished with.

const TAKES: Array[String] = ["empty", "cup", "popcorn", "candy", "ticket", "ticket_stub"]

var _flap: Node3D
var _slot: Interactable


func _ready() -> void:
	_flap = pivot(Vector3(0, 0.88, 0.17))
	box(Vector3(0.24, 0.15, 0.008), Vector3(0, -0.075, 0), "brass", _flap)
	words("THANK YOU", 0.026, Vector3(0, -0.075, 0.0055), Color(0.12, 0.06, 0.03), "deco", _flap)
	_slot = handle("Trash", Vector3(0.36, 0.34, 0.4), Vector3(0, 0.82, 0), _use)
	Blocks.light_from_probes(self)


func _wanted() -> bool:
	for id: String in TAKES:
		if Hands.has(self, id):
			return true
	return false


func _process(_delta: float) -> void:
	_slot.prompt = "Throw it away" if _wanted() else "Trash"


func _use(player: Player) -> void:
	var swing := create_tween()
	swing.tween_property(_flap, "rotation:x", 0.8, 0.12)
	for angle: float in [-0.35, 0.2, -0.08, 0.0]:
		swing.tween_property(_flap, "rotation:x", angle, 0.22).set_trans(Tween.TRANS_SINE)
	sound("creak", Vector3(0, 0.8, 0.1), -18.0, 1.8)
	if _wanted():
		Hands.of(player).discard()
		sound("crunch", Vector3(0, 0.4, 0), -12.0, 0.6)
