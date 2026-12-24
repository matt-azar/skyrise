class_name DinerFountainFood
## Draws what the fountain, the urn and the pie case serve, from a DinerDish's `data`: see `draw`.
##
## A drink says what is in it under "made", which DinerCounterGlass describes. Without
## that it is drawn the way the menu means it. Anything mixed at the fountain that is not
## on the menu has the item "house_mix" and a "title" of its own.

const DEFAULTS: Dictionary[String, Dictionary] = {
	"cola": {"glass": "bell", "layers": [["#3a1206", 0.8, 0.0]], "foam": 0.1, "ice": 3, "fizz": 1.0},
	"cherry_cola": {"glass": "bell", "layers": [["#a01024", 0.16, 0.0], ["#4a0e0c", 0.64, 0.0]], "foam": 0.1, "ice": 3, "fizz": 1.0, "cherry": 1, "straw": true},
	"root_beer_float": {"glass": "tall", "layers": [["#40180a", 0.7, 0.05], ["#8a5632", 0.08, 0.7]], "foam": 0.14, "scoops": ["vanilla"], "fizz": 1.0, "straw": true},
	"chocolate_shake": {"glass": "tall", "layers": [["#8d5d3e", 0.9, 1.0]], "foam": 0.05, "cream": true, "cherry": 1, "straw": true},
	"strawberry_shake": {"glass": "tall", "layers": [["#ec9aa0", 0.9, 1.0]], "foam": 0.05, "cream": true, "cherry": 1, "straw": true},
	"vanilla_shake": {"glass": "tall", "layers": [["#f3e6c6", 0.9, 1.0]], "foam": 0.05, "cream": true, "cherry": 1, "straw": true},
	"banana_split": {"glass": "boat", "layers": [["#f0d9c0", 0.22, 1.0]], "banana": true, "scoops": ["vanilla", "chocolate", "strawberry"], "sauce": "all", "cream": true, "cherry": 3, "nuts": true},
	"sundae": {"glass": "tulip", "layers": [["#43200f", 0.2, 1.0], ["#efe0ba", 0.3, 1.0]], "scoops": ["vanilla", "vanilla", "vanilla"], "sauce": "chocolate", "cream": true, "cherry": 1, "nuts": true},
	"coffee": {"glass": "cup", "layers": [["#1c0a04", 0.86, 0.0]]},
	"house_mix": {"glass": "tall", "layers": [["#7a6a4a", 0.7, 0.4]], "foam": 0.1},
}
const PIE := 0.112 # A nine inch pie, in meters across its half.
const SLICE := TAU / 8.0

static var _shared: Dictionary[String, Mesh] = {}


## The origin is on the table under the middle of the plate or glass. `data` has "item",
## "quality" (0 to 1), "bites" (0 to DinerDish.BITES) and "eaten".
static func draw(root: Node3D, data: Dictionary) -> void:
	var item := String(data.get("item", ""))
	var left := 0.0 if data.get("eaten", false) else 1.0 - float(data.get("bites", 0)) / DinerDish.BITES
	if data.has("made") or DEFAULTS.has(item):
		var glass := DinerCounterGlass.make(made_of(data), left)
		glass.name = "Food"
		root.add_child(glass)
		return
	var key := "%s %.2f %s" % [item, left, data.get("icing", "")]
	if not _shared.has(key):
		var mesh := DinerCounterMesh.new()
		if item == "doughnut":
			_doughnut(mesh, left, String(data.get("icing", "chocolate")))
		elif item.ends_with("_pie"):
			_slice(mesh, item, left)
		else:
			plate(mesh, 0.09)
		_shared[key] = mesh.build()
	var node := Blocks.add_mesh(root, "Food", _shared[key], Vector3.ZERO)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## What is in a drink, in DinerCounterGlass's words. A copy, so it may be changed and put back as `data.made`.
static func made_of(data: Dictionary) -> Dictionary:
	var made: Dictionary = data.get("made", DEFAULTS.get(String(data.get("item", "")), {}))
	return made.duplicate(true)


## The diner's china: cream, with a turquoise line and a cherry one.
static func plate(mesh: DinerCounterMesh, radius: float, at := Vector3.ZERO) -> void:
	var r := radius
	var china := "#f4eddb r0.2"
	mesh.lathe([Vector2(0, 0), Vector2(r * 0.6, 0), Vector2(r * 0.64, 0.003), Vector2(r * 0.97, 0.013), Vector2(r, 0.0155), Vector2(r * 0.985, 0.0165), Vector2(r * 0.7, 0.0085), Vector2(r * 0.62, 0.0065), Vector2(0, 0.006)], at, china, Vector3.ZERO, 28)
	mesh.lathe([Vector2(r * 0.955, 0.01605), Vector2(r * 0.9, 0.0145)], at, "#2f9c95 r0.25", Vector3.ZERO, 28)
	mesh.lathe([Vector2(r * 0.875, 0.01385), Vector2(r * 0.86, 0.01345)], at, "#b81f2b r0.25", Vector3.ZERO, 28)


## A fork lying down, its prongs toward -Z.
static func fork(mesh: DinerCounterMesh, at: Vector3, turn := Vector3.ZERO) -> void:
	var steel := "#c3c8cb r0.24 m0.9"
	var basis := Basis.from_euler(turn * PI / 180.0)
	for piece: Array in [[Vector3(0.008, 0.002, 0.06), 0.052], [Vector3(0.0045, 0.002, 0.052), 0.0], [Vector3(0.0165, 0.002, 0.012), -0.03]]:
		mesh.rounded(piece[0], 0.0009, at + basis * Vector3(0, 0.0012, piece[1]), steel, turn)
	for i: int in 4:
		mesh.box(Vector3(0.002, 0.0016, 0.036), at + basis * Vector3((i - 1.5) * 0.0045, 0.0014, -0.05), steel, turn)


static func _doughnut(mesh: DinerCounterMesh, left: float, icing: String) -> void:
	plate(mesh, 0.075)
	if left > 0.0:
		doughnut(mesh, Vector3(0, 0.0065, 0), icing, left)
	else:
		crumbs(mesh, Vector3(0, 0.0065, 0), 0.03, "#c98f4c r0.9")


static func doughnut(mesh: DinerCounterMesh, at: Vector3, icing := "chocolate", left := 1.0, seed_ := 0) -> void:
	var top: String = {"chocolate": "#4a2413", "pink": "#ef8fa6", "sugar": "#f3e6cc", "plain": "#c5873f"}.get(icing, "#4a2413")
	mesh.dough(0.0285, 0.0168, left, at, Color("c5873f"), Color(top), seed_)
	if icing == "pink":
		for i: int in roundi(22 * left):
			var angle := 0.62 + (i + 0.5) / 22.0 * TAU
			var out := 0.0285 + 0.0085 * sin(i * 2.7)
			mesh.box(Vector3(0.0045, 0.0014, 0.0014), at + Vector3(sin(angle) * out, 0.0292 - 0.0016 * absf(sin(i * 2.7)), cos(angle) * out), ["#f6e8c4 r0.5", "#3fb5ac r0.5", "#c4202b r0.5"][i % 3], Vector3(0, i * 61, 0))


static func crumbs(mesh: DinerCounterMesh, at: Vector3, spread: float, material: String) -> void:
	for i: int in 9:
		var out := spread * sqrt((i + 1) / 9.0)
		mesh.box(Vector3(0.004, 0.0022, 0.003) * (0.6 + 0.12 * (i % 5)), at + Vector3(sin(i * 2.4) * out, 0.001, cos(i * 2.4) * out), material, Vector3(i * 20, i * 47, 0))


static func _slice(mesh: DinerCounterMesh, kind: String, left: float) -> void:
	plate(mesh, 0.092)
	if left <= 0.0:
		crumbs(mesh, Vector3(0, 0.0065, 0), 0.035, "#cf9a55 r0.9")
		fork(mesh, Vector3(-0.004, 0.0095, -0.008), Vector3(0, 28, 0))
		return
	pie(mesh, kind, Vector3(0, 0.0068, 0.05), PI - SLICE / 2.0, PI + SLICE / 2.0, (1.0 - left) * 0.092)
	fork(mesh, Vector3(0.066, 0.0165, 0.0), Vector3(0, -8, -9))


## Height of a pie's top at a distance from its middle and an angle.
static func _crown(kind: String, out: float, angle: float) -> float:
	var edge := clampf((PIE - 0.008 - out) / 0.02, 0.0, 1.0)
	match kind:
		"lemon_pie":
			var spot := Vector2(sin(angle), cos(angle)) * out * 95.0
			var peaks := pow(absf(sin(spot.x + 0.7 * sin(spot.y * 0.6)) * sin(spot.y + 0.9 * sin(spot.x * 0.5))), 0.7)
			return 0.031 + (0.013 * peaks + 0.012 * (1.0 - pow(out / PIE, 2.0))) * sqrt(edge)
		"apple_pie":
			return 0.031 + 0.012 * (1.0 - pow(out / PIE, 2.4)) + 0.0012 * sin(out * 260.0 + angle * 3.0) * edge
	return 0.0285 + 0.001 * sin(out * 300.0) * sin(angle * 17.0)


## Part of a pie, from one angle to another, with `bitten` meters gone from its middle.
## The angles go around like a compass seen from above, 0 at +Z and a quarter turn at +X.
static func pie(mesh: DinerCounterMesh, kind: String, at: Vector3, from: float, to: float, bitten := 0.0) -> void:
	var where := Transform3D(Basis.IDENTITY, at)
	var wide := to - from
	var steps := maxi(ceili(wide / SLICE * 7.0), 3)
	var inside := PIE - 0.009
	var crust := Color("d59a4e")
	var whole := wide > TAU - 0.01
	var is_big := wide > SLICE * 2.5 # Seen in the case, and never this close.
	var filling: Color = {"cherry_pie": Color("a30f1c"), "apple_pie": Color("d9a650"), "lemon_pie": Color("f0c52c")}.get(kind, Color("a30f1c"))
	# The top.
	var browned := func(u: float, v: float) -> Color:
		var out := lerpf(bitten, inside, v)
		var tall := _crown(kind, out, from + u * wide)
		if kind == "lemon_pie":
			return Color("fff6e0").lerp(Color("c98a3e"), clampf((tall - 0.043) / 0.013, 0.0, 0.85))
		if kind == "apple_pie":
			return crust.lerp(Color("a8642a"), 0.5 * v * v + 0.2 * sin(out * 200.0) * sin(u * wide * 9.0)).lightened(0.08)
		return filling.darkened(0.25 * absf(sin(out * 170.0 + u * wide * 5.0)))
	mesh.skin(steps * (2 if kind == "lemon_pie" else 1), 14 if kind == "lemon_pie" else 7, func(u: float, v: float) -> Vector3:
		var angle := from + u * wide
		var out := lerpf(bitten, inside, v)
		return Vector3(sin(angle) * out, _crown(kind, out, angle), cos(angle) * out), browned, "r0.14" if kind == "cherry_pie" else "r0.6", where, true)
	# The crimped edge, and the outside of the crust under it.
	mesh.skin(steps * (2 if is_big else 4), 3 if is_big else 5, func(u: float, v: float) -> Vector3:
		var angle := from + u * wide
		var crimp := 0.5 + 0.5 * cos(angle * 32.0)
		var around := lerpf(-1.7, 3.0, v)
		var out := PIE - 0.0045 + cos(around) * (0.0062 + 0.0022 * crimp)
		return Vector3(sin(angle) * out, 0.0315 + sin(around) * (0.0038 + 0.0026 * crimp), cos(angle) * out),
		func(u: float, v: float) -> Color: return crust.lerp(Color("9c5b26"), 0.45 * (0.5 - 0.5 * cos((from + u * wide) * 32.0)) + 0.2 * v), "r0.65", where)
	mesh.skin(steps, 1, func(u: float, v: float) -> Vector3:
		var angle := from + u * wide
		var out := lerpf(PIE - 0.019, PIE - 0.004, v)
		return Vector3(sin(angle) * out, v * 0.029, cos(angle) * out), func(_u: float, v: float) -> Color: return crust.darkened(0.2 * (1.0 - v)), "r0.7", where)
	# Where it was cut, and where it was bitten.
	if not whole:
		for side: int in 2:
			_cut(mesh, kind, filling, crust, where, func(share: float) -> Vector2: return Vector2(lerpf(bitten, PIE - 0.009, share), from if side == 0 else to), 7, side == 1)
	if bitten > 0.001:
		_cut(mesh, kind, filling, crust, where, func(share: float) -> Vector2: return Vector2(bitten + 0.004 * absf(sin(share * 9.0)), lerpf(from, to, share)), 9, true)
	if kind == "cherry_pie":
		_cherry_top(mesh, at, from, to, bitten, whole, is_big)
	elif kind == "apple_pie":
		for i: int in ceili(wide / SLICE):
			var angle := from + (i + 0.5) * SLICE
			for out: float in [0.052, 0.074]:
				if out > bitten + 0.012:
					mesh.ball(Vector3(0.0035, 0.002, 0.016), at + Vector3(sin(angle) * out, _crown(kind, out, angle), cos(angle) * out), "#6b3512 r0.5", Vector3(0, rad_to_deg(angle) + (24 if out > 0.06 else -24), 0), 8)


static func _cut(mesh: DinerCounterMesh, kind: String, filling: Color, crust: Color, where: Transform3D, along: Callable, steps: int, flip: bool) -> void:
	const HEIGHTS: Array[float] = [0.0, 0.006, 0.0062, 0.018, 0.024, 0.0242, 1.0]
	mesh.skin(steps, HEIGHTS.size() - 1, func(u: float, v: float) -> Vector3:
		var spot: Vector2 = along.call(u)
		var top := _crown(kind, spot.x, spot.y)
		var tall := HEIGHTS[roundi(v * (HEIGHTS.size() - 1))]
		return Vector3(sin(spot.y) * spot.x, top if tall > 0.9 else minf(tall, top), cos(spot.y) * spot.x),
		func(u: float, v: float) -> Color:
			var row := roundi(v * (HEIGHTS.size() - 1))
			if row <= 1:
				return crust
			if kind == "lemon_pie" and row >= 5:
				return Color("fffaf0")
			if kind == "apple_pie" and row >= 5:
				return crust.lightened(0.2)
			return filling.darkened(0.3 * absf(sin(u * 14.0 + row * 2.0))) if kind != "lemon_pie" else filling,
		"r0.22" if kind != "apple_pie" else "r0.5", where, flip)


## Cherries in their syrup under a woven crust.
static func _cherry_top(mesh: DinerCounterMesh, at: Vector3, from: float, to: float, bitten: float, whole: bool, is_big: bool) -> void:
	var is_in := func(spot: Vector2, room: float) -> bool:
		var out := spot.length()
		if out < bitten + room or out > PIE - 0.013:
			return false
		if whole:
			return true
		var middle := (from + to) / 2.0
		var off := absf(angle_difference(middle, atan2(spot.x, spot.y)))
		return off < (to - from) / 2.0 and out * sin(minf((to - from) / 2.0 - off, PI / 2.0)) >= room
	for row: int in range(-6, 7):
		for column: int in range(-6, 7):
			var spot := Vector2(column * 0.0195 + (row % 2) * 0.0097, row * 0.0175)
			if (is_in.call(spot, 0.006) as bool) and posmod(row * 3 + column, 4) > (1 if is_big else 0):
				mesh.ball(Vector3(0.0165, 0.011, 0.0165), at + Vector3(spot.x, 0.0282, spot.y), "#8f0c18 r0.1", Vector3.ZERO, 5 if is_big else 8)
	for way: int in 2:
		for i: int in range(-4, 5):
			var strand: Array[Vector3] = []
			for step: int in range(-14, 16, 2 if is_big else 1):
				var along := step * 0.0076
				var spot := Vector2(i * 0.0235, along).rotated(0.4 + way * PI / 2.0)
				if step < 14 and (is_in.call(spot, 0.0035) as bool):
					var over := cos(along / 0.0235 * PI) * (1.0 if (i + way) % 2 == 0 else -1.0)
					strand.append(at + Vector3(spot.x, 0.0345 + 0.0016 * over, spot.y))
				elif strand.size() > 1:
					mesh.tube(strand, 0.0058, "#dba458 r0.6", 4 if is_big else 6)
					strand.clear()
				else:
					strand.clear()
