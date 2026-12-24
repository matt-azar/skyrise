class_name MobyMastheadHalyards
extends Prop
## The main halyard and the clewline, belayed to pins on the gallery. Hauling together with
## a gang nobody can see sets the sails, and hauling again furls them.

const BEAT := 0.42 ## Seconds, as in tools/audio/moby_masthead.py.
const PULL := 6 # The beat of each eight on which everybody hauls.
const WINDOW := 0.3
const PULLS := 6
const LINES: Array[String] = [
	"“Haul on the bowline, our bully ship’s a-rolling,”", "“Haul on the bowline, the bowline haul!”",
	"“Haul on the bowline, the fore and main-top bowline,”", "“Haul on the bowline, the bowline haul!”",
]
const HINT := "[Space]  Haul when they shout      [Esc]  Belay"

var is_set := false
var pulls := 0
## Seconds since the song began.
var clock := -1.0

var _station: PropStation
var _tune: AudioStreamPlayer3D
var _voice: Voice
var _rope: Node3D
var _slack: Node3D
var _tail: MeshInstance3D
var _pulled := -1 # The last bar in which the rope was hauled.
var _bar := -1
var _shouted := -1
var _drop := 0.0


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	var oak := "#4a3524 r0.75"
	var bone := "#ddd2b8 r0.5"
	# A pin rail lashed to the balusters, with whale-tooth pins.
	art.rounded(Vector3(1.5, 0.06, 0.13), 0.015, Vector3(0, 0.82, 0), oak)
	for x: float in [-0.62, 0.62]:
		art.box(Vector3(0.09, 0.2, 0.05), Vector3(x, 0.72, 0.02), oak)
	for i: int in 5:
		var x := -0.56 + i * 0.28
		art.lathe([Vector2(0, 0), Vector2(0.01, 0.01), Vector2(0.012, 0.2), Vector2(0.02, 0.24), Vector2(0.022, 0.31), Vector2(0.014, 0.37), Vector2(0, 0.38)], Vector3(x, 0.66, 0), bone, Vector3.ZERO, 10)
		if i in [1, 3]:
			continue
		# Coils hung on the pins, with a turn or two above.
		for k: int in 5:
			var ring: Array[Vector3] = []
			for q: int in 13:
				var a := TAU * q / 12.0
				ring.append(Vector3(x + sin(a) * (0.055 + k * 0.006), 0.66 + cos(a) * (0.17 + (i * 7 + k * 5) % 4 * 0.012), -0.07 - k * 0.016))
			art.tube(ring, 0.009, "#8f7a55 r0.95", 5)
		art.tube([Vector3(x, 0.84, -0.03), Vector3(x + 0.03, 0.92, -0.02), Vector3(x, 0.98, 0.02), Vector3(x - 0.02, 2.4, 0.15), Vector3(x * 0.5, 4.72, 0.5)], 0.009, "#8f7a55 r0.95", 5)
	# The block everything is led through, under the beam.
	art.ball(Vector3(0.12, 0.2, 0.09), Vector3(0.0, 4.6, 0.26), oak)
	art.tube([Vector3(0, 4.7, 0.26), Vector3(0, 5.0, 0.26)], 0.012, "#26282a r0.6 m0.6", 6)
	art.tube([Vector3(0.02, 4.64, 0.3), Vector3(-1.2, 4.5, 2.6), Vector3(-2.6, 4.72, 5.6)], 0.01, "#8f7a55 r0.95", 5)
	part(art.build(), Vector3.ZERO)
	_rope = pivot(Vector3(0, 0, 0.02))
	tube([Vector3(0, -3.4, 0), Vector3(0, 3.66, 0.22)], 0.012, "#a08a62 r0.95", _rope)
	for i: int in 18: # The lay of the rope, so that it can be seen to move.
		cylinder(0.0135, 0.02, Vector3(0, -3.0 + i * 0.37, 0.012 + 0.031 * (i * 0.37 + 0.4)), "#6f5c3d r0.95", _rope)
	_rope.position.y = 0.96
	_rope.hide()
	_slack = pivot(Vector3(0, 0, 0))
	tube([Vector3(0, 0.84, -0.03), Vector3(0.03, 0.92, -0.02), Vector3(0, 1.0, 0.02), Vector3(0, 4.62, 0.24)], 0.012, "#a08a62 r0.95", _slack)
	var heap := BowlingAssembly.new()
	MobyMastheadKit.coil(heap, Vector3.ZERO, 0.17, 5, "#a08a62 r0.95")
	_tail = part(heap.build(), Vector3(0.34, 0.01, -0.12))
	_station = station("Haul on the halyard", HINT, Vector3(0.4, 0.9, 0.3), Vector3(0, 1.15, 0.0), Vector3(0.0, 1.62, -0.72), Vector3(-1.6, 1.75, 5.0))
	MobyMastheadKit.turn_front(_station)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_tune = loop("loop_moby_masthead_shanty", Vector3(-1.0, -2.0, 4.0), -4.0, 40.0)
	_voice = Voice.add_to(self, Vector3(-1, -2.4, 4.0), 1.0)
	_voice.earshot = 0.0 # The words are shown here, with the song's.
	_describe()
	set_process(false)
	var ship := Pequod.of(self)
	if ship != null:
		if ship.is_restored:
			FloorManager.when_complete(_tell)
		else:
			ship.restored.connect(_tell, CONNECT_ONE_SHOT)


func capture() -> Variant:
	return is_set


func restore(state: Variant) -> void:
	is_set = bool(state)
	_describe()
	_tell.call_deferred()


func _tell() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["sails"] = is_set
		ship.tell(&"sails", {"set": is_set})


func _describe() -> void:
	_station.prompt = "Haul on the clewline and furl sail" if is_set else "Haul on the halyard and make sail"


func _begin() -> void:
	pulls = 0
	clock = 0.0
	_pulled = -1
	_bar = -1
	_shouted = -1
	_rope.show()
	_slack.hide()
	_tune.play()
	set_process(true)


func _finish() -> void:
	clock = -1.0
	_tune.stop()
	_rope.hide()
	_slack.show()
	set_process(false)


## Seconds from the nearest shout. Below zero before it.
func off_beat() -> float:
	var long := BEAT * 8
	return fposmod(clock - PULL * BEAT + long / 2.0, long) - long / 2.0


func _process(delta: float) -> void:
	clock += delta
	var bar := floori(clock / (BEAT * 8))
	if bar != _bar:
		_bar = bar
		Captions.say(self, LINES[bar % LINES.size()], BEAT * 8)
	var shout := floori((clock - (PULL - 0.25) * BEAT) / (BEAT * 8))
	if shout > _shouted:
		_shouted = shout
		_voice.speak("moby_masthead/haul_%d" % (shout % 3 + 1))
	_drop = move_toward(_drop, 0.0, delta * 1.4)
	# Hand under hand between pulls, and all the weight on it at the shout.
	_rope.position.y = 0.96 + _drop + 0.02 * sin(clock / BEAT * PI)


func _pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or not _station.is_held() or event.is_echo():
		return
	var off := off_beat()
	var bar := floori((clock - off) / (BEAT * 8))
	if absf(off) > WINDOW or bar == _pulled:
		sound("moby_masthead_slip", Vector3(0, 1.4, 0), -9.0, randf_range(0.9, 1.1))
		_drop = 0.12
		_station.say_hint("With the shout. " + ("Too soon." if off < 0.0 else "Too late."))
		return
	_pulled = bar
	pulls += 1
	_drop = 0.5
	sound("moby_masthead_haul", Vector3(0, 1.6, 0.1), -3.0, 0.92 + pulls * 0.03)
	_station.say_hint("%d more." % (PULLS - pulls) if pulls < PULLS else "Belay!")
	if pulls >= PULLS:
		is_set = not is_set
		_describe()
		_tell()
		sound("moby_masthead_sail_set" if is_set else "moby_masthead_sail_furl", Vector3(-3, 2, 6), 2.0)
		if is_set:
			Pequod.enter(self, "sails")
		fact("moby_sails")
		_tune.stop()
		await get_tree().create_timer(1.1, false).timeout
		if _station.in_use():
			_station.leave()
			_voice.speak("moby_masthead/belay")
			Captions.say(self, Voice.text_of("moby_masthead/belay"), 2.5)
