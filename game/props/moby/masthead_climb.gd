class_name MobyMastheadClimb
extends Prop
## Up the Pequod's mainmast: by the ratlines to the main top, and on to the masthead
## to stand a watch. The origin is on the deck at the middle of the mast.

enum Stage {NONE, CLIMBING, WATCHING}

const TOP := 4.6 # The main top, above the deck.
const EYE := 1.67
const REACH := 0.4 # Metres climbed with each hand.
const SPEED := 1.25
const STILL := 24.0 # Seconds without moving before the reverie begins.
const DEEP := 26.0 # Seconds it takes to go all the way under.
const NEAR := 0.24 # How far off, in radians, a call still counts.
const GLASS := 11.0 # Degrees, through the spyglass.
const NAMES: Array[String] = ["Sperm whale", "Right whale", "Fin-back"]
const KEYS: Array[String] = ["sperm", "right", "fin"]
const CLIMB_HINT := "[W]  Up      [S]  Down      [Esc]  Give it up"
const WATCH_HINT := "[Mouse]  Look      [Space]  Sing out      [Q]  Spyglass      [Esc]  Come down"
const WATCH := 0.8 # To the southwest, where the river is. Radians from south.
const HERE := &"masthead"

var stage := Stage.NONE
var spyglass := false
## From 0 to 1: how far the reverie has gone.
var reverie := 0.0
var whales: MobyMastheadWhales
var perches: Dictionary[StringName, MobyMastheadPerch] = {}

var _perch: MobyMastheadPerch
var _path: Curve3D
var _along := 0.0
var _wanted := 1.0
var _eyes: Node3D
var _marks: Dictionary[StringName, Node3D] = {}
var _wind: AudioStreamPlayer3D
var _waves: AudioStreamPlayer3D
var _voice: Voice
var _deck: Voice
var _ring: CanvasLayer
var _tube: MeshInstance3D
var _time := 0.0
var _asking := -1
var _asked := 0.0
var _warned := 0
var _paths: Dictionary[StringName, Curve3D] = {}


func _ready() -> void:
	_eyes = pivot(Vector3(0, TOP + EYE, 0.6))
	_eyes.process_priority = -2
	for side: StringName in [&"north", &"south"]:
		var s := -1.0 if side == &"north" else 1.0
		_paths[side] = _curve([Vector3(-1.1, EYE, s * 2.95), Vector3(-1.95, 2.0, s * 3.35), Vector3(-1.55, 2.35, s * 3.45), Vector3(-0.92, 2.6, s * 3.25), Vector3(-0.6, 4.76, s * 1.32), Vector3(-0.5, 5.5, s * 1.22), Vector3(-0.48, TOP + EYE, s * 0.62)])
		_marks[side] = _mark(Vector3(-1.1, 0, s * 2.85), 0.0 if s < 0.0 else PI)
		_marks[StringName(side + "_top")] = _mark(Vector3(-0.48, TOP, s * 0.62), PI if s < 0.0 else 0.0)
		# Two places to take hold: the foot of the shrouds, and where they come up over the rim.
		_add(side, "Climb the rigging", CLIMB_HINT, Vector3(1.4, 1.4, 0.4), Vector3(-0.9, 1.7, s * 3.6))
		_add(StringName(side + "_top"), "Climb down to the deck", CLIMB_HINT, Vector3(0.8, 0.8, 0.5), Vector3(-0.6, TOP + 0.45, s * 0.92))
	_paths[&"masthead"] = _curve([Vector3(-0.48, TOP + EYE, 0.62), Vector3(-0.25, TOP + EYE + 0.35, 0.64), Vector3(0.15, 7.6, 0.72), Vector3(0.36, 8.5, 0.7)])
	_add(&"masthead", "Climb to the masthead", WATCH_HINT, Vector3(0.5, 1.5, 0.5), Vector3(0.33, TOP + 1.75, 0))
	_fence()
	_furnish()
	whales = MobyMastheadWhales.new()
	whales.name = "Whales"
	add_child(whales)
	_wind = loop("loop_moby_masthead_wind", Vector3(0, 7.5, 0), -8.0, 12.0)
	_waves = loop("loop_moby_masthead_reverie", Vector3(0, 8.2, 0), -60.0, 30.0)
	_voice = Voice.add_to(self, Vector3(0, 8.4, 0.4), 2.0)
	_deck = Voice.add_to(self, Vector3(-5, 1.2, 0), -4.0)
	_deck.earshot = 20.0
	set_process(false)


func _add(id: StringName, prompt: String, hint: String, space: Vector3, at: Vector3) -> void:
	var made := MobyMastheadPerch.make(self, prompt, hint, space, at, _eyes)
	made.name = String(id).to_pascal_case()
	made.turn_limit = Vector2(172, 80)
	if String(id).begins_with("south"): # Its front is where people stand.
		made.rotation.y = PI
	made.began.connect(_begin.bind(id))
	made.finished.connect(_finish)
	made.pressed.connect(_pressed)
	perches[id] = made


func _mark(at: Vector3, yaw: float) -> Node3D:
	var mark := pivot(at)
	mark.rotation.y = yaw
	return mark


static func _curve(points: Array[Vector3]) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.05
	for i: int in points.size():
		var pull := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * 0.17
		curve.add_point(points[i], -pull, pull)
	return curve


func is_warned() -> bool:
	return _warned > 0


## How high the player's eyes are above the deck.
func height() -> float:
	return _eyes.position.y


func _begin(id: StringName) -> void:
	_perch = perches[id]
	_time = 0.0
	stage = Stage.CLIMBING
	var down := String(id).ends_with("_top")
	_path = _paths[StringName(String(id).trim_suffix("_top"))]
	_along = _path.get_baked_length() if down else 0.0
	_wanted = 1.0
	_place(0.0)
	_wind.play()
	sound("moby_masthead_hand", _eyes.position, -6.0)
	set_process(true)


func _finish() -> void:
	stage = Stage.NONE
	set_process(false)
	_show_glass(false)
	_wind.stop()
	_waves.stop()
	whales.unwatch(_eyes)
	reverie = 0.0
	_perch.field_of_view = 0.0
	if _asking >= 0:
		_asking = -1
		Captions.offer(self, [])


func _process(delta: float) -> void:
	_time += delta
	match stage:
		Stage.CLIMBING:
			_climb(delta)
		Stage.WATCHING:
			_watch(delta)


func _climb(delta: float) -> void:
	var up := -_perch.stick().y
	if _perch == perches[&"masthead"]: # Only a few holds, and nobody turns back here.
		up = 1.0
	elif _time < 0.5:
		up = 0.0
	var pull := 0.22 + 0.78 * absf(sin(_along / REACH * PI))
	var before := floori(_along / REACH)
	_along += up * delta * SPEED * pull * (1.5 if Input.is_action_pressed(&"sprint") else 1.0)
	if floori(_along / REACH) != before:
		sound("moby_masthead_hand" if before % 2 == 0 else "moby_masthead_step", _eyes.position + Vector3.DOWN * (0.0 if before % 2 == 0 else 1.2), -5.0, randf_range(0.9, 1.1))
		if before % 5 == 3:
			sound("moby_masthead_creak", _eyes.position, -10.0, randf_range(0.8, 1.1))
	var most := _path.get_baked_length()
	var top := String(_perch.name).ends_with("Top") or _perch == perches[&"masthead"]
	if _along >= most and (up > 0.0 or not top):
		_along = most
		if _perch == perches[&"masthead"]:
			_start_watch()
		else:
			_perch.arrive(_marks[_side() + "_top"])
		return
	if _along <= 0.0 and up < 0.0:
		_perch.arrive(_marks[_side()])
		return
	_along = clampf(_along, 0.0, most)
	_place(delta)


func _side() -> String:
	return "north" if String(_perch.name).begins_with("North") else "south"


## Puts the eyes on the path: outward over the bulwark, then round to face the ropes.
func _place(_delta: float) -> void:
	var most := _path.get_baked_length()
	var t := _along / most
	_eyes.position = _path.sample_baked(_along)
	var hand := sin(_along / REACH * PI) * (1.0 if floori(_along / REACH) % 2 == 0 else -1.0)
	var sway := Vector2(sin(_time * 0.9), sin(_time * 0.61 + 1.0)) * t
	var yaw := PI
	var tip := 0.1
	if _path != _paths[&"masthead"]:
		var north := _path == _paths[&"north"]
		# From facing outboard on the deck, by way of the ship's bow, to facing the mast.
		var turn := smoothstep(0.06, 0.4, t) * PI
		yaw = (0.0 - turn) if north else (PI + turn)
		tip = lerpf(0.05, 0.62, smoothstep(0.2, 0.45, t)) * (1.0 - smoothstep(0.7, 1.0, t))
	else:
		tip = 0.5 * sin(PI * t)
		yaw = PI - WATCH * smoothstep(0.3, 1.0, t)
	_eyes.position += Vector3(sway.x * 0.03, 0, sway.y * 0.05)
	_eyes.basis = Basis.from_euler(Vector3(tip + absf(hand) * 0.02, yaw, hand * 0.03 + sway.y * 0.025))


func _start_watch() -> void:
	stage = Stage.WATCHING
	_time = 0.0
	_warned = 0
	reverie = 0.0
	whales.watch(_eyes)
	_perch.say_hint(WATCH_HINT)
	_waves.volume_db = -60.0
	_waves.play()
	sound("moby_masthead_creak", _eyes.position, -6.0)


func _watch(delta: float) -> void:
	if _asking < 0 and _perch.stillness() > STILL:
		reverie = minf(1.0, reverie + delta / DEEP)
	elif reverie > 0.0:
		_wake()
	_waves.volume_db = lerpf(-30.0, -4.0, reverie) if reverie > 0.0 else -60.0
	# The masthead goes round in a slow circle, and wider the longer nobody minds it.
	var wide := 0.05 + 0.5 * reverie * reverie
	var tilt := 0.014 + 0.17 * reverie * reverie
	var a := _time * 0.62
	_eyes.position = _path.sample_baked(_path.get_baked_length()) + Vector3(sin(a * 0.7) * wide * 0.4, -0.12 * reverie, cos(a) * wide * 0.5)
	_eyes.basis = Basis.from_euler(Vector3(sin(a * 0.7 + 0.6) * tilt * 0.5, PI - WATCH, sin(a) * tilt))
	var wanted := GLASS if spyglass else 0.0
	if wanted > 0.0:
		_perch.field_of_view = lerpf(_perch.field_of_view if _perch.field_of_view > 0.0 else Settings.field_of_view, wanted, 1.0 - exp(-9.0 * delta))
	else:
		_perch.field_of_view = 0.0 if reverie <= 0.0 else Settings.field_of_view + 14.0 * reverie * reverie
	if reverie > 0.12 and _warned == 0:
		_warned = 1
		_voice.speak("moby_masthead/no_life")
	elif reverie > 0.62 and _warned == 1:
		_warned = 2
		_voice.speak("moby_masthead/move")
	elif reverie >= 1.0:
		PierSeat.Blink.over(_perch.player)
		_wake()
	if _asking >= 0:
		_asked += delta
		if _asked > 25.0:
			_answer(-1)


## The identity comes back.
func _wake() -> void:
	var deep := reverie
	reverie = 0.0
	_perch._since = 0.0
	if deep > 0.12:
		sound("moby_masthead_gasp", _eyes.position, -4.0)
		_voice.speak("moby_masthead/heed")
	_warned = 0


func _pressed(event: InputEvent) -> void:
	if stage != Stage.WATCHING:
		return
	if _asking >= 0:
		var choice := Captions.picked(event)
		if choice >= 0 and choice < NAMES.size():
			_answer(choice)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"extra") or event.is_action_pressed(&"use_held"):
		_show_glass(not spyglass)
	elif event.is_action_pressed(&"fire") and _perch.is_held() and _asking < 0:
		hail()


func _show_glass(now: bool) -> void:
	if spyglass == now:
		return
	spyglass = now
	if now:
		sound("moby_masthead_spyglass", _eyes.position, -8.0)
		_ring = MobyMastheadKit.eyepiece(self)
	elif _ring != null:
		_ring.queue_free()
		_ring = null


## True if a whale is up and near enough to the middle of the view.
func sees() -> bool:
	if not whales.is_up() or whales.called:
		return false
	var way := (whales.where() - _perch.view.global_position).normalized()
	return way.angle_to(-_perch.view.global_basis.z) < (deg_to_rad(GLASS) * 0.75 if spyglass else NEAR)


func hail() -> void:
	if not sees():
		_deck.speak("moby_masthead/nothing_%d" % (randi() % 3 + 1))
		return
	var ship := Pequod.of(self)
	_voice.speak("moby_masthead/blows" if whales.kind != MobyMastheadWhales.Kind.SPIRIT else "moby_masthead/blows_low")
	whales.called = true
	if whales.kind == MobyMastheadWhales.Kind.SPIRIT: # Seen once, and not a second time. The deck says nothing.
		whales.age = maxf(whales.age, whales.STAY - 2.0)
		return
	if ship != null:
		ship.tell(&"hailed", {"kind": KEYS[whales.kind]})
	Pequod.enter(self, "lookout")
	fact("moby_hailed")
	_asking = whales.kind
	_asked = 0.0
	await get_tree().create_timer(2.2, false).timeout
	if _asking >= 0 and is_inside_tree():
		_deck.speak("moby_masthead/what_whale")
		Captions.offer(self, NAMES)


func _answer(choice: int) -> void:
	var kind := _asking
	_asking = -1
	Captions.offer(self, [])
	whales.sound_now()
	if choice < 0:
		_deck.speak("moby_masthead/gone")
		return
	if choice != kind:
		_deck.speak("moby_masthead/not_" + KEYS[kind])
		return
	_deck.speak("moby_masthead/is_" + KEYS[kind])
	var ship := Pequod.of(self)
	if ship != null:
		var tally: Dictionary = ship.memory.get_or_add("masthead_tally", {})
		tally[KEYS[kind]] = int(tally.get(KEYS[kind], 0)) + 1
		ship.changed.emit()


## Unseen walls round the top, so nobody steps off it, with a gap where the plank comes in.
func _fence() -> void:
	Blocks.add_shape(self, "TopFloor", Vector3(1.9, 0.1, 1.2), Vector3(0, TOP - 0.05, 0))
	Blocks.add_shape(self, "TopFloor2", Vector3(1.2, 0.1, 1.9), Vector3(0, TOP - 0.05, 0))
	for i: int in 16:
		var a := TAU * i / 16.0
		if absf(sin(a)) < 0.45 and cos(a) < 0.0:
			continue
		var wall := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.46, 1.3, 0.08)
		wall.shape = shape
		wall.position = Vector3(sin(a) * 1.07, TOP + 0.65, cos(a) * 1.07)
		wall.rotation.y = a
		wall.name = "Fence%d" % i
		add_child(wall)


## What the last man left in the top: a tub of slush, a marlinspike on its lanyard and his tea.
func _furnish() -> void:
	var art := BowlingAssembly.new()
	var tar := "#2a2018 r0.8"
	art.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.095, 0.15), Vector2(0.085, 0.15), Vector2(0.075, 0.09), Vector2(0, 0.09)], Vector3(0.66, TOP, 0.45), "#4a3524 r0.75", Vector3.ZERO, 14)
	for y: float in [0.03, 0.115]:
		art.lathe([Vector2(0.08 + y * 0.12, 0), Vector2(0.084 + y * 0.12, 0.004), Vector2(0.085 + y * 0.13, 0.016), Vector2(0.081 + y * 0.13, 0.02)], Vector3(0.66, TOP + y, 0.45), "#26282a r0.6 m0.6", Vector3.ZERO, 14)
	art.cylinder(0.078, 0.004, Vector3(0.66, TOP + 0.1, 0.45), "#b9a983 r0.35")
	art.tube([Vector3(0.6, TOP + 0.02, 0.45), Vector3(0.72, TOP + 0.3, 0.42)], 0.008, "#a88d66 r0.8", 6)
	art.lathe([Vector2(0, 0), Vector2(0.033, 0), Vector2(0.036, 0.075), Vector2(0.032, 0.075), Vector2(0.03, 0.055), Vector2(0, 0.055)], Vector3(0.74, TOP, -0.12), "#7d7f80 r0.45 m0.8", Vector3.ZERO, 14)
	MobyMastheadKit.coil(art, Vector3(0.45, TOP + 0.01, 0.68), 0.13, 4, "#8f7a55 r0.95")
	art.lathe([Vector2(0, 0), Vector2(0.004, 0.02), Vector2(0.011, 0.16), Vector2(0.014, 0.24), Vector2(0.009, 0.25), Vector2(0, 0.25)], Vector3(0.05, TOP + 1.05, 0.215), "#4a4c4e r0.4 m0.8", Vector3(180, 0, 0), 10)
	art.tube([Vector3(0.05, TOP + 1.04, 0.215), Vector3(0.05, TOP + 1.0, 0.2), Vector3(0.05, TOP + 0.98, 0.17)], 0.004, tar, 5)
	part(art.build(), Vector3.ZERO)
