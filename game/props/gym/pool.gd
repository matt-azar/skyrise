class_name GymPool
extends Prop
## The natatorium's basin and the water in it. Everything about the pool asks
## `GymPool.of(self)`: lamps, waves, warmth, ropes, splashes, laps and dives.
##
## The water is never drawn as such. `pool_water.gdshaderinc` lets the tiles, the
## surface, the gallery's windows and the swimmer's eyes work out how much of it
## they look through. This script keeps them all in step.

signal changed(what: StringName)
signal splashed(at: Vector3, strength: float)
signal judged(marks: Array[float], name_of_dive: String)

const GROUP := &"gym_pool"
const WATER_Y := 3.88
const LOW := Vector3(10.6, 0.28, -12.5)
const HIGH := Vector3(18.1, 3.88, 12.5)
const LANES: Array[float] = [11.85, 14.35, 16.85]
const RINGS := 20
const STROKE_SECONDS := 1.05
const FOLDER := "res://game/props/gym/"
const TEXTURES := "res://art/textures/gym_pool/"
const NEAR := 40.0

var water: Water
var laps: GymPoolLaps
var ivy: GymPoolIvy
var things: GymPoolThings
var goggles := false:
	set(value):
		goggles = value
		_look()
## Seconds the pool has been running. The shaders use the same clock.
var clock := 0.0
## What the switches and the pump room set. Kept in the save.
var settings: Dictionary = {"lamps": true, "ropes": true, "waves": 0.0, "heat": 82.0, "clarity": 1.0, "chlorine": 0.5, "pump": true, "air": false}

var _materials: Array[ShaderMaterial] = []
var _haze: MeshInstance3D
var _under: AudioStreamPlayer
var _muffle: AudioEffectLowPassFilter
var _muffled := false
var _rings := PackedVector4Array()
var _next_ring := 0
var _lamps := 1.0
var _waves := 0.0
var _heat := 0.0
var _since_stroke := 0.0
var _since_ring := 0.0
var _under_for := 0.0
var _glows: ShaderMaterial
var _steam: ShaderMaterial
var _steam_sheets: Array[MeshInstance3D] = []
var _bubbles: GPUParticles3D
var _spray: GPUParticles3D
var _player: Player
var _speaker: Voice
var _curtain: GPUParticles3D
var _jets: AudioStreamPlayer3D
var _wet := 0.0
var _last_foot := Vector3.INF
var _prints: MultiMeshInstance3D
var _next_print := 0


static func of(node: Node) -> GymPool:
	return node.get_tree().get_first_node_in_group(GROUP) as GymPool if node.is_inside_tree() else null


## Tells `action` whenever something about the pool changes, with what it was.
static func hear(node: Node, action: Callable) -> void:
	var pool := of(node)
	if pool != null:
		pool.changed.connect(action)


## The lane a place is in, counting from 0, or -1 outside the basin.
static func lane_at(at: Vector3) -> int:
	return clampi(floori((at.x - LOW.x) / 2.5), 0, 2) if at.x > LOW.x and at.x < HIGH.x else -1


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_rings.resize(RINGS)
	_make_water()
	_make_windows()
	_make_lamps()
	_make_steam()
	_make_sprays()
	_make_prints()
	for child: Node3D in [GymPoolLaps.new(), GymPoolThings.new(), GymPoolIvy.new()]:
		child.set(&"pool", self)
		if child is GymPoolLaps:
			laps = child as GymPoolLaps
		elif child is GymPoolThings:
			things = child as GymPoolThings
		else:
			ivy = child as GymPoolIvy
		add_child(child)
	_lamps = 1.0 if settings.lamps else 0.0
	_look()
	_process(0.0)


# Settings

func value(what: StringName) -> Variant:
	return settings[String(what)]


## Changes something about the pool. Everyone hears `changed`.
func put(what: StringName, new_value: Variant) -> void:
	if settings[String(what)] == new_value:
		return
	settings[String(what)] = new_value
	_look()
	changed.emit(what)
	GymClub.tell(self, &"pool", {"what": what, "value": new_value})


func capture() -> Dictionary:
	return {"settings": settings.duplicate(), "ivy": ivy.count, "laps": laps.capture()}


func restore(state: Dictionary) -> void:
	settings.merge(state.get("settings", {}), true)
	ivy.count = int(state.get("ivy", ivy.count))
	laps.restore(state.get("laps", []))
	_lamps = 1.0 if settings.lamps else 0.0
	_waves = settings.waves
	_look()
	changed.emit(&"all")


## Says a line of data/voices/gym_pool.json, from the loudspeaker over the blocks or some other place.
func announce(line: String, at := Vector3.INF) -> void:
	if _speaker == null:
		_speaker = Voice.add_to(self)
		_speaker.earshot = 34.0
	_speaker.global_position = to_global(Vector3(14.35, 7.3, -13.0)) if at == Vector3.INF else at
	_speaker.speak("gym_pool/" + line)


## Three empty chairs hold up three cards.
func judge(score: float, name_of_dive: String) -> void:
	var marks: Array[float] = []
	for i: int in 3:
		marks.append(clampf(snappedf(score + randf_range(-0.45, 0.45), 0.5), 0.0, 10.0))
	judged.emit(marks, name_of_dive)
	GymClub.tell(self, &"dive", {"name": name_of_dive, "score": score})


# What it looks like

func _tint(id: StringName, new_value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(id, new_value)


func _shader(file: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(FOLDER + file + ".gdshader") as Shader
	return _keep(material)


func _keep(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter(&"net_picture", load(TEXTURES + "net.png"))
	material.set_shader_parameter(&"wave_picture", load(TEXTURES + "waves.png"))
	material.set_shader_parameter(&"ground", global_position.y)
	_materials.append(material)
	return material


func _make_water() -> void:
	_keep(Blocks.material("gym_pool_tile") as ShaderMaterial)
	_keep(Blocks.material("gym_pool_step") as ShaderMaterial)
	var middle := Vector3((LOW.x + HIGH.x) / 2.0, WATER_Y, 0)
	water = Water.new()
	water.name = "Water"
	water.size = Vector3(HIGH.x - LOW.x, WATER_Y - LOW.y, HIGH.z - LOW.z)
	water.position = middle
	add_child(water)
	water.entered.connect(_on_entered)
	water.left.connect(_on_left)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(HIGH.x - LOW.x, HIGH.z - LOW.z)
	sheet.subdivide_width = 14
	sheet.subdivide_depth = 74
	for file: String in ["pool_surface", "pool_under"]:
		var node := part(sheet, middle)
		node.name = file.to_pascal_case()
		node.material_override = _shader(file)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 0.3
	var veil := QuadMesh.new()
	_haze = part(veil, Vector3.ZERO)
	_haze.name = "Haze"
	_haze.material_override = _shader("pool_haze")
	_haze.material_override.render_priority = 100
	_haze.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	_haze.visibility_range_end = 0.0
	_haze.ignore_occlusion_culling = true
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.hide()
	_under = AudioStreamPlayer.new()
	_under.stream = Sounds.stream("loop_gym_pool_under")
	_under.volume_db = -8.0
	add_child(_under)
	_muffle = AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz = 520.0


## The panes the gallery looks through. The frames and holes are in the props data.
func _make_windows() -> void:
	var glass := _shader("pool_pane")
	var panes := MeshInstance3D.new()
	panes.name = "Panes"
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pane: Array in GymPoolData.WINDOWS:
		var quad := QuadMesh.new()
		quad.size = pane[1]
		var turn := Basis(Vector3.UP, PI if pane[2] == "north" else -PI / 2.0)
		tool.append_from(quad, 0, Transform3D(turn, pane[0]))
	panes.mesh = tool.commit()
	panes.material_override = glass
	panes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panes)


func _make_lamps() -> void:
	_curtain = bubbles(520, 6.5, 0.1)
	_curtain.position = Vector3(14.35, 0.34, -6.0)
	var rise := _curtain.process_material as ParticleProcessMaterial
	rise.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rise.emission_box_extents = Vector3(3.6, 0.02, 0.05)
	rise.spread = 6.0
	rise.gravity = Vector3(0, 0.06, 0)
	_curtain.visibility_aabb = AABB(Vector3(-4, -0.5, -1.5), Vector3(8, 4.2, 3))
	_curtain.preprocess = 5.0
	add_child(_curtain)
	_jets = loop("loop_gym_pool_jets", Vector3(14.35, WATER_Y, 0), -9.0, 26.0)
	_glows = ShaderMaterial.new()
	_glows.shader = load(FOLDER + "pool_glow.gdshader") as Shader
	var lens := lathe([Vector2(0.145, 0.0), Vector2(0.1, 0.022), Vector2(0.0, 0.03)] as Array[Vector2], Vector3.ZERO, GymClub.WHITE).mesh
	get_child(get_child_count() - 1).free()
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = lens
	made.instance_count = GymPoolData.LAMPS.size()
	for i: int in GymPoolData.LAMPS.size():
		var at: Vector3 = GymPoolData.LAMPS[i]
		var out := Vector3.LEFT if at.x > 18.0 else Vector3.RIGHT if at.x < 10.7 else Vector3.BACK
		made.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, out)), at + out * 0.005))
	var node := MultiMeshInstance3D.new()
	node.name = "Lamps"
	node.multimesh = made
	node.material_override = _glows
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


func _make_steam() -> void:
	_steam = ShaderMaterial.new()
	_steam.shader = load(FOLDER + "pool_steam.gdshader") as Shader
	_steam.set_shader_parameter(&"wave_picture", load(TEXTURES + "waves.png"))
	for i: int in 3:
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(7.4, 24.8)
		var node := part(sheet, Vector3(14.35, WATER_Y + 0.12 + i * 0.22, 0))
		node.material_override = _steam
		node.set_instance_shader_parameter(&"layer", float(i))
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.hide()
		_steam_sheets.append(node)


func _make_sprays() -> void:
	_bubbles = bubbles(90, 1.4, 0.25)
	add_child(_bubbles)
	_spray = GPUParticles3D.new()
	_spray.amount = 110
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
	moves.gravity = Vector3(0, -9.8, 0)
	moves.scale_min = 0.4
	moves.scale_max = 1.3
	_spray.process_material = moves
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE * 0.045
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "pool_bubble.gdshader") as Shader
	look.set_shader_parameter(&"drop", true)
	drop.material = look
	_spray.draw_pass_1 = drop
	_spray.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	add_child(_spray)


## Air rising from wherever the node is, until it reaches the surface.
func bubbles(count: int, seconds: float, spread: float) -> GPUParticles3D:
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
	moves.turbulence_enabled = true
	moves.turbulence_noise_strength = 0.35
	moves.turbulence_noise_scale = 1.6
	made.process_material = moves
	var bead := QuadMesh.new()
	bead.size = Vector2.ONE * 0.03
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "pool_bubble.gdshader") as Shader
	look.set_shader_parameter(&"top", global_position.y + WATER_Y)
	bead.material = look
	made.draw_pass_1 = bead
	made.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 5, 6))
	return made


func _look() -> void:
	if _curtain == null:
		return
	_tint(&"murk", float(settings.clarity) * (0.4 if goggles else 1.0) * (1.0 if settings.pump else 1.5))
	_curtain.emitting = settings.air
	var busy: bool = settings.waves > 0.0 or settings.air
	if busy != _jets.playing:
		if busy:
			_jets.play()
		else:
			_jets.stop()


## Rings spreading from a point on the surface.
func ripple(at: Vector3, strength: float) -> void:
	_rings[_next_ring] = Vector4(at.x, at.z, 0.0, strength)
	_next_ring = (_next_ring + 1) % RINGS


## Something hit the water. `strength` is about 1 for a person falling in.
func splash(at: Vector3, strength: float) -> void:
	ripple(at, clampf(strength, 0.1, 1.6) * 0.8)
	if strength > 0.45:
		ripple(at + Vector3(0.12, 0, 0.1), strength * 0.4)
		_spray.global_position = to_global(Vector3(at.x, surface_at(at), at.z))
		_spray.amount_ratio = clampf(strength * 0.7, 0.15, 1.0)
		_spray.speed_scale = 1.0
		(_spray.process_material as ParticleProcessMaterial).initial_velocity_max = 2.0 + 2.2 * strength
		_spray.restart()
	var size := "big" if strength > 1.05 else "small" if strength > 0.4 else "plop"
	sound("gym_pool_splash_" + size, at, lerpf(-16.0, 0.0, clampf(strength, 0.0, 1.0)), randf_range(0.92, 1.08))
	splashed.emit(at, strength)


## Height of the surface over a place, in the basin's own space.
func surface_at(at: Vector3) -> float:
	return WATER_Y + swell(at)


## The same as swell() in pool_water.gdshaderinc.
func swell(at: Vector3) -> float:
	if _waves < 0.001:
		return 0.0
	return _waves * (sin(at.z * 1.15 + clock * 2.1) * 0.62 + sin(at.z * 2.3 + at.x * 0.7 + clock * 3.1) * 0.25
			+ sin(at.x * 1.3 - clock * 1.4) * 0.13)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position) if camera != null else Vector3.ZERO
	clock += delta
	for i: int in RINGS:
		if _rings[i].w > 0.0:
			_rings[i].z += delta
			if _rings[i].z > 6.0:
				_rings[i].w = 0.0
	_lamps = move_toward(_lamps, 1.0 if settings.lamps else 0.0, delta * 1.6)
	_waves = move_toward(_waves, settings.waves, delta * 0.02)
	_heat = move_toward(_heat, clampf((float(settings.heat) - 84.0) / 13.0, 0.0, 1.0), delta * 0.12)
	if eye.x > 7.0 or eye.y > 6.0: # Nobody sees it from the rest of the club.
		_tint(&"clock", clock)
		_tint(&"rings", _rings)
		_tint(&"lamps", _lamps)
		_tint(&"waves", _waves)
		_tint(&"above", 1.0)
		_tint(&"thanks", ivy.thanks if ivy != null else Vector4.ZERO)
		_glows.set_shader_parameter(&"power", _lamps)
	for sheet: MeshInstance3D in _steam_sheets:
		sheet.visible = _heat > 0.01
	if _heat > 0.01:
		_steam.set_shader_parameter(&"thickness", _heat)
	var wet := is_in_water(eye)
	_haze.visible = wet
	if wet:
		_haze.global_position = camera.global_position
	_set_muffled(wet)


func is_in_water(at: Vector3) -> bool:
	return at.x > LOW.x and at.x < HIGH.x and at.z > LOW.z and at.z < HIGH.z and at.y > 0.0 and at.y < surface_at(at)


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


# The swimmer

func swimmer() -> Player:
	return water.swimmer


func _on_entered(player: Player, speed: float) -> void:
	var at := to_local(player.global_position)
	if speed > 0.8:
		splash(at, clampf(speed / 6.5, 0.3, 1.5))
		_bubbles.global_position = player.global_position + Vector3.UP * 0.6
		_bubbles.emitting = true
	else:
		sound("gym_pool_wade", at, -8.0)
		ripple(at, 0.25)
	_under_for = 0.0
	if _wet <= 0.0:
		player.hint_changed.emit("[Shift]  Swim faster     Look down to dive     [Ctrl]  Sink")


func _on_left(player: Player) -> void:
	if not is_inside_tree() or not player.is_inside_tree(): # The floor is going away.
		return
	_wet = 40.0
	_last_foot = to_local(player.global_position)
	sound("gym_pool_wade", _last_foot, -6.0, 1.1)


func _physics_process(delta: float) -> void:
	var player := water.swimmer
	if player == null:
		_bubbles.emitting = false
		_leave_prints(delta)
		return
	var at := to_local(player.global_position)
	player.water = global_position.y + surface_at(at)
	var speed := player.velocity.length()
	var eyes := to_local(player.camera.global_position)
	var under := player.is_under_water()
	_since_ring += delta * clampf(speed, 0.0, 2.0)
	if _since_ring > 0.42 and eyes.y > WATER_Y - 0.7:
		_since_ring = 0.0
		ripple(at, 0.10 + speed * 0.13)
	if speed > 0.6:
		_since_stroke += delta * (0.75 + speed * 0.25)
		if _since_stroke > STROKE_SECONDS:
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
		_bubbles.amount_ratio = 1.0 if _under_for < 0.9 else 0.22
	else:
		if _under_for > 1.5:
			sound("gym_pool_breath_deep" if _under_for > 9.0 else "gym_pool_breath", eyes, -6.0, randf_range(0.95, 1.05))
		_under_for = 0.0
		_bubbles.emitting = false


## Wet feet leave marks on the deck, which dry one by one.
func _make_prints() -> void:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.26)
	made.mesh = quad
	made.instance_count = 40
	for i: int in 40:
		made.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(14.35, 1.0, 0)))
		made.set_instance_custom_data(i, Color(-100.0, 0, 0))
	_prints = MultiMeshInstance3D.new()
	_prints.name = "Footprints"
	_prints.multimesh = made
	_prints.custom_aabb = AABB(Vector3(8, 3.9, -15), Vector3(12, 5, 30))
	var look := ShaderMaterial.new()
	look.shader = load(FOLDER + "pool_print.gdshader") as Shader
	_prints.material_override = look
	_prints.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_prints)


## A towel dries the player off.
func dry() -> void:
	_wet = 0.0


func is_wet() -> bool:
	return _wet > 0.0


func _leave_prints(delta: float) -> void:
	if _wet <= 0.0:
		return
	_wet -= delta
	(_prints.material_override as ShaderMaterial).set_shader_parameter(&"clock", clock)
	if _player == null or not _player.is_on_floor():
		return
	var at := to_local(_player.global_position)
	var way := at - _last_foot
	if _last_foot == Vector3.INF or way.length() < 0.62:
		return
	_last_foot = at
	var ahead := Vector3(way.x, 0, way.z).normalized()
	var side := ahead.cross(Vector3.UP) * (0.1 if _next_print % 2 == 0 else -0.1)
	var turn := Basis(ahead.cross(Vector3.UP), ahead, Vector3.UP)
	_prints.multimesh.set_instance_transform(_next_print, Transform3D(turn, at + side + Vector3.UP * 0.007))
	_prints.multimesh.set_instance_custom_data(_next_print, Color(clock, 1.0 if _next_print % 2 == 0 else -1.0, 0))
	_next_print = (_next_print + 1) % 40
