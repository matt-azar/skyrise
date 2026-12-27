extends Prop
## The pond around the great tree: dark water, lilies that keep to the hours,
## coins that stay where they fell, and jets when the fountain is on.
##
## Something in it stirs now and then. Nothing is ever there.

const INNER := 2.6
const OUTER := 3.87
const WATER := 0.312 # Just above the lining, which ends at 0.31.
const BED := 0.045
## Half the width of the bridge and its walls, where there is no water.
const GAP := 1.0
const RINGS := 8
const JET_ANGLES: Array[float] = [62.0, 128.0, 232.0, 298.0]
const JET_FROM := 2.92
const JET_REACH := 0.56
const DISH := Vector3(1.52, 0.42, 3.73)
const COINS := &"pond_coins"
const COIN_ID := &"greenhouse_coin"
const MOST_COINS := 160
const RING_SECONDS := 6.0
const NEAR := 9.0

## Coins the player threw. The pond always holds one more.
var thrown: Array = []

var _garden: Garden
var _water: ShaderMaterial
var _rings: Array[Vector4] = []
var _next_ring := 0
var _coins: MultiMeshInstance3D
var _flowers: MeshInstance3D
var _jet: ShaderMaterial
var _splashes: Array[GPUParticles3D] = []
var _power := 0.0
var _rush: AudioStreamPlayer3D
var _night := 0.0
var _flights: Array[Flight] = []
var _stir: Timer


func _ready() -> void:
	_garden = Garden.of(self)
	thrown = _garden.value(COINS, [])
	_rings.resize(RINGS)
	_make_water()
	await FloorManager.breathe(self)
	_make_lilies()
	await FloorManager.breathe(self)
	_make_petals()
	await FloorManager.breathe(self)
	_make_fountain()
	await FloorManager.breathe(self)
	_make_coins()
	await FloorManager.breathe(self)
	_make_dish()
	await FloorManager.breathe(self)
	_make_surface()
	await FloorManager.breathe(self)
	_stir = Timer.new()
	_stir.one_shot = true
	_stir.timeout.connect(_stir_by_itself)
	add_child(_stir)
	_stir.start(randf_range(12.0, 40.0))
	_garden.changed.connect(_on_changed)
	_set_night(1.0 if _garden.value(&"night", false) else 0.0)
	_power = 1.0 if _garden.value(&"fountain", false) else 0.0
	_flow(_power)
	set_process(false)


## True over open water. `at` is from the pond's middle.
static func is_water(at: Vector3) -> bool:
	var away := Vector2(at.x, at.z).length()
	return away > INNER and away < OUTER and (absf(at.x) > GAP or at.z < 0.0)


## How many coins can be seen on the bottom.
func coins_shown() -> int:
	return _coins.multimesh.visible_instance_count


## Starts a ring of ripples, from the pond's middle.
func ripple(at: Vector3, strength := 1.0) -> void:
	_rings[_next_ring] = Vector4(at.x, at.z, 0.0, strength)
	_next_ring = (_next_ring + 1) % RINGS
	set_process(true)


## Throws a coin the way the player looks. Returns where it will come down.
func toss(player: Player) -> Vector3:
	Hands.of(player).discard()
	var ahead := -player.camera.global_basis.z
	var from := player.camera.global_position + ahead * 0.4 - Vector3.UP * 0.12
	return throw(from, ahead * 3.1 + Vector3.UP * 1.9)


func throw(from: Vector3, push: Vector3) -> Vector3:
	var flight := Flight.new()
	flight.plan(self, is_water, from, push)
	flight.body = part(_coin_mesh(), Vector3.ZERO)
	_flights.append(flight)
	set_process(true)
	sound("greenhouse_coin", to_local(from), -14.0, 1.2)
	return to_local(flight.path[-1])


func _process(delta: float) -> void:
	var busy := false
	for i: int in RINGS:
		if _rings[i].w > 0.0:
			_rings[i].z += delta
			if _rings[i].z > RING_SECONDS:
				_rings[i].w = 0.0
			busy = true
	_water.set_shader_parameter(&"rings", PackedVector4Array(_rings))
	for flight: Flight in _flights.duplicate():
		busy = true
		flight.age += delta
		if flight.age >= flight.path.size() * Flight.STEP:
			_flights.erase(flight)
			flight.body.queue_free()
			_land(flight)
			continue
		var step := flight.age / Flight.STEP
		var i := mini(floori(step), flight.path.size() - 1)
		var next := mini(i + 1, flight.path.size() - 1)
		flight.body.global_position = flight.path[i].lerp(flight.path[next], step - i)
		flight.body.rotation = Vector3(flight.age * 23.0, flight.age * 5.0, 0)
	var wanted := 1.0 if _garden.value(&"fountain", false) else 0.0
	if _power != wanted:
		_power = move_toward(_power, wanted, delta / 1.8)
		_flow(_power)
		busy = true
	set_process(busy)


func _land(flight: Flight) -> void:
	var at := to_local(flight.path[-1])
	if not flight.wet:
		sound("greenhouse_coin", at, -4.0)
		var dropped := Hands.Dropped.new(_new_coin())
		get_parent().add_child(dropped)
		dropped.global_position = flight.path[-1] + Vector3.UP * 0.02
		dropped.linear_velocity = flight.bounce
		return
	sound("greenhouse_plink", at, -2.0, randf_range(0.94, 1.08))
	ripple(at, 1.0)
	thrown.append([snappedf(at.x, 0.001), snappedf(at.z, 0.001), randi() % 360])
	if thrown.size() > MOST_COINS:
		thrown.pop_front()
	_garden.put(COINS, thrown)
	await get_tree().create_timer(0.7, false).timeout
	_lay_coins()


func _stir_by_itself() -> void:
	_stir.start(randf_range(25.0, 70.0))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) > NEAR:
		return
	# Three small rings in a row, as if something swam a little way.
	var angle := randf_range(0.6, TAU - 0.6)
	var way := randf_range(0.05, 0.09) * (1.0 if randf() < 0.5 else -1.0)
	var away := randf_range(INNER + 0.4, OUTER - 0.4)
	for i: int in 3:
		var at := Vector3(sin(angle + way * i) * away, WATER, cos(angle + way * i) * away)
		if not is_water(at):
			return
		ripple(at, 0.5 - 0.12 * i)
		if i == 0:
			sound("greenhouse_ripple", at, -20.0, 0.7)
		await get_tree().create_timer(0.55, false).timeout


func _on_changed(key: StringName) -> void:
	if key == &"fountain":
		if _garden.value(key, false):
			_rush.play()
		set_process(true)
	elif key == &"night":
		create_tween().tween_method(_set_night, _night, 1.0 if _garden.value(key, false) else 0.0, 5.0)


func _set_night(amount: float) -> void:
	_night = amount
	_water.set_shader_parameter(&"night", amount)
	_flowers.set_instance_shader_parameter(&"open", 1.0 - amount)


func _flow(amount: float) -> void:
	_jet.set_shader_parameter(&"power", amount)
	_water.set_shader_parameter(&"fountain", smoothstep(0.3, 1.0, amount))
	for splash: GPUParticles3D in _splashes:
		splash.emitting = amount > 0.7
	if amount > 0.0:
		_rush.volume_db = -9.0 + linear_to_db(amount)
		if not _rush.playing:
			_rush.play()
	else:
		_rush.stop()


func _make_water() -> void:
	const AROUND := 72
	const ACROSS := 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i: int in AROUND + 1:
		for j: int in ACROSS + 1:
			var away := lerpf(INNER - 0.03, OUTER + 0.03, float(j) / ACROSS)
			var start := asin((GAP - 0.02) / away)
			var angle := lerpf(start, TAU - start, float(i) / AROUND)
			tool.add_vertex(Vector3(sin(angle) * away, 0, cos(angle) * away))
	for i: int in AROUND:
		for j: int in ACROSS:
			var a := i * (ACROSS + 1) + j
			for index: int in [a, a + ACROSS + 1, a + 1, a + 1, a + ACROSS + 1, a + ACROSS + 2]:
				tool.add_index(index)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	var waves := NoiseTexture2D.new()
	waves.width = 256
	waves.height = 256
	waves.seamless = true
	waves.as_normal_map = true
	waves.bump_strength = 6.0
	waves.generate_mipmaps = true
	waves.noise = noise
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/greenhouse/water.gdshader")
	_water.set_shader_parameter(&"waves", waves)
	_water.set_shader_parameter(&"inner", INNER)
	_water.set_shader_parameter(&"outer", OUTER)
	var jets := PackedVector2Array()
	for angle: float in JET_ANGLES:
		var way := Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)))
		jets.append(way * (JET_FROM + JET_REACH))
	_water.set_shader_parameter(&"jets", jets)
	tool.set_material(_water)
	var sheet := part(tool.commit(), Vector3(0, WATER, 0))
	sheet.name = "Water"
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_lilies() -> void:
	var pads := Flora.new(31)
	var spots: Array[Vector3] = [] # x, z and radius.
	var tries := 0
	while spots.size() < 34 and tries < 900:
		tries += 1
		# They gather in three drifts, with open water between.
		var angle: float = [0.95, 2.75, 4.75][tries % 3] + pads.vary(0.0, 0.62)
		var radius := pads.vary(0.15, 0.07)
		var away := pads.random.randf_range(INNER + radius + 0.02, OUTER - radius - 0.02)
		var at := Vector3(sin(angle) * away, cos(angle) * away, radius)
		var free := is_water(Vector3(at.x, 0, at.y)) and (absf(at.x) > GAP + radius + 0.03 or at.y < 0.0)
		for angle_of_jet: float in JET_ANGLES:
			var way := Vector2(sin(deg_to_rad(angle_of_jet)), cos(deg_to_rad(angle_of_jet)))
			free = free and Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.y), way * JET_FROM, way * (JET_FROM + JET_REACH + 0.1)).distance_to(Vector2(at.x, at.y)) > radius + 0.06
		for other: Vector3 in spots:
			free = free and Vector2(at.x, at.y).distance_to(Vector2(other.x, other.y)) > (radius + other.z) * 0.94
		if free:
			spots.append(at)
	for spot: Vector3 in spots:
		_pad(pads, spot)
	part(pads.mesh(Flora.material(0.62, 0.0, 0.0)), Vector3(0, WATER + 0.004, 0)).name = "Pads"
	# Flowers sit between the pads they belong to.
	var stalks: Array[Transform3D] = []
	for i: int in range(0, spots.size(), 4):
		var out := pads.random.randf() * TAU
		var at := Vector3(spots[i].x + cos(out) * spots[i].z, 0.008, spots[i].y + sin(out) * spots[i].z)
		if is_water(at * 1.03) and is_water(at * 0.97):
			stalks.append(Transform3D(Basis.from_euler(Vector3(pads.vary(0, 0.1), out, pads.vary(0, 0.1))).scaled(Vector3.ONE * pads.vary(1.0, 0.16)), at))
	var grow := func(sprout: MoonBloom, number: int, open: float) -> void:
		var at := stalks[number]
		var color: Color = [Color("f3e9e4"), Color("eccfd4"), Color("f4efdc")][number % 3]
		for ring_number: int in 3:
			var turned := at * Transform3D(Basis(Vector3.UP, ring_number * 0.35), Vector3.UP * 0.008 * ring_number)
			sprout.flower(turned, 9 - ring_number * 2, 0.105 - 0.02 * ring_number, 0.045, open * (0.92 - 0.22 * ring_number), color, Color("e3b04a"))
		for i: int in 4: # Green outer leaves, which hide the bud.
			sprout.leaf(at * Flora.aim(Vector3.ZERO, 90.0 * i + 20.0, lerpf(80.0, 6.0, open)), 0.1, 0.048, lerpf(-10.0, 12.0, open), Color("55683a"), Color("7a7f52"), [0.4, 1.0, 0.8, 0.0], 18.0, 0.0)
	_flowers = part(MoonBloom.opening(5, stalks.size(), grow, MoonBloom.paint()), Vector3(0, WATER, 0))
	_flowers.name = "Lilies"


## A round leaf with a notch, lying flat with its rim turned up a little.
func _pad(sprout: Flora, spot: Vector3) -> void:
	var heading := sprout.random.randf() * 360.0
	var color := sprout.shade(Color("3f6136") if sprout.random.randf() < 0.75 else Color("6a5a38"), 0.14)
	var middle := Vector3(spot.x, sprout.random.randf() * 0.004, spot.y)
	const SLICES := 9
	for i: int in SLICES:
		var turn := heading + 14.0 + 332.0 * (i + 0.5) / SLICES
		var width := 2.0 * spot.z * tan(PI * 332.0 / 360.0 / SLICES) * 1.04
		sprout.leaf(Flora.aim(middle, turn, -1.0), spot.z, width, -7.0, sprout.shade(color, 0.04), color.lightened(0.07), [0.0, 0.5, 0.93, 0.86], 1.5, 0.0)


func _make_petals() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 22:
		var angle := random.randf_range(0.65, TAU - 0.65)
		var away := random.randf_range(INNER + 0.12, OUTER - 0.12)
		var at := Vector3(sin(angle) * away, random.randf() * 0.002, cos(angle) * away)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.7, 1.3))
		tool.set_uv(Vector2(random.randf(), clampf((angle - 0.4) * 2.0, 0.0, 1.0) * clampf((TAU - 0.4 - angle) * 2.0, 0.0, 1.0)))
		tool.set_color(Color("efd3da").lerp(Color("f7f1e6"), random.randf()))
		tool.set_normal(Vector3.UP)
		var edge: Array[Vector3] = [Vector3(0, 0, 0.016), Vector3(0.009, 0.002, 0.002), Vector3(0.006, 0.004, -0.012), Vector3(-0.006, 0.004, -0.012), Vector3(-0.009, 0.002, 0.002)]
		for j: int in range(1, 4):
			for corner: Vector3 in [edge[0], edge[j], edge[j + 1]]:
				tool.add_vertex(at + turn * corner)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/greenhouse/drift.gdshader")
	tool.set_material(paint)
	part(tool.commit(), Vector3(0, WATER + 0.003, 0)).name = "Petals"


func _make_fountain() -> void:
	_jet = ShaderMaterial.new()
	_jet.shader = load("res://game/props/greenhouse/jet.gdshader")
	_jet.set_shader_parameter(&"reach", JET_REACH)
	var arc := _jet_mesh()
	var drops := ParticleProcessMaterial.new()
	drops.direction = Vector3.UP
	drops.spread = 38.0
	drops.initial_velocity_min = 0.5
	drops.initial_velocity_max = 1.15
	drops.gravity = Vector3(0, -6.5, 0)
	drops.scale_min = 0.5
	drops.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.035
	var drop := SphereMesh.new()
	drop.radius = 0.0055
	drop.height = 0.013
	drop.radial_segments = 5
	drop.rings = 2
	drop.material = Blocks.material("#dbe8ea r0.1 a0.7")
	for angle: float in JET_ANGLES:
		var spout := pivot(Vector3.ZERO)
		spout.rotation.y = deg_to_rad(angle)
		var water := part(arc, Vector3(0, WATER + 0.1, JET_FROM), spout)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.custom_aabb = AABB(Vector3(-0.1, -0.2, -0.1), Vector3(0.2, 1.0, 0.9))
		var splash := GPUParticles3D.new()
		splash.amount = 26
		splash.lifetime = 0.42
		splash.process_material = drops
		splash.draw_pass_1 = drop
		splash.position = Vector3(0, WATER, JET_FROM + JET_REACH)
		splash.visibility_aabb = AABB(Vector3.ONE * -0.4, Vector3.ONE * 0.8)
		splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		splash.emitting = false
		spout.add_child(splash)
		_splashes.append(splash)
	_rush = loop("loop_greenhouse_fountain", Vector3(0, WATER, 0), -9.0, 20.0)


func _jet_mesh() -> ArrayMesh:
	const LONG := 22
	const SIDES := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in LONG + 1:
		for side: int in SIDES + 1:
			var way := Vector3(cos(TAU * side / SIDES), sin(TAU * side / SIDES), 0)
			tool.set_uv(Vector2(float(i) / LONG, float(side) / SIDES))
			tool.set_normal(way)
			tool.add_vertex(way * 0.009)
	for i: int in LONG:
		for side: int in SIDES:
			var a := i * (SIDES + 1) + side
			for index: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
				tool.add_index(index)
	tool.set_material(_jet)
	return tool.commit()


func _make_coins() -> void:
	# A floor of small round stones, and the coins on it.
	var stones := Flora.new(8)
	for i: int in 150:
		var angle := stones.random.randf_range(0.42, TAU - 0.42)
		var away := stones.random.randf_range(INNER + 0.05, OUTER - 0.05)
		var size := stones.random.randf_range(0.015, 0.045)
		stones.blob(Vector3(sin(angle) * away, BED, cos(angle) * away), Vector3(size, size * 0.4, size * stones.vary(0.9, 0.25)),
				stones.shade([Color("4b4f40"), Color("5d5a4a"), Color("3c4438")][i % 3], 0.15), 2, 6)
	part(stones.mesh(Flora.material(0.3, 0.0, 0.0)), Vector3.ZERO).name = "Stones"
	_coins = MultiMeshInstance3D.new()
	_coins.name = "Coins"
	_coins.multimesh = MultiMesh.new()
	_coins.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_coins.multimesh.mesh = _coin_mesh()
	_coins.multimesh.instance_count = MOST_COINS + 1
	_coins.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_coins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coins.custom_aabb = AABB(Vector3(-OUTER, 0, -OUTER), Vector3(OUTER * 2, 0.4, OUTER * 2))
	add_child(_coins)
	_lay_coins()


## Shows the coins thrown so far, and the one that was there before them.
func _lay_coins() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77 + _garden.visits
	var angle := 0.5 + random.randf() * 0.35
	var first := [sin(angle) * 3.45, cos(angle) * 3.45, random.randi() % 360]
	var all: Array = [first] + thrown
	_coins.multimesh.visible_instance_count = all.size()
	for i: int in all.size():
		var turn := deg_to_rad(float(all[i][2]))
		var lean := Basis(Vector3(cos(turn), 0, sin(turn)), 0.14)
		_coins.multimesh.set_instance_transform(i, Transform3D(lean * Basis(Vector3.UP, turn),
				Vector3(float(all[i][0]), BED + 0.012 + 0.0015 * (i % 5), float(all[i][1]))))


static func _coin_mesh() -> Mesh:
	return Blocks.cylinder_mesh(Vector3(0.034, 0.003, 0.034), "#e0b456 r0.32 m0.55")


func _make_dish() -> void:
	var pile := pivot(DISH + Vector3(0, 0.016, 0))
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in 13:
		var away := Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.0, 0.045)
		var coin := part(_coin_mesh(), Vector3(away.x, 0.0035 * floorf(i / 3.0), away.y), pile)
		coin.rotation = Vector3(random.randf_range(-0.25, 0.25), 0, random.randf_range(-0.25, 0.25))
	GreenhouseParts.join(pile, "pond coins").gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var tag := pivot(DISH + Vector3(-0.045, 0.028, 0.168))
	tag.rotation = Vector3(-0.42, 0.39, 0)
	GreenhouseParts.plate(self, "One each", Vector2(0.13, 0.034), Vector3.ZERO, tag)
	var take := handle("Take a coin", Vector3(0.24, 0.12, 0.24), DISH + Vector3(0, 0.06, 0), func(player: Player) -> void:
		if Hands.has(self, COIN_ID):
			Captions.say(self, "You already have a coin.")
			return
		Hands.of(player).take(_new_coin())
		sound("greenhouse_coin", DISH, -6.0))
	take.name = "Dish"


func _new_coin() -> Held:
	var coin := Held.new(COIN_ID, "Coin", Vector3(0.036, 0.012, 0.036))
	coin.verb = "Toss"
	coin.own_throw = true
	coin.pose = Transform3D(Basis.from_euler(Vector3(1.05, 0.3, 0)), Vector3(0.13, -0.15, -0.36))
	coin.mass = 0.05
	coin.on_use = func(player: Player) -> void: toss(player)
	part(_coin_mesh(), Vector3(0, 0.004, 0), coin)
	return coin


## The whole surface can be touched, wherever the player reaches it.
func _make_surface() -> void:
	const SLICES := 14
	var touch := Interactable.new()
	touch.name = "Surface"
	touch.prompt = "Touch the water"
	add_child(touch)
	var start := deg_to_rad(17.0)
	var width := (TAU - 2.0 * start) / SLICES
	for i: int in SLICES:
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(2.0 * OUTER * tan(width / 2.0) * 0.96, 0.03, OUTER - INNER)
		shape.shape = block
		var angle := start + width * (i + 0.5)
		shape.position = Vector3(sin(angle), 0, cos(angle)) * (INNER + OUTER) / 2.0 + Vector3.UP * WATER
		shape.rotation.y = angle
		touch.add_child(shape)
	touch.used.connect(func(player: Player) -> void:
		var eye := to_local(player.camera.global_position)
		var way := global_basis.inverse() * -player.camera.global_basis.z
		var hit: Variant = Plane(Vector3.UP, WATER).intersects_ray(eye, way)
		var at: Vector3 = hit if hit != null else Vector3(0, WATER, -3.2)
		ripple(at, 1.2)
		sound("greenhouse_ripple", at, -8.0, randf_range(0.9, 1.1)))


## A coin on its way. The whole path is worked out when it leaves the hand.
class Flight:
	const STEP := 0.03
	const LONGEST := 130

	var path := PackedVector3Array()
	var wet := false
	var bounce := Vector3.ZERO
	var age := 0.0
	var body: MeshInstance3D

	func plan(pond: Prop, is_open: Callable, from: Vector3, push: Vector3) -> void:
		var space := pond.get_world_3d().direct_space_state
		var at := from
		var speed := push
		path.append(at)
		for i: int in LONGEST:
			var next := at + speed * STEP
			var a := pond.to_local(at)
			var b := pond.to_local(next)
			if a.y > WATER and b.y <= WATER:
				var surface := a.lerp(b, inverse_lerp(a.y, b.y, WATER))
				if is_open.call(surface):
					path.append(pond.to_global(surface))
					wet = true
					return
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, 1))
			if not hit.is_empty():
				path.append((hit.position as Vector3) + (hit.normal as Vector3) * 0.03)
				bounce = speed.bounce(hit.normal) * 0.3
				return
			at = next
			speed += Vector3.DOWN * 9.8 * STEP
			path.append(at)
