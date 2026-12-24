class_name DinerGrillFood
## Draws dishes on their plates, from a DinerDish's `data`: see `draw`. Everything the grill
## and the fryer make, at its real size, from raw to eaten.
##
## `data` may have "layers", what a stack is made of from the bottom up, each
## {"kind": "patty", "top": 1.0, "bottom": 1.1}. For something fried it may have "done" and
## "salt". Without them a dish looks as the menu says and as good as its "quality".
## Done runs from 0, raw, over 1, just right, to 3, charcoal.

const PLATE := 0.1 ## The plate's radius.
const PATTY := 0.052
const FIT := 0.055 ## A bun's radius.
## How much height each kind adds to a stack.
const HIGH: Dictionary[String, float] = {
	"bun_bottom": 0.017, "patty": 0.0125, "cheese": 0.0028, "lettuce": 0.005, "tomato": 0.0065, "onion": 0.0045, "onions": 0.007, "pickle": 0.0032,
	"ketchup": 0.0014, "mustard": 0.0014, "mayo": 0.0016, "bun_top": 0.032, "bread": 0.0125, "egg": 0.006, "pancake": 0.0105, "butter": 0.01, "roll": 0.012, "frank": 0.025,
}
const SAUCE: Dictionary[String, String] = {"ketchup": "a81408", "mustard": "e0a310", "mayo": "efe6c8"}
const CRUST := Color("a86c30")
const MOST_KEPT := 90

static var _kept: Dictionary[String, ArrayMesh] = {}


## The origin is on the table under the middle of the plate. `data` has "item", "quality"
## (0 to 1), "bites" (0 to DinerDish.BITES) and "eaten".
static func draw(root: Node3D, data: Dictionary) -> void:
	var node := MeshInstance3D.new()
	node.name = "Dish"
	node.mesh = dish(data)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.set_instance_shader_parameter(&"done", Vector2(-1, -1))
	root.add_child(node)


## The layers of a dish: those it was built from, or what the menu says.
static func layers_of(data: Dictionary) -> Array:
	if data.has("layers") and not (data.layers as Array).is_empty():
		return data.layers
	var made: Array = []
	var quality := float(data.get("quality", 1.0))
	var done := 1.0 if quality > 0.6 else 1.0 + (0.6 - quality) * 2.6
	for kind: String in Diner.item(String(data.get("item", ""))).get("steps", []):
		made.append({"kind": kind, "top": done, "bottom": done})
	return made


static func dish(data: Dictionary) -> ArrayMesh:
	var item := String(data.get("item", ""))
	var layers := layers_of(data)
	var bites := DinerDish.BITES if data.get("eaten", false) else int(data.get("bites", 0))
	var key := "%s %d" % [item, bites]
	for layer: Dictionary in layers:
		key += " %s %.1f %.1f" % [layer.kind, float(layer.get("top", 1.0)), float(layer.get("bottom", 1.0))]
	if layers.is_empty():
		key += " %.1f %s" % [float(data.get("done", 1.0)), data.get("salt", false)]
	if _kept.has(key):
		return _kept[key]
	var mesh := DinerGrillMesh.new()
	if layers.is_empty():
		_basket(mesh, item, float(data.get("done", 1.0)), bool(data.get("salt", false)), bites)
	else:
		_plate(mesh)
		if bites < DinerDish.BITES:
			stack(mesh, layers, bites, 0.0075)
			if bites == 0 and String(layers[0].kind) == "bun_bottom" and String(layers[-1].kind) == "bun_top":
				_garnish(mesh)
		else:
			_crumbs(mesh, layers)
	return _keep(key, mesh)


static func _keep(key: String, mesh: DinerGrillMesh) -> ArrayMesh:
	if _kept.size() > MOST_KEPT:
		_kept.clear()
	var made := mesh.build()
	_kept[key] = made
	return made


## An empty clean plate.
static func plate_mesh() -> ArrayMesh:
	if _kept.has("plate"):
		return _kept["plate"]
	var mesh := DinerGrillMesh.new()
	_plate(mesh)
	return _keep("plate", mesh)


## One thing by itself, for the griddle and the bins. Its sides keep apart, so that
## the instance's `done` colors them. `melt` is for cheese, `flat` for a pressed patty.
static func piece(kind: String, melt := 0.0, flat := 0.0) -> ArrayMesh:
	var key := "piece %s %.1f %.1f" % [kind, melt, flat]
	if _kept.has(key):
		return _kept[key]
	var mesh := DinerGrillMesh.new()
	mesh.top = -1.0
	mesh.bottom = -1.0
	add(mesh, kind, melt, 0.0, flat)
	return _keep(key, mesh)


static func height_of(kind: String) -> float:
	return HIGH.get(kind, 0.01)


## Stacks layers on each other from `y` up, bitten or not.
static func stack(mesh: DinerGrillMesh, layers: Array, bites := 0, y := 0.0) -> void:
	var first := String(layers[0].kind)
	var is_long := first == "roll"
	var reach := 0.085 if is_long else 0.066 if first == "pancake" else 0.058
	# Long food is eaten from its end.
	var turned := Basis(Vector3.UP, -PI / 2.0) if is_long else Basis.IDENTITY
	mesh.bites = _bitten(reach, bites, is_long)
	var is_toast := first == "bread"
	var eggs := 0
	for i: int in layers.size():
		var layer: Dictionary = layers[i]
		var kind := String(layer.kind)
		mesh.top = float(layer.get("top", 1.0))
		mesh.bottom = float(layer.get("bottom", 1.0))
		var lean := Vector3(sin(i * 2.7 + 0.5), 0, cos(i * 1.9)) * (0.0 if is_long or i == 0 else 0.0035)
		var spin := Basis(Vector3.UP, i * 1.13 if kind not in ["bread", "cheese"] else 0.12 * sin(i * 3.0) + (0.7 if kind == "cheese" and not is_toast else 0.0))
		if is_long:
			spin = Basis.IDENTITY
		if kind == "egg" and is_toast:
			lean = Vector3(0.022 if eggs % 2 == 0 else -0.024, eggs * 0.002, 0.012 if eggs % 2 == 0 else -0.012)
			eggs += 1
		if kind == "bread" and i == 0 and layers.size() > 1 and String(layers[1].kind) == "egg": # Two slices side by side, as a raft
			for side: float in [-1.0, 1.0]:
				mesh.at = Transform3D(Basis(Vector3.UP, side * 0.2).scaled(Vector3.ONE * 0.86), Vector3(side * 0.037, y + (0.001 if side > 0 else 0.0), 0))
				add(mesh, "bread", 0.0, bites)
			y += height_of("bread") * 0.86
			continue
		if is_toast and kind != "egg" and layers.size() > 2 and "cheese" in layers.map(func(l: Dictionary) -> String: return l.kind):
			# A sandwich, cut across and pulled apart.
			for side: float in [-1.0, 1.0]:
				mesh.at = Transform3D(Basis(Vector3.UP, PI / 4.0 + (0.0 if side > 0 else PI) + side * 0.1), Vector3(side * 0.009, y, side * 0.002))
				_half(mesh, kind)
			y += height_of(kind) * (0.92 if kind == "bread" else 1.0)
			continue
		mesh.at = Transform3D(turned * spin, Vector3(lean.x, y + lean.y, lean.z))
		if is_long and SAUCE.has(kind):
			_squiggle(mesh, kind)
		else:
			add(mesh, kind, 1.0, bites)
		if not (kind == "egg" and is_toast and eggs == 1):
			y += height_of(kind)
	mesh.at = Transform3D.IDENTITY


static func _bitten(reach: float, bites: int, is_long: bool) -> Array[Vector3]:
	var made: Array[Vector3] = []
	if bites <= 0:
		return made
	if is_long: # The end toward the eater, further each time.
		made.append(Vector3(0.0, reach + 0.012 - 0.035 * bites, 0.03))
		made.append(Vector3(0.016, reach + 0.02 - 0.035 * bites, 0.034))
		made.append(Vector3(0.0, reach * 3.0 + 0.01 - 0.035 * bites, reach * 2.0))
		return made
	if bites == 1:
		made.append(Vector3(0.008, reach * 1.05, reach * 0.62))
	elif bites == 2:
		made.append(Vector3(-reach * 0.55, reach * 0.95, reach * 0.62))
		made.append(Vector3(reach * 0.4, reach * 0.8, reach * 0.68))
	else:
		for x: float in [-0.75, -0.05, 0.7]:
			made.append(Vector3(x * reach, reach * 0.36, reach * 0.52))
		made.append(Vector3(0, reach * 4.3, reach * 4.0)) # Everything in front of them
	return made


## Draws one kind at the mesh's place, standing on its origin.
static func add(mesh: DinerGrillMesh, kind: String, melt := 1.0, bites := 0, flat := 0.0) -> void:
	mesh.inside_kind = DinerGrillMesh.Kind.CRUMB
	mesh.inside = Color("ecd9ac")
	match kind:
		"bun_bottom": _heel(mesh)
		"bun_top": _crown(mesh, bites)
		"patty": _patty(mesh, flat)
		"cheese": _cheese(mesh, melt)
		"lettuce": _lettuce(mesh)
		"tomato": _tomato(mesh)
		"onion": _onion_rings_raw(mesh)
		"onions": _onions(mesh)
		"pickle": _pickles(mesh)
		"ketchup", "mustard", "mayo": _sauce(mesh, kind)
		"bread": _bread(mesh)
		"egg": _egg(mesh)
		"pancake": _pancake(mesh)
		"butter": _butter(mesh)
		"roll": _roll(mesh)
		"frank": _frank(mesh)
		"fries": _heap(mesh, 46, 0.0, 0.0)
		"rings": _rings(mesh, 6, 0.0)


# --- Bread


static func _heel(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	var rim := Color("a8621f")
	mesh.turn(DinerGrillMesh.round_shape(24, 0.012, 1.0), [
		[0.0, 0.0, CRUST, 0.5, K.PAINT, 0.2, 0.0], [FIT * 0.6, 0.0, rim, 0.5, K.PAINT, 0.2, 0.0], [FIT * 0.93, 0.0015, rim, 0.45, K.PAINT, 0.25, 0.0],
		[FIT, 0.007, CRUST, 0.4, K.PAINT, 0.25, 0.0], [FIT * 0.985, 0.013, Color("d9a45c"), 0.5, K.PAINT, 0.2, 0.0], [FIT * 0.955, 0.0165, Color("e2bd80"), 0.6, K.PAINT, 0.2, 1.0],
		[FIT * 0.94, 0.017, Color.WHITE, 0.85, K.CRUMB, 0.0, 1.0], [FIT * 0.55, 0.0172, Color.WHITE, 0.85, K.CRUMB, 0.0, 1.0], [0.0, 0.0172, Color.WHITE, 0.85, K.CRUMB, 0.0, 1.0]])


static func _crown(mesh: DinerGrillMesh, bites: int) -> void:
	const K := DinerGrillMesh.Kind
	var rows: Array = [[0.0, 0.0, Color.WHITE, 0.85, K.CRUMB, 0.0, 0.0], [FIT * 0.6, 0.0, Color.WHITE, 0.85, K.CRUMB, 0.0, 0.0], [FIT * 0.95, 0.0004, Color.WHITE, 0.85, K.CRUMB, 0.0, 0.0],
		[FIT * 0.97, 0.001, Color("e2bd80"), 0.55, K.PAINT, 0.2, 1.0]]
	for i: int in 7: # A dome that is steep at its side
		var a := PI / 2.0 * i / 6.0
		var color := Color("c89454").lerp(Color("a4642a"), minf(i / 2.0, 1.0)).lerp(Color("86491d"), maxf(i - 3.0, 0.0) / 3.0)
		rows.append([FIT * 1.03 * pow(cos(a), 0.75) if i < 6 else 0.0, 0.007 + 0.028 * pow(sin(a), 0.9), color, 0.42, K.PAINT, 0.18, 1.0])
	mesh.turn(DinerGrillMesh.round_shape(24, 0.012, 2.0), rows)
	if bites >= 3:
		return
	mesh.inside = Color("ecd9ac")
	for i: int in 34: # Sesame, each a flat grain
		var out := sqrt((i + 0.6) / 34.0) * 0.8
		var way := i * 2.39996
		var spot := Vector3(sin(way) * out, 0, cos(way) * out) * FIT * 1.03
		var a := acos(pow(out, 1.0 / 0.75))
		var y := 0.007 + 0.028 * pow(sin(a), 0.9)
		var here := mesh.at * Vector3(spot.x, y, spot.z)
		var is_eaten := false
		for bite: Vector3 in mesh.bites:
			var across := here.x - bite.x
			if absf(across) < bite.z and here.z > bite.y - sqrt(bite.z * bite.z - across * across) - 0.002:
				is_eaten = true
		if is_eaten:
			continue
		var was := mesh.at
		var normal := Vector3(spot.x * 0.8, FIT * 0.62 * (1.2 - out * 0.7), spot.z * 0.8).normalized()
		var side := normal.cross(Vector3(cos(i * 4.1), 0, sin(i * 4.1))).normalized()
		mesh.at = was * Transform3D(Basis(side, normal, side.cross(normal)), Vector3(spot.x, y, spot.z))
		mesh.turn(PackedVector2Array([Vector2(0, 1.5), Vector2(0.9, 0.1), Vector2(0, -1.1), Vector2(-0.9, 0.1)]),
				[[0.00165, -0.0004, Color("e8cf98"), 0.45, K.PAINT, 0.0, 1.0], [0.0, 0.0009, Color("f4e3b8"), 0.45, K.PAINT, 0.0, 1.0]])
		mesh.at = was


static func _loaf() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 1.0), Vector2(0.45, 1.0), Vector2(0.8, 0.98), Vector2(0.93, 0.86), Vector2(0.93, 0.45), Vector2(0.92, 0.0), Vector2(0.92, -0.3), Vector2(1.02, -0.52), Vector2(1.0, -0.78),
		Vector2(0.78, -0.96), Vector2(0.4, -1.04), Vector2(0, -1.06), Vector2(-0.4, -1.04), Vector2(-0.78, -0.96), Vector2(-1.0, -0.78), Vector2(-1.02, -0.52), Vector2(-0.92, -0.3), Vector2(-0.92, 0.0),
		Vector2(-0.93, 0.45), Vector2(-0.93, 0.86), Vector2(-0.8, 0.98), Vector2(-0.45, 1.0)])


static func _bread(mesh: DinerGrillMesh) -> void:
	_slice(mesh, _loaf(), 0.052)


static func _slice(mesh: DinerGrillMesh, shape: PackedVector2Array, size: float) -> void:
	const K := DinerGrillMesh.Kind
	var crust := Color("9a5a1f")
	var rows: Array = [[0.0, 0.0, Color.WHITE, 0.85, K.CRUMB, 0.0, 0.0]]
	for r: float in [0.5, 0.93]:
		rows.append([size * r, 0.0, Color.WHITE, 0.85, K.CRUMB, 0.0, 0.0])
	rows.append_array([[size * 0.97, 0.0004, crust, 0.7, K.PAINT, 0.3, 0.0], [size, 0.002, crust, 0.7, K.PAINT, 0.3, 0.0], [size, 0.0105, crust, 0.7, K.PAINT, 0.3, 1.0], [size * 0.97, 0.0121, crust, 0.7, K.PAINT, 0.3, 1.0]])
	for r: float in [0.93, 0.5]:
		rows.append([size * r, 0.0125, Color.WHITE, 0.85, K.CRUMB, 0.0, 1.0])
	rows.append([0.0, 0.0125, Color.WHITE, 0.85, K.CRUMB, 0.0, 1.0])
	mesh.turn(shape, rows)


## A slice, or cheese, cut corner to corner.
static func _half(mesh: DinerGrillMesh, kind: String) -> void:
	const K := DinerGrillMesh.Kind
	var shape := PackedVector2Array() # A triangle with soft corners, its long side at -y.
	for corner: Array in [[Vector2(0, 0.86), 0.5], [Vector2(0.98, -0.12), 0.0], [Vector2(-0.98, -0.12), 0.0]]:
		var here: Vector2 = corner[0]
		var way := here.normalized()
		var side := Vector2(way.y, -way.x) * 0.1
		shape.append_array([here - side - way * 0.02, here + side - way * 0.02])
	var full := PackedVector2Array()
	for i: int in shape.size(): # More points, so that bites have something to bend
		for k: int in 4:
			full.append(shape[i].lerp(shape[(i + 1) % shape.size()], k / 4.0) - Vector2(0, 0.25))
	mesh.at = mesh.at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0265))
	if kind == "bread":
		mesh.inside_kind = K.CRUMB
		_slice(mesh, full, 0.066)
	else:
		mesh.inside_kind = K.PAINT
		mesh.inside = Color("eda21c")
		mesh.turn(full, [[0.0, 0.0, Color("e8951a"), 0.3, K.PAINT, 0.1, 0.0], [0.068, 0.0, Color("e8951a"), 0.3, K.PAINT, 0.1, 0.0], [0.0705, -0.002, Color("f0a42a"), 0.28, K.PAINT, 0.1, 0.0], [0.068, 0.003, Color("f0a42a"), 0.28, K.PAINT, 0.1, 1.0], [0.0, 0.003, Color("f0a42a"), 0.28, K.PAINT, 0.1, 1.0]])


## A hot dog roll split along its top, lying along Z once it is on a plate.
static func _roll(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	# Across the roll: outside from the inner left lip, round the bottom, to the right lip, then inside.
	var ring: Array[Vector3] = [] # x and y of its section, and how much crust.
	for i: int in 13:
		var a := lerpf(PI * 0.78, PI * 2.22, i / 12.0)
		ring.append(Vector3(cos(a) * 0.029, 0.0195 + sin(a) * 0.0195 * (1.0 if sin(a) > 0 else 1.0), 1.0))
	for i: int in 7:
		var a := lerpf(PI * 0.15, -PI * 1.15, i / 6.0)
		ring.append(Vector3(cos(a) * 0.0155, 0.0245 + sin(a) * 0.0125, 0.0))
	mesh.inside = Color("ecd9ac")
	var rings := ring.size()
	mesh.lay(rings, 14, func(u: float, v: float) -> Array:
		var r := ring[roundi(u * rings) % rings]
		var end := clampf(minf(v, 1.0 - v) * 9.0, 0.0, 1.0)
		var size := sqrt(1.0 - (1.0 - end) * (1.0 - end)) * 0.93 + 0.07
		var place := Vector3((v - 0.5) * 0.15, 0.0195 + (r.y - 0.0195) * size, -r.x * size)
		var crusty := r.z > 0.5
		var color := Color("e2bd80").lerp(Color("b4691f"), clampf((0.034 - r.y) * 40.0, 0.0, 1.0)) if crusty else Color.WHITE
		return [place, color, 0.42 if crusty else 0.85, K.PAINT if crusty else K.CRUMB, 0.2 if crusty else 0.0, 1.0 if not crusty else 0.5])


# --- What goes on it


static func _patty(mesh: DinerGrillMesh, flat: float) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color.WHITE
	mesh.inside_kind = K.BEEF
	var wide := PATTY * (1.0 + flat * 0.13)
	var high := 0.013 * (1.0 - flat * 0.3)
	var rough := func(p: Vector3) -> Vector3:
		var r := Vector2(p.x, p.z).length()
		return p + Vector3(0, (sin(p.x * 310.0) * cos(p.z * 270.0) * 0.0005 + sin(p.x * 130.0 + p.z * 90.0) * 0.0004) * (1.0 if p.y > 0.004 else 0.0), 0) * (1.0 if r > 0 else 0.0)
	mesh.turn(DinerGrillMesh.round_shape(22, 0.05, 0.7), [
		[0.0, 0.0, Color.WHITE, 0.5, K.BEEF, 0.0, 0.0], [wide * 0.55, 0.0, Color.WHITE, 0.5, K.BEEF, 0.0, 0.0], [wide * 0.92, 0.0004, Color.WHITE, 0.5, K.BEEF, 0.0, 0.0], [wide, high * 0.3, Color.WHITE, 0.5, K.BEEF, 0.0, 0.15],
		[wide * 0.995, high * 0.68, Color.WHITE, 0.5, K.BEEF, 0.0, 0.75], [wide * 0.93, high * 0.97, Color.WHITE, 0.5, K.BEEF, 0.0, 1.0], [wide * 0.62, high, Color.WHITE, 0.5, K.BEEF, 0.0, 1.0],
		[wide * 0.3, high, Color.WHITE, 0.5, K.BEEF, 0.0, 1.0], [0.0, high, Color.WHITE, 0.5, K.BEEF, 0.0, 1.0]], rough)


## A square slice whose corners hang over what it lies on as it melts.
static func _cheese(mesh: DinerGrillMesh, melt: float) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("f0a42a")
	mesh.inside_kind = K.PAINT
	var fall := func(x: float, z: float, under: float) -> Vector3:
		var r := Vector2(x, z).length()
		var over := maxf(r - PATTY * 0.94, 0.0)
		var pull := 1.0 if r < 0.001 else lerpf(1.0, (minf(r, PATTY * 0.99) + over * 0.2) / r, melt)
		var sag := melt * over * 1.05 + (1.0 - melt) * over * 0.12
		return Vector3(x * pull, 0.0028 - sag - under + melt * 0.0006 * sin(x * 160.0) * cos(z * 140.0), z * pull)
	mesh.lay(8, 8, func(u: float, v: float) -> Array:
		var x := (u - 0.5) * 0.092
		var z := (v - 0.5) * 0.092
		var edge := maxf(absf(u - 0.5), absf(v - 0.5)) > 0.49
		return [fall.call(x, z, 0.0016 if edge else 0.0), Color("f3aa2e"), lerpf(0.42, 0.22, melt), K.PAINT, 0.1, 1.0], true)


static func _lettuce(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("9cc25a")
	mesh.inside_kind = K.PAINT
	mesh.lay(40, 3, func(u: float, v: float) -> Array:
		var a := TAU * u
		var r := lerpf(0.003, 0.0655 + 0.005 * sin(a * 5.0), v)
		var wave := (sin(a * 9.0) * 0.6 + sin(a * 17.0 + 1.0) * 0.4) * 0.0055 * v * v * v
		return [Vector3(sin(a) * r, 0.0032 + wave - 0.004 * v * v * v, -cos(a) * r), Color("cfe08e").lerp(Color("5c9a2c"), v * v), 0.42, K.PAINT, 0.35, 1.0], true)


static func _tomato(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("d8452e")
	mesh.inside_kind = K.PAINT
	var home := mesh.at
	for i: int in 2:
		var r := 0.034
		mesh.at = home * Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, 0.03), Vector3(0.021 if i == 0 else -0.021, 0.0008 * i, 0.006 if i == 0 else -0.006))
		mesh.turn(DinerGrillMesh.round_shape(20, 0.02, i), [
			[0.0, 0.0, Color("cf3a22"), 0.25, K.PAINT, 0.2, 0.0], [r, 0.0005, Color("b81f12"), 0.2, K.PAINT, 0.0, 0.0], [r, 0.0055, Color("b81f12"), 0.2, K.PAINT, 0.0, 1.0], [r * 0.9, 0.006, Color("dd5336"), 0.22, K.PAINT, 0.1, 1.0],
			[r * 0.55, 0.0061, Color("c4301a"), 0.18, K.PAINT, 0.6, 1.0], [0.0, 0.0061, Color("e58a68"), 0.3, K.PAINT, 0.1, 1.0]])
	mesh.at = home


static func _circle(r: float, sides: int, y: float, at := Vector2.ZERO, wobble := 0.0) -> PackedVector3Array:
	var made := PackedVector3Array()
	for i: int in sides:
		var a := TAU * i / sides
		made.append(Vector3(at.x + sin(a) * r * (1.0 + wobble * sin(a * 2.0 + at.x * 90.0)), y + wobble * 0.004 * sin(a * 3.0), at.y + cos(a) * r))
	return made


static func _onion_rings_raw(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("efe9da")
	mesh.inside_kind = K.PAINT
	var thick := func(_v: float) -> float: return 0.0019
	for ring: Array in [[0.043, 0.0, 0.0], [0.035, 0.004, -0.004], [0.026, -0.008, 0.006], [0.017, -0.006, 0.005]]:
		mesh.bar(_circle(ring[0], 15, 0.0022, Vector2(ring[1], ring[2]), 0.05), thick, 4, Color("eee4e4") if ring[0] < 0.04 else Color("c69ab4"), 0.25, K.PAINT, 0.1, true, 1.15)


## Fried onions, tangled.
static func _onions(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("d0a060")
	mesh.inside_kind = K.PAINT
	var thick := func(v: float) -> float: return 0.0024 * (0.5 + sin(v * PI) * 0.6)
	for i: int in 20:
		var way := i * 2.4
		var out := 0.037 * sqrt(i / 20.0)
		var middle := Vector3(sin(way) * out, 0.0025 + 0.0045 * fposmod(i * 0.37, 1.0), cos(way) * out)
		var turned := Basis(Vector3.UP, i * 1.9)
		var path := PackedVector3Array()
		for k: int in 6:
			var a := lerpf(-1.1, 1.1, k / 5.0)
			path.append(middle + turned * Vector3(sin(a) * 0.017, 0.0012 * cos(a * 2.0 + i), cos(a) * 0.015 - 0.012))
		mesh.bar(path, thick, 4, Color.WHITE, 0.4, K.ONION)


static func _pickles(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("a9b552")
	mesh.inside_kind = K.PAINT
	var home := mesh.at
	for i: int in 3:
		var a := TAU * i / 3.0 + 0.4
		mesh.at = home * Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(sin(a) * 0.024, 0.0004 * i, cos(a) * 0.024))
		mesh.turn(DinerGrillMesh.round_shape(18, 0.0), [
			[0.017, 0.0, Color("4f6a1c"), 0.3, K.PAINT, 0.3, 0.0], [0.0178, 0.0016, Color("5d7820"), 0.25, K.PAINT, 0.3, 0.5], [0.0165, 0.003, Color("a4b24c"), 0.2, K.PAINT, 0.2, 1.0],
			[0.008, 0.0031, Color("bcc46a"), 0.2, K.PAINT, 0.7, 1.0], [0.0, 0.0031, Color("c8cc80"), 0.2, K.PAINT, 0.5, 1.0]])
	mesh.at = home


static func _sauce(mesh: DinerGrillMesh, kind: String) -> void:
	const K := DinerGrillMesh.Kind
	var color := Color(SAUCE[kind])
	mesh.inside = color
	mesh.inside_kind = K.PAINT
	var path := PackedVector3Array()
	for i: int in 46: # A spiral from the middle
		var a := i * 0.42
		path.append(Vector3(sin(a) * i, 0, cos(a) * i) * 0.00088 + Vector3(0, 0.0014, 0))
	mesh.bar(path, func(v: float) -> float: return 0.0026 * minf(minf(v, 1.0 - v) * 12.0 + 0.3, 1.0), 6, color, 0.14, K.PAINT, 0.0, false, 0.7)


## Along a frankfurter, back and forth.
static func _squiggle(mesh: DinerGrillMesh, kind: String) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color(SAUCE[kind])
	mesh.inside_kind = K.PAINT
	var path := PackedVector3Array()
	for i: int in 61:
		var side := sin(i * 0.72) * 0.0085
		path.append(Vector3(lerpf(-0.068, 0.068, i / 60.0), 0.0006 - side * side * 45.0, side))
	mesh.bar(path, func(v: float) -> float: return 0.0021 * minf(minf(v, 1.0 - v) * 14.0 + 0.3, 1.0), 5, Color(SAUCE[kind]), 0.14, K.PAINT)


static func _frank(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("c98468")
	mesh.inside_kind = K.PAINT
	var path := PackedVector3Array()
	for i: int in 17:
		var x := -cos(PI * i / 16.0) * 0.083
		path.append(Vector3(x, 0.0125 + 0.1 * x * x, 0.0))
	mesh.bar(path, func(v: float) -> float:
		var x := cos(PI * v)
		return 0.0125 * sqrt(maxf(1.0 - pow(absf(x), 9.0), 0.0)) + 0.0002, 12, Color.WHITE, 0.3, K.FRANK)


# --- Eggs, pancakes and butter


static func _egg(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("f3efe2")
	mesh.inside_kind = K.PAINT
	mesh.turn(DinerGrillMesh.round_shape(30, 0.17, 1.4), [
		[0.0, 0.0002, Color.WHITE, 0.3, K.WHITE, 0.0, 0.0], [0.045, 0.0002, Color.WHITE, 0.3, K.WHITE, 0.9, 0.0], [0.049, 0.0008, Color.WHITE, 0.3, K.WHITE, 1.0, 0.35], [0.046, 0.0022, Color.WHITE, 0.3, K.WHITE, 0.9, 0.7],
		[0.036, 0.0028, Color.WHITE, 0.3, K.WHITE, 0.6, 0.9], [0.025, 0.0038, Color.WHITE, 0.3, K.WHITE, 0.3, 1.0], [0.018, 0.005, Color.WHITE, 0.3, K.WHITE, 0.0, 1.0], [0.0, 0.0052, Color.WHITE, 0.3, K.WHITE, 0.0, 1.0]])
	var rows: Array = []
	for i: int in 7:
		var a := PI / 2.0 * i / 6.0
		rows.append([cos(a) * 0.0165 if i < 6 else 0.0, 0.0044 + sin(a) * 0.0098, Color.WHITE, 0.1, K.YOLK, 0.0, 1.0])
	mesh.inside = Color("eb9a14")
	var home := mesh.at
	mesh.at = home * Transform3D(Basis.IDENTITY, Vector3(0.004, 0, -0.003))
	mesh.turn(DinerGrillMesh.round_shape(20), rows)
	mesh.at = home


static func _pancake(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	var r := 0.064
	mesh.inside = Color("eecf8e")
	mesh.turn(DinerGrillMesh.round_shape(30, 0.03, 2.2), [
		[0.0, 0.0, Color.WHITE, 0.6, K.BATTER, 0.0, 0.0], [r * 0.6, 0.0, Color.WHITE, 0.6, K.BATTER, 0.6, 0.0], [r * 0.93, 0.0004, Color.WHITE, 0.6, K.BATTER, 0.93, 0.0], [r, 0.0045, Color("eccb86"), 0.7, K.PAINT, 0.3, 0.3],
		[r * 0.985, 0.0075, Color("eccb86"), 0.7, K.PAINT, 0.3, 0.8], [r * 0.9, 0.0103, Color.WHITE, 0.6, K.BATTER, 0.9, 1.0], [r * 0.5, 0.0108, Color.WHITE, 0.6, K.BATTER, 0.5, 1.0], [0.0, 0.0108, Color.WHITE, 0.6, K.BATTER, 0.0, 1.0]])


## A pat, a little melted, in syrup that has run over the edge.
static func _butter(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	var syrup := Color("4c1f08")
	mesh.inside = Color("a8641c")
	mesh.inside_kind = K.PAINT
	mesh.turn(DinerGrillMesh.round_shape(36, 0.3, 3.1), [[0.044, -0.0006, syrup, 0.08, K.PAINT, 0.0, 0.0], [0.0425, 0.0011, syrup, 0.06, K.PAINT, 0.0, 1.0], [0.03, 0.0012, syrup, 0.06, K.PAINT, 0.0, 1.0], [0.0, 0.0012, syrup, 0.06, K.PAINT, 0.0, 1.0]])
	mesh.inside = Color("f3d66a")
	var home := mesh.at
	for drip: Array in [[0.9, 0.018], [2.7, 0.026], [4.3, 0.014], [5.4, 0.022]]:
		var way := Vector3(sin(float(drip[0])), 0, cos(float(drip[0])))
		var path := PackedVector3Array([way * 0.03 + Vector3(0, 0.0004, 0), way * 0.056 + Vector3(0, 0.0004, 0), way * 0.0632 + Vector3(0, -0.002, 0), way * 0.0652 + Vector3(0, -float(drip[1]) * 0.6, 0), way * 0.0655 + Vector3(0, -float(drip[1]), 0)])
		mesh.bar(path, func(v: float) -> float: return lerpf(0.0045, 0.0024, v), 6, syrup, 0.07, K.PAINT, 0.0, false, 0.6)
	mesh.at = home * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.004, 0.0008, 0.0))
	mesh.turn(PackedVector2Array([Vector2(-0.8, 1), Vector2(0.8, 1), Vector2(1, 0.8), Vector2(1, -0.8), Vector2(0.8, -1), Vector2(-0.8, -1), Vector2(-1, -0.8), Vector2(-1, 0.8)]),
			[[0.0145, 0.0, Color("f0cf5c"), 0.3, K.PAINT, 0.0, 0.0], [0.0135, 0.0015, Color("f3d66a"), 0.3, K.PAINT, 0.0, 0.5], [0.013, 0.0066, Color("f7e08a"), 0.35, K.PAINT, 0.0, 1.0], [0.0118, 0.0076, Color("f9e79a"), 0.35, K.PAINT, 0.0, 1.0], [0.0, 0.0078, Color("f9e79a"), 0.35, K.PAINT, 0.0, 1.0]])
	mesh.at = home


# --- From the fryer


## Fries thrown on a heap, `count` of them, inside a basket `wide` and `deep` across.
static func _heap(mesh: DinerGrillMesh, count: int, wide: float, deep: float) -> void:
	if wide <= 0.0:
		wide = 0.055
		deep = 0.04
	for i: int in count:
		var a := i * 2.39996
		var level := float(i) / count
		var out := sqrt(fposmod(i * 0.61803, 1.0)) * (1.0 - level * 0.62)
		var middle := Vector3(sin(a) * out * wide, 0.006 + 0.047 * level * (1.0 - out * 0.35), cos(a) * out * deep)
		var turned := Basis.from_euler(Vector3(0, i * 1.71, (0.34 * sin(i * 2.9) + 0.1) * minf(0.15 + level * 2.5, 1.0)))
		var half := turned * Vector3(0.024 + 0.012 * fposmod(i * 0.377, 1.0), 0, 0)
		mesh.stick(middle - half, middle + half, 0.0072 + 0.0012 * sin(i * 5.0), 0.82 + 0.3 * fposmod(i * 0.7549, 1.0))


static func _rings(mesh: DinerGrillMesh, count: int, wide: float) -> void:
	const K := DinerGrillMesh.Kind
	mesh.inside = Color("f2ead0")
	mesh.inside_kind = K.PAINT
	if wide <= 0.0:
		wide = 0.035
	for i: int in count:
		var a := i * 2.2
		var lean := Basis.from_euler(Vector3(0.5 * sin(i * 2.1), i * 1.3, 0.55 * cos(i * 1.7)))
		var middle := Vector3(sin(a) * wide * (0.9 if i < 5 else 0.35), 0.013 + 0.0085 * i, cos(a) * wide * (0.62 if i < 5 else 0.2))
		var r := 0.027 + 0.006 * fposmod(i * 0.618, 1.0)
		var path := PackedVector3Array()
		for k: int in 13:
			var turn := TAU * k / 13.0
			path.append(middle + lean * Vector3(sin(turn) * r, 0.0014 * sin(turn * 4.0 + i), cos(turn) * r * 0.92))
		mesh.bar(path, func(v: float) -> float: return 0.0064 + 0.0011 * sin(v * TAU * 5.0 + i), 6, Color.WHITE, 0.6, K.FRIED, 0.3, true, 1.25)


static func _basket(mesh: DinerGrillMesh, item: String, done: float, salt: bool, bites: int) -> void:
	const K := DinerGrillMesh.Kind
	var red := Color("c4202b")
	var oval := PackedVector2Array()
	for i: int in 24:
		var a := TAU * i / 24.0
		var c := Vector2(sin(a), cos(a))
		oval.append(Vector2(signf(c.x) * pow(absf(c.x), 0.75), signf(c.y) * pow(absf(c.y), 0.75) * 0.68))
	mesh.turn(oval, [[0.0, 0.001, red, 0.4, K.PAINT, 0.0, 0.0], [0.078, 0.001, red, 0.35, K.PAINT, 0.0, 0.0], [0.083, 0.004, red, 0.35, K.BASKET, 0.0, 0.0], [0.085, 0.008, red, 0.35, K.BASKET, 1.0, 0.0], [0.096, 0.034, red, 0.35, K.BASKET, 1.0, 1.0],
		[0.0985, 0.036, red, 0.3, K.PAINT, 0.0, 1.0], [0.1, 0.039, red, 0.3, K.PAINT, 0.0, 1.0], [0.0975, 0.0415, red, 0.3, K.PAINT, 0.0, 1.0], [0.094, 0.039, red, 0.3, K.PAINT, 0.0, 1.0]])
	# Waxed paper with its corners up, in red checks.
	mesh.lay(14, 10, func(u: float, v: float) -> Array:
		var x := (u - 0.5) * 2.0
		var z := (v - 0.5) * 2.0
		var out := Vector2(x, z).length()
		var rise := smoothstep(0.55, 1.35, out)
		var place := Vector3(x * lerpf(0.095, 0.082, rise), 0.0045 + rise * (0.045 + 0.007 * sin(atan2(x, z) * 9.0)), z * lerpf(0.068, 0.056, rise))
		return [place, Color("f5efe0"), 0.5, K.CHECKS, 0.0, 1.0], true)
	mesh.top = done
	mesh.bottom = done
	mesh.at = Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0))
	var left := 1.0 - float(bites) / DinerDish.BITES
	if item == "onion_rings":
		_rings(mesh, roundi(8 * left), 0.045)
	else:
		_heap(mesh, roundi(66 * left), 0.046, 0.036)
	if left <= 0.0: # The burnt little ends nobody wants
		mesh.top = 1.7
		mesh.bottom = 1.7
		for i: int in 5:
			var here := Vector3(sin(i * 2.0) * 0.03, 0.004, cos(i * 2.6) * 0.022)
			mesh.stick(here, here + Vector3(cos(i), 0.05, sin(i)) * 0.014, 0.005, 0.8)
	if salt and left > 0.0:
		for i: int in 40:
			var a := i * 2.39996
			var out := sqrt((i + 0.5) / 40.0)
			mesh.at = Transform3D(Basis(Vector3.UP, i), Vector3(sin(a) * out * 0.05, 0.0605 - 0.02 * out, cos(a) * out * 0.034))
			mesh.turn(PackedVector2Array([Vector2(0, 1), Vector2(0.9, -0.5), Vector2(-0.9, -0.5)]), [[0.0009, 0.0, Color.WHITE, 0.2, K.PAINT, 0.0, 1.0], [0.0, 0.0011, Color.WHITE, 0.2, K.PAINT, 0.0, 1.0]])
	mesh.at = Transform3D.IDENTITY


# --- The plate


## Thick restaurant china with a turquoise band.
static func _plate(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	var china := Color("f3eedd")
	var band := Color("3fa9a0")
	mesh.turn(DinerGrillMesh.round_shape(30), [
		[0.058, 0.0, china, 0.2, K.PAINT, 0.0, 0.0], [PLATE * 0.97, 0.013, china, 0.2, K.PAINT, 0.0, 0.0], [PLATE, 0.0155, band, 0.18, K.PAINT, 0.0, 0.0], [PLATE * 0.985, 0.0175, band, 0.18, K.PAINT, 0.0, 1.0],
		[PLATE * 0.955, 0.0168, band, 0.18, K.PAINT, 0.0, 1.0], [PLATE * 0.945, 0.0166, china, 0.16, K.PAINT, 0.0, 1.0], [PLATE * 0.8, 0.0125, china, 0.16, K.PAINT, 0.0, 1.0], [0.062, 0.0072, china, 0.16, K.PAINT, 0.0, 1.0], [0.0, 0.0072, china, 0.16, K.PAINT, 0.0, 1.0]])


## A pickle spear and a sprig of parsley, at the edge of the plate.
static func _garnish(mesh: DinerGrillMesh) -> void:
	const K := DinerGrillMesh.Kind
	mesh.bites = []
	mesh.at = Transform3D(Basis.from_euler(Vector3(0, 0.6, 0.12)), Vector3(0.06, 0.0165, 0.042))
	var path := PackedVector3Array()
	for i: int in 9:
		var x := -cos(PI * i / 8.0) * 0.034
		path.append(Vector3(x, 0, 5.0 * x * x))
	mesh.bar(path, func(v: float) -> float: return 0.0075 * sqrt(maxf(1.0 - pow(absf(cos(PI * v)), 3.0), 0.0)) + 0.0002, 5, Color("7f9434"), 0.2, K.PAINT, 0.5)
	for i: int in 9:
		var a := i * 2.4
		mesh.at = Transform3D(Basis.from_euler(Vector3(0.5 * sin(a), a, 0.4 * cos(a))), Vector3(-0.064 + sin(a) * 0.0028 * sqrt(i), 0.0165 + 0.001 * (i % 3), 0.045 + cos(a) * 0.0028 * sqrt(i)))
		mesh.turn(PackedVector2Array([Vector2(0, 1), Vector2(0.4, 0.3), Vector2(1, 0.2), Vector2(0.45, -0.3), Vector2(0.6, -0.9), Vector2(0, -0.5), Vector2(-0.6, -0.9), Vector2(-0.45, -0.3), Vector2(-1, 0.2), Vector2(-0.4, 0.3)]),
				[[0.006, 0.0022, Color("2f6b1c"), 0.6, K.PAINT, 0.2, 1.0], [0.0, 0.0006, Color("4d8a2c"), 0.6, K.PAINT, 0.2, 1.0]])
	mesh.at = Transform3D.IDENTITY


## What is left on an empty plate.
static func _crumbs(mesh: DinerGrillMesh, layers: Array) -> void:
	const K := DinerGrillMesh.Kind
	mesh.bites = []
	var kinds := layers.map(func(layer: Dictionary) -> String: return layer.kind)
	var smear := Color("8f4a12") if "pancake" in kinds else Color("d9a520") if "egg" in kinds or "mustard" in kinds else Color("b06a30") if "bread" in kinds else Color("a83018")
	mesh.at = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.5, 1, 0.6)), Vector3(-0.012, 0.0073, 0.01))
	mesh.turn(DinerGrillMesh.round_shape(22, 0.35, 1.0), [[0.021, 0.0, smear, 0.2, K.PAINT, 0.4, 1.0], [0.018, 0.0005, smear, 0.18, K.PAINT, 0.4, 1.0], [0.0, 0.0005, smear.lightened(0.1), 0.18, K.PAINT, 0.4, 1.0]])
	for i: int in 13:
		var a := i * 2.39996
		var r := 0.012 + 0.013 * sqrt(i)
		mesh.at = Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)), Vector3(sin(a) * r, 0.0085, cos(a) * r))
		mesh.block(Vector3(0.003, 0.0022, 0.0026) * (0.7 + 0.5 * fposmod(i * 0.618, 1.0)), Color("d9a45c") if i % 3 else Color("9a5a1f"), 0.8)
	mesh.at = Transform3D.IDENTITY
