extends Prop
## The sound effects table. A silent reel runs on the screen, the player makes
## its sounds with the six things on the table, and then it runs again with the
## sounds they made. Every take is a good take.

enum State { READY, TAKE, PLAYBACK }

const SOURCE := &"foley"
## Left to right on the table, played by keys 1 to 6.
const PROPS: Array[String] = ["shoes", "door", "bell", "keys", "bowl", "sheet"]
const NEAR := 0.35 # How close in seconds counts as on the mark.
const COUNT_IN := 1.6

var state := State.READY
var reel := 0
## For each reel, the last take: [[seconds, prop], ...].
var takes: Array = [[], [], []]
## Marks met in the last take, from 0 to 1.
var landed := 0.0
var time := 0.0

var _film: NightPorter
var _props: Array[TvFoleyProp] = []
var _station: PropStation
var _voice: Voice
var _motor: AudioStreamPlayer3D
var _met: Dictionary[int, bool] = {}
var _played := 0
var _red := StandardMaterial3D.new()


func _ready() -> void:
	remember()
	add_to_group(&"tv_foley_stage")
	_film = NightPorter.new()
	TvNet.of(self).add_picture(SOURCE, "Cartoon", _film)
	for i: int in PROPS.size():
		var thing := TvFoleyProp.make(PROPS[i])
		var x := (i - 2.5) * 0.42
		thing.position = Vector3(x, 0.835, -0.02 + absf(x) * 0.08)
		add_child(thing)
		_props.append(thing)
		var tag := NightPorter.tint_of(i + 1)
		cylinder(0.034, 0.006, Vector3(x, 0.838, 0.25), "#" + tag.to_html(false) + " r0.4")
		var number := words(str(i + 1), 0.05, Vector3(x, 0.8425, 0.25), NightPorter.CREAM, "round")
		number.rotation = Vector3(-PI / 2.0, 0, 0)
	_red.albedo_color = Color("#4a1410")
	_red.emission = Color("#ff3a24")
	_red.emission_energy_multiplier = 3.0
	rounded(Vector3(0.3, 0.12, 0.05), 0.015, Vector3(0, 0.62, 0.36), "#14213d r0.3")
	var lens := BoxMesh.new()
	lens.size = Vector3(0.26, 0.08, 0.01)
	lens.material = _red
	part(lens, Vector3(0, 0.62, 0.386))
	words("RECORDING", 0.04, Vector3(0, 0.62, 0.393), NightPorter.CREAM, "bold")
	_voice = Voice.add_to(self, Vector3(0, 2.6, -3.0), -4.0)
	_voice.earshot = 12.0
	_motor = loop("loop_tv_foley_projector", Vector3(0, 1.1, 2.6), -20.0, 12.0)
	_station = station("Make the sounds for the cartoon", "", Vector3(2.5, 0.12, 0.3), Vector3(0, 0.82, 0.32), Vector3(0, 1.6, 1.02), Vector3(0, 1.02, -2.0))
	_station.field_of_view = 78.0
	_station.began.connect(_describe)
	_station.finished.connect(func() -> void:
		if state == State.TAKE:
			_stop())
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"reel": reel, "takes": takes.duplicate(true)}


func restore(saved: Variant) -> void:
	reel = int(saved.reel)
	takes = (saved.takes as Array).duplicate(true)
	_show()


func roll() -> void:
	_run(State.TAKE)
	_film.hits.clear()
	_met.clear()
	takes[reel] = []
	_voice.speak("tv_dressing/foley_roll")


## Runs the reel with the last take. Returns false if there is none.
func play_back() -> bool:
	if (takes[reel] as Array).is_empty() or state == State.TAKE:
		return false
	_run(State.PLAYBACK)
	return true


## Plays one of the six, and records it during a take.
func hit(which: int) -> void:
	_props[which].strike()
	if state != State.TAKE:
		return
	(takes[reel] as Array).append([snappedf(time, 0.01), which + 1])
	var cues: Array = NightPorter.REELS[reel].cues
	var best := -1
	for i: int in cues.size():
		if int(cues[i][1]) == which + 1 and not _met.has(i) and absf(float(cues[i][0]) - time) < NEAR \
				and (best < 0 or absf(float(cues[i][0]) - time) < absf(float(cues[best][0]) - time)):
			best = i
	if best >= 0:
		_met[best] = true
	_film.hits.append([time, which + 1, best >= 0])


func stop() -> void:
	_stop()


## Kind words for a share of the marks met.
static func note(share: float, sounds: int) -> String:
	if sounds == 0:
		return "A silent picture. Some of the best ones are."
	if share >= 0.9:
		return "Every sound landed. You could walk around in it."
	if share >= 0.6:
		return "Lovely. He sounds as if he is really there."
	if share >= 0.3:
		return "Nice touch. He waited for you once or twice."
	return "Very modern. Nobody has ever heard it done like that."


func _run(now: State) -> void:
	state = now
	time = -COUNT_IN
	_played = 0
	_motor.play()
	_show()


func _stop() -> void:
	state = State.READY
	_motor.stop()
	_voice.quiet()
	_show()


func _show() -> void:
	_film.reel = reel
	_film.time = -1.0 if state == State.READY else time
	_film.guided = state == State.TAKE
	_film.label = ["", "TAKE", "PLAYBACK"][state]
	_red.emission_enabled = state == State.TAKE
	_describe()


func _describe() -> void:
	if not _station.in_use():
		return
	match state:
		State.READY:
			_station.say_hint("[1]-[6]  Play      [Space]  Roll film      [A] [D]  Reel %d, %s%s      [Esc]  Step away" % [
					reel + 1, NightPorter.REELS[reel].title, "      [Q]  Hear your take" if not (takes[reel] as Array).is_empty() else ""])
		State.TAKE:
			_station.say_hint("[1]-[6]  Play each sound as its mark reaches the ring      [Q]  Stop")
		State.PLAYBACK:
			_station.say_hint("[Q]  Stop      [Esc]  Step away")


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0 and which < PROPS.size():
		hit(which)
	elif event.is_action_pressed(&"extra"):
		if state != State.READY:
			_stop()
		else:
			play_back()
	elif state == State.READY and event.is_action_pressed(&"fire"):
		roll()
	elif state == State.READY and (event.is_action_pressed(&"right") or event.is_action_pressed(&"left")):
		reel = posmod(reel + (1 if event.is_action_pressed(&"right") else -1), NightPorter.REELS.size())
		sound("tv_star_key", Vector3(0, 0.9, 0), -10.0)
		_show()


func _process(delta: float) -> void:
	if state == State.READY:
		return
	time += delta
	_film.time = maxf(time, 0.0)
	if state == State.PLAYBACK:
		var take: Array = takes[reel]
		while _played < take.size() and float(take[_played][0]) <= time:
			_props[int(take[_played][1]) - 1].strike()
			_played += 1
	if time < float(NightPorter.REELS[reel].length):
		return
	if state == State.TAKE:
		landed = _met.size() / float((NightPorter.REELS[reel].cues as Array).size())
		if (takes[reel] as Array).is_empty():
			_stop()
			Captions.say(self, note(0.0, 0))
		else:
			_run(State.PLAYBACK)
			_voice.speak("tv_dressing/foley_back")
	else:
		_stop()
		if _near():
			Captions.say(self, note(landed, (takes[reel] as Array).size()), 6.0)


func _near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < 9.0
