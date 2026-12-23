class_name BonsaiTree
## Grows an old bonsai: a bent trunk with roots, limbs and pads of leaves.
## The same style and seed always grow the same tree. Meters, from the soil up.
##
## `tufts` are the ends that can be clipped, one transform each. Their mesh is
## `tuft`, or `bloom` for those listed in `blooming`.

const STYLES: Array[String] = ["pine", "windswept", "cascade", "maple"]
## Common name, bark, leaf, tip, pot glaze and pot size for each style.
const KINDS: Dictionary[String, Array] = {
	"pine": ["Black pine", "57483c", "33552f", "6a8f45", "#26474a r0.12", Vector3(0.36, 0.075, 0.25)],
	"windswept": ["Juniper", "7a5e4a", "3d6248", "7f9f5c", "#7a4632 r0.55", Vector3(0.36, 0.06, 0.24)],
	"cascade": ["Azalea", "665648", "35592f", "6f9048", "#dcd6c2 r0.14", Vector3(0.19, 0.2, 0.19)],
	"maple": ["Mountain maple", "76695c", "a3391f", "db7a2c", "#2a4460 r0.1", Vector3(0.37, 0.06, 0.25)],
}
const TRUNKS: Dictionary[String, Array] = {
	"pine": [Vector3(0, -0.03, 0), Vector3(0.012, 0.03, 0.004), Vector3(0.062, 0.1, 0.012), Vector3(0.02, 0.18, -0.012),
			Vector3(-0.045, 0.245, 0.0), Vector3(-0.012, 0.32, 0.018), Vector3(0.03, 0.375, 0.0), Vector3(0.012, 0.43, -0.004)],
	"windswept": [Vector3(-0.09, -0.03, 0), Vector3(-0.08, 0.03, 0), Vector3(-0.03, 0.1, 0.012), Vector3(-0.022, 0.17, -0.01),
			Vector3(0.045, 0.235, 0.004), Vector3(0.09, 0.3, -0.008), Vector3(0.165, 0.335, 0.0), Vector3(0.24, 0.35, 0.004)],
	"cascade": [Vector3(0.02, -0.03, 0), Vector3(0.01, 0.04, 0), Vector3(-0.03, 0.1, 0.01), Vector3(-0.1, 0.115, 0.012),
			Vector3(-0.17, 0.06, 0.0), Vector3(-0.205, -0.04, -0.01), Vector3(-0.255, -0.11, 0.006), Vector3(-0.265, -0.2, 0.0)],
	"maple": [Vector3(0, -0.03, 0), Vector3(0.004, 0.04, 0), Vector3(-0.012, 0.09, 0.006), Vector3(0.006, 0.14, 0), Vector3(0.0, 0.19, 0.0)],
}
const THICK: Dictionary[String, float] = {"pine": 0.046, "windswept": 0.037, "cascade": 0.036, "maple": 0.043}
## For each pad: where its limb leaves the trunk (0 to 1), its heading in
## degrees, how far out and how much higher it sits, and its radii.
const PADS: Dictionary[String, Array] = {
	"pine": [
		[0.32, 8.0, 0.175, 0.0, Vector3(0.098, 0.034, 0.08)], [0.5, 172.0, 0.165, 0.0, Vector3(0.094, 0.033, 0.078)],
		[0.42, 268.0, 0.12, 0.02, Vector3(0.09, 0.034, 0.066)], [0.6, 80.0, 0.1, 0.005, Vector3(0.072, 0.028, 0.056)],
		[0.72, 20.0, 0.115, 0.012, Vector3(0.074, 0.03, 0.062)], [0.76, 195.0, 0.105, 0.02, Vector3(0.066, 0.028, 0.056)],
		[0.84, 285.0, 0.07, 0.02, Vector3(0.062, 0.028, 0.05)], [1.0, 0.0, 0.0, 0.012, Vector3(0.082, 0.045, 0.07)],
	],
	"windswept": [
		[0.42, 14.0, 0.17, 0.0, Vector3(0.105, 0.026, 0.058)], [0.55, -28.0, 0.15, 0.01, Vector3(0.092, 0.025, 0.05)],
		[0.62, 34.0, 0.16, 0.0, Vector3(0.09, 0.024, 0.048)], [0.74, -14.0, 0.15, 0.03, Vector3(0.088, 0.026, 0.05)],
		[0.84, 24.0, 0.13, 0.02, Vector3(0.08, 0.024, 0.045)], [1.0, 0.0, 0.05, 0.012, Vector3(0.105, 0.03, 0.055)],
	],
	"cascade": [
		[0.36, 60.0, 0.1, 0.055, Vector3(0.085, 0.04, 0.07)], [0.44, 235.0, 0.09, 0.05, Vector3(0.075, 0.036, 0.062)],
		[0.42, 0.0, 0.12, 0.06, Vector3(0.08, 0.036, 0.066)], [0.62, 120.0, 0.07, 0.02, Vector3(0.062, 0.028, 0.05)],
		[0.7, 215.0, 0.08, 0.02, Vector3(0.066, 0.028, 0.05)], [0.82, 95.0, 0.055, 0.012, Vector3(0.06, 0.026, 0.05)],
		[0.88, 200.0, 0.07, 0.01, Vector3(0.06, 0.026, 0.048)], [1.0, 180.0, 0.02, 0.0, Vector3(0.064, 0.032, 0.054)],
	],
	"maple": [
		[0.66, 5.0, 0.185, 0.09, Vector3(0.085, 0.042, 0.075)], [0.7, 178.0, 0.18, 0.1, Vector3(0.085, 0.042, 0.075)],
		[0.75, 58.0, 0.14, 0.13, Vector3(0.08, 0.04, 0.072)], [0.75, 125.0, 0.145, 0.125, Vector3(0.08, 0.04, 0.072)],
		[0.8, 300.0, 0.14, 0.13, Vector3(0.082, 0.042, 0.072)], [0.8, 238.0, 0.145, 0.13, Vector3(0.082, 0.042, 0.072)],
		[1.0, 30.0, 0.075, 0.2, Vector3(0.088, 0.046, 0.08)], [1.0, 200.0, 0.075, 0.21, Vector3(0.088, 0.046, 0.08)],
		[1.0, 0.0, 0.0, 0.245, Vector3(0.078, 0.036, 0.074)],
	],
}

static var _bark: StandardMaterial3D

var style := "pine"
var wood: ArrayMesh
var tuft: ArrayMesh
var bloom: ArrayMesh
## One leaf that has come off.
var litter: ArrayMesh
var tufts: Array[Transform3D] = []
var blooming: PackedInt32Array = []

var _random := RandomNumberGenerator.new()
var _bumps := FastNoiseLite.new()
var _tool := SurfaceTool.new()


func _init(new_style: String, seed_number: int) -> void:
	style = new_style if KINDS.has(new_style) else "pine"
	_random.seed = seed_number * 131 + STYLES.find(style)
	_bumps.seed = seed_number
	_bumps.frequency = 1.0
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := _bend(TRUNKS[style], 0.006, 7)
	var thick := THICK[style]
	_limb(trunk, thick, 0.0075, 18, 0.2)
	_grow_roots(trunk[0], thick)
	for pad: Array in PADS[style]:
		_grow_pad(trunk, thick, pad)
	wood = _tool.commit()
	wood.surface_set_material(0, _bark_paint())
	_make_leaves()


func _grow_roots(base: Vector3, thick: float) -> void:
	for i: int in 7:
		var heading := TAU * i / 7.0 + _random.randf_range(-0.25, 0.25)
		var way := Vector3(cos(heading), 0, sin(heading))
		var long := thick * _random.randf_range(1.7, 2.7)
		var side := way.cross(Vector3.UP) * _random.randf_range(-0.012, 0.012)
		_limb(_bend([base + way * thick * 0.35 + Vector3.UP * (0.03 + thick * 0.75), base + way * thick * 0.95 + Vector3.UP * (0.03 + thick * 0.24),
				base + way * long * 0.75 + side + Vector3.UP * 0.031, base + way * long + side * 1.6 + Vector3.UP * 0.012], 0.0, 4), thick * 0.4, thick * 0.12, 8, 0.12)


func _grow_pad(trunk: PackedVector3Array, thick: float, pad: Array) -> void:
	var along: float = float(pad[0]) * (trunk.size() - 1)
	var from := trunk[mini(roundi(along), trunk.size() - 1)]
	var heading := deg_to_rad(float(pad[1]) + _random.randf_range(-6.0, 6.0))
	var out := Vector3(cos(heading), 0, sin(heading))
	var far: float = float(pad[2]) * _random.randf_range(0.93, 1.07)
	var center := from + out * far + Vector3.UP * float(pad[3])
	var radii: Vector3 = pad[4]
	var turn := Basis(Vector3.UP, -heading)
	if far > 0.03 or float(pad[3]) > 0.05:
		var size := thick * lerpf(0.36, 0.2, float(pad[0]))
		var side := out.cross(Vector3.UP) * _random.randf_range(-0.018, 0.018)
		var dip := 0.35 if style == "pine" or style == "cascade" else -0.1
		var limb := _bend([from, from.lerp(center, 0.33) + side + Vector3.UP * (0.012 - 0.0 * dip), from.lerp(center, 0.68) - side - Vector3.UP * 0.02 * dip,
				center - Vector3.UP * radii.y * 0.25 + out * radii.x * 0.3], 0.004, 5)
		_limb(limb, size, 0.0032, 9, 0.14)
	for i: int in 6: # Twigs that carry the pad.
		var way := turn * Vector3(cos(TAU * i / 6.0 + 0.4) * radii.x, 0, sin(TAU * i / 6.0 + 0.4) * radii.z) * 0.74
		_limb(PackedVector3Array([center - way * 0.12 - Vector3.UP * radii.y * 0.3, center + way * 0.45 - Vector3.UP * radii.y * 0.16, center + way + Vector3.UP * radii.y * 0.1]), 0.0032, 0.0012, 5, 0.0)
	var count := clampi(roundi(radii.x * radii.z * 3300.0), 12, 30)
	for i: int in count: # Evenly over a low dome.
		var part := (i + 0.5) / count
		var reach := sqrt(part)
		var angle := i * 2.39996 + heading
		var flat := Vector3(cos(angle) * reach, 0, sin(angle) * reach)
		var dome := sqrt(maxf(1.0 - reach * reach * 0.92, 0.0))
		var at := center + turn * Vector3(flat.x * radii.x, (dome - 0.25) * radii.y, flat.z * radii.z)
		at += Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)) * 0.004
		var up := (turn * Vector3(flat.x * 0.95, 0.35 + dome, flat.z * 0.95)).normalized()
		if style == "windswept":
			up = (up + Vector3(0.75, 0.05, 0)).normalized()
		var basis_now := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _random.randf() * TAU)
		if style == "cascade" and _random.randf() < 0.3:
			blooming.append(tufts.size())
		tufts.append(Transform3D(basis_now.scaled(Vector3.ONE * _random.randf_range(0.88, 1.14)), at))


func _make_leaves() -> void:
	var leaf_color := Color(String(KINDS[style][2]))
	var tip := Color(String(KINDS[style][3]))
	var one := Flora.new(5)
	var grown := Flora.new(3)
	match style:
		"pine":
			for i: int in 20:
				var rise := lerpf(78.0, 6.0, sqrt(i / 19.0))
				grown.leaf(Flora.aim(Vector3.ZERO, i * 137.5, rise), grown.vary(0.027, 0.003), 0.0042, 0.0, grown.shade(leaf_color, 0.12), tip, [1.0, 0.25], 5.0, 0.3)
			one.leaf(Flora.aim(Vector3.ZERO, 0.0), 0.026, 0.0026, 4.0, tip, Color(0, 0, 0, 0), [1.0, 0.2])
			one.leaf(Flora.aim(Vector3.ZERO, 14.0), 0.025, 0.0026, 4.0, tip, Color(0, 0, 0, 0), [1.0, 0.2])
		"windswept":
			for i: int in 9:
				grown.leaf(Flora.aim(Vector3(0, -0.004, 0), i * 137.5, lerpf(82.0, 14.0, sqrt(i / 8.0))), grown.vary(0.03, 0.005), 0.0125, 18.0, grown.shade(leaf_color, 0.14), tip, [0.5, 1.0, 0.0], 24.0, 0.3)
			one.leaf(Flora.aim(Vector3.ZERO, 0.0), 0.02, 0.008, 10.0, tip, Color(0, 0, 0, 0), [0.5, 1.0, 0.0])
		"cascade":
			_oval_leaves(grown, 9, leaf_color, tip)
			one.leaf(Flora.aim(Vector3.ZERO, 0.0), 0.017, 0.009, 14.0, tip, Color(0, 0, 0, 0), [0.4, 1.0, 0.0])
			var flowering := Flora.new(8)
			_oval_leaves(flowering, 5, leaf_color, tip)
			for i: int in 5:
				flowering.leaf(Flora.aim(Vector3(0, 0.009, 0), i * 72.0, 34.0), 0.0155, 0.0135, 30.0, Color("d25f86"), Color("f3b9c9"), [0.4, 1.0, 0.35], 14.0, 0.3)
			flowering.blob(Vector3(0, 0.0125, 0), Vector3.ONE * 0.0022, Color("8a2f4f"), 3, 4)
			bloom = flowering.mesh(Flora.material(0.3))
		"maple":
			for i: int in 7:
				var paint := grown.shade(leaf_color.lerp(tip, grown.random.randf() * 0.7), 0.1)
				grown.leaf(Flora.aim(Vector3(0, grown.random.randf() * 0.008, 0), i * 137.5, lerpf(60.0, 2.0, sqrt(i / 6.0))), grown.vary(0.029, 0.004), 0.031, 26.0, paint, paint.lightened(0.12), [0.12, 1.0, 0.34, 0.0], 8.0, 0.4)
			one.leaf(Flora.aim(Vector3.ZERO, 0.0), 0.026, 0.028, 14.0, leaf_color.lerp(tip, 0.5), Color(0, 0, 0, 0), [0.12, 1.0, 0.34, 0.5, 0.0], 8.0)
	tuft = grown.mesh(Flora.material(0.3 if style == "maple" else 0.4))
	litter = one.mesh(Flora.material(0.25, 0.0, 0.0))


func _oval_leaves(grown: Flora, count: int, leaf_color: Color, tip: Color) -> void:
	for i: int in count:
		grown.leaf(Flora.aim(Vector3(0, -0.002, 0), i * 137.5, lerpf(66.0, 0.0, sqrt(float(i) / count))), grown.vary(0.021, 0.003), 0.0105, 24.0, grown.shade(leaf_color, 0.12), tip, [0.4, 1.0, 0.0], 14.0, 0.3)


## A curve through points, wandering by `loose`, with `steps` between each two.
func _bend(points: Array, loose: float, steps: int) -> PackedVector3Array:
	var fixed: Array[Vector3] = []
	for i: int in points.size():
		var push := Vector3(_random.randf_range(-1, 1), _random.randf_range(-0.6, 0.6), _random.randf_range(-1, 1)) * loose
		fixed.append((points[i] as Vector3) + (push if i > 1 else Vector3.ZERO))
	var path := PackedVector3Array()
	for i: int in fixed.size() - 1:
		for j: int in steps:
			path.append(fixed[i].cubic_interpolate(fixed[i + 1], fixed[maxi(i - 1, 0)], fixed[mini(i + 2, fixed.size() - 1)], float(j) / steps))
	path.append(fixed[-1])
	return path


## A knotted round limb. It joins the rest of the wood in one mesh.
func _limb(path: PackedVector3Array, thick: float, thin: float, sides: int, rough: float) -> void:
	var points := PackedVector3Array()
	var across := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if across == Vector3.ZERO:
			across = along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
		across = (across - along * across.dot(along)).normalized()
		var up := along.cross(across)
		var part := float(i) / (path.size() - 1)
		var radius := lerpf(thick, thin, pow(part, 0.75))
		for side: int in sides:
			var way := across * cos(TAU * side / sides) + up * sin(TAU * side / sides)
			# Long ridges that twist a little on their way up.
			var ridge := _bumps.get_noise_3d(cos(TAU * side / sides + part * 1.6) * 2.6, part * 5.0, sin(TAU * side / sides + part * 1.6) * 2.6)
			points.append(path[i] + way * radius * (1.0 + ridge * rough * 2.2))
	var bark := Color(String(KINDS[style][1]))
	var mesh := StudyKit.grid_mesh(points, path.size(), sides, true, func(point: Vector3, normal: Vector3) -> Color:
		var spot := _bumps.get_noise_3dv(point * Vector3(90, 30, 90))
		var paint := bark.lightened(maxf(spot, 0.0) * 0.4).darkened(maxf(-spot, 0.0) * 0.55)
		return paint.lerp(Color("56703a"), clampf(0.55 - point.y * 14.0 + spot * 0.4, 0.0, 0.6) * smoothstep(-0.3, 0.5, normal.y) * float(style != "cascade")), null)
	_tool.append_from(mesh, 0, Transform3D.IDENTITY)


static func _bark_paint() -> StandardMaterial3D:
	if _bark == null:
		_bark = StudyKit.rock().duplicate() as StandardMaterial3D
		_bark.uv1_scale = Vector3(17, 5, 17)
		_bark.normal_scale = 1.8
	return _bark
