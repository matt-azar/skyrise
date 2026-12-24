class_name LullCameraEnlarger
extends Prop
## The wet bench: an enlarger, three trays, tongs and a timer. Light a sheet of paper
## through a negative, then watch the picture come up. How long it had the light and how
## long it lay in the developer both show in the print.
##
## The still parts are the prop's boxes. The front is +Z.

enum Step { CHOOSE, DEVELOP, STOP, FIX }

const GROUP := &"lull_camera_enlarger"
const TOP := 0.9
const EASEL := Vector3(-1.12, TOP + 0.022, 0.04)
const TRAYS: Array[Vector3] = [Vector3(-0.32, TOP + 0.022, 0.05), Vector3(0.24, TOP + 0.022, 0.05), Vector3(0.8, TOP + 0.022, 0.05)]
const LIQUIDS: Array[String] = ["#c8a878 r0.03 a0.16", "#d8c860 r0.03 a0.16", "#d8e0e4 r0.03 a0.16"]
const RIGHT_LIGHT := 3.0 ## Seconds.
const BATH := 13.0 ## Seconds until a print is right.
const FIXED := 3.0
const HEAD := Vector3(-1.12, 1.55, 0.04)

var step := Step.CHOOSE
var which := 0
var light := 0.0
var bath := 0.0
var fixing := 0.0
var fog := 0.0
var plate: Dictionary = {}

var _album: LullCameraAlbum
var _lights: LullCameraLights
var _station: PropStation
var _thrown: ShaderMaterial
var _throw: MeshInstance3D
var _blank: MeshInstance3D
var _look: ShaderMaterial
var _paper: Node3D
var _tongs: Node3D
var _pans: Array[Node3D] = []
var _beam: OmniLight3D
var _hand: Node3D
var _busy := false
var _tick := 0.0
var _slosh := 0.0
var _said := 0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_blank = part(Blocks.box_mesh(Vector3(LullCameraPhoto.WHOLE.x, 0.001, LullCameraPhoto.WHOLE.y), "#e9e4d6 r0.6"), EASEL)
	_thrown = LullCameraPhoto.paper()
	_thrown.set_shader_parameter(&"negative", 1.0)
	_thrown.set_shader_parameter(&"border", Vector2(0.03, 0.035))
	_throw = _lying(_thrown, EASEL + Vector3(0, 0.0012, 0))
	_beam = lamp(HEAD + Vector3(0, -0.25, 0), Color("fff0d4"), 0.0, 1.5)
	for i: int in 3:
		var pan := pivot(TRAYS[i])
		_pan(pan, ["#b23a2a r0.35", "#e6dabd r0.35", "#e9ece8 r0.35"][i], LIQUIDS[i])
		_pans.append(pan)
	_paper = pivot(TRAYS[0])
	_look = LullCameraPhoto.paper()
	_look.set_shader_parameter(&"rough_edge", 1.0)
	_look.set_shader_parameter(&"border", Vector2(0.082, 0.098))
	_look.set_shader_parameter(&"wet", 1.0)
	_look.set_shader_parameter(&"glow", 0.05)
	_lying(_look, Vector3.ZERO, _paper)
	_paper.hide()
	_tongs = pivot(TRAYS[0] + Vector3(0.12, 0.05, 0.24))
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0.02, 0.1), Vector3(side * 0.012, 0.014, 0.02), Vector3(side * 0.006, 0.0, -0.09)], 0.003, "#c9a46a r0.6", _tongs)
		box(Vector3(0.012, 0.01, 0.02), Vector3(side * 0.006, 0.0, -0.095), "#8a2a20 r0.7", _tongs)
	_rest_tongs(0)
	# The timer on the wall, with luminous paint on its hand.
	var clock := pivot(Vector3(-0.42, 1.58, -0.29))
	lathe([Vector2(0, 0), Vector2(0.125, 0), Vector2(0.13, 0.01), Vector2(0.13, 0.05), Vector2(0.12, 0.058), Vector2(0.112, 0.05), Vector2(0, 0.05)], Vector3(0, 0, -0.03), "#1b1a1d r0.35", clock).rotation.x = PI / 2.0
	for i: int in 30:
		var a := TAU * i / 30.0
		box(Vector3(0.0025, 0.012 if i % 5 == 0 else 0.006, 0.001), Vector3(sin(a) * 0.1, cos(a) * 0.1, 0.021), "#9fe0a0 g0.5", clock).rotation.z = -a
		if i % 5 == 0:
			words(str(i if i > 0 else 30), 0.022, Vector3(sin(a) * 0.08, cos(a) * 0.08, 0.022), Color("#9fe0a0"), "typed", clock)
	_hand = pivot(Vector3(0, 0, 0.024), clock)
	box(Vector3(0.004, 0.09, 0.001), Vector3(0, 0.035, 0), "#b8f0b0 g0.8", _hand)
	_station = station("Make a print", "", Vector3(2.7, 0.5, 0.6), Vector3(-0.05, TOP + 0.26, 0.0), Vector3(-1.0, 1.72, 0.66), EASEL)
	_station.pressed.connect(_on_key)
	_station.began.connect(_sit_down)
	_station.finished.connect(func() -> void: _beam.light_energy = 0.0)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_album = LullCameraAlbum.of(self)
			_lights = LullCameraLights.of(self)
			if _album != null:
				_album.changed.connect(_show)
			_show())


func _pan(home: Node3D, enamel: String, liquid: String) -> void:
	rounded(Vector3(0.44, 0.01, 0.34), 0.004, Vector3(0, -0.012, 0), enamel, home)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.012, 0.055, 0.352), 0.004, Vector3(side * 0.222, 0.01, 0), enamel, home).rotation.z = -side * 0.16
		rounded(Vector3(0.452, 0.055, 0.012), 0.004, Vector3(0, 0.01, side * 0.172), enamel, home).rotation.x = side * 0.16
	tube([Vector3(-0.232, 0.038, -0.18), Vector3(0.232, 0.038, -0.18), Vector3(0.232, 0.038, 0.18), Vector3(-0.232, 0.038, 0.18), Vector3(-0.232, 0.038, -0.18)], 0.004, "#1d2238 r0.35", home)
	LullCameraKit.merge(home)
	box(Vector3(0.436, 0.001, 0.336), Vector3(0, 0.017, 0), liquid, home)


func _lying(look: ShaderMaterial, at: Vector3, home: Node3D = self) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = LullCameraPhoto.WHOLE
	quad.material = look
	var node := part(quad, at, home)
	node.rotation.x = -PI / 2.0
	return node


func capture() -> Variant:
	return {"step": step, "light": light, "bath": bath, "fixing": fixing, "fog": fog, "plate": plate, "which": which}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	step = int(saved.get("step", 0)) as Step
	light = float(saved.get("light", 0.0))
	bath = float(saved.get("bath", 0.0))
	fixing = float(saved.get("fixing", 0.0))
	fog = float(saved.get("fog", 0.0))
	plate = saved.get("plate", {})
	which = int(saved.get("which", 0))
	if plate.is_empty():
		step = Step.CHOOSE
	if step > Step.CHOOSE:
		_paper.position = TRAYS[step - 1]
	_show()


## White light on paper that isn't fixed. True if there was any.
func spoil() -> bool:
	if step in [Step.DEVELOP, Step.STOP] or (step == Step.CHOOSE and light > 0.0) or (step == Step.FIX and fixing < 1.0):
		fog = 1.0
		_show()
		return true
	return false


## How the print will look if it is taken out now.
func result() -> Dictionary:
	var strength := clampf(light / RIGHT_LIGHT, 0.05, 8.0)
	return {"dark": clampf(log(strength) / log(2.0) + maxf(bath - 1.1, 0.0) * 1.9, -3.0, 3.5), "pale": 1.0 - smoothstep(0.1, 1.0, bath * clampf(strength, 0.4, 1.5)),
			"stain": 1.0 - clampf(fixing / FIXED, 0.0, 1.0), "fog": fog * smoothstep(0.0, 0.5, bath)}


func _sit_down() -> void:
	if _album == null:
		return
	if step == Step.CHOOSE:
		if _album.negatives.is_empty():
			var station_ := _station
			(func() -> void: station_.leave()).call_deferred()
			Captions.say(self, "Develop a plate in the tank first.")
			return
		if _lights != null and not _lights.is_dark():
			Captions.say(self, "Turn off the white light first.")
		which = clampi(which, 0, _album.negatives.size() - 1)
	_said = 0
	_look_at_step(0.0)
	_show()


func _on_key(event: InputEvent) -> void:
	if _busy or _album == null:
		return
	if step == Step.CHOOSE:
		if light > 0.0 or _album.negatives.is_empty():
			return
		var way := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
		if way != 0:
			which = posmod(which + way, _album.negatives.size())
			sound("jazz_camera_slide", HEAD, -16.0, 1.3)
			_show()
	elif event.is_action_pressed(&"right"):
		next_tray()


## Lets light through for some seconds.
func expose(seconds: float) -> void:
	light += seconds


func to_tray() -> void:
	plate = _album.negatives[which]
	step = Step.DEVELOP
	bath = 0.0
	fixing = 0.0
	_said = 0
	_beam.light_energy = 0.0
	sound("switch", HEAD, -14.0)
	_paper.position = EASEL
	_show()
	_look_at_step(0.9)
	await _carry(TRAYS[0], 0.9)
	Captions.say(self, "The paper is in the developer.", 2.0)


func next_tray() -> void:
	if _busy or step == Step.CHOOSE:
		return
	if step == Step.DEVELOP and bath < 0.12:
		Captions.say(self, "The picture has not come up yet.")
		return
	if step == Step.FIX:
		_finish()
		return
	step = (step + 1) as Step
	_show()
	_look_at_step(0.6)
	await _carry(TRAYS[step - 1], 0.6)
	Captions.say(self, "The stop bath keeps it from getting darker." if step == Step.STOP else "Leave it in the fixer for a few seconds.", 2.5)


func _finish() -> void:
	var look := result()
	var by := _station.player
	var made := _album.add_print(plate, look)
	step = Step.CHOOSE
	light = 0.0
	fog = 0.0
	plate = {}
	sound("hotel_slosh", TRAYS[2], -12.0, 1.3)
	_station.leave()
	_show()
	fact("jazz_camera_print")
	_album.give(by, made)
	Captions.say(self, _verdict(look), 4.0)


func _verdict(look: Dictionary) -> String:
	if float(look.fog) > 0.5:
		return "The light turned this print black."
	if float(look.stain) > 0.5:
		return "It left the fixer too soon, so it is turning brown."
	if float(look.pale) > 0.35 or float(look.dark) < -0.9:
		return "This print is too pale. It needs more light or more time."
	if float(look.dark) > 0.9:
		return "This print is too dark. Use less light or less time."
	return "This is a good print. Hang it on the line to dry."


func _process(delta: float) -> void:
	if step == Step.CHOOSE:
		if not _station.in_use() or _album == null or _album.negatives.is_empty():
			return
		var may := _lights == null or _lights.is_dark()
		if _station.is_held() and may and not _busy:
			light += delta
			_beam.light_energy = 1.3
			_thrown.set_shader_parameter(&"beam", Color(1.0, 0.95, 0.85))
			_clock(light)
			_ticking(delta, 1.0)
		elif light > 0.1 and not _busy:
			to_tray()
		return
	# The paper lies in its tray whether anybody watches or not, but only darkens while they do.
	if not _station.in_use() or _busy:
		return
	var rocks := _station.is_held()
	var sway := sin(Time.get_ticks_msec() * 0.0045) * (0.045 if rocks else 0.0)
	var pan := _pans[step - 1]
	pan.rotation.z = lerpf(pan.rotation.z, sway, 8.0 * delta)
	_paper.rotation.z = pan.rotation.z
	if rocks:
		_slosh -= delta
		if _slosh <= 0.0:
			_slosh = 1.4
			sound("hotel_slosh", TRAYS[step - 1], -16.0, randf_range(0.9, 1.1))
	match step:
		Step.DEVELOP:
			bath += delta / BATH * (1.35 if rocks else 1.0)
			_clock(bath * BATH)
			_ticking(delta, 1.0)
			if _said == 0 and bath > 0.3:
				_said = 1
				Captions.say(self, "The picture is coming up." if fog < 0.5 else "The whole sheet is turning black.")
			elif _said == 1 and bath > 0.97:
				_said = 2
				Captions.say(self, "The print is ready for the next tray.")
			elif _said == 2 and bath > 1.45:
				_said = 3
				Captions.say(self, "The print is getting too dark.")
		Step.FIX:
			fixing += delta
			_clock(fixing)
			if _said < 9 and fixing > FIXED:
				_said = 9
				Captions.say(self, "The print is fixed. You can take it out.")
	_tone()


func _ticking(delta: float, every: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = every
		sound("museum_tick", Vector3(-0.42, 1.58, -0.25), -14.0)


func _clock(seconds: float) -> void:
	_hand.rotation.z = -TAU * seconds / 30.0


func _tone() -> void:
	var look := result()
	look["stain"] = 0.0
	for key: String in look:
		_look.set_shader_parameter(key, look[key])


## Lifts the paper with the tongs and lays it somewhere else.
func _carry(to: Vector3, seconds: float) -> void:
	_busy = true
	var from := _paper.position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var up := sin(t * PI) * 0.16
		_paper.position = from.lerp(to, t) + Vector3.UP * up
		_paper.rotation.x = sin(t * PI) * 0.35
		_tongs.position = _paper.position + Vector3(0.09, 0.012, 0.2)
		_tongs.rotation = Vector3(0.25, 0.1, 0), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tween.finished
	sound("hotel_slosh", to, -12.0, 1.15)
	_rest_tongs(clampi(step - 1, 0, 2))
	_busy = false


func _rest_tongs(tray: int) -> void:
	_tongs.position = TRAYS[tray] + Vector3(0.14, 0.036, 0.23)
	_tongs.rotation = Vector3(0.12, 0.5, 0)


func _look_at_step(seconds: float) -> void:
	var eye := Vector3(-1.02, 1.5, 0.52)
	var focus := EASEL + Vector3(0.06, 0.05, 0)
	if step > Step.CHOOSE:
		focus = TRAYS[step - 1]
		eye = focus + Vector3(0.0, 0.62, 0.34)
	var to := global_transform * Transform3D(Basis.looking_at(focus - eye), eye)
	if seconds <= 0.0:
		_station.aim(to)
		return
	var from := _station.view.global_transform
	create_tween().tween_method(func(t: float) -> void: _station.aim(from.interpolate_with(to, t)), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	if _album == null:
		return
	var has_one := step == Step.CHOOSE and not _album.negatives.is_empty()
	_throw.visible = has_one
	_blank.visible = has_one
	if has_one:
		which = clampi(which, 0, _album.negatives.size() - 1)
		LullCameraPhoto.put_on(_thrown, _album, _album.negatives[which])
		_thrown.set_shader_parameter(&"beam", Color(0.42, 0.05, 0.03))
		_thrown.set_shader_parameter(&"glow", 0.9)
	_paper.visible = step > Step.CHOOSE
	if step > Step.CHOOSE:
		LullCameraPhoto.put_on(_look, _album, plate)
		_tone()
	_station.prompt = "Make a print" if step == Step.CHOOSE else "Go back to the tray"
	match step:
		Step.CHOOSE:
			_station.say_hint("[A] [D]  Negative %d of %d, %s      [Space]  Hold for light, about 3 seconds" % [which + 1, _album.negatives.size(), String(_album.negatives[which].place).to_lower()] if has_one else "")
			_clock(0.0)
		Step.FIX:
			_station.say_hint("[D]  Lift it out")
		_:
			_station.say_hint("[Space]  Rock the tray      [D]  Next tray")
