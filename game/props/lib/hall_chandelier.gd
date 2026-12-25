class_name LibHallChandelier
extends Prop
## A ring of opal globes. The switch by the stair hall's door works both.

const GROUP := &"lib_hall_chandeliers"
const RINGS: Array[Vector3] = [Vector3(1.25, 0.46, 16), Vector3(0.72, 0.99, 10)] ## Radius, height, globes.

var _opal: StandardMaterial3D


func _ready() -> void:
	add_to_group(GROUP)
	_opal = StandardMaterial3D.new()
	_opal.albedo_color = Color("e8dcc4")
	_opal.roughness = 0.35
	_opal.emission_enabled = true
	_opal.emission = Color("ffd9a0")
	var globes := MultiMesh.new()
	globes.transform_format = MultiMesh.TRANSFORM_3D
	globes.mesh = Shapes.sphere(Vector3(0.17, 0.18, 0.17), _opal, 12)
	globes.instance_count = int(RINGS[0].z + RINGS[1].z)
	var i := 0
	for ring: Vector3 in RINGS:
		for k: int in int(ring.z):
			var turn := TAU * k / ring.z
			globes.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(turn) * ring.x, ring.y, sin(turn) * ring.x)))
			i += 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = globes
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	set_lit(true)


func set_lit(now: bool) -> void:
	create_tween().tween_property(_opal, "emission_energy_multiplier", 1.5 if now else 0.0, 0.35)


func is_lit() -> bool:
	return _opal.emission_energy_multiplier > 0.7
