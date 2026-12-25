extends Prop
## Binoculars on a brass post at the rail, for the far end of the chalkboards.

const ZOOMS: Array[float] = [22.0, 11.0]
const RIMS := preload("res://game/props/casino/keno_rims.gdshader")
const AT := Vector3(0, 1.4, 0)

var zoom := 0

var _glasses: Node3D
var _station: PropStation
var _rims: CanvasLayer
var _yaw := 0.0
var _pitch := 0.0


func _ready() -> void:
	_glasses = pivot(AT)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0.0001, 0), Vector2(0.018, 0), Vector2(0.02, 0.02), Vector2(0.024, 0.07), Vector2(0.034, 0.1), Vector2(0.034, 0.15), Vector2(0.0001, 0.15)], Vector3(side * 0.038, 0, 0.07), "#1c1a1e r0.5", _glasses).rotation.x = -PI / 2.0
		cylinder(0.0355, 0.01, Vector3(side * 0.038, 0, -0.07), "pent_brass", _glasses).rotation.x = PI / 2.0
	cylinder(0.009, 0.08, Vector3(0, 0.005, 0), "pent_brass", _glasses).rotation.x = PI / 2.0
	box(Vector3(0.05, 0.012, 0.02), Vector3(0, 0, 0.02), "pent_brass", _glasses)
	_station = station("Look through the binoculars", "Mouse or [W] [A] [S] [D]  Look      [Space]  Zoom      [Esc]  Leave", Vector3(0.22, 0.2, 0.26), AT, AT + Vector3(0, 0.06, -0.12), AT + Vector3(0, 0.0, -4.0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_pressed)
	set_process(false)


func _begin() -> void:
	zoom = 0
	_yaw = 0.0
	_pitch = -0.02
	_station.field_of_view = ZOOMS[zoom]
	_rims = CanvasLayer.new()
	_rims.layer = 0
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = RIMS
	shade.material = paint
	_rims.add_child(shade)
	add_child(_rims)
	_glasses.hide()
	set_process(true)
	_turn(Vector2.ZERO)


func _end() -> void:
	set_process(false)
	_glasses.show()
	if _rims != null:
		_rims.queue_free()
		_rims = null


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * ZOOMS[zoom] / 75.0)
	elif event.is_action_pressed(&"fire"):
		zoom = (zoom + 1) % ZOOMS.size()
		_station.field_of_view = ZOOMS[zoom]
		sound("click", AT, -20.0, 1.4)


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_turn(-stick * ZOOMS[zoom] * 0.02 * delta)


func _turn(by: Vector2) -> void:
	_yaw = clampf(_yaw + by.x, -1.5, 1.5)
	_pitch = clampf(_pitch + by.y, -0.6, 0.5)
	_station.view.transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0)), Vector3(0, 0.06, -0.12))
