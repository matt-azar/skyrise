class_name HauntedWake
extends Node3D
## The wake, once all seven are at rest: the hall fills with warm light, a waltz
## plays, and the dead dance for a minute and a half. It lives in
## floors/haunted_house/floor.tscn and starts on the news "wake", which the
## candelabrum in the hall sends. It can be held again. When it is over it sends
## the news "wake_over".
##
## The music carries through the house, so it works wherever the player is.

const GROUP := &"haunted_wake"
const MUSIC := "haunted_waltz"
const GATHER := 5.0 ## They greet each other before the music starts.
const LAST_TURN := 88.0 ## When the music comes to rest, counted from its start.
const BOW_SECONDS := 3.6
const BEAT := 60.0 / 122.0
const APART := 0.34 ## Half the space between two partners.
const WARM := Color(1.0, 0.72, 0.42)
## Who dances with whom. The first of each pair leads.
const PAIRS: Array[Array] = [["josiah", "adelaide"], ["finch", "odile"], ["ambrose", "tansy"]]

var time := 0.0
var is_running := false

var _house: HauntedHouse
var _music: AudioStreamPlayer3D
var _lights: Array[OmniLight3D] = []
var _dancers: Dictionary[String, HauntedGhost] = {}
var _motes: CPUParticles3D
var _bowed := false


static func is_on(from: Node) -> bool:
	var wake := from.get_tree().get_first_node_in_group(GROUP) as HauntedWake
	return wake != null and wake.is_running


func _ready() -> void:
	add_to_group(GROUP)
	position.y = Building.lift("haunted_house", 1) # From the hall's floor.
	set_process(false)
	_house = HauntedHouse.of(self)
	if _house != null:
		_house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"wake":
				begin())


func begin() -> void:
	if is_running:
		return
	is_running = true
	_bowed = false
	time = 0.0
	_house.memory["wake"] = true
	_light_up()
	for id: String in HauntedHouse.data().spirits:
		var ghost := HauntedGhost.add_to(self, id)
		ghost.warmth = 0.65
		_dancers[id] = ghost
	_place(0.0)
	for id: String in _dancers:
		_dancers[id].appear(randf_range(2.0, 3.6), 0.85)
	for pair: Array in PAIRS: # The gentlemen ask.
		_dancers[pair[0]].bow(GATHER * 0.7)
		_dancers[pair[1]].bow(GATHER * 0.9)
	_music = AudioStreamPlayer3D.new()
	Sounds.set_up()
	_music.stream = Sounds.stream(MUSIC)
	_music.bus = Sounds.ROOM_BUS
	_music.position = Vector3(0, 2.6, 11)
	_music.unit_size = 11.0
	_music.volume_db = -3.0
	_music.attenuation_filter_cutoff_hz = 3500.0
	add_child(_music)
	Captions.say(self, "Somewhere in the hall, a small band begins to tune." if not _house.player_place() in ["hall", "gallery"] else "They have come down for the last time.", 4.0)
	set_process(true)


## Ends it. The light and the last of the music fade, unless it has to stop `at_once`.
func finish(at_once := false) -> void:
	if not is_running:
		return
	is_running = false
	set_process(false)
	for id: String in _dancers:
		_dancers[id].queue_free()
	_dancers.clear()
	for node: Node in _lights + [_music, _motes]:
		if at_once:
			node.queue_free()
	if not at_once:
		var leaving := create_tween().set_parallel()
		for light: OmniLight3D in _lights:
			leaving.tween_property(light, ^"light_energy", 0.0, 5.0)
			leaving.tween_callback(light.queue_free).set_delay(5.1)
		var player := _music
		var motes := _motes
		motes.emitting = false
		leaving.tween_callback(player.queue_free).set_delay(5.1)
		leaving.tween_callback(motes.queue_free).set_delay(5.1)
	_lights.clear()
	_house.tell(&"wake_over")


func _process(delta: float) -> void:
	var before := time
	time += delta
	if before < GATHER and time >= GATHER:
		_music.play()
		for id: String in _dancers:
			_dancers[id].pose = &"dancing"
	var dance := time - GATHER
	if dance >= LAST_TURN and not _bowed:
		_bowed = true
		_say_farewell()
	if not _bowed:
		_place(maxf(dance, 0.0))
	elif dance > LAST_TURN + BOW_SECONDS + 5.0:
		finish()


## Where everybody is at a moment of the dance.
func _place(dance: float) -> void:
	# They start and stop gently. Turns are counted in beats.
	var beats := dance / BEAT
	var going := smoothstep(0.0, 8.0, beats) * (1.0 - smoothstep(LAST_TURN - 7.0, LAST_TURN, dance))
	var turned := maxf(beats - 4.0, 0.0)
	var lift := absf(sin(beats * PI / 3.0)) * 0.035 * going
	for i: int in PAIRS.size():
		var middle: Vector3
		if i < 2: # Two pairs circle the floor of the hall.
			var round_ := turned * TAU / 54.0 + PI * i
			middle = Vector3(-0.15 + cos(round_) * 1.15, 0, 10.35 + sin(round_) * 1.65)
		else: # One has the landing to itself.
			middle = Vector3(sin(turned * TAU / 36.0) * 2.0, 2.0, 13.85)
		var facing := turned * TAU / 12.0 * (1.0 if i != 1 else -1.0) + i * 1.9
		var way := Vector3(sin(facing), 0, cos(facing))
		_put(PAIRS[i][0], middle - way * APART + Vector3.UP * lift, facing)
		_put(PAIRS[i][1], middle + way * APART + Vector3.UP * lift, facing + PI)
	# Pip turns by herself at the head of the stairs.
	_put("pip", Vector3(-0.6 + 0.8 * sin(turned * TAU / 24.0), Building.lift("haunted_house", 2) - position.y + lift * 2.0, 8.9), turned * TAU / 9.0 + PI)


func _put(id: String, at: Vector3, yaw: float) -> void:
	var ghost := _dancers[id]
	ghost.position = at
	ghost.rotation.y = yaw
	# They thin out rather than walk through somebody.
	if ghost.is_here() and time > GATHER:
		var player := _house.player()
		if player != null:
			var near := (player.global_position - ghost.global_position) * Vector3(1, 0.5, 1)
			ghost.revealed = clampf(remap(near.length(), 0.45, 1.3, 0.15, 1.0), 0.15, 1.0)


## They turn to the player, wherever that is, bow, and go.
func _say_farewell() -> void:
	var player := _house.player()
	for id: String in _dancers:
		var ghost := _dancers[id]
		ghost.pose = &"standing"
		ghost.revealed = 1.0
		var leave := ghost.create_tween()
		if player != null:
			var away := player.global_position - ghost.global_position
			var yaw := ghost.rotation.y + wrapf(atan2(away.x, away.z) - ghost.global_rotation.y, -PI, PI)
			leave.tween_property(ghost, ^"rotation:y", yaw, 1.4).set_trans(Tween.TRANS_SINE)
		leave.tween_callback(ghost.bow.bind(BOW_SECONDS))
		leave.tween_interval(BOW_SECONDS * 0.8 + randf() * 0.5)
		leave.tween_callback(ghost.fade.bind(2.2))
	Captions.say(self, "Thank you for having us.", 4.0)


func _light_up() -> void:
	for place: Array in [[Vector3(0, 2.9, 10.2), 1.5, 8.5], [Vector3(0, 6.4, 11.0), 1.2, 9.0]]:
		var light := OmniLight3D.new()
		light.position = place[0]
		light.light_color = WARM
		light.omni_range = place[2]
		light.light_energy = 0.0
		light.light_specular = 0.2
		light.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(light)
		_lights.append(light)
		create_tween().tween_property(light, ^"light_energy", float(place[1]), 4.0).set_trans(Tween.TRANS_SINE)
	for flame: Node in get_tree().get_nodes_in_group(HauntedHouse.FLAMES):
		(flame as HauntedFlame).flare(GATHER + LAST_TURN + BOW_SECONDS, 1.35)
	# Gold dust, slowly falling up.
	_motes = CPUParticles3D.new()
	_motes.amount = 90
	_motes.lifetime = 9.0
	_motes.preprocess = 3.0
	_motes.position = Vector3(0, 2.6, 11.0)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(3.6, 2.6, 3.4)
	_motes.gravity = Vector3(0, 0.02, 0)
	_motes.initial_velocity_min = 0.02
	_motes.initial_velocity_max = 0.08
	_motes.spread = 180.0
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.014
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(1.0, 0.75, 0.4)
	speck.material = glow
	_motes.mesh = speck
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	_motes.color_ramp = fade
	add_child(_motes)
