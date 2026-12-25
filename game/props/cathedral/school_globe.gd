extends Prop
## A globe of the earth, or of the sky, which turns. The sky's is seen from outside,
## so everything on it is the other way round.

const MIDDLE := Vector3(0, 0.905, 0)
const RADIUS := 0.33
const HINT := "[A] [D]  Turn      [W] [S]  Tip      [Esc]  Step away"
const EARTH := "res://art/textures/cathedral_school_sky/earth.jpg"
const SKY := "res://art/textures/cathedral_school_sky/sky.png"

@export var sky := false

var _ring: Node3D
var _ball: MeshInstance3D
var _speed := 0.0
var _turned := 0.0
var _tip := 0.0
var _station: PropStation
var _told := 0


func _ready() -> void:
	remember()
	_ring = pivot(MIDDLE)
	var map := SphereMesh.new()
	map.radius = RADIUS
	map.height = RADIUS * 2.0
	map.radial_segments = 40
	map.rings = 20
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(SKY if sky else EARTH) as Texture2D
	paint.roughness = 0.45
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	map.material = paint
	var tilt := pivot(Vector3.ZERO, _ring)
	tilt.rotation.z = deg_to_rad(-23.5)
	_ball = part(map, Vector3.ZERO, tilt)
	var circle := PackedVector3Array()
	for i: int in 33:
		circle.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * (RADIUS + 0.012))
	part(Shapes.tube(circle, 0.006, Blocks.material("#a8843f r0.32 m0.9"), 6), Vector3.ZERO, tilt)
	_station = station("Turn the globe", HINT, Vector3(0.72, 0.5, 0.72), MIDDLE + Vector3(0, 0.12, 0), MIDDLE + Vector3(0, 0.62, 0.86), MIDDLE + Vector3(0, 0.06, 0))
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void:
		_speed = maxf(_speed, 1.1)
		sound("moby_library_globe", MIDDLE, -10.0)
		var said: Array = CathedralSchoolKit.words().globes["sky" if sky else "land"]
		Captions.say(self, said[_told % said.size()], 6.0)
		_told += 1
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_speed = lerpf(_speed, stick.x * 1.6, 1.0 - exp(-delta * (3.0 if stick.x != 0.0 else 0.7)))
	_ball.rotate_object_local(Vector3.UP, _speed * delta)
	_tip = clampf(_tip + stick.y * delta * 0.8, -1.0, 1.0) if _station.in_use() else move_toward(_tip, 0.0, delta)
	_ring.rotation.x = _tip
	_turned += absf(_speed * delta)
	if _turned > 2.4:
		_turned = 0.0
		sound("moby_library_globe", MIDDLE, -18.0, randf_range(0.95, 1.05))
	if not _station.in_use() and absf(_speed) < 0.01 and _tip == 0.0:
		_speed = 0.0
		set_process(false)


func capture() -> Variant:
	return _ball.rotation.y


func restore(state: Variant) -> void:
	_ball.rotation.y = float(state)
