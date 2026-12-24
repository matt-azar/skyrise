extends Prop
## A playback desk. Load a reel, turn the shuttle dial, and a night runs past.
##
## The picture cuts between the reel's cameras. Now and then something is there
## that wasn't. It never stays, however the dial is held.

const PLAY := 60.0 # Seconds of tape in a second.
const FASTEST := 1800.0
const SHOT := 240.0 # Seconds of tape between cuts.
const ODD_LONG := 150.0 # How much tape an oddity is on.
const ODD_SEEN := 1.3 # The longest it is really seen.
const EACH_CUT := 0.2 # Real seconds, so that the fastest shuttle doesn't choke.
const SHEET := Vector2(960, 600)
const GLASS := Vector3(0, 1.345, 0.092)
const DIAL := Vector3(0, 0.79, 0.27)
const ODDS := "res://art/textures/security/tapes_odds.png"
const KINDS := 6 # Pictures side by side in ODDS.
const HINT := "[A] [D]  Turn the dial     [Space]  %s     [W] [S]  %s"

## A reel that somebody left in the machine.
@export var preloaded := ""

## Seconds into the night, and how fast that changes.
var at := 0.0
var rate := 0.0
var tape: Dictionary = {}
## True while the picture has something in it that shouldn't be there.
var odd_showing := false

var _station: PropStation
var _playing := false
var _cameras: Array[int] = []
var _odds: Array[Dictionary] = []
var _spent: Dictionary[int, bool] = {}
var _seen_for := 0.0
var _stay := -1
var _shown := -2
var _since_cut := 0.0
var _burst := 0.0
var _roll := 0.0
var _view: SecurityView
var _noise := ShaderMaterial.new()
var _odd: TextureRect
var _clock: Label
var _name: Label
var _dial: Node3D
var _spools: Array[Node3D] = []
var _loaded: Node3D
var _door: Interactable
var _run: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _counter: Label3D
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(SecurityTapes.MACHINES)
	remember()
	_build()
	_door = handle("Load a tape", Vector3(0.5, 0.2, 0.22), Vector3(-0.72, 0.84, 0.28), _use_door)
	_door.name = "Door"
	_station = station("Watch the tape", "", Vector3(1.0, 0.95, 0.5), Vector3(0.05, 1.22, 0.02), Vector3(0, 1.42, 0.98), Vector3(0, 1.24, 0.0))
	_station.pressed.connect(_on_key)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_run = loop("loop_security_tapes_run", Vector3(-0.7, 1.2, 0), -10.0)
	_hiss = loop("loop_security_tapes_snow", GLASS, -20.0)
	set_process(false)
	if preloaded.is_empty():
		_show_reel()
	else: # They stopped it just before something.
		load_tape({"tape": preloaded, "erased": false, "label": ""})
		at = float(_odds[2].start) - 130.0 if not _odds.is_empty() else 0.0
		tape["at"] = at
		_show_reel()


func _build() -> void:
	_view = SecurityView.new()
	add_child(_view)
	_view.position = GLASS
	_view.hide()
	var paper := Control.new()
	paper.size = SHEET
	_view.picture.add_child(paper)
	_odd = TextureRect.new()
	_odd.texture = AtlasTexture.new()
	(_odd.texture as AtlasTexture).atlas = load(ODDS) as Texture2D
	_odd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_odd.hide()
	var snow := ColorRect.new()
	snow.size = SHEET
	_noise.shader = load("res://game/props/security/tapes/overlay.gdshader") as Shader
	snow.material = _noise
	_clock = Label.new()
	_clock.position = Vector2(40, 520)
	Lettering.apply(_clock, "terminal", 40, Color("f2f5ea"))
	_name = Label.new()
	_name.position = Vector2(40, 28)
	Lettering.apply(_name, "terminal", 34, Color("f2f5ea"))
	for label: Label in [_clock, _name]:
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 8)
	for piece: Control in [snow, _odd, _clock, _name]:
		paper.add_child(piece)
	_dial = pivot(DIAL)
	lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.125, 0.012), Vector2(0.11, 0.03), Vector2(0.05, 0.034), Vector2(0, 0.034)], Vector3.ZERO, "#8d968f r0.3 m0.8", _dial)
	cylinder(0.017, 0.006, Vector3(0, 0.035, -0.078), "#1b2422 r0.5", _dial)
	box(Vector3(0.006, 0.002, 0.03), Vector3(0, 0.032, -0.1), "#e0a040 r0.4 g0.6", _dial)
	for i: int in 2:
		var spool := pivot(Vector3(-0.76, 1.42 - i * 0.34, 0.03))
		_spools.append(spool)
	for i: int in 3:
		_lamps.append(ball(0.012, Vector3(0.64 + i * 0.05, 1.56, 0.022), "#3a2f1c r0.4"))
	box(Vector3(0.2, 0.07, 0.006), Vector3(0.76, 1.43, 0.021), "#0b0f0e r0.3")
	_counter = words("--:--", 0.05, Vector3(0.76, 1.43, 0.026), Color("ffb45a"), "terminal")
	words("PLAYBACK", 0.026, Vector3(-0.76, 1.625, 0.026), Color("d9d0b6"), "sign")
	words("SHUTTLE", 0.018, DIAL + Vector3(0, 0.0, 0.142), Color("d9d0b6"), "sign").rotation.x = -PI / 2.0
	for i: int in 3:
		words(["<<", "PLAY", ">>"][i], 0.02, Vector3(0.64 + i * 0.12, 1.33, 0.021), Color("8fa79a"), "sign")


# Loading


func tape_inside() -> String:
	return String(tape.get("tape", ""))


func _use_door(player: Player) -> void:
	var held := Hands.of(player).item
	if tape.is_empty():
		if SecurityTapes.id_of(held).is_empty():
			Captions.say(self, "Nothing is loaded. The tapes are on the shelves by the door.")
			return
		load_tape(SecurityTapes.state_of(held))
		Hands.of(player).discard()
		sound("security_tapes_load", _door.position, -4.0)
	elif held != null and SecurityTapes.id_of(held).is_empty():
		Captions.say(self, "Your hands are full.")
	else:
		var next := SecurityTapes.state_of(held)
		if held != null:
			Hands.of(player).discard()
		var out := SecurityTapes.held(self, tape_inside(), {"at": at, "erased": tape.erased, "label": tape.label})
		sound("security_tapes_eject", _door.position, -4.0)
		load_tape(next)
		Hands.of(player).take(out)


func load_tape(state: Dictionary) -> void:
	tape = state.duplicate()
	at = clampf(float(tape.get("at", 0.0)), 0.0, SecurityTapes.NIGHT)
	rate = 0.0
	_playing = false
	_stay = -1
	_shown = -2
	_spent.clear()
	_cameras = SecurityTapes.cameras(self, tape_inside())
	_odds.clear()
	if not _cameras.is_empty():
		_odds = _find_odds()
	_view.hide()
	_show_reel()


func is_snow() -> bool:
	return _cameras.is_empty() or bool(tape.get("erased", false))


## Clocks on the tapes of floors that don't exist run the other way.
func is_backward() -> bool:
	return not tape.is_empty() and _cameras.is_empty()


## The same reel always has the same things on it, at the same times.
func _find_odds() -> Array[Dictionary]:
	var dice := RandomNumberGenerator.new()
	dice.seed = tape_inside().hash()
	var made: Array[Dictionary] = []
	for i: int in 5:
		var start := (i + 0.15 + dice.randf() * 0.6) * SecurityTapes.NIGHT / 5.0
		made.append({"start": start, "kind": dice.randi() % KINDS, "camera": dice.randi() % _cameras.size(),
				"turn": dice.randf_range(-22.0, 22.0), "low": dice.randf_range(0.8, 0.98), "size": dice.randf_range(0.42, 0.62)})
	return made


func odds() -> Array[Dictionary]:
	return _odds


func _show_reel() -> void:
	for spool: Node3D in _spools:
		for old: Node in spool.get_children():
			old.queue_free()
	_door.prompt = "Load a tape" if tape.is_empty() else "Take the tape out"
	_counter.text = "--:--" if tape.is_empty() else _time().left(5)
	if tape.is_empty():
		return
	for i: int in 2:
		var full := at / SecurityTapes.NIGHT
		var wide := 0.05 + 0.075 * sqrt(full if i == 1 else 1.0 - full)
		cylinder(0.145, 0.006, Vector3.ZERO, "#8d968f r0.3 m0.7", _spools[i]).rotation.x = PI / 2.0
		cylinder(wide, 0.02, Vector3(0, 0, 0.008), "#3a2a20 r0.4", _spools[i]).rotation.x = PI / 2.0
		cylinder(0.04, 0.026, Vector3(0, 0, 0.008), "#d9d0b6 r0.4", _spools[i]).rotation.x = PI / 2.0
		for arm: int in 3:
			var spoke := box(Vector3(0.016, 0.12, 0.004), Vector3.ZERO, "#8d968f r0.3 m0.7", _spools[i])
			spoke.transform = Transform3D(Basis(Vector3.BACK, TAU * arm / 3.0), Vector3(0, 0, 0.022)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))


# Watching


func _begin() -> void:
	_burst = 0.6
	_shown = -2
	_playing = not tape.is_empty()
	_view.show()
	set_process(true)
	_tell()
	if tape.is_empty():
		_view.hide()
	elif not _run.playing:
		_run.play()


func _end() -> void:
	set_process(false)
	_playing = false
	rate = 0.0
	_run.stop()
	_hiss.stop()
	_view.rest() # The last picture stays on the glass.
	if odd_showing:
		_view.hide()
		odd_showing = false
	for bulb: MeshInstance3D in _lamps:
		bulb.mesh.surface_set_material(0, Blocks.material("#3a2f1c r0.4"))
	if not tape.is_empty():
		tape["at"] = at
	_show_reel()


func _tell() -> void:
	if tape.is_empty():
		_station.say_hint("Nothing is loaded. The tapes are on the shelves by the door.")
		return
	var which := "One camera at a time"
	if _cameras.is_empty():
		which = "No cameras"
	elif _stay >= 0:
		which = String(SecurityNet.of(self).cameras[_cameras[_stay]].name)
	_station.say_hint(HINT % ["Stop" if _playing else "Play", which])


func _on_key(event: InputEvent) -> void:
	if tape.is_empty():
		return
	if event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
		_playing = not _playing
		sound("click", DIAL, -10.0)
		_tell()
	var step := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
	if step != 0 and not _cameras.is_empty():
		_stay = wrapi(_stay + step, -1, _cameras.size())
		_shown = -2
		sound("click", DIAL, -14.0, 1.2)
		_tell()


func _process(delta: float) -> void:
	if tape.is_empty():
		return
	var turn := _station.stick().x
	var wanted := turn * absf(turn) * FASTEST if turn != 0.0 else (PLAY if _playing else 0.0)
	rate = lerpf(rate, wanted, 1.0 - exp((-2.2 if absf(wanted) > absf(rate) else -7.0) * delta))
	advance(delta)
	_dial.rotation.y = lerp_angle(_dial.rotation.y, -clampf(rate / FASTEST, -1.0, 1.0) * 2.3, 1.0 - exp(-14.0 * delta))
	for i: int in 2:
		_spools[i].rotation.z -= clampf(rate / 90.0, -14.0, 14.0) * delta
	var loud := clampf(absf(rate) / FASTEST, 0.0, 1.0)
	_run.pitch_scale = 0.6 + loud * 1.7
	_run.volume_db = -40.0 if absf(rate) < 4.0 else lerpf(-16.0, -4.0, loud)
	for i: int in 3:
		var lit := [rate < -90.0, absf(rate) <= 90.0 and absf(rate) > 20.0, rate > 90.0][i] as bool
		_lamps[i].mesh.surface_set_material(0, Blocks.material("#ffb45a g3" if lit else "#3a2f1c r0.4"))


## Runs the tape for a moment, at `rate`.
func advance(delta: float) -> void:
	at = clampf(at + rate * delta, 0.0, SecurityTapes.NIGHT)
	if at <= 0.0 or at >= SecurityTapes.NIGHT:
		rate = 0.0
	_since_cut += delta
	_burst = maxf(_burst - delta * 2.0, 0.0)
	_roll = fposmod(_roll + (0.05 + rate / FASTEST * 1.4) * delta, 1.0)
	_cut()
	_drift()
	_watch_oddity(delta)
	var rough := clampf(absf(rate) / FASTEST * 0.8 + _burst, 0.0, 1.0)
	_noise.set_shader_parameter(&"rough", rough + 0.03)
	_noise.set_shader_parameter(&"roll", _roll)
	_noise.set_shader_parameter(&"snow", 1.0 if is_snow() else clampf(_burst * 1.5 - 0.5, 0.0, 1.0))
	if is_snow() != _hiss.playing:
		if is_snow():
			_hiss.play()
		else:
			_hiss.stop()
	_clock.text = "%s   %s" % ["2-30-74" if is_backward() else "LAST NIGHT", _time()]
	_counter.text = _time().left(5)


## Which camera is on at this moment of the tape.
func _camera_now() -> int:
	if _cameras.is_empty():
		return -1
	if _stay >= 0:
		return _stay
	var here := _odd_at()
	if here >= 0:
		return int(_odds[here].camera)
	var shot := int(at / SHOT)
	return absi(hash([tape_inside(), shot])) % _cameras.size()


func _cut() -> void:
	var now := _camera_now()
	if now == _shown or (_since_cut < EACH_CUT and _shown > -2):
		return
	_shown = now
	_since_cut = 0.0
	var about := SecurityTapes.about(self, tape_inside())
	var title := String(tape.get("label", ""))
	if title.is_empty():
		title = String(about.number)
	if now < 0 or is_snow():
		_view.picture.rest()
		(_view.picture.get_viewport() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_name.text = title + "   NO SIGNAL" if now < 0 else title + "   ERASED"
		return
	var camera := SecurityNet.of(self).cameras[_cameras[now]]
	_view.show_camera(_cameras[now])
	_view.picture.magnify(1.12)
	_name.text = "%s   CAM %02d   %s" % [title, now + 1, String(camera.name).to_upper()]
	if not _view.picture.has_signal_now():
		_burst = 1.0


func _drift() -> void:
	if _shown < 0 or is_snow():
		return
	var turned: Array = _view.picture.snapshot().turn
	var aim := Vector2(sin(at / 190.0 + _shown) * 17.0, sin(at / 310.0) * 5.0)
	var step := aim - Vector2(turned[0], turned[1])
	_view.look(step * SecurityPicture.WIDEST / _view.picture.zoom)


# What shouldn't be there


func _odd_at() -> int:
	for i: int in _odds.size():
		if at >= float(_odds[i].start) and at < float(_odds[i].start) + ODD_LONG:
			return i
	return -1


func _watch_oddity(delta: float) -> void:
	var which := _odd_at()
	if which < 0: # Out of its stretch of tape, so it may come again.
		_spent.clear()
		_seen_for = 0.0
	var on := which >= 0 and not _spent.has(which) and _shown == int(_odds[which].camera)
	if on:
		_seen_for += delta
		if _seen_for > ODD_SEEN:
			_spent[which] = true
			_burst = 0.9
			on = false
	if on:
		_draw_odd(_odds[which])
	odd_showing = on
	_odd.visible = on


func _draw_odd(odd: Dictionary) -> void:
	var snap := _view.picture.snapshot()
	var turned: Array = snap.turn
	var across := (float(odd.turn) - float(turned[0])) / (float(snap.zoom) * 1.6)
	var down := -float(turned[1]) / float(snap.zoom)
	var big := SHEET.y * float(odd.size)
	(_odd.texture as AtlasTexture).region = Rect2(int(odd.kind) * 256, 0, 256, 256)
	_odd.size = Vector2(big, big)
	_odd.position = Vector2(SHEET.x * (0.5 + across) - big / 2.0, SHEET.y * (float(odd.low) + down) - big)
	_odd.modulate.a = 0.4 if is_snow() else 0.92 # The eraser never quite gets it.


func _time() -> String:
	var night := SecurityTapes.NIGHT - at if is_backward() else at
	var now := int(night) + 22 * 3600
	return "%02d:%02d:%02d" % [now / 3600 % 24, now / 60 % 60, now % 60]


## The clock in the picture, for tests.
func clock() -> String:
	return _time()


func capture() -> Dictionary:
	if not tape.is_empty():
		tape["at"] = at
	return {"tape": tape.duplicate()}


func restore(state: Dictionary) -> void:
	load_tape(state.get("tape", {}))
