class_name CasinoPoolConsole
extends Prop
## The panel in the Porthole bar that works the mermaid: five levers, each with a lamp over it.
## Pull them as you like, or start the show, when a waltz plays and the lamps give the cues.

const NAMES: Array[String] = ["Swim", "Loop", "Wave", "Bubbles", "Kiss"]
const CUES := 10
const FIRST_CUE := 3.4
const CUE_EVERY := 4.0909 # Three bars of the waltz, at 132 beats a minute
const ANSWER := 2.4 # Seconds to pull the lever
const SHOW_SECONDS := 47.0
const LIT := "#ffd070 r0.3 g2.6"
const DARK := "#5a2a20 r0.25"

var playing := false
var hits := 0
var best := 0
var shows := 0
var cue := -1 ## The lever wanted now, or -1.

var _station: PropStation
var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _music: AudioStreamPlayer3D
var _voice: Voice
var _clock := 0.0
var _asked := 0
var _last_cue := -1
var _cue_since := 0.0
var _score: Label3D
var _mermaid: CasinoPoolMermaid


func _ready() -> void:
	var slope := Basis(Vector3.RIGHT, deg_to_rad(17))
	for i: int in 5:
		var x := (i - 2) * 0.235
		var lever := pivot(Vector3(x, 0.97, 0.03))
		cylinder(0.008, 0.17, Vector3(0, 0.085, 0), "chrome", lever)
		ball(0.024, Vector3(0, 0.185, 0), ["#c8452f r0.3", "#d9a441 r0.3", "#2fa39b r0.3", "#ecdcb6 r0.3", "#e06a86 r0.3"][i], lever)
		_levers.append(lever)
		box(Vector3(0.05, 0.006, 0.17), Vector3(x, 0.982, 0.03), "#17130f r0.5").basis = slope
		_lamps.append(ball(0.021, Vector3(x, 1.065, -0.17), DARK))
		var label := words(NAMES[i].to_upper(), 0.026, Vector3(x, 0.945, 0.19), Color("17130f"), "sign")
		label.basis = slope * Basis(Vector3.RIGHT, -PI / 2.0)
		label.shaded = true
	_score = words("", 0.034, Vector3(0, 1.066, -0.2), Color("4fe3e0") * 1.6, "neon")
	_score.position.y = 1.13
	_station = station("Work the mermaid", "", Vector3(1.3, 0.4, 0.62), Vector3(0, 1.05, 0.02), Vector3(0.05, 1.72, 1.02), Vector3(0.18, 1.62, -1.8))
	_station.field_of_view = 78.0
	_station.began.connect(_sit)
	_station.finished.connect(_stand)
	_station.pressed.connect(_on_pressed)
	_music = loop("casino_pool_waltz", Vector3(0, 1.8, -0.4), -5.0, 20.0)
	_voice = Voice.add_to(self, Vector3(0, 2.4, 0.5), -2.0)
	remember()
	set_process(false)
	CasinoPoolWet.only_near(self, 9.0)


func mermaid() -> CasinoPoolMermaid:
	if _mermaid == null:
		for other: Node in get_parent().get_children():
			if other is CasinoPoolMermaid:
				_mermaid = other as CasinoPoolMermaid
	return _mermaid


func _sit() -> void:
	Captions.offer(self, NAMES)
	_station.say_hint("[1] to [5]  Pull a lever     [Space]  Start the show")


func _stand() -> void:
	Captions.offer(self, [])
	if playing:
		_stop()
		Captions.say(self, "The music stops. She finishes the turn anyway, and goes back to her clam.", 4.0)
	if mermaid() != null:
		mermaid().rest()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not playing:
		start_show()
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < NAMES.size():
		pull(picked)


func pull(i: int) -> void:
	var tween := create_tween()
	tween.tween_property(_levers[i], "rotation:x", 0.7, 0.12)
	tween.tween_property(_levers[i], "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK)
	sound("casino_pool_lever", _levers[i].position, -8.0, 0.94 + i * 0.03)
	if playing:
		if cue < 0:
			return # Too early or too late. She waits for the music.
		var right := i == cue
		var wanted := cue
		_end_cue()
		if right:
			hits += 1
			mermaid().perform(NAMES[i].to_lower())
			sound("casino_pool_cue", Vector3(0, 1.1, 0), -12.0, 1.0 + hits * 0.03)
		else:
			mermaid().perform(NAMES[wanted].to_lower())
			Captions.say(self, "She does %s instead. She knows the show." % ["the swim", "the loop", "the wave", "the bubbles", "the kiss"][wanted], 2.5)
		_show_score()
	elif mermaid() != null:
		mermaid().perform(NAMES[i].to_lower())


func start_show() -> void:
	playing = true
	hits = 0
	cue = -1
	_asked = 0
	_clock = 0.0
	_music.play()
	_voice.speak("casino_pool/show_start")
	_station.say_hint("Pull the lever under the lamp that lights")
	_show_score()
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	if cue >= 0:
		_cue_since += delta
		if _cue_since > ANSWER:
			_end_cue()
	elif _asked < CUES and _clock >= FIRST_CUE + _asked * CUE_EVERY:
		_ask()
	if _clock >= SHOW_SECONDS:
		_finish_show()


func _ask() -> void:
	cue = randi_range(0, 4)
	if cue == _last_cue:
		cue = (cue + randi_range(1, 4)) % 5
	_last_cue = cue
	_asked += 1
	_cue_since = 0.0
	_lamps[cue].material_override = Blocks.material(LIT)
	_lamps[cue].scale = Vector3.ONE * 1.35


func _end_cue() -> void:
	if cue >= 0:
		_lamps[cue].material_override = null
		_lamps[cue].scale = Vector3.ONE
	cue = -1


func _show_score() -> void:
	_score.text = "%d OF %d" % [hits, CUES] if playing or shows > 0 else ""


func _stop() -> void:
	_end_cue()
	playing = false
	_music.stop()
	set_process(false)


func _finish_show() -> void:
	_stop()
	shows += 1
	best = maxi(best, hits)
	sound("casino_pool_applause", Vector3(0, 1.8, 2.0), -6.0)
	var tips := hits * 2 + (20 if hits == CUES else 0)
	Casino.pay(self, tips)
	var casino := Casino.of(self)
	if casino != null:
		casino.tell(&"won", {"id": "mermaid", "by": tips})
	_voice.speak("casino_pool/show_perfect" if hits == CUES else "casino_pool/show_good" if hits >= 6 else "casino_pool/show_poor")
	_show_score()
	mermaid().perform("kiss")
	if _station.in_use():
		_station.say_hint("%d of %d cues, and %d in tips.     [Space]  Again" % [hits, CUES, tips])


func capture() -> Dictionary:
	return {"best": best, "shows": shows, "hits": hits}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", best))
	shows = int(state.get("shows", shows))
	hits = int(state.get("hits", hits))
	_show_score()
