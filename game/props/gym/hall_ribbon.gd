class_name GymHallRibbon
extends Held
## A ribbon on a stick. It trails behind the hand through the air, and F twirls
## it: rings, then waves, then a spiral.

const PIECES := 46
const PIECE := 0.075
const WIDE := 0.045

var pattern := -1

var _mesh := ImmediateMesh.new()
var _strip: MeshInstance3D
var _paint: StandardMaterial3D
var _points := PackedVector3Array()
var _stick: Node3D
var _left := 0.0
var _clock := 0.0


func _init(color: String, which: int) -> void:
	super(StringName("ribbon:%d" % which), "Ribbon", Vector3(0.06, 0.06, 0.6))
	verb = "Twirl"
	pose = Transform3D(Basis.IDENTITY, Vector3(0.26, -0.24, -0.45))
	_stick = Node3D.new()
	add_child(_stick)
	var rod := MeshInstance3D.new()
	rod.mesh = Blocks.cylinder_mesh(Vector3(0.012, 0.5, 0.012), "#f1ece0 r0.4")
	rod.rotation.x = -PI / 2.0
	rod.position = Vector3(0, 0, -0.2)
	_stick.add_child(rod)
	_paint = (Blocks.paint(color) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strip = MeshInstance3D.new()
	_strip.mesh = _mesh
	_strip.top_level = true
	_strip.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_strip.extra_cull_margin = 4.0
	add_child(_strip)
	on_use = func(_player: Player) -> void:
		pattern = (pattern + 1) % 3
		_left = 3.4
		_clock = 0.0
		Sounds.play(self, "gym_hall_ribbon", Vector3.ZERO, -8.0, randf_range(0.95, 1.08))


func _enter_tree() -> void:
	_points.clear()


func _process(delta: float) -> void:
	delta = minf(delta, 0.04)
	_clock += delta
	_left = maxf(_left - delta, 0.0)
	var strong := smoothstep(0.0, 0.5, _left)
	var aim := Vector2.ZERO
	match pattern:
		0:
			aim = Vector2(cos(_clock * 9.0), sin(_clock * 9.0)) * 0.75
		1:
			aim = Vector2(sin(_clock * 2.2) * 0.9, sin(_clock * 13.0) * 0.55)
		2:
			aim = Vector2(cos(_clock * 13.0), sin(_clock * 13.0)) * 0.42 + Vector2(sin(_clock * 1.8) * 0.4, 0.1)
	aim *= strong
	_stick.rotation = Vector3(0.35 + aim.y, -aim.x, 0)
	var tip := _stick.to_global(Vector3(0, 0, -0.45))
	if _points.is_empty():
		for i: int in PIECES:
			_points.append(tip + Vector3.DOWN * PIECE * i * 0.4)
	_points[0] = tip
	var ground := -INF
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		ground = player.global_position.y + 0.02
	for i: int in range(1, PIECES):
		var at := _points[i] + Vector3.DOWN * 0.9 * delta
		at.x += sin(_clock * 1.7 + i * 0.5) * 0.05 * delta
		var back := at - _points[i - 1]
		var far := back.length()
		if far > PIECE:
			at = _points[i - 1] + back / far * PIECE
		at.y = maxf(at.y, ground)
		_points[i] = at
	_strip.global_transform = Transform3D(Basis.IDENTITY, tip)
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _paint)
	var side := Vector3.RIGHT
	for i: int in PIECES:
		var along := _points[mini(i + 1, PIECES - 1)] - _points[maxi(i - 1, 0)]
		var new_side := along.cross(Vector3(0.3, 0.2, 1.0)).normalized()
		if new_side.dot(side) < 0.0:
			new_side = -new_side
		side = side.lerp(new_side, 0.4).normalized() if new_side != Vector3.ZERO else side
		var normal := along.cross(side).normalized()
		for edge: float in [-0.5, 0.5]:
			_mesh.surface_set_normal(normal if normal != Vector3.ZERO else Vector3.UP)
			_mesh.surface_add_vertex(_points[i] - tip + side * edge * WIDE)
	_mesh.surface_end()
