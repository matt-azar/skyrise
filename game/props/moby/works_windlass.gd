class_name MobyWorksWindlass
extends Prop
## The windlass. Heave when the handspike is up, which is on every second beat of the
## shanty, and the chain comes in a pawl at a time until the anchor is up.
##
## The shanty is "Sally Brown", in the words Captain Marryat heard at a windlass in 1837.
## The origin is on the deck under the barrel, which lies across the ship. +X is forward.

const BEAT := 1.0 ## Seconds from heave to heave. tools/audio/moby_works.py has the same.
const INTRO := 4.0
const LONG := 52.0 ## Seconds in the shanty.
const NEAR_ENOUGH := 0.24
const HEAVES := 30 ## To bring the anchor up.
const TURN := TAU / 9.0
const AXLE := Vector3(0, 0.5, 0)
const REST := 0.95 # How far back the handspikes lie when nobody heaves.
const LINKS := 118
const PITCH := 0.068
const WORDS: Array[String] = [
	"“Sally Brown—oh! my dear Sally.”", "“Oh! Sally Brown.”", "“Sally Brown, of Buble Alley.”", "“Oh! Sally Brown.”",
	"“Seven years I courted Sally.”", "“Oh! Sally Brown.”", "“Seven more of shilley-shally.”", "“Oh! Sally Brown.”",
	"“I went to town to get some toddy.”", "“Oh! Sally Brown.”", "“'Twasn't fit for any body.”", "“Oh! Sally Brown.”",
]

var hove := 0 ## Heaves that told.
var up := false
var desk: PropStation

var _barrel: Node3D
var _spikes: Node3D
var _chain: MultiMeshInstance3D
var _path: Array[Vector3] = []
var _reach: Array[float] = []
var _turned := 0.0
var _shown := 0.0
var _clock := 0.0
var _heaved := -1 # The last beat heaved on.
var _pull := 0.0 # 1 just after a heave.
var _line := -1
var _song: AudioStreamPlayer3D
var _mouth: Voice
var _down: Interactable


func _ready() -> void:
	remember()
	_barrel = pivot(AXLE)
	var body := MobyWorksMold.new()
	var side: Array[Vector2] = []
	for i: int in 8:
		side.append(Vector2(sin(TAU * (i + 0.5) / 8.0), cos(TAU * (i + 0.5) / 8.0)) * 0.235)
	body.prism(side, 1.9, Vector3.ZERO, "moby_beam_loose")
	for z: float in [-0.93, -0.3, 0.3, 0.93]:
		body.rod(0.245, 0.05, Vector3(0, 0, z), MobyWorksThings.IRON, Vector3(90, 0, 0), 16)
	for i: int in 16: # The ratchet the pawl drops into.
		var angle := TAU * i / 16.0
		body.box(Vector3(0.05, 0.05, 0.08), Vector3(sin(angle) * 0.25, cos(angle) * 0.25, 0), MobyWorksThings.IRON, Vector3(0, 0, -rad_to_deg(angle) + 20))
	for i: int in 8: # Holes for the handspikes, and whelps where the chain bites.
		var angle := TAU * i / 8.0
		for z: float in [-0.78, 0.62, 0.78]:
			body.box(Vector3(0.075, 0.012, 0.075), Vector3(sin(angle) * 0.2175, cos(angle) * 0.2175, z), "#0d0a08 r1", Vector3(0, 0, -rad_to_deg(angle)))
		body.box(Vector3(0.05, 0.03, 0.5), Vector3(sin(angle) * 0.225, cos(angle) * 0.225, -0.5), "#4b3a2a r0.7", Vector3(0, 0, -rad_to_deg(angle)))
	part(body.mesh(), Vector3.ZERO, _barrel)
	_spikes = pivot(AXLE)
	var spikes := MobyWorksMold.new()
	for z: float in [0.62, 0.78]:
		var tip := 0.05 if z > 0.7 else 0.0
		spikes.lathe([Vector2(0, 0.17), Vector2(0.03, 0.17), Vector2(0.034, 0.4), Vector2(0.024, 0.9), Vector2(0.021, 1.22 + tip), Vector2(0.015, 1.25 + tip), Vector2(0, 1.25 + tip)], Vector3(0, 0, z), "#7c6242 r0.55", Vector3.ZERO, 10)
	part(spikes.mesh(), Vector3.ZERO, _spikes)
	_make_chain()
	desk = station("Heave up the anchor", "", Vector3(0.75, 0.5, 0.4), Vector3(-0.62, 0.98, 0.7), Vector3(-1.45, 1.52, 0.32), Vector3(0.35, 0.62, -0.2))
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			heave())
	_down = handle("Let go the anchor", Vector3(0.75, 0.5, 0.4), Vector3(-0.62, 0.98, 0.7), func(_player: Player) -> void: let_go())
	_song = loop("moby_works_shanty", Vector3(-0.6, 1.3, 0), 0.0, 24.0)
	_mouth = Voice.add_to(self, Vector3(-0.4, 1.6, -0.8))
	_show()


## A chain from the bow's hawse-pipe, twice round the barrel and down to its locker.
func _make_chain() -> void:
	_path = [Vector3(3.45, 0.34, -2.1), Vector3(3.2, 0.12, -1.95), Vector3(2.7, 0.045, -1.7), Vector3(1.4, 0.045, -0.95), Vector3(0.85, 0.12, -0.74), Vector3(0.45, 0.42, -0.71)]
	for i: int in 47:
		var angle := 0.55 + i * TAU / 20.0
		_path.append(AXLE + Vector3(cos(angle) * 0.285, sin(angle) * 0.285, lerpf(-0.7, -0.33, i / 46.0)))
	_path.append_array([Vector3(-0.42, 0.42, -0.31), Vector3(-0.45, 0.1, -0.3), Vector3(-0.45, -0.1, -0.3)] as Array[Vector3])
	_reach = [0.0]
	for i: int in range(1, _path.size()):
		_reach.append(_reach[-1] + _path[i].distance_to(_path[i - 1]))
	var ring: Array[Vector3] = []
	for i: int in 13:
		var angle := TAU * i / 12.0
		ring.append(Vector3(cos(angle) * 0.026, 0, sin(angle) * 0.026 + signf(sin(angle)) * 0.018 * (1.0 if absf(sin(angle)) > 0.01 else 0.0)))
	var link := MobyWorksMold.new()
	link.tube(ring, 0.0115, "#33302c r0.55 m0.6", 5)
	_chain = MultiMeshInstance3D.new()
	_chain.multimesh = MultiMesh.new()
	_chain.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_chain.multimesh.mesh = link.mesh()
	_chain.multimesh.instance_count = LINKS
	_chain.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_chain.visibility_range_end = 20.0
	add_child(_chain)
	_lay_chain(0.0)


func _lay_chain(along: float) -> void:
	var shift := fposmod(along, PITCH * 2.0)
	var k := 0
	for i: int in LINKS:
		var at := i * PITCH + shift
		while k < _reach.size() - 2 and _reach[k + 1] < at:
			k += 1
		if at > _reach[-1]:
			_chain.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), _path[-1]))
			continue
		var way := (_path[k + 1] - _path[k]).normalized()
		var spot := _path[k] + way * (at - _reach[k])
		var turned := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)
		_chain.multimesh.set_instance_transform(i, Transform3D(turned * Basis(Vector3.BACK, PI / 4.0 + PI / 2.0 * (i % 2)), spot))


func _begin() -> void:
	_clock = 0.0
	_heaved = -1
	_line = -1
	_pull = 0.0
	_song.play()
	desk.say_hint("Wait for the word, then [Space] each time the handspikes are up     [Esc]  Leave")
	Captions.say(self, "“Man the capstan! Blood and thunder!—jump!”")


func _stop() -> void:
	_song.stop()
	if is_inside_tree() and not up:
		Captions.hush(self)
	_show()


## The heave nearest to now, counting from 0. Negative while the concertina is still playing in.
func beat() -> int:
	return roundi((_clock - INTRO) / BEAT)


## How far now is from it, in seconds.
func off_beat() -> float:
	return absf(_clock - INTRO - beat() * BEAT)


func heave() -> void:
	var now := beat()
	if now < 0 or up:
		return
	if off_beat() > NEAR_ENOUGH or now == _heaved:
		sound("moby_works_slip", AXLE, -4.0)
		if _mouth.line.is_empty():
			_mouth.speak("moby_works/slip")
		return
	_heaved = now
	hove += 1
	_pull = 1.0
	_turned += TURN
	sound("moby_works_pawl_%d" % (hove % 3), Vector3(0.2, 0.7, 0))
	sound("moby_works_chain", Vector3(0.6, 0.3, -0.7), -6.0, randf_range(0.93, 1.05))
	if hove >= HEAVES:
		_anchor_up()
	elif hove == HEAVES - 6:
		desk.say_hint("She's nearly up. Heave!     [Space]")
	elif hove == 3:
		desk.say_hint("[Space]  Heave on the word     [Esc]  Leave")


func _anchor_up() -> void:
	up = true
	create_tween().tween_property(_song, "volume_db", -40.0, 1.6)
	sound("moby_works_anchor_up", Vector3(3.4, 0, -2.4))
	_mouth.speak("moby_works/chorus_done")
	Pequod.enter(self, "capstan")
	desk.say_hint("")
	await get_tree().create_timer(3.2).timeout
	if desk.in_use():
		desk.leave()
	_song.stop()
	_song.volume_db = 0.0
	_show()


func let_go() -> void:
	up = false
	hove = 0
	sound("moby_works_anchor_down", Vector3(2.4, 0.3, -1.6))
	create_tween().tween_property(self, "_turned", _turned - TAU * 3.0, 2.8).set_trans(Tween.TRANS_SINE)
	Captions.say(self, "Down it goes. Christmas can have her one more night.")
	_show()


func _show() -> void:
	# They are in the same place, and even a disabled one would hide the other.
	desk.enabled = not up
	desk.collision_layer = 0 if up else Interactable.LAYER
	_down.enabled = up
	_down.collision_layer = Interactable.LAYER if up else 0


func _process(delta: float) -> void:
	if desk.in_use():
		_clock += delta
		if _clock >= LONG and not up:
			_clock -= LONG
			_heaved = -1
			_line = -1
			_song.play()
		var line := floori((_clock - INTRO + 0.05) / 4.0)
		if line != _line and line >= 0 and not up:
			_line = line
			Captions.say(self, WORDS[line % WORDS.size()], 3.6)
	elif _shown == _turned:
		return
	_pull = move_toward(_pull, 0.0, delta * 1.6)
	var ready := 0.0
	if desk.in_use() and not up:
		ready = clampf((_clock - INTRO + BEAT) / BEAT, 0.0, 1.0) * (0.72 + 0.28 * cos((_clock - INTRO) / BEAT * TAU))
	_shown = lerpf(_shown, _turned, 1.0 - exp(-13.0 * delta))
	if absf(_shown - _turned) < 0.002:
		_shown = _turned
	_barrel.rotation.z = _shown
	_spikes.rotation.z = lerpf(REST, 0.05, ready) + 0.55 * _pull
	_lay_chain(_shown * 0.285)


func capture() -> Dictionary:
	return {"up": up, "hove": hove}


func restore(state: Dictionary) -> void:
	up = bool(state.get("up", up))
	hove = int(state.get("hove", hove))
	_show()
