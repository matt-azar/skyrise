extends Prop
## A coin telescope on the vista. It is aimed at a small painted range of
## mountains on the fence, where it is nearly morning.

const SECONDS := 70.0
const EYE := Vector3(0, 1.42, 0.2)

## Where the range is, from this prop.
@export var view_at := Vector3(0, 1.32, -4.0)

var left := 0.0

var _station: PropStation
var _head: Node3D
var _aim := Vector2.ZERO
var _mask: CanvasLayer
var _tick: AudioStreamPlayer3D
var _shutter: ColorRect


func _ready() -> void:
	_head = pivot(Vector3(0, 1.36, 0))
	lathe([Vector2(0.10, -0.24), Vector2(0.115, -0.22), Vector2(0.115, 0.1), Vector2(0.085, 0.16), Vector2(0.05, 0.2), Vector2(0.05, 0.25)], Vector3.ZERO, "#0f7a78 r0.35 m0.4", _head).rotation.x = PI / 2.0
	rounded(Vector3(0.1, 0.1, 0.1), 0.02, Vector3(0, -0.12, 0), "#aab4b6 r0.3 m0.8", _head)
	_tick = loop("loop_reststop_scope", Vector3(0, 1.3, 0), -20.0, 4.0)
	_station = station("Look through the telescope", "", Vector3(0.34, 0.5, 0.6), Vector3(0, 1.36, 0.05), EYE, view_at)
	_station.field_of_view = 14.0
	_station.began.connect(_look)
	_station.finished.connect(_step_back)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and left <= 0.0 and RestStop.of(self).pay(self):
			left = SECONDS
			_tick.play()
			sound("reststop_scope", Vector3(0, 1.3, 0), -8.0)
			fact("reststop_vista")
			_say())
	_mask = CanvasLayer.new()
	_mask.layer = 0
	add_child(_mask)
	_shutter = ColorRect.new()
	_shutter.color = Color.BLACK
	_shutter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mask.add_child(_shutter)
	var ring := ColorRect.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = "shader_type canvas_item; void fragment() { vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.40, 0.46, length(p))); }"
	ring.material = paint
	_mask.add_child(ring)
	_mask.hide()


func _say() -> void:
	_station.say_hint("[Arrows]  Look around" if left > 0.0 else "[Space]  Quarter (%d)" % RestStop.of(self).quarters())


func _look() -> void:
	_mask.show()
	_aim = Vector2.ZERO
	_say()


func _step_back() -> void:
	_mask.hide()


func _process(delta: float) -> void:
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			_tick.stop()
			sound("reststop_scope", Vector3(0, 1.3, 0), -8.0, 0.8)
			if _station.in_use():
				_say()
	_shutter.color.a = move_toward(_shutter.color.a, 0.0 if left > 0.0 else 1.0, delta * 4.0)
	if not _station.in_use():
		return
	_aim += _station.stick() * delta * 0.09
	_aim = _aim.clamp(Vector2(-0.17, -0.05), Vector2(0.17, 0.05))
	var way := (view_at - EYE).normalized()
	_station.view.transform = Transform3D(Basis.looking_at(way) * Basis.from_euler(Vector3(-_aim.y, -_aim.x, 0)), EYE - _station.position)
	_head.rotation = Vector3(-_aim.y, -_aim.x, 0)
