class_name CasinoPoolBasin
extends Prop
## The pool of the Oasis Deck: its water, its glass, its lamps and the light it throws round the
## Porthole bar. The stone and tile are in tools/floors/casino_pool.py, which also gives `panes`
## and `outline`. The origin is the floor of level 63 at the elevator, so places here are the
## floor's own coordinates.

const GROUP := &"casino_pool"
const WATER_Y := 3.9
const BOTTOM := 1.25
const LOW := Vector3(12.45, 1.25, 0.35)
const HIGH := Vector3(17.72, 3.9, 9.65)
const PANE := Vector2(1.5, 3.3)
const RINGS := 8
const GOLD_SECONDS := 40.0
const TINTED: Array[String] = ["casino_pool_tile", "casino_pool_surface", "casino_pool_under", "casino_pool_wet", "casino_pool_scales", "casino_pool_pane", "casino_pool_shimmer", "casino_pool_sky"]
## The same as LAMPS in pool_water.gdshaderinc.
const LAMPS: Array[Vector3] = [Vector3(13.1, 3.42, 4.33), Vector3(12.72, 3.42, 8.04), Vector3(14.11, 3.42, 9.58), Vector3(16.45, 3.42, 8.14), Vector3(17.66, 3.42, 4.74), Vector3(16.41, 3.42, 1.82)]

@export var panes: Array = [] ## Pairs of [x, z], from which each pane runs to which.
@export var outline: Array = []

const OF_THE_BAR: Array[String] = ["PoolBarStool", "PoolBooth", "PoolBackBar", "PoolCounter", "PoolMixer", "PoolPortSouth", "PoolBarSign", "PoolShowSign", "PoolConsoleCard", "PoolMenu", "PoolContract"]
const OF_THE_DECK: Array[String] = ["PoolLounger", "PoolWarmLounger", "PoolUmbrella", "PoolTable", "PoolRadio", "PoolCabana", "PoolFire", "PoolBench", "PoolTelescope", "PoolShuffle", "PoolMusicBox", "PoolIce", "PoolStar", "PoolAdobe", "PoolDiveNote", "PoolScopeNote"]

var water: Water

var _materials: Array[ShaderMaterial] = []
var _rings := PackedVector4Array()
var _next_ring := 0
var _under: AudioStreamPlayer
var _muffle: AudioEffectLowPassFilter
var _muffled := false
var _bubbles: GPUParticles3D
var _spray: GPUParticles3D
var _since_stroke := 0.0
var _since_ring := 0.0
var _under_for := 0.0
var _wet_until := -1.0
var _clock := 0.0


static func of(node: Node) -> CasinoPoolBasin:
	return node.get_tree().get_first_node_in_group(GROUP) as CasinoPoolBasin if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	_rings.resize(RINGS)
	for id: String in TINTED:
		var material := Blocks.material(id) as ShaderMaterial
		material.set_shader_parameter(&"ground", global_position.y)
		material.set_shader_parameter(&"gold", 0.0)
		material.set_shader_parameter(&"rings", _rings)
		_materials.append(material)
	water = Water.new()
	water.name = "Water"
	water.size = Vector3(HIGH.x - LOW.x, WATER_Y - BOTTOM, HIGH.z - LOW.z)
	water.position = Vector3((LOW.x + HIGH.x) / 2.0, WATER_Y, (LOW.z + HIGH.z) / 2.0)
	add_child(water)
	water.entered.connect(_on_entered)
	water.left.connect(_on_left)
	_make_surface()
	_make_panes()
	_make_lamps()
	_make_shimmer()
	_bubbles = bubbles(self, 60, 1.4, 0.2)
	_make_spray()
	_under = AudioStreamPlayer.new()
	_under.stream = Sounds.stream("loop_gym_pool_under")
	_under.volume_db = -8.0
	add_child(_under)
	_muffle = AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz = 520.0
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"comet":
					turn_gold()))
	FloorManager.when_complete(_hide_what_is_shut_off)


func _tint(id: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(id, value)


## The night the comet comes back, the lamps under water burn gold for a while.
func turn_gold() -> void:
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void: _tint(&"gold", share), 0.0, 1.0, 3.0)
	tween.tween_interval(GOLD_SECONDS)
	tween.tween_method(func(share: float) -> void: _tint(&"gold", share), 1.0, 0.0, 6.0)


func _make_surface() -> void:
	var points := PackedVector2Array()
	for corner: Array in outline:
		points.append(Vector2(corner[0], corner[1]))
	if points.size() < 3:
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var places := PackedVector3Array()
	var normals := PackedVector3Array()
	for point: Vector2 in points:
		places.append(Vector3(point.x, WATER_Y, point.y))
		normals.append(Vector3.UP)
	var order := Geometry2D.triangulate_polygon(points)
	for i: int in range(0, order.size(), 3): # All the same way up
		var a := points[order[i]]
		if (points[order[i + 1]] - a).cross(points[order[i + 2]] - a) < 0.0:
			var kept := order[i + 1]
			order[i + 1] = order[i + 2]
			order[i + 2] = kept
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for id: String in ["surface", "under"]:
		var node := _still(sheet, "casino_pool_" + id)
		node.name = id.to_pascal_case()


func _still(mesh: Mesh, material: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Blocks.material(material)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var corners: Array[Vector3] = [a, b, c, a, c, d]
	var spots: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
	for i: int in 6:
		tool.set_normal(normal)
		tool.set_uv(spots[i])
		tool.add_vertex(corners[i])


func _make_panes() -> void:
	if panes.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(15.1, 0, 5.0)
	for pane: Array in panes:
		var a := Vector3(pane[0][0], PANE.x, pane[0][1])
		var b := Vector3(pane[1][0], PANE.x, pane[1][1])
		var up := Vector3.UP * (PANE.y - PANE.x)
		var out := (b + up - a).cross(b - a)
		if out.dot(a - middle) < 0.0: # The front is the dry side.
			_quad(tool, b, a, a + up, b + up)
		else:
			_quad(tool, a, b, b + up, a + up)
	_still(tool.commit(), "casino_pool_pane").name = "Panes"


func _make_lamps() -> void:
	var lens := CasinoPoolWet.new()
	for at: Vector3 in LAMPS:
		var way := (Vector3(15.0, at.y, 5.0) - at).normalized()
		var turn := Basis(Quaternion(Vector3.UP, way))
		lens.put(Shapes.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.1, 0.02), Vector2(0, 0.03)]), null, 16), Color("d8ffff"), Transform3D(turn, at), 1.0)
		lens.turned([Vector2(0.17, 0), Vector2(0.17, 0.02), Vector2(0.13, 0.03)] as Array[Vector2], at, Color("d9a441"), 16, turn)
	lens.done(self).name = "Lamps"


## Sheets just off the bar's ceiling, floor and walls, where the light of the pool moves.
func _make_shimmer() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part_of: Rect2 in [Rect2(8.15, -4.4, 11.65, 4.25), Rect2(8.15, 10.15, 11.65, 4.65), Rect2(8.15, -0.15, 3.2, 10.3), Rect2(18.15, -0.15, 1.65, 10.3)]:
		for y: float in [3.735, 0.012]:
			if y < 1.0 and part_of.position.x < 9.0 and part_of.position.y < -1.0:
				continue # Behind the bar and down the stairs
			var a := Vector3(part_of.position.x if y < 1.0 or part_of.position.y > 0.0 else 10.3, y, part_of.position.y)
			var b := Vector3(part_of.end.x, y, part_of.position.y)
			var c := Vector3(part_of.end.x, y, part_of.end.y)
			_quad(tool, a, b, c, Vector3(a.x, y, c.z))
	_quad(tool, Vector3(8.15, 0, 14.835), Vector3(19.8, 0, 14.835), Vector3(19.8, 3.74, 14.835), Vector3(8.15, 3.74, 14.835))
	_quad(tool, Vector3(19.835, 0, -1.9), Vector3(19.835, 0, 14.8), Vector3(19.835, 3.74, 14.8), Vector3(19.835, 3.74, -1.9))
	_quad(tool, Vector3(8.115, 0, 4.4), Vector3(8.115, 0, 14.8), Vector3(8.115, 3.74, 14.8), Vector3(8.115, 3.74, 4.4))
	_still(tool.commit(), "casino_pool_shimmer").name = "Shimmer"


## Air that rises from wherever the node is and ends at the surface.
func bubbles(parent: Node3D, count: int, seconds: float, spread: float) -> GPUParticles3D:
	var made := GPUParticles3D.new()
	made.amount = count
	made.lifetime = seconds
	made.local_coords = false
	made.emitting = false
	var moves := ParticleProcessMaterial.new()
	moves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	moves.emission_sphere_radius = spread
	moves.direction = Vector3.UP
	moves.spread = 25.0
	moves.initial_velocity_min = 0.2
	moves.initial_velocity_max = 0.55
	moves.gravity = Vector3(0, 0.45, 0)
	moves.scale_min = 0.35
	moves.scale_max = 1.3
	made.process_material = moves
	var bead := QuadMesh.new()
	bead.size = Vector2.ONE * 0.035
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/gym/pool_bubble.gdshader") as Shader
	look.set_shader_parameter(&"top", global_position.y + WATER_Y)
	bead.material = look
	made.draw_pass_1 = bead
	made.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 5, 4))
	parent.add_child(made)
	return made


func _make_spray() -> void:
	_spray = GPUParticles3D.new()
	_spray.amount = 90
	_spray.lifetime = 0.95
	_spray.one_shot = true
	_spray.explosiveness = 0.95
	_spray.emitting = false
	_spray.local_coords = false
	var moves := ParticleProcessMaterial.new()
	moves.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	moves.emission_ring_axis = Vector3.UP
	moves.emission_ring_radius = 0.3
	moves.emission_ring_inner_radius = 0.12
	moves.emission_ring_height = 0.05
	moves.direction = Vector3.UP
	moves.spread = 32.0
	moves.initial_velocity_min = 1.2
	moves.initial_velocity_max = 4.2
	moves.scale_min = 0.4
	moves.scale_max = 1.3
	_spray.process_material = moves
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE * 0.045
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/gym/pool_bubble.gdshader") as Shader
	look.set_shader_parameter(&"drop", true)
	drop.material = look
	_spray.draw_pass_1 = drop
	_spray.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	add_child(_spray)


## Rings spreading from a point on the surface.
func ripple(at: Vector3, strength: float) -> void:
	_rings[_next_ring] = Vector4(at.x, at.z, 0.0, strength)
	_next_ring = (_next_ring + 1) % RINGS
	set_process(true)


## Something hit the water. `strength` is about 1 for a person falling in.
func splash(at: Vector3, strength: float) -> void:
	ripple(at, clampf(strength, 0.1, 1.6) * 0.8)
	if strength > 0.45:
		_spray.position = Vector3(at.x, WATER_Y, at.z)
		_spray.amount_ratio = clampf(strength * 0.7, 0.15, 1.0)
		(_spray.process_material as ParticleProcessMaterial).initial_velocity_max = 2.0 + 2.2 * strength
		_spray.restart()
	var size := "big" if strength > 1.05 else "small" if strength > 0.4 else "plop"
	sound("gym_pool_splash_" + size, Vector3(at.x, WATER_Y, at.z), lerpf(-16.0, 0.0, clampf(strength, 0.0, 1.0)), randf_range(0.92, 1.08))


## Rings only have to be kept while they spread.
func _process(delta: float) -> void:
	var busy := false
	for i: int in RINGS:
		if _rings[i].w > 0.0:
			_rings[i].z += delta
			if _rings[i].z > 5.0:
				_rings[i].w = 0.0
			busy = true
	for i: int in 3: # Only the tiles, the surface and its underside show them.
		_materials[i].set_shader_parameter(&"rings", _rings)
	if not busy:
		set_process(false)


func _set_muffled(on: bool) -> void:
	if on == _muffled:
		return
	_muffled = on
	if on:
		AudioServer.add_bus_effect(0, _muffle)
		_under.play()
		return
	for i: int in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == _muffle:
			AudioServer.remove_bus_effect(0, i)
			break
	_under.stop()


func _exit_tree() -> void:
	_set_muffled(false)


func is_wet() -> bool:
	return _clock < _wet_until or water.swimmer != null


func dry() -> void:
	_wet_until = -1.0


func _on_entered(player: Player, speed: float) -> void:
	var at := to_local(player.global_position)
	if speed > 0.8:
		splash(at, clampf(speed / 6.5, 0.3, 1.5))
	else:
		sound("gym_pool_wade", at, -8.0)
		ripple(at, 0.25)
	_under_for = 0.0
	player.hint_changed.emit("[Shift]  Swim faster     Look down to dive     [Ctrl]  Sink")


func _on_left(player: Player) -> void:
	_set_muffled(false)
	if not is_inside_tree() or not player.is_inside_tree(): # The floor is going away.
		return
	_bubbles.emitting = false
	_wet_until = _clock + 60.0
	sound("gym_pool_wade", to_local(player.global_position), -6.0, 1.1)


func _physics_process(delta: float) -> void:
	_clock += delta
	var player := water.swimmer
	if player == null:
		return
	var at := to_local(player.global_position)
	var speed := player.velocity.length()
	var eyes := to_local(player.camera.global_position)
	var under := player.is_under_water()
	_set_muffled(under)
	_since_ring += delta * clampf(speed, 0.0, 2.0)
	if _since_ring > 0.42 and eyes.y > WATER_Y - 0.7:
		_since_ring = 0.0
		ripple(at, 0.10 + speed * 0.13)
	if speed > 0.6:
		_since_stroke += delta * (0.75 + speed * 0.25)
		if _since_stroke > 1.05:
			_since_stroke = 0.0
			if not player.swimming:
				sound("gym_pool_wade", at, -14.0, randf_range(0.9, 1.1))
			elif under:
				sound("gym_pool_kick", eyes, -8.0, randf_range(0.9, 1.1))
			else:
				sound("gym_pool_stroke_%d" % randi_range(1, 3), eyes, -9.0, randf_range(0.93, 1.07))
	_bubbles.global_position = player.camera.global_position - player.camera.global_basis.z * 0.15 + Vector3.DOWN * 0.35
	if under:
		_under_for += delta
		_bubbles.emitting = fmod(_under_for, 3.4) < 0.9
	else:
		if _under_for > 1.5:
			sound("gym_pool_breath_deep" if _under_for > 9.0 else "gym_pool_breath", eyes, -6.0, randf_range(0.95, 1.05))
		_under_for = 0.0
		_bubbles.emitting = false


## The water hides the deck from the bar, and most of the bar from the deck, but the card would
## draw both. So whoever stands well inside one leaves out the other's furniture.
func _hide_what_is_shut_off() -> void:
	var bar: Array[Node3D] = []
	var deck: Array[Node3D] = []
	for node: Node in get_parent().get_children():
		var prop := node as Node3D
		if prop == null:
			continue
		if OF_THE_BAR.any(func(start: String) -> bool: return prop.name.begins_with(start)):
			bar.append(prop)
		elif OF_THE_DECK.any(func(start: String) -> bool: return prop.name.begins_with(start)):
			deck.append(prop)
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		var camera := get_viewport().get_camera_3d()
		if camera == null:
			return
		var eye := to_local(camera.global_position)
		var in_bar := eye.x > 8.2 and eye.y > 0.0 and eye.y < 3.2
		var on_deck := eye.x > 2.0 and eye.y > 5.2
		for prop: Node3D in deck:
			prop.visible = not in_bar
		for prop: Node3D in bar:
			prop.visible = not on_deck)
	add_child(clock)
