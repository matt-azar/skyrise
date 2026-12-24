class_name VaultGuardLock
extends Prop
## The guard's half of every lock in the box rooms, in one plate. His key goes in
## and stays in. +Z faces the room.

const TURNED := "vault:guard_turned"

var _key: Node3D
var _light: MeshInstance3D
var _handle: Interactable


static func is_turned(_from: Node) -> bool:
	return bool(Facts.value(TURNED, false))


func _ready() -> void:
	rounded(Vector3(0.3, 0.4, 0.03), 0.006, Vector3(0, 0, 0.015), "vault_bronze")
	cylinder(0.05, 0.02, Vector3(0, -0.04, 0.035), "steel").rotation.x = PI / 2.0
	_key = pivot(Vector3(0, -0.04, 0.047))
	box(Vector3(0.012, 0.05, 0.03), Vector3(0, 0, 0.02), "steel", _key)
	cylinder(0.02, 0.006, Vector3(0, 0, 0.045), "steel", _key)
	_light = ball(0.014, Vector3(0, 0.05, 0.034), "#2a1512 r0.3")
	words("GUARD", 0.05, Vector3(0, 0.13, 0.032), Color("f0dcae"), "serif_bold")
	words("releases one lock of two,\non every box", 0.02, Vector3(0, -0.14, 0.032), Color("f0dcae"), "serif")
	_handle = handle("", Vector3(0.3, 0.4, 0.08), Vector3(0, 0, 0.04), _on_used)
	Facts.fact_changed.connect(_on_fact)
	_show()


func _on_used(player: Player) -> void:
	if is_turned(self):
		Facts.put(TURNED, false)
		sound("vault_bolts", Vector3.ZERO, -8.0, 1.5)
		Hands.of(player).take(VaultKey.held(0))
	elif Hands.has(self, "vault_key:0"):
		Hands.of(player).discard()
		Facts.put(TURNED, true)
		sound("vault_key")
		sound("vault_bolts", Vector3.ZERO, -4.0, 1.3)
		Captions.say(self, "All down the wall, a thousand little clicks.")
	else:
		sound("hotel_locked", Vector3.ZERO, -12.0)
		Captions.say(self, "It wants the guard's key.")
	_show()


func _on_fact(id: String, _value: Variant) -> void:
	if id == TURNED:
		_show()


func _show() -> void:
	var turned := is_turned(self)
	_key.visible = turned
	_key.rotation.z = -PI / 2.0 if turned else 0.0
	_light.material_override = Blocks.material("#7dff8a r0.3 g2" if turned else "#2a1512 r0.3")
	_handle.prompt = "Take the guard's key back" if turned else "Turn the guard's lock"
