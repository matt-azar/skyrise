class_name PierFunHouseParlor
extends PierFunHousePart
## A parlor with its furniture on the ceiling. Everything up there works. Sitting down in
## one of its chairs turns the visitor over too.

const TALL := 3.0
const WEST := -3.12 # The walls, from the middle.
const NORTH := -2.62
const TINY := Vector3(2.38, 0.0, -2.98) # The middle of the very small room's floor.
const CLOSES := 14.0 # Seconds until somebody in there shuts the door.

var chairs: Array[PierFunHouseArmchair] = []
var playing := false
var lamp_on := true
var chandelier_on := true
var brick_open := false
var small_open := false
var pouring := false

var _over: Node3D # Things in it are placed the right way up, and hang the wrong way.
var _lamp: OmniLight3D
var _shade: MeshInstance3D
var _lamp_use: Interactable
var _chandelier: OmniLight3D
var _bulbs: Array[MeshInstance3D] = []
var _chandelier_use: Interactable
var _record: Node3D
var _music: AudioStreamPlayer3D
var _gramophone_use: Interactable
var _pot: Node3D
var _tea: Node3D
var _clock_hands: Array[Node3D] = []
var _pendulum: Node3D
var _whirl := 0.0
var _second := -1
var _brick_door: Node3D
var _brick_use: Interactable
var _small_door: Node3D
var _small_use: Interactable
var _small_room: Node3D
var _small_music: AudioStreamPlayer3D
var _small_left := 0.0


func build() -> void:
	remember()
	reach = 8.0
	_over = pivot(Vector3(0, TALL, 0))
	_over.rotation.z = PI
	PierFunHousePicture.show_on(_over, "rug", Vector2(3.0, 2.0), Vector3(0, 0.006, -0.35)).rotation.x = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		var chair := PierFunHouseArmchair.new()
		chair.name = "Armchair%d" % (1 if side < 0.0 else 2)
		chair.prompt = "Sit up there"
		chair.position = Vector3(side * 1.15, 0.5, -0.35)
		chair.rotation.y = -side * PI / 2.0
		_over.add_child(chair)
		chairs.append(chair)
	_make_lamp()
	_make_chandelier()
	_make_gramophone()
	_make_tea()
	_make_clock()
	_make_brick_door()
	_make_small_door()
	_hang("girl", Vector3(-1.1, 1.75, 2.55), PI)
	_hang("sailor", Vector3(-0.45, 1.62, -2.56), 0.0)
	_hang("cat", Vector3(2.55, 1.6, -2.56), 0.0)
	var view := PierFunHousePicture.show_on(_over, "window", Vector2(0.9, 1.1), Vector3(-3.06, 1.41, 1.55))
	view.rotation.y = PI / 2.0


func woke() -> void:
	if playing:
		_music.playing = awake
	if awake: # TEMP
		_open_small(true) # TEMP
		_small_left = 999.0 # TEMP
		playing = true # TEMP
	if not awake:
		_open_small(false)
		if guide() != null:
			guide().lean(&"parlor")


func capture() -> Variant:
	return {"lamp": lamp_on, "chandelier": chandelier_on, "brick": brick_open}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	_light_lamp(bool(was.get("lamp", true)))
	_light_chandelier(bool(was.get("chandelier", true)))
	brick_open = bool(was.get("brick", false))
	_brick_door.rotation.y = -1.75 if brick_open else 0.0
	_name_brick()


func _process(delta: float) -> void:
	var player := visitor()
	var turned := Quaternion.IDENTITY
	for chair: PierFunHouseArmchair in chairs:
		if player != null and player.seat == chair:
			turned = Quaternion(Vector3(chair.global_basis.z.x, 0, chair.global_basis.z.z).normalized(), PI)
	if guide() != null:
		guide().lean(&"parlor", turned, 4.5)
	if playing:
		_record.rotate_y(delta * 6.0) # Backward, as is only right.
	_whirl = move_toward(_whirl, 0.0, delta * 0.35)
	var clock := Time.get_time_dict_from_system()
	var seconds: float = clock.hour * 3600.0 + clock.minute * 60.0 + clock.second + smoothstep(0.0, 1.0, _whirl) * 3600.0 * 3.0
	_clock_hands[0].rotation.z = TAU * seconds / 43200.0 # Its numbers run the other way too, so it is right.
	_clock_hands[1].rotation.z = TAU * seconds / 3600.0
	_pendulum.rotation.z = sin(Time.get_ticks_msec() / 1000.0 * PI) * 0.11
	if int(clock.second) != _second:
		_second = clock.second
		sound("pier_fun_house_tick", _over.transform * Vector3(2.9, 1.6, 0.3), -16.0)
	if small_open:
		_small_left -= delta
		if _small_left <= 0.0:
			_open_small(false)
			Captions.say(self, "Somebody in there has closed it.")


func _hang(id: String, at: Vector3, yaw: float) -> void:
	var frame := pivot(at, _over)
	frame.rotation.y = yaw
	rounded(Vector3(0.44, 0.54, 0.03), 0.01, Vector3.ZERO, "#a8874a r0.6 m0.55", frame)
	PierFunHousePicture.show_on(frame, id, Vector2(0.38, 0.475), Vector3(0, 0, 0.017))


func _make_lamp() -> void:
	var at := Vector3(2.0, 1.22, 0.75)
	_shade = lathe([Vector2(0.24, 0.0), Vector2(0.13, 0.27), Vector2(0.128, 0.27), Vector2(0.238, 0.0)], at, "#e0b878 g0.9", _over)
	_lamp = lamp(at + Vector3(0, 0.1, 0), Color("ffc58a"), 0.7, 3.6, _over)
	cylinder(0.002, 0.2, at + Vector3(0.1, -0.08, 0), "#a8874a r0.6 m0.55", _over)
	ball(0.012, at + Vector3(0.1, -0.18, 0), "#a8874a r0.6 m0.55", _over)
	_lamp_use = handle("Turn off the lamp", Vector3(0.5, 0.5, 0.5), at + Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("pier_punch", _over.transform * at, -16.0, 1.6)
		_light_lamp(not lamp_on), _over)


func _light_lamp(now: bool) -> void:
	lamp_on = now
	_lamp.visible = now
	_shade.material_override = null if now else Blocks.material("#8a7658 r0.9")
	_lamp_use.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func _make_chandelier() -> void:
	for i: int in 6:
		var a := i * PI / 3.0
		_bulbs.append(ball(0.032, Vector3(cos(a) * 0.33, 0.615, 0.9 + sin(a) * 0.33), "#ffc478 g2.4" if i != 4 else "#3a342c r0.4"))
	_chandelier = lamp(Vector3(0, 0.95, 0.9), Color("ffbf82"), 0.9, 5.0)
	_chandelier_use = handle("Turn off the lights", Vector3(0.75, 0.5, 0.75), Vector3(0, 0.62, 0.9), func(_player: Player) -> void:
		sound("pier_punch", Vector3(0, 0.6, 0.9), -16.0, 1.4)
		_light_chandelier(not chandelier_on))


func _light_chandelier(now: bool) -> void:
	chandelier_on = now
	_chandelier.visible = now
	for bulb: MeshInstance3D in _bulbs:
		bulb.material_override = null if now else Blocks.material("#3a342c r0.4")
	_chandelier_use.prompt = "Turn off the lights" if now else "Turn on the lights"


func _make_gramophone() -> void:
	var at := Vector3(0.1, 0.71, -0.43)
	_record = pivot(at, _over)
	cylinder(0.13, 0.008, Vector3(0, 0.006, 0), "#17161a r0.35", _record)
	cylinder(0.042, 0.002, Vector3(0, 0.0112, 0), "#a8503f r0.75", _record)
	box(Vector3(0.05, 0.0022, 0.012), Vector3(0.015, 0.0113, 0), "#cfc0a0 r0.8", _record)
	fuse(_record)
	var still := pivot(Vector3.ZERO, _over)
	tube([at + Vector3(0.12, 0.05, -0.13), at + Vector3(0.09, 0.055, -0.05), at + Vector3(0.05, 0.03, 0.01)], 0.008, "#a8874a r0.6 m0.55", still)
	cylinder(0.02, 0.012, at + Vector3(0.05, 0.022, 0.01), "#8f9391 r0.35 m0.8", still)
	tube([at + Vector3(0.12, 0.0, -0.13), at + Vector3(0.12, 0.1, -0.13), at + Vector3(0.1, 0.17, -0.1), at + Vector3(0.05, 0.2, -0.05)], 0.016, "#a8874a r0.6 m0.55", still)
	var horn := lathe([Vector2(0.018, 0.0), Vector2(0.03, 0.12), Vector2(0.06, 0.22), Vector2(0.13, 0.31), Vector2(0.21, 0.35), Vector2(0.205, 0.352), Vector2(0.125, 0.316), Vector2(0.055, 0.225), Vector2(0.012, 0.12)], at + Vector3(0.05, 0.2, -0.05), "#7a4038 r0.6", still)
	horn.rotation = Vector3(0.75, -0.5, 0)
	fuse(still)
	_music = loop("loop_pier_fun_house_waltz_backward", at, -6.0, 13.0, _over)
	_gramophone_use = handle("Play the record", Vector3(0.36, 0.42, 0.36), at + Vector3(0, 0.15, 0), func(_player: Player) -> void:
		playing = not playing
		_music.playing = playing
		_gramophone_use.prompt = "Stop the record" if playing else "Play the record", _over)


func _make_tea() -> void:
	const CHINA := "#d6cdb8 r0.3"
	var home := Vector3(-0.27, 0.59, -0.52)
	_pot = pivot(home, _over)
	lathe([Vector2(0.03, 0.0), Vector2(0.055, 0.02), Vector2(0.062, 0.05), Vector2(0.045, 0.085), Vector2(0.012, 0.1), Vector2(0.012, 0.112), Vector2(0.0001, 0.118)], Vector3.ZERO, CHINA, _pot)
	tube([Vector3(0, 0.04, 0.055), Vector3(0, 0.055, 0.085), Vector3(0, 0.085, 0.1)], 0.009, CHINA, _pot)
	tube([Vector3(0, 0.075, -0.05), Vector3(0, 0.08, -0.085), Vector3(0, 0.045, -0.09), Vector3(0, 0.025, -0.055)], 0.006, CHINA, _pot)
	fuse(_pot)
	_tea = pivot(Vector3(-0.24, 0, -0.2), _over)
	cylinder(0.004, 0.16, Vector3(0, 0.69, 0), "#7a4a24 r0.2 a0.8", _tea)
	_tea.hide()
	handle("Pour the tea", Vector3(0.2, 0.18, 0.24), home + Vector3(0, 0.06, 0.02), func(_player: Player) -> void:
		if pouring:
			return
		pouring = true
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_pot, "position", Vector3(-0.24, 0.72, -0.33), 0.6)
		tween.tween_property(_pot, "rotation:x", 0.7, 0.4)
		tween.tween_callback(func() -> void:
			_tea.show()
			sound("ice_drop", _over.transform * home, -24.0, 0.7))
		tween.tween_interval(1.5)
		tween.tween_callback(_tea.hide)
		tween.tween_property(_pot, "rotation:x", 0.0, 0.4)
		tween.tween_property(_pot, "position", home, 0.6)
		tween.tween_callback(func() -> void:
			pouring = false
			Captions.say(self, "It falls up, into the cup.")), _over)


func _make_clock() -> void:
	var case_ := pivot(Vector3(2.95, 0, 0.3), _over)
	case_.rotation.y = -PI / 2.0
	var face := pivot(Vector3(0, 1.7, 0.15), case_)
	var dial := lathe([Vector2(0.215, -0.005), Vector2(0.225, 0.0), Vector2(0.215, 0.012), Vector2(0.2, 0.004)], Vector3.ZERO, "#a8874a r0.6 m0.55", face)
	dial.rotation.x = PI / 2.0
	PierFunHousePicture.show_on(face, "clock", Vector2(0.4, 0.4), Vector3(0, 0, 0.002))
	for i: int in 2:
		var hand := pivot(Vector3(0, 0, 0.008 + i * 0.005), face)
		var long: float = [0.095, 0.15][i]
		part(Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.025), Vector2(0.006, -0.025), Vector2([0.011, 0.007][i], long * 0.75), Vector2(0, long), Vector2(-[0.011, 0.007][i], long * 0.75)]), 0.002, Blocks.material("#17120f r0.5")), Vector3.ZERO, hand)
		_clock_hands.append(hand)
	_pendulum = pivot(Vector3(0, 1.34, 0.02), case_)
	cylinder(0.006, 0.72, Vector3(0, -0.36, 0), "#a8874a r0.6 m0.55", _pendulum)
	var bob := cylinder(0.07, 0.02, Vector3(0, -0.74, 0), "#a8874a r0.35 m0.9", _pendulum)
	bob.rotation.x = PI / 2.0
	fuse(_pendulum)
	handle("Wind the clock", Vector3(0.56, 0.7, 0.36), Vector3(0, 1.7, 0.02), func(_player: Player) -> void:
		if _whirl <= 0.0:
			_whirl = 1.0
			sound("pier_fun_house_chime", _over.transform * Vector3(2.9, 1.6, 0.3), -5.0), case_)


func _make_brick_door() -> void:
	_brick_door = pivot(Vector3(0.61, 0.0, NORTH + 0.1), _over)
	var leaf := "#6b7f78 r0.75"
	rounded(Vector3(0.88, 2.06, 0.035), 0.006, Vector3(0.44, 1.04, 0), leaf, _brick_door)
	for y: float in [0.5, 1.5]:
		for x: float in [0.24, 0.64]:
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.28, 0.72, 0.012), 0.005, Vector3(x, y, side * 0.018), "#5d706a r0.8", _brick_door)
	for side: float in [-1.0, 1.0]:
		ball(0.03, Vector3(0.81, 1.0, side * 0.05), "#a8874a r0.6 m0.55", _brick_door)
		cylinder(0.026, 0.008, Vector3(0.81, 1.0, side * 0.021), "#a8874a r0.6 m0.55", _brick_door).rotation.x = PI / 2.0
	words("NOT\nTHIS WAY", 0.13, Vector3(1.05, 1.3, NORTH + 0.05), Color("d8d0c0"), "hand", _over)
	fuse(_brick_door)
	_brick_use = handle("Open the door", Vector3(0.88, 2.0, 0.14), Vector3(0.44, 1.05, 0), func(_player: Player) -> void:
		brick_open = not brick_open
		sound("pier_creak_1" if brick_open else "pier_creak_0", _over.transform * Vector3(1, 1, NORTH), -8.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_brick_door, "rotation:y", -1.75 if brick_open else 0.0, 1.1)
		_name_brick(), _brick_door)


func _name_brick() -> void:
	_brick_use.prompt = "Close the door" if brick_open else "Open the door"


## The very small door is the only thing here that is the right way up. Behind it is this
## same room, and a record playing forward.
func _make_small_door() -> void:
	_small_door = pivot(Vector3(TINY.x - 0.172, 0.004, NORTH + 0.035))
	rounded(Vector3(0.344, 0.42, 0.018), 0.004, Vector3(0.172, 0.212, 0), "#a8503f r0.75", _small_door)
	for y: float in [0.11, 0.3]:
		rounded(Vector3(0.24, 0.13, 0.008), 0.003, Vector3(0.172, y, 0.009), "#8f4437 r0.8", _small_door)
	ball(0.012, Vector3(0.31, 0.2, 0.02), "#a8874a r0.6 m0.55", _small_door)
	fuse(_small_door)
	_small_use = handle("Open the very small door", Vector3(0.4, 0.46, 0.12), Vector3(TINY.x, 0.22, NORTH + 0.06), func(_player: Player) -> void:
		_open_small(not small_open))
	_small_room = pivot(TINY)
	var paper := "#8f5a4e r0.9"
	box(Vector3(0.6, 0.01, 0.62), Vector3(0, 0.0, 0), "#5b3a26 r0.7", _small_room)
	box(Vector3(0.6, 0.01, 0.62), Vector3(0, 0.45, 0), "#cdbf9f r0.9", _small_room)
	box(Vector3(0.6, 0.45, 0.01), Vector3(0, 0.225, -0.27), paper, _small_room)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.45, 0.62), Vector3(side * 0.28, 0.225, 0), paper, _small_room)
		var chair := pivot(Vector3(side * 0.16, 0.005, -0.06), _small_room)
		chair.rotation.y = -side * PI / 2.0
		rounded(Vector3(0.11, 0.05, 0.1), 0.012, Vector3(0, 0.035, 0), "#6d3a34 r0.95", chair)
		rounded(Vector3(0.11, 0.09, 0.03), 0.012, Vector3(0, 0.085, -0.04), "#6d3a34 r0.95", chair)
		for arm: float in [-1.0, 1.0]:
			rounded(Vector3(0.022, 0.045, 0.1), 0.01, Vector3(arm * 0.045, 0.07, 0), "#6d3a34 r0.95", chair)
	cylinder(0.05, 0.005, Vector3(0, 0.085, -0.06), "#5e4030 r0.7", _small_room)
	cylinder(0.006, 0.08, Vector3(0, 0.045, -0.06), "#3d2a20 r0.55", _small_room)
	cylinder(0.022, 0.012, Vector3(0.01, 0.094, -0.065), "#17161a r0.35", _small_room)
	lathe([Vector2(0.003, 0), Vector2(0.01, 0.025), Vector2(0.026, 0.04)], Vector3(0.018, 0.1, -0.075), "#7a4038 r0.6", _small_room)
	PierFunHousePicture.show_on(_small_room, "rug", Vector2(0.4, 0.27), Vector3(0, 0.007, -0.05)).rotation.x = -PI / 2.0
	PierFunHousePicture.show_on(_small_room, "girl", Vector2(0.08, 0.1), Vector3(0.0, 0.25, -0.262))
	cylinder(0.003, 0.09, Vector3(0, 0.405, -0.02), "#a8874a r0.6 m0.55", _small_room)
	for i: int in 5:
		ball(0.009, Vector3(cos(i * TAU / 5.0) * 0.045, 0.362, sin(i * TAU / 5.0) * 0.045 - 0.02), "#ffc478 g3", _small_room)
	lamp(Vector3(0, 0.33, 0.02), Color("ffc58a"), 0.35, 0.75, _small_room)
	fuse(_small_room)
	_small_room.hide()
	_small_music = loop("loop_pier_fun_house_waltz", TINY + Vector3(0, 0.1, 0), -16.0, 6.0)


func _open_small(now: bool) -> void:
	if now == small_open:
		return
	small_open = now
	_small_left = CLOSES
	_small_use.prompt = "Close the very small door" if now else "Open the very small door"
	sound("pier_creak_2", TINY, -12.0, 1.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if now:
		_small_room.show()
		_small_music.play()
	tween.tween_property(_small_door, "rotation:y", -1.9 if now else 0.0, 0.7)
	if not now:
		tween.tween_callback(func() -> void:
			if not small_open:
				_small_room.hide()
				_small_music.stop())
