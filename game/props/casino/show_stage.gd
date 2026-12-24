class_name CasinoShowStage
extends Prop
## Everything on the Perihelion Room's stage that moves, and the midnight show itself.
##
## The desks call `begin()` and `go()`. A cue thrown near its time counts, and one that is
## missed is covered: the stage does it anyway, a little late. Each good cue lights a lamp at
## one of the empty tables. Out of the show every effect can be played with by its `effect`.
##
## The origin is on the house floor under the middle of the proscenium. The audience is at +Z.

signal cued(cue: int, how: StringName) ## "spot_on", "good" or "covered"
signal began(called: bool)
signal ended(called: bool)

const GROUP := &"casino_show_stage"
const DECK := 0.75
const LOFT := 4.7 ## How far things are flown to be out of sight.
const FOLDS := 24
const HALF := 4.05 # Metres from the middle to the edge of the opening.
const HIGH := 4.45
const PLACES: Array[Vector3] = [Vector3(-2.65, DECK, -1.5), Vector3(0, DECK, -1.15), Vector3(2.65, DECK, -1.5)]
const MICROPHONE := Vector3(0, DECK, -0.85)
const TABLE := Vector3(0, DECK, -2.95)
const COMET_IN := Vector3(-0.3, 3.85, -4.45)
const COMET_OUT := Vector3(3.0, 7.3, -4.45)
const BEAMS: Array[Vector3] = [Vector3(-3.3, 5.7, 0.5), Vector3(-1.2, 5.7, 0.5), Vector3(1.2, 5.7, 0.5), Vector3(3.3, 5.7, 0.5)]
const LOOKS: Dictionary[String, Dictionary] = { # Beam colors, power, the stage's own light, footlights, stairs, chase
	"out": {"beams": ["#ffc88a"], "power": 0.0, "wash": 0.0, "foot": 0.35, "stairs": 0.16, "drop": 0.12, "chase": 0.0},
	"gold": {"beams": ["#ffcf70"], "power": 0.9, "wash": 1.4, "foot": 1.0, "stairs": 0.6, "drop": 0.3, "chase": 0.0},
	"coral": {"beams": ["#ff6a4a", "#ffb04a"], "power": 1.0, "wash": 1.5, "foot": 1.0, "stairs": 0.8, "drop": 0.3, "chase": 0.0},
	"teal": {"beams": ["#3fd8d0", "#5a7cff"], "power": 1.0, "wash": 1.4, "foot": 0.8, "stairs": 0.8, "drop": 0.35, "chase": 0.0},
	"single": {"beams": ["#5a7cff"], "power": 0.12, "wash": 0.25, "foot": 0.25, "stairs": 0.06, "drop": 0.08, "chase": 0.0},
	"dusk": {"beams": ["#ff8f78", "#8f7cff"], "power": 0.45, "wash": 0.8, "foot": 0.4, "stairs": 0.25, "drop": 0.45, "chase": 0.0},
	"red": {"beams": ["#ff3428"], "power": 1.0, "wash": 1.3, "foot": 0.7, "stairs": 0.5, "drop": 0.2, "chase": 0.0},
	"chase": {"beams": ["#ffcf70", "#ff5a8a", "#3fd8d0", "#ff9a3a"], "power": 1.0, "wash": 1.6, "foot": 1.0, "stairs": 1.0, "drop": 0.35, "chase": 5.0},
	"full": {"beams": ["#ffe2a4"], "power": 1.3, "wash": 2.2, "foot": 1.0, "stairs": 1.2, "drop": 0.5, "chase": 7.0},
}
const STAIR_COLORS: Dictionary[String, String] = {"teal": "#54d8d8", "red": "#ff5a3c", "dusk": "#ff9a88", "coral": "#ff8a4a"}

## What stands now. Saved.
var curtain_open := false
var look := "out"
var scenery := "desert"
var gowns := "clear" ## "clear", "gowns" or "dinah"
var hats_down := false
var turning := 0.0 ## Turns a second.
var microphone_up := false
var comet_state := "away" ## "away", "come" or "burn"
var levels: Array[float] = [1.0, 1.0, 1.0] ## The dimmer board: footlights, stairs, beams.

## The show. `clock` is -1 while none is on.
var clock := -1.0
var called := false ## True if the player runs it, not the tape.
var next := 0
var marks: Array[StringName] = []
var tables_lit := 0

var _curtain: Array[MultiMeshInstance3D] = []
var _part := 0.0
var _curtain_tween: Tween
var _drops: Dictionary[String, MeshInstance3D] = {}
var _dancers: Array[Node3D] = []
var _dinah: Node3D
var _in: Array[float] = [0.0, 0.0, 0.0, 0.0] # How far each gown is in, Dinah's last.
var _hats: Array[MeshInstance3D] = []
var _hat_in := 0.0
var _boys: Node3D
var _speed := 0.0
var _microphone: Node3D
var _mic_part := 0.0
var _comet: Node3D
var _comet_head: Node3D
var _comet_tail: CasinoBulbs
var _comet_part := 0.0
var _sparks: GPUParticles3D
var _beams: Array[Node3D] = []
var _wash: OmniLight3D
var _foot: CasinoBulbs
var _arch: CasinoBulbs
var _stairs: ShaderMaterial
var _beat := 0.0
var _kick := 0.0
var _bow := 0.0
var _music: AudioStreamPlayer3D
var _playing_to := -1.0 # Where a number played alone stops.
var _speaker: Voice
var _checked := 0.0


static func of(node: Node) -> CasinoShowStage:
	return node.get_tree().get_first_node_in_group(GROUP) as CasinoShowStage


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(&"casino_show_wardrobe")
	remember()
	_make_curtain()
	_make_drops()
	await FloorManager.breathe(self)
	for i: int in 3:
		_dancers.append(CasinoShowLook.dancer(self, PLACES[i]))
		_hats.append(part(null, Vector3.ZERO, _dancers[i].get_node(^"Head")))
	_dinah = CasinoShowLook.dancer(self, Vector3(0.0, DECK, -1.5))
	(_dinah.get_node(^"Dress") as MeshInstance3D).mesh = CasinoShowLook.gown_mesh(CasinoShowLook.DINAH)
	await FloorManager.breathe(self)
	_make_boys()
	_make_microphone()
	_make_comet()
	_make_lights()
	_music = loop("casino_show_revue", Vector3(0, 2.6, -1.5), 2.0, 60.0)
	_music.unit_size = 11.0
	_speaker = Voice.add_to(self, Vector3(0, 4.6, 0.6), 0.0)
	_speaker.earshot = 30.0
	set_process(false)
	FloorManager.when_complete(_start)


func _start() -> void:
	refresh()
	_settle()
	var casino := Casino.of(self)
	if casino == null:
		return
	casino.restored.connect(refresh)
	casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"comet" and clock < 0.0: # The whole house has been beaten.
			effect("curtain:open")
			effect("lights:full")
			effect("comet:burn"))


## The gowns and headdresses on stage are the ones on the forms in the dressing room.
func refresh() -> void:
	if _dancers.size() < 3:
		return
	for i: int in 3:
		var gown := CasinoShowLook.on_form(self, "gowns", i)
		(_dancers[i].get_node(^"Dress") as MeshInstance3D).mesh = CasinoShowLook.gown_mesh(gown) if gown >= 0 else null
		var hat := CasinoShowLook.on_form(self, "hats", i)
		_hats[i].mesh = CasinoShowLook.hat_mesh(hat) if hat >= 0 else null


func capture() -> Dictionary:
	return {"curtain": curtain_open, "look": look, "scenery": scenery, "gowns": gowns, "hats": hats_down, "turning": turning,
			"microphone": microphone_up, "comet": comet_state, "levels": levels} if clock < 0.0 else {"levels": levels}


func restore(state: Dictionary) -> void:
	curtain_open = bool(state.get("curtain", false))
	look = String(state.get("look", "out"))
	look = look if LOOKS.has(look) else "out"
	scenery = String(state.get("scenery", "desert"))
	gowns = String(state.get("gowns", "clear"))
	hats_down = bool(state.get("hats", false))
	turning = float(state.get("turning", 0.0))
	microphone_up = bool(state.get("microphone", false))
	comet_state = String(state.get("comet", "away"))
	var kept: Array = state.get("levels", levels)
	for i: int in mini(kept.size(), levels.size()):
		levels[i] = float(kept[i])
	_settle()


# --- The show

func is_on() -> bool:
	return clock >= 0.0


## Starts the show. With `by_hand` the cues wait for `go()`, and otherwise the tape throws them.
func begin(by_hand: bool) -> void:
	if is_on():
		return
	stop_music()
	called = by_hand
	next = 0
	marks.clear()
	tables_lit = 0
	for reset: String in ["curtain:close", "lights:out", "wires:clear", "stage:stop", "comet:away", "scenery:desert"]:
		effect(reset, true)
	get_tree().call_group(&"casino_show_tables", &"show_lamp", false)
	clock = 0.0
	_music.play()
	_checked = 0.0
	_speaker.speak("casino_show/open_%d" % (runs() % 3))
	for spot: Node in get_tree().get_nodes_in_group(&"casino_show_spots"):
		spot.call(&"take_over", true)
	set_process(true)
	began.emit(by_hand)


## Goes straight to just after a cue, for pictures.
func skip_to(cue: int) -> void:
	if not is_on() or next > cue:
		clock = -1.0
		begin(false)
	while next <= cue:
		_throw(&"spot_on")
	clock = CasinoShowCues.time_of(cue) + 0.5
	_curtain_tween.kill()
	_hang(1.0 if curtain_open else 0.0)
	_beat = CasinoShowCues.beat_at(clock)
	for i: int in 80:
		_move(0.1)
	_light(10.0)


func runs() -> int:
	return int(Casino.book(self, "show").get("runs", 0))


## Throws the next cue, or a certain lever. Returns how it went, or "" if it was the wrong moment.
func go(lever := -1) -> StringName:
	if not is_on() or not called or next >= CasinoShowCues.SHEET.size():
		return &""
	var off := clock - CasinoShowCues.time_of(next)
	if off < -CasinoShowCues.GOOD or (lever >= 0 and lever != int(CasinoShowCues.SHEET[next][2])):
		return &""
	var how := &"spot_on" if absf(off) <= CasinoShowCues.SPOT_ON else &"good"
	_throw(how)
	return how


## How well it has gone, 0 to 1. A cue on the button counts for one, and a near one for most of it.
func score() -> float:
	var sum := 0.0
	for mark: StringName in marks:
		sum += 1.0 if mark == &"spot_on" else 0.75 if mark == &"good" else 0.0
	return sum / CasinoShowCues.SHEET.size()


func called_cues() -> int:
	return marks.filter(func(mark: StringName) -> bool: return mark != &"covered").size()


func _throw(how: StringName) -> void:
	var cue := next
	next += 1
	marks.append(how)
	effect(String(CasinoShowCues.SHEET[cue][3]))
	var tables := get_tree().get_nodes_in_group(&"casino_show_tables")
	var wanted := roundi(score() * tables.size() * (1.0 if called else 1.4))
	if not called:
		wanted = roundi(float(next) / CasinoShowCues.SHEET.size() * tables.size())
	while tables_lit < mini(wanted, tables.size()):
		tables[tables_lit].call(&"show_lamp", true)
		tables_lit += 1
	cued.emit(cue, how)


func _run(delta: float) -> void:
	var before := clock
	clock += delta
	_checked += delta
	if _checked > 2.0: # A slow computer must not leave the band behind.
		_checked = 0.0
		if absf(_music.get_playback_position() - clock) > 0.3 and clock < CasinoShowCues.LENGTH - 1.0:
			_music.play(clock)
	while next < CasinoShowCues.SHEET.size():
		var at := CasinoShowCues.time_of(next)
		if called and clock > at + CasinoShowCues.GOOD:
			_throw(&"covered")
		elif not called and clock >= at:
			_throw(&"spot_on")
		else:
			break
	for number: int in 3:
		var end := float(CasinoShowCues.NUMBERS[number][3])
		if before < end and clock >= end:
			_applaud(number == 2)
	if clock >= CasinoShowCues.LENGTH:
		_finish()


func _applaud(last: bool) -> void:
	var share := score() if called else 1.0
	if share < 0.3:
		sound("casino_show_applause_few", Vector3(0, 1.5, 8.0), -4.0)
	else:
		sound("casino_show_applause", Vector3(0, 1.5, 8.0), lerpf(-9.0, 2.0, share) - (0.0 if last else 5.0), 1.0 if last else 1.05)


func _finish() -> void:
	clock = -1.0
	_music.stop()
	effect("lights:out", true)
	effect("wires:clear", true)
	effect("stage:stop", true)
	effect("comet:away", true)
	for spot: Node in get_tree().get_nodes_in_group(&"casino_show_spots"):
		spot.call(&"take_over", false)
	var book := Casino.book(self, "show")
	book["runs"] = runs() + 1
	if called and called_cues() * 3 >= CasinoShowCues.SHEET.size():
		var percent := roundi(score() * 100.0)
		var first := not Casino.has_star(self, "show")
		book["best"] = maxi(int(book.get("best", 0)), percent)
		Casino.pay(self, 50 if first else 10)
		Casino.win(self, "show", 50 if first else 10)
		Captions.say(self, "%s  %d of %d tables lit. An envelope on the desk holds %d chips." % [
				"Not an empty seat." if percent >= 85 else "They liked it." if percent >= 50 else "A show is a show.",
				tables_lit, get_tree().get_nodes_in_group(&"casino_show_tables").size(), 50 if first else 10], 6.0)
	elif called:
		Captions.say(self, "The show ran itself, more or less. It would rather have company at the desk.", 5.0)
	fact("casino_show")
	ended.emit(called)


# --- Music alone, for the tape machine

func play_number(number: int) -> void:
	if is_on():
		return
	var about := CasinoShowCues.NUMBERS[number]
	_music.play(float(about[1]))
	_playing_to = float(about[3]) - float(about[1]) + 1.5
	set_process(true)


func stop_music() -> void:
	_playing_to = -1.0
	_music.stop()


func is_playing() -> bool:
	return is_on() or _playing_to > 0.0


# --- Effects

## Does one thing, such as "curtain:open". `quietly` is for setting up.
func effect(what: String, quietly := false) -> void:
	var kind := what.get_slice(":", 0)
	var how := what.get_slice(":", 1)
	match kind:
		"curtain":
			if curtain_open != (how == "open"):
				_draw_curtain(how == "open")
		"lights":
			look = how
			if not quietly:
				sound("tv_dimmer", Vector3(5.0, 1.5, -3.0), -16.0)
		"scenery":
			if scenery != how and not quietly:
				sound("casino_show_fly", Vector3(0, 5.0, -6.0), -2.0)
			scenery = how
		"wires":
			match how:
				"hats":
					hats_down = true
				"kick":
					gowns = "gowns"
					_kick = 1.0
				"bow":
					_bow = 1.0
				_:
					gowns = how
					_kick = 0.0
					hats_down = hats_down and how == "gowns"
			if not quietly:
				sound("casino_show_glitter" if how in ["hats", "kick", "bow"] else "casino_show_fly", Vector3(0, 4.0, -1.5), -8.0, 1.2)
		"stage":
			if how == "microphone" or how == "down":
				microphone_up = how == "microphone"
			else:
				turning = {"turn": 0.07, "fast": 0.2}.get(how, 0.0)
				if how == "stop":
					microphone_up = false
		"comet":
			comet_state = how
			if not quietly:
				sound("casino_show_glitter" if how == "burn" else "casino_show_fly", COMET_IN, -4.0, 0.8)
	set_process(true)


## What a lever does when there is no show on: it goes to its next position.
func nudge(lever: int) -> String:
	var ways: Array[String] = []
	var now := ""
	match lever:
		0:
			ways = ["curtain:open", "curtain:close"]
			now = "curtain:open" if curtain_open else "curtain:close"
		1:
			ways.assign(LOOKS.keys().map(func(one: String) -> String: return "lights:" + one))
			now = "lights:" + look
		2:
			ways = ["scenery:desert", "scenery:heavens", "scenery:none"]
			now = "scenery:" + scenery
		3:
			ways = ["wires:clear", "wires:gowns", "wires:hats", "wires:kick", "wires:dinah", "wires:bow"]
			now = "wires:" + ("bow" if _bow > 0.0 else "kick" if _kick > 0.0 else "hats" if hats_down else gowns)
		4:
			ways = ["stage:stop", "stage:turn", "stage:fast", "stage:microphone"]
			now = "stage:" + ("microphone" if microphone_up else "stop" if turning == 0.0 else "turn" if turning < 0.1 else "fast")
		5:
			ways = ["comet:away", "comet:come", "comet:burn"]
			now = "comet:" + comet_state
	var chosen := ways[(ways.find(now) + 1) % ways.size()]
	effect(chosen)
	return chosen


## Where a follow spot should look by itself: each has its own idea.
func star_at(spot: int) -> Vector3:
	var at := Vector3(0, DECK + 1.1, -1.2)
	if _in[3] > 0.3:
		at = _dinah.position + Vector3(0, 1.1, 0)
	elif _in[0] > 0.3:
		at = _dancers[0 if spot == 0 else 2].position + Vector3(0, 1.1, 0)
	elif not curtain_open:
		at = Vector3(sin(_beat * 0.35 + spot * PI) * 3.0, DECK + 1.6, -0.3)
	return to_global(at)


func _process(delta: float) -> void:
	if is_on():
		_run(delta)
	elif _playing_to > 0.0:
		_playing_to -= delta
		if _playing_to <= 0.0:
			stop_music()
	_beat = CasinoShowCues.beat_at(clock) if is_on() else _beat + delta * 2.0
	var moving := _move(delta)
	_light(delta)
	if not is_on() and _playing_to <= 0.0 and not moving:
		set_process(false)


## Brings everything toward where it should be. True while anything still moves.
func _move(delta: float) -> bool:
	var moving := false
	for id: String in _drops:
		var goal := DECK + (0.0 if scenery == id else LOFT)
		var drop := _drops[id]
		if not is_equal_approx(drop.position.y, goal):
			drop.position.y = move_toward(drop.position.y, goal, delta * maxf(absf(drop.position.y - goal) * 1.6, 0.35))
			moving = true
	for i: int in 4:
		var goal := 1.0 if (gowns == "gowns" and i < 3) or (gowns == "dinah" and i == 3) else 0.0
		_in[i] = move_toward(_in[i], goal, delta / (1.8 if i < 3 else 4.0))
		var one := _dancers[i] if i < 3 else _dinah
		one.visible = _in[i] > 0.0
		if one.visible:
			_dance(one, i, delta)
			moving = true
	_hat_in = move_toward(_hat_in, 1.0 if hats_down and gowns == "gowns" else 0.0, delta / 1.6)
	for i: int in 3:
		_hats[i].visible = _hat_in > 0.0
		_hats[i].position.y = (1.0 - smoothstep(0.0, 1.0, _hat_in)) * 4.2 + 0.03 * sin(_beat * PI)
	_speed = move_toward(_speed, turning, delta * 0.12)
	if _speed > 0.0:
		_boys.rotation.y += _speed * TAU * delta
		moving = true
	_mic_part = move_toward(_mic_part, 1.0 if microphone_up else 0.0, delta / 1.6)
	_microphone.visible = _mic_part > 0.0
	_microphone.position.y = DECK - 0.7 * (1.0 - _mic_part)
	_microphone.scale.y = lerpf(0.4, 1.0, _mic_part)
	_comet_part = move_toward(_comet_part, 0.0 if comet_state == "away" else 1.0, delta / 5.5)
	_comet.visible = _comet_part > 0.0
	if _comet.visible:
		var way := smoothstep(0.0, 1.0, _comet_part)
		_comet.position = COMET_OUT.lerp(COMET_IN, way) + Vector3(sin(_beat * 0.13) * 0.5, sin(way * PI) * -0.4 + sin(_beat * 0.21) * 0.12, 0)
		_comet_head.rotate_object_local(Vector3.RIGHT, delta * (3.4 if comet_state == "burn" else 1.1))
		moving = true
	_sparks.emitting = comet_state == "burn" and _comet_part > 0.4
	return moving or (_curtain_tween != null and _curtain_tween.is_running()) or not is_equal_approx(_mic_part, 1.0 if microphone_up else 0.0) or _hat_in > 0.0


## A gown moves as if somebody were in it.
func _dance(one: Node3D, i: int, delta: float) -> void:
	var place := PLACES[i] if i < 3 else Vector3(0, DECK, -1.5)
	var fall := 1.0 - smoothstep(0.0, 1.0, _in[i])
	var beat := _beat * PI
	var left := one.get_node(^"Left") as Node3D
	var right := one.get_node(^"Right") as Node3D
	var feet: Array[Node3D] = [one.get_node(^"ShoeLeft") as Node3D, one.get_node(^"ShoeRight") as Node3D]
	if i == 3: # She sings, and hardly moves.
		_bow = move_toward(_bow, 0.0, delta / 5.0)
		var down := sin(PI * clampf(_bow, 0.0, 1.0)) * 0.7
		one.position = place + Vector3(sin(beat * 0.25) * 0.05, fall * LOFT, 0)
		one.rotation = Vector3(down, sin(beat * 0.125) * 0.25, sin(beat * 0.25) * 0.03)
		left.rotation = Vector3(-0.5 - 0.35 * sin(beat * 0.25), 0, -0.25 - 0.2 * sin(beat * 0.125))
		right.rotation = Vector3(-0.9 - 0.5 * maxf(sin(beat * 0.125), 0.0), 0, 0.3 + 0.35 * maxf(sin(beat * 0.125 + 1.0), 0.0))
		return
	var hop := absf(sin(beat * 0.5))
	var side := sin(beat * 0.25 + (0.0 if _kick > 0.0 else i * PI / 2.0))
	one.position = place + Vector3(side * 0.28, fall * LOFT + hop * 0.045, 0)
	one.rotation = Vector3(0, side * 0.55, cos(beat * 0.5) * 0.07)
	left.rotation = Vector3(-0.4 - 0.5 * hop, 0, -0.75 - 0.65 * sin(beat * 0.5) - _kick * 0.6)
	right.rotation = Vector3(-0.4 - 0.5 * hop, 0, 0.75 - 0.65 * sin(beat * 0.5) + _kick * 0.6)
	for f: int in 2:
		var lift := maxf(sin(beat * 0.5 + f * PI), 0.0)
		feet[f].position = Vector3(-0.1 + f * 0.2, lift * (0.12 + 0.75 * _kick), 0.02 + lift * (0.1 + 0.6 * _kick))
		feet[f].rotation.x = -lift * (0.3 + 0.7 * _kick)


func _light(delta: float) -> void:
	var to := LOOKS[look]
	var beat := 0.82 + 0.18 * cos(fmod(_beat, 1.0) * PI) if is_on() and look != "single" and look != "dusk" else 1.0
	var colors: Array = to.beams
	for i: int in _beams.size():
		var color := Color(String(colors[i % colors.size()]))
		if look == "chase":
			color = Color(String(colors[(i + floori(_beat)) % colors.size()]))
		var swing := sin(_beat * 0.25 + i * 1.3) * (0.9 if is_on() else 0.3)
		CasinoShowLook.aim_beam(_beams[i], to_global(BEAMS[i]), to_global(Vector3(BEAMS[i].x * 0.72 + swing, DECK, -2.0)), 0.95)
		CasinoShowLook.light_beam(_beams[i], color, float(to.power) * levels[2] * beat * 0.8)
	var ease := 1.0 - exp(-6.0 * delta)
	_wash.light_color = _wash.light_color.lerp(Color(String(colors[0])).lerp(Color.WHITE, 0.25), ease)
	_wash.light_energy = lerpf(_wash.light_energy, float(to.wash) * levels[2] * beat * 1.6, ease)
	if float(to.wash) == 0.0 and _wash.light_energy < 0.02:
		_wash.light_energy = 0.0
	_wash.visible = _wash.light_energy > 0.0
	_foot.dim(float(to.foot) * levels[0])
	_foot.chase(float(to.chase))
	_arch.chase(maxf(float(to.chase), 1.5 if is_on() else 0.0))
	_stairs.set_shader_parameter(&"power", float(to.stairs) * levels[1])
	_stairs.set_shader_parameter(&"speed", 5.0 if is_on() and look != "single" else 0.0)
	_stairs.set_shader_parameter(&"color", Color(STAIR_COLORS.get(look, "#ffc26b")))
	for id: String in _drops:
		(_drops[id].material_override as StandardMaterial3D).emission_energy_multiplier = float(to.drop)


## Puts everything where it belongs at once.
func _settle() -> void:
	if _curtain_tween != null:
		_curtain_tween.kill()
	_hang(1.0 if curtain_open else 0.0)
	for i: int in 200:
		_move(0.1)
	_light(10.0)
	set_process(gowns != "clear" or turning > 0.0 or comet_state != "away")


# --- Making it

func _make_curtain() -> void:
	var made := ArrayMesh.new()
	for piece: Array in [["velvet_red", PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.86, 1.8), Vector2(0.8, HIGH)])], ["#d9a441 r0.5 m0.4", PackedVector2Array([Vector2(1.05, 0.03), Vector2(1.04, 0.2)])]]:
		var fold := SurfaceTool.new()
		fold.append_from(Shapes.loose(Shapes.lathe(piece[1], null, 9)), 0, Transform3D.IDENTITY)
		fold.set_material(_velvet() if piece[0] == "velvet_red" else Blocks.material(piece[0]))
		made = fold.commit(made)
	for side: int in 2:
		var folds := MultiMeshInstance3D.new()
		folds.multimesh = MultiMesh.new()
		folds.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		folds.multimesh.mesh = made
		folds.multimesh.instance_count = FOLDS
		folds.position = Vector3(0, DECK, -0.38)
		folds.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		folds.custom_aabb = AABB(Vector3(-HALF - 0.2, 0, -0.3), Vector3(HALF * 2 + 0.4, HIGH, 0.6))
		add_child(folds)
		_curtain.append(folds)


func _velvet() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("7a1420")
	paint.roughness = 0.85
	paint.rim_enabled = true
	paint.rim = 0.6
	paint.rim_tint = 0.7
	return paint


func _draw_curtain(open: bool) -> void:
	curtain_open = open
	sound("casino_show_curtain", Vector3(0, 3.0, -0.4), 0.0)
	if _curtain_tween != null:
		_curtain_tween.kill()
	_curtain_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_curtain_tween.tween_method(_hang, _part, 1.0 if open else 0.0, 2.6)


## 1 is open, 0 is closed.
func _hang(open: float) -> void:
	_part = open
	var half := lerpf(HALF + 0.08, 0.62, open)
	var gap := half / FOLDS
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		for i: int in FOLDS:
			var x := way * (HALF - gap * (i + 0.5))
			var thick := Basis.from_scale(Vector3(maxf(gap * 1.0, 0.05), 1, 0.085 + 0.05 * open))
			_curtain[side].multimesh.set_instance_transform(i, Transform3D(thick, Vector3(x, 0, (0.05 if i % 2 == 0 else -0.05) + 0.03 * sin(i * 1.7))))


func _make_drops() -> void:
	for id: String in ["desert", "heavens"]:
		var paint := StandardMaterial3D.new()
		var picture := load("res://art/textures/casino_show/%s.jpg" % id) as Texture2D
		paint.albedo_texture = picture
		paint.roughness = 0.95
		paint.emission_enabled = true
		paint.emission_texture = picture
		paint.emission = Color.BLACK
		paint.emission_energy_multiplier = 0.12
		var cloth := QuadMesh.new()
		cloth.size = Vector2(8.6, 4.73)
		cloth.center_offset = Vector3(0, 4.73 / 2.0, 0)
		var drop := part(cloth, Vector3(0, DECK, -7.18 if id == "desert" else -7.3))
		drop.material_override = paint
		var pipe := tube([Vector3(-4.4, 4.75, 0), Vector3(4.4, 4.75, 0)], 0.025, "metal_dark", drop)
		pipe.name = "Pipe"
		_drops[id] = drop


## Three forms in tailcoats on the turntable.
func _make_boys() -> void:
	_boys = pivot(TABLE)
	var disc := cylinder(1.45, 0.02, Vector3(0, 0.0, 0), "#1c1a22 r0.25", _boys)
	disc.name = "Turntable"
	for i: int in 8: # A star let into it, so it can be seen to turn.
		var turn := Basis(Vector3.UP, TAU * i / 8.0)
		var ray := part(Shapes.prism(PackedVector2Array([Vector2(-0.09, 0.12), Vector2(0.09, 0.12), Vector2(0, 1.3 if i % 2 == 0 else 0.8)]), 0.004, Blocks.material("#d9a441 r0.35 m0.6")), Vector3(0, 0.012, 0), _boys)
		ray.basis = turn * Basis(Vector3.RIGHT, -PI / 2.0)
	var tools: Dictionary[String, SurfaceTool] = {}
	var add := func(material: String, mesh: Mesh, at: Transform3D) -> void:
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
		tools[material].append_from(Shapes.loose(mesh), 0, at)
	const BLACK := "#1b1b26 r0.55"
	const BRASS := "#c9973f r0.3 m0.7"
	var here := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	add.call(BRASS, Shapes.lathe(PackedVector2Array([Vector2(0.2, 0.01), Vector2(0.19, 0.03), Vector2(0.025, 0.06), Vector2(0.018, 0.9)]), null, 16), here.call(0, 0, 0))
	add.call(BLACK, Shapes.lathe(PackedVector2Array([Vector2(0.15, 0.86), Vector2(0.145, 1.0), Vector2(0.135, 1.12), Vector2(0.18, 1.34), Vector2(0.19, 1.46), Vector2(0.06, 1.53)]), null, 18, Vector2(1.0, 0.62)), here.call(0, 0, 0))
	add.call("#f4efe2 r0.6", Shapes.prism(PackedVector2Array([Vector2(-0.075, 1.48), Vector2(0, 1.04), Vector2(0.075, 1.48)]), 0.02, null), here.call(0, 0, 0.112))
	for x: float in [-1.0, 1.0]:
		add.call("#b8322e r0.4", Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.06 * x, 0.03), Vector2(0.06 * x, -0.03)]), 0.02, null), here.call(0, 1.49, 0.125))
		add.call(BLACK, Shapes.tube(PackedVector3Array([Vector3(0.18 * x, 1.42, 0), Vector3(0.27 * x, 1.18, 0.02), Vector3(0.17 * x, 1.02, 0.14)]), 0.045, null, 8), here.call(0, 0, 0))
		add.call("#f4efe2 r0.6", Shapes.sphere(Vector3(0.07, 0.08, 0.08), null, 10), here.call(0.155 * x, 0.99, 0.17))
		add.call(BLACK, Shapes.prism(PackedVector2Array([Vector2(0.01 * x, 0.9), Vector2(0.13 * x, 0.9), Vector2(0.05 * x, 0.42), Vector2(0.03 * x, 0.42)]), 0.015, null), here.call(0, 0, -0.085))
	add.call("#c9a06a r0.45", Shapes.sphere(Vector3(0.17, 0.23, 0.19), null, 14), here.call(0, 1.66, 0))
	add.call(BLACK, Shapes.lathe(PackedVector2Array([Vector2(0.145, 0.012), Vector2(0.147, 0.004), Vector2(0.1, 0), Vector2(0.095, 0.01), Vector2(0.09, 0.09), Vector2(0.1, 0.17), Vector2(0.0001, 0.172)]), null, 18), here.call(0, 1.73, 0))
	add.call("#b8322e r0.4", Shapes.lathe(PackedVector2Array([Vector2(0.1, 0.008), Vector2(0.097, 0.04)]), null, 18), here.call(0, 1.73, 0))
	var boy := ArrayMesh.new()
	for material: String in tools:
		tools[material].set_material(Blocks.material(material))
		boy = tools[material].commit(boy)
	for i: int in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		part(boy, turn * Vector3(0, 0.02, 0.95), _boys).basis = turn


func _make_microphone() -> void:
	_microphone = pivot(MICROPHONE)
	lathe([Vector2(0.15, 0.0), Vector2(0.14, 0.02), Vector2(0.02, 0.05), Vector2(0.012, 0.08), Vector2(0.012, 1.4)], Vector3.ZERO, "chrome", _microphone)
	rounded(Vector3(0.075, 0.13, 0.065), 0.03, Vector3(0, 1.5, 0.02), "#c8ccd2 r0.25 m0.9", _microphone)
	for i: int in 4:
		box(Vector3(0.079, 0.006, 0.069), Vector3(0, 1.46 + i * 0.026, 0.02), "#2a2a30 r0.5", _microphone)
	var speak := handle("Speak into the microphone", Vector3(0.2, 0.4, 0.2), Vector3(0, 1.45, 0.02), func(_player: Player) -> void:
		sound("hotel_mic_tap", MICROPHONE + Vector3.UP * 1.4, -4.0)
		if not is_on() and not _speaker.is_speaking():
			_speaker.speak("casino_show/mic_%d" % (randi() % 4)), _microphone)
	speak.name = "Speak"


func _make_comet() -> void:
	_comet = pivot(COMET_OUT)
	_comet_head = pivot(Vector3.ZERO, _comet)
	ball(0.36, Vector3.ZERO, "#ffe2a0 g1.6", _comet_head)
	var spikes := SurfaceTool.new()
	for i: int in 26: # Spread evenly over a ball.
		var y := 1.0 - (i + 0.5) / 13.0
		var turn := i * 2.39996
		var way := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		spikes.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([way * 0.33, way * (0.78 if i % 2 == 0 else 0.6)]), 0.013, null, 5)), 0, Transform3D.IDENTITY)
		spikes.append_from(Shapes.loose(Shapes.sphere(Vector3.ONE * 0.06, null, 6)), 0, Transform3D(Basis.IDENTITY, way * (0.78 if i % 2 == 0 else 0.6)))
	spikes.set_material(Blocks.material("#e8b04a r0.25 m0.8"))
	part(spikes.commit(), Vector3.ZERO, _comet_head)
	var rods := SurfaceTool.new()
	var tips := PackedVector3Array()
	var luck := RandomNumberGenerator.new()
	luck.seed = 1986
	for i: int in 22:
		var spread := Vector3(0, luck.randf_range(-0.62, 0.62), luck.randf_range(-0.3, 0.3))
		var to := Vector3(luck.randf_range(1.3, 3.1), 0.75, 0) + spread
		rods.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0.2, 0.05, 0), to]), 0.012, null, 5)), 0, Transform3D.IDENTITY)
		for s: int in 5:
			tips.append(Vector3(0.2, 0.05, 0).lerp(to, 0.36 + s * 0.16))
	for x: float in [0.0, 1.6]: # Cables
		rods.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(x, 0.3, 0), Vector3(x, 6.0, 0)]), 0.004, null, 3)), 0, Transform3D.IDENTITY)
	rods.set_material(Blocks.material("#c9973f r0.3 m0.7"))
	part(rods.commit(), Vector3.ZERO, _comet)
	_comet_tail = CasinoBulbs.at(_comet, tips, CasinoBulbs.AMBER, 4.0, 0.026)
	_comet_tail.visibility_range_end = 0.0
	var spark := QuadMesh.new()
	spark.size = Vector2.ONE * 0.045
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(2.6, 1.8, 0.8)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark.material = paint
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(1.6, 0.4, 0.2)
	fall.gravity = Vector3(0, -1.1, 0)
	fall.initial_velocity_max = 0.6
	fall.scale_min = 0.4
	_sparks = GPUParticles3D.new()
	_sparks.amount = 160
	_sparks.lifetime = 2.4
	_sparks.process_material = fall
	_sparks.draw_pass_1 = spark
	_sparks.position = Vector3(1.2, 0.3, 0)
	_sparks.visibility_aabb = AABB(Vector3(-3, -4.5, -2), Vector3(6, 6, 4))
	_sparks.emitting = false
	_comet.add_child(_sparks)


func _make_lights() -> void:
	for i: int in BEAMS.size():
		_beams.append(CasinoShowLook.beam(self))
	_wash = lamp(Vector3(0, 4.7, -1.6), Color("ffc88a"), 0.0, 9.0)
	_wash.distance_fade_begin = 26.0
	var row := PackedVector3Array()
	for i: int in 41:
		var x := -3.9 + i * 0.195
		row.append(Vector3(x, DECK + 0.06, 1.2))
	_foot = CasinoBulbs.at(self, row, CasinoBulbs.AMBER, 0.0, 0.034)
	var arch := PackedVector3Array([Vector3(-4.16, DECK, 0.24), Vector3(-4.16, 5.12, 0.24), Vector3(4.16, 5.12, 0.24), Vector3(4.16, DECK, 0.24)])
	_arch = CasinoBulbs.along(self, arch, 0.17, CasinoBulbs.AMBER, 0.0, 0.03)
	for bulbs: CasinoBulbs in [_foot, _arch]:
		bulbs.visibility_range_end = 0.0
	_stairs = ShaderMaterial.new()
	_stairs.shader = load("res://game/props/casino/show_stair.gdshader")
	var fronts := SurfaceTool.new()
	for i: int in 7:
		var face := QuadMesh.new()
		face.size = Vector2(3.5 - i * 0.12, 0.135)
		fronts.append_from(Shapes.loose(face), 0, Transform3D(Basis.IDENTITY, Vector3(0, DECK + 0.09 + i * 0.19, -4.888 - i * 0.3)))
	fronts.set_material(_stairs)
	part(fronts.commit(), Vector3.ZERO).visibility_range_end = 0.0
	var rail_bulbs := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		for i: int in 14:
			rail_bulbs.append(Vector3(side * (1.86 - i * 0.03), DECK + 0.25 + i * 0.098, -4.93 - i * 0.145))
	CasinoBulbs.at(self, rail_bulbs, CasinoBulbs.AMBER, 2.0, 0.026)
