extends Prop
## Opera glasses on a stand at the gallery rail, for the salon and the city.

const ZOOMS: Array[float] = [26.0, 13.0, 6.0]
const SPEED := 0.022 # Radians a second for each degree of view.
const RIMS := "
shader_type canvas_item;
uniform float shape = 1.78;
void fragment() {
	vec2 at = (UV - 0.5) * vec2(shape, 1.0);
	float near = min(length(at - vec2(0.27, 0.0)), length(at + vec2(0.27, 0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.43, 0.47, near));
}
"

var zoom := 0

var _glasses: Node3D
var _place: PropStation
var _rims: CanvasLayer
var _yaw := 0.0
var _pitch := 0.0


func _ready() -> void:
	_glasses = pivot(Vector3(0, 1.36, 0))
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0.018, 0), Vector2(0.021, 0.01), Vector2(0.018, 0.05), Vector2(0.024, 0.07), Vector2(0.032, 0.12), Vector2(0.032, 0.13), Vector2(0.026, 0.13)], Vector3(side * 0.036, 0, 0.055), "#e8dcc0 r0.25", _glasses).rotation.x = -PI / 2.0
		for band: Array in [[0.0225, 0.0], [0.034, -0.068]]:
			lathe([Vector2(band[0] - 0.004, 0), Vector2(band[0], 0), Vector2(band[0], 0.008), Vector2(band[0] - 0.004, 0.008)], Vector3(side * 0.036, 0, 0.056 + band[1]), "pent_brass", _glasses).rotation.x = -PI / 2.0
	cylinder(0.01, 0.07, Vector3(0, 0, 0), "pent_brass", _glasses).rotation.x = PI / 2.0
	box(Vector3(0.07, 0.008, 0.014), Vector3(0, 0, 0.02), "pent_brass", _glasses)
	box(Vector3(0.07, 0.008, 0.014), Vector3(0, 0, -0.03), "pent_brass", _glasses)
	tube([Vector3(0, 1.24, 0), Vector3(0, 1.35, 0)], 0.01, "pent_brass")
	_place = station("Look through the opera glasses", "Mouse or [W] [A] [S] [D]  Look      [Space]  Zoom      [Esc]  Leave",
			Vector3(0.26, 0.2, 0.26), Vector3(0, 1.36, 0), Vector3(0, 1.38, -0.1), Vector3(0, 0.6, -4.0))
	_place.began.connect(_begin)
	_place.finished.connect(_end)
	_place.pressed.connect(_pressed)
	set_process(false)


func _begin() -> void:
	zoom = 0
	_yaw = 0.0
	_pitch = -0.12
	_place.field_of_view = ZOOMS[zoom]
	_rims = CanvasLayer.new()
	_rims.layer = 0
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = RIMS
	shade.material = material
	_rims.add_child(shade)
	add_child(_rims)
	_glasses.hide()
	set_process(true)
	_point()


func _end() -> void:
	set_process(false)
	_glasses.show()
	if _rims != null:
		_rims.queue_free()
		_rims = null


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn(-motion * ZOOMS[zoom] / 75.0)
	elif event.is_action_pressed(&"fire"):
		zoom = (zoom + 1) % ZOOMS.size()
		_place.field_of_view = ZOOMS[zoom]
		sound("click", Vector3(0, 1.4, 0), -20.0, 1.4)


func _process(delta: float) -> void:
	var stick := _place.stick()
	if stick != Vector2.ZERO:
		_turn(-stick * SPEED * ZOOMS[zoom] * delta)
	var size := get_viewport().get_visible_rect().size
	((_rims.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter(&"shape", size.x / size.y)


func _turn(amount: Vector2) -> void:
	_yaw = clampf(_yaw + amount.x, -1.5, 1.5)
	_pitch = clampf(_pitch + amount.y, -1.1, 0.7)
	_point()


func _point() -> void:
	_place.aim(global_transform * Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0)), Vector3(0, 1.4, -0.1)))
