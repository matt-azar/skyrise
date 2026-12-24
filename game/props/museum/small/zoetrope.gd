extends Prop
## A drum with slits and a strip of twelve drawings inside. Spun fast enough,
## the drawings run together and a moth flies.

const TOP := 1.16
const RADIUS := 0.2
const TALL := 0.2
const FASTEST := 11.0 # Radians a second.

var speed := 0.0

var _drum: Node3D
var _slits: ShaderMaterial
var _strip: ShaderMaterial
var _whir: AudioStreamPlayer3D
var _station: PropStation


func _ready() -> void:
	_drum = pivot(Vector3(0, TOP, 0))
	cylinder(RADIUS + 0.006, 0.014, Vector3.ZERO, "museum_brass", _drum)
	_strip = _wrap("strip", RADIUS - 0.004, TALL * 0.5, TALL * 0.26)
	_slits = _wrap("slits", RADIUS, TALL, TALL * 0.5)
	tube([Vector3(0.16, 0.02, 0), Vector3(0.0, 0.0, 0)] as Array[Vector3], 0.004, "museum_brass", _drum)
	_whir = loop("loop_museum_small_whir", Vector3(0, TOP, 0), -14.0, 8.0)
	_station = station("Spin the zoetrope", "[Space]  Spin", Vector3(0.5, 0.45, 0.5), Vector3(0, TOP + 0.06, 0), Vector3(0, TOP + 0.185, 0.44), Vector3(0, TOP + 0.09, 0))
	_station.field_of_view = 45.0
	_station.began.connect(spin)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			spin())
	set_process(false)
	_show()


func _process(delta: float) -> void:
	speed *= exp(-0.16 * delta)
	_drum.rotation.y = wrapf(_drum.rotation.y + speed * delta, 0.0, TAU)
	if speed < 0.12:
		speed = 0.0
		_whir.stop()
		set_process(false)
	_whir.volume_db = lerpf(-40.0, -14.0, clampf(speed / FASTEST, 0.0, 1.0))
	_whir.pitch_scale = clampf(0.4 + speed / FASTEST * 0.7, 0.4, 1.2)
	_show()


func spin() -> void:
	speed = minf(speed + 7.0, FASTEST)
	sound("museum_small_drawer", Vector3(0, TOP, 0), -18.0, 1.8)
	if not _whir.playing:
		_whir.play()
	set_process(true)


## The eye joins the drawings up once enough of them pass each second.
func _show() -> void:
	var smooth := smoothstep(3.0, 7.0, speed)
	for paint: ShaderMaterial in [_strip, _slits]:
		paint.set_shader_parameter("smooth_by", smooth)
		paint.set_shader_parameter("turned", _drum.rotation.y)


func _wrap(kind: String, radius: float, tall: float, middle: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/museum/small/zoetrope_%s.gdshader" % kind) as Shader
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = tall
	mesh.radial_segments = 48
	mesh.rings = 0
	mesh.cap_top = false
	mesh.cap_bottom = false
	mesh.material = paint
	part(mesh, Vector3(0, middle, 0), _drum)
	return paint
