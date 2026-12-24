class_name DramaStage
extends Prop
## The music stand at the middle of the drama studio. The player performs the
## sound effects of a play, live, for actors who are only voices.

enum Mode {MENU, PLAYING, HOLDING, APPLAUSE, REVIEW}

const GROUP := &"radio_drama_stage"
const EYE := Vector3(0, 1.68, 0.64)
const FOCUS := Vector3(0, 1.40, -0.2)
const HOLD_SECONDS := 7.0
const STAND_BY := 2.6
const FACTS := "radio_drama."

## Speeds the plays up, for tests. Voices are only heard at 1.
var pace := 1.0
var mode := Mode.MENU
var on_air := false
var chosen := 0
var show := DramaShow.new()
var result: Dictionary = {}
var best: Dictionary = {}

var _data: Dictionary
var _station: PropStation
var _sheet: SubViewport
var _page: DramaPage
var _light: RadioCueLight
var _speaking: DramaMic
var _music: AudioStreamPlayer3D
var _clock := 0.0
var _view: Transform3D
var _turn := 0.0
var _extra_told := false
var _extra_asked := false
## The desk's switches before the play took the air: [before, during] each.
var _desk: Dictionary = {}


static func on(from: Node) -> DramaStage:
	return from.get_tree().get_first_node_in_group(GROUP) as DramaStage


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	_give_back_desk()


func _ready() -> void:
	remember()
	_data = RadioAir.data("drama")
	_sheet = SubViewport.new()
	_sheet.size = DramaPage.SIZE
	_sheet.disable_3d = true
	add_child(_sheet)
	_page = DramaPage.new()
	_sheet.add_child(_page)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _sheet.get_texture()
	paper.albedo_color = Color(0.62, 0.62, 0.62)
	paper.roughness = 0.9
	paper.emission_enabled = true
	paper.emission_texture = _sheet.get_texture()
	paper.emission_energy_multiplier = 0.1
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6 * DramaPage.SIZE.y / DramaPage.SIZE.x)
	quad.material = paper
	var page := part(quad, Vector3(0, 1.235, 0.017))
	page.rotation.x = -0.75
	lamp(Vector3(0, 1.5, 0.1), Color("ffc98a"), 0.5, 1.2)
	_station = station("Perform a radio play", "[A] [D]  Choose a play   [Q]  Rehearsal or on the air   [Space]  Begin", Vector3(0.7, 0.62, 0.45), Vector3(0, 1.2, 0.05), EYE, FOCUS)
	_view = _station.view.transform
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	show.length_of = _seconds
	show.line_began.connect(_on_line)
	show.changed.connect(func() -> void:
		if mode == Mode.PLAYING:
			_page.update_script(show))
	show.ended.connect(_on_curtain)
	FloorManager.when_complete(_choose.bind(chosen))
	set_process(false)


func episode() -> Dictionary:
	return _data.episodes[chosen]


func capture() -> Variant:
	return {"chosen": chosen, "on_air": on_air, "best": best, "extra": _extra_told, "desk": _desk}


func restore(state: Variant) -> void:
	chosen = clampi(int(state.get("chosen", 0)), 0, (_data.episodes as Array).size() - 1)
	on_air = bool(state.get("on_air", false))
	best = state.get("best", {})
	_extra_told = bool(state.get("extra", false))
	_desk = state.get("desk", {}) # The game closed in the middle of a play.
	FloorManager.when_complete(_give_back_desk)
	FloorManager.when_complete(_choose.bind(chosen))


func set_on_air(now: bool) -> void:
	if mode == Mode.PLAYING or mode == Mode.HOLDING:
		return
	on_air = now
	get_tree().call_group(&"radio_drama_desk", &"show_switch", on_air)
	if mode == Mode.MENU:
		_show_menu()


## Starts the chosen play from the top.
func perform() -> void:
	mode = Mode.PLAYING
	result = {}
	_clock = 0.0
	_extra_asked = false
	Captions.hush(self)
	_take_desk()
	_page.show_script(episode())
	_station.say_hint("[1]-[8]  Make an effect when its bar turns green")
	_music = AudioStreamPlayer3D.new()
	_music.stream = Sounds.stream(episode().music)
	_music.bus = Sounds.ROOM_BUS
	_music.unit_size = 5.0
	add_child(_music)
	_music.global_position = _organ_place()
	if pace == 1.0:
		_music.play()
	set_process(true)


## Makes the effect on a key, 0 to 7.
func hit(which: int) -> DramaShow.Verdict:
	var keys: Array = episode().keys
	if which < 0 or which >= keys.size():
		return DramaShow.Verdict.NONE
	var effect: String = keys[which].effect
	var maker := RadioFoley.maker(self, effect)
	if maker != null:
		maker.perform(effect)
	var verdict := show.hit(effect) if mode == Mode.PLAYING else DramaShow.Verdict.NONE
	_page.flash_key(which, verdict == DramaShow.Verdict.WRONG)
	return verdict


func _begin() -> void:
	_station.view.transform = _view
	_turn = 0.0
	mode = Mode.MENU
	_choose(chosen)
	_sheet.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _end() -> void:
	show.stop()
	_quiet_voices()
	_give_back_desk()
	_stop_music()
	set_process(false)
	mode = Mode.MENU
	_station.hint = "[A] [D]  Choose a play   [Q]  Rehearsal or on the air   [Space]  Begin"
	if is_inside_tree():
		_cue(RadioCueLight.Shows.DARK)
		_station.view.transform = _view
		_choose(chosen)
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	match mode:
		Mode.MENU:
			var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
			if step != 0:
				sound("page", Vector3(0, 1.2, 0), -10.0)
				_choose(posmod(chosen + step, (_data.episodes as Array).size()))
			elif event.is_action_pressed(&"extra"):
				sound("click", Vector3(0, 1.2, 0), -8.0)
				set_on_air(not on_air)
			elif event.is_action_pressed(&"fire") and _station.is_held():
				perform()
			elif which >= 0: # Trying them out first is only sensible.
				hit(which)
		Mode.PLAYING:
			if which >= 0:
				hit(which)
		Mode.HOLDING:
			if which >= 0:
				hit(which)
			if (which >= 0 or event.is_action_pressed(&"fire")) and not _extra_asked:
				_finish_hold()
		Mode.REVIEW:
			if event.is_action_pressed(&"fire") and _station.is_held():
				mode = Mode.MENU
				_choose(chosen)
				_station.say_hint("[A] [D]  Choose a play   [Q]  Rehearsal or on the air   [Space]  Begin")


func _choose(which: int) -> void:
	chosen = which
	var keys: Dictionary[String, int] = {}
	for key: Dictionary in episode().keys:
		keys[String(key.effect)] = keys.size() + 1
	for node: Node in get_tree().get_nodes_in_group(RadioFoley.GROUP):
		(node as RadioFoley).show_keys(keys)
	for part_of: Dictionary in episode().cast:
		var mic := DramaMic.at_number(self, int(part_of.mic))
		if mic != null:
			mic.set_part(part_of.name)
	_show_menu()
	get_tree().call_group(&"radio_drama_notices", &"show_best", best)
	get_tree().call_group(&"radio_drama_desk", &"show_switch", on_air)


func _show_menu() -> void:
	_page.show_menu(_data, chosen, best, on_air)
	if not _station.in_use():
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_clock += delta * pace
	match mode:
		Mode.PLAYING:
			_run(delta)
		Mode.HOLDING:
			if _clock > HOLD_SECONDS:
				_after_hold()
		Mode.APPLAUSE:
			_turn = move_toward(_turn, 1.0 if _clock < 8.4 else 0.0, delta * pace * 0.55)
			var eased := smoothstep(0.0, 1.0, _turn)
			var eye := Transform3D(Basis(Vector3.UP, PI * eased), Vector3.ZERO) * Transform3D(_view.basis, Vector3.ZERO)
			var level := Basis(Vector3.RIGHT, eased * 0.22)
			_station.view.transform = Transform3D(eye.basis * level, _view.origin)
			if _clock > 8.4 and _turn <= 0.0:
				_show_review()


func _run(delta: float) -> void:
	# The organist finishes first.
	if show.state == DramaShow.State.IDLE or show.state == DramaShow.State.OVER:
		var opening := _music.stream.get_length() - 1.9
		_cue(RadioCueLight.Shows.STAND_BY)
		if _clock >= opening:
			show.start(episode())
		return
	var heard := -1.0
	if pace == 1.0 and _speaking != null and _speaking.voice.playing:
		heard = _speaking.voice.get_playback_position() + AudioServer.get_time_since_last_mix()
	show.advance(delta * pace, heard)
	if mode != Mode.PLAYING:
		return
	_page.run(delta * pace, show)
	var left := show.seconds_to_cue()
	if left <= 0.35:
		_cue(RadioCueLight.Shows.GO)
	else:
		_cue(RadioCueLight.Shows.STAND_BY if left < STAND_BY else RadioCueLight.Shows.DARK)


func _on_line(who: String, line: String, _kind: StringName) -> void:
	_quiet_voices()
	for part_of: Dictionary in episode().cast:
		if part_of.id == who:
			_speaking = DramaMic.at_number(self, int(part_of.mic))
	_say_from(_speaking, line)


func _say_from(mic: DramaMic, line: String) -> void:
	if mic == null:
		return
	mic.show_speaking(true)
	if pace != 1.0:
		return
	var air := RadioAir.on(self)
	if air != null and not _desk.is_empty():
		air.voice(RadioAir.Channel.MIC).earshot = 0.0 # The script shows the words.
		air.say(RadioAir.Channel.MIC, line, &"drama", mic.global_position + Vector3.UP * 1.45)
		mic.voice.volume_db = -5.0
	else:
		mic.voice.volume_db = 1.0
	mic.voice.speak(line)


func _quiet_voices() -> void:
	if _speaking != null and is_instance_valid(_speaking):
		_speaking.show_speaking(false)
		_speaking.voice.stop()
		_speaking.voice.line = ""
	_speaking = null


func _on_curtain() -> void:
	_quiet_voices()
	_cue(RadioCueLight.Shows.STAND_BY)
	mode = Mode.HOLDING
	_clock = 0.0
	_page.show_hold()
	_station.say_hint("[Space]  That's the show")
	result = _judge()
	Facts.put(FACTS + "played." + String(episode().id), int(Facts.value(FACTS + "played." + String(episode().id), 0)) + 1, ["radio_drama"])
	if not _desk.is_empty():
		Facts.put(FACTS + "aired", String(episode().id), ["radio_drama"])


## Nobody moved. In one of the plays, somebody else noticed.
func _after_hold() -> void:
	if episode().has("extra") and not _extra_told and not _extra_asked:
		_extra_asked = true
		_extra_told = true
		_clock = HOLD_SECONDS - _seconds(episode().extra) - 2.2
		var mic := DramaMic.at_number(self, 3)
		_speaking = mic
		_say_from(mic, episode().extra)
		Captions.say(self, Voice.text_of(episode().extra), _seconds(episode().extra) + 1.6)
		Facts.put(FACTS + "third_passenger", true, ["ivy"])
		return
	_finish_hold()


func _finish_hold() -> void:
	_quiet_voices()
	_give_back_desk()
	_cue(RadioCueLight.Shows.DARK)
	if pace == 1.0:
		sound("radio_organ_end", to_local(_organ_place()), -5.0)
	if show.is_perfect():
		mode = Mode.APPLAUSE
		_clock = 0.0
		_station.say_hint("")
		get_tree().call_group(&"radio_drama_house", &"applaud")
		get_tree().call_group(&"radio_applause_sign", &"glow", 6.5)
	else:
		_show_review()


func _show_review() -> void:
	mode = Mode.REVIEW
	set_process(false)
	_stop_music()
	_station.view.transform = _view
	sound("page", Vector3(0, 1.2, 0), -6.0)
	_page.show_review(_data, episode(), result)
	_station.say_hint("[Space]  Another")
	get_tree().call_group(&"radio_drama_notices", &"show_best", best)


func _judge() -> Dictionary:
	var words: Array = episode().reviews[show.grade()]
	var made := {
		"headline": words[0], "words": words[1], "score": show.score(), "perfect": show.is_perfect(),
		"on_cue": show.count(DramaShow.Verdict.ON_CUE), "early": show.count(DramaShow.Verdict.EARLY),
		"late": show.count(DramaShow.Verdict.LATE), "missed": show.count(DramaShow.Verdict.MISSED),
		"wrong": show.wrongs, "aired": not _desk.is_empty(), "is_best": false,
	}
	if DramaRack.is_wearing_hat(self):
		made.words += " " + String(_data.hat)
	var before := int((best.get(episode().id, {}) as Dictionary).get("score", -1))
	if made.score > before:
		made.is_best = true
		best[episode().id] = made.duplicate()
		Facts.put(FACTS + "best." + String(episode().id), made.score, ["radio_drama"])
	return made


func _seconds(line: String) -> float:
	var path := Voice.RECORDINGS + line + ".ogg"
	if ResourceLoader.exists(path):
		return (load(path) as AudioStream).get_length()
	return 1.2 + Voice.text_of(line).length() * 0.06


func _cue(now: RadioCueLight.Shows) -> void:
	if _light == null or not is_instance_valid(_light):
		_light = get_tree().get_first_node_in_group(RadioCueLight.GROUP) as RadioCueLight
	if _light != null and _light.shows != now:
		_light.show_state(now)


## Opens the microphones and shuts everything else, as an engineer would.
func _take_desk() -> void:
	_give_back_desk()
	var air := RadioAir.on(self)
	if air == null or not on_air:
		return
	for channel: int in RadioAir.Channel.size():
		var during := channel == RadioAir.Channel.MIC
		_desk[str(channel)] = [air.switches[channel], during]
		air.set_switch(channel, during)
	_desk["fader"] = air.faders[RadioAir.Channel.MIC]
	air.set_fader(RadioAir.Channel.MIC, maxf(air.faders[RadioAir.Channel.MIC], 0.75))


## Puts every switch back, unless somebody else has moved it since.
func _give_back_desk() -> void:
	if _desk.is_empty():
		return
	var air := RadioAir.on(self) if is_inside_tree() else null
	if air != null:
		air.stop(RadioAir.Channel.MIC)
		air.voice(RadioAir.Channel.MIC).earshot = 14.0
		air.set_fader(RadioAir.Channel.MIC, float(_desk.fader))
		for channel: int in RadioAir.Channel.size():
			var pair: Array = _desk[str(channel)]
			if air.switches[channel] == bool(pair[1]):
				air.set_switch(channel, bool(pair[0]))
	_desk = {}


func _stop_music() -> void:
	if _music != null and is_instance_valid(_music):
		_music.queue_free()
	_music = null


func _organ_place() -> Vector3:
	var organ := get_tree().get_first_node_in_group(&"radio_drama_organ") as Node3D
	return organ.global_position + Vector3.UP if organ != null else global_position + Vector3.UP
