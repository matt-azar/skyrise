extends Prop
## A stall's name in neon. The breaker panel in the back turns it off and on.

const GROUP := &"food_neon"

@export var stall := "noodles"

var on := true

var _name_label: Label3D
var _light: OmniLight3D
var _tint: Color
var _flicker := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var data := FoodCourt.stall(stall)
	_tint = Color(String(data.color))
	_name_label = words(data.name, 0.5, Vector3(0, 0.36, 0.09), _tint, "round")
	_name_label.outline_size = 5
	_light = lamp(Vector3(0, 0.1, 1.0), _tint, 1.5, 5.0)
	_show()


func switch(now: bool) -> void:
	on = now
	_flicker = 0.7 if on else 0.0
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _process(delta: float) -> void:
	if _flicker > 0.0:
		_flicker -= delta
		_glow(1.0 if randf() > 0.4 or _flicker <= 0.0 else 0.1)


func _show() -> void:
	_glow(1.0 if on else 0.0)


func _glow(amount: float) -> void:
	_light.light_energy = 1.5 * amount
	_name_label.modulate = Color(_tint.r * 1.3, _tint.g * 1.3, _tint.b * 1.3).lerp(Color(0.1, 0.1, 0.11), 1.0 - amount)
	_name_label.outline_modulate = _tint.lightened(0.5) if amount > 0.5 else Color(0.06, 0.06, 0.07)
