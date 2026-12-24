extends Prop
## A globe with the roads that whales are said to take. It turns.

const MIDDLE := Vector3(0, 0.98, 0)
const RADIUS := 0.4
const MAP := "res://art/textures/moby_library/globe.jpg"
const HINT := "[A] [D]  Turn      [W] [S]  Tip      [Esc]  Step away"

var _ring: Node3D
var _ball: MeshInstance3D
var _speed := 0.0
var _turned := 0.0
var _tip := 0.0
var _station: PropStation


func _ready() -> void:
	remember()
	_ring = pivot(MIDDLE)
	_ring.rotation.z = deg_to_rad(-23.5)
	var map := SphereMesh.new()
	map.radius = RADIUS
	map.height = RADIUS * 2.0
	map.radial_segments = 48
	map.rings = 24
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(MAP) as Texture2D
	paint.roughness = 0.45
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	map.material = paint
	_ball = part(map, Vector3.ZERO, _ring)
	var circle := PackedVector3Array()
	for i: int in 33:
		circle.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * (RADIUS + 0.03))
	part(Ironwork.join([
		[Shapes.tube(circle, 0.009, Blocks.material("#9a7a3e r0.4 m0.85"), 8), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, RADIUS - 0.01, 0), Vector3(0, RADIUS + 0.06, 0), 0.008, "#9a7a3e r0.4 m0.85"), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, -RADIUS + 0.01, 0), Vector3(0, -RADIUS - 0.06, 0), 0.008, "#9a7a3e r0.4 m0.85"), Vector3.ZERO],
	]), Vector3.ZERO, _ring)
	_station = station("Turn the globe", HINT, Vector3(0.84, 0.84, 0.84), MIDDLE, MIDDLE + Vector3(0, 0.12, 1.12), MIDDLE)
	_station.began.connect(func() -> void:
		_speed = maxf(_speed, 1.2)
		sound("moby_library_globe", MIDDLE, -10.0)
		Captions.say(self, "“… %s …”" % MobyLibraryShapes.words().globe, 5.0)
		set_process(true))
	_station.field_of_view = 48.0
	set_process(false)


func capture() -> Variant:
	return _ball.rotation.y


func restore(state: Variant) -> void:
	_ball.rotation.y = float(state)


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
