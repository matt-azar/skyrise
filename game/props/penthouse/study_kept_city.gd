extends RefCounted
## The city as it was, under glass, with every window lit. Shake it and the
## lamps go out, and come back on one by one.

const SHADER := "shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
uniform float lit = 1.0;
varying vec3 place;
varying vec3 face;
float chance(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { place = VERTEX; face = NORMAL; }
void fragment() {
	vec2 wall = vec2(abs(face.x) > 0.5 ? place.z : place.x, place.y);
	vec2 grid = wall / vec2(0.0036, 0.0052);
	vec2 cell = floor(grid);
	vec2 in_cell = fract(grid);
	float pane = step(0.25, in_cell.x) * step(in_cell.x, 0.75) * step(0.25, in_cell.y) * step(in_cell.y, 0.8);
	float on = step(chance(cell + face.xz * 7.0), lit) * (1.0 - abs(face.y));
	ALBEDO = vec3(0.035, 0.05, 0.06);
	ROUGHNESS = 0.6;
	EMISSION = vec3(0.003, 0.006, 0.009) * (1.0 + abs(face.y)) + vec3(1.0, 0.5, 0.13) * pane * on * 0.7;
}
void light() {} // Its own lamp is so near that it would only wash the streets white."


## The dome alone, its origin under the middle of the base.
static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.088, 0.006), Vector2(0.088, 0.018), Vector2(0.078, 0.02), Vector2(0.078, 0.028), Vector2(0, 0.0285)]), Blocks.material("pent_walnut")), Vector3.ZERO)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.0785, 0.02), Vector2(0.08, 0.023), Vector2(0.0785, 0.028), Vector2(0.074, 0.029)]), Blocks.material("pent_brass")), Vector3.ZERO)
	var windows := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SHADER
	windows.shader = shader
	var dice := RandomNumberGenerator.new()
	dice.seed = 4112
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: int in 11:
		for z: int in 11:
			var at := Vector2(x - 5, z - 5) * 0.0118
			if at.length() > 0.062 or (absi(x - 5) <= 1 and z < 4): # Leaving the park.
				continue
			var high := dice.randf_range(0.012, 0.045) * (1.25 - at.length() * 9.0)
			if x == 5 and z == 5:
				high = 0.082
			_block(tool, Vector3(at.x, 0, at.y), Vector3(0.0086, high, 0.0086))
			if high > 0.03:
				_block(tool, Vector3(at.x, high, at.y), Vector3(0.005, high * 0.22, 0.005))
	tool.set_material(windows)
	var city := _add(root, tool.commit(), Vector3(0, 0.0285, 0))
	city.name = "City"
	var glass := Blocks.material("#d4ecff a0.05 r0.04")
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.074, 0.028), Vector2(0.0755, 0.07), Vector2(0.071, 0.1), Vector2(0.056, 0.127), Vector2(0.03, 0.144), Vector2(0, 0.149)]), glass, 32), Vector3.ZERO)
	return root


static func _block(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	tool.append_from(Shapes.loose(box), 0, Transform3D(Basis.IDENTITY, at + Vector3.UP * size.y / 2.0))


static func _add(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


class Kept extends Held:
	var _windows: ShaderMaterial
	var _light: OmniLight3D
	var _tween: Tween

	func _init() -> void:
		super(&"kept_city", "The city, kept", Vector3(0.18, 0.15, 0.18))
		verb = "Shake"
		pose = Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.13, -0.19, -0.36))
		on_use = _shake
		var dome := (load("res://game/props/penthouse/study_kept_city.gd") as GDScript).call(&"build", self) as Node3D
		_windows = ((dome.get_node(^"City") as MeshInstance3D).mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
		_light = OmniLight3D.new()
		_light.light_color = Color("ffcf8a")
		_light.light_energy = 0.3
		_light.omni_range = 1.6
		_light.position.y = 0.16
		_light.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(_light)

	func _shake(_player: Player) -> void:
		if _tween != null and _tween.is_running():
			return
		Sounds.play(self, "penthouse_study_city", Vector3.ZERO, -6.0)
		_tween = create_tween()
		for way: float in [0.12, -0.12, 0.08, 0.0]:
			_tween.tween_property(self, "rotation:z", way, 0.07)
		_tween.parallel().tween_method(_set_lit, 1.0, 0.0, 0.25)
		_tween.tween_interval(0.5)
		_tween.tween_method(_set_lit, 0.0, 1.0, 5.0).set_trans(Tween.TRANS_SINE)

	func _set_lit(part: float) -> void:
		_windows.set_shader_parameter(&"lit", part)
		_light.light_energy = 0.3 * part
