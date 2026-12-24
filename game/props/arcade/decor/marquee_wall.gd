extends Prop
## Eight signs saved from machines that were scrapped, wired to one switch.

const GAMES: Array[String] = ["pretzel_panic", "high_iron", "taxi_to_mars", "submarine_sunday", "bodega_cat", "tunnel_fourteen", "vending_zero", "glass_harbor"]

var is_on := true

var _lit: MeshInstance3D
var _dark: MeshInstance3D
var _lever: Node3D
var _switch: Interactable
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	remember()
	_lit = _signs(1.0)
	_dark = _signs(0.0)
	_lever = pivot(Vector3(0, -0.66, 0.045))
	var kit := ModelKit.new()
	kit.box(Vector3(0.012, 0.045, 0.012), Vector3(0, 0.018, 0.008), "#c22b2f", 0.004, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.finish(_lever, 12.0)
	for y: float in [0.3, -0.25]:
		_lamps.append(lamp(Vector3(0, y, 0.6), Color("ffd6b0"), 0.6, 2.2))
	_switch = handle("", Vector3(0.14, 0.2, 0.09), Vector3(0, -0.66, 0.03), _flip)
	_show()


func capture() -> bool:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _flip(_player: Player) -> void:
	is_on = not is_on
	sound("breaker" if is_on else "switch", _lever.position, -6.0)
	_show()


func _show() -> void:
	_lit.visible = is_on
	_dark.visible = not is_on
	_lever.rotation.x = deg_to_rad(-24) if is_on else deg_to_rad(204)
	for light: OmniLight3D in _lamps:
		light.visible = is_on
	_switch.prompt = "Turn off the old signs" if is_on else "Turn on the old signs"


func _signs(glow: float) -> MeshInstance3D:
	var kit := ModelKit.new()
	for i: int in GAMES.size():
		kit.art("marquee/" + GAMES[i], 0.22, Vector3(-0.475 + (i % 2) * 0.95, 0.465 - (i / 2) * 0.31, 0.0665), Vector3.ZERO, glow)
	return kit.finish(self)
