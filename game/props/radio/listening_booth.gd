extends Prop
## The hi-fi in the listening corner. Any record can be played here without going
## on the air. Through the headphones it can be turned by hand, either way.

const PLATTER := Vector3(-0.33, 0.807, 0.0)
const ARM := Vector3(-0.115, 0.819, -0.12)
const REST := 0.0
const LEAD_IN := -0.42
const RUN_OUT := -0.83
const LOUD: Array[float] = [-26.0, -14.0, -7.0, -1.0]
const BACK_SECONDS := 1.6

var slug := ""
var speed := 33
var volume := 2
var needle := false

var _disc: Node3D
var _cover: Node3D
var _turn := 0.0
var _rate := 0.0
var _at := 0.0
var _length := 0.0
var _arm: Node3D
var _speed_knob: Node3D
var _volume_knob: Node3D
var _pilot: MeshInstance3D
var _music: AudioStreamPlayer3D
var _noise: AudioStreamPlayer3D
var _reverse: LibraryReverse
var _voice: Voice
var _put: Interactable
var _drop: Interactable
var _station: PropStation
var _back_for := 0.0
var _told := false
var _alone := 0.0
var _greeted := false
var _air_was := 0.0
var _hum := false


func _ready() -> void:
	remember()
	_build()
	_music = _speaker(AudioStreamPlayer3D.new())
	_music.finished.connect(_ended)
	_noise = loop("loop_radio_runout", PLATTER, -26.0, 5.0)
	_reverse = _speaker(LibraryReverse.new()) as LibraryReverse
	_voice = Voice.add_to(self, PLATTER)
	_put = handle("", Vector3(0.34, 0.1, 0.32), PLATTER + Vector3(-0.02, 0.04, 0), _on_put)
	_put.name = "Platter"
	_drop = handle("", Vector3(0.07, 0.12, 0.34), ARM + Vector3(0.03, 0.03, 0.08), func(_player: Player) -> void: set_needle(not needle))
	_drop.name = "Arm"
	handle("Change the speed", Vector3(0.09, 0.09, 0.05), Vector3(0.12, 0.61, 0.24), func(_player: Player) -> void: set_speed(78 if speed == 33 else 33)).name = "Speed"
	handle("Turn the volume", Vector3(0.09, 0.09, 0.05), Vector3(0.38, 0.61, 0.24), func(_player: Player) -> void:
		set_volume((volume + 1) % LOUD.size())
		Captions.say(self, ["Barely.", "Low.", "Comfortable.", "Loud, for a library."][volume], 1.2)).name = "Volume"
	_station = station("Put on the headphones", "", Vector3(0.28, 0.12, 0.26), Vector3(0.42, 0.82, 0.08), Vector3(-0.2, 1.36, 0.5), PLATTER + Vector3(0.06, 0, 0.02))
	_station.field_of_view = 55.0
	_station.began.connect(_listen)
	_station.finished.connect(_stop_listening)
	_station.pressed.connect(_on_pressed)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"slug": slug, "speed": speed, "volume": volume}


func restore(state: Variant) -> void:
	set_speed(int(state.speed), true)
	set_volume(int(state.volume))
	if not RadioRecord.find(state.slug).is_empty() and not RadioRecord.is_out(self, state.slug):
		_load(state.slug)


func _build() -> void:
	var platter := pivot(PLATTER)
	platter.name = "Platter3D"
	_disc = platter
	_arm = pivot(ARM)
	cylinder(0.024, 0.03, Vector3(0, -0.012, 0), "#1c1a18 r0.4", _arm)
	tube([Vector3(0, 0.016, -0.045), Vector3(0, 0.016, 0.06), Vector3(0, 0.012, 0.15), Vector3(-0.012, 0.004, 0.19)], 0.0035, "chrome", _arm)
	cylinder(0.012, 0.026, Vector3(0, 0.016, -0.055), "#8a8478 r0.3 m0.8", _arm).rotation.x = PI / 2.0
	rounded(Vector3(0.016, 0.01, 0.034), 0.003, Vector3(-0.016, 0.0, 0.2), "#1c1a18 r0.4", _arm)
	box(Vector3(0.002, 0.002, 0.018), Vector3(-0.004, 0.005, 0.21), "chrome", _arm)
	for x: float in [0.12, 0.38]:
		var knob := pivot(Vector3(x, 0.61, 0.226))
		cylinder(0.027, 0.022, Vector3(0, 0, 0.008), "#c9b48a r0.3 m0.7", knob).rotation.x = PI / 2.0
		box(Vector3(0.004, 0.018, 0.004), Vector3(0, 0.014, 0.0195), "#1c1a18 r0.4", knob)
		if x < 0.2:
			_speed_knob = knob
		else:
			_volume_knob = knob
	words("33      78", 0.016, Vector3(0.12, 0.654, 0.2205), Color("e8dcc0"), "sign")
	words("SPEED", 0.012, Vector3(0.12, 0.567, 0.2205), Color("b9a988"), "sign_light")
	words("VOLUME", 0.012, Vector3(0.38, 0.567, 0.2205), Color("b9a988"), "sign_light")
	words("MERIDIAN", 0.02, Vector3(0.25, 0.61, 0.2205), Color("d9a441"), "deco")
	_pilot = ball(0.006, Vector3(0.52, 0.61, 0.222), "#3a1a10 r0.4")


func _speaker(made: AudioStreamPlayer3D) -> AudioStreamPlayer3D:
	Sounds.set_up()
	made.bus = Sounds.ROOM_BUS
	made.unit_size = 3.0
	made.max_distance = 12.0
	made.position = Vector3(0, 0.7, 0.3)
	add_child(made)
	return made


# The record


func _on_put(player: Player) -> void:
	var hands := Hands.of(player)
	var carried := RadioRecord.slug_of(hands.item)
	var here := slug
	if carried.is_empty() and here.is_empty():
		Captions.say(self, "The platter is empty. The playing copies are in the bins.")
		return
	_unload()
	if not carried.is_empty():
		hands.discard()
		_load(carried)
		sound("radio_lib_sleeve", PLATTER, -8.0)
		_start_soon()
	if not here.is_empty():
		hands.take(RadioRecord.held(here))
		sound("radio_lib_sleeve", PLATTER, -8.0)


func _start_soon() -> void:
	var wanted := slug
	await get_tree().create_timer(0.7, false).timeout
	if slug == wanted and not needle:
		set_needle(true)


func _load(new_slug: String) -> void:
	slug = new_slug
	_disc.add_child(RadioRecord.disc(slug))
	_cover = RadioRecord.sleeve(slug)
	add_child(_cover)
	_cover.position = Vector3(0.36, 0.777, -0.13)
	_cover.rotation = Vector3(-0.2, -0.12, 0)
	Blocks.light_from_probes(self)
	_music.stream = RadioRecord.music(slug)
	_length = _music.stream.get_length() if _music.stream != null else 90.0
	_at = 0.0
	_told = false
	_show()


func _unload() -> void:
	set_needle(false)
	slug = ""
	for old: Node in _disc.get_children():
		_disc.remove_child(old)
		old.queue_free()
	if _cover != null:
		_cover.queue_free()
		_cover = null
	_show()


func set_needle(down: bool) -> void:
	if down and slug.is_empty():
		Captions.say(self, "There is nothing under the needle.")
		return
	if down == needle:
		return
	needle = down
	if down:
		if _at > _length - 1.0:
			_at = 0.0
		sound("radio_deck_drop", PLATTER, -8.0)
		_noise.play()
		_play_from(_at)
		fact("radio.listened")
		if _music.stream == null:
			Captions.say(self, "Only the groove. Nobody pressed any music into it.")
	else:
		if _music.playing:
			_at = _music.get_playback_position()
		_music.stop()
		_noise.stop()
		_reverse.finish()
		sound("radio_deck_lift", PLATTER, -10.0)
	set_process(true)
	_show()


func _play_from(seconds: float) -> void:
	_at = clampf(seconds, 0.0, _length)
	if _music.stream != null:
		_music.play(_at)


## Starting a recording again somewhere else also says it finished, so this only
## counts near the end.
func _ended() -> void:
	if needle and not _hum and _at >= _length - 1.5:
		_at = 0.0
		set_needle(false)


func set_speed(now: int, silent := false) -> void:
	speed = now
	if not silent:
		sound("click", _speed_knob.position, -10.0)
	_show()


func set_volume(now: int) -> void:
	volume = now
	sound("click", _volume_knob.position, -16.0, 1.3)
	_show()


## How fast the platter is set, against how fast this record wants to go.
func _pitch() -> float:
	var wants := float(RadioRecord.find(slug).get("speed", 33))
	return speed / wants


func _show() -> void:
	if not is_node_ready() and _put == null:
		return
	_put.prompt = "Put the record on" if slug.is_empty() else "Take the record"
	_drop.prompt = "Lift the needle" if needle else "Lower the needle"
	_speed_knob.rotation.z = 0.7 if speed == 33 else -0.7
	_volume_knob.rotation.z = 1.9 - volume * 1.25
	_pilot.mesh.surface_set_material(0, Blocks.material("#ffb04a g3" if needle else "#3a1a10 r0.4"))
	_music.volume_db = LOUD[volume] + (3.0 if _station != null and _station.in_use() else 0.0)
	_reverse.volume_db = _music.volume_db
	_music.pitch_scale = _pitch() if not slug.is_empty() else 1.0
	if _station != null:
		_tell()


# The headphones


func _listen() -> void:
	# They shut out the rest of the floor.
	var air := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	if air >= 0:
		_air_was = AudioServer.get_bus_volume_db(air)
		AudioServer.set_bus_volume_db(air, _air_was - 34.0)
	_alone = 0.0
	_show()
	set_process(true)


func _stop_listening() -> void:
	var air := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	if air >= 0:
		AudioServer.set_bus_volume_db(air, _air_was)
	_hands_off()
	_show()


func _exit_tree() -> void:
	if _station != null and _station.in_use():
		_station.leave()


func _tell() -> void:
	if slug.is_empty():
		_station.say_hint("The platter is empty")
	else:
		_station.say_hint("[Space]  %s needle     %s[W] [S]  Volume" % ["Lift the" if needle else "Lower the",
				"[A] [D]  Turn it by hand     " if needle else ""])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held() and not slug.is_empty():
		set_needle(not needle)
	elif event.is_action_pressed(&"forward"):
		set_volume(mini(volume + 1, LOUD.size() - 1))
	elif event.is_action_pressed(&"back"):
		set_volume(maxi(volume - 1, 0))


## Someone let go of the record, and the motor has it again.
func _hands_off() -> void:
	if not _hum:
		return
	_hum = false
	_back_for = 0.0
	_reverse.finish()
	if needle and not _voice.is_speaking():
		_play_from(_at)


func _process(delta: float) -> void:
	var push := _station.stick().x if needle else 0.0
	var goal := _pitch() if needle else 0.0
	if push < -0.3:
		if not _hum:
			_hum = true
			_at = _music.get_playback_position() if _music.playing else _at
			_music.stop()
			_reverse.begin(_music.stream, _at)
		goal = -1.0
		_reverse.turn_back(delta, 1.0)
		_at = _reverse.at
		_back_for += delta
		if _back_for > BACK_SECONDS and not _told and RadioRecord.find(slug).has("backward"):
			_told = true
			_voice.speak(RadioRecord.find(slug).backward)
			fact("radio.backward")
	else:
		_hands_off()
		if push > 0.3:
			goal = 2.6 * _pitch()
		if _music.playing:
			_music.pitch_scale = maxf(lerpf(_music.pitch_scale, goal, 1.0 - exp(-8.0 * delta)), 0.05)
			_at = _music.get_playback_position()
		elif needle and _music.stream == null:
			_at += delta * goal
			if _at >= _length:
				_ended()
		elif needle and not _voice.is_speaking():
			if _at >= _length - 1.5:
				_ended()
			else:
				_play_from(_at)
	_rate = lerpf(_rate, goal, 1.0 - exp(-5.0 * delta))
	_turn = wrapf(_turn - _rate * TAU * float(RadioRecord.find(slug).get("speed", 33)) / 60.0 * delta, -PI, PI)
	_disc.rotation.y = _turn
	var over := lerpf(LEAD_IN, RUN_OUT, clampf(_at / _length, 0.0, 1.0)) if needle else REST
	_arm.rotation.y = lerpf(_arm.rotation.y, over, 1.0 - exp(-7.0 * delta))
	_arm.rotation.x = lerpf(_arm.rotation.x, 0.0 if needle and absf(_arm.rotation.y - over) < 0.03 else -0.07, 1.0 - exp(-10.0 * delta))
	if slug.is_empty() and _station.in_use() and not _greeted:
		_alone += delta
		if _alone > 6.0:
			_greeted = true
			_voice.speak("radio_library/headphones")
	if not needle and not _station.in_use() and absf(_rate) < 0.01 and absf(_arm.rotation.y - over) < 0.002:
		set_process(false)
