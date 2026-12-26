class_name AqPlayHand
extends Prop
## A hand on the glass of the kelp tank. Six garibaldi live there, and each comes to the hand
## for a different reason: one when it is still, one when it wanders slowly, one near the sand,
## one high up, one when there is company and one when the fingers drum. A fish that has once
## touched the hand knows it, lights its brass likeness on the rail, and follows from then on.

enum Likes { STILL, SLOW, LOW, HIGH, COMPANY, DRUM }

const GLASS := -0.755 # Where the hand lies, in the prop's own space.
const EYE := Vector3(0, 1.52, 0.2)
const WIDE := 1.75
const LOWEST := 0.6
const HIGHEST := 2.3
const BY_KEYS := 0.55
const SCARY := 1.7 # Meters a second.
const NEAR := 0.24 # A fish this near its place is at the hand.
const TOUCH := 0.7 # And has to stay for this long.
const HINT := "[Mouse] or [W] [A] [S] [D]  Move your hand      [Space]  Drum your fingers"
const DULL := "#a5813f r0.35 m0.4 g0.12"
const LIT := "#ffb45a r0.3 g2.4"
const NAMES: Array[String] = ["IVES", "DELLA", "SARGE", "PEARL", "MILO", "BOSUN"]

## Which of the six know the hand.
var known: Array[bool] = [false, false, false, false, false, false]
var hand_at := Vector2(0, 1.4)

var _station: PropStation
var _tank: Tank
var _fish: Shoal
var _hand: Node3D
var _skin: ShaderMaterial
var _goal := Vector2(0, 1.4)
var _pace := 0.0
var _still := 0.0
var _slow := 0.0
var _drum := 0.0
var _beat := 0.0
var _finger := 0
var _lift := Vector4.ZERO
var _touch: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _plates: Array[MeshInstance3D] = []
var _clock := 0.0
var _scared := 0.0


func _ready() -> void:
	remember()
	_build()
	_station = station("Put your hand on the glass", HINT, Vector3(0.62, 0.5, 0.42), Vector3(0, 0.95, 0), EYE, Vector3(0, 1.45, GLASS))
	_station.field_of_view = 66.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			reach(Vector2(motion.screen_relative.x, -motion.screen_relative.y) * 0.0013 * Settings.mouse_sensitivity)
		elif event.is_action_pressed(&"fire") and not event.is_echo():
			drum())
	_show_known()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_tank = Tank.find(self, "kelp")
		_fish = _tank.get_node_or_null(^"Garibaldi") as Shoal if _tank != null else null)


func capture() -> Dictionary:
	return {"known": known}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("known", [])
	for i: int in known.size():
		known[i] = i < kept.size() and bool(kept[i])
	_show_known()


# --- Building ---

func _build() -> void:
	# Six brass fish on the tilted plate
	var plate := pivot(Vector3(0, 0.985, 0.0))
	plate.rotation.x = deg_to_rad(-52)
	var outline := PackedVector2Array()
	for i: int in 24: # A deep round body with a tail
		var angle := TAU * i / 24.0
		outline.append(Vector2(cos(angle) * 0.031, sin(angle) * 0.021 * (1.0 + 0.15 * cos(angle))))
	var tail := PackedVector2Array([Vector2(-0.024, 0.004), Vector2(-0.044, 0.018), Vector2(-0.038, 0.0), Vector2(-0.044, -0.018), Vector2(-0.024, -0.004)])
	var fin := PackedVector2Array([Vector2(0.012, 0.018), Vector2(-0.006, 0.031), Vector2(-0.022, 0.026), Vector2(-0.02, 0.012)])
	for i: int in 6:
		var at := Vector3(-0.19 + 0.19 * (i % 3), 0.062 - 0.105 * (i / 3), 0.02)
		var art := BowlingAssembly.new()
		art.prism(outline, 0.008, at, "#ffffff r0.3 m0.8")
		art.prism(tail, 0.006, at, "#ffffff r0.3 m0.8")
		art.prism(fin, 0.005, at, "#ffffff r0.3 m0.8")
		var likeness := part(art.build(), Vector3.ZERO, plate)
		likeness.visibility_range_end = 0.0
		_plates.append(likeness)
		var eye := cylinder(0.0032, 0.002, at + Vector3(0.017, 0.006, 0.0052), "#101816 r0.4", plate)
		eye.rotation.x = PI / 2.0
		words(NAMES[i], 0.0155, at + Vector3(0, -0.038, -0.002), Color("ece6d2"), "sign_light", plate)
	words("SIX GARIBALDI", 0.028, Vector3(0, 0.143, 0.0175), Color("d9b46a"), "sign", plate)
	words("EACH COMES TO A HAND IN ITS OWN WAY", 0.0165, Vector3(0, 0.116, 0.0175), Color("ece6d2"), "sign_light", plate)
	_hand = pivot(Vector3(0, 1.4, GLASS))
	_skin = ShaderMaterial.new()
	_skin.shader = preload("res://game/props/aquarium/play_hand.gdshader")
	var sleeve := ShaderMaterial.new()
	sleeve.shader = _skin.shader
	sleeve.set_shader_parameter(&"cloth", 1.0)
	# The hand is modeled palm down and pointing away. Here it stands up, palm to the glass.
	var turned := Node3D.new()
	turned.name = "Turned"
	turned.basis = Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	_hand.add_child(turned)
	PoolModels.add(turned, "hand", _skin)
	PoolModels.add(turned, "sleeve", sleeve)
	_hand.hide()


# --- The hand ---

func _begin() -> void:
	if _fish == null:
		return
	hand_at = Vector2(0, 1.05)
	_goal = Vector2(0, 1.4)
	_still = 0.0
	_slow = 0.0
	_drum = 0.0
	_scared = 0.0
	_touch.fill(0.0)
	_hand.show()
	_fish.minder = _mind
	sound("aquarium_suckers", Vector3(0, 1.3, GLASS), -20.0, 1.3)
	set_process(true)
	fact("aquarium_hand")


func _end() -> void:
	_hand.hide()
	set_process(false)
	if _fish != null:
		_fish.minder = Callable()
		for swimmer: Swimmer in _fish.swimmers:
			swimmer.hurry = 1.0
			if swimmer.doing == Swimmer.Doing.LOOK:
				swimmer.left = minf(swimmer.left, 1.0)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, 1.45, GLASS) - EYE), EYE - _station.position)


func reach(by: Vector2) -> void:
	_goal = Vector2(clampf(_goal.x + by.x, -WIDE, WIDE), clampf(_goal.y + by.y, LOWEST, HIGHEST))


## The fingers come down one after another.
func drum() -> void:
	if _drum <= 0.0:
		_beat = 0.0
		_finger = 0
	_drum = 1.1


func _process(delta: float) -> void:
	_clock += delta
	var stick := _station.stick()
	reach(Vector2(stick.x, -stick.y) * BY_KEYS * delta)
	var before := hand_at
	hand_at = hand_at.lerp(_goal, 1.0 - exp(-10.0 * delta))
	var speed := before.distance_to(hand_at) / maxf(delta, 0.001)
	_pace = lerpf(_pace, speed, 1.0 - exp(-7.0 * delta))
	_still = _still + delta if _pace < 0.05 and _drum <= 0.0 else 0.0
	_slow = minf(_slow + delta, 3.0) if _pace > 0.05 and _pace < 0.6 else maxf(_slow - delta * (0.7 if _pace < 0.6 else 4.0), 0.0)
	_scared = maxf(_scared - delta, 0.0)
	if _pace > SCARY and _scared <= 0.0:
		_scared = 1.5
		_tank.startle(_in_water(0.0))
	_tap(delta)
	_hand.position = Vector3(hand_at.x, hand_at.y, GLASS + 0.02 + minf(_pace, 0.5) * 0.02)
	_hand.rotation.z = clampf(-hand_at.x * 0.22, -0.4, 0.4)
	_skin.set_shader_parameter(&"lift", _lift)
	_meet(delta)
	var look := Vector3(hand_at.x * 0.62, lerpf(1.42, hand_at.y, 0.45), GLASS)
	var eye := EYE + Vector3(hand_at.x * 0.45, (hand_at.y - 1.42) * 0.12, 0)
	_station.aim(global_transform * Transform3D(Basis.looking_at(look - eye), eye))


func _tap(delta: float) -> void:
	_drum = maxf(_drum - delta, 0.0)
	for i: int in 4:
		var up := 0.0
		if _drum > 0.0:
			up = maxf(sin(_clock * 15.0 + i * 1.2), 0.0) * 0.9
		elif _pace > 0.2:
			up = 0.12
		_lift[i] = lerpf(_lift[i], up, 1.0 - exp(-24.0 * delta))
	if _drum > 0.0:
		_beat -= delta
		if _beat <= 0.0:
			_beat = 0.105
			_finger = (_finger + 1) % 4
			sound("button", Vector3(hand_at.x + 0.02 * _finger, hand_at.y + 0.1, GLASS), -20.0, 0.6 + 0.05 * _finger)


# --- The fish ---

## The hand's place in the tank, or this far behind it.
func _in_water(behind: float) -> Vector3:
	return _tank.to_local(to_global(Vector3(hand_at.x, hand_at.y + 0.05, GLASS - behind)))


## Whether this one has now what it comes for.
func is_liked(number: int) -> bool:
	match number:
		Likes.STILL:
			return _still > 1.6
		Likes.SLOW:
			return _slow > 1.4
		Likes.LOW:
			return hand_at.y < 0.85
		Likes.HIGH:
			return hand_at.y > 2.05
		Likes.COMPANY:
			return _friends_here() >= 2
	return _drum > 0.0 or _touch[Likes.DRUM] > 0.0


func _friends_here() -> int:
	var here := 0
	for i: int in known.size():
		if known[i] and i < _fish.swimmers.size() and _fish.swimmers[i].at.distance_to(_place_of(i)) < 0.5:
			here += 1
	return here


## Where a fish that has come stays: those who know the hand ring it, and a new one is at the fingers.
func _place_of(number: int) -> Vector3:
	var margin := _fish.habit.margin + 0.03
	if not known[number]:
		return _tank.keep_in(_in_water(0.2) + Vector3(0, 0.06, 0), margin)
	var angle := TAU * number / 6.0 + _clock * 0.35
	var ring := Vector3(0, sin(angle) * 0.24, cos(angle) * 0.36)
	return _tank.keep_in(_in_water(0.3) + ring, margin)


## Tells one fish where to go. False leaves it to itself.
func _mind(swimmer: Swimmer, number: int) -> bool:
	if number >= known.size() or (swimmer.doing == Swimmer.Doing.FLEE and swimmer.left > 0.0) or not _tank.morsels.is_empty():
		return false
	var hand := _in_water(0.0)
	var place := Vector3.ZERO
	var hurry := 1.0
	if known[number] or is_liked(number):
		place = _place_of(number)
		hurry = 1.6 + clampf(swimmer.at.distance_to(place) * 1.6, 0.0, 2.2)
		if number == Likes.DRUM and not known[number]: # He charges.
			hurry += 1.2
	else:
		# It looks on from where it would rather have the hand.
		match number:
			Likes.LOW:
				place = Vector3(hand.x + 0.35, _tank.water.position.y + 0.62, hand.z + 0.1)
			Likes.HIGH:
				place = Vector3(hand.x + 0.35, _tank.water.position.y + 2.15, hand.z - 0.1)
			Likes.STILL:
				place = hand + Vector3(0.75, 0.1, -0.5)
			Likes.SLOW:
				place = hand + Vector3(0.7, -0.05, 0.5)
			Likes.COMPANY:
				place = hand + Vector3(1.15, 0.35, 0.7)
			_:
				place = hand + Vector3(1.0, -0.3, -0.75)
		place = _fish._over(place)
		hurry = 1.1
	if swimmer.doing != Swimmer.Doing.LOOK:
		_fish._stop_watching(swimmer)
	swimmer.doing = Swimmer.Doing.LOOK
	swimmer.goal = place
	swimmer.face = hand
	swimmer.hurry = hurry
	swimmer.left = 1.2
	return true


func _meet(delta: float) -> void:
	for i: int in mini(known.size(), _fish.swimmers.size()):
		if known[i]:
			continue
		var here := _fish.swimmers[i].at.distance_to(_place_of(i)) < NEAR
		if here and is_liked(i):
			_touch[i] += delta
		else:
			_touch[i] = maxf(_touch[i] - delta * 0.5, 0.0)
		if _touch[i] < TOUCH:
			continue
		known[i] = true
		_show_known()
		sound("aquarium_chime", Vector3(0, 1.0, 0), -8.0, 0.84 + 0.08 * known.count(true))
		if known.has(false):
			_station.say_hint("%d of 6 know your hand" % known.count(true))
		else:
			_station.say_hint("All six know your hand.")
			sound("aquarium_chord", Vector3(0, 1.4, GLASS), -6.0)
			fact("aquarium_garibaldi")


func _show_known() -> void:
	for i: int in _plates.size():
		_plates[i].material_override = Blocks.material(LIT if known[i] else DULL)


## For pictures: some of them know the hand and are at it.
func show_off(friends := 4) -> void:
	for i: int in friends:
		known[i] = true
	_show_known()
	for i: int in 400:
		ShoalMood.of(_tank)._frame = -1
		_fish._process(0.05)
		_process(0.05)
