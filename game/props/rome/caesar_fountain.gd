class_name RomeCaesarFountain
extends Prop
## Caesar's statue over a dry basin at the end of the bedroom, and everything Calpurnia
## dreams about it. The basin has never been connected. Asleep, it runs.
##
## The whole dream is a function of one number, `show_at(seconds)`, so it can be left at any moment.

signal noticed(piece: int)

const LONG := 68.0
const TOP := 0.62 # Of the plinth.
const RIM := 0.42
const JETS := 100
const CRIES: Array[float] = [7.0, 25.0, 50.0]
const STILL := Vector2(56.5, 60.0) # The water stops in the air.
const PIECES: Array[String] = ["statue", "spouts", "blood", "Romans", "hands"]
## What Caesar says of each, when the sleeper has looked at it. The words are the play's.
const SAID: Array[String] = [
	"“She dreamt tonight she saw my statue,”",
	"“Which like a fountain with an hundred spouts”",
	"“Did run pure blood”",
	"“and many lusty Romans\nCame smiling”",
	"“and did bathe their hands in it.”",
]
const SINCE: Array[float] = [8.0, 16.0, 38.0, 30.0, 45.0] # When each piece can be noticed.
const ROMANS: Array[Vector2] = [Vector2(-1.55, 0.95), Vector2(1.6, 0.9), Vector2(-2.05, 0.05), Vector2(2.05, -0.05), Vector2(-1.25, 1.9), Vector2(1.75, 1.95), Vector2(-2.35, 1.2), Vector2(2.4, 1.05)]

var seconds := 0.0
var dreaming := false
var seen: Array[bool] = [false, false, false, false, false]
## How the house feels about the dream, awake: -1 is Calpurnia's reading and 1 is Decius's.
var mood := 0.0

var _clock := 0.0
var _jets: MultiMeshInstance3D
var _jet_water: ShaderMaterial
var _flood: MeshInstance3D
var _flood_water: ShaderMaterial
var _pool: MeshInstance3D
var _robes: Array[MeshInstance3D] = []
var _curtains: Array[MeshInstance3D] = []
var _columns: Array[Node3D] = []
var _lamps: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _drone: AudioStreamPlayer3D
var _falls: AudioStreamPlayer3D
var _voice: Voice
var _cried := 0
var _gaze := 0.0
var _gazing := -1
var _shown_mood := 0.0
var _running := 0.0
var _struck := false


func _ready() -> void:
	add_to_group(&"caesar_fountain")
	_make_water()
	_make_robes()
	for spot: Array in [[Vector3(-1.72, 0, -1.02), 0.17], [Vector3(1.72, 0, -1.02), 0.17], [Vector3(-2.92, 0, 1.8), 0.15], [Vector3(2.86, 0, 1.8), 0.15]]:
		_columns.append(_column(spot[0], spot[1]))
	for z: float in [0.5, 3.1, 5.7]: # One at each window.
		for side: float in [-1.0, 1.0]:
			var cloth := part(RomeCaesarHouse.curtain(0.62, 3.0, 5), Vector3(3.0, 0.42, z + side * 0.62))
			cloth.rotation.y = -PI / 2.0
			var linen := RomeCaesarHouse.painted("cloth")
			linen.set_shader_parameter(&"dye", Color("cdbf9f"))
			cloth.material_override = linen
			cloth.set_instance_shader_parameter(&"hang", 3.0)
			cloth.extra_cull_margin = 1.6
			_curtains.append(cloth)
		tube([Vector3(3.0, 3.44, z - 1.15), Vector3(3.0, 3.44, z + 1.15)] as Array[Vector3], 0.014, "#7a5a30 r0.42 m0.85")
	for x: float in [-1.28, 1.28]:
		var at := Vector3(x, 1.56, -0.55)
		_flames.append(RomeFlame.add(self, at, 0.12))
		_lamps.append(lamp(at + Vector3(0, 0.15, 0.1), Color("ffb066"), 0.75, 4.2))
	_drone = loop("loop_rome_caesar_dream", Vector3(0, 2, 3), -5.0, 24.0)
	_falls = loop("loop_rome_caesar_spouts", Vector3(0, 0.6, 0), -4.0, 14.0)
	_voice = Voice.add_to(self, Vector3(0.6, 1.0, 5.6))
	_rest()


## Starts it for somebody lying in the bed.
func begin() -> void:
	seconds = 0.0
	_clock = 0.0
	_cried = 0
	_struck = false
	_gaze = 0.0
	dreaming = true
	seen = [false, false, false, false, false]
	set_process(true)
	_drone.volume_db = -30.0
	_drone.play()
	_falls.volume_db = -40.0
	_falls.play()
	show_at(0.0)


func stop() -> void:
	if not dreaming:
		return
	dreaming = false
	if _voice.is_inside_tree(): # Not when the floor itself is going.
		_voice.quiet()
	_rest()


## The house's answer to a piece placed on the tablet.
func answer(to: float) -> void:
	mood = clampf(to, -1.0, 1.0)
	set_process(true)


func _process(delta: float) -> void:
	if dreaming:
		_clock += delta * (1.0 - _hold(seconds))
		seconds += delta
		show_at(seconds)
		_notice(delta)
		if _cried < CRIES.size() and seconds > CRIES[_cried]:
			_cried += 1
			_voice.speak("rome_caesar/cry_%d" % _cried)
		if not _struck and seconds > CRIES[2] + 1.6:
			_struck = true
			var rome := Rome.of(self)
			if rome != null:
				rome.strike(0.8)
		return
	_clock += delta
	_shown_mood = move_toward(_shown_mood, mood, delta * 0.7)
	_show_mood()
	if is_equal_approx(_shown_mood, mood) and is_zero_approx(mood):
		_rest()


## Everything in the dream, at one moment of it.
func show_at(now: float) -> void:
	var run := smoothstep(14.0, 24.0, now) * (1.0 + 0.35 * smoothstep(50.0, 53.0, now))
	var red := smoothstep(36.0, 44.0, now)
	var deep := smoothstep(13.0, 24.0, now)
	var wind := smoothstep(4.0, 13.0, now) * (0.65 + 0.35 * sin(_clock * 0.6)) * (1.0 - 0.8 * _hold(now))
	_jets.visible = run > 0.0
	_jet_water.set_shader_parameter(&"clock", _clock)
	_jet_water.set_shader_parameter(&"run", minf(run, 1.0))
	_jet_water.set_shader_parameter(&"girth", 0.006 + 0.004 * maxf(run - 0.5, 0.0))
	_jet_water.set_shader_parameter(&"red", red)
	_jet_water.set_shader_parameter(&"glow", 0.35)
	_flood.visible = deep > 0.0
	_flood.position.y = 0.012 + 0.045 * deep
	_flood_water.set_shader_parameter(&"clock", _clock)
	_flood_water.set_shader_parameter(&"level", deep)
	_flood_water.set_shader_parameter(&"red", smoothstep(40.0, 57.0, now) * 9.5)
	_flood_water.set_shader_parameter(&"hands", smoothstep(43.0, 48.0, now))
	_show_pool(minf(run, 1.0), red)
	for i: int in _robes.size():
		var up := smoothstep(27.0 + i * 0.9, 34.0 + i * 0.9, now)
		var robe := _robes[i]
		robe.visible = up > 0.0
		robe.position.y = lerpf(-2.0, 0.0, up)
		var bow := smoothstep(43.0, 50.0, now) * 0.2
		robe.rotation.x = bow + 0.02 * sin(_clock * 0.8 + i)
		robe.set_instance_shader_parameter(&"clock", _clock + i * 2.0)
		robe.set_instance_shader_parameter(&"stain", smoothstep(44.0 + i * 0.5, 60.0, now) * (0.75 + 0.1 * (i % 3)))
	for i: int in _curtains.size():
		_curtains[i].set_instance_shader_parameter(&"clock", _clock + i * 1.3)
		_curtains[i].set_instance_shader_parameter(&"lift", wind)
	for i: int in _columns.size():
		var breath := smoothstep(5.0, 14.0, now) * sin(_clock * 1.35 + (i % 2) * 0.5)
		_columns[i].scale = Vector3(1.0 + 0.13 * breath, 1.0, 1.0 + 0.13 * breath)
	for node: Node in get_tree().get_nodes_in_group(&"caesar_garden"):
		(node as GeometryInstance3D).set_instance_shader_parameter(&"dream", smoothstep(5.0, 26.0, now))
		(node as GeometryInstance3D).set_instance_shader_parameter(&"clock", _clock)
	for i: int in _lamps.size():
		_lamps[i].light_energy = lerpf(0.75, 0.3, smoothstep(1.0, 6.0, now)) + 1.0 * red
		_lamps[i].light_color = Color("ffb066").lerp(Color("ff3a24"), red)
		_flames[i].visible = true
	_drone.volume_db = lerpf(-30.0, -5.0, smoothstep(2.0, 10.0, now)) - 25.0 * smoothstep(62.0, 67.0, now)
	_falls.volume_db = lerpf(-40.0, 0.0, minf(run, 1.0)) - 36.0 * _hold(now)


## How the sleeper's eyes are: x is night, y how far shut.
static func eyes(now: float) -> Vector2:
	var shut := smoothstep(0.0, 2.2, now) * (1.0 - smoothstep(3.2, 6.0, now)) + smoothstep(63.0, 65.0, now) * (1.0 - smoothstep(66.0, LONG, now))
	return Vector2(1.0 if now > 2.7 and now < 65.5 else 0.0, clampf(shut, 0.0, 1.0))


func _hold(now: float) -> float:
	return smoothstep(STILL.x, STILL.x + 0.5, now) * (1.0 - smoothstep(STILL.y, STILL.y + 0.4, now))


## Where to look for each piece of the dream.
func place_of(piece: int) -> Vector3:
	return to_global([Vector3(0, TOP + 1.65, 0), Vector3(0.1, TOP + 0.75, 0.6), Vector3(0, 0.1, 1.6), Vector3(-1.6, 1.2, 0.95), Vector3(1.0, 0.4, 0.55)][piece])


func _notice(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or seconds > 62.0:
		return
	var best := -1
	var near := 0.18
	for i: int in PIECES.size():
		if seen[i] or seconds < SINCE[i]:
			continue
		var away := (-camera.global_basis.z).angle_to(place_of(i) - camera.global_position)
		if away < near:
			near = away
			best = i
	_gaze = _gaze + delta if best == _gazing and best >= 0 else 0.0
	_gazing = best
	if _gaze > 1.1:
		_gaze = -2.4 # Let the words be read before the next.
		seen[best] = true
		_gazing = -1
		Captions.say(self, SAID[best], 3.4)
		sound("rome_caesar_notice", Vector3(0, 1.4, 3.0), -9.0, 0.8 + 0.12 * best)
		noticed.emit(best)


func _show_mood() -> void:
	var good := maxf(_shown_mood, 0.0)
	var bad := maxf(-_shown_mood, 0.0)
	_running = good
	_jets.visible = good > 0.02
	_jet_water.set_shader_parameter(&"clock", _clock)
	_jet_water.set_shader_parameter(&"run", good * 0.8)
	_jet_water.set_shader_parameter(&"red", 0.0)
	_jet_water.set_shader_parameter(&"girth", 0.006)
	_jet_water.set_shader_parameter(&"glow", 0.25)
	_show_pool(good, 0.0)
	if good > 0.02 and not _falls.playing:
		_falls.play()
	elif good <= 0.02 and _falls.playing:
		_falls.stop()
	_falls.volume_db = lerpf(-30.0, -8.0, good)
	for i: int in _lamps.size():
		_lamps[i].light_energy = 0.75 * (1.0 - bad) + 0.9 * good
		_lamps[i].light_color = Color("ffb066")
		_flames[i].visible = bad < 0.35 + 0.4 * i
	for i: int in _curtains.size():
		_curtains[i].set_instance_shader_parameter(&"clock", _clock * (1.0 + bad) + i * 1.3)
		_curtains[i].set_instance_shader_parameter(&"lift", bad * (0.4 + 0.3 * sin(_clock * 1.7 + i)) + good * 0.08)


## Everything as it is by day.
func _rest() -> void:
	_jets.visible = false
	_flood.visible = false
	_pool.visible = false
	for robe: MeshInstance3D in _robes:
		robe.visible = false
	for i: int in _curtains.size():
		_curtains[i].set_instance_shader_parameter(&"lift", 0.02 + 0.03 * (i % 2))
		_curtains[i].set_instance_shader_parameter(&"clock", i * 1.3)
	for column: Node3D in _columns:
		column.scale = Vector3.ONE
	if is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(&"caesar_garden"):
			(node as GeometryInstance3D).set_instance_shader_parameter(&"dream", 0.0)
	for i: int in _lamps.size():
		_lamps[i].light_energy = 0.75
		_lamps[i].light_color = Color("ffb066")
		_flames[i].visible = true
	_drone.stop()
	_falls.stop()
	_shown_mood = 0.0
	mood = 0.0
	set_process(false)


func _make_water() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 44
	_jet_water = RomeCaesarHouse.painted("spouts")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var straw := CylinderMesh.new()
	straw.top_radius = 0.5
	straw.bottom_radius = 0.5
	straw.height = 1.0
	straw.radial_segments = 5
	straw.rings = 13
	straw.cap_top = false
	straw.cap_bottom = false
	# Standing on its end, so that height runs from 0 to 1.
	var tool := SurfaceTool.new()
	tool.append_from(Shapes.loose(straw), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	many.mesh = tool.commit()
	many.instance_count = JETS
	for i: int in JETS:
		var turn := TAU * i * 0.618
		var high := lerpf(0.35, 1.68, pow(float(i) / JETS, 0.8))
		var wide := lerpf(0.33, 0.16, high / 1.7)
		var from := Vector3(sin(turn) * wide, TOP + high, cos(turn) * wide * 0.8)
		var up := dice.randf_range(0.2, 1.7)
		var fall := (up + sqrt(up * up + 19.6 * (from.y - RIM + 0.1))) / 9.8
		var out := (dice.randf_range(0.5, 0.95) - wide) / fall
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, from))
		many.set_instance_custom_data(i, Color(sin(turn) * out, up, cos(turn) * out, fall))
	_jets = MultiMeshInstance3D.new()
	_jets.multimesh = many
	_jets.material_override = _jet_water
	_jets.custom_aabb = AABB(Vector3(-1.2, 0, -1.2), Vector3(2.4, 3.2, 2.4))
	_jets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_jets)
	_pool = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.001), Vector2(0.92, 0), Vector2(0.92, -0.01)]), null, 40), Vector3(0, 0.1, 0))
	var still := StandardMaterial3D.new()
	still.roughness = 0.04
	still.metallic_specular = 0.9
	still.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pool.material_override = still
	_flood_water = RomeCaesarHouse.painted("flood")
	var places := PackedVector4Array()
	for spot: Vector2 in ROMANS:
		var toward := spot.normalized() * 1.12
		places.append(Vector4(toward.x + spot.x * 0.12, toward.y + spot.y * 0.12, 0, 0))
	_flood_water.set_shader_parameter(&"places", places)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(6.3, 8.2)
	sheet.center_offset = Vector3(-0.02, 0, 2.77)
	sheet.material = _flood_water
	_flood = part(sheet, Vector3.ZERO)
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _show_pool(run: float, red: float) -> void:
	_pool.visible = run > 0.02
	_pool.position.y = lerpf(0.12, RIM - 0.05, run)
	(_pool.material_override as StandardMaterial3D).albedo_color = Color(0.03, 0.1, 0.13, 0.75).lerp(Color(0.32, 0.0, 0.01, 0.96), red)


func _make_robes() -> void:
	var standing := RomeCaesarHouse.mesh_of("rome_standing")
	var grieving := RomeCaesarHouse.mesh_of("rome_grieving")
	for i: int in ROMANS.size():
		var robe := MeshInstance3D.new()
		robe.mesh = standing if i % 2 == 0 else grieving
		var wool := RomeCaesarHouse.painted("cloth")
		wool.set_shader_parameter(&"dye", Color("e9e2d2") if i != 5 else Color("8f8a80"))
		robe.material_override = wool
		robe.position = Vector3(ROMANS[i].x, -2.0, ROMANS[i].y)
		robe.rotation.y = atan2(-ROMANS[i].x, -ROMANS[i].y)
		robe.scale = Vector3.ONE * (0.97 + 0.03 * (i % 3))
		robe.set_instance_shader_parameter(&"hang", 1.5)
		robe.set_instance_shader_parameter(&"sway", 0.02)
		robe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(robe)
		_robes.append(robe)


func _column(at: Vector3, r: float) -> Node3D:
	var tall := 3.75
	var stand := pivot(at)
	var marble := "rome_marble_carved"
	lathe([Vector2(0, 0), Vector2(r * 1.35, 0), Vector2(r * 1.4, 0.04), Vector2(r * 1.3, 0.08), Vector2(r * 1.12, 0.1), Vector2(r * 1.2, 0.14), Vector2(r * 1.02, 0.18), Vector2(r, 0.2),
			Vector2(r * 0.99, 1.4), Vector2(r * 0.86, tall - 0.35), Vector2(r * 0.95, tall - 0.33), Vector2(r * 0.95, tall - 0.3), Vector2(r * 0.87, tall - 0.29), Vector2(r * 1.3, tall - 0.12), Vector2(0, tall - 0.12)] as Array[Vector2], Vector3(0, 0.08, 0), marble, stand)
	box(Vector3(r * 2.9, 0.08, r * 2.9), Vector3(0, 0.04, 0), marble, stand)
	box(Vector3(r * 2.9, 0.06, r * 2.9), Vector3(0, tall - 0.03, 0), marble, stand)
	lathe([Vector2(r * 1.015, 0), Vector2(r * 1.012, 1.0)] as Array[Vector2], Vector3(0, 0.28, 0), "#7c2f25 r0.7", stand)
	Blocks.add_shape(self, "Column%d" % _columns.size(), Vector3(r * 2.2, tall, r * 2.2), at + Vector3.UP * tall / 2.0)
	return stand
