class_name HotelMirrorBall
extends Prop
## A mirror ball whose spots of light cross the ballroom's walls, floor and
## ceiling. Each spot is a bright patch placed where its ray lands.

const SPOTS := 110
const ROOM := AABB(Vector3(-19.83, 0.012, -14.83), Vector3(29.71, 3.676, 9.71)) # On the plan.

@export var channel := "mirror ball"

var level := 0.0

var _ball: MeshInstance3D
var _spots: MultiMeshInstance3D
var _rays: PackedVector3Array = []
var _paint: StandardMaterial3D
var _turn := 0.0


func _ready() -> void:
	add_to_group(HotelBallDimmed.GROUP)
	tube([Vector3.ZERO, Vector3(0, -0.45, 0)], 0.008, "chrome")
	_ball = part(_facets(), Vector3(0, -0.68, 0))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in SPOTS: # Rows of little mirrors, aimed level or down.
		var row := i % 7
		var tilt := deg_to_rad(8.0 - row * 11.0 + dice.randf_range(-3, 3))
		var angle := TAU * i / SPOTS * 7.0 + row * 0.4 + dice.randf_range(-0.1, 0.1)
		_rays.append(Vector3(cos(angle) * cos(tilt), sin(tilt), sin(angle) * cos(tilt)))
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color.BLACK)
	fade.add_point(0.62, Color(0.75, 0.75, 0.75))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.albedo_texture = dot
	_paint.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _paint
	_spots = MultiMeshInstance3D.new()
	_spots.multimesh = MultiMesh.new()
	_spots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_spots.multimesh.use_colors = true
	_spots.multimesh.mesh = quad
	_spots.multimesh.instance_count = SPOTS
	_spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spots.custom_aabb = AABB(Vector3(-32, -5, -12), Vector3(64, 8, 24))
	for i: int in SPOTS:
		_spots.multimesh.set_instance_color(i, [Color("ffe8c0"), Color("ffd0a0"), Color("d8e4ff")][i % 3])
	add_child(_spots)
	dim(0.0)


func dim(amount: float) -> void:
	level = amount
	_paint.albedo_color = Color(amount, amount, amount) * 1.1
	_spots.visible = amount > 0.01
	set_process(amount > 0.01)
	if amount > 0.01:
		_place()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 24.0 or absf(player.global_position.y + 3.0 - global_position.y) > 3.0:
		return
	_turn += delta * 0.22
	_place()


func _place() -> void:
	_ball.rotation.y = _turn
	var from := position + _ball.position
	from.y = _ball.position.y + 3.7 # Above this storey's floor.
	var spin := Basis(Vector3.UP, _turn)
	for i: int in SPOTS:
		var ray := spin * _rays[i]
		var best := INF
		var axis := 0
		for side: int in 3:
			if absf(ray[side]) > 0.0001:
				var wall := ROOM.end[side] if ray[side] > 0.0 else ROOM.position[side]
				var far := (wall - from[side]) / ray[side]
				if far < best:
					best = far
					axis = side
		var normal := Vector3.ZERO
		normal[axis] = -signf(ray[axis])
		var up := Vector3.UP if axis != 1 else Vector3(ray.x, 0, ray.z).normalized()
		var size := 0.13 + best * 0.022
		var stretch := minf(1.0 / maxf(absf(ray[axis]), 0.3), 2.4)
		var basis_now := Basis(up.cross(normal) * size, up * size * (stretch if axis == 1 else 1.0), normal)
		var hit := from + ray * best - Vector3(position.x, 3.7, position.z)
		_spots.multimesh.set_instance_transform(i, Transform3D(basis_now, hit))


func _facets() -> ArrayMesh:
	var mirror := StandardMaterial3D.new()
	mirror.metallic = 1.0
	mirror.roughness = 0.08
	mirror.albedo_color = Color(0.9, 0.9, 0.92)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mirror)
	var tile := BoxMesh.new()
	tile.size = Vector3(0.036, 0.036, 0.01)
	for row: int in 17:
		var tilt := -PI / 2.0 + PI * (row + 0.5) / 17.0
		var count := maxi(roundi(cos(tilt) * 36.0), 3)
		for i: int in count:
			var turn := Basis(Vector3.UP, TAU * i / count) * Basis(Vector3.RIGHT, -tilt)
			tool.append_from(Shapes.loose(tile), 0, Transform3D(turn, turn * Vector3(0, 0, 0.23)))
	return tool.commit()
