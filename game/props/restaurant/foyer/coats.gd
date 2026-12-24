class_name RestFoyerCoats
## The coats of the cloakroom, cut from code. Each hangs on its hanger from the origin,
## where the hook meets the rail, and faces +Z. What they are is in
## data/restaurant/foyer_coats.json.

const PATH := "res://data/restaurant/foyer_coats.json"
const BRASS := "#b99a55 r0.28 m0.9"
const FLAT := Vector2(1, 0.46) # People are wider than they are deep.
const PATCHES: Array[String] = ["#a03a30 r0.9", "#1f6468 r0.9", "#c79a4a r0.9", "#4b2440 r0.9", "#5a7a3a r0.9"]

static var _data: Dictionary = {}
static var _made: Dictionary[String, ArrayMesh] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func mesh(about: Dictionary) -> ArrayMesh:
	var id := String(about.id)
	if not _made.has(id):
		_made[id] = _sew(_cut(about) + hanger())
	return _made[id]


## Joins the parts into one mesh. SurfaceTool loses shapes without an index as soon as one
## with an index joins them, so every part gets one here.
static func _sew(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for part: Array in parts:
		var shape := part[0] as Mesh
		var material := shape.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := Shapes.arrays_of(shape)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null or (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		tools[material].append_from(LooseMesh.of(arrays), 0, part[1] as Transform3D)
	var sewn := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(sewn)
	return sewn


static func hanger() -> Array:
	return [HotelParts.tube([Vector3(0, -0.1, 0), Vector3(0, -0.03, 0), Vector3(0.02, 0.004, 0), Vector3(0.002, 0.026, 0), Vector3(-0.02, 0.012, 0)], 0.004, BRASS),
			HotelParts.tube([Vector3(-0.19, -0.155, 0), Vector3(-0.1, -0.112, 0), Vector3(0, -0.098, 0), Vector3(0.1, -0.112, 0), Vector3(0.19, -0.155, 0)], 0.01, "#7a3f22 r0.4")]


## Cloth hanging in folds from an outline of [radius, height], bottom first. The folds
## are deepest at the hem. `gap` leaves it open in front, in radians, and shows the lining.
static func drape(outline: Array[Vector2], folds: int, depth: float, paint: String, lining := "", gap := 0.0, stretch := FLAT, fine := 6) -> Array:
	var made: Array = []
	var around := maxi(folds * fine, 36)
	var rings: Array[PackedVector3Array] = []
	for j: int in outline.size():
		var loose := 1.0 - float(j) / (outline.size() - 1)
		var ring := PackedVector3Array()
		for i: int in around + 1:
			var angle := lerpf(gap / 2.0, TAU - gap / 2.0, float(i) / around)
			var reach := outline[j].x * (1.0 + depth * loose * (cos(folds * angle) + 0.35 * cos(folds * 1.7 * angle + 1.0)))
			ring.append(Vector3(sin(angle) * reach * stretch.x, outline[j].y, cos(angle) * reach * stretch.y))
		rings.append(ring)
	var slopes: Array[PackedVector3Array] = []
	for j: int in rings.size():
		var slope := PackedVector3Array()
		for i: int in around + 1:
			var before := (i - 1 + around) % around if gap == 0.0 else maxi(i - 1, 0)
			var after := (i + 1) % around if gap == 0.0 else mini(i + 1, around)
			var across := rings[j][after] - rings[j][before]
			var up := rings[mini(j + 1, rings.size() - 1)][i] - rings[maxi(j - 1, 0)][i]
			var out := across.cross(up).normalized()
			slope.append(out if out.dot(Vector3(rings[j][i].x, 0, rings[j][i].z)) >= 0.0 else -out)
		slopes.append(slope)
	for side: float in [1.0, -1.0] if not lining.is_empty() else [1.0]:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		for j: int in rings.size() - 1:
			for i: int in around:
				var corners: Array[Vector2i] = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				var at := PackedVector3Array()
				var way := PackedVector3Array()
				for corner: Vector2i in corners:
					var normal := slopes[corner.y][corner.x] * side
					at.append(rings[corner.y][corner.x] + normal * 0.003)
					way.append(normal)
				Shapes._add(points, normals, at[0], at[1], at[2], way[0], way[1], way[2])
				Shapes._add(points, normals, at[0], at[2], at[3], way[0], way[2], way[3])
		made.append([Shapes._mesh(Shapes._surface(points, normals), Blocks.material(paint if side > 0.0 else lining)), Transform3D.IDENTITY])
	return made


static func _sleeves(paint: String, long := 1.0, thick := 0.05, cuff := "") -> Array:
	var made: Array = []
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * 0.25, -0.2 - 0.58 * long, 0.05)
		made.append(HotelParts.tube([Vector3(side * 0.13, -0.16, 0), Vector3(side * 0.2, -0.2, 0), Vector3(side * 0.245, -0.3, 0.005), Vector3(side * 0.262, -0.2 - 0.32 * long, 0.02), end], thick, paint))
		if not cuff.is_empty():
			made.append(HotelParts.tube([end + Vector3(0, 0.07, -0.006), end + Vector3(0, -0.004, 0.0)], thick + 0.006, cuff))
	return made


static func _lapels(paint: String, low := -0.52, wide := 0.1, z := 0.094) -> Array:
	var made: Array = []
	for side: float in [-1.0, 1.0]:
		made.append([Shapes.prism(PackedVector2Array([Vector2(side * 0.01, low), Vector2(side * wide, -0.27), Vector2(side * wide * 0.72, -0.235), Vector2(side * 0.07, -0.13), Vector2(side * 0.03, -0.11)]), 0.012, Blocks.material(paint)), Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0, z))])
	made.append(HotelParts.tube([Vector3(-0.055, -0.14, 0.05), Vector3(-0.075, -0.105, -0.02), Vector3(0, -0.095, -0.055), Vector3(0.075, -0.105, -0.02), Vector3(0.055, -0.14, 0.05)], 0.018, paint))
	return made


static func _button(x: float, y: float, z: float, paint: String, size := 0.022) -> Array:
	return [Shapes.sphere(Vector3(size, size, size * 0.5), Blocks.material(paint), 8), Transform3D(Basis.IDENTITY, Vector3(x, y, z))]


## A thread of a fringe, hanging from a point. Three sides are plenty.
static func _thread(from: Vector3, long: float, thick: float, paint: String) -> Array:
	return [Shapes.tube(PackedVector3Array([from, from - Vector3(0, long, 0)]), thick, Blocks.material(paint), 3), Transform3D.IDENTITY]


static func _body(hem: float, wide := 0.225, waist := 0.185) -> Array[Vector2]:
	return [Vector2(wide, hem), Vector2(wide * 0.97, lerpf(hem, -0.62, 0.5)), Vector2(waist, -0.6), Vector2(0.2, -0.34), Vector2(0.2, -0.21), Vector2(0.15, -0.15), Vector2(0.07, -0.115)]


static func _fur(outline: Array[Vector2], tufts: Array[String], high := 0.075) -> Array:
	var made := drape(outline, 5, 0.04, tufts[0])
	var down := outline[0].y
	var row := 0
	while down < -0.15: # Tufts in rows, each over the one below.
		var reach := 0.0
		for i: int in outline.size() - 1:
			if down >= outline[i].y and down <= outline[i + 1].y:
				reach = lerpf(outline[i].x, outline[i + 1].x, inverse_lerp(outline[i].y, outline[i + 1].y, down))
		made += drape([Vector2(reach + 0.028, down - 0.02), Vector2(reach + 0.026, down + high * 0.35), Vector2(reach + 0.004, down + high)] as Array[Vector2], 19 + row % 3, 0.055, tufts[(row + 1) % tufts.size()], "", 0.0, FLAT, 4)
		down += high * 0.78
		row += 1
	return made


static func _cut(about: Dictionary) -> Array:
	var cloth := String(about.cloth)
	var lining := String(about.lining)
	var made: Array = []
	match String(about.cut):
		"cloak":
			made = drape([Vector2(0.33, -1.24), Vector2(0.31, -0.9), Vector2(0.27, -0.5), Vector2(0.225, -0.25), Vector2(0.15, -0.155), Vector2(0.075, -0.115)] as Array[Vector2], 11, 0.1, cloth, lining, 0.75)
			made.append(HotelParts.tube([Vector3(-0.1, -0.2, 0.09), Vector3(-0.085, -0.1, 0.0), Vector3(0, -0.06, -0.06), Vector3(0.085, -0.1, 0.0), Vector3(0.1, -0.2, 0.09)], 0.026, lining))
			made.append(HotelParts.tube([Vector3(-0.07, -0.19, 0.105), Vector3(0, -0.215, 0.12), Vector3(0.07, -0.19, 0.105)], 0.006, BRASS))
		"fur":
			var white: bool = about.id == "ermine"
			made = _fur(_body(-1.1, 0.25, 0.225), [cloth, lining, cloth] as Array[String])
			for side: float in [-1.0, 1.0]:
				for i: int in 7: # Sleeves of the same fur.
					var at := Vector3(side * (0.225 + 0.045 * sin(i / 6.0 * PI * 0.6)), -0.24 - i * 0.085, 0.01 + i * 0.006)
					made.append([Shapes.sphere(Vector3(0.13, 0.15, 0.13), Blocks.material(cloth if i % 2 == 0 else lining), 8), Transform3D(Basis.IDENTITY, at)])
			for i: int in 9: # A big soft collar.
				var turn := (i - 4) * 0.52
				made.append([Shapes.sphere(Vector3(0.1, 0.12, 0.09), Blocks.material(lining if white else cloth), 10), Transform3D(Basis.IDENTITY, Vector3(sin(turn) * 0.11, -0.15 - 0.05 * cos(turn), cos(turn) * 0.085))])
			if white:
				for i: int in 34:
					var turn := (i * 0.382 - floorf(i * 0.382)) * PI - PI / 2.0
					var y := -0.3 - i * 0.0235
					made.append([Shapes.sphere(Vector3(0.012, 0.045, 0.012), Blocks.material("#17151a r0.9"), 4), Transform3D(Basis.IDENTITY, Vector3(sin(turn) * 0.262, y, cos(turn) * 0.135))])
		"officer":
			made = drape(_body(-1.2, 0.25), 7, 0.05, cloth) + _sleeves(cloth, 1.0, 0.052, "#8a1f24 r0.8") + _lapels("#8a1f24 r0.8", -0.42)
			for i: int in 11:
				if i != 7: # The one he lost.
					made.append(_button(-0.055 if i % 2 == 0 else 0.055, -0.4 - (i / 2) * 0.075, 0.1, lining, 0.026))
			made.append(HotelParts.tube([Vector3(0.055, -0.622, 0.098), Vector3(0.062, -0.65, 0.107), Vector3(0.05, -0.665, 0.104)], 0.0012, "#e8e0c8 r1"))
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.turned(HotelParts.box(0.11, 0.014, 0.085, side * 0.17, -0.165, 0.0, lining, 0.005), Vector3(0, 0, -side * 22)))
				for i: int in 9:
					made.append(_thread(Vector3(side * 0.222, -0.185, -0.04 + i * 0.01), 0.05, 0.0045, lining))
			made.append(HotelParts.tube([Vector3(-0.195, -0.61, 0.02), Vector3(-0.1, -0.62, 0.088), Vector3(0.1, -0.62, 0.088), Vector3(0.195, -0.61, 0.02)], 0.012, "#3a2a1c r0.5"))
		"tails":
			made = drape([Vector2(0.175, -0.6), Vector2(0.18, -0.5), Vector2(0.2, -0.32), Vector2(0.2, -0.21), Vector2(0.15, -0.15), Vector2(0.07, -0.115)] as Array[Vector2], 5, 0.02, cloth, "", 0.5) + _sleeves(cloth, 1.0, 0.046, "")
			made.append(HotelParts.box(0.15, 0.36, 0.02, 0, -0.52, 0.062, lining, 0.008))
			made += _lapels("#0d0d0f r0.35", -0.5, 0.1, 0.082)
			for side: float in [-1.0, 1.0]:
				made.append([Shapes.prism(PackedVector2Array([Vector2(side * 0.02, -0.55), Vector2(side * 0.17, -0.55), Vector2(side * 0.12, -1.1), Vector2(side * 0.05, -1.1)]), 0.014, Blocks.material(cloth)), Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.06))])
			for i: int in 3:
				made.append(_button(0, -0.28 - i * 0.07, 0.074, "#efe6d0 r0.2", 0.012))
			for side: float in [-1.0, 1.0]: # A white tie.
				made.append([Shapes.prism(PackedVector2Array([Vector2(0, -0.006), Vector2(side * 0.045, -0.02), Vector2(side * 0.045, 0.02), Vector2(0, 0.006)]), 0.012, Blocks.material("#f6f1e6 r0.7")), Transform3D(Basis.IDENTITY, Vector3(0, -0.165, 0.085))])
		"caped":
			made = drape(_body(-1.16, 0.25), 7, 0.05, cloth) + _sleeves(cloth, 1.0) + _lapels(lining, -0.4, 0.08, 0.13)
			made += drape([Vector2(0.31, -0.62), Vector2(0.285, -0.42), Vector2(0.24, -0.25), Vector2(0.16, -0.155), Vector2(0.075, -0.115)] as Array[Vector2], 9, 0.06, cloth, lining, 0.3)
			for i: int in 6: # The check, as dark lines round it.
				var y := -0.3 - i * 0.055
				made += drape([Vector2(0.24 + i * 0.0135 + 0.012, y - 0.005), Vector2(0.24 + i * 0.0135 + 0.012, y + 0.004)] as Array[Vector2], 9, 0.0, lining, "", 0.35)
		"peacock":
			made = drape([Vector2(0.35, -1.18), Vector2(0.32, -0.85), Vector2(0.27, -0.5), Vector2(0.225, -0.25), Vector2(0.15, -0.155), Vector2(0.075, -0.115)] as Array[Vector2], 9, 0.03, cloth, "#4b2440 r0.6", 0.16)
			for row: int in 5:
				for i: int in 8: # Eyes on the front and sides.
					var turn := (i - 3.5) * 0.42 + (0.21 if row % 2 == 0 else 0.0)
					var y := -1.08 + row * 0.18
					var reach := lerpf(0.352, 0.262, row / 4.0)
					var at := Vector3(sin(turn) * reach, y, cos(turn) * reach * FLAT.y)
					var out := Vector3(sin(turn) * FLAT.y, 0.12, cos(turn)).normalized()
					var facing := Basis.looking_at(-out, Vector3.UP)
					for disc: Array in [[0.034, 0.004, lining], [0.024, 0.008, "#1f8a86 r0.25"], [0.012, 0.012, "#101c4a r0.2"]]:
						made.append([Shapes.lathe(PackedVector2Array([Vector2(disc[0], 0), Vector2(0, disc[1])]), Blocks.material(disc[2]), 10, Vector2(1, 1.25)), Transform3D(facing * Basis(Vector3.RIGHT, PI / 2.0), at + out * 0.006)])
			made.append(HotelParts.tube([Vector3(-0.1, -0.19, 0.09), Vector3(-0.09, -0.09, 0.0), Vector3(0, -0.05, -0.06), Vector3(0.09, -0.09, 0.0), Vector3(0.1, -0.19, 0.09)], 0.022, lining))
		"boa":
			for side: float in [-1.0, 1.0]:
				for i: int in 26:
					var t := i / 25.0
					var at := Vector3(side * (0.05 + 0.09 * minf(t * 5.0, 1.0) + 0.02 * sin(t * 9.0 + side)), -0.11 - maxf(t - 0.1, 0.0) * 1.05, 0.03 + 0.02 * cos(t * 11.0))
					var twist := Basis.from_euler(Vector3(i * 1.7, i * 0.9, i * 2.3))
					for k: int in 3:
						made.append([Shapes.sphere(Vector3(0.022, 0.13, 0.05), Blocks.material(cloth if (i + k) % 3 > 0 else lining), 4), Transform3D(twist * Basis.from_euler(Vector3(k * 1.05, 0, 0)), at)])
		"diver":
			made = drape([Vector2(0.13, -0.78), Vector2(0.2, -0.68), Vector2(0.205, -0.45), Vector2(0.21, -0.25), Vector2(0.14, -0.16)] as Array[Vector2], 6, 0.04, cloth) + _sleeves(cloth, 1.05, 0.058, "#2a2622 r0.8")
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.tube([Vector3(side * 0.09, -0.68, 0), Vector3(side * 0.115, -0.9, 0.01), Vector3(side * 0.12, -1.16, 0.0)], 0.084, cloth))
				made.append(HotelParts.box(0.12, 0.09, 0.26, side * 0.12, -1.27, 0.05, "#4a3a28 r0.7", 0.03))
				made.append(HotelParts.box(0.125, 0.025, 0.27, side * 0.12, -1.29, 0.05, "#7a7a78 r0.5 m0.8", 0.008))
			made.append(HotelParts.lathe([Vector2(0.215, -0.285), Vector2(0.2, -0.23), Vector2(0.135, -0.17), Vector2(0.125, -0.12), Vector2(0.105, -0.12)], 0, 0, 0, lining, Vector2(1, 0.62)))
			for i: int in 8:
				var turn := i * TAU / 8.0 + 0.2
				made.append(_button(sin(turn) * 0.2, -0.25, cos(turn) * 0.125, BRASS, 0.026))
			made.append(HotelParts.box(0.12, 0.13, 0.03, 0, -0.52, 0.095, "#6a6c70 r0.5 m0.8", 0.01))
		"sailor":
			made = drape([Vector2(0.19, -0.78), Vector2(0.165, -0.5), Vector2(0.16, -0.3), Vector2(0.16, -0.21), Vector2(0.12, -0.155), Vector2(0.06, -0.12)] as Array[Vector2], 6, 0.05, cloth)
			for side: float in [-1.0, 1.0]:
				made.append(HotelParts.tube([Vector3(side * 0.1, -0.165, 0), Vector3(side * 0.17, -0.23, 0), Vector3(side * 0.2, -0.38, 0.01), Vector3(side * 0.195, -0.52, 0.03)], 0.042, cloth))
				made.append(HotelParts.tube([Vector3(side * 0.196, -0.485, 0.026), Vector3(side * 0.195, -0.525, 0.03)], 0.047, lining))
				made.append([Shapes.prism(PackedVector2Array([Vector2(side * 0.004, -0.36), Vector2(side * 0.13, -0.24), Vector2(side * 0.13, -0.16), Vector2(side * 0.05, -0.12)]), 0.012, Blocks.material(lining)), Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, 0, 0.082))])
				for i: int in 4:
					made.append(_button(side * 0.045, -0.43 - i * 0.075, 0.088, BRASS, 0.018))
			made.append([Shapes.sphere(Vector3(0.05, 0.05, 0.03), Blocks.material("#a02a30 r0.8"), 8), Transform3D(Basis.IDENTITY, Vector3(0, -0.37, 0.098))])
		"shawl":
			made = drape([Vector2(0.24, -0.86), Vector2(0.27, -0.62), Vector2(0.255, -0.4), Vector2(0.215, -0.24), Vector2(0.14, -0.155), Vector2(0.075, -0.115)] as Array[Vector2], 8, 0.07, cloth, cloth, 0.28)
			for i: int in 30:
				var turn := (i + 0.5) * TAU / 30.0
				made.append(_thread(Vector3(sin(turn) * 0.243, -0.85, cos(turn) * 0.112), 0.1, 0.003, cloth))
			for i: int in 11: # A darn for every winter.
				var turn := (i * 0.618 - floorf(i * 0.618) - 0.5) * 2.3
				var y := -0.3 - i * 0.05
				var reach := lerpf(0.235, 0.268, minf(i / 7.0, 1.0))
				var facing := Basis.looking_at(-Vector3(sin(turn) * FLAT.y, 0, cos(turn)).normalized(), Vector3.UP)
				var patch := HotelParts.box(0.045, 0.045, 0.014, 0, -0.022, 0, PATCHES[i % PATCHES.size()])
				made.append([patch[0], Transform3D(facing.rotated(Vector3.UP, 0.0) * Basis(Vector3.BACK, i * 0.7), Vector3(sin(turn) * reach, y, cos(turn) * reach * FLAT.y))])
		"robe":
			made = drape(_body(-1.12, 0.235, 0.19), 7, 0.05, cloth) + _sleeves(cloth, 0.95, 0.058, lining) + _lapels(lining, -0.6, 0.075)
			for i: int in 14:
				var turn := (i - 6.5) * TAU / 14.0
				made.append(HotelParts.tube([Vector3(sin(turn) * 0.206, -0.25, cos(turn) * 0.097), Vector3(sin(turn) * 0.206, -0.36, cos(turn) * 0.097), Vector3(sin(turn) * 0.198, -0.6, cos(turn) * 0.094), Vector3(sin(turn) * 0.24, -0.86, cos(turn) * 0.113), Vector3(sin(turn) * 0.246, -1.11, cos(turn) * 0.116)], 0.007, lining))
			made.append(HotelParts.tube([Vector3(-0.2, -0.6, 0.02), Vector3(-0.09, -0.61, 0.1), Vector3(0.03, -0.62, 0.106), Vector3(0.2, -0.6, 0.02)], 0.012, "#a03a30 r0.9"))
			made.append(HotelParts.tube([Vector3(0.03, -0.62, 0.108), Vector3(0.05, -0.75, 0.12), Vector3(0.045, -0.92, 0.125)], 0.01, "#a03a30 r0.9"))
		"oilskin":
			made = drape(_body(-1.16, 0.26, 0.225), 5, 0.03, cloth) + _sleeves(cloth, 1.0, 0.06, lining)
			made.append(HotelParts.tube([Vector3(-0.09, -0.17, 0.07), Vector3(-0.1, -0.09, -0.03), Vector3(0, -0.07, -0.08), Vector3(0.1, -0.09, -0.03), Vector3(0.09, -0.17, 0.07)], 0.03, cloth))
			made.append(HotelParts.box(0.055, 0.9, 0.012, 0.03, -1.12, 0.108, lining, 0.004))
			for i: int in 5:
				made.append(_button(0.03, -0.3 - i * 0.15, 0.121, "#2a2622 r0.4", 0.026))
			for i: int in 12: # Drops that never fall.
				var turn := (i - 5.5) * 0.24
				made.append(_button(sin(turn) * 0.262, -1.165 - 0.008 * (i % 3), cos(turn) * 0.122, "#cfe4ec r0.04", 0.012))
		_:
			made = drape(_body(-1.14, 0.25, 0.18), 8, 0.06, cloth) + _sleeves(cloth, 1.0, 0.05, lining) + _lapels(lining, -0.5, 0.11)
			for i: int in 4:
				made.append(_button(0.012, -0.55 - i * 0.1, 0.1, BRASS, 0.02))
			made.append(HotelParts.tube([Vector3(0.262, -0.78, 0.05), Vector3(0.268, -0.9, 0.055), Vector3(0.262, -1.0, 0.05)], 0.02, "#efe6d6 r0.8"))
	return made
