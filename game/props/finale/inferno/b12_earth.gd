class_name B12Earth
## Earth taken up in both hands, as the player holds it, and as it flies.

const HAND := "b12_hand"
const EARTH := Color("#2e2117")

static var _lump: ArrayMesh


## What the player carries.
static func held() -> Held:
	var earth := Held.new(&"earth", "Earth", Vector3(0.22, 0.1, 0.2))
	earth.verb = "Throw"
	earth.own_throw = true
	earth.made_of = &"soft"
	earth.pose = Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0.0, -0.27, -0.44))
	for side: float in [-1.0, 1.0]:
		var skin := B12Weather.stone(Color("#8a6048"), -100.0, 0.0)
		skin.set_shader_parameter(&"rim", 0.05)
		skin.set_shader_parameter(&"seen", Vector2(0.35, 0.8))
		var hand := FinaleFigures.one(HAND, skin)
		# The model is a left hand. The two lie side by side and a little toward each other.
		hand.transform = Transform3D(Basis(Vector3.UP, side * -0.34) * Basis(Vector3.BACK, side * 0.32), Vector3(side * 0.062, -0.012, 0.055))
		hand.scale.x = -side
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		earth.add_child(hand)
	var mud := clod(1.0)
	mud.position = Vector3(0, 0.035, -0.045)
	mud.scale = Vector3(0.088, 0.052, 0.07)
	earth.add_child(mud)
	return earth


## A lump of wet earth.
static func clod(size: float) -> MeshInstance3D:
	if _lump == null:
		_lump = _make()
	var node := MeshInstance3D.new()
	node.mesh = _lump
	node.scale = Vector3.ONE * size
	node.material_override = B12Weather.stone(EARTH, -100.0, 0.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Mud flung about: many small lumps that fly up and fall.
static func splash(parent: Node3D, at: Vector3, count: int, speed: float, size := 0.05) -> void:
	var flung := CPUParticles3D.new()
	flung.mesh = _lump if _lump != null else (clod(1.0).mesh as ArrayMesh)
	flung.material_override = B12Weather.stone(EARTH, -100.0, 0.0)
	flung.amount = count
	flung.one_shot = true
	flung.explosiveness = 0.92
	flung.lifetime = 1.3
	flung.direction = Vector3.UP
	flung.spread = 62.0
	flung.initial_velocity_min = speed * 0.35
	flung.initial_velocity_max = speed
	flung.scale_amount_min = size * 0.3
	flung.scale_amount_max = size
	flung.position = at
	parent.add_child(flung)
	flung.emitting = true
	flung.finished.connect(flung.queue_free)


static func _make() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 28
	ball.rings = 16
	var surface := Shapes.arrays_of(ball)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var lumps := FastNoiseLite.new()
	lumps.frequency = 0.9
	lumps.fractal_octaves = 3
	var colors := PackedColorArray()
	for i: int in points.size():
		var high := lumps.get_noise_3dv(points[i] * 1.3) * 0.6
		points[i] *= 1.0 + high
		var open := clampf(0.7 + high * 0.9, 0.2, 1.0)
		colors.append(Color(open, open, open))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in points.size():
		tool.set_color(colors[i])
		tool.add_vertex(points[i])
	for i: int in surface[Mesh.ARRAY_INDEX] as PackedInt32Array:
		tool.add_index(i)
	tool.generate_normals()
	return tool.commit()
