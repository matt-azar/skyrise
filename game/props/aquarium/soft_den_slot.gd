extends Prop
## A brass flap in the wall by the den. Things put in it end up in the water.

var _flap: Node3D
var _handle: Interactable


func _ready() -> void:
	_flap = pivot(Vector3(0, 1.36, 0.06))
	rounded(Vector3(0.24, 0.22, 0.012), 0.005, Vector3(0, -0.11, 0), "aq_brass", _flap)
	tube([Vector3(-0.05, -0.185, 0.004), Vector3(-0.045, -0.185, 0.03), Vector3(0.045, -0.185, 0.03), Vector3(0.05, -0.185, 0.004)], 0.006, "aq_brass", _flap)
	_handle = handle("Knock on the flap", Vector3(0.32, 0.32, 0.14), Vector3(0, 1.25, 0.08), _use)
	_handle.name = "Slot"


func _process(_delta: float) -> void:
	_handle.prompt = "Put the jar in" if Hands.has(self, "puzzle_jar") else "Knock on the flap"


func _use(player: Player) -> void:
	var octopus := Prospera.find(self)
	var swing := create_tween()
	if octopus != null and Hands.has(self, "puzzle_jar") and octopus.jar == "held":
		swing.tween_property(_flap, "rotation:x", -1.1, 0.3).set_trans(Tween.TRANS_SINE)
		swing.tween_interval(0.35)
		swing.tween_property(_flap, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Hands.of(player).discard()
		octopus.take_jar()
		sound("splat", Vector3(0, 1.3, 0), -18.0, 0.7)
		return
	swing.tween_property(_flap, "rotation:x", -0.12, 0.06)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.12)
	sound("button", Vector3(0, 1.3, 0.05), -10.0, 0.5)
	if octopus != null:
		octopus.call_over()
