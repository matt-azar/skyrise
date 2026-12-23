class_name PoolHydrophone
extends Prop
## The harbor listening set. Turn the microphones, tune the band, put on the
## headphones, and say what it is. The logbook fills in.

const SCOPE := preload("res://game/props/aquarium/pool_scope.gdshader")
const DRY := preload("res://game/props/aquarium/pool_dry.gdshader")
const SPECTRA := preload("res://game/props/aquarium/pool_spectra.png")

const PHONES_BUS := &"Master"
const LOW := 20.0
const OCTAVES := 9.644 # Up to 16,000 hertz.
const COLUMNS := 96
const ROWS := 128
const ROWS_A_SECOND := 10.0
const BEAM_WIDTH := 0.15 # Radians.
const BAND_WIDTH := 0.075 # Of the whole scale.
const TURN_SPEED := 0.75
const TUNE_SPEED := 0.16
const CLEAR := 0.62
const TILT := deg_to_rad(-22.2)

## Sound, bearing in degrees, hertz, how rough its wave is, seconds, and answers. The first is right.
const SIGNALS: Array[Dictionary] = [
	{"id": "whale", "bearing": 142, "hertz": 330, "rough": 0.3, "is": "Humpback whale", "not": ["Ship's horn", "Wind in a cable"]},
	{"id": "shrimp", "bearing": 168, "hertz": 7000, "rough": 1.0, "is": "Snapping shrimp", "not": ["Gravel", "Bad wiring"]},
	{"id": "ferry", "bearing": 205, "hertz": 78, "rough": 0.8, "is": "The ferry", "not": ["Subway", "Pump room"]},
	{"id": "rain", "bearing": 262, "hertz": 3300, "rough": 1.0, "is": "Rain on the harbor", "not": ["A faucet", "Applause"]},
	{"id": "dolphins", "bearing": 104, "hertz": 11000, "rough": 0.7, "is": "Dolphins", "not": ["A squeaky hinge", "Birds"]},
	{"id": "ice", "bearing": 12, "hertz": 900, "rough": 0.5, "is": "River ice", "not": ["Laser", "Train tracks"]},
	{"id": "lift", "bearing": 291, "hertz": 170, "rough": 0.4, "is": "Our own elevator", "not": ["A submarine", "The ferry again"]},
	{"id": "piano", "bearing": 327, "hertz": 280, "rough": 0.2, "is": "A piano", "not": ["Church bells", "A music box"]},
	{"id": "counting", "bearing": 61, "hertz": 620, "rough": 0.6, "is": "Somebody counting", "not": ["Seals", "A radio"]},
	{"id": "heart", "bearing": -1, "hertz": 36, "rough": 0.1, "is": "Under us", "not": ["Under us", "Under us"]},
]
const HEART := 9

## Radians, clockwise from north.
var bearing := deg_to_rad(235.0)
## 0 to 1 along the scale.
var tuned := 0.42
var volume := 0.7
var phones_on := false
var logged: Dictionary = {}
var beats := 18

var _station: PropStation
var _book: PropStation
var _speakers: Array[AudioStreamPlayer] = []
var _hiss: AudioStreamPlayer
var _around: ShaderMaterial
var _wave: ShaderMaterial
var _fall: ShaderMaterial
var _scale: ShaderMaterial
var _wheel: Node3D
var _dial: Node3D
var _loud: Node3D
var _needle: Node3D
var _phones: Node3D
var _band_words: Label3D
var _bearing_words: Label3D
var _clear_lamp: StandardMaterial3D
var _page: SubViewport
var _picture: Image
var _texture: ImageTexture
var _rows := PackedByteArray()
var _sound := PackedByteArray()
var _sound_width := 0
var _row := 0
var _row_wait := 0.0
var _turning := 0.0
var _tuning := 0.0
var _clicks := 0.0
var _look := Vector2.ZERO
var _level := 0.0
var _steady := 0.0
var _asking := -1
var _right_answer := 0
var _refused := 0.0


func _ready() -> void:
	remember()
	var sheet := SPECTRA.get_image()
	sheet.convert(Image.FORMAT_L8)
	_sound = sheet.get_data()
	_sound_width = sheet.get_width()
	_rows.resize(COLUMNS * ROWS)
	_picture = Image.create_from_data(COLUMNS, ROWS, false, Image.FORMAT_L8, _rows)
	_texture = ImageTexture.create_from_image(_picture)
	_build_panel()
	_build_desk()
	_build_phones()
	_build_book()
	for signal_facts: Dictionary in SIGNALS:
		_speakers.append(_speaker("loop_aquarium_" + signal_facts.id))
	_hiss = _speaker("loop_aquarium_sea")
	_station = station("Listen to the harbor", "", Vector3(1.6, 0.62, 0.1), Vector3(0, 1.06, 0.02), Vector3(0, 1.2, 0.86), Vector3(0, 1.03, 0))
	_station.get_child(0).rotation.x = TILT
	_station.field_of_view = 70.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	_show_dials()


# --- What can be heard ---

static func hertz_at(place: float) -> float:
	return LOW * pow(2.0, place * OCTAVES)


static func place_of(hertz: float) -> float:
	return log(hertz / LOW) / log(2.0) / OCTAVES


## 0 to 1: how squarely the microphones point at a signal.
func facing(id: int) -> float:
	if id == HEART: # The same from everywhere.
		return 0.8
	var off := angle_difference(bearing, deg_to_rad(float(SIGNALS[id].bearing)))
	return exp(-pow(off / BEAM_WIDTH, 2.0))


## 0 to 1: how loud a signal is now.
func strength(id: int) -> float:
	var off := tuned - place_of(float(SIGNALS[id].hertz))
	return facing(id) * exp(-pow(off / BAND_WIDTH, 2.0))


func clearest() -> int:
	var best := 0
	for i: int in SIGNALS.size():
		if strength(i) > strength(best):
			best = i
	return best


# --- Building ---

func _screen(kind: int, size: Vector2, at: Vector3, parent: Node3D) -> ShaderMaterial:
	var glow := ShaderMaterial.new()
	glow.shader = SCOPE
	glow.set_shader_parameter(&"kind", kind)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = glow
	part(quad, at, parent).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


func _build_panel() -> void:
	var face := pivot(Vector3(0, 1.07, -0.062))
	face.rotation.x = TILT
	_around = _screen(0, Vector2(0.3, 0.3), Vector3(-0.54, 0.05, 0.012), face)
	_wave = _screen(1, Vector2(0.3, 0.3), Vector3(0.54, 0.05, 0.012), face)
	_fall = _screen(2, Vector2(0.56, 0.3), Vector3(0, 0.085, 0.012), face)
	_scale = _screen(3, Vector2(0.56, 0.045), Vector3(0, -0.125, 0.012), face)
	_fall.set_shader_parameter(&"fall", _texture)
	_bearing_words = words("", 0.03, Vector3(-0.54, -0.165, 0.014), Color("e8c878"), "typed", face)
	_band_words = words("", 0.03, Vector3(0, -0.185, 0.014), Color("e8c878"), "typed", face)
	for spot: Array in [["BEARING", -0.54, 0.262], ["WATERFALL", 0.0, 0.27], ["SIGNAL", 0.54, 0.262]]:
		words(spot[0], 0.018, Vector3(spot[1], spot[2], 0.008), Color("d9d2b8"), "sign", face)
	for spot: Array in [["20", 20.0], ["100", 100.0], ["500", 500.0], ["2k", 2000.0], ["10k", 10000.0]]:
		words(spot[0], 0.015, Vector3((place_of(spot[1]) - 0.5) * 0.56, -0.137, 0.0135), Color("2a1a10"), "sign", face)
	words("HARBOR LISTENING SET  No. 4", 0.024, Vector3(0, 1.405, -0.128), Color("c79a52"), "sign")
	_clear_lamp = StandardMaterial3D.new()
	_clear_lamp.albedo_color = Color("5a2008")
	_clear_lamp.emission_enabled = true
	_clear_lamp.emission = Color("ff9a30")
	_clear_lamp.emission_energy_multiplier = 0.0
	part(Shapes.sphere(Vector3(0.026, 0.026, 0.018), _clear_lamp, 14), Vector3(0.54, -0.16, 0.012), face)
	words("CLEAR", 0.013, Vector3(0.54, -0.19, 0.008), Color("d9d2b8"), "sign", face)
	lamp(Vector3(0, 1.12, 0.3), Color("8affb0"), 0.28, 1.6)


func _build_desk() -> void:
	# The wheel that turns the microphones.
	_wheel = pivot(Vector3(-0.54, 0.822, 0.24))
	_wheel.rotation.x = 0.12
	var spin := pivot(Vector3.ZERO, _wheel)
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(sin(TAU * i / 32.0) * 0.105, 0.012, cos(TAU * i / 32.0) * 0.105))
	tube(rim, 0.011, "#15171a r0.3", spin)
	for i: int in 3:
		var a := TAU * i / 3.0
		tube([Vector3(0, 0.004, 0), Vector3(sin(a) * 0.1, 0.012, cos(a) * 0.1)], 0.007, "aq_brass", spin)
	lathe([Vector2(0, 0.022), Vector2(0.02, 0.02), Vector2(0.026, 0.008), Vector2(0.026, -0.015)], Vector3.ZERO, "aq_brass", spin)
	lathe([Vector2(0, 0.05), Vector2(0.009, 0.048), Vector2(0.011, 0.03), Vector2(0.007, 0.012), Vector2(0.007, 0.0)], Vector3(0, 0.012, 0.105), "#15171a r0.3", spin)
	_wheel = spin
	_wheel.rotation.x = 0.0
	# The band dial, with its skirt of marks.
	_dial = pivot(Vector3(0.0, 0.8, 0.24))
	_dial.rotation.x = 0.12
	var knob := pivot(Vector3.ZERO, _dial)
	lathe([Vector2(0.078, 0), Vector2(0.076, 0.008), Vector2(0.056, 0.013), Vector2(0.055, 0.014)], Vector3.ZERO, "aq_brass", knob)
	lathe([Vector2(0, 0.05), Vector2(0.046, 0.05), Vector2(0.051, 0.045), Vector2(0.053, 0.012)], Vector3.ZERO, "#15171a r0.34", knob)
	for i: int in 24:
		var a := TAU * i / 24.0
		var ridge := box(Vector3(0.006, 0.03, 0.005), Vector3(sin(a) * 0.052, 0.03, cos(a) * 0.052), "#15171a r0.34", knob)
		ridge.rotation.y = a
	box(Vector3(0.004, 0.002, 0.03), Vector3(0, 0.051, -0.03), "#f0e8d0 r0.4", knob)
	_dial = knob
	_loud = pivot(Vector3(0.27, 0.8, 0.26))
	lathe([Vector2(0, 0.032), Vector2(0.021, 0.032), Vector2(0.024, 0.028), Vector2(0.026, 0.0)], Vector3.ZERO, "#15171a r0.34", _loud)
	box(Vector3(0.003, 0.002, 0.016), Vector3(0, 0.033, -0.013), "#f0e8d0 r0.4", _loud)
	for spot: Array in [["MICROPHONES", -0.54, 0.385], ["BAND", 0.0, 0.35], ["VOLUME", 0.27, 0.32]]:
		var label := words(spot[0], 0.018, Vector3(spot[1], 0.7925, spot[2]), Color("d9d2b8"), "sign")
		label.rotation.x = -PI / 2.0


func _build_phones() -> void:
	_phones = pivot(Vector3(-0.905, 1.06, 0.0))
	var arch: Array[Vector3] = []
	for i: int in 17:
		var a := PI * i / 16.0
		arch.append(Vector3(0, sin(a) * 0.085 - 0.075, -cos(a) * 0.078))
	tube(arch, 0.006, "chrome", _phones)
	tube(arch.slice(4, 13), 0.0115, "leather", _phones)
	for side: float in [-1.0, 1.0]:
		var cup := pivot(Vector3(0, -0.095, side * 0.078), _phones)
		cup.rotation.x = side * PI / 2.0
		lathe([Vector2(0, 0.02), Vector2(0.024, 0.02), Vector2(0.036, 0.012), Vector2(0.038, 0.0)], Vector3.ZERO, "#15171a r0.3", cup)
		lathe([Vector2(0.038, 0.0), Vector2(0.045, -0.006), Vector2(0.043, -0.02), Vector2(0.03, -0.025), Vector2(0.018, -0.016), Vector2(0, -0.016)], Vector3.ZERO, "leather", cup)
		cylinder(0.009, 0.004, Vector3(0, 0.021, 0), "aq_brass", cup)
	handle("Put on the headphones", Vector3(0.14, 0.28, 0.26), Vector3(-0.92, 1.02, 0.0), func(player: Player) -> void:
		_station.use(player)
		_wear(true))


func _build_book() -> void:
	var at := Vector3(0.6, 0.812, 0.24)
	_page = SubViewport.new()
	_page.size = Vector2i(1024, 700)
	_page.disable_3d = true
	add_child(_page)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _page.get_texture()
	paper.roughness = 0.8
	paper.emission_enabled = true
	paper.emission_texture = _page.get_texture()
	paper.emission_energy_multiplier = 0.16
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.36, 0.246)
	sheet.material = paper
	var lying := part(sheet, at + Vector3(0, 0.0015, 0))
	lying.rotation = Vector3(0, -0.12, 0)
	var pencil := pivot(at + Vector3(0.0, -0.006, 0.168))
	pencil.rotation = Vector3(0, 0.25, PI / 2.0)
	lathe([Vector2(0, -0.075), Vector2(0.0038, -0.063), Vector2(0.0038, 0.07), Vector2(0.004, 0.07), Vector2(0.004, 0.08), Vector2(0, 0.08)], Vector3.ZERO, "#b8862c r0.4", pencil)
	_book = PropStation.new()
	_book.name = "Logbook"
	_book.prompt = "Read the listening log"
	_book.position = at
	add_child(_book)
	Blocks.add_shape(_book, "Shape", Vector3(0.38, 0.05, 0.27), Vector3.ZERO)
	_book.view = Marker3D.new()
	_book.add_child(_book.view)
	_book.view.transform = Transform3D(Basis(Vector3.UP, -0.12) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.12), Vector3(0, 0.27, 0.03))
	_book.field_of_view = 60.0
	_book.began.connect(func() -> void:
		beats += 1 # Whoever keeps count has been back.
		_write_page())
	_write_page()


func _speaker(id: String) -> AudioStreamPlayer:
	Sounds.set_up()
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream(id)
	made.bus = Sounds.ROOM_BUS
	made.volume_linear = 0.0
	add_child(made)
	return made


# --- The log ---

func _write_page() -> void:
	for old: Node in _page.get_children():
		old.queue_free()
	var paper := ColorRect.new()
	paper.color = Color("e9e1c8")
	paper.size = _page.size
	_page.add_child(paper)
	_ink(paper, "Listening Log", "serif_bold", 44, Color("33424a"), Vector2(60, 26))
	_ink(paper, "Say what you hear, not what you think it is.", "serif", 25, Color("66706c"), Vector2(400, 42))
	for i: int in 4:
		_ink(paper, ["No.", "Bearing", "Hertz", "What it was"][i], "sign", 24, Color("7a3226"), Vector2([60, 140, 300, 440][i], 100))
	for i: int in 11:
		var rule := ColorRect.new()
		rule.color = Color("9db4b8") if i > 0 else Color("7a3226")
		rule.position = Vector2(50, 138 + i * 53)
		rule.size = Vector2(924, 2)
		paper.add_child(rule)
	var blue := Color("24407a")
	for i: int in SIGNALS.size():
		var y := 143.0 + i * 53.0
		_ink(paper, str(i + 1), "typed", 28, Color("4a4a44"), Vector2(66, y + 6))
		if i == HEART: # Not our writing.
			var other := Color("5c2a1c")
			_ink(paper, "below", "script", 34, other, Vector2(140, y + 4))
			_ink(paper, "36", "script", 34, other, Vector2(306, y + 4))
			_ink(paper, "It has been %d years. It is slower now." % (beats + 43), "script", 34, other, Vector2(440, y + 4))
			if logged.has(str(i)):
				_ink(paper, "I hear it too", "hand", 38, blue, Vector2(820, y - 2))
		elif logged.has(str(i)):
			_ink(paper, "%d°" % int(SIGNALS[i].bearing), "hand", 46, blue, Vector2(150, y - 5))
			_ink(paper, str(SIGNALS[i].hertz), "hand", 46, blue, Vector2(306, y - 5))
			_ink(paper, String(SIGNALS[i]["is"]), "hand", 46, blue, Vector2(446, y - 5))
			_ink(paper, "ok", "hand", 40, blue, Vector2(915, y - 2))
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE


func _ink(on: Control, text: String, font: String, points: int, tint: Color, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	Lettering.apply(label, font, points, tint)
	on.add_child(label)


## Offers three answers for what is coming in.
func _ask() -> void:
	var id := clearest()
	if strength(id) < CLEAR:
		Captions.say(self, "Too faint to say.", 2.5)
		return
	if logged.has(str(id)):
		Captions.say(self, "Already in the log.", 2.5)
		return
	_asking = id
	var answers: Array[String] = [SIGNALS[id]["is"]]
	answers.append_array(SIGNALS[id]["not"])
	_right_answer = id % 3
	answers.erase(SIGNALS[id]["is"])
	if id == HEART:
		answers = ["A pump", "A whale"]
	answers.insert(_right_answer, SIGNALS[id]["is"])
	Captions.offer(self, answers)


func _answer(choice: int) -> void:
	var id := _asking
	_asking = -1
	Captions.offer(self, [])
	if choice != _right_answer:
		Captions.say(self, "It does not sound like that. Listen again.", 3.0)
		return
	logged[str(id)] = true
	sound("page", Vector3(0.6, 0.85, 0.24), -10.0, 1.3)
	Captions.say(self, "%s. You write it in the log." % SIGNALS[id]["is"] if id != HEART else "Somebody already wrote it in the log.", 3.5)
	_write_page()
	fact("listened_" + String(SIGNALS[id].id))
	if logged.size() == SIGNALS.size():
		Facts.put("aquarium.log_full")


# --- Using it ---

func _begin() -> void:
	_look = Vector2.ZERO
	for speaker: AudioStreamPlayer in _speakers + [_hiss]:
		speaker.volume_linear = 0.0
		speaker.play()
	_speakers[HEART].seek(randf() * 9.0)
	sound("breaker", Vector3(0, 0.9, 0), -16.0, 1.4)
	_describe()


func _finish() -> void:
	_wear(false)
	_asking = -1
	for speaker: AudioStreamPlayer in _speakers + [_hiss]:
		speaker.stop()
	if is_inside_tree():
		Captions.offer(self, [])


func _exit_tree() -> void:
	_wear(false)


func _describe() -> void:
	_station.say_hint("[A] [D]  Bearing    [W] [S]  Band    [Space]  Log it    [Q]  Headphones %s    [Wheel]  Volume" % ("off" if phones_on else "on"))


## With the headphones on, the room falls away.
func _wear(now: bool) -> void:
	if phones_on == now:
		return
	phones_on = now
	_phones.visible = not now
	var room := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	AudioServer.set_bus_volume_db(room, -30.0 if now else 0.0)
	for speaker: AudioStreamPlayer in _speakers + [_hiss]:
		speaker.bus = PHONES_BUS if now else Sounds.ROOM_BUS
	# The vents and the city play apart from the room, so they are moved into it.
	if is_inside_tree():
		for around: Node in get_tree().root.find_children("*", "Ambience", true, false):
			for made: Node in around.find_children("*", "AudioStreamPlayer", true, false):
				(made as AudioStreamPlayer).bus = Sounds.ROOM_BUS if now else &"Master"
		_describe()


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if _asking >= 0 and picked >= 0 and picked < 3:
		_answer(picked)
	elif event is InputEventMouseMotion:
		_look = (_look - (event as InputEventMouseMotion).screen_relative * 0.0012 * Settings.mouse_sensitivity).clamp(Vector2(-0.65, -0.5), Vector2(0.65, 0.25))
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			volume = clampf(volume + (0.08 if button == MOUSE_BUTTON_WHEEL_UP else -0.08), 0.0, 1.0)
	elif event.is_action_pressed(&"extra"):
		_wear(not phones_on)
		sound("click", Vector3(-0.9, 1.0, 0), -14.0, 0.8)
	elif event.is_action_pressed(&"fire") and _station.is_held() and _asking < 0:
		_ask()


func _process(delta: float) -> void:
	var using := _station.in_use()
	if not using:
		var camera := get_viewport().get_camera_3d()
		if camera == null or camera.global_position.distance_to(global_position) > 9.0:
			return
	delta = minf(delta, 0.05)
	if using:
		var stick := _station.stick()
		_turning = lerpf(_turning, stick.x * TURN_SPEED, 1.0 - exp(-5.0 * delta))
		_tuning = lerpf(_tuning, -stick.y * TUNE_SPEED, 1.0 - exp(-6.0 * delta))
		bearing = wrapf(bearing + _turning * delta, 0.0, TAU)
		tuned = clampf(tuned + _tuning * delta, 0.0, 1.0)
		_clicks += absf(_turning) * delta * 9.0
		if _clicks > 1.0:
			_clicks = 0.0
			sound("aquarium_pool_ratchet", Vector3(-0.54, 0.83, 0.24), -26.0, randf_range(0.9, 1.1))
		if _asking >= 0 and strength(_asking) < 0.3:
			_asking = -1
			Captions.offer(self, [])
		_show_dials()
		var eye := Vector3(0, 1.2, 0.86) + Vector3(-_look.x * 0.25, 0, 0)
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.2 + _look.y, _look.x, 0)), eye))
		_mix(delta)
	_row_wait += delta
	if _row_wait > 1.0 / ROWS_A_SECOND:
		_row_wait = 0.0
		_add_row()


func _show_dials() -> void:
	_wheel.rotation.y = -bearing * 3.0
	_dial.rotation.y = -tuned * TAU * 2.5
	_loud.rotation.y = lerpf(2.3, -2.3, volume)
	_around.set_shader_parameter(&"beam", bearing)
	_scale.set_shader_parameter(&"band", tuned)
	_fall.set_shader_parameter(&"band", tuned)
	_bearing_words.text = "%03d°" % (roundi(rad_to_deg(bearing)) % 360)
	var hertz := hertz_at(tuned)
	_band_words.text = "%d Hz" % roundi(hertz) if hertz < 1000.0 else "%.1f kHz" % (hertz / 1000.0)


func _mix(delta: float) -> void:
	var most := 0.0
	for i: int in SIGNALS.size():
		var now := strength(i)
		most = maxf(most, now)
		var wanted := now * volume * (1.0 if phones_on else 0.45) * (1.6 if i == HEART else 1.0)
		_speakers[i].volume_linear = lerpf(_speakers[i].volume_linear, wanted, 1.0 - exp(-8.0 * delta))
	_hiss.volume_linear = lerpf(_hiss.volume_linear, (0.3 - 0.18 * most) * volume * (1.0 if phones_on else 0.4), 1.0 - exp(-6.0 * delta))
	_hiss.pitch_scale = 0.55 + tuned * 1.1
	_clear_lamp.emission_energy_multiplier = lerpf(_clear_lamp.emission_energy_multiplier, 3.0 if most > CLEAR else 0.0, 1.0 - exp(-10.0 * delta))


## One more line of the waterfall, from what is really being played.
func _add_row() -> void:
	var start := _row * COLUMNS
	for c: int in COLUMNS:
		_rows[start + c] = 6 + randi() % 22
	var clear := clearest()
	var now_level := 0.0
	var time := Time.get_ticks_msec() / 1000.0
	var marks: Array[Vector4] = []
	for i: int in SIGNALS.size():
		var much := facing(i) * (0.5 if i == HEART else 1.0)
		var length := _speakers[i].stream.get_length()
		var at := _speakers[i].get_playback_position() if _speakers[i].playing else fmod(time, length)
		var row := mini(int(at * ROWS_A_SECOND), ROWS - 1) * _sound_width + i * COLUMNS
		var peak := 0
		if much > 0.04 or i == clear:
			for c: int in COLUMNS:
				var value := _sound[row + c]
				peak = maxi(peak, value)
				if value > 8:
					_rows[start + c] = mini(_rows[start + c] + int(value * much), 255)
		if i == clear:
			now_level = peak / 255.0 * strength(i)
			_wave.set_shader_parameter(&"pitch", lerpf(1.5, 16.0, place_of(float(SIGNALS[i].hertz))))
			_wave.set_shader_parameter(&"rough_wave", float(SIGNALS[i].rough))
		if i != HEART:
			marks.append(Vector4(deg_to_rad(float(SIGNALS[i].bearing)), 0.45 + 0.35 * absf(sin(i * 2.7)), 0.55 if not logged.has(str(i)) else 0.3, 0.0))
	marks.append(Vector4.ZERO)
	_level = lerpf(_level, now_level, 0.6)
	_wave.set_shader_parameter(&"level", _level)
	_around.set_shader_parameter(&"marks", marks)
	var low := strength(HEART)
	_around.set_shader_parameter(&"under", low * (0.4 + 0.6 * now_level) if clear == HEART else 0.0)
	_picture.set_data(COLUMNS, ROWS, false, Image.FORMAT_L8, _rows)
	_texture.update(_picture)
	_fall.set_shader_parameter(&"newest", (_row + 0.5) / ROWS)
	_row = (_row + 1) % ROWS


func capture() -> Variant:
	return {"logged": logged.keys(), "bearing": bearing, "band": tuned, "volume": volume, "beats": beats}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	logged.clear()
	for id: String in saved.get("logged", []):
		logged[id] = true
	bearing = float(saved.get("bearing", bearing))
	tuned = float(saved.get("band", tuned))
	volume = float(saved.get("volume", volume))
	beats = int(saved.get("beats", beats))
	_show_dials()
	_write_page()
