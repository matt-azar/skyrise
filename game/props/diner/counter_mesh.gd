class_name DinerCounterMesh
extends BowlingAssembly
## The shapes that food is made of, drawn as one mesh: skins with bumps in them,
## swirls of cream, scoops, slices and crusts. Everything else comes from BowlingAssembly.


## A smooth skin over a grid. `shape` gives a point for (u, v), both from 0 to 1, and `tint` a color.
## Set `flip` if the skin is seen from inside.
func skin(across: int, along: int, shape: Callable, tint: Callable, finish := "r0.5", where := Transform3D.IDENTITY, flip := false) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var wide := across + 1
	for j: int in along + 1:
		for i: int in wide:
			points.append(shape.call(float(i) / across, float(j) / along))
			colors.append(tint.call(float(i) / across, float(j) / along))
	normals.resize(points.size())
	for j: int in along:
		for i: int in across:
			var a := j * wide + i
			var around := PackedInt32Array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide] if flip else [a, a + wide, a + 1, a + 1, a + wide, a + wide + 1])
			for k: int in [0, 3]:
				var face := (points[around[k + 2]] - points[around[k]]).cross(points[around[k + 1]] - points[around[k]])
				if face.length_squared() < 1e-16:
					continue
				for corner: int in 3:
					indices.append(around[k + corner])
					normals[around[k + corner]] += face
	if points[0].distance_to(points[across]) < 0.00001: # It closes on itself, so the seam is smooth too.
		for j: int in along + 1:
			var both := normals[j * wide] + normals[j * wide + across]
			normals[j * wide] = both
			normals[j * wide + across] = both
	for i: int in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-20 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	_tool(_paint("#ffffff " + finish)).append_from(LooseMesh.of(arrays), 0, where)


## A lathe of several paints: each entry is [radius, height, color].
func turned(outline: Array[Array], at: Vector3, finish := "r0.3", sides := 24, turn := Vector3.ZERO) -> void:
	for i: int in outline.size() - 1:
		var from: Array = outline[i]
		var to: Array = outline[i + 1]
		lathe([Vector2(from[0], from[1]), Vector2(to[0], to[1])], at, "%s %s" % [to[2], finish], turn, sides)


## A swirl of cream from a star nozzle. The origin is under its middle.
func swirl(radius: float, tall: float, at: Vector3, color := Color("fff8ea"), shine := "r0.55") -> void:
	skin(24 if radius > 0.02 else 18, 8 if radius > 0.02 else 5, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var ridge := 1.0 + 0.17 * cos(angle * 6.0 + v * 9.0)
		var step := 1.0 + 0.1 * sin(v * 19.0)
		var out := radius * pow(1.0 - v, 0.72) * ridge * step
		return Vector3(sin(angle) * out + sin(v * 5.0) * radius * 0.1 * v, tall * v, cos(angle) * out),
		func(u: float, v: float) -> Color: return color.darkened(0.07 * (1.0 - cos(u * TAU * 6.0 + v * 9.0)) * 0.5 + 0.05 * (1.0 - v)),
		shine, Transform3D(Basis.IDENTITY, at))


## A ball of ice cream with a torn skirt where the dipper let go. The origin is under it.
func scoop(radius: float, at: Vector3, color: Color, seed_: int = 0, chips := Color.TRANSPARENT) -> void:
	skin(18, 9, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var up := lerpf(-0.75, 1.0, v)
		var out := sqrt(maxf(1.0 - up * up, 0.0))
		var rough := 1.0 + 0.035 * sin(angle * 5.0 + seed_ * 2.0 + v * 11.0) * sin(v * PI) + 0.02 * sin(angle * 11.0 + v * 23.0) * sin(v * PI)
		if v < 0.22:
			rough += 0.17 * (0.22 - v) / 0.22 * (0.6 + 0.4 * sin(angle * 7.0 + seed_)) + (0.1 if v > 0.08 else 0.0)
		return Vector3(sin(angle) * out * rough * radius, (up + 0.75) * radius * lerpf(1.0, rough, 0.5), cos(angle) * out * rough * radius),
		func(u: float, v: float) -> Color:
			var speck := sin(u * 91.7 + seed_) * sin(v * 57.3 + u * 13.0)
			if chips.a > 0.0 and speck > 0.72:
				return chips
			return color.lightened(0.12 * v).darkened(0.1 * maxf(0.3 - v, 0.0) / 0.3 + 0.05 * absf(speck)),
		"r0.7", Transform3D(Basis.IDENTITY, at))


## Sauce that has run down over a scoop from the top.
func sauce(radius: float, at: Vector3, color: Color, seed_: int = 0) -> void:
	skin(20, 4, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var reach := 0.95 + 0.42 * sin(angle * 3.0 + seed_) * sin(angle * 4.0 + seed_ * 1.7) + 0.12 * sin(angle * 9.0)
		var down := (1.0 - v) * reach
		var out := radius * (1.05 + 0.03 * (1.0 - v)) if v > 0.01 else radius * 0.98
		return Vector3(sin(angle) * sin(down) * out, radius * 0.75 + cos(down) * out, cos(angle) * sin(down) * out),
		func(_u: float, v: float) -> Color: return color.lightened(0.05 * v), "r0.16", Transform3D(Basis.IDENTITY, at))


func cherry(at: Vector3, size := 0.0095, stem := true) -> void:
	ball(Vector3(size * 2.0, size * 1.85, size * 2.0), at, "#b30d1c r0.12", Vector3.ZERO, 12)
	if stem:
		tube([at + Vector3(0, size * 0.8, 0), at + Vector3(size * 0.4, size * 2.4, size * 0.2), at + Vector3(size * 1.6, size * 4.0, size * 0.2)], 0.0007, "#8c1420 r0.5", 4)


## A paper straw with a red stripe wound around it, from one point to another.
func straw(from: Vector3, to: Vector3, color := Color("c4202b"), rings := 26) -> void:
	var long := from.distance_to(to)
	var way := (to - from) / long
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.FORWARD).normalized()
	var turned_to := Transform3D(Basis(side, way, side.cross(way)), from)
	skin(8 if rings > 20 else 6, rings, func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU) * 0.0034, v * long, cos(u * TAU) * 0.0034),
		func(u: float, v: float) -> Color: return color if fposmod(u + v * long / 0.028, 1.0) < 0.4 else Color("fbf6ea"),
		"r0.7", turned_to)
	cylinder(0.0026, 0.0004, to, "#3a2a28 r0.9", _angles(turned_to.basis), 8)


## A ring of dough, or what is left of it: `share` from 0 to 1.
func dough(radius: float, thick: float, share: float, at: Vector3, bottom: Color, top: Color, seed_ := 0) -> void:
	var whole := share > 0.99
	var steps := maxi(roundi(26 * share), 5)
	var outline := func(u: float, v: float) -> Vector3:
		var angle := u * TAU * share + 0.6
		var around := v * TAU
		var fat := thick * (1.0 + 0.04 * sin(angle * 4.0 + seed_))
		return Vector3(sin(angle) * (radius + cos(around) * fat), thick * 0.82 + sin(around) * fat * 0.82, cos(angle) * (radius + cos(around) * fat))
	skin(steps, 12, outline, func(u: float, v: float) -> Color:
		var high := sin(v * TAU)
		if high > 0.12 + 0.13 * sin(u * 23.0 * share + seed_):
			return top
		return bottom.lightened(0.32) if absf(high + 0.12) < 0.22 else bottom, "r0.42", Transform3D(Basis.IDENTITY, at))
	if not whole:
		for end: float in [0.0, 1.0]: # The crumb, where it was bitten.
			skin(12, 2, func(u: float, v: float) -> Vector3:
				var angle := end * TAU * share + 0.6
				var on: Vector3 = outline.call(end, u)
				var middle := Vector3(sin(angle) * radius, thick * 0.82, cos(angle) * radius)
				var dent := Vector3(cos(angle), 0, -sin(angle)) * (0.35 if end == 0.0 else -0.35) * thick * (1.0 - v * v)
				return middle.lerp(on, v) + dent,
				func(_u: float, _v: float) -> Color: return Color("efcf93"), "r0.95", Transform3D(Basis.IDENTITY, at), end == 0.0)


static func _angles(basis: Basis) -> Vector3:
	return basis.get_euler() * 180.0 / PI


const LABELS := "res://art/textures/diner_counter/labels.png"
## Where each label lies on that sheet, in pixels. tools/diner/counter_art.py draws them.
const SHEET: Dictionary[String, Rect2] = {
	"ketchup": Rect2(0, 0, 256, 256), "mustard": Rect2(256, 0, 256, 256), "napkins": Rect2(512, 0, 512, 256), "check": Rect2(0, 256, 384, 640), "paid": Rect2(384, 256, 384, 256),
	"mints": Rect2(768, 256, 256, 256), "gum": Rect2(384, 512, 384, 256), "cream": Rect2(384, 768, 256, 128), "matches": Rect2(640, 768, 128, 128),
}

static var _label_paint: StandardMaterial3D


## A printed label, its middle at `at` and facing +Z. With `bend` it goes around a bottle of that radius.
func label(id: String, size: Vector2, at: Vector3, turn := Vector3.ZERO, bend := 0.0) -> void:
	if _label_paint == null:
		_label_paint = StandardMaterial3D.new()
		_label_paint.albedo_texture = load(LABELS) as Texture2D
		_label_paint.roughness = 0.6
	var on := Rect2(SHEET[id].position / 1024.0, SHEET[id].size / 1024.0)
	var steps := 8 if bend > 0.0 else 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in steps + 1:
		var u := float(i) / steps
		var along := (u - 0.5) * size.x
		var angle := along / bend if bend > 0.0 else 0.0
		for v: int in 2:
			var y := (0.5 - v) * size.y
			points.append(Vector3(sin(angle) * bend, y, (cos(angle) - 1.0) * bend) if bend > 0.0 else Vector3(along, y, 0))
			normals.append(Vector3(sin(angle), 0, cos(angle)))
			places.append(on.position + Vector2(u, v) * on.size)
		if i > 0:
			var a := i * 2 - 2
			indices.append_array(PackedInt32Array([a, a + 2, a + 1, a + 2, a + 3, a + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = indices
	_tool(_label_paint).append_from(LooseMesh.of(arrays), 0, Transform3D(Basis.from_euler(turn * PI / 180.0), at))


## Makes a mesh once and shares it. `build` gets the DinerCounterMesh to fill.
static func once(id: String, build: Callable) -> Mesh:
	return BarMesh.shared("diner " + id, func() -> Mesh:
		var made := DinerCounterMesh.new()
		build.call(made)
		return made.build())


## Something small for the hands, made of one shared mesh.
static func item(id: StringName, title: String, size: Vector3, mesh: Mesh) -> Held:
	var held := Held.new(id, title, size)
	Blocks.add_mesh(held, "Look", mesh, Vector3.ZERO)
	return held
