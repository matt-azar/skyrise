class_name LabSaucerTower
extends Node3D
## The tower from outside, which is only ever seen from the craft. It takes the city's own
## facade, except on 51, where nobody put any windows, and where the hangar stands open
## with its light on.

const BAY := Rect2(-14.7, 204.0, 11.4, 6.2) ## x and height of the way in, in the north wall.
const HALF := Vector2(20.6, 15.6)
const BLANK := Vector2(203.7, 211.5) ## Where there are no windows.

var card: MeshInstance3D ## What the hangar looks like from too far away to see it.

var _tool := SurfaceTool.new()


func _ready() -> void:
	name = "Tower"
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers: Array[Array] = [[0.0, 268.0, 0.0], [268.0, 312.0, 1.6], [312.0, 331.0, 4.0]]
	for tier: Array in tiers:
		_tier(HALF - Vector2.ONE * float(tier[2]), tier[0], tier[1])
	_box(Vector2(6.0, 4.5), 331.0, 338.0)
	_box(Vector2(2.2, 2.2), 338.0, 346.0)
	_box(Vector2(0.35, 0.35), 346.0, 392.0)
	for x: float in [-1.0, 1.0]: # Corner piers of the crown
		for z: float in [-1.0, 1.0]:
			_box(Vector2(1.1, 1.1), 312.0, 340.0, Vector2(x * (HALF.x - 3.4), z * (HALF.y - 3.4)))
	# The sides of the opening
	var plain := Color(0.31, 0.5, 0.7)
	var near := -HALF.y
	var far := -15.12
	var a := Vector3(BAY.position.x, BAY.position.y, near)
	var b := Vector3(BAY.end.x, BAY.end.y, far)
	_quad(Vector3(a.x, a.y, near), Vector3(a.x, a.y, far), b.y - a.y, Vector2.ZERO, Vector2.ZERO, Vector3.RIGHT, plain)
	_quad(Vector3(b.x, a.y, near), Vector3(b.x, a.y, far), b.y - a.y, Vector2.ZERO, Vector2.ZERO, Vector3.LEFT, plain)
	_flat(a, Vector3(b.x, a.y, far), Vector3.UP, plain)
	_flat(Vector3(a.x, b.y, near), Vector3(b.x, b.y, far), Vector3.DOWN, plain)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/city/facade.gdshader")
	look.set_shader_parameter(&"lit_share", 0.075)
	_tool.index()
	_tool.set_material(look)
	_show(_tool.commit())
	card = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = BAY.size
	var light := ShaderMaterial.new()
	light.shader = load("res://game/props/secret_lab/saucer_porch.gdshader")
	quad.material = light
	card.mesh = quad
	card.position = Vector3(BAY.get_center().x, BAY.get_center().y, -15.2)
	card.rotation.y = PI
	card.layers = City.OUTDOORS
	add_child(card)
	var lamp_mesh := SphereMesh.new() # So that aircraft know.
	lamp_mesh.radius = 0.7
	lamp_mesh.height = 1.4
	lamp_mesh.radial_segments = 10
	lamp_mesh.rings = 5
	lamp_mesh.material = Blocks.paint("#ff3a28 g3")
	_show(lamp_mesh).position.y = 392.4


func _show(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.layers = City.OUTDOORS
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _tier(half: Vector2, bottom: float, top: float) -> void:
	var stone := Color(0.41, 1.0 / 8.0, 0.66)
	var plain := Color(0.41, 0.5, 0.66)
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var out := Vector3((b - a).orthogonal().x, 0, (b - a).orthogonal().y).normalized()
		var bays := roundf(a.distance_to(b) / 2.7)
		var strips: Array[Vector2] = [Vector2(bottom, top)]
		if bottom < BLANK.x and top > BLANK.y:
			strips = [Vector2(bottom, BLANK.x), Vector2(BLANK.y, top)]
			var low := Vector3(a.x, BLANK.x, a.y)
			if i > 0:
				_quad(low, Vector3(b.x, BLANK.x, b.y), BLANK.y - BLANK.x, Vector2.ZERO, Vector2.ZERO, out, plain)
			else: # Around the opening
				_quad(low, Vector3(BAY.position.x, BLANK.x, a.y), BLANK.y - BLANK.x, Vector2.ZERO, Vector2.ZERO, out, plain)
				_quad(Vector3(BAY.end.x, BLANK.x, a.y), Vector3(b.x, BLANK.x, b.y), BLANK.y - BLANK.x, Vector2.ZERO, Vector2.ZERO, out, plain)
				_quad(Vector3(BAY.position.x, BLANK.x, a.y), Vector3(BAY.end.x, BLANK.x, a.y), BAY.position.y - BLANK.x, Vector2.ZERO, Vector2.ZERO, out, plain)
				_quad(Vector3(BAY.position.x, BAY.end.y, a.y), Vector3(BAY.end.x, BAY.end.y, a.y), BLANK.y - BAY.end.y, Vector2.ZERO, Vector2.ZERO, out, plain)
		for strip: Vector2 in strips:
			_quad(Vector3(a.x, strip.x, a.y), Vector3(b.x, strip.x, b.y), strip.y - strip.x, Vector2(0, roundf(strip.x / 3.6)), Vector2(bays, roundf(strip.y / 3.6)), out, stone)
	_flat(Vector3(-half.x, top, -half.y), Vector3(half.x, top, half.y), Vector3.UP, plain)


func _box(half: Vector2, bottom: float, top: float, at := Vector2.ZERO) -> void:
	var plain := Color(0.41, 0.5, 0.66)
	var corners: Array[Vector2] = [at + Vector2(-half.x, -half.y), at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		_quad(Vector3(a.x, bottom, a.y), Vector3(b.x, bottom, b.y), top - bottom, Vector2.ZERO, Vector2.ZERO, Vector3((b - a).orthogonal().x, 0, (b - a).orthogonal().y).normalized(), plain)
	_flat(Vector3(at.x - half.x, top, at.y - half.y), Vector3(at.x + half.x, top, at.y + half.y), Vector3.UP, plain)


func _quad(a: Vector3, b: Vector3, tall: float, low: Vector2, high: Vector2, out: Vector3, color: Color) -> void:
	var up := Vector3(0, tall, 0)
	_face([a, b, b + up, a + up], [low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)], out, color)


func _flat(a: Vector3, b: Vector3, out: Vector3, color: Color) -> void:
	_face([a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], out, color)


func _face(corners: Array[Vector3], uvs: Array[Vector2], out: Vector3, color: Color) -> void:
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(out) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		_tool.set_color(color)
		_tool.set_uv(uvs[i])
		_tool.set_normal(out)
		_tool.add_vertex(corners[i])
