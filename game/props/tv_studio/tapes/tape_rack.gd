extends Prop
## Fills a shelving unit with labelled tapes. They are drawn together, with the
## spines cut from one sheet of labels, so a wall of them costs one draw.

const LABELS := Vector2i(16, 4) # On the sheet.
const TINTS: Array[Color] = [Color("#14213d"), Color("#c9652a"), Color("#2f6f73"), Color("#c79a3a"), Color("#121316"), Color("#5b5e63"), Color("#7a2f22")]
const SHADER := "shader_type spatial;
uniform sampler2D labels : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 pick;
varying flat float front;
varying vec2 face;
void vertex() { pick = INSTANCE_CUSTOM; front = step(0.5, NORMAL.z); face = vec2(VERTEX.x + 0.5, 0.5 - VERTEX.y); }
void fragment() {
	vec3 color = COLOR.rgb;
	vec2 at = (face - vec2(0.1, 0.07)) / vec2(0.8, 0.86);
	if (front > 0.5 && at.x > 0.0 && at.x < 1.0 && at.y > 0.0 && at.y < 1.0) {
		color = texture(labels, (at + pick.xy) / vec2(16.0, 4.0)).rgb;
	}
	ALBEDO = color;
	ROUGHNESS = 0.55;
}"

@export var width := 1.76
## The height of each shelf's top face.
@export var shelves: Array = [0.12, 0.47, 0.82, 1.17, 1.52, 1.87, 2.22, 2.57]
@export var depth_at := 0.03
@export var both_sides := false
@export var full := 0.93
@export var seed_value := 1

static var _material: ShaderMaterial
static var _box: BoxMesh


func _ready() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = SHADER
		_material.set_shader_parameter(&"labels", load("res://art/textures/tv_tape_labels.png"))
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var places: Array[Transform3D] = []
	for side: int in (2 if both_sides else 1):
		var turn := Basis(Vector3.UP, PI * side)
		for top: float in shelves:
			var x := -width / 2.0 + 0.01
			while x < width / 2.0 - 0.06:
				var thick := dice.randf_range(0.036, 0.05)
				if dice.randf() > full: # A gap where one is out.
					x += thick * dice.randi_range(1, 4)
					continue
				var tall := dice.randf_range(0.225, 0.275)
				var lean := dice.randf_range(-0.012, 0.012)
				places.append(Transform3D(turn, Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(thick, tall, 0.2)),
						Vector3(x + thick / 2.0, top + tall / 2.0, depth_at + dice.randf_range(-0.012, 0.012))))
				x += thick + 0.002
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _box
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		# Runs of a few in one color, as series are.
		many.set_instance_color(i, TINTS[hash([seed_value, i / 5]) % TINTS.size()].srgb_to_linear())
		many.set_instance_custom_data(i, Color(dice.randi() % LABELS.x, dice.randi() % LABELS.y, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _material
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
