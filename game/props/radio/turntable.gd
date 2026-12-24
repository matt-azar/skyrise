extends Prop
## A broadcast turntable. Records go on by hand, the arm follows the groove,
## and the platter can be pushed either way with the needle down, which plays
## the real recording at whatever speed and direction the hand gives it.

## "A" or "B", the channel it feeds.
@export var deck := "A"
## A record that is already playing when the player first arrives.
@export var first := ""

const MUSIC := "res://art/music/radio/%s.ogg"
const RPM: Array[float] = [33.333, 45.0, 78.0]
const NAMES: Array[String] = ["33", "45", "78"]
const PLATTER := Vector3(-0.08, 0.135, 0.0)
const TOP := 0.024 # Of the mat, above the platter's foot.
const ARM := Vector3(0.16, 0.192, -0.13)
const ARM_LONG := 0.28
const GROOVE := Vector2(0.143, 0.062) # Radius where the music starts and ends.
const MOTOR := 90.0 # Turns a minute gained each second.
const GRIP := 420.0
const PUSH := Vector2(-62.0, 84.0)
const STILL := 1.5
const GRAIN_RATE := 22050.0
const WINDOW := 6.0 # Seconds of music kept ready while a hand is on the record.
const SEEK := 16.0
const NEAR := 14.0

var slug := ""
var speed := 0
var running := false
var needle_down := false
## Where the needle is, in seconds of music.
var place := 0.0
## How fast the record turns, in turns a minute. Negative is backward.
var rate := 0.0

var _platter: Node3D
var _record: Node3D
var _arm: Node3D
var _lift := 1.0
var _knob: Node3D
var _lens: MeshInstance3D
var _station: PropStation
var _put: Interactable
var _take: Interactable
var _arm_handle: Interactable
var _start: Interactable
var _switch: Interactable
var _runout: AudioStreamPlayer3D
var _air: RadioAir
var _music: AudioStream
var _long := 0.0
var _native := 33.333
var _backward := ""
var _playing := false
var _seeking := false
var _look := 0.0

var _hand := false # Someone's hand is on the record.
var _generator: AudioStreamGenerator
var _grain: AudioStreamGeneratorPlayback
var _window := PackedVector2Array()
var _window_from := 0.0
var _last_ratio := 0.0
var _went_back := 0.0
var _told := false


func _ready() -> void:
	remember()
	_build()
	_runout = loop("loop_radio_runout", PLATTER, -10.0)
	if not first.is_empty():
		_mount(first)
		running = true
		needle_down = true
		rate = RPM[speed]
		_arm.rotation.y = _arm_goal()
		_lift = 0.0
	_show()
	_offer()
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)


func channel() -> RadioAir.Channel:
	return RadioAir.Channel.DECK_A if deck == "A" else RadioAir.Channel.DECK_B


## True while the needle has run out of music.
func is_over() -> bool:
	return needle_down and not slug.is_empty() and place >= _long - 0.05


func _build() -> void:
	_platter = pivot(PLATTER)
	lathe([Vector2(0.158, 0), Vector2(0.158, 0.016), Vector2(0.152, 0.02), Vector2(0, 0.02)], Vector3.ZERO, "#a8a49a r0.35 m0.8", _platter)
	cylinder(0.147, 0.004, Vector3(0, TOP - 0.002, 0), "#1d1a18 r0.95", _platter)
	cylinder(0.0036, 0.016, Vector3(0, TOP + 0.008, 0), "chrome", _platter)
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = Blocks.box_mesh(Vector3(0.006, 0.006, 0.002), "#2a2622 r0.6")
	dots.instance_count = 56
	for i: int in dots.instance_count:
		var turn := Basis(Vector3.UP, TAU * i / dots.instance_count)
		dots.set_instance_transform(i, Transform3D(turn, turn * Vector3(0, 0.009, 0.158)))
	var ring := MultiMeshInstance3D.new()
	ring.multimesh = dots
	_platter.add_child(ring)

	_arm = pivot(ARM)
	tube([Vector3(0, 0, -0.03), Vector3(0, 0, 0.17), Vector3(-0.008, 0, 0.215), Vector3(0, -0.006, 0.255)], 0.0045, "chrome", _arm)
	cylinder(0.017, 0.034, Vector3(0, 0, -0.045), "#2a2826 r0.4 m0.5", _arm).rotation.x = PI / 2.0
	rounded(Vector3(0.019, 0.012, 0.04), 0.003, Vector3(0, -0.012, 0.268), "#1a1816 r0.4", _arm)
	box(Vector3(0.012, 0.01, 0.018), Vector3(0, -0.021, 0.274), "#b8532a r0.4", _arm)
	box(Vector3(0.0015, 0.006, 0.0015), Vector3(0, -0.0275, ARM_LONG), "chrome", _arm)
	tube([Vector3(0.009, -0.01, 0.272), Vector3(0.024, -0.004, 0.274)], 0.0012, "chrome", _arm)

	_lens = rounded(Vector3(0.036, 0.014, 0.036), 0.005, Vector3(0.232, 0.14, 0.15), "#241612 r0.4")
	_knob = pivot(Vector3(0.232, 0.135, 0.075))
	cylinder(0.015, 0.016, Vector3(0, 0.008, 0), "#c9c2b2 r0.35 m0.7", _knob)
	box(Vector3(0.003, 0.002, 0.014), Vector3(0, 0.017, 0.007), "#b8532a r0.4", _knob)

	_station = station("Put a hand on the record", "", Vector3(0.31, 0.04, 0.31), PLATTER + Vector3(0, 0.035, 0),
			Vector3(0.03, 0.72, 0.4), Vector3(0.0, 0.12, -0.02))
	_station.field_of_view = 42.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_describe)
	_station.finished.connect(func() -> void: _told = false)
	_put = handle("", Vector3(0.36, 0.12, 0.36), PLATTER + Vector3(0, 0.06, 0), _put_on)
	_put.name = "PutOn"
	_take = handle("", Vector3(0.1, 0.05, 0.1), PLATTER + Vector3(0, 0.055, 0), func(player: Player) -> void: take_off(player))
	_take.name = "TakeOff"
	_arm_handle = handle("", Vector3(0.075, 0.09, 0.24), ARM + Vector3(0, 0, 0.04), func(_player: Player) -> void: move_needle(not needle_down))
	_arm_handle.name = "Needle"
	_start = handle("", Vector3(0.07, 0.06, 0.07), Vector3(0.232, 0.15, 0.155), func(_player: Player) -> void: set_running(not running))
	_start.name = "Start"
	_switch = handle("", Vector3(0.07, 0.06, 0.07), Vector3(0.232, 0.15, 0.075), func(_player: Player) -> void: set_speed((speed + 1) % RPM.size()))
	_switch.name = "Speed"


func set_running(now: bool) -> void:
	running = now
	sound("radio_deck_switch", _lens.position, -8.0)
	_show()


func set_speed(which: int) -> void:
	speed = which
	sound("radio_deck_switch", _knob.position, -12.0, 1.3)
	_show()


## Moves the arm to the start of the record, or back to its rest.
func move_needle(down: bool) -> void:
	if down == needle_down:
		return
	needle_down = down
	if down:
		place = 0.0
	else:
		_hush()
		sound("radio_deck_lift", ARM, -10.0)
	_show()


## Puts a carried record on, and hands back whatever was there.
func _put_on(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or not String(held.id).begins_with("record:"):
		return
	var id := String(held.id).get_slice("record:", 1)
	Hands.of(player).discard()
	if not slug.is_empty():
		take_off(player)
	_mount(id)
	sound("radio_deck_drop", PLATTER, -14.0, 0.7)
	fact("radio_record_" + id)
	_show()
	_offer()


func take_off(player: Player) -> void:
	if slug.is_empty():
		return
	move_needle(false)
	var gone := slug
	_mount("")
	_show()
	Hands.of(player).take(RadioRecord.held(gone))
	_offer()


func _mount(id: String) -> void:
	_hush()
	needle_down = false
	place = 0.0
	slug = id
	_window = PackedVector2Array()
	_music = null
	_backward = ""
	if _record != null:
		_record.queue_free()
		_record = null
	if id.is_empty():
		return
	for record: Dictionary in RadioAir.data("records").get("records", []):
		if record.slug == id:
			_backward = String(record.get("backward", ""))
			_native = RPM[maxi(NAMES.find(str(int(record.get("speed", 33)))), 0)]
	var path := MUSIC % id
	_music = (load(path) if ResourceLoader.exists(path) else load(Sounds.FOLDER + "loop_muzak.ogg")).duplicate() as AudioStream
	if _music is AudioStreamOggVorbis:
		(_music as AudioStreamOggVorbis).loop = false
	_long = _music.get_length()
	_record = RadioRecord.disc(id)
	_record.position.y = TOP
	_platter.add_child(_record)
	Blocks.light_from_probes(_record)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		set_running(not running)
		_describe()
	elif event.is_action_pressed(&"extra"):
		set_speed((speed + 1) % RPM.size())
		_describe()


func _describe() -> void:
	var keys := "[A] [D]  Push it by hand   "
	if needle_down:
		keys += "[W] [S]  Move the needle   "
	_station.say_hint("%s[Q]  Speed: %s   [Space]  %s" % [keys, NAMES[speed], "Stop" if running else "Start"])


func _show() -> void:
	_lens.set_surface_override_material(0, Blocks.material("#ff7a2a r0.4 g2.4" if running else "#4a2214 r0.4"))
	_knob.rotation.y = 0.7 - speed * 0.7
	_start.prompt = "Stop deck %s" % deck if running else "Start deck %s" % deck
	_switch.prompt = "Speed: " + NAMES[speed]
	_arm_handle.prompt = "Lift the needle" if needle_down else "Set the needle down"


## Offers what makes sense for what the player carries.
func _offer() -> void:
	var held := Hands.carried(self)
	var bringing := held != null and String(held.id).begins_with("record:")
	_allow(_put, bringing)
	_allow(_take, not bringing and not slug.is_empty())
	_allow(_station, not bringing and not slug.is_empty())
	_allow(_arm_handle, not slug.is_empty())
	if bringing:
		_put.prompt = "Put on " + held.title
	_take.prompt = "Take the record off"


func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_offer()
	var stick := _station.stick()
	_hand = absf(stick.x) > 0.2
	if not running and not _hand and absf(rate) < 0.01 and _arm_is_still() and not _station.in_use():
		return
	var goal := RPM[speed] if running else 0.0
	if _hand:
		goal = PUSH.y if stick.x > 0.0 else PUSH.x
	rate = move_toward(rate, goal, (GRIP if _hand else MOTOR) * delta)
	_platter.rotation.y = wrapf(_platter.rotation.y - rate / 60.0 * TAU * delta, 0.0, TAU)
	_seek(stick.y, delta)
	_move_arm(delta)
	_turn_music(delta)
	var clicking := is_over() and not _hand and absf(rate) > 5.0
	if clicking != _runout.playing:
		if clicking:
			_runout.play()
		else:
			_runout.stop()
	if clicking:
		_runout.pitch_scale = clampf(rate / RPM[0], 0.1, 3.0)


## Slides the needle along the record.
func _seek(push: float, delta: float) -> void:
	var now := needle_down and absf(push) > 0.3 and not _hand
	if now:
		_hush()
		place = clampf(place - push * SEEK * delta, 0.0, _long)
	elif _seeking and needle_down:
		sound("radio_deck_drop", PLATTER, -14.0)
	_seeking = now


func _arm_goal() -> float:
	if not needle_down:
		return 0.0
	var part_way := clampf(place / maxf(_long, 1.0), 0.0, 1.0)
	return _arm_over(lerpf(GROOVE.x if _native < 70.0 else GROOVE.x - 0.023, GROOVE.y, part_way) - (0.003 if is_over() else 0.0))


## The arm's turn that puts the needle this far from the middle of the record.
static func _arm_over(radius: float) -> float:
	var way := Vector2(PLATTER.x - ARM.x, PLATTER.z - ARM.z)
	var apart := way.length()
	var angle := acos(clampf((ARM_LONG * ARM_LONG + apart * apart - radius * radius) / (2.0 * ARM_LONG * apart), -1.0, 1.0))
	return PI / 2.0 - (way.angle() - angle)


func _arm_is_still() -> bool:
	return absf(_arm.rotation.y - _arm_goal()) < 0.002 and is_equal_approx(_lift, 0.0 if needle_down else 0.4)


func _move_arm(delta: float) -> void:
	var goal := _arm_goal()
	var there := absf(_arm.rotation.y - goal) < 0.012
	if not there:
		_lift = move_toward(_lift, 1.0, delta * 5.0)
		if _lift > 0.6:
			_arm.rotation.y = move_toward(_arm.rotation.y, goal, delta * 0.9)
	else:
		var before := _lift
		_arm.rotation.y = goal
		_lift = move_toward(_lift, 1.0 if _seeking else (0.0 if needle_down else 0.4), delta * 3.0)
		if before > 0.0 and _lift == 0.0 and not _seeking:
			sound("radio_deck_drop", PLATTER, -8.0)
	_arm.rotation.x = -_lift * 0.07


## True while the needle is really in the groove.
func in_groove() -> bool:
	return needle_down and _lift < 0.05 and not _seeking and _music != null


func _turn_music(delta: float) -> void:
	if _air == null or not in_groove():
		_hush()
		return
	var ratio := rate / _native
	if _hand and _grain == null:
		_start_grain()
	if _grain != null:
		_push_grain(ratio)
		_listen_backward(delta)
		if not _hand and absf(rate - (RPM[speed] if running else 0.0)) < 0.5:
			_hush()
		return
	place = clampf(place + ratio * delta, 0.0, _long)
	if ratio * _native < STILL or is_over():
		_hush()
	elif not _playing:
		_playing = true
		_air.play(channel(), _music, &"record", slug, to_global(PLATTER), ratio, place)
	elif _air.speaker(channel()).stream == _music:
		_air.speaker(channel()).pitch_scale = ratio


func _hush() -> void:
	var ours := _playing or _grain != null
	_playing = false
	_grain = null
	_last_ratio = 0.0
	if ours and _air != null and _air.speaker(channel()).stream in [_music, _generator]:
		_air.stop(channel())


func _start_grain() -> void:
	_playing = false
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = GRAIN_RATE
	_generator.buffer_length = 0.1
	var speaker := _air.play(channel(), _generator, &"record", slug, to_global(PLATTER))
	_grain = speaker.get_stream_playback() as AudioStreamGeneratorPlayback
	_last_ratio = rate / _native


## Feeds the channel the music under the needle, forward or backward.
func _push_grain(ratio: float) -> void:
	var count := _grain.get_frames_available()
	if count <= 0:
		return
	if place < _window_from or place > _window_from + WINDOW or _window.is_empty() \
			or (place - _window_from < 0.6 and _window_from > 0.0) or place - _window_from > WINDOW - 0.6:
		_read_window()
	var frames := PackedVector2Array()
	frames.resize(count)
	var loud := 0.25 if _air.voice(channel()).is_speaking() else 1.0
	var at := (place - _window_from) * GRAIN_RATE
	var last := _window.size() - 1
	for i: int in count:
		at += lerpf(_last_ratio, ratio, float(i) / count)
		frames[i] = _window[clampi(int(at), 0, last)] * loud
	_last_ratio = ratio
	place = clampf(_window_from + at / GRAIN_RATE, 0.0, _long)
	_grain.push_buffer(frames)


## Decodes the few seconds of music around the needle.
func _read_window() -> void:
	_window_from = clampf(place - WINDOW / 2.0, 0.0, maxf(_long - WINDOW, 0.0))
	var reader := _music.instantiate_playback()
	reader.start(_window_from)
	_window = reader.mix_audio(AudioServer.get_mix_rate() / GRAIN_RATE, int(WINDOW * GRAIN_RATE))
	reader.stop()
	if _window.is_empty():
		_window = PackedVector2Array([Vector2.ZERO])


## Some records say something when they are turned the wrong way.
func _listen_backward(delta: float) -> void:
	_went_back = _went_back + delta if rate < -10.0 else 0.0
	if _went_back < 1.6 or _told:
		return
	_told = true
	fact("radio_backward_" + slug)
	if not _backward.is_empty():
		_air.say(channel(), _backward, &"voice", to_global(PLATTER))


func capture() -> Variant:
	return {"slug": slug, "speed": speed, "running": running, "down": needle_down, "place": place}


func restore(state: Variant) -> void:
	_mount(String(state.slug))
	speed = int(state.speed)
	running = bool(state.running)
	needle_down = bool(state.down)
	place = float(state.place)
	rate = RPM[speed] if running else 0.0
	_arm.rotation.y = _arm_goal()
	_lift = 0.0 if needle_down else 0.4
	_show()
	_offer()
