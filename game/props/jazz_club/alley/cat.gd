class_name LullAlleyCat
extends Prop
## The step at the end of the alley, a saucer on it, and the cat that nobody has met. What is put
## in the saucer goes while nobody looks, though it can be heard going. After that, sit on the
## step and keep still, and it comes.

enum { HOME, COMING, HERE, LEAVING, SETTLED }

const SAUCER := Vector3(-0.52, 0.38, 0.56)
const SEAT := Vector3(0.12, 0.38, 0.86)
const WAY: Array[Vector3] = [Vector3(-2.95, 0.01, 6.42), Vector3(-2.72, 0.01, 5.3), Vector3(-1.35, 0.01, 3.1), Vector3(-0.62, 0.01, 2.0)]
## Where it sits once it knows somebody: on the plan, and which way it faces.
const PLACES: Array[Vector3] = [Vector3(19.35, 0.38, -8.42), Vector3(19.25, 0.814, -12.55), Vector3(17.05, 0.655, -14.33)]
const STILL := 7.0 # Seconds of keeping still.
const GENTLE := 0.7 # Radians a second that count as still.
const ROUGH := 3.2
const PACE := 0.46
const MOVES := 45.0

var fed := ""
var meals := 0
var met := false
var state := HOME

var _food: Node3D
var _use: Interactable
var _seat: Seat
var _cat: LullAlleyCatBody
var _pet: Interactable
var _purr: AudioStreamPlayer3D
var _lap: AudioStreamPlayer3D
var _prints: MultiMeshInstance3D
var _still := 0.0
var _was := Basis.IDENTITY
var _speed := 0.0
var _leg := 0
var _eaten := 0.0
var _alone := 0.0
var _strokes := 0
var _love := 0.0
var _place := 0
var _hinted := false


func _ready() -> void:
	remember()
	words("44", 0.17, Vector3(0, 1.905, 0.044), Color("d9c9a0"), "deco")
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.04, 0), Vector2(0.078, 0.018), Vector2(0.08, 0.022), Vector2(0.074, 0.02), Vector2(0.044, 0.007), Vector2(0, 0.006)]), Blocks.material("#e6dabd r0.25"), 26), SAUCER)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0755, 0.019), Vector2(0.0805, 0.0225), Vector2(0.0755, 0.0222)]), Blocks.material("#3a5a8a r0.3"), 26), SAUCER)
	_food = pivot(SAUCER)
	_use = handle("Look at the saucer", Vector3(0.24, 0.16, 0.24), SAUCER + Vector3(0, 0.05, 0), _on_saucer)
	_seat = Seat.new()
	_seat.name = "Step"
	_seat.position = SEAT
	_seat.size = Vector3(0.9, 0.95, 0.6)
	add_child(_seat)
	_seat.prompt = "Sit on the step"
	_cat = LullAlleyCatBody.new()
	add_child(_cat)
	_cat.visible = false
	_cat.set_process(false)
	_pet = handle("Stroke the cat", Vector3(0.3, 0.42, 0.42), Vector3(0, 0.2, 0.02), func(_by: Player) -> void: stroke(), _cat)
	LullAlley.allow(_pet, false)
	_purr = loop("loop_hotel_purr", Vector3(0, 0.15, 0), -9.0, 6.0, _cat)
	_lap = loop("loop_jazz_alley_lap", SAUCER, -9.0, 9.0)
	_make_prints()
	_show()


## Small wet feet, from the cellar window to the step. There are more after each visit.
func _make_prints() -> void:
	var pads: Array = [[Shapes.sphere(Vector3(0.022, 0.002, 0.018), Blocks.material("#07080a r0.1"), 8), Transform3D.IDENTITY]]
	for i: int in 4:
		pads.append([Shapes.sphere(Vector3(0.0085, 0.002, 0.011), Blocks.material("#07080a r0.1"), 6), Transform3D(Basis.IDENTITY, Vector3(-0.0135 + i * 0.009, 0, 0.016 - 0.003 * absf(i - 1.5)))])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = LullAlley.joined(pads)
	var spots: Array[Transform3D] = []
	var way := PackedVector3Array(WAY)
	way.append(Vector3(-0.52, 0.01, 1.3))
	for i: int in way.size() - 1:
		var ahead := (way[i + 1] - way[i]).normalized()
		var side := Vector3(ahead.z, 0, -ahead.x)
		for k: int in int(way[i].distance_to(way[i + 1]) / 0.13):
			spots.append(Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), way[i] + ahead * 0.13 * k + side * 0.028 * (1.0 if k % 2 else -1.0) + Vector3(0, 0.004, 0)))
	for at: Vector2 in [Vector2(-0.56, 1.12), Vector2(-0.49, 1.05)]:
		spots.append(Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, 0.192, at.y)))
	for at: Vector2 in [Vector2(-0.56, 0.78), Vector2(-0.49, 0.73)]:
		spots.append(Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, 0.382, at.y)))
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i])
	_prints = MultiMeshInstance3D.new()
	_prints.multimesh = many
	_prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prints.visibility_range_end = 12.0
	add_child(_prints)


func _show() -> void:
	for old: Node in _food.get_children():
		old.queue_free()
	if fed == "milk":
		Blocks.add_mesh(_food, "Milk", Shapes.lathe(PackedVector2Array([Vector2(0.062, 0.0), Vector2(0.0, 0.0006)]), Blocks.material("#f6f1e4 r0.18"), 24), Vector3(0, 0.0145, 0))
	elif fed == "sardines":
		for i: int in 4:
			var fish := Blocks.add_mesh(_food, "Fish", Shapes.sphere(Vector3(0.085, 0.011, 0.017), Blocks.material("#8d9696 r0.25 m0.6"), 12), Vector3(0.002 * i, 0.014 + 0.003 * (i % 2), -0.024 + 0.016 * i))
			fish.rotation.y = 0.12 * sin(i * 2.0)
	_use.prompt = "Look at the saucer"
	_prints.visible = meals > 0
	_prints.multimesh.visible_instance_count = -1 if meals > 1 else _prints.multimesh.instance_count / 2


func _on_saucer(player: Player) -> void:
	if fed != "":
		Captions.say(self, "It won't come while it is watched.")
		return
	var held := Hands.of(player).item
	var id := String(held.id) if held != null else ""
	if id.contains("milk") or id.contains("cream"):
		fed = "milk"
		sound("freight_pour", SAUCER, -14.0, 1.3)
	elif id.contains("sardine") or id.contains("fish"):
		fed = "sardines"
		sound("jazz_alley_tin", SAUCER, -8.0)
	else:
		Captions.say(self, "A clean saucer. Somebody wants milk, or a tin of something." if meals == 0 else "Licked clean.")
		return
	Hands.of(player).discard()
	_alone = 0.0
	_eaten = 0.0
	_show()


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _watched(at: Vector3) -> bool:
	var club := Lull.of(self)
	return club != null and club.is_watched(to_global(at))


func _process(delta: float) -> void:
	if fed != "":
		_eat(delta)
	match state:
		HOME:
			_wait_to_be_met(delta)
		COMING:
			_come(delta)
		HERE:
			_sit_with(delta)
		LEAVING:
			_leave(delta)
		SETTLED:
			_be_about(delta)


# --- The saucer


func _eat(delta: float) -> void:
	if state in [COMING, HERE, LEAVING]:
		return
	var player := _player()
	var away := player == null or player.seat == _seat or player.global_position.distance_to(to_global(SAUCER)) < 1.4
	if away or _watched(SAUCER + Vector3(0, 0.12, 0)):
		_alone = 0.0
		if _lap.playing: # Caught, or nearly.
			_lap.stop()
			sound("hotel_cat_bell", SAUCER + Vector3(0, 0, 1.0), -18.0)
		return
	_alone += delta
	if _alone > 2.5:
		if not _lap.playing:
			_lap.play()
		_eaten += delta
		if _eaten > 6.0:
			_lap.stop()
			fed = ""
			meals += 1
			_show()
			sound("jazz_alley_mew", SAUCER + Vector3(0, 0.2, 0.4), -10.0)
			fact("jazz_alley_cat_fed")


# --- Meeting it


## How still a seated player is keeping: seconds without a quick look around.
func _keep_still(delta: float) -> bool:
	var player := _player()
	if player == null or player.seat != _seat:
		_still = 0.0
		return false
	var now := player.camera.global_basis
	_speed = lerpf(_speed, _was.get_rotation_quaternion().angle_to(now.get_rotation_quaternion()) / maxf(delta, 0.001), 1.0 - exp(-8.0 * delta))
	_was = now
	if _speed > GENTLE:
		_still = 0.0
	else:
		_still += delta
	return true


func _wait_to_be_met(delta: float) -> void:
	if not _keep_still(delta):
		_hinted = false
		return
	if _still < STILL:
		return
	if meals == 0:
		if not _hinted:
			_hinted = true
			Captions.say(self, "(Something under the wall is watching. It has not been introduced.)" if fed == "" else "(It would eat, if somebody looked the other way.)", 5.0)
		return
	var rain := LullAlleyRain.of(self)
	if rain != null:
		rain.hold_off(60.0)
	_set_eyes(true)
	state = COMING
	_leg = 1
	_cat.position = WAY[0]
	_face(WAY[1], 1.0)
	_cat.become(LullAlleyCatBody.STAND)
	_cat.visible = true
	_cat.set_process(true)
	sound("jazz_alley_chirrup", WAY[0], -8.0)


func _set_eyes(gone: bool) -> void:
	for eyes: Node in get_tree().get_nodes_in_group(LullAlleyEyes.GROUP):
		(eyes as LullAlleyEyes).empty = gone


func _face(point: Vector3, amount: float) -> void:
	var way := point - _cat.position
	if Vector2(way.x, way.z).length() > 0.01:
		_cat.rotation.y = lerp_angle(_cat.rotation.y, atan2(way.x, way.z), amount)


## Turns its head to the player's eyes.
func _look_up() -> void:
	var player := _player()
	if player == null:
		return
	var to := _cat.to_local(player.camera.global_position) - Vector3(0, 0.3, 0.15)
	_cat.look = Vector2(atan2(to.x, to.z), atan2(to.y, Vector2(to.x, to.z).length()))


func _walk(delta: float, to: Vector3, pace: float) -> bool:
	_cat.pose = LullAlleyCatBody.STAND
	_cat.pace = pace
	_face(to, 1.0 - exp(-5.0 * delta))
	var ahead := Vector3(sin(_cat.rotation.y), 0, cos(_cat.rotation.y))
	_cat.position += ahead * pace * delta
	_cat.position.y = move_toward(_cat.position.y, to.y, delta)
	var left := to - _cat.position
	return Vector2(left.x, left.z).length() < 0.16


func _come(delta: float) -> void:
	var seated := _keep_still(delta)
	if not seated or _speed > ROUGH:
		_go_home()
		return
	_look_up()
	if _speed > GENTLE or _still < 0.5: # One paw in the air.
		_cat.pace = 0.0
		return
	if _walk(delta, WAY[_leg], PACE):
		_leg += 1
		if _leg >= WAY.size():
			state = HERE
			_love = 0.0
			_cat.pace = 0.0
			_cat.pose = LullAlleyCatBody.SIT
			LullAlley.allow(_pet, true)
			sound("jazz_alley_mew", _cat.position + Vector3(0, 0.3, 0), -8.0)
			met = true
			Lull.mark(self, "cat")
			fact("jazz_alley_cat_met")


func _sit_with(delta: float) -> void:
	_face(SEAT, 1.0 - exp(-3.0 * delta))
	_look_up()
	var player := _player()
	if player == null or player.seat != _seat:
		_love -= delta * 3.0
		if _love < -1.0:
			_go_home()
		return
	_love += delta
	_cat.eyes_shut = _purr.playing and fposmod(_love, 9.0) > 4.0


func _go_home() -> void:
	state = LEAVING
	_leg = mini(_leg, WAY.size()) - 1
	_cat.eyes_shut = false
	_purr.stop()
	LullAlley.allow(_pet, false)


func _leave(delta: float) -> void:
	_cat.look = Vector2.ZERO
	if _walk(delta, WAY[maxi(_leg, 0)], PACE * 1.7):
		_leg -= 1
		if _leg < 0:
			_cat.visible = false
			_cat.set_process(false)
			_set_eyes(false)
			_still = 0.0
			state = SETTLED if met else HOME
			_alone = -MOVES * 0.6


## It turns up in places, once it knows somebody, and never while anybody looks at them.
func _be_about(delta: float) -> void:
	_alone += delta
	var player := _player()
	if _cat.visible:
		_look_up()
		if player != null and player.seat == _seat and _keep_still(delta) and _still > 2.0 and not _purr.playing and _place == 0:
			_purr.play()
	if _alone < MOVES or player == null or player.seat != null:
		return
	var next := (_place + 1) % PLACES.size() if _cat.visible else 0
	var spot := transform.affine_inverse() * PLACES[next]
	if player.global_position.distance_to(to_global(spot)) < 1.6 or _watched(spot + Vector3(0, 0.2, 0)) or (_cat.visible and _watched(_cat.position + Vector3(0, 0.2, 0))):
		_alone = MOVES - 1.0
		return
	_settle(next)


func _settle(place: int) -> void:
	_alone = 0.0
	_place = place
	state = SETTLED
	_purr.stop()
	_set_eyes(true)
	_cat.position = transform.affine_inverse() * PLACES[place]
	_cat.rotation.y = [0.25, 0.1, 0.4][place]
	if place == 2: # On the case of sardines, facing the lane.
		_cat.rotation.y = PI / 2.0 + 0.3
	_cat.become(LullAlleyCatBody.SIT)
	_cat.visible = true
	_cat.set_process(true)
	LullAlley.allow(_pet, true)


func stroke() -> void:
	_strokes += 1
	_love = 3.0
	_alone = 0.0
	_cat.purring = true
	if not _purr.playing:
		_purr.play()
	_cat.eyes_shut = true
	create_tween().tween_callback(func() -> void: _cat.eyes_shut = false).set_delay(2.2)
	var push := create_tween()
	push.tween_property(_cat, ^"rotation:z", 0.09, 0.3).set_trans(Tween.TRANS_SINE)
	push.tween_property(_cat, ^"rotation:z", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	Captions.say(self, ["It pushes its head into your hand, as if it had been keeping the place.", "A tag on its collar: \"House.\"", "It has a great deal to say, all of it one note.", "Vane says it sings in A."][(_strokes - 1) % 4], 4.0)


func capture() -> Variant:
	return {"fed": fed, "meals": meals, "met": met, "place": _place}


func restore(state_: Variant) -> void:
	var kept := state_ as Dictionary
	fed = str(kept.get("fed", ""))
	meals = int(kept.get("meals", 0))
	met = bool(kept.get("met", false))
	_show()
	if met:
		_settle(int(kept.get("place", 0)) % PLACES.size())
