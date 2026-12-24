class_name RomeStreetShoe
## The shoes of Rome, new soles and old. A shoe stands on y = 0 with its toe toward -Z.
##
## A sole is worked on in its own flat coordinates: x across, y along, toe at +y.

const LONG := 0.27
const LEATHERS: Array[Array] = [
	["neat’s leather", "#6b4226 r0.7"], ["calf", "#a2703f r0.65"], ["goat", "#3a2a22 r0.7"], ["crimson hide", "#6d1719 r0.6"],
]
## Who left each pair. `style` is boot, straps, sandal or buskin.
const PAIRS: Array[Dictionary] = [
	{"name": "senator’s boots", "style": "boot", "color": "#6a1c1c r0.5", "high": 0.21, "ticket": "A senator. Only the left one is worn. He has been turning that way lately."},
	{"name": "soldier’s boots", "style": "straps", "color": "#5a3821 r0.75", "high": 0.17, "ticket": "Legion XIII. Walked home from Gaul. Would like to do it again, he says, for the peace and quiet."},
	{"name": "actor’s boots", "style": "buskin", "color": "#8a6a34 r0.6", "high": 0.24, "ticket": "A player. Kings and ghosts. They squeak in the sad parts. Please see to it."},
	{"name": "carpenter’s best shoes", "style": "boot", "color": "#2c2420 r0.45", "high": 0.09, "ticket": "A carpenter. Best pair, for holidays only. Third time this month."},
	{"name": "soothsayer’s sandals", "style": "sandal", "color": "#7d6446 r0.85", "high": 0.07, "ticket": "A soothsayer. Needs them before the fifteenth. Wouldn’t say why, then said why."},
	{"name": "citizen’s sandals", "style": "sandal", "color": "#9a7a50 r0.8", "high": 0.1, "ticket": ""},
]
const CROWD := 5
## The same pair every time.
const CROWD_TICKETS: Array[String] = [
	"First Citizen. Wears them out following people about.",
	"Second Citizen. Wears them out following people about.",
	"Third Citizen. These look familiar.",
	"Fourth Citizen. It’s the same pair. It’s always the same pair.",
]
const EDGE: Array[Vector2] = [
	Vector2(0, -0.135), Vector2(0.026, -0.125), Vector2(0.036, -0.09), Vector2(0.031, -0.03), Vector2(0.041, 0.035), Vector2(0.047, 0.078), Vector2(0.036, 0.115),
	Vector2(0.008, 0.135), Vector2(-0.024, 0.127), Vector2(-0.041, 0.09), Vector2(-0.038, 0.035), Vector2(-0.026, -0.03), Vector2(-0.033, -0.09), Vector2(-0.025, -0.125),
]


## Points evenly spaced along the edge of a sole, starting at the heel. `inset` moves them in.
static func edge(count: int, inset := 0.0) -> PackedVector2Array:
	var fine := PackedVector2Array()
	for i: int in EDGE.size():
		for j: int in 8:
			fine.append(EDGE[i].cubic_interpolate(EDGE[(i + 1) % EDGE.size()], EDGE[posmod(i - 1, EDGE.size())], EDGE[(i + 2) % EDGE.size()], j / 8.0))
	if inset > 0.0:
		fine = Geometry2D.offset_polygon(fine, -inset)[0]
		var heel := 0 # Cutting the edge back can move its first point.
		for i: int in fine.size():
			if fine[i].distance_to(Vector2(0, -0.135 + inset)) < fine[heel].distance_to(Vector2(0, -0.135 + inset)):
				heel = i
		fine = fine.slice(heel) + fine.slice(0, heel)
	if Geometry2D.is_polygon_clockwise(fine):
		fine.reverse()
		fine = fine.slice(fine.size() - 1) + fine.slice(0, fine.size() - 1)
	var total := 0.0
	for i: int in fine.size():
		total += fine[i].distance_to(fine[(i + 1) % fine.size()])
	var made := PackedVector2Array()
	var next := 0.0
	var walked := 0.0
	for i: int in fine.size():
		var to := fine[(i + 1) % fine.size()]
		var step := fine[i].distance_to(to)
		while made.size() < count and next <= walked + step:
			made.append(fine[i].lerp(to, (next - walked) / maxf(step, 0.00001)))
			next += total / count
		walked += step
	return made


## A pair, side by side. `sole` is a paint, `worn` shows their age.
static func pair(which: int, sole: String, worn: bool) -> Node3D:
	var made := Node3D.new()
	for side: int in 2:
		var one := Node3D.new()
		var shoe := upper(which, sole, 1.0, worn)
		if side == 0: # The left one is the right one in a mirror.
			shoe.transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
		one.add_child(shoe)
		one.position = Vector3(0.058 * (1.0 if side == 1 else -1.0), 0, 0.02 * side)
		one.rotation.y = (0.09 if worn else 0.03) * (-1.0 if side == 1 else 1.0)
		made.add_child(one)
	return made


static func high(which: int) -> float:
	return PAIRS[which].high


## One shoe. Pass "" to leave off its sole, for the bench.
static func upper(which: int, sole: String, side := 1.0, worn := false) -> Node3D:
	var data := PAIRS[which]
	var color: String = data.color
	var tall: float = data.high
	var made := BowlingAssembly.new()
	var node := Node3D.new()
	var lift := 0.0
	if not sole.is_empty():
		var thick := 0.05 if data.style == "buskin" else 0.012
		made.prism(edge(36), thick, Vector3(0, thick / 2.0, 0), sole, Vector3(-90, 0, 0))
		lift = thick
	if data.style == "buskin" and sole.is_empty():
		made.prism(edge(36), 0.038, Vector3(0, 0.019, 0), "#4a3420 r0.7", Vector3(-90, 0, 0))
		lift = 0.038
	if data.style in ["boot", "buskin"]:
		var leather := MeshInstance3D.new()
		leather.mesh = _leather(tall, worn)
		leather.material_override = _both_sides(color)
		leather.position.y = lift
		node.add_child(leather)
		var trim := "#b8923f r0.35 m0.9" if data.style == "buskin" else "#241812 r0.6"
		for i: int in (4 if tall > 0.15 else 2): # Laces.
			var up := lift + 0.066 + i * (tall - 0.075) / 4.0
			var out := 0.094 * _front(up - lift) + 0.004
			made.tube([Vector3(-0.022, up, -out + 0.012), Vector3(0, up + 0.006, -out - 0.002), Vector3(0.022, up, -out + 0.012)], 0.0025, trim, 5)
		if data.style == "buskin":
			_band(made, lift + tall - 0.012, trim, 0.0045)
	else:
		for at: Array in [[0.085, 0.045], [0.05, 0.056], [0.012, 0.066]] + ([[0.1, 0.036], [0.068, 0.052], [-0.02, 0.074]] if data.style == "straps" else []):
			_strap(made, at[0], at[1], lift, color)
		made.tube([Vector3(0, lift + 0.01, -0.12), Vector3(0, lift + 0.045, -0.085), Vector3(0, lift + 0.066, -0.01)], 0.0035, color, 6)
		made.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.026, tall), Vector2(-0.026, tall)]), 0.004, Vector3(0, lift, 0.122), color)
		var rings := 3 if data.style == "straps" else 1
		for i: int in rings:
			_band(made, lift + tall - 0.012 - i * 0.042, color, 0.0045)
		if data.style == "straps":
			for x: float in [-0.028, 0.028]:
				made.tube([Vector3(x, lift + 0.07, -0.004), Vector3(x * 1.1, lift + tall - 0.01, 0.03)], 0.004, color, 6)
		made.ball(Vector3(0.012, 0.012, 0.008), Vector3(0.034 * side, lift + tall - 0.012, 0.05), "#b8923f r0.35 m0.9")
	var mesh := MeshInstance3D.new()
	mesh.mesh = made.build()
	node.add_child(mesh)
	return node


static func _strap(made: BowlingAssembly, along: float, height: float, lift: float, color: String) -> void:
	var wide := 0.045 if along > 0.03 else 0.037
	var path: Array[Vector3] = []
	for i: int in 9:
		var turn := PI * i / 8.0
		path.append(Vector3(-cos(turn) * wide, lift + sin(turn) * height, -along - sin(turn) * 0.004))
	made.tube(path, 0.0045, color, 6)


static func _band(made: BowlingAssembly, up: float, color: String, thick: float) -> void:
	var path: Array[Vector3] = []
	for i: int in 17:
		var turn := TAU * i / 16.0
		path.append(Vector3(sin(turn) * 0.036, up, 0.063 + cos(turn) * 0.062))
	made.tube(path, thick, color, 6)


## How much of the foot's front is left at a height: the toes are low and the ankle is far back.
static func _front(up: float) -> float:
	return clampf(remap(up, 0.03, 0.085, 1.0, 0.02), 0.02, 1.0) if up > 0.03 else 1.0


static func _leather(tall: float, worn: bool) -> ArrayMesh:
	var rim := edge(28)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var levels := 14
	for level: int in levels + 1:
		var up := tall * level / levels
		var ahead := _front(up)
		if up > 0.03: # Rounded over the toes.
			ahead = maxf(0.02, 1.0 - pow(remap(up, 0.03, 0.085, 0.0, 1.0), 1.5)) if up < 0.085 else 0.02
		for i: int in rim.size() + 1:
			var at := rim[i % rim.size()]
			var y := at.y * ahead if at.y > 0.0 else at.y * lerpf(1.0, 0.94, minf(up / 0.1, 1.0))
			var x := at.x * lerpf(1.0, 0.92, minf(up / 0.08, 1.0))
			if up > 0.09: # The shaft is an oval round the shin.
				var blend := minf((up - 0.09) / 0.05, 1.0)
				var turn := TAU * i / rim.size()
				x = lerpf(x, sin(turn) * 0.037, blend)
				y = lerpf(y, -0.063 - cos(turn) * 0.062, blend)
			var sag := sin(up * 90.0 + at.x * 60.0) * (0.0028 if worn else 0.0008) * minf(up / 0.05, 1.0)
			tool.set_uv(Vector2(float(i) / rim.size(), float(level) / levels))
			tool.add_vertex(Vector3(x + sag, up, -y + sag))
	for level: int in levels:
		for i: int in rim.size():
			var a := level * (rim.size() + 1) + i
			for corner: int in [a, a + rim.size() + 1, a + 1, a + 1, a + rim.size() + 1, a + rim.size() + 2]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


static func _both_sides(color: String) -> StandardMaterial3D:
	var paint := Blocks.paint(color).duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


## A sole lying flat, face up, with its toe toward +X, as it lies on the bench.
static func flat(paint: String, thick := 0.009, grow := 1.0) -> MeshInstance3D:
	var made := BowlingAssembly.new()
	var rim := edge(44)
	for i: int in rim.size():
		rim[i] *= grow
	made.prism(rim, thick, Vector3(0, thick / 2.0, 0), paint, Vector3(-90, 0, 0))
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	node.rotation.y = -PI / 2.0
	return node


## Where a point of a sole is on the bench.
static func on_bench(point: Vector2, up := 0.0) -> Vector3:
	return Vector3(point.y, up, point.x)
