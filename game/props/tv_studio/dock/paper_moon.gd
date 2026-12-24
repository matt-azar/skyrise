extends Prop
## The big papier-mache moon, hung from the grid on a rope. It lights and turns.

const HIGH := 2.05
const WIDE := 0.62

var on := true

var _moon: Node3D
var _skin: StandardMaterial3D
var _light: OmniLight3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	remember()
	_moon = pivot(Vector3(0, HIGH, 0))
	_skin = StandardMaterial3D.new()
	_skin.albedo_color = Color("e4d9bc")
	_skin.roughness = 1.0
	_skin.vertex_color_use_as_albedo = true
	_skin.emission_enabled = true
	_skin.emission = Color("ffd898")
	# Pasted strips and craters, pressed into a round ball.
	var bumps := FastNoiseLite.new()
	bumps.seed = 3
	bumps.noise_type = FastNoiseLite.TYPE_CELLULAR
	bumps.frequency = 0.9
	var ball_mesh := Shapes.sphere(Vector3.ONE * WIDE * 2.0, null, 48)
	var arrays := ball_mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var craters: Array[Vector4] = [Vector4(0.35, 0.3, 0.88, 0.3), Vector4(-0.55, 0.1, 0.8, 0.22), Vector4(0.05, -0.5, 0.86, 0.26), Vector4(-0.2, 0.75, 0.6, 0.18), Vector4(0.9, -0.2, 0.3, 0.32), Vector4(-0.9, -0.4, 0.1, 0.24), Vector4(-0.3, -0.2, -0.93, 0.34), Vector4(0.6, 0.5, -0.6, 0.2)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_skin)
	for i: int in points.size():
		var way := points[i].normalized()
		var reach := WIDE * (1.0 + bumps.get_noise_3dv(way * 5.0) * 0.012)
		var shade := 1.0 - 0.1 * absf(bumps.get_noise_3dv(way * 3.0))
		for crater: Vector4 in craters:
			var away := way.angle_to(Vector3(crater.x, crater.y, crater.z)) / crater.w
			if away < 1.25:
				reach += WIDE * (0.018 * smoothstep(1.25, 1.0, away) - 0.075 * smoothstep(1.0, 0.6, away))
				shade -= 0.38 * smoothstep(1.05, 0.75, away)
		tool.set_color(Color(shade, shade * 0.98, shade * 0.93))
		tool.add_vertex(way * reach)
	tool.index()
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO, _moon)
	AtticKit.tube(self, [Vector3(0, HIGH + WIDE - 0.02, 0), Vector3(0, 3.75, 0)], 0.012, "#b89a68 r1")
	_light = lamp(Vector3(0, HIGH - 0.2, 0.9), Color("ffd898"), 0.7, 4.0)
	_handle = handle("", Vector3(1.0, 1.2, 1.0), Vector3(0, HIGH - 0.2, 0), func(_by: Player) -> void:
		on = not on
		sound("switch", Vector3(0, HIGH, 0), -8.0, 0.9)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Put out the moon" if on else "Light the moon"
	_skin.emission_energy_multiplier = 0.16 if on else 0.0
	_light.visible = on


func _process(delta: float) -> void:
	_time += delta
	_moon.rotation.y = sin(_time * 0.12) * 0.8
