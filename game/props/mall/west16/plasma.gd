extends Prop
## A glass ball of tame lightning. It leans toward whoever is watching.

var on := true

var _look: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _light: OmniLight3D
var _handle: Interactable
var _touch := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0.1, 0), Vector2(0.105, 0.02), Vector2(0.09, 0.1), Vector2(0.06, 0.13), Vector2(0.05, 0.14)], Vector3.ZERO, "#1d1f24 r0.35")
	ball(0.022, Vector3(0, 0.3, 0), "#ffd0f0 g2.5")
	cylinder(0.007, 0.16, Vector3(0, 0.21, 0), "#6a4a70 r0.4")
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/mall/west16/plasma.gdshader")
	part(Shapes.sphere(Vector3.ONE * 0.36, _look, 32), Vector3(0, 0.3, 0))
	_hum = loop("loop_mall_plasma", Vector3(0, 0.3, 0), -20.0, 5.0)
	_light = lamp(Vector3(0, 0.3, 0), Color("d070ff"), 0.5, 1.8)
	_handle = handle("Touch the glass", Vector3(0.36, 0.36, 0.36), Vector3(0, 0.3, 0), func(player: Player) -> void:
		var way := (to_local(player.camera.global_position) - Vector3(0, 0.3, 0)).normalized()
		_look.set_shader_parameter(&"finger", way)
		_touch = 4.0
		sound("mall_needle_drop", Vector3(0, 0.3, 0), -16.0, 2.2))
	handle("Switch the lightning", Vector3(0.24, 0.12, 0.24), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3.ZERO, -10.0)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _process(delta: float) -> void:
	_touch = maxf(_touch - delta, 0.0)
	_look.set_shader_parameter(&"touch", smoothstep(0.0, 1.0, _touch))


func _show() -> void:
	_look.set_shader_parameter(&"on", 1.0 if on else 0.0)
	_light.visible = on
	_handle.enabled = on
	if on:
		_hum.play.call_deferred()
	else:
		_hum.stop()
