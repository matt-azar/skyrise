extends Prop
## A brass wheel that turns one of the garden's settings on and off. The
## fountain's and the mister's valves build on it.

const TURN := 1.75 # Times round from shut to open.
const SECONDS := 1.5

var garden: Garden
## The setting it turns.
var key: StringName
var words_on := "Close the valve"
var words_off := "Open the valve"
var wheel_at := Vector3(0, 1, 0.1)
var wheel_radius := 0.09

var _wheel: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	garden = Garden.of(self)
	GreenhouseClimate.of(self)
	_wheel = GreenhouseParts.wheel(self, wheel_radius, wheel_at)
	_handle = handle("", Vector3(wheel_radius * 2.4, wheel_radius * 2.6, 0.12), wheel_at, func(_player: Player) -> void:
		garden.put(key, not garden.value(key, false))
		fact(String(name)))
	garden.changed.connect(func(changed: StringName) -> void:
		if changed == key:
			_turn())
	_wheel.rotation.z = -TAU * TURN if garden.value(key, false) else 0.0
	_describe()


func _turn() -> void:
	_describe()
	sound("greenhouse_valve", wheel_at, -6.0, randf_range(0.95, 1.05))
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_wheel, ^"rotation:z", -TAU * TURN if garden.value(key, false) else 0.0, SECONDS)


func _describe() -> void:
	_handle.prompt = words_on if garden.value(key, false) else words_off
