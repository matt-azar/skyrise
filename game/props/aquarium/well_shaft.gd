class_name WellShaft
extends Prop
## The Well itself: its water, its walls, and what is under them. It stands on
## level 4 with the origin on its axis. The bell and the rim above it ask it for
## light, ripples and answers.

const GROUP := &"well_shaft"
const HALF := Vector2(3.0, 2.7)
const SURFACE := 3.65
const BRICK := -26.8
const ROCK := -30.5
const MOUTH := -35.0
const WINDOW := 0.7
const WINDOW_HEIGHT := 1.6
const NEAR := 26.0
const DEEP := -20.0
const LAMP_REACH := 14.0
const LAMP_COLOR := Color(1.5, 1.42, 1.2)
## Names of the storeys the Well passes, painted under the line of each floor.
const STOREYS: Array[Array] = [
	["5", 4.0], ["4", 0.0], ["3", -4.0], ["2", -8.0], ["L", -16.0], ["B1", -19.0], ["B2", -22.0], ["B3", -25.0],
]
const RISE := 0.04

var tank: Tank
var giant: WellGiant
## How far the lamps below have come out of the dark, 0 to 1.
var far_lights := 0.0
## How many times something has knocked back.
var answers := 0

var _surface: MeshInstance3D
var _surface_look: ShaderMaterial
var _looks: Array[ShaderMaterial] = []
var _lid: MeshInstance3D
var _night: MeshInstance3D
var _snow: MultiMeshInstance3D
var _snow_look: ShaderMaterial
var _bubble_look: ShaderMaterial
var _bubbles: MultiMeshInstance3D
var _tower: MultiMeshInstance3D
var _tower_look: ShaderMaterial
var _lit: Array[int] = []
var _ring := Vector4.ZERO
var _level: Tween
var _answering := false
var _riding := false
var _deep := false
var _until_dark := 9.0
var _until_shadow := 0.0
var _shade := 0.0
var _burst := 0.0


static func of(from: Node) -> WellShaft:
	return from.get_tree().get_first_node_in_group(GROUP) as WellShaft


func _ready() -> void:
	add_to_group(GROUP)
	_until_shadow = randf_range(80.0, 200.0)
	await _find_tank()
	if not is_inside_tree():
		return
	tank.fed.connect(func(_food: StringName) -> void: fed_at(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))))
	_build_walls()
	await FloorManager.breathe(self)
	_build_trim()
	await FloorManager.breathe(self)
	_build_surface()
	await FloorManager.breathe(self)
	_build_windows()
	await FloorManager.breathe(self)
	_build_drift()
	await FloorManager.breathe(self)
	_build_tower()
	await FloorManager.breathe(self)
	giant = WellGiant.new(_deep_look(preload("res://game/props/aquarium/well_giant.gdshader")))
	add_child(giant)


## The floor may already have the tank. If not, the Well brings its own.
func _find_tank() -> void:
	for node: Node in FloorManager.siblings(self):
		if node is Tank and (node as Tank).tank_id == "well":
			tank = node as Tank
			if not tank.is_filled:
				await tank.filled
			return
	tank = Tank.new()
	tank.name = "Tank"
	tank.tank_id = "well"
	tank.position = Vector3(-14.0, 0, 10.3)
	add_child(tank)


# --- What others use ---

## The world height of the water's top.
func water_height() -> float:
	return global_position.y + SURFACE


## A material in this water. Everything in the Well must get its own here.
func look(shader: Shader, values := {}) -> ShaderMaterial:
	var made := tank.wet(shader, values)
	_looks.append(made)
	return made


## Puts the bell's lamp somewhere in the world, or out with a strength of 0.
func set_lamp(at: Vector3, strength: float) -> void:
	tank.set_lamp(at, LAMP_REACH if strength > 0.0 else 0.0, LAMP_COLOR * strength)


## Tells the Well where the rider's eyes are. A height above the water ends it.
func follow(eye: Vector3, delta: float) -> void:
	_riding = eye.y < water_height()
	var under := eye.y - global_position.y
	_lid.visible = under > -2.0
	_night.visible = under < DEEP
	_night.global_position = eye
	_snow_look.set_shader_parameter(&"middle", eye if _riding else global_position + Vector3(0, 0.7, 0))
	_snow_look.set_shader_parameter(&"hollow", 0.95 if _riding else 0.0)
	if (under < DEEP) != _deep:
		_deep = under < DEEP
		_widen(_deep)
		_snow_look.set_shader_parameter(&"room", Vector3(9, 8, 9) if _deep else Vector3(6, 6, 5.4))
	_watch_tower(under, delta)


func ripple(at: Vector2, strength := 1.0) -> void:
	_ring = Vector4(global_position.x + at.x, global_position.z + at.y, 0.0, strength)


## The bell's place at the water line, or null when it is not in it.
func part_water(at: Vector3, radius: float) -> void:
	_surface_look.set_shader_parameter(&"bell", Vector4(at.x, at.z, radius, 1.0 if radius > 0.0 else 0.0))


## Something dropped in. After a while, something is said about it.
func fed_at(at: Vector2) -> void:
	ripple(at)
	answer(randf_range(5.0, 8.0))


## Three knocks from below, and the water a little higher.
func answer(wait: float, knocks := "aquarium_well_knock") -> void:
	if _answering:
		return
	_answering = true
	await get_tree().create_timer(wait, false).timeout
	if not is_inside_tree():
		return
	_answering = false
	answers += 1
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var ear := player.camera.global_position if player != null else global_position
	# From straight below, wherever they are.
	var from := to_local(ear)
	Sounds.play(self, knocks, Vector3(from.x * 0.5, minf(from.y, SURFACE) - 5.0, from.z * 0.5), 2.0)
	_burst = 1.0
	ripple(Vector2.ZERO, 0.7)
	if _level != null:
		_level.kill()
	_level = create_tween()
	_level.tween_property(_surface, "position:y", SURFACE + RISE, 5.0).set_trans(Tween.TRANS_SINE)
	_level.tween_interval(70.0)
	_level.tween_property(_surface, "position:y", SURFACE, 25.0).set_trans(Tween.TRANS_SINE)


func water_risen() -> float:
	return _surface.position.y - SURFACE


# --- Every frame ---

func _process(delta: float) -> void:
	if giant == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var away := player.global_position.distance_to(global_position + Vector3.UP * 2.0) if player != null else 0.0
	if away > NEAR and not _riding:
		_bubbles.hide()
		_snow.hide()
		return
	_bubbles.show()
	_snow.show()
	if _ring.w > 0.0:
		_ring.z += delta
		if _ring.z > 9.0:
			_ring.w = 0.0
		_surface_look.set_shader_parameter(&"ring", _ring)
	_burst = move_toward(_burst, 0.0, delta / 7.0)
	_bubble_look.set_shader_parameter(&"amount", 0.12 + 0.88 * _burst)
	if player != null:
		_watch_windows(player, delta)
	_dim_windows()


## Once in a long while something fills the shaft while they are down there.
func _watch_windows(player: Player, delta: float) -> void:
	var at := to_local(player.global_position)
	if _riding or giant.passing or at.y > 2.0 or absf(at.x) > 6.2 or absf(at.z) > 5.4:
		return
	_until_shadow -= delta
	if _until_shadow <= 0.0:
		_until_shadow = randf_range(420.0, 900.0)
		shadow()


func shadow() -> void:
	giant.fill_shaft()
	_burst = 0.6
	Sounds.play(self, "aquarium_well_song", Vector3(0, -6, 0), -6.0, 0.8)


func _dim_windows() -> void:
	var shade := giant.shade()
	if is_equal_approx(shade, _shade):
		return
	_shade = shade
	for child: Node in tank.get_children():
		if child is OmniLight3D:
			(child as OmniLight3D).light_energy = 1.5 * float(tank.facts.power) * tank.brightness * (1.0 - 0.85 * shade)


func _watch_tower(under: float, delta: float) -> void:
	var bright := float(_snow_look.get_shader_parameter(&"lamp").w) if _snow_look.get_shader_parameter(&"lamp") != null else 0.0
	var wanted := smoothstep(-33.5, -37.0, under) if bright <= 0.0 else 0.0
	# Eyes take a few seconds to open, and one lamp to shut.
	far_lights = move_toward(far_lights, wanted, delta / (5.0 if wanted > far_lights else 0.5))
	_tower.visible = far_lights > 0.0
	_tower_look.set_shader_parameter(&"seen", smoothstep(0.15, 1.0, far_lights))
	if far_lights < 0.9:
		return
	_until_dark -= delta
	if _until_dark <= 0.0:
		_until_dark = randf_range(16.0, 38.0)
		window_goes_dark()


func window_goes_dark() -> void:
	_tower_look.set_shader_parameter(&"dark", _lit.pick_random())
	_tower_look.set_shader_parameter(&"dark_amount", 0.0)
	create_tween().tween_method(func(amount: float) -> void:
			_tower_look.set_shader_parameter(&"dark_amount", amount), 0.0, 1.0, 1.1)


## Out of the shaft there is water on every side, not only in a box.
func _widen(wide: bool) -> void:
	var low := tank.global_position + tank.water.position
	var high := tank.global_position + tank.water.end
	if wide:
		low -= Vector3(80, 80, 80)
		high += Vector3(80, 0, 80)
	for look_of: ShaderMaterial in _looks:
		look_of.set_shader_parameter(&"box_min", low)
		look_of.set_shader_parameter(&"box_max", high)


# --- Building ---

func _deep_look(shader: Shader) -> ShaderMaterial:
	return look(shader)


func _add(id: String, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var node := Blocks.add_mesh(self, id, mesh, at)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Goes round the shaft from the top down, then out along the underside of the
## rock. The higher parts are straight, and the rest leans and bulges.
func _build_walls() -> void:
	var material := look(preload("res://game/props/aquarium/well_wall.gdshader"), {
		"glaze": load("res://art/textures/aq_glaze/color.jpg"),
		"glaze_normal": load("res://art/textures/aq_glaze/normal.jpg"),
		"ground": global_position.y, "middle": global_position,
		"window": Vector3(HALF.x, HALF.y, WINDOW), "window_height": WINDOW_HEIGHT,
		"brick_top": BRICK, "rock_top": ROCK,
	})
	const SIDE := 16
	var around: Array[Vector2] = []
	var corners_of: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i: int in 4:
		for j: int in SIDE:
			around.append(corners_of[i].lerp(corners_of[(i + 1) % 4], float(j) / SIDE) * HALF)
	var noise := FastNoiseLite.new()
	noise.seed = 1962
	noise.frequency = 0.32
	noise.fractal_octaves = 3
	var rows: Array[Vector2] = [Vector2(4.0, 0.995), Vector2(-26.0, 0.995)] # Height, and how far out.
	var h := -26.8
	while h > MOUTH:
		rows.append(Vector2(h, 1))
		h -= 0.42
	for out: float in [1.0, 1.12, 1.35, 1.8, 2.6, 4.0, 7.0, 16.0]:
		rows.append(Vector2(MOUTH + (out - 1.0) * 0.12, out))
	var kit := WellKit.new()
	for row: Vector2 in rows:
		var loose := smoothstep(-26.2, -28.0, row.x) * 0.07 + smoothstep(ROCK + 0.8, ROCK - 2.0, row.x) * 0.75
		for p: Vector2 in around:
			var flat := Vector3(p.x * row.y, row.x, p.y * row.y)
			var bend := noise.get_noise_3dv(flat)
			var out_way := Vector3(p.x, 0, p.y).normalized()
			var at := flat + out_way * (bend * 1.3 + 0.32) * loose
			if row.x <= MOUTH + 0.01 or row.y > 1.0:
				at.y += noise.get_noise_3dv(flat * 1.7 + Vector3(40, 0, 0)) * 1.3
			kit.add_corner(at, -out_way, Color.WHITE)
	var count := around.size()
	for i: int in rows.size() - 1:
		for j: int in count:
			var a := i * count + j
			var b := i * count + (j + 1) % count
			kit.add_triangle(a, a + count, b)
			kit.add_triangle(b, a + count, b + count)
	_add("Walls", kit.mesh(material))


## Everything fixed to the walls, in one mesh: the depth strip, the storeys'
## names, the rungs, two pipes, and a door.
func _build_trim() -> void:
	var kit := WellKit.new()
	var north := -HALF.y + 0.03
	for storey: Array in STOREYS:
		kit.words(storey[0], 0.8, Transform3D(Basis.IDENTITY, Vector3(-0.25, float(storey[1]) - 0.82, north + 0.004)), WellKit.PAINT, "bold")
		kit.words(storey[0], 0.5, Transform3D(Basis(Vector3.UP, PI), Vector3(1.9, float(storey[1]) - 0.7, HALF.y - 0.03)), WellKit.PAINT, "bold")
	# Meters of water, on brass, as far as the tile goes.
	kit.box(Vector3(0.09, SURFACE + 0.3 - BRICK, 0.014), Vector3(1.06, (SURFACE + 0.3 + BRICK) / 2.0, north), WellKit.OLD_BRASS, 1.0)
	for i: int in 61:
		var whole := i % 2 == 0
		var y := SURFACE - i * 0.5
		if y < BRICK:
			break
		kit.box(Vector3(0.24 if whole else 0.15, 0.022, 0.02), Vector3(1.06 + (0.05 if whole else 0.0), y, north + 0.006), WellKit.BRASS, 1.0)
		if whole and i % 4 == 0 and absf(y - WINDOW_HEIGHT) > 0.1:
			kit.words(str(i / 2), 0.17, Transform3D(Basis.IDENTITY, Vector3(1.32, y, north + 0.004)), WellKit.BRASS, "sign", 0.6)
	kit.words("STREET", 0.2, Transform3D(Basis.IDENTITY, Vector3(-0.28, -15.82, north + 0.006)), WellKit.PAINT, "sign")
	# Rungs, for whoever built it. They stop before the rock does.
	for i: int in 113:
		var y := 3.9 - i * 0.31
		var lean := 0.0 if i < 104 else (i - 103) * 0.05
		kit.rod(Vector3(-HALF.x + 0.13, y, -0.24 + lean), Vector3(-HALF.x + 0.13 - lean * 0.4, y - lean, 0.24 + lean), 0.014, WellKit.IRON, 0.4, 5)
	for z: float in [-0.24, 0.24]:
		kit.box(Vector3(0.03, 34.5, 0.03), Vector3(-HALF.x + 0.1, 3.95 - 17.25, z), WellKit.IRON, 0.4)
	for x: float in [2.72, 2.5]:
		kit.rod(Vector3(x, 3.9, -HALF.y + 0.14), Vector3(x, BRICK - 1.5 - x, -HALF.y + 0.14), 0.055, WellKit.OLD_BRASS, 0.8, 10)
		for i: int in 11:
			kit.rod(Vector3(x, 2.6 - i * 3.0, -HALF.y + 0.14), Vector3(x, 2.5 - i * 3.0, -HALF.y + 0.14), 0.085, WellKit.BRASS, 1.0, 10)
	# The windows' inner rims.
	for turn: int in 4:
		var way := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2.0)
		var far := HALF.y if turn % 2 == 0 else HALF.x
		var place := WellKit.facing(-way, way * (far - 0.01) + Vector3.UP * WINDOW_HEIGHT)
		var rim: Array[Vector2] = [Vector2(0.86, 0.0), Vector2(0.82, 0.05), Vector2(0.72, 0.07), Vector2(0.67, 0.05), Vector2(0.67, -0.02)]
		kit.lathe(rim, place, WellKit.BRASS, 1.0, 40)
		kit.rivets(16, 0.785, 0.018, place * Transform3D(Basis.IDENTITY, Vector3.UP * 0.055), WellKit.BRASS)
	_add_door(kit, Vector3(-0.3, -29.75, -HALF.y + 0.02))
	# Bolted on where the walls end.
	var sign_at := Transform3D(Basis(Vector3.BACK, PI + 0.05), Vector3(0.15, -33.7, -HALF.y + 0.2))
	kit.rounded(Vector3(0.62, 0.62, 0.03), 0.01, sign_at.origin, WellKit.ENAMEL, 0.0, sign_at.basis)
	kit.words("L", 0.42, sign_at.translated_local(Vector3(0, 0, 0.018)), Color("#12222c"), "bold")
	kit.box(Vector3(0.05, 0.05, 1.0), sign_at.origin + Vector3(0, 0, -0.5), WellKit.IRON, 0.5)
	_add("Trim", kit.mesh(look(preload("res://game/props/aquarium/well_thing.gdshader"))))


## Somebody's front door, eight storeys under the street.
func _add_door(kit: WellKit, at: Vector3) -> void:
	var green := Color("#1f3b33")
	var frame := Color("#7b7768")
	kit.box(Vector3(0.12, 2.5, 0.12), at + Vector3(-0.54, 1.25, 0.03), frame)
	kit.box(Vector3(0.12, 2.5, 0.12), at + Vector3(0.54, 1.25, 0.03), frame)
	kit.box(Vector3(1.32, 0.16, 0.18), at + Vector3(0, 2.55, 0.05), frame)
	kit.box(Vector3(0.96, 0.08, 0.1), at + Vector3(0, 2.11, 0.03), frame)
	kit.box(Vector3(1.4, 0.14, 0.42), at + Vector3(0, -0.07, 0.2), Color("#4c4a44"))
	kit.box(Vector3(0.96, 2.07, 0.05), at + Vector3(0, 1.035, 0.0), green)
	for x: float in [-0.22, 0.22]:
		kit.rounded(Vector3(0.32, 0.72, 0.03), 0.012, at + Vector3(x, 1.55, 0.03), green.lightened(0.06))
		kit.rounded(Vector3(0.32, 0.6, 0.03), 0.012, at + Vector3(x, 0.5, 0.03), green.lightened(0.06))
	kit.box(Vector3(0.96, 0.36, 0.02), at + Vector3(0, 2.32, 0.0), Color("#0a0d0d"))
	kit.box(Vector3(0.24, 0.05, 0.02), at + Vector3(0, 0.98, 0.035), WellKit.BRASS, 1.0)
	kit.ball(0.034, at + Vector3(0.38, 1.0, 0.08), WellKit.BRASS, 1.0)
	kit.words("4", 0.13, Transform3D(Basis.IDENTITY, at + Vector3(0, 1.8, 0.03)), WellKit.BRASS, "serif_bold", 1.0)
	kit.rounded(Vector3(0.7, 0.03, 0.36), 0.012, at + Vector3(0, 0.015, 0.24), Color("#5d4630"))


func _build_surface() -> void:
	_surface_look = look(preload("res://game/props/aquarium/well_surface.gdshader"))
	var old := tank.get_node_or_null(^"Surface") as MeshInstance3D
	if old != null:
		old.hide()
	var sheet := PlaneMesh.new()
	sheet.size = HALF * 2.0
	sheet.material = _surface_look
	_surface = _add("Water", sheet, Vector3.UP * SURFACE)
	# The street would show in the shaft, far down. This is in front of it.
	var black := look(preload("res://game/props/aquarium/well_thing.gdshader"))
	var lid := WellKit.new().box(Vector3(HALF.x * 2.0, 0.01, HALF.y * 2.0), Vector3.ZERO, Color.BLACK)
	_lid = _add("Lid", lid.mesh(black), Vector3.UP * -15.4)
	# And this is in front of the sky, once there are no walls.
	var night := WellKit.new()
	night.add(Shapes.sphere(Vector3.ONE * 320.0, null, 24), Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO), Color.BLACK)
	_night = _add("Night", night.mesh(black))
	_night.custom_aabb = AABB(Vector3.ONE * -170.0, Vector3.ONE * 340.0)
	_night.sorting_offset = -100.0
	_night.hide()


func _build_windows() -> void:
	var material := look(preload("res://game/props/aquarium/well_pane.gdshader"))
	for turn: int in 4:
		var way := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2.0)
		var far := HALF.y if turn % 2 == 0 else HALF.x
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * WINDOW * 2.0
		quad.material = material
		var pane := _add("Pane%d" % turn, quad, way * (far + 0.04) + Vector3.UP * WINDOW_HEIGHT)
		pane.rotation.y = turn * PI / 2.0
		var tap := handle("Tap the glass", Vector3(1.4, 1.4, 0.05), way * (far + 0.23) + Vector3.UP * WINDOW_HEIGHT, _on_tapped.bind(way * far))
		tap.rotation.y = turn * PI / 2.0
	var plates := WellKit.new()
	for turn: int in 4:
		var out := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2.0)
		var wall := (HALF.y if turn % 2 == 0 else HALF.x) + 0.2
		var at := Transform3D(Basis(Vector3.UP, turn * PI / 2.0), out * (wall + 0.0195) + Vector3.UP * 0.425)
		plates.words("THE WELL", 0.05, at.translated_local(Vector3(0, 0.02, 0)), Color("#1a1408"))
		plates.words("DEPTH            M", 0.024, at.translated_local(Vector3(0, -0.035, 0)), Color("#1a1408"))
	plates.words("BELL", 0.036, Transform3D(Basis.IDENTITY, Vector3(1.55, 1.475, HALF.y + 0.232)), Color("#1a1408"))
	part(plates.mesh(WellBell._paint()), Vector3.ZERO)
	var button := handle("Send the bell down", Vector3(0.2, 0.26, 0.12), Vector3(1.55, 1.36, HALF.y + 0.26), _on_called)
	button.name = "Call"


func _on_tapped(_player: Player, at: Vector3) -> void:
	sound("button", at + Vector3.UP * WINDOW_HEIGHT, -12.0, 0.5)
	tank.startle(tank.to_local(to_global(at + Vector3.UP * WINDOW_HEIGHT)))
	if randf() < 0.4:
		answer(randf_range(2.5, 4.0), "aquarium_well_tap")


func _on_called(_player: Player) -> void:
	sound("click", Vector3(1.55, 1.36, HALF.y + 0.2), -4.0, 0.8)
	var bell := get_tree().get_first_node_in_group(WellBell.GROUP) as WellBell
	if bell != null:
		bell.send_down()


func _drift(id: String, count: int, shader_values: Dictionary, spread: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	quad.material = look(preload("res://game/props/aquarium/well_snow.gdshader"), shader_values)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = count
	var dice := RandomNumberGenerator.new()
	dice.seed = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), pow(dice.randf(), 3.0) * spread))
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = many
	node.custom_aabb = AABB(Vector3(-8, -52, -8), Vector3(16, 60, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return node


func _build_drift() -> void:
	_snow = _drift("Snow", 420, {"middle": global_position + Vector3(0, 0.7, 0)}, 1.6)
	_snow_look = _snow.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	_bubbles = _drift("Bubbles", 90, {
		"middle": global_position + Vector3(0.9, 0.0, -0.9), "room": Vector3(1.5, 7.2, 1.3), "drift": Vector3(0, 0.42, 0),
		"bubble": 1.0, "amount": 0.12,
	}, 1.2)
	_bubble_look = _bubbles.multimesh.mesh.surface_get_material(0) as ShaderMaterial


## A tower like this one, hanging point down, with some of its lamps on.
func _build_tower() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var places: Array[Transform3D] = []
	var lights: Array[Color] = []
	var tiers: Array[Vector3] = [Vector3(9, 9, 0), Vector3(7, 9, 9), Vector3(5, 7, 18), Vector3(3, 5, 25), Vector3(1, 5, 30)] # Columns, rows, first row.
	for tier: Vector3 in tiers:
		var half := tier.x * 1.0
		for side: int in 3: # The near face, and a sliver of both others.
			for column: int in int(tier.x):
				for row: int in int(tier.y):
					var storey := int(tier.z) + row
					if dice.randf() > (0.92 if storey in [4, 5] else (0.62 if side == 0 else 0.45)):
						continue
					var across := (column + 0.5) * 2.0 - half
					var at := Vector3(across, -storey * 2.6, half)
					var turn := 0.0
					if side > 0:
						turn = PI / 2.0 if side == 1 else -PI / 2.0
						at = Vector3(half if side == 1 else -half, -storey * 2.6, across)
					places.append(Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(0.95, 1.5, 1.0)), at))
					var warm := Color(1.0, 0.72, 0.36).lerp(Color(0.85, 0.85, 0.8), dice.randf() * 0.4) * dice.randf_range(0.9, 2.2)
					if storey in [4, 5]:
						warm = Color(0.15, 0.8, 0.85) * dice.randf_range(1.2, 1.9)
					if side == 0 and storey > 1 and storey < 18:
						_lit.append(lights.size())
					lights.append(Color(warm.r, warm.g, warm.b, dice.randf()))
	places.append(Transform3D(Basis.from_scale(Vector3(1.8, 1.8, 1)), Vector3(0, -97, 0)))
	lights.append(Color(2.2, 0.12, 0.08, 2.0))
	var quad := QuadMesh.new()
	_tower_look = ShaderMaterial.new()
	_tower_look.shader = preload("res://game/props/aquarium/well_tower.gdshader")
	quad.material = _tower_look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, lights[i])
	_tower = MultiMeshInstance3D.new()
	_tower.name = "Lamps"
	_tower.multimesh = many
	_tower.position = Vector3(2.0, -45.0, -44.0)
	_tower.rotation.y = 0.16
	_tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tower.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_tower)
	_tower.hide()
