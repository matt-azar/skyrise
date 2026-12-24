class_name WhiteRoomConsole
extends Prop
## The console in front of the window into the suite. A dial for how old the room
## is, the floor's light, music and a bell for the guest, and one headphone.
##
## Nothing in the suite may change while somebody looks. So a shutter comes down
## over the glass, and goes up again when the change is done.

const AGES: Array[String] = ["new", "supper", "late", "last"]
const LIGHTS: Array[float] = [0.45, 0.7, 1.0, 1.15, 1.3]
const SLATS := 10
const SLAT := 0.205
const SILL := 0.68
const TOP := 2.8
const GLASS := -0.3 # The shutter's distance from the console's middle.
const SHUT_SECONDS := 1.1
const WORK_SECONDS := 3.4
const IN_SUITE := Vector3(9.4, 2.4, 9.2) # Where the guest's music and bell are, on the floor.
const DIAL_TURN := 0.62
const SILENCE: Array[String] = [
	"Nothing. It is a very good nothing.",
	"Nothing. The lamps hum under the floor.",
	"Nothing. Then, very faintly, somebody holding a headphone.",
]

var shut := 0.0
var busy := false
var music := false
var light := 2

var _slats: Array[Node3D] = []
var _blocker: StaticBody3D
var _dial: Node3D
var _slider: Node3D
var _note: Node3D
var _note_lamp: MeshInstance3D
var _work_lamp: MeshInstance3D
var _headphone: Node3D
var _dial_handle: Interactable
var _shutter_handle: Interactable
var _music_handle: Interactable
var _station: PropStation
var _waltz: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _forks: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _suite: Node3D
var _room: WhiteRoom
var _said_for := -2
var _quiet := 0


func _ready() -> void:
	remember()
	_room = WhiteRoom.of(self)
	_build_shutter()
	_build_panel()
	_suite = Node3D.new()
	_suite.top_level = true
	add_child(_suite)
	var level := global_position.y
	_suite.global_position = IN_SUITE + Vector3.UP * level
	_waltz = loop("loop_white_room_behind_waltz", Vector3.ZERO, -8.0, 30.0, _suite)
	_waltz.unit_size = 6.0
	_station = station("Listen to the suite", "[Esc]  Hang it up", Vector3(0.3, 0.34, 0.3), Vector3(-1.42, 1.0, 0.06),
			Vector3(-0.55, 1.42, 0.62), Vector3(0.1, 1.15, -4.0))
	_station.began.connect(func() -> void:
		_headphone.hide()
		_said_for = -2
		sound("click", Vector3(-1.4, 1, 0), -16.0, 0.7))
	_station.finished.connect(func() -> void:
		if not is_inside_tree():
			return
		_headphone.show()
		for heard: AudioStreamPlayer3D in [_breath, _forks, _hum]:
			heard.stop()
		sound("click", Vector3(-1.4, 1, 0), -16.0, 0.6))
	var ear := Vector3(-0.45, 1.4, 0.7)
	_breath = loop("loop_white_room_breath", ear, 3.0, 4.0)
	_forks = loop("loop_white_room_behind_cutlery", ear, 0.0, 4.0)
	_hum = loop("loop_white_room_floor", ear, -20.0, 4.0)
	if _room != null:
		_room.aged.connect(func(_age: int) -> void: _show_age())
		_room.restored.connect(func() -> void: _room.set_glow(LIGHTS[light]))
	_show_age()
	_show_light()
	_show_music()


func capture() -> Variant:
	return {"light": light, "music": music}


func restore(state: Variant) -> void:
	light = clampi(int((state as Dictionary).get("light", 2)), 0, LIGHTS.size() - 1)
	music = (state as Dictionary).get("music", false)
	_show_light()
	_show_music()


func _process(_delta: float) -> void:
	var place := _room.player_place() if _room != null else ""
	var near := place in ["suite", "wardrobe", "bathroom", "gallery"]
	if music and near:
		if not _waltz.playing:
			_waltz.play()
		var listening := _station.in_use()
		_waltz.volume_db = -7.0 if place == "suite" else -4.0 if listening else -17.0
	elif _waltz.playing:
		_waltz.stop()
	if _station.in_use():
		_listen()


# --- The shutter


func _build_shutter() -> void:
	rounded(Vector3(3.62, 0.27, 0.12), 0.02, Vector3(0, TOP + 0.03, GLASS), WhiteRoomKit.DARK)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.06, 2.1, 0.07), 0.012, Vector3(side * 1.77, 1.72, GLASS), WhiteRoomKit.DARK)
	for i: int in SLATS:
		var slat := pivot(Vector3(0, TOP, GLASS))
		rounded(Vector3(3.5, SLAT - 0.008, 0.014), 0.006, Vector3.ZERO, "#6d7b83 r0.4 m0.4", slat)
		_slats.append(slat)
	rounded(Vector3(0.5, 0.02, 0.03), 0.008, Vector3(0, -0.07, 0.02), WhiteRoomKit.GOLD, _slats[0])
	_blocker = StaticBody3D.new()
	_blocker.collision_layer = 0
	_blocker.collision_mask = 0
	add_child(_blocker)
	Blocks.add_shape(_blocker, "Shutter", Vector3(3.5, 2.1, 0.02), Vector3(0, SILL + 1.02, GLASS))
	_lower(0.0)


func _lower(to: float) -> void:
	shut = to
	for i: int in SLATS:
		var down := SILL + (i + 0.5) * SLAT
		_slats[i].position.y = minf(lerpf(down + 2.2, down, to), TOP)
	_blocker.collision_layer = 1 if to > 0.98 else 0


func _run_shutter(to: float) -> void:
	sound("white_room_behind_shutter", Vector3(0, 1.8, GLASS), -7.0, 1.0 if to > 0.5 else 1.12)
	var run := create_tween().set_trans(Tween.TRANS_SINE)
	run.tween_method(_lower, shut, to, SHUT_SECONDS)
	await run.finished


func _use_shutter(_player: Player) -> void:
	if busy:
		return
	busy = true
	await _run_shutter(0.0 if shut > 0.5 else 1.0)
	busy = false
	_name_handles()


## Makes the suite `age` years on, behind the shutter.
func change(age: int) -> void:
	if busy or _room == null or _room.stars > 0.0:
		return
	busy = true
	_work_lamp.mesh = _bulb("#ffb861 g2.2")
	if shut < 1.0:
		await _run_shutter(1.0)
	_room.set_age(age)
	_show_age()
	sound("white_room_behind_moving", Vector3(0, 1.4, GLASS - 2.0), -4.0)
	await get_tree().create_timer(WORK_SECONDS, false).timeout
	_work_lamp.mesh = _bulb("#4b3a26 r0.4")
	await _run_shutter(0.0)
	busy = false
	_name_handles()


# --- The panel


func _build_panel() -> void:
	var panel := pivot(Vector3(0, 0.79, 0.05))
	panel.rotation.x = 0.42
	rounded(Vector3(3.36, 0.03, 0.44), 0.01, Vector3.ZERO, WhiteRoomKit.MIDDLE, panel)
	for x: float in [-0.92, -0.3, 0.42, 0.98, 1.42]:
		rounded(Vector3(0.4, 0.006, 0.36), 0.003, Vector3(x, 0.017, 0), WhiteRoomKit.DARK, panel)
	# How old it is.
	_dial = pivot(Vector3(-0.3, 0.02, 0.03), panel)
	lathe([Vector2(0.075, 0), Vector2(0.078, 0.012), Vector2(0.06, 0.02), Vector2(0.054, 0.05), Vector2(0, 0.052)], Vector3.ZERO, WhiteRoomKit.PALE, _dial)
	box(Vector3(0.01, 0.004, 0.05), Vector3(0, 0.053, -0.026), "#ffb861 g1.2", _dial)
	for i: int in AGES.size():
		var angle := (i - 1.5) * DIAL_TURN
		_flat(AGES[i].to_upper(), 0.021, Vector3(-0.3 + sin(angle) * 0.13, 0.022, 0.03 - cos(angle) * 0.13), panel)
	_dial_handle = handle("", Vector3(0.38, 0.16, 0.34), Vector3(-0.3, 0.06, 0), func(_player: Player) -> void:
		if not busy and _room != null:
			sound("white_room_behind_dial", Vector3(-0.3, 0.85, 0.05), -4.0)
			change((_room.age + 1) % AGES.size()), panel)
	_dial_handle.name = "Dial"
	_work_lamp = part(_bulb("#4b3a26 r0.4"), Vector3(-0.03, 0.024, -0.13), panel)
	# The shutter.
	var lever := pivot(Vector3(0.42, 0.02, 0), panel)
	cylinder(0.008, 0.14, Vector3(0, 0.07, 0), WhiteRoomKit.PALE, lever)
	ball(0.022, Vector3(0, 0.15, 0), WhiteRoomKit.GOLD, lever)
	lever.rotation.x = 0.35
	_flat("LOOK AWAY", 0.021, Vector3(0.42, 0.022, 0.12), panel)
	_shutter_handle = handle("", Vector3(0.38, 0.2, 0.34), Vector3(0.42, 0.08, 0), _use_shutter, panel)
	_shutter_handle.name = "Shutter"
	# The floor's light.
	box(Vector3(0.012, 0.003, 0.24), Vector3(0.98, 0.021, -0.02), "#101417", panel)
	_slider = pivot(Vector3(0.98, 0.03, 0), panel)
	rounded(Vector3(0.05, 0.024, 0.03), 0.006, Vector3.ZERO, WhiteRoomKit.PALE, _slider)
	_flat("MORNING", 0.019, Vector3(1.08, 0.022, -0.13), panel)
	_flat("EVENING", 0.019, Vector3(1.08, 0.022, 0.09), panel)
	handle("Brighten the floor", Vector3(0.36, 0.14, 0.17), Vector3(0.98, 0.05, -0.09), func(_player: Player) -> void: _slide(1), panel).name = "Brighter"
	handle("Dim the floor", Vector3(0.36, 0.14, 0.17), Vector3(0.98, 0.05, 0.09), func(_player: Player) -> void: _slide(-1), panel).name = "Dimmer"
	# Music.
	_note = pivot(Vector3(-0.92, 0.024, 0.02), panel)
	rounded(Vector3(0.05, 0.022, 0.09), 0.006, Vector3.ZERO, WhiteRoomKit.PALE, _note)
	_note_lamp = part(_bulb("#2a3b33 r0.4"), Vector3(-0.8, 0.024, 0.02), panel)
	_flat("SOMETHING NICE", 0.021, Vector3(-0.92, 0.022, 0.13), panel)
	_music_handle = handle("", Vector3(0.38, 0.14, 0.34), Vector3(-0.92, 0.05, 0), func(_player: Player) -> void:
		music = not music
		sound("switch", Vector3(-0.92, 0.85, 0), -8.0)
		if _room != null:
			_room.tell(&"makers_music", {"on": music})
		_show_music(), panel)
	_music_handle.name = "Music"
	# The bell.
	lathe([Vector2(0.075, 0), Vector2(0.08, 0.008), Vector2(0.066, 0.03), Vector2(0.04, 0.052), Vector2(0.008, 0.06), Vector2(0.008, 0.07), Vector2(0, 0.072)], Vector3(1.42, 0.02, -0.01), WhiteRoomKit.GOLD, panel)
	_flat("COME AND EAT", 0.021, Vector3(1.42, 0.022, 0.13), panel)
	handle("Ring for supper", Vector3(0.38, 0.2, 0.34), Vector3(1.42, 0.07, 0), _ring, panel).name = "Bell"
	# One headphone, on its hook. The hook is for something with a wider head.
	tube([Vector3(-1.42, 0.8, -0.12), Vector3(-1.42, 1.13, -0.12), Vector3(-1.42, 1.15, -0.04), Vector3(-1.42, 1.13, 0.05)], 0.009, WhiteRoomKit.PALE)
	_headphone = pivot(Vector3(-1.42, 1.12, 0.0))
	var band: Array[Vector3] = []
	for i: int in 13:
		band.append(Vector3(cos(PI * i / 12.0) * 0.12, sin(PI * i / 12.0) * 0.05 - 0.03, 0))
	tube(band, 0.007, "#20282d r0.4", _headphone)
	for side: float in [-1.0, 1.0]:
		cylinder(0.042, 0.03, Vector3(side * 0.115, -0.07, 0), "#20282d r0.7", _headphone).rotation.z = PI / 2.0
	tube([Vector3(0.115, -0.11, 0), Vector3(0.13, -0.22, 0.03), Vector3(0.05, -0.3, 0.02)], 0.004, "#20282d r0.7", _headphone)


func _flat(text: String, height: float, at: Vector3, on: Node3D) -> void:
	var label := words(text, height, at, Color("c9d3d6"), "sign_light", on)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 7.0


func _bulb(paint: String) -> Mesh:
	return Shapes.sphere(Vector3(0.022, 0.016, 0.022), Blocks.material(paint), 12)


func _show_age() -> void:
	var age := _room.age if _room != null else 0
	_dial.create_tween().tween_property(_dial, "rotation:y", -(age - 1.5) * DIAL_TURN, 0.25)
	_name_handles()


func _name_handles() -> void:
	var age := _room.age if _room != null else 0
	_dial_handle.prompt = "Turn the dial to " + AGES[(age + 1) % AGES.size()]
	_shutter_handle.prompt = "Raise the shutter" if shut > 0.5 else "Lower the shutter"


func _slide(step: int) -> void:
	light = clampi(light + step, 0, LIGHTS.size() - 1)
	sound("white_room_behind_dial", Vector3(0.98, 0.85, 0), -12.0, 1.0 + light * 0.08)
	_show_light()


func _show_light() -> void:
	_slider.position.z = lerpf(0.08, -0.12, light / (LIGHTS.size() - 1.0))
	if _room == null:
		return
	if _room.is_node_ready():
		_room.set_glow(LIGHTS[light])


func _show_music() -> void:
	_note.rotation.x = 0.25 if music else -0.25
	_note_lamp.mesh = _bulb("#8ff0b4 g1.8" if music else "#2a3b33 r0.4")
	_music_handle.prompt = "Stop the music" if music else "Play something nice"


func _ring(_player: Player) -> void:
	sound("white_room_behind_bell", Vector3(1.42, 0.9, 0), -8.0)
	Sounds.play(_suite, "white_room_behind_bell", Vector3.ZERO, -6.0)
	fact("white_room_meal_bell")
	if _room == null:
		return
	_room.tell(&"meal_bell")
	if _room.age == WhiteRoom.ARRIVED:
		change(WhiteRoom.DINNER)


# --- The headphone


func _listen() -> void:
	var age := _room.age if _room != null else 0
	if not _hum.playing:
		_hum.play()
	_play_if(_breath, age == WhiteRoom.ABED)
	_play_if(_forks, age == WhiteRoom.DINNER)
	if _said_for == age or busy:
		return
	_said_for = age
	var said := ""
	match age:
		WhiteRoom.DINNER:
			said = "A fork. A plate. Nobody is at the table."
		WhiteRoom.ABED:
			said = "Somebody old, asleep. In. Out."
		_:
			said = "The waltz, in an empty room." if music else SILENCE[_quiet % SILENCE.size()]
			_quiet += 1
	Captions.say(self, said, 5.0)


func _play_if(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted and not speaker.playing:
		speaker.play()
	elif not wanted and speaker.playing:
		speaker.stop()
