extends Prop
## The green corner where the weather is told. On camera 3 the green becomes the
## map. Camera 3 belongs to somebody else and may turn up late or not at all.

const TALL := 3.2
const CURVE := 0.55
const HALF := 2.25
const DEEP := 2.4 # How far the wing and the floor come out.

var _net: TvNet
var _wait := 0.0
var _keyed := false


func _ready() -> void:
	add_to_group(WeatherMap.WALLS)
	_net = TvNet.of(self)
	if not _net.has(&"weather"):
		_net.add_picture(&"weather", "Weather map", WeatherMap.new())
	var sheet := part(_sheet(), Vector3.ZERO)
	sheet.name = "Green"
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	if not is_instance_valid(_net):
		return
	StudioA.shoot_through(_net)
	var here := _net.has(&"cam3")
	if here and not _keyed: # Once, so the control room can turn it off.
		_net.set_key(&"cam3", &"weather")
	_keyed = here


## One seamless sheet: the wall, a wing at its +X end and the floor, with a
## soft curve wherever two of them meet.
func _sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(StudioA.green())
	# The foot of the backdrop, seen from above, from the wing's tip to the wall's end.
	var foot: Array[Array] = [[Vector2(-HALF, DEEP), Vector2(1, 0)]]
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		foot.append([Vector2(-HALF + CURVE - cos(angle) * CURVE, CURVE - sin(angle) * CURVE), Vector2(cos(angle), sin(angle))])
	foot.append([Vector2(HALF, 0), Vector2(0, 1)])
	# Up the wall: how far out from its foot, how high, and which way it faces.
	var rise: Array[Array] = []
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		rise.append([(1.0 - sin(angle)) * CURVE, 0.02 + (1.0 - cos(angle)) * CURVE, Vector2(sin(angle), cos(angle))])
	rise.append([0.0, TALL, Vector2(1, 0)])
	for i: int in foot.size() - 1:
		for j: int in rise.size() - 1:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var base: Vector2 = foot[i + step.x][0]
				var out: Vector2 = foot[i + step.x][1]
				var up: Array = rise[j + step.y]
				var at := base + out * float(up[0])
				corners.append(Vector3(-at.x, up[1], at.y))
				normals.append(Vector3(-out.x * up[2].x, up[2].y, out.y * up[2].x))
			Shapes._quad(tool, corners, normals)
	var flat: Array[Vector3] = [Vector3(HALF - CURVE, 0.02, CURVE), Vector3(-HALF, 0.02, CURVE), Vector3(-HALF, 0.02, DEEP), Vector3(HALF - CURVE, 0.02, DEEP)]
	Shapes._quad(tool, flat, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	return tool.commit()
