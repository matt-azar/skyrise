extends Prop
## The suite's electric fire: bars that glow, and a flicker behind the grate.

@export var on := true

var _bars: MeshInstance3D
var _cold: MeshInstance3D
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	for hot: bool in [true, false]:
		var bars := part(HotelParts.shared("hearth %s" % hot, func() -> Array:
			var parts: Array = []
			for i: int in 5:
				parts.append(HotelParts.box(0.026, 0.3 + 0.07 * (2 - absi(i - 2)), 0.026, (i - 2) * 0.13, 0.17, 0.02, "#ff5a18 g1.3" if hot else "#4a4038 r0.7", 0.012))
			return parts), Vector3.ZERO)
		if hot:
			_bars = bars
			var glow := ShaderMaterial.new()
			glow.shader = load("res://game/props/hotel/ember.gdshader") as Shader
			glow.set_shader_parameter(&"even", 1.0)
			_bars.material_override = glow
		else:
			_cold = bars
	_light = lamp(Vector3(0, 0.45, 0.45), Color(1, 0.55, 0.26), 1.6, 3.8)
	_hum = loop("loop_hotel_hearth", Vector3(0, 0.4, 0.2), -14.0, 8.0)
	_handle = handle("", Vector3(0.16, 0.16, 0.1), Vector3(0.62, 0.62, 0.24), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3(0.6, 0.6, 0.2), -8.0, 0.8)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(saved: Variant) -> void:
	on = bool(saved)
	_show()


func _show() -> void:
	_bars.visible = on
	_cold.visible = not on
	_light.visible = on
	_handle.prompt = "Turn off the fire" if on else "Turn on the fire"
	if on:
		FloorManager.when_complete(_hum.play)
	else:
		_hum.stop()
