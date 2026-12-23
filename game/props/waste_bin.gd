extends Prop
## A bin that takes whatever the player carries.

@export var slot := Vector3(0, 1.0, 0.25)

var _handle: Interactable
var _flap: Node3D


func _ready() -> void:
	_flap = pivot(slot + Vector3(0, 0.09, 0))
	box(Vector3(0.36, 0.18, 0.012), Vector3(0, -0.09, 0), "#3a3c40 r0.4", _flap)
	words("THANK YOU", 0.05, Vector3(0, -0.09, 0.008), Color("d8d4c8"), "sign", _flap)
	_handle = handle("Push the flap", Vector3(0.42, 0.34, 0.12), slot, func(player: Player) -> void:
		var hands := Hands.of(player)
		sound("click", slot, -6.0, 0.6)
		var swing := create_tween()
		swing.tween_property(_flap, "rotation:x", -0.9, 0.12)
		swing.tween_property(_flap, "rotation:x", 0.35, 0.2)
		swing.tween_property(_flap, "rotation:x", 0.0, 0.25)
		if hands.item != null:
			hands.discard())


func _process(_delta: float) -> void:
	var held := Hands.carried(self) if _handle != null else null
	_handle.prompt = "Push the flap" if held == null else "Throw away " + held.title.to_lower()
