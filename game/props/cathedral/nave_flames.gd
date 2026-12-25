class_name CathedralNaveFlames
extends MultiMeshInstance3D
## Many candle flames drawn at once, without lamps. Each can be lit and put out.

const HALO := 6.5 ## How wide the glow is, in flames.

var _halo: MultiMeshInstance3D
var _strength: PackedFloat32Array = []


## Adds a flame at every point, which is where its wick is.
static func add_to(parent: Node3D, points: PackedVector3Array, tall := 0.045, reach := 60.0) -> CathedralNaveFlames:
	var sizes := PackedFloat32Array()
	sizes.resize(points.size())
	sizes.fill(tall)
	return sized(parent, points, sizes, reach)


static func sized(parent: Node3D, points: PackedVector3Array, tall: PackedFloat32Array, reach := 60.0) -> CathedralNaveFlames:
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.09), Vector2(0.155, 0.26), Vector2(0.12, 0.5), Vector2(0.05, 0.8), Vector2(0, 1)]), _shaded("nave_flame"), 7)
	var card := QuadMesh.new()
	card.material = _shaded("nave_halo")
	var made := CathedralNaveFlames.new()
	made.name = "Flames"
	made._fill(body, points, tall, 1.0, reach)
	made._halo = MultiMeshInstance3D.new()
	made._halo.multimesh = _many(card, points, tall, HALO)
	made._halo.visibility_range_end = 34.0
	_plain(made._halo)
	made.add_child(made._halo)
	parent.add_child(made)
	return made


static func _shaded(file: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/cathedral/%s.gdshader" % file) as Shader
	return material


static func _many(mesh: Mesh, points: PackedVector3Array, tall: PackedFloat32Array, wide: float) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = points.size()
	for i: int in points.size():
		var lift := tall[i] * 0.45 if wide > 1.0 else 0.0
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * tall[i] * wide), points[i] + Vector3.UP * lift))
		many.set_instance_custom_data(i, Color(fmod(i * 0.377, 1.0), 1.0, 0.0))
	return many


static func _plain(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _fill(mesh: Mesh, points: PackedVector3Array, tall: PackedFloat32Array, wide: float, reach: float) -> void:
	multimesh = _many(mesh, points, tall, wide)
	visibility_range_end = reach
	_plain(self)
	_strength.resize(points.size())
	_strength.fill(1.0)


func is_lit(i: int) -> bool:
	return _strength[i] > 0.0


## How well flame `i` burns, from 0 to 1.
func burn(strength: float, i: int) -> void:
	_strength[i] = strength
	var own := Color(fmod(i * 0.377, 1.0), strength, 0.0)
	multimesh.set_instance_custom_data(i, own)
	_halo.multimesh.set_instance_custom_data(i, own)


## Lights a flame, which grows from the wick, or puts it out.
func light(i: int, now: bool, instant := false) -> void:
	if instant or not is_inside_tree():
		burn(1.0 if now else 0.0, i)
		return
	create_tween().tween_method(burn.bind(i), _strength[i], 1.0 if now else 0.0, 0.6 if now else 0.15)
