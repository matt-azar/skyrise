class_name MoonSurfaceHouse
extends Prop
## House Rock: a rock as big as a house, split from top to bottom so that there is a way through.
## The way through runs along Z.

const SIZE := Vector3(10.5, 9.0, 11.0)
const GAP := 0.78 # Half the width of the way through.

var _halves: Array[ArrayMesh] = []


func prepare() -> void:
	for hand: float in [-1.0, 1.0]:
		_halves.append(_half(hand))


func _ready() -> void:
	if _halves.is_empty():
		prepare()
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moon/rock.gdshader")
	look.set_shader_parameter(&"near_map", load(MoonSurfaceKit.ART + "near.png"))
	look.set_shader_parameter(&"detail", load(MoonSurfaceKit.ART + "detail.png"))
	look.set_shader_parameter(&"middle", MoonBase.middle)
	look.set_shader_parameter(&"tint", Color(0.5, 0.485, 0.46)) # Its side faces the sun squarely
	for i: int in 2:
		_halves[i].surface_set_material(0, look)
		MoonSurfaceKit.show_mesh(self, _halves[i]).name = "Half%d" % (i + 1)
		MoonSurfaceKit.solid(self, _halves[i])
	MoonSurfaceKit.arrive(self, 4.5, func() -> void: MoonBase.enter(self, "house_rock"))
	MoonBase.outdoors(self)


## A lump with its corners knocked off, pressed flat against the way through.
func _half(hand: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1969
	var cuts: Array[Plane] = []
	for i: int in 13:
		cuts.append(Plane(Vector3(dice.randfn(), dice.randfn() * 0.9, dice.randfn()).normalized(), dice.randf_range(0.31, 0.46)))
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.9
	const AROUND := 52
	const UP := 28
	var points: Array[Vector3] = []
	for j: int in UP + 1:
		for i: int in AROUND + 1:
			var a := TAU * (i % AROUND) / AROUND
			var b := PI * j / UP
			var p := Vector3(sin(b) * sin(a), cos(b), sin(b) * cos(a)) * 0.5
			for cut: Plane in cuts:
				var over := cut.distance_to(p)
				if over > 0.0:
					p -= cut.normal * over
			p *= 1.0 + 0.07 * noise.get_noise_3dv(p * 6.0) + 0.07 * noise.get_noise_3dv(p * 13.0) + 0.035 * noise.get_noise_3dv(p * 27.0)
			p *= SIZE
			p.y += 2.9
			# The way through is a little crooked, and wider at the top.
			var bend := 0.32 * sin(p.z * 0.62) + 0.12 * noise.get_noise_2d(p.y * 0.8, p.z * 0.8)
			var side := bend + hand * (GAP + 0.045 * maxf(p.y, 0.0) + 0.05 * noise.get_noise_2d(p.z * 3.0, p.y * 3.0))
			p.x = minf(p.x, side) if hand < 0.0 else maxf(p.x, side)
			points.append(p)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for j: int in UP:
		for i: int in AROUND:
			var k := j * (AROUND + 1) + i
			for corner: int in [k, k + AROUND + 1, k + 1, k + 1, k + AROUND + 1, k + AROUND + 2]:
				tool.add_vertex(points[corner])
	tool.generate_normals()
	return tool.commit()
