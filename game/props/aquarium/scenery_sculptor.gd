class_name Sculptor
extends RefCounted
## Makes what stands in the tanks and saves it in generated/. It takes a minute,
## so the game never runs it: run scripts/scenery after changing it.

const FOLDER := "res://game/props/aquarium/generated/"
const NAMES: Array[String] = ["ocean", "harbor", "reef", "kelp", "nine", "den"]

const PINK := Color("#ff5f8f")
const MAGENTA := Color("#d83a9c")
const VIOLET := Color("#8a5cf0")
const BLUE := Color("#3f7dff")
const TEAL := Color("#23c9b0")
const GREEN := Color("#6fe04a")
const YELLOW := Color("#ffd23a")
const ORANGE := Color("#ff8a2e")
const RED := Color("#ef4037")
const CREAM := Color("#e8d6ae")
const TAN := Color("#b98d5c")

var water := AABB()
var hollow := AABB()
var random := RandomNumberGenerator.new()
var ground := Clay.new() # Sand and mud.
var rock := Clay.new()
var coral := Clay.new() # Stiff growing things, and things people lost.
var soft := Clay.new() # Things that sway.
var things := Clay.new()

var _bumps := FastNoiseLite.new()
var _patches := FastNoiseLite.new()
var _solid: TriangleMesh
var _glass: Array = []


func make(id: String) -> ArrayMesh:
	var facts: Dictionary = SeaLife.tanks()[id]
	water = SeaLife.box(facts)
	_glass = facts.glass
	if facts.has("hollows"):
		hollow = SeaLife.box(facts.hollows[0])
	random.seed = hash(id)
	_bumps.seed = 7
	_bumps.frequency = 0.45
	_bumps.fractal_octaves = 2
	_patches.seed = 21
	_patches.frequency = 1.1
	_patches.fractal_octaves = 3
	call("_" + id)
	for clay: Clay in [ground, rock, coral, things, soft]:
		_trim(clay)
	_shade()
	for clay: Clay in [ground, rock, coral, things, soft]:
		for i: int in clay.points.size():
			if not clay.points[i].is_finite() or not clay.normals[i].is_finite() or clay.normals[i].length_squared() < 0.5:
				push_error("%s: a broken corner at %s, normal %s" % [id, clay.points[i], clay.normals[i]])
				break
	var mesh := ArrayMesh.new()
	ground.add_to(mesh, "ground")
	rock.add_to(mesh, "rock")
	coral.add_to(mesh, "coral")
	things.add_to(mesh, "things")
	soft.add_to(mesh, "soft")
	return mesh


## Nothing may reach through the glass or into the tunnel.
func _trim(clay: Clay) -> void:
	var room := water.grow(-0.004)
	room = room.expand(Vector3(water.get_center().x, water.position.y - 0.02, water.get_center().z))
	var outside := PackedByteArray()
	outside.resize(clay.points.size())
	for i: int in clay.points.size():
		var at := clay.points[i]
		var inside := at.clamp(room.position, room.end)
		if hollow.size.x > 0.0 and hollow.has_point(inside):
			var up := hollow.end.y - inside.y
			var north := inside.z - hollow.position.z
			var south := hollow.end.z - inside.z
			if up < north and up < south:
				inside.y = hollow.end.y + 0.004
			else:
				inside.z = hollow.position.z - 0.004 if north < south else hollow.end.z + 0.004
		clay.points[i] = inside
		if inside.distance_to(at) > 0.1:
			outside[i] = 1
	var kept := PackedInt32Array()
	for i: int in range(0, clay.indices.size(), 3):
		if outside[clay.indices[i]] + outside[clay.indices[i + 1]] + outside[clay.indices[i + 2]] < 3:
			kept.append_array(clay.indices.slice(i, i + 3))
	clay.indices = kept


# --- Ground ---

## Sand that rises gently to `bank` at the closed sides.
func _height(x: float, z: float, bank: float, relief: float) -> float:
	var edge := 9.0
	if "west" not in _glass:
		edge = minf(edge, x - water.position.x)
	if "east" not in _glass:
		edge = minf(edge, water.end.x - x)
	if "north" not in _glass:
		edge = minf(edge, z - water.position.z)
	if "south" not in _glass:
		edge = minf(edge, water.end.z - z)
	var rise := smoothstep(1.4, 0.0, edge)
	var hills := (_bumps.get_noise_2d(x, z) * 0.5 + 0.5) * relief
	return water.position.y + lerpf(hills, bank, rise * rise)


func _lay(step: float, bank: float, relief: float, color: Color, dark: Color, rocks: Rockwork = null, map := Clay.SAND) -> void:
	var bands: Array[Vector2] = [Vector2(water.position.z, water.end.z)]
	if hollow.size.x > 0.0:
		bands = [Vector2(water.position.z, hollow.position.z), Vector2(hollow.end.z, water.end.z)]
	for band: Vector2 in bands:
		var across := ceili(water.size.x / step)
		var down := maxi(ceili((band.y - band.x) / step), 2)
		ground.pen(color, 0.0, map, 0.7)
		ground.patch(across, down, func(u: float, v: float) -> Vector3:
				var x := water.position.x + u * water.size.x
				var z := lerpf(band.x, band.y, v)
				var y := _height(x, z, bank, relief)
				if rocks != null: # Sand drifts up against rock.
					var near := rocks.distance(Vector3(x, y + 0.12, z))
					y += 0.16 * exp(-maxf(near, 0.0) * 3.0)
				return Vector3(x, y, z),
				Vector3.ZERO,
				func(u: float, v: float) -> Color:
					var x := water.position.x + u * water.size.x
					var z := lerpf(band.x, band.y, v)
					var edge := minf(minf(x - water.position.x, water.end.x - x), minf(z - water.position.z, water.end.z - z))
					var much := clampf(_patches.get_noise_2d(x, z) * 1.2 + 0.4, 0.0, 1.0) * smoothstep(0.0, 0.6, edge)
					return Color(color.lerp(dark, much), 0.0), Vector3.UP)
		_cut_edge(ground.points.size() - (across + 1) * (down + 1), across + 1, down + 1, dark, band)


## Where sand lies against glass you see into it, so its edge gets a face.
func _cut_edge(first: int, across: int, down: int, color: Color, band: Vector2) -> void:
	var edges: Array[Array] = []
	if "east" in _glass:
		edges.append([range(across - 1, across * down, across), Vector3.RIGHT])
	if "west" in _glass:
		edges.append([range(0, across * down, across), Vector3.LEFT])
	if band.x > water.position.z or "north" in _glass:
		edges.append([range(0, across), Vector3.FORWARD])
	if band.y < water.end.z or "south" in _glass:
		edges.append([range(across * (down - 1), across * down), Vector3.BACK])
	ground.pen(color, 0.0, Clay.SAND, 2.0)
	for edge: Array in edges:
		var before := -1
		for i: int in edge[0]:
			var top := ground.points[first + i]
			var here := ground.corner(top, edge[1], color.lightened(0.1))
			ground.corner(Vector3(top.x, water.position.y - 0.02, top.z), edge[1], color.darkened(0.45))
			if before >= 0:
				ground.triangle(before, here, here + 1)
				ground.triangle(before, here + 1, before + 1)
			before = here


func _limit(sides: float) -> Callable:
	return func(p: Vector3) -> float:
		var d := -9.0
		if "west" in _glass:
			d = maxf(d, water.position.x + sides - p.x)
		if "east" in _glass:
			d = maxf(d, p.x - water.end.x + sides)
		if "north" in _glass:
			d = maxf(d, water.position.z + sides - p.z)
		if "south" in _glass:
			d = maxf(d, p.z - water.end.z + sides)
		if hollow.size.x > 0.0:
			var dry := hollow.grow(0.03)
			d = maxf(d, minf(minf(p.z - dry.position.z, dry.end.z - p.z), dry.end.y - p.y))
		return d


## Extra rock against the closed sides, so that no gap shows the wall behind.
func _thick(much: float) -> Callable:
	return func(p: Vector3) -> float:
		var edge := 9.0
		if "west" not in _glass:
			edge = minf(edge, p.x - water.position.x)
		if "east" not in _glass:
			edge = minf(edge, water.end.x - p.x)
		if "north" not in _glass:
			edge = minf(edge, p.z - water.position.z)
		if "south" not in _glass:
			edge = minf(edge, water.end.z - p.z)
		return much * smoothstep(0.6, 0.0, edge)


## Stone, with crusts of living color where the light falls.
func _stone(base: Color, crusts: Array[Color], much: float) -> Callable:
	return func(p: Vector3, normal: Vector3) -> Array:
		var color := base.lerp(base.darkened(0.45), clampf(_patches.get_noise_3dv(p * 0.8) + 0.4, 0.0, 1.0))
		color = color.lerp(base.lightened(0.18), clampf(normal.y, 0.0, 1.0) * 0.5)
		var glow := 0.0
		for i: int in crusts.size():
			var spot := _patches.get_noise_3dv(p * (0.9 + 0.17 * i) + Vector3.ONE * (31.7 * (i + 1)))
			var amount := smoothstep(0.42 - much * 0.42, 0.55 - much * 0.36, spot) * (0.45 + 0.55 * clampf(normal.y + 0.5, 0.0, 1.0))
			color = color.lerp(crusts[i], amount * 0.8)
			glow = lerpf(glow, 0.16, amount)
		return [color, glow]


func _wanted(bank: float, relief: float) -> Callable:
	return func(p: Vector3) -> bool: return p.y > _height(p.x, p.z, bank, relief) - 0.12


## Call when rock and ground are done: `_drop` and `_cast` need them.
func _set_solid() -> void:
	var faces := rock.faces()
	faces.append_array(ground.faces())
	_solid = TriangleMesh.new()
	_solid.create_from_faces(faces)


## [point, normal] below a place, or empty.
func _drop(x: float, z: float, from := INF) -> Array:
	return _cast(Vector3(x, minf(from, water.end.y - 0.01), z), Vector3.DOWN)


func _cast(from: Vector3, way: Vector3) -> Array:
	var hit := _solid.intersect_ray(from, way.normalized())
	if hit.is_empty():
		return []
	var normal: Vector3 = hit.normal
	return [hit.position, normal if normal.dot(way) < 0.0 else -normal]


## Places on what is solid, seen from outside the glass, no closer than `apart`.
func _scatter(count: int, eye: Callable, apart: float, taken: Array[Vector3], fits: Callable) -> Array[Array]:
	var result: Array[Array] = []
	for attempt: int in count * 40:
		if result.size() >= count:
			break
		var ray: Array = eye.call()
		var hit := _cast(ray[0], ray[1])
		if hit.is_empty():
			continue
		var at: Vector3 = hit[0]
		if not water.grow(-0.04).has_point(at) or not fits.call(at, hit[1]):
			continue
		if taken.any(func(other: Vector3) -> bool: return other.distance_squared_to(at) < apart * apart):
			continue
		taken.append(at)
		result.append(hit)
	return result


func _pick(from: Array) -> Variant:
	return from[random.randi() % from.size()]


# --- Light ---

## Works out how open each corner is to the light, so that cracks go dark.
func _shade() -> void:
	var faces := PackedVector3Array()
	for clay: Clay in [ground, rock, coral, things]:
		faces.append_array(clay.faces())
	var solid := TriangleMesh.new()
	if faces.is_empty() or not solid.create_from_faces(faces):
		return
	const RAYS := 20
	var ways := PackedVector3Array()
	for i: int in RAYS: # Even over a ball.
		var y := 1.0 - 2.0 * (i + 0.5) / RAYS
		var r := sqrt(1.0 - y * y)
		ways.append(Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r))
	var reach := clampf(water.size.y * 0.16, 0.35, 1.0)
	for clay: Clay in [ground, rock, coral, things, soft]:
		var gap := 0.012 if clay != soft else 0.03
		for i: int in clay.points.size():
			var normal := clay.normals[i]
			var from := clay.points[i] + normal * gap
			var open := 0.0
			for way: Vector3 in ways:
				var hit := solid.intersect_ray(from, (normal * 1.02 + way).normalized())
				open += 1.0 if hit.is_empty() else minf(from.distance_to(hit.position) / reach, 1.0)
			open /= RAYS
			var above := 0.0
			for k: int in 5:
				var lean := Vector3(cos(k * TAU / 5.0), 2.6, sin(k * TAU / 5.0))
				var hit := solid.intersect_ray(from + Vector3(0, gap, 0), lean.normalized())
				above += 1.0 if hit.is_empty() else minf(from.distance_to(hit.position) / 2.5, 0.8)
			above /= 5.0
			var state := clay.states[i]
			state.x = pow(open, 1.25) * (0.45 + 0.55 * above)
			clay.states[i] = state


# --- The tanks ---

func _reef() -> void:
	var rocks := Rockwork.new(3, 0.8)
	rocks.limit = _limit(0.12)
	rocks.extra = _thick(0.22)
	rocks.lumps = 0.16
	rocks.pits = 0.075
	rocks.melt = 0.18
	var b := water.position.y
	# Two shoulders and a low saddle between, so the eye finds open water.
	rocks.block(Vector3(-19.5, b + 0.7, -4.4), Vector3(0.75, 1.6, 0.8), Vector3(0, 0.2, 0.1))
	rocks.block(Vector3(-19.0, b + 0.3, -3.6), Vector3(0.75, 0.95, 0.6), Vector3(0.1, 0.4, 0))
	rocks.block(Vector3(-18.1, b + 0.0, -4.35), Vector3(0.55, 0.7, 0.45), Vector3(0, 0.3, 0.2))
	rocks.block(Vector3(-19.4, b + 0.2, -2.3), Vector3(0.6, 0.85, 0.75), Vector3(0, -0.2, 0.05))
	rocks.block(Vector3(-18.4, b - 0.05, -2.35), Vector3(0.42, 0.38, 0.4), Vector3(0, 0.5, 0.1))
	rocks.block(Vector3(-19.5, b + 0.1, -1.0), Vector3(0.5, 0.65, 0.7), Vector3(0, 0.1, 0))
	rocks.block(Vector3(-18.45, b + 0.05, -0.32), Vector3(0.55, 0.45, 0.5), Vector3(0, -0.3, 0))
	rocks.block(Vector3(-19.45, b + 0.8, 0.85), Vector3(0.75, 1.45, 0.75), Vector3(0.05, 0.3, 0.06))
	rocks.block(Vector3(-18.4, b + 0.1, 1.0), Vector3(0.6, 0.75, 0.5), Vector3(0.1, 0.2, 0.1))
	rocks.block(Vector3(-19.1, b + 1.62, 0.55), Vector3(0.62, 0.16, 0.5), Vector3(0.1, 0.5, -0.15), 0.08)
	rocks.block(Vector3(-19.1, b + 1.5, -4.0), Vector3(0.7, 0.17, 0.55), Vector3(-0.1, 0.3, -0.12), 0.08)
	rocks.hole(Vector3(-18.45, 4.98, -3.62), Vector3(0.7, 0.17, 0.19))
	rocks.hole(Vector3(-18.95, 4.72, -1.55), Vector3(0.55, 0.26, 0.3))
	var crusts: Array[Color] = [Color("#b0567c"), Color("#7d4f9c"), Color("#c98a3c"), Color("#4d8f63")]
	rock.pen(TAN, 0.0, Clay.ROCK, 1.3)
	rocks.skin(rock, water, 0.085, _wanted(0.22, 0.12), _stone(Color("#8d7f6c"), crusts, 0.62))
	_lay(0.17, 0.22, 0.12, Color("#f0e2c0"), Color("#d8c39a"), rocks)
	_set_solid()
	var taken: Array[Vector3] = [Vector3(-18.0, 4.98, -3.62)]
	var anemone := _drop(-18.2, -0.3)
	taken.append(anemone[0])
	Corals.anemone(soft, random, anemone[0], Vector3(0.25, 1, 0), 0.62, Color("#c98f6a"), Color("#e07be8"), 190)
	Corals.anemone(soft, random, (_drop(-18.35, 0.2) as Array)[0], Vector3(0.2, 1, 0.1), 0.34, Color("#5fae6a"), Color("#c8ff7a"), 80)
	taken.append((_drop(-18.35, 0.2) as Array)[0])
	# The ones the eye goes to first.
	for hero: Array in [[-18.05, -4.2, 0.8, "#efb04e"], [-18.25, 0.95, 0.85, "#5cc7a4"], [-18.95, -2.35, 0.8, "#c77bea"], [-17.7, -2.05, 0.42, "#6f8ff5"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.table(coral, random, hit[0], hit[1], hero[2], Color(String(hero[3])))
	for hero: Array in [[-17.75, -2.7, 0.52, "#8fbf4a"], [-17.75, 0.75, 0.4, "#e09a4a"], [-18.5, -1.35, 0.34, "#59c48a"], [-18.35, -2.3, 0.42, "#d8628a"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.brain(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP).normalized(), hero[2], Color(String(hero[3])))
	for hero: Array in [[-19.2, -3.1, 0.95, "#ef4b7d", 1.25], [-19.0, 1.05, 0.62, "#ff9a3a", 1.7], [-18.75, -1.9, 0.62, "#a45cf0", 1.45]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.fan(soft, random, hit[0], Vector3(0.12, 1, 0), hero[2], Color(String(hero[3])), hero[4], 13)
	for hero: Array in [[-18.0, -1.75, 0.5, "#ffc53a"], [-18.75, -3.35, 0.42, "#c07bff"], [-17.75, 0.25, 0.36, "#ff6a4a"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.pipes(coral, random, hit[0], ((hit[1] as Vector3) * 0.4 + Vector3.UP).normalized(), hero[2], Color(String(hero[3])))
	var toadstool := _drop(-17.95, -3.15)
	taken.append(toadstool[0])
	Corals.toadstool(coral, random, soft, toadstool[0], Vector3.UP, 0.42, Color("#e6cf8c"))
	var clam := _drop(-17.72, -1.0)
	taken.append(clam[0])
	Corals.clam(coral, soft, (clam[0] as Vector3) + Vector3(0, 0.02, 0), Vector3(0.45, 1, 0), PI / 2.0, 0.4, Color("#2f8cff"))
	for hero: Array in [[-18.9, -4.1, 0.5, "#5f8dff"], [-19.0, 0.35, 0.46, "#c86cf5"], [-19.25, -4.45, 0.4, "#ff7f9f"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.branching(coral, random, hit[0], Vector3(0.15, 1, 0), hero[2], Color(String(hero[3])), 4)
	# Then everything else, crowding in.
	var eye := func() -> Array:
		var from := Vector3(-16.6, random.randf_range(5.2, 7.1), random.randf_range(-4.7, 1.3))
		return [from, Vector3(-19.4, random.randf_range(4.5, 6.3), from.z + random.randf_range(-0.8, 0.8)) - from]
	var kinds := func(_at: Vector3, _normal: Vector3) -> bool: return true
	var on_rock := func(at: Vector3, normal: Vector3) -> bool: return normal.y > -0.2 and at.y > water.position.y + 0.2
	var branches: Array = [Color("#4f86ff"), Color("#c65cf0"), Color("#46cf9a"), Color("#f0a83c"), Color("#ff6f91"), Color("#a9d84a")]
	var blunt: Array = [Color("#ff7fa6"), Color("#d9b34a"), Color("#7c6cf2"), Color("#54c06a"), Color("#e8743c")]
	for hit: Array in _scatter(14, eye, 0.3, taken, on_rock):
		Corals.branching(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP * 0.8).normalized(), random.randf_range(0.26, 0.42), _pick(branches), 3)
	for hit: Array in _scatter(15, eye, 0.25, taken, on_rock):
		Corals.fingers(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP * 0.6).normalized(), random.randf_range(0.22, 0.4), _pick(blunt), 20)
	for hit: Array in _scatter(9, eye, 0.24, taken, on_rock):
		Corals.lettuce(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP * 0.5).normalized(), random.randf_range(0.26, 0.42), _pick([Color("#9a6cf0"), Color("#5fbf72"), Color("#e88a5a"), Color("#4fa8e0")]))
	for hit: Array in _scatter(12, eye, 0.18, taken, kinds):
		Corals.brain(coral, random, hit[0], hit[1], random.randf_range(0.14, 0.26), _pick([Color("#79c94f"), Color("#e0a13f"), Color("#d86fa5"), Color("#48b7a8"), Color("#b8e05a")]))
	for hit: Array in _scatter(6, eye, 0.2, taken, on_rock):
		Corals.whips(soft, random, hit[0], ((hit[1] as Vector3) + Vector3.UP).normalized(), random.randf_range(0.35, 0.55), _pick([RED, YELLOW, Color("#f07bd0")]), 7)
	for spot: int in 5:
		var near: Array[Array] = _scatter(1, eye, 0.16, taken, on_rock)
		if near.is_empty():
			continue
		var middle: Vector3 = near[0][0]
		var normal: Vector3 = near[0][1]
		var one := func() -> Array:
			return _cast(middle + normal * 0.25 + Corals.spread(random, 0.13), -normal)
		Corals.buttons(coral, random, one, 26, _pick([GREEN, TEAL, ORANGE, Color("#ff4f7a")]), _pick([ORANGE, YELLOW, BLUE, MAGENTA]))
	var star := _drop(-17.6, -1.45)
	Corals.starfish(coral, (star[0] as Vector3) + (star[1] as Vector3) * 0.01, star[1], 0.4, 0.2, Color("#2f62e0"))


func _ocean() -> void:
	var rocks := Rockwork.new(11, 1.7)
	rocks.limit = _limit(0.35)
	rocks.extra = _thick(0.5)
	rocks.lumps = 0.42
	rocks.pits = 0.15
	rocks.melt = 0.35
	var b := water.position.y
	# West: a stack that climbs from the ledge almost to the upper floor.
	rocks.block(Vector3(-7.2, b + 1.5, 14.6), Vector3(2.0, 3.2, 1.2), Vector3(0, 0.2, 0.05), 0.3)
	rocks.block(Vector3(-6.7, b + 4.9, 14.6), Vector3(1.0, 1.3, 0.9), Vector3(0.1, 0.5, 0.1), 0.25)
	rocks.block(Vector3(-4.2, b + 0.8, 14.6), Vector3(1.8, 1.7, 0.9), Vector3(0, -0.1, 0.1), 0.3)
	rocks.block(Vector3(-7.4, b + 3.05, 12.2), Vector3(1.4, 0.42, 1.9), Vector3(0.06, 0.1, -0.08), 0.2)
	rocks.block(Vector3(-7.4, b + 1.2, 9.4), Vector3(0.9, 1.9, 1.0), Vector3(0.1, 0.4, 0), 0.25)
	rocks.block(Vector3(-5.6, b + 0.2, 9.6), Vector3(1.4, 0.65, 0.75), Vector3(0, 0.25, 0.06), 0.2)
	rocks.block(Vector3(-3.6, b + 0.0, 9.95), Vector3(1.0, 0.42, 0.45), Vector3(0, 0.1, 0), 0.16)
	# The ledge behind the tunnel runs on to the east, lower.
	rocks.block(Vector3(-0.8, b + 0.6, 15.05), Vector3(2.6, 1.3, 0.65), Vector3(0, 0.05, 0), 0.25)
	rocks.block(Vector3(3.7, b + 0.9, 14.65), Vector3(1.7, 1.7, 0.75), Vector3(0, -0.08, -0.05), 0.3)
	rocks.block(Vector3(6.9, b + 1.2, 14.5), Vector3(1.7, 2.6, 1.05), Vector3(0, -0.3, 0), 0.3)
	rocks.block(Vector3(7.5, b + 0.4, 9.9), Vector3(0.9, 1.0, 0.8), Vector3(0, 0.4, 0), 0.2)
	rocks.block(Vector3(5.5, b + 0.0, 10.1), Vector3(1.1, 0.4, 0.4), Vector3(0, -0.15, 0), 0.15)
	rocks.block(Vector3(1.5, b - 0.02, 10.2), Vector3(0.7, 0.28, 0.32), Vector3(0, 0.3, 0), 0.12)
	rocks.block(Vector3(-6.3, b + 0.0, 7.8), Vector3(0.55, 0.42, 0.4), Vector3(0, 0.3, 0.1), 0.15)
	var crusts: Array[Color] = [Color("#94506e"), Color("#6b5a8c"), Color("#a8803e"), Color("#4a7f68")]
	rock.pen(TAN, 0.0, Clay.ROCK, 0.7)
	rocks.skin(rock, water, 0.155, _wanted(0.35, 0.2), _stone(Color("#8a8474"), crusts, 0.42))
	_lay(0.26, 0.35, 0.2, Color("#efe3c4"), Color("#d3c096"), rocks)
	_set_solid()
	var taken: Array[Vector3] = []
	for hero: Array in [[-6.2, 14.0, 1.5, "#e2487e", 0.15], [-5.3, 9.45, 1.15, "#c84fd0", 0.1], [-7.0, 9.0, 1.2, "#ff8f3a", 0.35], [3.4, 13.9, 1.3, "#e2487e", -0.1], [6.3, 13.8, 1.4, "#b85cf0", -0.3],
			[-3.3, 13.95, 1.2, "#ff8f3a", 0.0], [6.9, 9.6, 0.95, "#ef5a6a", -0.3], [-6.8, 12.1, 1.1, "#d14fb8", 0.2], [-0.7, 14.4, 1.0, "#ffb13a", 0.1], [5.2, 9.95, 0.7, "#c84fd0", 0.0]]:
		var hit := _drop(hero[0], hero[1])
		if hit.is_empty():
			continue
		taken.append(hit[0])
		Corals.fan(soft, random, hit[0], Vector3(0, 1, -0.1), hero[2], Color(String(hero[3])), hero[4], 13)
	for hero: Array in [[-4.6, 9.4, 1.15, "#5d8fe8"], [-7.0, 13.2, 1.5, "#4fb59a"], [-5.6, 11.6, 1.2, "#b07be8"], [2.4, 14.1, 1.2, "#e8a94f"], [7.1, 13.7, 1.3, "#5d8fe8"], [-2.0, 14.2, 1.1, "#4fb59a"]]:
		var hit := _drop(hero[0], hero[1])
		if hit.is_empty():
			continue
		taken.append(hit[0])
		Corals.table(coral, random, hit[0], hit[1], hero[2], Color(String(hero[3])))
	for hero: Array in [[-3.4, 9.75, 0.75, "#9ab84f"], [-6.0, 8.35, 0.55, "#c9824a"], [7.0, 10.1, 0.7, "#7db86a"], [1.5, 10.05, 0.5, "#c77a9a"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.brain(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP * 2.0).normalized(), hero[2], Color(String(hero[3])))
	for hero: Array in [[-6.4, 9.7, 0.9, "#ffc84a"], [6.2, 10.1, 0.7, "#b58aff"], [-1.6, 14.3, 1.0, "#ff8a5a"], [4.6, 13.8, 0.9, "#ffc84a"], [-5.0, 13.9, 1.0, "#b58aff"]]:
		var hit := _drop(hero[0], hero[1])
		taken.append(hit[0])
		Corals.pipes(coral, random, hit[0], Vector3.UP, hero[2], Color(String(hero[3])))
	var eye := func() -> Array:
		var from := Vector3(random.randf_range(-7.6, 7.6), random.randf_range(2.5, 7.0), 7.0)
		return [from, Vector3(from.x + random.randf_range(-1.5, 1.5), random.randf_range(0.3, 5.5), 14.4) - from]
	var on_rock := func(at: Vector3, normal: Vector3) -> bool:
		return normal.y > -0.1 and at.y > water.position.y + 0.32 and not hollow.grow(0.2).has_point(at) \
				and not (absf(at.x - 0.9) < 1.5 and at.z > 12.9 and at.y < 2.2) # The bed is there.
	for hit: Array in _scatter(15, eye, 0.5, taken, on_rock):
		Corals.branching(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP).normalized(), random.randf_range(0.45, 0.8), _pick([Color("#5a86f0"), Color("#d97fc0"), Color("#e6b04a"), Color("#58c09a")]), 3)
	for hit: Array in _scatter(14, eye, 0.45, taken, on_rock):
		Corals.fingers(coral, random, hit[0], ((hit[1] as Vector3) + Vector3.UP).normalized(), random.randf_range(0.4, 0.7), _pick([Color("#e8839a"), Color("#d9b34a"), Color("#8a7cf0"), Color("#5fb873")]), 20)
	for hit: Array in _scatter(8, eye, 0.4, taken, on_rock):
		Corals.whips(soft, random, hit[0], ((hit[1] as Vector3) + Vector3.UP).normalized(), random.randf_range(0.8, 1.4), _pick([RED, YELLOW, Color("#f07bd0")]), 9)
	for hit: Array in _scatter(10, eye, 0.35, taken, on_rock):
		Corals.brain(coral, random, hit[0], hit[1], random.randf_range(0.3, 0.55), _pick([Color("#79b94f"), Color("#d0a13f"), Color("#c86f95"), Color("#48a7a8")]))
	for at: Vector2 in [Vector2(-2.0, 8.4), Vector2(4.6, 8.6), Vector2(-2.4, 13.5)]:
		var hit := _drop(at.x, at.y)
		Corals.starfish(coral, hit[0], hit[1], at.x, 0.3, Color("#e0703a") if at.x < 1.0 else Color("#b83a5a"))
	for at: Vector2 in [Vector2(0.9, 8.1), Vector2(-3.4, 7.7), Vector2(5.6, 7.9), Vector2(2.2, 9.5)]:
		var hit := _drop(at.x, at.y)
		Corals.whelk(coral, hit[0], hit[1], at.x * 3.0, 0.16, Color("#e8c9a0"))
	_call_panel(Vector3(3.3, 0.0, 9.2))
	_bed(Vector3(0.9, 0.0, 13.68))


## The post an elevator is called from, up to its waist in sand, with the
## button for down still lit. Nothing else of the elevator is here.
func _call_panel(at: Vector3) -> void:
	var hit := _drop(at.x, at.z)
	var place := Transform3D(Basis.from_euler(Vector3(-0.1, PI + 0.28, 0.13)), (hit[0] as Vector3) + Vector3(0, -0.12, 0))
	things.pen(Color("#c0924c"), 0.0, Clay.PLAIN, 1.0)
	things.absorb(Blocks.rounded_mesh(Vector3(0.25, 1.36, 0.12), 0.03, "metal"), place * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.31, 0.05, 0.18), 0.02, "metal"), place * Transform3D(Basis.IDENTITY, Vector3(0, 1.32, 0)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.22, 0.05, 0.1), 0.02, "metal"), place * Transform3D(Basis.IDENTITY, Vector3(0, 1.36, 0)))
	things.pen(Color("#3b3f3a"), 0.0, Clay.PLAIN, 1.0)
	things.absorb(Blocks.rounded_mesh(Vector3(0.18, 0.42, 0.02), 0.008, "metal"), place * Transform3D(Basis.IDENTITY, Vector3(0, 1.06, 0.06)))
	var across := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	for up: bool in [true, false]:
		var middle := Vector3(0, 1.15 if up else 0.97, 0.071)
		things.pen(Color("#c79a52"), 0.0, Clay.PLAIN, 0.5)
		things.absorb(Shapes.lathe([Vector2(0, -0.01), Vector2(0.062, -0.01), Vector2(0.062, 0.012), Vector2(0.05, 0.018)], null, 20), place * Transform3D(Basis.IDENTITY, middle) * across)
		things.pen(Color("#6b6a5c") if up else Color("#ffb347"), 0.0 if up else 2.7, Clay.PLAIN, 0.2)
		things.absorb(Shapes.lathe([Vector2(0, 0.006), Vector2(0.049, 0.004), Vector2(0.046, 0.016), Vector2(0, 0.02)], null, 20), place * Transform3D(Basis.IDENTITY, middle) * across)
		things.pen(Color("#1c1a14"), 0.0, Clay.PLAIN, 0.2)
		var way := 1.0 if up else -1.0
		things.absorb(Shapes.prism([Vector2(-0.022, -0.014 * way), Vector2(0.022, -0.014 * way), Vector2(0, 0.022 * way)], 0.004, null), place * Transform3D(Basis.IDENTITY, middle + Vector3(0, 0, 0.021)))
	_grow_on(things, Color("#5f7a56"), 0.45)


## Weed and silt over things people lost: thicker on top and in patches.
func _grow_on(clay: Clay, color: Color, much: float) -> void:
	for i: int in clay.points.size():
		if clay.states[i].y > 1.0: # Lit things stay clean.
			continue
		var spot := clampf(_patches.get_noise_3dv(clay.points[i] * 2.6) * 1.6 + clay.normals[i].y * 0.35 + 0.1, 0.0, 1.0)
		var old := clay.colors[i]
		clay.colors[i] = Color(old.lerp(color, spot * much * 1.6), old.a) if spot * much * 1.6 < 1.0 else Color(color, old.a)


## A brass bed on the far side of the tunnel, made up with sand.
func _bed(at: Vector3) -> void:
	var hit := _drop(at.x, at.z)
	var place := Transform3D(Basis.from_euler(Vector3(0.05, PI / 2.0 + 0.12, -0.09)), Vector3(at.x, (hit[0] as Vector3).y - 0.16, at.z))
	things.pen(Color("#c79a52"), 0.0, Clay.PLAIN, 1.0)
	for end: float in [-1.0, 1.0]:
		var tall := 1.15 if end < 0.0 else 0.8
		var z := end * 0.98
		var posts: Array[Vector3] = [Vector3(-0.5, 0, z), Vector3(-0.5, tall * 0.85, z), Vector3(-0.42, tall, z), Vector3(0.42, tall, z), Vector3(0.5, tall * 0.85, z), Vector3(0.5, 0, z)]
		var path := PackedVector3Array()
		for p: Vector3 in posts:
			path.append(place * p)
		things.tube(path, [0.026, 0.026, 0.026, 0.026, 0.026, 0.026], 8)
		things.tube([place * Vector3(-0.5, 0.42, z), place * Vector3(0.5, 0.42, z)], [0.016, 0.016], 6)
		for bar: int in 6:
			var x := -0.36 + bar * 0.144
			things.tube([place * Vector3(x, 0.42, z), place * Vector3(x, tall, z)], [0.01, 0.01], 5)
		for side: float in [-0.5, 0.5]:
			things.absorb(Shapes.sphere(Vector3.ONE * 0.085, null, 10), place * Transform3D(Basis.IDENTITY, Vector3(side * 0.93, tall + 0.02, z)))
	things.pen(Color("#d8d2bd"), 0.0, Clay.PLAIN, 1.0)
	things.patch(16, 18, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 1.04
			var z := (v - 0.5) * 1.9
			var pillow := 0.1 * exp(-pow((z + 0.72) / 0.2, 2.0)) * exp(-pow(x / 0.36, 4.0))
			var sag := -0.05 * cos(x * 2.8) * cos(z * 1.5)
			var hang := -0.34 * pow(clampf((absf(x) - 0.44) / 0.08, 0.0, 1.0), 2.0)
			return place * Vector3(x, 0.52 + pillow + sag + hang + _bumps.get_noise_2d(x * 7.0, z * 7.0) * 0.03, z), Vector3.ZERO, Callable(), Vector3.UP)
	_grow_on(things, Color("#7a8a62"), 0.4)


func _harbor() -> void:
	var rocks := Rockwork.new(17, 0.6)
	rocks.limit = _limit(0.1)
	rocks.lumps = 0.09
	rocks.pits = 0.05
	rocks.melt = 0.08
	var b := water.position.y
	for i: int in 13:
		var z: float = [4.3, 4.7, 5.0, 7.2, 7.6, 10.5, 10.9, 11.3, 13.2, 13.7, 13.5, 8.9, 12.6][i]
		var half := Vector3(random.randf_range(0.18, 0.4), random.randf_range(0.14, 0.3), random.randf_range(0.2, 0.42))
		rocks.block(Vector3(random.randf_range(-19.4, -18.1), b + 0.1, z), half, Corals.spread(random, 0.5), 0.05)
	rock.pen(TAN, 0.0, Clay.ROCK, 1.2)
	rocks.skin(rock, AABB(water.position, Vector3(water.size.x, 1.0, water.size.z)), 0.075, _wanted(0.12, 0.14), _stone(Color("#71695a"), [Color("#5c6b34"), Color("#4a4238")], 0.5))
	_lay(0.17, 0.12, 0.14, Color("#8a7a5a"), Color("#5f573f"), rocks)
	_set_solid()
	# What is left of a pier.
	for post: Array in [[-18.95, 4.75, 9.0, 0.17, 0.03], [-18.2, 5.6, 1.75, 0.16, -0.12], [-19.05, 7.3, 9.0, 0.18, 0.02], [-18.35, 8.05, 1.1, 0.17, 0.1], [-19.0, 10.35, 9.0, 0.17, -0.03], [-18.3, 11.0, 2.05, 0.16, 0.08], [-18.9, 13.3, 9.0, 0.18, 0.02]]:
		_piling(Vector3(post[0], b - 0.1, post[1]), minf(post[2], water.size.y + 0.1), post[3], post[4])
	things.pen(Color("#5d4a34"), 0.0, Clay.ROCK, 1.4)
	things.absorb(Blocks.rounded_mesh(Vector3(0.12, 0.2, 5.9), 0.03, "wood"), Transform3D(Basis.from_euler(Vector3(0.035, 0, 0.1)), Vector3(-19.15, b + 2.02, 7.6)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.1, 0.17, 3.1), 0.03, "wood"), Transform3D(Basis.from_euler(Vector3(-0.3, 0.12, 0.2)), Vector3(-18.9, b + 0.95, 11.9)))
	_typewriter(_on_ground(-17.95, 7.0, -0.045, Vector3(0.12, 1.25, 0.16)))
	_cart(_on_ground(-18.35, 9.6, -0.14, Vector3(-0.2, 0.75, 0.42)))
	_tire(_on_ground(-18.4, 12.3, 0.05, Vector3(1.15, 0.4, 0.2)))
	for bottle: Array in [[-17.85, 5.1, "#4f7d4a", 1.35], [-17.75, 8.25, "#8fb0a0", 1.5], [-17.9, 11.55, "#7a4a24", 1.2], [-18.1, 6.3, "#9ab8b0", 0.35], [-17.8, 13.0, "#4f7d4a", 1.45], [-18.6, 8.6, "#7a4a24", 1.4]]:
		things.pen(Color(String(bottle[2])), 0.0, Clay.PLAIN, 0.8)
		var at := _on_ground(bottle[0], bottle[1], 0.02, Vector3(bottle[3], float(bottle[1]) * 3.0, 0))
		things.absorb(Shapes.lathe([Vector2(0, -0.12), Vector2(0.036, -0.12), Vector2(0.038, 0.04), Vector2(0.03, 0.075), Vector2(0.013, 0.1), Vector2(0.013, 0.15), Vector2(0.016, 0.152), Vector2(0.016, 0.165), Vector2(0, 0.165)], null, 12), at)
	_grow_on(things, Color("#5b6236"), 0.42)
	var eye := func() -> Array:
		return [Vector3(random.randf_range(-19.6, -17.6), 7.0, random.randf_range(4.2, 13.8)), Vector3.DOWN]
	var taken: Array[Vector3] = []
	var open := func(at: Vector3, normal: Vector3) -> bool:
		return normal.y > 0.7 and absf(at.z - 7.0) > 0.3 and absf(at.z - 9.6) > 0.55
	for hit: Array in _scatter(24, eye, 0.18, taken, open):
		var at: Vector3 = hit[0]
		var lush := smoothstep(-0.3, 0.6, _bumps.get_noise_2d(at.x * 2.0, at.z * 1.6))
		Corals.tuft(soft, random, at, Vector3.UP, lerpf(0.45, 1.15, lush), 0.017, Color("#6f8f3a"), 13, 0.13, 6)
	for hit: Array in _scatter(12, eye, 0.3, taken, open):
		Corals.whelk(coral, hit[0], hit[1], random.randf() * TAU, random.randf_range(0.05, 0.09), Color("#b8a888"))
	for hit: Array in _scatter(18, eye, 0.1, taken, open):
		coral.pen(Color("#2b3142"), 0.0, Clay.PLAIN, 2.0)
		Corals.mussel(coral, hit[0], Vector3(random.randf_range(-1, 1), 0.4, random.randf_range(-1, 1)).normalized(), random.randf() * TAU, 0.07, _pick([Color("#2b3142"), Color("#8f8a7c")]))


func _on_ground(x: float, z: float, lift: float, turn: Vector3) -> Transform3D:
	var hit := _drop(x, z)
	return Transform3D(Basis.from_euler(turn), (hit[0] as Vector3) + Vector3(0, lift, 0))


func _splinter(turn: float) -> float:
	return 0.07 * sin(turn) + 0.035 * sin(turn * 5.0) + 0.03 * sin(turn * 8.0 + 1.0)


func _piling(at: Vector3, tall: float, thick: float, lean: float) -> void:
	var tilt := Basis.from_euler(Vector3(lean, 0, lean * 0.6))
	var broken := tall < water.size.y
	var turn := random.randf() * 9.0
	things.pen(Color("#6b5a42"), 0.0, Clay.ROCK, 0.9)
	things.patch(20, 12, func(u: float, v: float) -> Vector3:
			var around := u * TAU
			# Worms and ice have worn it thin at the waist.
			var worn := 1.0 - 0.16 * exp(-pow((v * tall - 1.6) / 0.5, 2.0)) + 0.05 * sin(around * 5.0 + turn) + 0.03 * sin(around * 9.0 + v * 5.0)
			var y := v * tall
			if broken:
				y = v * (tall + _splinter(around + turn))
			return at + tilt * Vector3(cos(around) * thick * worn, y, sin(around) * thick * worn), at + tilt * Vector3(0, tall * 0.5, 0),
			func(_u: float, v: float) -> Color:
				return Color(Color("#4d4a34").lerp(Color("#7a6850"), smoothstep(0.2, 0.9, v)), 0.0))
	if broken:
		things.pen(Color("#8a7350"), 0.0, Clay.ROCK, 2.0)
		things.patch(20, 2, func(u: float, v: float) -> Vector3:
				var around := u * TAU
				var y := tall + _splinter(around + turn) * v - 0.04 * (1.0 - v)
				return at + tilt * Vector3(cos(around) * thick * 0.97 * v, y, sin(around) * thick * 0.97 * v), Vector3.ZERO, Callable(), Vector3.UP)
	coral.pen(Color("#2b3142"), 0.0, Clay.PLAIN, 2.0)
	for i: int in 34:
		var y := 0.3 + absf(random.randfn(0.0, 0.4)) * minf(tall, 2.2)
		if y > tall - 0.15:
			continue
		var around := random.randfn(0.0, 0.8) + 0.5 * sin(y * 4.0 + turn)
		var out := tilt * Vector3(cos(around), 0, sin(around))
		var foot := at + tilt * Vector3(0, y, 0) + out * thick * 0.9
		for k: int in 2:
			Corals.mussel(coral, foot + tilt * Vector3(0, random.randf_range(-0.04, 0.04), 0), (out + Corals.spread(random, 0.6)).normalized(), random.randf() * TAU, random.randf_range(0.055, 0.095), Color("#3c4a72") if k == 0 else Color("#5a4a5e"))
	for i: int in 7:
		var y := random.randf_range(0.5, tall * 0.95)
		var around := random.randf_range(-1.6, 1.6)
		var out := tilt * Vector3(cos(around), 0, sin(around))
		Corals.tuft(soft, random, at + tilt * Vector3(0, y, 0) + out * thick * 0.92, (out * 0.5 + Vector3(0, -0.9, 0)).normalized(), random.randf_range(0.16, 0.34), 0.02, _pick([Color("#626f2a"), Color("#74502c"), Color("#4f6530")]), 9, 0.05, 4)


func _typewriter(at: Transform3D) -> void:
	things.pen(Color("#39423f"), 0.0, Clay.ROCK, 3.0)
	things.absorb(Blocks.rounded_mesh(Vector3(0.36, 0.09, 0.36), 0.02, "metal"), at * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.34, 0.12, 0.17), 0.03, "metal"), at * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.08)))
	things.pen(Color("#1f2422"), 0.0, Clay.PLAIN, 1.0)
	var over := Basis(Vector3.BACK, PI / 2.0)
	things.absorb(Shapes.lathe([Vector2(0, -0.2), Vector2(0.024, -0.2), Vector2(0.024, 0.2), Vector2(0, 0.2)], null, 12), at * Transform3D(over, Vector3(0.05, 0.235, -0.09)))
	for side: float in [-0.18, 0.28]:
		things.absorb(Shapes.lathe([Vector2(0, -0.012), Vector2(0.032, -0.012), Vector2(0.032, 0.012), Vector2(0, 0.012)], null, 10), at * Transform3D(over, Vector3(side, 0.235, -0.09)))
	things.pen(Color("#d8d2ba"), 0.0, Clay.PLAIN, 0.6)
	for row: int in 4:
		for key: int in 10:
			things.absorb(Shapes.lathe([Vector2(0.004, -0.02), Vector2(0.012, 0.0), Vector2(0.012, 0.005), Vector2(0, 0.006)], null, 7),
					at * Transform3D(Basis.IDENTITY, Vector3(-0.145 + key * 0.031 + row * 0.006, 0.14 - row * 0.016, 0.035 + row * 0.036)))
	things.pen(Color("#b9a24c"), 0.0, Clay.PLAIN, 0.6)
	things.tube([at * Vector3(-0.16, 0.24, -0.09), at * Vector3(-0.22, 0.25, -0.04), at * Vector3(-0.25, 0.27, 0.02)], [0.006, 0.006, 0.008], 5)


func _cart(at: Transform3D) -> void:
	things.pen(Color("#8f9690"), 0.0, Clay.ROCK, 3.0)
	# The basket is wider at the top and at the back.
	var spot := func(x: float, y: float, z: float) -> Vector3:
		return at * Vector3(x * (0.2 + 0.08 * y + 0.035 * (z - 0.5)), 0.34 + y * (0.38 + 0.06 * z), lerpf(-0.42 + 0.06 * (1.0 - y), 0.4, z))
	var bar := func(path: PackedVector3Array, thick: float) -> void:
		var radii := PackedFloat32Array()
		radii.resize(path.size())
		radii.fill(thick)
		things.tube(path, radii, 4)
	for y: int in 6:
		var h := y / 5.0
		bar.call(PackedVector3Array([spot.call(-1.0, h, 1.0), spot.call(-1.0, h, 0.0), spot.call(1.0, h, 0.0), spot.call(1.0, h, 1.0), spot.call(-1.0, h, 1.0)]), 0.0075 if y in [0, 5] else 0.0032)
	for i: int in 13:
		var z := i / 12.0
		for side: float in [-1.0, 1.0]:
			bar.call(PackedVector3Array([spot.call(side, 0.0, z), spot.call(side, 1.0, z)]), 0.0032)
		bar.call(PackedVector3Array([spot.call(-1.0, 0.0, z), spot.call(1.0, 0.0, z)]), 0.0032)
	for i: int in 8:
		var x := -1.0 + i / 3.5
		bar.call(PackedVector3Array([spot.call(x, 1.0, 0.0), spot.call(x, 0.0, 0.0), spot.call(x, 0.0, 1.0), spot.call(x, 1.0, 1.0)]), 0.0032)
	for side: float in [-1.0, 1.0]:
		bar.call(PackedVector3Array([at * Vector3(side * 0.25, 0.92, 0.52), at * Vector3(side * 0.24, 0.72, 0.4), at * Vector3(side * 0.23, 0.2, 0.36), at * Vector3(side * 0.2, 0.13, 0.2), at * Vector3(side * 0.16, 0.13, -0.42)]), 0.011)
	things.pen(Color("#a8412f"), 0.0, Clay.PLAIN, 1.0)
	bar.call(PackedVector3Array([at * Vector3(-0.27, 0.92, 0.52), at * Vector3(0.27, 0.92, 0.52)]), 0.016)
	things.pen(Color("#262826"), 0.0, Clay.PLAIN, 1.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.38, 0.32]:
			things.absorb(Shapes.lathe([Vector2(0, -0.014), Vector2(0.05, -0.014), Vector2(0.055, 0), Vector2(0.05, 0.014), Vector2(0, 0.014)], null, 12),
					at * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x * (0.17 if z < 0.0 else 0.21), 0.055, z)))


func _tire(at: Transform3D) -> void:
	things.pen(Color("#2c2d2a"), 0.0, Clay.POLYPS, 3.0)
	things.patch(28, 10, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var round_it := v * TAU
			var out := 0.255 + 0.08 * cos(round_it) * (1.0 if cos(round_it) > 0.0 else 0.85)
			return at * Vector3(cos(turn) * out, 0.085 * sin(round_it), sin(turn) * out), Vector3.ZERO, Callable(), Vector3.ONE * 0.001)
	# A ring has no middle to face away from, so point the normals out by hand.
	var first := things.points.size() - 29 * 11
	var probe := at.affine_inverse() * things.points[first]
	if (at.basis.inverse() * things.normals[first]).dot(probe) < 0.0:
		for i: int in range(first, things.points.size()):
			things.normals[i] = -things.normals[i]
		for i: int in range(things.indices.size() - 1, -1, -3):
			if things.indices[i] < first:
				break
			var swap := things.indices[i]
			things.indices[i] = things.indices[i - 1]
			things.indices[i - 1] = swap


func _kelp() -> void:
	var rocks := Rockwork.new(29, 1.1)
	rocks.limit = _limit(0.3)
	rocks.extra = _thick(0.25)
	rocks.lumps = 0.25
	rocks.pits = 0.1
	var b := water.position.y
	rocks.block(Vector3(-4.7, b + 0.9, -4.3), Vector3(0.9, 1.5, 0.8), Vector3(0, 0.3, 0.1), 0.2)
	rocks.block(Vector3(-5.2, b + 0.2, -3.0), Vector3(0.9, 0.6, 0.7), Vector3(0, -0.2, 0.1), 0.15)
	rocks.block(Vector3(-4.7, b + 0.5, -1.4), Vector3(0.6, 0.9, 0.9), Vector3(0.1, 0.1, 0), 0.15)
	rocks.block(Vector3(-6.4, b + 0.0, -4.0), Vector3(0.7, 0.45, 0.5), Vector3(0, 0.4, 0), 0.12)
	rocks.block(Vector3(-4.8, b + 0.7, 0.6), Vector3(0.8, 1.2, 0.7), Vector3(0, -0.3, 0), 0.2)
	rocks.block(Vector3(-6.2, b + 0.0, 0.3), Vector3(0.75, 0.42, 0.5), Vector3(0, 0.2, 0.1), 0.12)
	rocks.block(Vector3(-6.3, b - 0.05, -1.9), Vector3(0.4, 0.28, 0.45), Vector3(0, 0.6, 0), 0.1)
	rock.pen(TAN, 0.0, Clay.ROCK, 0.9)
	rocks.skin(rock, AABB(water.position, Vector3(water.size.x, 3.4, water.size.z)), 0.11, _wanted(0.25, 0.14), _stone(Color("#7d7666"), [Color("#9a4a62"), Color("#a06a3a"), Color("#6b7a3a")], 0.6))
	_lay(0.2, 0.25, 0.14, Color("#dccfa6"), Color("#a89a70"), rocks)
	_set_solid()
	for at: Vector3 in kelp_places():
		var hit := _drop(at.x, at.z, 3.0)
		Corals.holdfast(coral, random, hit[0], 0.24, Color("#7a5a2a"))
	var eye := func() -> Array:
		return [Vector3(random.randf_range(-7.4, -4.7), 3.2, random.randf_range(-4.6, 0.8)), Vector3.DOWN]
	var taken: Array[Vector3] = []
	var on_rock := func(at: Vector3, normal: Vector3) -> bool: return at.y > water.position.y + 0.25 and normal.y > 0.2
	for hit: Array in _scatter(26, eye, 0.2, taken, on_rock):
		Corals.tuft(soft, random, hit[0], hit[1], random.randf_range(0.2, 0.42), random.randf_range(0.03, 0.06), _pick([Color("#a03a4a"), Color("#b8562f"), Color("#7d8f2f"), Color("#8a3560")]), 9, 0.07, 4)
	for hit: Array in _scatter(9, eye, 0.25, taken, on_rock):
		Corals.anemone(soft, random, hit[0], hit[1], random.randf_range(0.14, 0.24), _pick([Color("#6fbf5a"), Color("#d8a0b0")]), Color("#ff7fb0"), 26)
	for hit: Array in _scatter(6, eye, 0.3, taken, on_rock):
		Corals.starfish(coral, hit[0], hit[1], random.randf() * TAU, random.randf_range(0.18, 0.28), _pick([Color("#e0702a"), Color("#8a4fae"), Color("#c8402f")]))
	coral.pen(Color("#5a3f7a"), 0.3, Clay.PLAIN, 1.0)
	for hit: Array in _scatter(9, eye, 0.2, taken, on_rock): # Urchins.
		var middle: Vector3 = (hit[0] as Vector3) + (hit[1] as Vector3) * 0.03
		coral.pen(Color("#6a3f8a"), 0.35, Clay.PLAIN, 1.0)
		for i: int in 34:
			var y := 1.0 - 1.35 * (i + 0.5) / 34.0
			var way := Corals.stand(Vector3.ZERO, hit[1], 0.0).basis * Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
			coral.tube([middle + way * 0.025, middle + way * random.randf_range(0.07, 0.095)], [0.005, 0.001], 3)


## Where each kelp plant stands. The game puts the plants there.
static func kelp_places() -> Array[Vector3]:
	var luck := RandomNumberGenerator.new()
	luck.seed = 404
	var box := SeaLife.box(SeaLife.tanks().kelp)
	var result: Array[Vector3] = []
	for attempt: int in 900:
		if result.size() >= 21:
			break
		var at := Vector3(luck.randf_range(box.position.x + 0.75, box.end.x - 0.45), 0.0, luck.randf_range(box.position.z + 0.4, box.end.z - 0.4))
		# A lane for the sharks, and a gap to see through to the back.
		var lane := absf(at.x + 6.35 + 0.35 * sin(at.z * 1.2)) < 0.32 or (absf(at.z + 1.9) < 0.42 and at.x < -5.4)
		if not lane and not result.any(func(other: Vector3) -> bool: return other.distance_to(at) < 0.48):
			result.append(at)
	return result


## One giant kelp, 1 m wide and `tall` high, with its blades and floats.
static func kelp_plant(tall: float, seed_number: int) -> ArrayMesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_number
	var clay := Clay.new()
	var stem := Color("#8a6f2c")
	for frond: int in 2:
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		var loose := PackedFloat32Array()
		var turn := luck.randf() * TAU + frond * 2.6
		var top := tall + (1.0 if frond == 0 else 0.1)
		var steps := 18 if frond == 0 else 16
		for i: int in steps + 1:
			var part := float(i) / steps
			var y := part * top
			var over := maxf(y - tall + 0.35, 0.0) # The top bends over at the surface.
			path.append(Vector3(cos(turn + y * 0.8) * 0.09 * minf(y, 1.0) + 0.05 * sin(y * 1.7 + frond) + over * over / (over + 0.45),
					minf(y, tall - 0.35) + 0.32 * (1.0 - exp(-over * 3.0)), sin(turn + y * 0.8) * 0.09 * minf(y, 1.0) + 0.05 * cos(y * 1.3)))
			radii.append(lerpf(0.013, 0.006, part))
			loose.append(pow(minf(y / tall, 1.0), 1.25))
		clay.pen(stem, 0.0, Clay.PLAIN, 0.5)
		clay.tube(path, radii, 4, [], loose)
		var blades := int(top / 0.23)
		for i: int in blades:
			var y := 0.35 + i * (top - 0.4) / blades
			var where := y / top * steps
			var from := path[int(where)].lerp(path[mini(int(where) + 1, steps)], fmod(where, 1.0))
			var part := y / tall
			var give := pow(minf(part, 1.0), 1.25)
			var way_turn := i * 2.55 + turn
			var out := Vector3(cos(way_turn) + 0.25, 0.95, sin(way_turn) + 0.3).normalized()
			var tint := Color("#5c5a26").lerp(Color("#a57a2e"), clampf(part * 0.8 + luck.randf_range(-0.2, 0.25), 0.0, 1.0))
			# The float that holds the blade up.
			clay.pen(tint.lightened(0.15), 0.05, Clay.PLAIN, 0.5)
			var bulb := from + out * 0.06
			clay.tube([from, bulb, from + out * 0.105], [0.004, 0.018, 0.001], 4, [], [give])
			var long := luck.randf_range(0.5, 0.78) * (1.0 if y < top - 0.7 else 0.7)
			var wide := luck.randf_range(0.042, 0.06)
			var side := out.cross(Vector3.UP).normalized()
			var way := out
			var at := from + out * 0.09
			var rows: Array[int] = []
			clay.pen(tint, 0.05, Clay.SAND, 2.4)
			for step: int in 5:
				var along := step / 4.0
				var half := wide * sin(PI * pow(along * 0.93 + 0.05, 0.62)) + 0.002
				var crimp := 0.022 * sin(step * 2.6 + i)
				var facing := side.cross(way).normalized()
				var shade := tint.darkened(0.18 * (1.0 - along))
				rows.append(clay.corner(at - side * half + facing * crimp, (facing - side * 0.4).normalized(), shade, give + along * 0.16))
				clay.corner(at, facing, shade.darkened(0.12), give + along * 0.16)
				clay.corner(at + side * half - facing * crimp, (facing + side * 0.4).normalized(), shade, give + along * 0.16)
				at += way * long / 4.0
				way = (way + Vector3.DOWN * 0.38 + Vector3(0.06, 0, 0.09) + side * 0.12 * sin(i * 3.0 + step)).normalized()
			for step: int in 4:
				for k: int in 2:
					var a := rows[step] + k
					var c := rows[step + 1] + k
					clay.triangle(a, a + 1, c + 1)
					clay.triangle(a, c + 1, c)
	var mesh := ArrayMesh.new()
	clay.add_to(mesh, "soft")
	return mesh


func _den() -> void:
	var rocks := Rockwork.new(41, 0.6)
	rocks.limit = _limit(0.1)
	rocks.lumps = 0.12
	rocks.pits = 0.055
	rocks.melt = 0.14
	var b := water.position.y
	rocks.block(Vector3(5.2, b + 0.35, -4.15), Vector3(0.75, 0.75, 0.55), Vector3(0, 0.3, 0.1))
	rocks.block(Vector3(5.2, b + 0.3, -1.35), Vector3(0.8, 0.8, 0.5), Vector3(0, -0.3, 0))
	rocks.block(Vector3(5.1, b + 0.2, -2.75), Vector3(0.5, 0.95, 1.1), Vector3(0, 0, 0))
	rocks.block(Vector3(5.75, b + 1.0, -2.85), Vector3(0.6, 0.15, 1.0), Vector3(0.05, 0.1, -0.1), 0.07)
	rocks.block(Vector3(6.5, b - 0.02, -4.2), Vector3(0.6, 0.3, 0.3), Vector3(0, 0.2, 0.1))
	rocks.block(Vector3(6.7, b - 0.02, -1.3), Vector3(0.45, 0.26, 0.28), Vector3(0, 0.5, 0.1))
	rocks.block(Vector3(5.5, b + 0.8, -4.25), Vector3(0.6, 0.85, 0.35), Vector3(0, 0.1, 0.1))
	rocks.block(Vector3(6.3, b + 0.35, -4.4), Vector3(0.7, 0.6, 0.25), Vector3(0, -0.1, 0.1))
	rocks.block(Vector3(5.7, b + 0.6, -1.15), Vector3(0.75, 0.8, 0.28), Vector3(0, 0.1, 0.15))
	rocks.block(Vector3(5.2, b + 1.3, -2.2), Vector3(0.5, 0.25, 0.8), Vector3(0.1, 0, 0))
	rocks.hole(Vector3(6.25, b + 0.4, -2.8), Vector3(0.8, 0.44, 0.56))
	rock.pen(TAN, 0.0, Clay.ROCK, 1.3)
	rocks.skin(rock, water, 0.065, _wanted(0.1, 0.07), _stone(Color("#7c6f62"), [Color("#a04a5c"), Color("#b0703a"), Color("#6a5a86")], 0.55))
	_lay(0.12, 0.1, 0.07, Color("#d9c9a4"), Color("#a3906a"), rocks)
	_set_solid()
	# A jam jar on its side, with its lid beside it.
	things.pen(Color("#9fc4bc"), 0.0, Clay.PLAIN, 0.3)
	things.absorb(Shapes.lathe([Vector2(0, -0.09), Vector2(0.062, -0.09), Vector2(0.068, -0.08), Vector2(0.068, 0.06), Vector2(0.052, 0.08), Vector2(0.052, 0.1), Vector2(0.046, 0.1), Vector2(0.046, 0.07), Vector2(0.06, 0.05), Vector2(0.06, -0.07)], null, 20), _on_ground(7.35, -3.55, 0.055, Vector3(1.45, 0.7, 0)))
	things.pen(Color("#b8923f"), 0.0, Clay.ROCK, 3.0)
	things.absorb(Shapes.lathe([Vector2(0.05, -0.012), Vector2(0.058, -0.012), Vector2(0.058, 0.0), Vector2(0.056, 0.012), Vector2(0, 0.012)], null, 18), _on_ground(7.5, -3.28, 0.012, Vector3(0.1, 0, 0.12)))
	# A coil of rope.
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var tints := PackedColorArray()
	var at: Vector3 = (_drop(7.15, -1.75) as Array)[0]
	for i: int in 92:
		var turn := i * 0.4
		var layer := floorf(turn / TAU)
		var out := 0.19 - 0.024 * fmod(layer, 3.0) + random.randf_range(-0.004, 0.004)
		path.append(at + Vector3(cos(turn) * out, 0.02 + 0.018 * layer + 0.006 * sin(turn * 2.0), sin(turn) * out))
		radii.append(0.0145 + 0.002 * (i % 2))
		tints.append(Color("#b59a66").darkened(0.2 * (i % 2)))
	for i: int in 7:
		path.append(path[path.size() - 1] + Vector3(0.045, -0.016, 0.03 - i * 0.012))
		radii.append(0.0145)
		tints.append(Color("#a88d5a"))
	things.pen(Color("#b59a66"), 0.0, Clay.PLAIN, 3.0)
	things.tube(path, radii, 6, tints)
	# The ring of a porthole, from no window here.
	things.pen(Color("#c79a52"), 0.0, Clay.ROCK, 2.5)
	var ring := Transform3D(Basis.from_euler(Vector3(1.12, 0.95, 0.0)), ((_drop(6.35, -3.75) as Array)[0] as Vector3) + Vector3(0, 0.2, 0.04))
	things.absorb(Shapes.lathe([Vector2(0.17, -0.02), Vector2(0.245, -0.02), Vector2(0.25, -0.01), Vector2(0.25, 0.012), Vector2(0.235, 0.022), Vector2(0.19, 0.022), Vector2(0.175, 0.035), Vector2(0.165, 0.03), Vector2(0.165, -0.02), Vector2(0.17, -0.02)], null, 36), ring)
	for i: int in 8:
		things.absorb(Shapes.sphere(Vector3(0.03, 0.02, 0.03), null, 8), ring * Transform3D(Basis.IDENTITY, Vector3(cos(i * TAU / 8.0) * 0.213, 0.024, sin(i * TAU / 8.0) * 0.213)))
	_grow_on(things, Color("#6f8a78"), 0.28)
	for spot: Array in [[7.55, -2.55, 0.1, "#e8b98a"], [7.2, -3.0, 0.07, "#d98f7a"], [7.6, -2.05, 0.06, "#f0dcc0"], [6.75, -2.2, 0.08, "#c9a0b8"], [7.65, -4.0, 0.09, "#f0dcc0"], [6.95, -3.75, 0.05, "#d98f7a"]]:
		var hit := _drop(spot[0], spot[1])
		Corals.whelk(coral, hit[0], hit[1], float(spot[1]) * 5.0, spot[2], Color(String(spot[3])))
	for i: int in 11: # Emptied and put in a heap, the way an octopus does.
		var hit := _drop(6.6 + random.randf_range(-0.22, 0.22), -2.0 + random.randf_range(-0.2, 0.2))
		coral.pen(Color("#d8cbb0"), 0.0, Clay.PLAIN, 2.0)
		Corals.mussel(coral, hit[0], Vector3(random.randf_range(-1, 1), 0.3, random.randf_range(-1, 1)).normalized(), random.randf() * TAU, random.randf_range(0.06, 0.1), _pick([Color("#e0d3b8"), Color("#c98f78"), Color("#4a4258")]))
	Corals.starfish(coral, (_drop(5.95, -1.5) as Array)[0], (_drop(5.95, -1.5) as Array)[1], 0.3, 0.2, Color("#d8602f"))
	var eye := func() -> Array:
		var from := Vector3(7.7, random.randf_range(5.3, 6.4), random.randf_range(-4.1, -1.4))
		return [from, Vector3(5.3, random.randf_range(4.9, 6.2), from.z + random.randf_range(-0.6, 0.6)) - from]
	var taken: Array[Vector3] = []
	var on_rock := func(where: Vector3, normal: Vector3) -> bool: return where.y > water.position.y + 0.2 and normal.y > -0.3 and absf(where.z + 2.8) > 0.55
	for hit: Array in _scatter(8, eye, 0.2, taken, on_rock):
		Corals.anemone(soft, random, hit[0], hit[1], random.randf_range(0.12, 0.2), _pick([Color("#e8e0d0"), Color("#d87a4a"), Color("#b85a7a")]), Color("#fff0e0"), 36)
	for hit: Array in _scatter(9, eye, 0.15, taken, on_rock):
		Corals.tuft(soft, random, hit[0], hit[1], 0.2, 0.03, _pick([Color("#8a3048"), Color("#7a4a2a")]), 8, 0.05, 4)


## Exhibit 9. A room, as somebody left it.
func _nine() -> void:
	var b := water.position.y
	_lay(0.16, 0.05, 0.05, Color("#a39a78"), Color("#7d775a"))
	_set_solid()
	var room := Vector3(-13.5, b + 0.02, 14.8)
	var spot := func(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D: # z is meters out from the wall.
		return Transform3D(Basis.from_euler(turn), room + Vector3(x, y, -z))
	# The wall is papered, up to a line where the paper has let go.
	things.pen(Color("#8f9a78"), 0.0, Clay.PLAIN, 0.3)
	things.patch(74, 16, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 6.18
			var loose := smoothstep(0.35, 0.0, v) * maxf(0.0, _bumps.get_noise_2d(x * 1.8, 3.0) - 0.05) * 0.5
			return room + Vector3(x, 2.36 * (1.0 - v) + 0.02 - loose * 0.9, -0.03 - loose), Vector3.ZERO,
			func(u: float, _v: float) -> Color:
				var stripe := int(u * 74.0 + 0.5) % 4
				return Color(Color("#a9ab84") if stripe < 2 else Color("#8c9673"), 0.0), Vector3.FORWARD)
	things.pen(Color("#c9c2a4"), 0.0, Clay.PLAIN, 1.0)
	things.absorb(Blocks.rounded_mesh(Vector3(6.18, 0.17, 0.035), 0.01, "wood"), spot.call(0.0, 0.1, 0.045))
	things.absorb(Blocks.rounded_mesh(Vector3(6.18, 0.05, 0.03), 0.01, "wood"), spot.call(0.0, 1.98, 0.045))
	# Rug.
	things.patch(60, 24, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.5
			var z := (v - 0.5) * 1.02
			var where: Transform3D = spot.call(0.0, 0.045, 0.74)
			var fold := 0.05 * exp(-pow((x - 0.95 + z * 0.3) / 0.07, 2.0))
			var y := maxf((_drop(room.x + x, room.z - 0.74 + z) as Array)[0].y - where.origin.y + 0.012, 0.0)
			return where * Vector3(x, y + fold, z), Vector3.ZERO,
			func(u: float, v: float) -> Color:
				var edge := minf(minf(u * 2.5, (1.0 - u) * 2.5), minf(v, 1.0 - v))
				var band := Color("#8a3f32")
				if edge < 0.05:
					band = Color("#cbb78a")
				elif edge > 0.13 and edge < 0.21:
					band = Color("#28465a")
				elif absf(fmod(u * 5.0, 1.0) - 0.5) + absf(v - 0.5) < 0.3:
					band = Color("#c98f4a")
				return Color(band, 0.0), Vector3.UP)
	_armchair(spot.call(-0.55, 0.06, 0.62, Vector3(0, PI - 0.38, 0)))
	# Side table, telephone, glass.
	var table: Transform3D = spot.call(0.42, 0.06, 0.5)
	things.pen(Color("#6e4a2c"), 0.0, Clay.PLAIN, 1.0)
	things.absorb(Shapes.lathe([Vector2(0, 0.52), Vector2(0.235, 0.52), Vector2(0.25, 0.53), Vector2(0.25, 0.545), Vector2(0.24, 0.555), Vector2(0, 0.555)], null, 28), table)
	for i: int in 3:
		var turn := i * TAU / 3.0 + 0.4
		things.tube([table * Vector3(cos(turn) * 0.13, 0.53, sin(turn) * 0.13), table * Vector3(cos(turn) * 0.23, 0.0, sin(turn) * 0.23)], [0.018, 0.009], 8)
	_telephone(table * Transform3D(Basis(Vector3.UP, PI - 0.25), Vector3(0.02, 0.556, 0.0)))
	things.pen(Color("#a8c4b8"), 0.0, Clay.PLAIN, 0.2)
	things.absorb(Shapes.lathe([Vector2(0, 0.0), Vector2(0.028, 0.0), Vector2(0.034, 0.1), Vector2(0.031, 0.1), Vector2(0.026, 0.012), Vector2(0, 0.012)], null, 14), table * Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.556, -0.08)))
	# The lamp is on.
	var lamp: Transform3D = spot.call(-1.42, 0.05, 0.4)
	things.pen(Color("#b08a48"), 0.0, Clay.PLAIN, 1.0)
	things.absorb(Shapes.lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.015), Vector2(0.05, 0.04), Vector2(0.013, 0.06), Vector2(0.013, 1.42), Vector2(0, 1.42)], null, 20), lamp)
	things.pen(Color("#ffc878"), 2.15, Clay.PLAIN, 0.3)
	things.patch(28, 3, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var r := lerpf(0.13, 0.235, v) + 0.003 * sin(u * TAU * 28.0)
			return lamp * Vector3(cos(turn) * r, lerpf(1.6, 1.27, v), sin(turn) * r), lamp * Vector3(0, 1.4, 0))
	# A picture of the sea, quite straight.
	var frame: Transform3D = spot.call(0.42, 1.42, 0.06, Vector3(0, PI, 0))
	things.pen(Color("#8a6a38"), 0.0, Clay.PLAIN, 1.0)
	for side: float in [-1.0, 1.0]:
		things.absorb(Blocks.rounded_mesh(Vector3(0.045, 0.52, 0.035), 0.01, "wood"), frame * Transform3D(Basis.IDENTITY, Vector3(side * 0.345, 0, 0)))
		things.absorb(Blocks.rounded_mesh(Vector3(0.73, 0.045, 0.035), 0.01, "wood"), frame * Transform3D(Basis.IDENTITY, Vector3(0, side * 0.24, 0)))
	things.pen(Color("#5a7f88"), 0.0, Clay.PLAIN, 0.2)
	things.patch(20, 20, func(u: float, v: float) -> Vector3:
			return frame * Vector3((u - 0.5) * 0.66, (0.5 - v) * 0.45, 0.004), Vector3.ZERO,
			func(u: float, v: float) -> Color:
				var sea := v > 0.55
				var color := Color("#d8c89a").lerp(Color("#9db0a4"), v * 1.6) if not sea else Color("#48707a").lerp(Color("#24424e"), (v - 0.55) * 2.2)
				if v > 0.42 and v <= 0.56 and u > 0.6 and u < 0.66:
					color = Color("#e8e0c8")
				return Color(color, 0.0), frame.basis.z)
	# Silt on everything that lies flat.
	for i: int in things.points.size():
		if things.states[i].y > 1.0:
			continue
		var silt := smoothstep(0.55, 0.95, things.normals[i].y) * (0.5 + 0.5 * clampf(_patches.get_noise_3dv(things.points[i] * 2.0) + 0.5, 0.0, 1.0))
		things.colors[i] = Color(things.colors[i].lerp(Color("#a39a78"), silt * 0.62), 0.0)


func _armchair(at: Transform3D) -> void:
	things.pen(Color("#b5673a"), 0.0, Clay.POLYPS, 7.0)
	things.absorb(Blocks.rounded_mesh(Vector3(0.62, 0.17, 0.62), 0.06, "fabric"), at * Transform3D(Basis.from_euler(Vector3(0.06, 0, 0)), Vector3(0, 0.36, 0.03)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.6, 0.66, 0.17), 0.07, "fabric"), at * Transform3D(Basis.from_euler(Vector3(-0.24, 0, 0)), Vector3(0, 0.68, -0.31)))
	things.absorb(Blocks.rounded_mesh(Vector3(0.52, 0.12, 0.5), 0.05, "fabric"), at * Transform3D(Basis.from_euler(Vector3(0.06, 0, 0)), Vector3(0, 0.47, 0.07)))
	things.pen(Color("#6e4a2c"), 0.0, Clay.PLAIN, 1.0)
	for side: float in [-1.0, 1.0]:
		things.absorb(Blocks.rounded_mesh(Vector3(0.07, 0.035, 0.6), 0.015, "wood"), at * Transform3D(Basis.from_euler(Vector3(0.08, 0, 0)), Vector3(side * 0.37, 0.6, 0.0)))
		things.tube([at * Vector3(side * 0.37, 0.59, 0.24), at * Vector3(side * 0.36, 0.0, 0.32)], [0.021, 0.012], 8)
		things.tube([at * Vector3(side * 0.37, 0.62, -0.24), at * Vector3(side * 0.36, 0.0, -0.36)], [0.021, 0.012], 8)
		things.tube([at * Vector3(side * 0.36, 0.3, 0.28), at * Vector3(side * 0.36, 0.3, -0.3)], [0.016, 0.016], 8)


func _telephone(at: Transform3D) -> void:
	things.pen(Color("#2a302c"), 0.0, Clay.PLAIN, 0.3)
	things.patch(20, 7, func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var square := 1.0 / pow(pow(absf(cos(turn)), 5.0) + pow(absf(sin(turn)), 5.0), 0.2)
			var part := lerpf(1.0, 0.55, smoothstep(0.0, 0.85, v)) if v < 0.86 else 0.55 * (1.0 - v) / 0.14
			var y := 0.1 * smoothstep(0.0, 0.85, v)
			return at * Vector3(cos(turn) * square * 0.095 * part, y + 0.0, sin(turn) * square * 0.1 * part - 0.03 * smoothstep(0.0, 0.85, v)), at * Vector3(0, 0.04, 0))
	var dial := at * Transform3D(Basis.from_euler(Vector3(0.75, 0, 0)), Vector3(0, 0.068, 0.036))
	things.pen(Color("#d8d2ba"), 0.0, Clay.PLAIN, 0.3)
	things.absorb(Shapes.lathe([Vector2(0, -0.004), Vector2(0.042, -0.004), Vector2(0.042, 0.004), Vector2(0, 0.005)], null, 20), dial)
	things.pen(Color("#1a1f1c"), 0.0, Clay.PLAIN, 0.3)
	for i: int in 10:
		var turn := i * 0.53 + 0.5
		things.absorb(Shapes.lathe([Vector2(0.0062, 0.004), Vector2(0.0062, 0.0062), Vector2(0, 0.0065)], null, 7), dial * Transform3D(Basis.IDENTITY, Vector3(cos(turn) * 0.031, 0, sin(turn) * 0.031)))
	var path := PackedVector3Array()
	for p: Vector3 in [Vector3(-0.105, 0.105, -0.03), Vector3(-0.09, 0.13, -0.03), Vector3(-0.04, 0.14, -0.03), Vector3(0.04, 0.14, -0.03), Vector3(0.09, 0.13, -0.03), Vector3(0.105, 0.105, -0.03)]:
		path.append(at * p)
	things.pen(Color("#2a302c"), 0.0, Clay.PLAIN, 0.3)
	things.tube(path, [0.027, 0.02, 0.013, 0.013, 0.02, 0.027], 9)
	things.tube([at * Vector3(-0.09, 0.02, -0.06), at * Vector3(-0.17, 0.008, -0.1), at * Vector3(-0.2, -0.02, -0.17), at * Vector3(-0.22, -0.3, -0.2), at * Vector3(-0.3, -0.52, -0.2)], [0.004, 0.004, 0.004, 0.004, 0.004], 4)
