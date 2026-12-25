class_name RomeStreetLoaf
## A round loaf, cut in eight, in every color from dough to charcoal. It is a scan of a real one,
## sliced here so that it can be torn apart.

const WEDGES := 8
const FIND := "loaf_round"
const HIGH := 0.128 # How high the scan stands.

static var _sliced: Array[ArrayMesh] = []


## What the scan's own colors are multiplied by. A loaf half way is as it was baked.
static func color(baked: float) -> Color:
	var shades: Array[Color] = [Color(1.5, 1.6, 1.75), Color(1.25, 1.28, 1.25), Color(1, 1, 1), Color(0.55, 0.42, 0.33), Color(0.15, 0.12, 0.11)]
	var at := clampf(baked, 0.0, 1.0) * (shades.size() - 1)
	return shades[floori(at)].lerp(shades[mini(floori(at) + 1, shades.size() - 1)], at - floorf(at))


## `cuts` is how many of its four cuts have been made. A wedge is a child named "Wedge0" and so on.
static func build(baked: float, cuts: int, tall := 0.09) -> Node3D:
	var node := Node3D.new()
	node.scale.y = tall / HIGH
	var crust := (RomeFinds.mesh(FIND).surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	crust.resource_name = "loaf"
	var crumb := StandardMaterial3D.new()
	crumb.resource_name = "crumb"
	crumb.roughness = 0.95
	node.set_meta(&"paints", [crust, crumb])
	tint(node, baked)
	var pieces := sliced()
	for i: int in WEDGES:
		var wedge := MeshInstance3D.new()
		wedge.name = "Wedge%d" % i
		wedge.mesh = pieces[i]
		wedge.set_surface_override_material(0, crust)
		if wedge.mesh.get_surface_count() > 1:
			wedge.set_surface_override_material(1, crumb)
		# Each cut leaves a gap.
		var gaps := int(i % 4 < cuts) + int((i + 1) % 4 < cuts)
		wedge.position = Vector3.RIGHT.rotated(Vector3.UP, -TAU * (i + 0.5) / WEDGES) * 0.004 * gaps
		node.add_child(wedge)
	return node


static func tint(loaf: Node3D, baked: float) -> void:
	var paints: Array = loaf.get_meta(&"paints")
	(paints[0] as StandardMaterial3D).albedo_color = color(baked)
	(paints[1] as StandardMaterial3D).albedo_color = Color("e2cda0").lerp(Color("2a1c14"), smoothstep(0.65, 1.0, baked))


## The eight pieces: the crust, and the crumb where it was cut. Made once.
static func sliced() -> Array[ArrayMesh]:
	if _sliced.is_empty():
		var arrays := Shapes.arrays_of(RomeFinds.mesh(FIND))
		for i: int in WEDGES:
			_sliced.append(_slice(arrays, TAU * i / WEDGES, TAU * (i + 1) / WEDGES))
	return _sliced


## The part of a mesh between two directions from its middle, closed where it was cut.
static func _slice(arrays: Array, from: float, to: float) -> ArrayMesh:
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	var corners := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var inward: Array[Vector3] = [Vector3(-sin(from), 0, cos(from)), Vector3(sin(to), 0, -cos(to))]
	var crust := SurfaceTool.new()
	crust.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crumb := SurfaceTool.new()
	crumb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := Vector3(0, HIGH * 0.4, 0)
	var closed := false
	for t: int in range(0, corners.size(), 3):
		var spots := PackedVector3Array([points[corners[t]], points[corners[t + 1]], points[corners[t + 2]]])
		var away := false
		var whole := true
		for side: Vector3 in inward:
			var kept := int(side.dot(spots[0]) >= 0.0) + int(side.dot(spots[1]) >= 0.0) + int(side.dot(spots[2]) >= 0.0)
			away = away or kept == 0
			whole = whole and kept == 3
		if away:
			continue
		var ways := PackedVector3Array([normals[corners[t]], normals[corners[t + 1]], normals[corners[t + 2]]])
		var places := PackedVector2Array([uvs[corners[t]], uvs[corners[t + 1]], uvs[corners[t + 2]]])
		if not whole:
			for side: Vector3 in inward:
				var new_spots := PackedVector3Array()
				var new_ways := PackedVector3Array()
				var new_places := PackedVector2Array()
				for i: int in spots.size():
					var j := (i + 1) % spots.size()
					var a := side.dot(spots[i])
					var b := side.dot(spots[j])
					if a >= 0.0:
						new_spots.append(spots[i])
						new_ways.append(ways[i])
						new_places.append(places[i])
					if (a >= 0.0) != (b >= 0.0):
						var part := a / (a - b)
						new_spots.append(spots[i].lerp(spots[j], part))
						new_ways.append(ways[i].lerp(ways[j], part).normalized())
						new_places.append(places[i].lerp(places[j], part))
				spots = new_spots
				ways = new_ways
				places = new_places
		for i: int in range(1, spots.size() - 1):
			for corner: int in [0, i, i + 1]:
				crust.set_normal(ways[corner])
				crust.set_uv(places[corner])
				crust.add_vertex(spots[corner])
		if whole:
			continue
		for side: Vector3 in inward: # Edges that lie in a cut are the outline of its crumb.
			for i: int in spots.size():
				var a := spots[i]
				var b := spots[(i + 1) % spots.size()]
				if absf(side.dot(a)) > 0.00001 or absf(side.dot(b)) > 0.00001:
					continue
				if (b - a).cross(core - a).dot(side) < 0.0: # Godot draws clockwise faces.
					var swap := a
					a = b
					b = swap
				for spot: Vector3 in [a, b, core]:
					crumb.set_normal(-side)
					crumb.add_vertex(spot)
				closed = true
	var mesh := ArrayMesh.new()
	crust.index()
	crust.commit(mesh)
	if closed:
		crumb.commit(mesh)
	return mesh


## A loaf to carry and eat, a wedge at a time.
static func held(baked: float) -> Held:
	var loaf := build(baked, 4)
	var lines: Array = ["Good bread.", "Good bread."]
	var title := "Loaf of bread"
	if baked < 0.35:
		title = "Pale loaf"
		lines = ["It is still dough in the middle.", "It is still dough in the middle."]
	elif baked > 0.8:
		title = "Burnt loaf"
		lines = ["It tastes of charcoal.", "It tastes of charcoal."]
	var item := RomeStreet.food(&"rome_loaf", title, "Tear off a piece", WEDGES, Vector3(0.22, 0.08, 0.22), func(left: float) -> void:
		for i: int in WEDGES:
			loaf.get_child(i).set(&"visible", i < roundi(left * WEDGES)), lines, "rome_street_crust")
	item.add_child(loaf)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(0.17, -0.26, -0.46))
	item.data["baked"] = baked
	return item
