extends Prop
## The brass telescope at the corner window. Space changes how close it looks.

const ZOOMS: Array[float] = [22.0, 10.0, 4.5]
const MASK := "shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;
void fragment() {
	vec2 at = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = smoothstep(0.44, 0.47, length(at));
}"

@export var lens := Vector3(0, 1.6, -1.9)

var turn := -18.0
var lift := -4.0
var zoom := 0

var _station: PropStation
var _barrel: Node3D
var _mask: MeshInstance3D


func _ready() -> void:
	_barrel = pivot(Vector3(0, 1.32, 0))
	cylinder(0.045, 0.62, Vector3(0, 0, -0.1), "#b08a45 r0.25 m1", _barrel).rotation.x = PI / 2.0
	cylinder(0.056, 0.09, Vector3(0, 0, -0.41), "#8a5a34 r0.4", _barrel).rotation.x = PI / 2.0
	cylinder(0.03, 0.24, Vector3(0, 0, 0.3), "#b08a45 r0.25 m1", _barrel).rotation.x = PI / 2.0
	cylinder(0.024, 0.04, Vector3(0, 0, 0.43), "#0f1013 r0.4", _barrel).rotation.x = PI / 2.0
	_station = station("Look through the telescope", "[W] [A] [S] [D] or mouse  Look around      [Space]  Closer      [Esc]  Step away",
			Vector3(0.4, 0.5, 0.6), Vector3(0, 1.3, 0.1), lens, lens + Vector3.FORWARD)
	_station.field_of_view = ZOOMS[0]
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = MASK
	material.render_priority = 100
	quad.material = material
	_mask = MeshInstance3D.new()
	_mask.mesh = quad
	_mask.position.z = -0.12
	_mask.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_station.view.add_child(_mask)
	_mask.hide()
	_station.began.connect(func() -> void: _mask.show())
	_station.finished.connect(func() -> void: _mask.hide())
	_station.pressed.connect(_on_pressed)
	_point()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative * 0.03 * ZOOMS[zoom] / ZOOMS[0]
		turn -= moved.x
		lift -= moved.y
		_point()
	elif event.is_action_pressed(&"fire"):
		zoom = (zoom + 1) % ZOOMS.size()
		_station.field_of_view = ZOOMS[zoom]
		sound("click", Vector3(0, 1.4, 0.3), -14.0)


func _process(delta: float) -> void:
	var push := _station.stick()
	if push.length() > 0.1:
		turn -= push.x * delta * ZOOMS[zoom] * 0.7
		lift -= push.y * delta * ZOOMS[zoom] * 0.7
		_point()


func _point() -> void:
	turn = clampf(turn, -75.0, 60.0)
	lift = clampf(lift, -50.0, 40.0)
	var way := Basis.from_euler(Vector3(deg_to_rad(lift), deg_to_rad(turn), 0))
	_barrel.basis = way
	_station.view.transform = Transform3D(way, lens - _station.position)
