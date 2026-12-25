extends Prop
## The stencils on every crate that stays shut, drawn as one. tools/floors/lab_files.py
## writes where they are, in the floor's own coordinates.


func _ready() -> void:
	var marks: Array = Building.read_json("res://data/secret_lab/files_marks.json").marks
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 0.25)
	var ink := ShaderMaterial.new()
	ink.shader = load("res://game/props/secret_lab/files_marks.gdshader") as Shader
	ink.set_shader_parameter("sheet", load("res://art/textures/lab_files/stencils.png"))
	quad.material = ink
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = marks.size()
	for i: int in marks.size():
		var mark: Array = marks[i]
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(mark[3])).scaled_local(Vector3.ONE * float(mark[4])), Vector3(mark[0], mark[1], mark[2]) - Vector3(position.x, 0, position.z)))
		many.set_instance_custom_data(i, Color(mark[5], 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	Blocks.light_from_probes(self)
