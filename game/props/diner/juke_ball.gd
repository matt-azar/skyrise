class_name DinerJukeBall
extends Prop
## A mirror ball that turns while a record plays. It only shows what the room gives it.

const RADIUS := 0.17
const RINGS := 14

var _ball: MeshInstance3D
var _box: DinerJukeBox
var _speed := 0.0


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS:
		var low := PI * ring / RINGS
		var high := PI * (ring + 1) / RINGS
		var count := maxi(6, int(sin((low + high) / 2.0) * RINGS * 2))
		for i: int in count:
			var a := TAU * i / count
			var b := TAU * (i + 0.94) / count
			var corners: Array[Vector3] = []
			for at: Vector2 in [Vector2(a, low), Vector2(b, low), Vector2(b, high - 0.012), Vector2(a, low), Vector2(b, high - 0.012), Vector2(a, high - 0.012)]:
				corners.append(Vector3(sin(at.y) * cos(at.x), -cos(at.y), sin(at.y) * sin(at.x)) * RADIUS)
			var normal := (corners[0] + corners[2]).normalized()
			normal = (normal + Vector3(sin(i * 3.1 + ring), cos(i * 1.7), sin(i * 5.3)) * 0.05).normalized()
			tool.set_normal(normal)
			tool.set_color(Color.from_hsv(fmod(i * 0.37 + ring * 0.13, 1.0), 0.12, 0.95 - 0.35 * fmod(i * 0.61 + ring * 0.29, 1.0)))
			for corner: Vector3 in corners:
				tool.add_vertex(corner)
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.metallic = 0.9
	glass.roughness = 0.12
	tool.set_material(glass)
	_ball = part(tool.commit(), Vector3(0, 0.2, 0))
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.4, 0.4))
	near.screen_entered.connect(set_process.bind(true))
	near.screen_exited.connect(set_process.bind(false))
	add_child(near)
	set_process(false)
	FloorManager.when_complete(func() -> void: _box = DinerJukeBox.of(self))


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 0.35 if _box != null and _box.is_playing() else 0.0, delta * 0.2)
	_ball.rotation.y += _speed * delta
