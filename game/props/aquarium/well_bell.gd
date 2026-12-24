class_name WellBell
extends Prop
## The bell over the Well, its gantry, and the ride. It stands on level 5 with
## the origin on the Well's axis, and the rider boards from the south, +Z.
##
## The player's body stays at the rail. Only the camera goes down.

const GROUP := &"well_bell"
const DOCK := 1.68 # How far south of the axis it hangs to be boarded.
const DROP := 44.5
const DOWN_SPEED := 1.45
const UP_SPEED := 2.2
const ROLL_SPEED := 0.65
const BEAM := 2.93
const LOOK := Vector2(150.0, 62.0) # How far the rider can turn, in degrees.
const LEAN := 0.15
const GREETINGS: Array[String] = ["Topside, this is the bell.", "How deep does it go?", "Is anyone down here?"]

## How far along it is: first out over the water, then down.
var way := 0.0
var lamp_on := true
## The deepest it has been, in meters of water.
var deepest := 0.0
var rides := 0
var calls := 0

var model: WellBellModel
var ride: BellStation

var _shaft: WellShaft
var _trolley: Node3D
var _drum: Node3D
var _cable: MeshInstance3D
var _outer: ShaderMaterial
var _speed := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _lean := Vector3.ZERO
var _creep := 0.0
var _sway := Vector2.ZERO
var _clock := 0.0
var _until_creak := 6.0
var _until_pass := 8.0
var _was_under := false
var _stopped := false
var _sent := false
var _hold := 0.0
var _strength := 0.0
var _on_phone := false
var _fade: CanvasLayer
var _shade: ColorRect
var _winch: AudioStreamPlayer3D
var _deep_sound: AudioStreamPlayer
var _own_winch: AudioStreamPlayer
var _muffle: AudioEffectLowPassFilter
var _voice: Voice
var _hidden_city := false


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	process_priority = -10 # Before the player's camera, so nothing shakes.
	model = WellBellModel.new()
	model.name = "Bell"
	add_child(model)
	await FloorManager.breathe(self)
	_build_gantry()
	await FloorManager.breathe(self)
	_winch = loop("loop_aquarium_well_winch", Vector3(0, 3.0, 0), -8.0, 22.0)
	_deep_sound = _flat_loop("loop_aquarium_well_deep")
	_own_winch = _flat_loop("loop_aquarium_well_winch")
	_voice = Voice.add_to(model, WellBellModel.CENTER + Vector3(-0.4, 0.1, -0.4), -4.0)
	ride = BellStation.new()
	ride.name = "Ride"
	ride.bell = self
	ride.prompt = "Climb into the bell"
	ride.hint = "[S] Down   [W] Up   [F] Lamp   [Q] Telephone"
	ride.event_name = &"device_used"
	ride.position = Vector3(0, 1.1, DOCK + 1.06)
	add_child(ride)
	Blocks.add_shape(ride, "Shape", Vector3(1.0, 2.0, 0.8), Vector3.ZERO)
	ride.view = Marker3D.new()
	add_child(ride.view)
	ride.began.connect(_on_boarded)
	ride.finished.connect(_on_left)
	ride.pressed.connect(_on_pressed)
	set_process(false)
	# The shaft may come after this in the floor, and so may its water.
	while is_inside_tree() and (WellShaft.of(self) == null or WellShaft.of(self).giant == null):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_shaft = WellShaft.of(self)
	var shader := preload("res://game/props/aquarium/well_thing.gdshader")
	_outer = _shaft.look(shader, {"dim": 0.27})
	await model.build(_outer, _shaft.look(shader, {"dim": 0.27}))
	_build_cable()
	set_process(true)
	_place(0.0)


## Meters of water over the rider's eyes. Less than 0 above the water.
func depth() -> float:
	return _shaft.water_height() - eyes().y


func eyes() -> Vector3:
	return model.to_global(WellBellModel.CENTER)


## What the dial says, which is not always the same.
func reading() -> float:
	return maxf(depth(), 0.0) + _creep


func is_home() -> bool:
	return way <= 0.001


## Sends it down empty, as far as the windows on level 4, and back.
func send_down() -> void:
	if ride.in_use() or _sent or not is_home() or _shaft == null:
		return
	_sent = true
	_hold = 14.0
	ride.enabled = false


func capture() -> Variant:
	return {"deepest": deepest, "rides": rides, "calls": calls, "lamp": lamp_on}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	deepest = float(saved.get("deepest", 0.0))
	rides = int(saved.get("rides", 0))
	calls = int(saved.get("calls", 0))
	lamp_on = bool(saved.get("lamp", true))


# --- The ride ---

func _on_boarded() -> void:
	rides += 1
	Hands.of(ride.player) # It names the key that F is.
	_yaw = 0.0
	_pitch = -0.04
	_lean = Vector3.ZERO
	_creep = 0.0
	_stopped = false
	_until_pass = randf_range(5.0, 11.0)
	sound("click", Vector3(0, 1.2, DOCK + 0.7), -4.0, 0.6)
	_aim(0.0)


## Called before the station lets go. True if the player must wait for the dark.
func bring_up() -> bool:
	if way < DOCK * 0.5 or _shaft == null:
		return false
	if _fade != null:
		return true
	_fade = CanvasLayer.new()
	_fade.layer = 5
	_shade = ColorRect.new()
	_shade.color = Color(0, 0.01, 0.015, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.add_child(_shade)
	add_child(_fade)
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.4)
	tween.tween_callback(_arrive)
	tween.tween_interval(0.5)
	tween.tween_property(_shade, "color:a", 0.0, 0.7)
	tween.tween_callback(func() -> void:
		_fade.queue_free()
		_fade = null)
	return true


func _arrive() -> void:
	way = 0.0
	_speed = 0.0
	_place(0.0)
	_aim(0.0)
	_surface_again()
	ride.let_go()


func _on_left() -> void:
	way = 0.0
	_speed = 0.0
	hang_up()
	_surface_again()
	Captions.hush(self)


## Undoes everything that only holds under water.
func _surface_again() -> void:
	if _shaft != null and is_instance_valid(_shaft) and _shaft.giant != null:
		_shaft.follow(Vector3(0, 9000, 0), 0.0)
		_shaft.part_water(Vector3.ZERO, 0.0)
		_shaft.giant.stop()
		_shaft.far_lights = 0.0
	_was_under = false
	_deep_sound.stop()
	_own_winch.stop()
	_hide_city(false)
	if _muffle != null:
		for i: int in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
			if AudioServer.get_bus_effect(0, i) == _muffle:
				AudioServer.remove_bus_effect(0, i)
		_muffle = null


func _exit_tree() -> void:
	_surface_again()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"use_held") or (event.is_action_pressed(&"interact") and ride.is_ready()):
		switch_lamp()
	elif event.is_action_pressed(&"extra"):
		if _on_phone:
			hang_up()
		else:
			pick_up()
	elif _on_phone:
		var which := Captions.picked(event)
		if which >= 0 and which < GREETINGS.size():
			say(which)


func look(amount: Vector2) -> void:
	_yaw = clampf(_yaw + amount.x, -deg_to_rad(LOOK.x), deg_to_rad(LOOK.x))
	_pitch = clampf(_pitch + amount.y, -deg_to_rad(LOOK.y), deg_to_rad(LOOK.y))


func switch_lamp() -> void:
	lamp_on = not lamp_on
	sound("click", to_local(eyes()), -2.0, 0.9)
	model.show_lamp(lamp_on)


func _process(delta: float) -> void:
	var player := ride.player
	if player == null and not _sent:
		_rest(delta)
		return
	_clock += delta
	var wanted := 0.0
	if player != null:
		wanted = ride.stick().y if _fade == null else 0.0
		var turn := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		look(turn * turn.length() * Player.STICK_RADIANS * delta)
	else:
		wanted = _errand(delta)
	_move(wanted, delta)
	_place(delta)
	if player != null:
		_aim(delta)
		_feel(delta, player)


## Hanging over the edge with nobody in it.
func _rest(delta: float) -> void:
	if way > 0.0 or _strength > 0.0:
		_strength = 0.0
		_speed = 0.0
		way = 0.0
		_place(delta)
	if _winch.playing:
		_winch.stop()


## The empty trip past the windows. Returns which way to go.
func _errand(delta: float) -> float:
	var there := DOCK + eyes_drop(WellShaft.WINDOW_HEIGHT)
	if _hold > 0.0:
		if way < there - 0.05:
			return 1.0
		_hold -= delta
		return 0.0
	if way > 0.0:
		return -1.0
	_sent = false
	ride.enabled = true
	_surface_again()
	return 0.0


## How far it must go down for its middle to be at a height over level 4.
func eyes_drop(height: float) -> float:
	return global_position.y + WellBellModel.CENTER.y - _shaft.global_position.y - height


func _move(wanted: float, delta: float) -> void:
	var top := ROLL_SPEED if way < DOCK else (DOWN_SPEED if wanted > 0.0 else UP_SPEED)
	var left := (DOCK + DROP - way) if wanted > 0.0 else way
	top = minf(top, 0.12 + left * 0.7) # Eases in at both ends.
	_speed = move_toward(_speed, wanted * top, delta * (0.9 if absf(wanted) > 0.0 else 1.4))
	var before := way
	way = clampf(way + _speed * delta, 0.0, DOCK + DROP)
	model.lever.rotation.x = lerpf(model.lever.rotation.x, wanted * 0.55, 1.0 - exp(-9.0 * delta))
	var moved := absf(way - before) / maxf(delta, 0.0001)
	_drum.rotation.x += (way - before) * 2.4
	for speaker: Node in [_winch, _own_winch]:
		var strength := clampf(moved / 1.2, 0.0, 1.0)
		var plays: bool = speaker.get(&"playing")
		if strength > 0.02 and not plays and (speaker == _winch or ride.in_use()):
			speaker.call(&"play")
		elif strength <= 0.02 and plays:
			speaker.call(&"stop")
		speaker.set(&"pitch_scale", 0.7 + 0.35 * strength)
		speaker.set(&"volume_db", linear_to_db(maxf(strength, 0.01)) - (8.0 if speaker == _winch else 13.0))
	if way >= DOCK + DROP - 0.02:
		if not _stopped:
			_stopped = true
			_flat("aquarium_well_stop", -5.0)
		# The cable is all out. The needle has not been told.
		_creep += delta * minf(0.03 + _creep * 0.02, 0.14)
	else:
		if _speed < 0.0:
			_creep = move_toward(_creep, 0.0, delta * 1.2)
		if way < DOCK + DROP - 1.0:
			_stopped = false


## Puts everything where `way` says.
func _place(delta: float) -> void:
	var rolled := minf(way, DOCK)
	var down := maxf(way - DOCK, 0.0)
	var push := _shaft.giant.wake() if ride.in_use() else 0.0
	var loose := smoothstep(0.0, 6.0, down) * 0.006 + push * 0.035
	_sway = _sway.lerp(Vector2(sin(_clock * 0.61), sin(_clock * 0.47 + 1.0)) * loose, 1.0 - exp(-1.5 * delta))
	model.position = Vector3(0, -down, DOCK - rolled)
	model.rotation = Vector3(_sway.x, _sway.x * 1.7, _sway.y)
	_trolley.position.z = DOCK - rolled
	_cable.position = Vector3(0, BEAM, DOCK - rolled)
	_cable.scale.y = BEAM - 2.2 + down
	model.show_depth(reading())
	var wanted := 1.0 if lamp_on and (ride.in_use() or _sent) else 0.0
	_strength = move_toward(_strength, wanted, delta * 5.0)
	model.show_lamp(_strength > 0.0)
	var under := depth() > -0.6
	_shaft.set_lamp(model.to_global(WellBellModel.LENS + Vector3(0, 0.02, -0.3)), _strength if under else 0.0)
	var middle := model.global_position + Vector3.UP * 0.6
	var cuts := absf(_shaft.water_height() - eyes().y)
	var ball := WellBellModel.BALL
	_shaft.part_water(middle, sqrt(ball * ball - cuts * cuts) if cuts < ball else (0.6 if depth() < 0.0 and depth() > -1.14 else 0.0))
	var room := smoothstep(0.4, -0.4, depth())
	var water := Color(0.1, 0.34, 0.38) * exp(-maxf(depth(), 0.0) * 0.13)
	var haze := Color(0.12, 0.2, 0.2) * _strength if under else Color.BLACK
	model.set_light(water.lerp(Color(0.34, 0.37, 0.36), room), haze, 1.0 if _strength > 0.0 or depth() < 0.0 else 0.22)


func _aim(delta: float) -> void:
	var turn := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	# Leaning toward whatever they look at, to see more of it.
	_lean = _lean.lerp(-turn.z * LEAN * Vector3(1, 0.8, 1), 1.0 - exp(-5.0 * delta))
	ride.aim(model.global_transform * Transform3D(turn, WellBellModel.CENTER + _lean))


## Sound, and what happens down there.
func _feel(delta: float, player: Player) -> void:
	_shaft.follow(player.camera.global_position if depth() > 0.0 else eyes(), delta)
	var under := depth() > 0.0
	if under != _was_under:
		_was_under = under
		_flat("aquarium_well_splash", -8.0)
		_shaft.ripple(Vector2(0, 0), 1.0)
		if under and _muffle == null:
			_muffle = AudioEffectLowPassFilter.new()
			_muffle.cutoff_hz = 9000.0
			AudioServer.add_bus_effect(0, _muffle)
			_deep_sound.play()
	if _muffle != null:
		_muffle.cutoff_hz = lerpf(9000.0, 1300.0, smoothstep(0.0, 5.0, depth()))
	_deep_sound.volume_db = lerpf(-24.0, -5.0, smoothstep(0.0, 30.0, depth()))
	_hide_city(under and eyes().y - _shaft.global_position.y < -2.0)
	if under:
		deepest = maxf(deepest, depth())
	if depth() > 7.0:
		_until_creak -= delta * (1.6 if absf(_speed) > 0.3 else 0.7)
		if _until_creak <= 0.0:
			_until_creak = randf_range(8.0, 19.0)
			_flat("aquarium_well_creak", randf_range(-17.0, -8.0), randf_range(0.7, 1.15))
	if depth() > 39.0 and lamp_on and not _shaft.giant.passing:
		_until_pass -= delta
		if _until_pass <= 0.0:
			_until_pass = randf_range(22.0, 48.0)
			_shaft.giant.pass_by()
			Facts.announce(&"device_used", "well_passing")
			_flat("aquarium_well_song", -9.0, randf_range(0.85, 1.1))


func _hide_city(hide_it: bool) -> void:
	if hide_it == _hidden_city:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player == null:
		return
	_hidden_city = hide_it
	player.camera.set_cull_mask_value(2, not hide_it)


# --- The telephone ---

func pick_up() -> void:
	_on_phone = true
	calls += 1
	model.handset.position += model.handset.basis.z * 0.12
	_flat("click", -6.0, 0.7)
	Captions.offer(self, GREETINGS)


func hang_up() -> void:
	if not _on_phone:
		return
	_on_phone = false
	model.handset.position -= model.handset.basis.z * 0.12
	_voice.quiet()
	Captions.offer(self, [])


func say(which: int) -> void:
	var where := "top" if depth() < 12.0 else ("middle" if depth() < 36.0 else "deep")
	_voice.speak("aquarium_well/%s_%d" % [where, which + 1])
	if which == 2:
		_shaft.answer(4.5)


# --- Building and sounds ---

func _flat_loop(id: String) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	add_child(speaker)
	return speaker


## A sound from everywhere, as things are heard inside a steel ball.
func _flat(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


## The moving part. The beams are in data/props/aquarium_well.json.
func _build_gantry() -> void:
	_trolley = pivot(Vector3(0, 0, DOCK))
	var kit := WellKit.new()
	var body := Color("#24474a")
	kit.rounded(Vector3(1.02, 0.09, 0.62), 0.02, Vector3(0, 2.99, 0), body)
	for x: float in [-0.46, 0.46]:
		kit.rounded(Vector3(0.05, 0.3, 0.6), 0.02, Vector3(x * 0.72, 3.14, 0), body)
		for z: float in [-0.22, 0.22]:
			kit.add(Shapes.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.075, -0.03), Vector2(0.075, 0.012), Vector2(0.095, 0.014), Vector2(0.095, 0.03), Vector2(0, 0.03)]), null, 20),
					Transform3D(Basis(Vector3.BACK, PI / 2.0 * signf(x)), Vector3(x * 1.06, 3.2, z)), WellKit.IRON, 0.8)
	kit.rounded(Vector3(0.24, 0.22, 0.3), 0.04, Vector3(0.14, 3.16, 0.42), WellKit.BRASS, 1.0)
	kit.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.1, 0.24), Vector2(0.05, 0.27), Vector2(0, 0.27)] as Array[Vector2], Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 3.16, 0.42)), body)
	part(kit.mesh(_paint()), Vector3.ZERO, _trolley)
	_drum = pivot(Vector3(0, 3.17, 0), _trolley)
	var drum := WellKit.new()
	var across := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.29, 0, 0))
	drum.lathe([Vector2(0.03, 0), Vector2(0.17, 0), Vector2(0.17, 0.02), Vector2(0.115, 0.03), Vector2(0.115, 0.55), Vector2(0.17, 0.56), Vector2(0.17, 0.58), Vector2(0.03, 0.58)] as Array[Vector2], across, WellKit.BRASS, 1.0, 28)
	for i: int in 15:
		drum.lathe([Vector2(0.112, 0.045 + i * 0.033), Vector2(0.13, 0.061 + i * 0.033), Vector2(0.112, 0.077 + i * 0.033)] as Array[Vector2], across, WellKit.IRON, 0.6, 20)
	for i: int in 5:
		drum.box(Vector3(0.012, 0.3, 0.03), Vector3(0.296, 0, 0), WellKit.OLD_BRASS, 1.0, Basis(Vector3.RIGHT, i * PI / 5.0))
	part(drum.mesh(_paint()), Vector3.ZERO, _drum)


static var _dry: StandardMaterial3D

## Painted metal that never gets wet.
static func _paint() -> StandardMaterial3D:
	if _dry == null:
		_dry = StandardMaterial3D.new()
		_dry.vertex_color_use_as_albedo = true
		_dry.metallic = 0.35
		_dry.roughness = 0.32
	return _dry


func _build_cable() -> void:
	var kit := WellKit.new()
	kit.rod(Vector3.ZERO, Vector3.DOWN, 0.016, WellKit.IRON, 0.7, 8)
	kit.rod(Vector3(0.05, 0, 0.03), Vector3(0.05, -1, 0.03), 0.009, WellKit.RUBBER, 0.0, 6)
	_cable = part(kit.mesh(_outer), Vector3(0, BEAM, DOCK))
	_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The seat in the bell. Leaving it while it is down waits for a short dark.
class BellStation extends PropStation:
	var bell: WellBell

	func leave() -> void:
		if player != null and bell.bring_up():
			return
		super.leave()

	func let_go() -> void:
		super.leave()

	## True once the key that boarded has been let go.
	func is_ready() -> bool:
		return _armed

	func _exit_tree() -> void:
		super.leave()
