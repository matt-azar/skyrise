extends Prop
## The walk-in cooler: a heavy door with a long handle, and a cold little room behind it.
##
## The origin is on the floor in the middle of the doorway, and the room lies toward -Z.

const WIDE := 0.9
const HIGH := 2.05

var open := false

var _door: AnimatableBody3D
var _use: Interactable
var _tween: Tween
var _light: OmniLight3D
var _fog: CPUParticles3D


func _ready() -> void:
	remember()
	_door = AnimatableBody3D.new()
	_door.sync_to_physics = false
	_door.position = Vector3(-WIDE / 2.0, 0, 0.05)
	add_child(_door)
	Blocks.add_shape(_door, "Shape", Vector3(WIDE, HIGH, 0.09), Vector3(WIDE / 2.0, HIGH / 2.0, 0))
	rounded(Vector3(WIDE - 0.01, HIGH - 0.02, 0.09), 0.02, Vector3(WIDE / 2.0, HIGH / 2.0, 0), "#d5dad8 r0.35 m0.5", _door)
	rounded(Vector3(WIDE - 0.2, 0.3, 0.012), 0.005, Vector3(WIDE / 2.0, 0.35, 0.046), "chrome", _door)
	for y: float in [0.3, 1.7]:
		rounded(Vector3(0.18, 0.06, 0.02), 0.008, Vector3(0.09, y, 0.052), "chrome", _door)
	tube([Vector3(WIDE - 0.1, 0.95, 0.05), Vector3(WIDE - 0.1, 0.97, 0.1), Vector3(WIDE - 0.1, 1.25, 0.1), Vector3(WIDE - 0.1, 1.27, 0.05)], 0.014, "chrome", _door)
	words("COLD STORAGE\nKEEP SHUT", 0.075, Vector3(WIDE / 2.0, 1.62, 0.047), Color("12595c"), "sign", _door).line_spacing = -6.0
	_use = handle("Open the cooler", Vector3(WIDE, 1.2, 0.14), Vector3(WIDE / 2.0, 1.1, 0.03), func(_player: Player) -> void: swing(not open), _door)
	handle("Take a glass of milk", Vector3(0.5, 0.3, 0.3), Vector3(-0.42, 1.12, -1.12), func(player: Player) -> void:
		if open:
			HotelFood.swap(player, HotelFood.held_drink("milk"))
			sound("hotel_clink", Vector3(-0.4, 1.1, -1.0), -10.0))
	_light = lamp(Vector3(0, 2.0, -0.75), Color("d8f0ff"), 0.0, 2.6)
	_light.visible = false
	_fog = HotelFood.steam(self, Vector3(0, 0.12, 0.05), 0.35, 14, 0.1)
	_fog.direction = Vector3(0, 0.05, 1)
	_fog.emitting = false
	_ajar(1.0 if open else 0.0)


func capture() -> Variant:
	return {"open": open}


func restore(state: Variant) -> void:
	open = bool(state.get("open", false))
	_settle()


func swing(now: bool) -> void:
	open = now
	sound("fridge_open" if open else "fridge_close", Vector3(0.3, 1.1, 0.1), -2.0, 0.75)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_ajar, 0.0 if open else 1.0, 1.0 if open else 0.0, 0.9)
	_settle(false)


func _settle(at_once := true) -> void:
	_use.prompt = "Close the cooler" if open else "Open the cooler"
	_light.visible = open
	_light.light_energy = 0.9
	_fog.emitting = open
	if at_once:
		_ajar(1.0 if open else 0.0)


func _ajar(share: float) -> void:
	_door.rotation.y = -share * 1.75
