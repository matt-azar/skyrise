extends Prop
## The puppet theater of "The Attic Window". Behind it, the player puts a hand in
## a puppet: it moves, babbles and says its lines, and the ones on their stands
## sometimes answer. Sit on a cushion in front and the show goes on by itself.

const SHELF := 1.08
const PLACES: Dictionary[StringName, float] = {&"owl": -0.66, &"moth": -0.22, &"pigeon": 0.22, &"moon": 0.66}
const REACH_X := 0.74
const PATH := "res://data/tv_attic.json"
const DROP := Vector2(1.96, 0.94)
const SPEED := 0.8

var scene := 0
var chosen: StringName = &"owl"
var curtain_open := true
var from_behind := false

var _scenes: Array = []
var _station: PropStation
var _puppets: Dictionary[StringName, AtticPuppet] = {}
var _talking: Dictionary[StringName, float] = {}
var _beat: Dictionary[StringName, float] = {}
var _said: Dictionary[StringName, int] = {}
var _queue: Array[Dictionary] = []
var _waiting := 0.0
var _babbling := false
var _hand := Vector2.ZERO
var _cloth: MeshInstance3D
var _paint: StandardMaterial3D
var _bar: Node3D
var _paintings: Array[Texture2D] = []
var _pieces: Array[Node3D] = []
var _curtains: Array[Node3D] = []
var _roll: Tween
var _sat := 0.0
var _shows := 0
var _player: Player


static func scenes() -> Array:
	return Building.read_json(PATH).scenes


func _ready() -> void:
	remember()
	_scenes = scenes()
	for kind: StringName in AtticPuppet.KINDS:
		var puppet := AtticPuppet.make(kind)
		puppet.scale = Vector3.ONE * 1.28
		puppet.position = _rest(kind)
		add_child(puppet)
		_puppets[kind] = puppet
		_talking[kind] = 0.0
		_beat[kind] = 0.0
		_said[kind] = 0
		var hello := handle("Say hello to " + AtticPuppet.NAMES[kind], Vector3(0.34, 0.5, 0.2), Vector3(PLACES[kind], SHELF + 0.27, 0.1), func(player: Player) -> void: _greet(kind, player))
		hello.name = "Hello_" + kind
	_build_cloth()
	_build_pieces()
	_build_curtain()
	lamp(Vector3(0, SHELF + 0.62, 0.95), Color("ffdfae"), 0.9, 2.4)
	var screen := TvScreen.make(&"cam6", Vector2(0.4, 0.225))
	screen.position = Vector3(1.02, 1.42, -0.5)
	screen.rotation = Vector3(0, PI + 0.5, 0)
	add_child(screen)
	_station = station("Put a hand in a puppet", "", Vector3(1.7, 0.95, 0.12), Vector3(0, 1.1, -0.5), Vector3(0, 1.5, 2.25), Vector3(0, 1.45, 0))
	_station.rotation.y = PI
	_station.field_of_view = 38.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_show_scene(true)


func capture() -> Variant:
	return {"scene": scene, "chosen": String(chosen), "curtain": curtain_open, "behind": from_behind}


func restore(state: Variant) -> void:
	scene = clampi(int(state.scene), 0, _scenes.size() - 1)
	chosen = StringName(state.chosen)
	curtain_open = bool(state.curtain)
	from_behind = bool(state.get("behind", false))
	_show_scene(true)
	_draw_curtain(true)


## The next scene: the old backdrop rolls up and a new one rolls down.
func change_scene(step := 1) -> void:
	scene = posmod(scene + step, _scenes.size())
	_queue.clear()
	_show_scene(false)
	Captions.say(self, String(_scenes[scene].title), 2.5)


## Says the chosen puppet's next line. Every other time, somebody answers.
func say_line(who: StringName = chosen) -> void:
	var lines: Array = _scenes[scene].lines[String(who)]
	var number := _said[who]
	_said[who] = number + 1
	var entry: Dictionary = lines[number % lines.size()]
	_queue.clear()
	_queue.append({"who": who, "text": entry.say, "wait": 0.0})
	if entry.has("reply"):
		_queue.append({"who": StringName(String(entry.by)), "text": entry.reply, "wait": 0.7})
	_waiting = 0.0


func talking() -> bool:
	return not _queue.is_empty() or _talking.values().any(func(left: float) -> bool: return left > 0.0)


func _rest(kind: StringName) -> Vector3:
	return Vector3(PLACES[kind], SHELF + 0.012, -0.02)


func _greet(kind: StringName, player: Player) -> void:
	_player = player
	if not curtain_open:
		return
	var hellos: Array = Building.read_json(PATH).hellos[String(kind)]
	_speak(kind, hellos[randi() % hellos.size()])
	_puppets[kind].wave = 1.0


func _begin() -> void:
	_player = _station.player
	Hands.of(_player) # Makes sure its keys exist.
	_queue.clear()
	_hand = Vector2(PLACES[chosen], 0.0)
	if not curtain_open:
		curtain_open = true
		_draw_curtain(false)
	_point_camera()
	_say_keys()
	fact("tv_attic_puppets")


func _finish() -> void:
	_babbling = false


func _say_keys() -> void:
	_station.say_hint("[A] [D] [W] [S]  Move %s     [Space]  Talk     [F]  Say a line     [1]-[4]  Puppet     [Q]  Scene     [C]  View     [Esc]  Leave" % AtticPuppet.NAMES[chosen])


func _point_camera() -> void:
	var eye := Vector3(0, 1.75, -1.7) if from_behind else Vector3(0, 1.52, 2.25)
	var focus := Vector3(0, 1.4, 0.4) if from_behind else Vector3(0, 1.49, 0)
	_station.field_of_view = 66.0 if from_behind else 38.0
	_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye), eye))


func _pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < AtticPuppet.KINDS.size():
		choose(AtticPuppet.KINDS[picked])
	elif event.is_action_pressed(Hands.USE):
		say_line()
	elif event.is_action_pressed(&"extra"):
		change_scene()
	elif event.is_action_pressed(&"crouch"):
		from_behind = not from_behind
		_point_camera()


func choose(kind: StringName) -> void:
	chosen = kind
	_hand = Vector2(PLACES[kind], 0.0)
	sound("page", Vector3(PLACES[kind], SHELF, 0), -12.0, 0.8)
	_say_keys()


func _speak(who: StringName, text: String) -> void:
	_talking[who] = 0.5 + text.length() * 0.055
	_beat[who] = 0.0
	Captions.say(self, "%s: %s" % [AtticPuppet.NAMES[who], text], _talking[who] + 1.0)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
		return
	if _player.global_position.distance_to(global_position) > 14.0:
		return
	_babble()
	_run_queue(delta)
	_watch_audience(delta)
	for kind: StringName in _puppets:
		_move(kind, delta)


## Holding the talk button makes the puppet chatter in its own language.
func _babble() -> void:
	var now := _station.is_held()
	if now and not _babbling:
		_queue.clear()
		Captions.say(self, "%s: %s" % [AtticPuppet.NAMES[chosen], _puppets[chosen].babble(randi_range(3, 6))], 2.5)
	_babbling = now
	if now:
		_talking[chosen] = maxf(_talking[chosen], 0.12)


func _run_queue(delta: float) -> void:
	if _queue.is_empty() or _talking.values().any(func(left: float) -> bool: return left > 0.0):
		return
	_waiting += delta
	if _waiting >= float(_queue[0].wait):
		var next: Dictionary = _queue.pop_front()
		_waiting = 0.0
		_speak(next.who, next.text)


## A player who sits down in front gets a show, with nobody behind the stage.
func _watch_audience(delta: float) -> void:
	var seat := _player.seat
	var watching := seat != null and _station.player == null and to_local(seat.global_position).z > 0.8 \
			and to_local(seat.global_position).length() < 7.0
	_sat = _sat + delta if watching else 0.0
	if not watching:
		return
	if _sat > 4.0 and not curtain_open:
		curtain_open = true
		_draw_curtain(false)
	if _sat > 6.0 and not talking():
		_sat = -6.0
		if _shows > 0:
			change_scene()
		_shows += 1
		for line: Dictionary in _scenes[scene].show:
			_queue.append({"who": StringName(String(line.who)), "text": line.say, "wait": 1.0})
		_waiting = -1.0


func _move(kind: StringName, delta: float) -> void:
	var puppet := _puppets[kind]
	var held := _station.player != null and kind == chosen
	var goal := _rest(kind)
	_talking[kind] = maxf(_talking[kind] - delta, 0.0)
	var speaks := _talking[kind] > 0.0
	if speaks:
		_beat[kind] -= delta
		if _beat[kind] <= 0.0:
			_beat[kind] = randf_range(0.13, 0.22)
			puppet.open = randf_range(0.5, 1.0)
			sound("tv_attic_puppet_%s_%d" % [kind, randi() % 3], puppet.position + Vector3.UP * 0.4, -7.0, randf_range(0.88, 1.16))
		elif _beat[kind] < 0.07:
			puppet.open = 0.05
	else:
		puppet.open = 0.0
	if held:
		var stick := _station.stick()
		if from_behind:
			stick.x = -stick.x
		_hand += Vector2(stick.x, -stick.y) * SPEED * delta
		_hand = _hand.clamp(Vector2(-REACH_X, -0.3), Vector2(REACH_X, 0.2))
		var time := Time.get_ticks_msec() / 1000.0
		goal = Vector3(_hand.x, SHELF + 0.03 + _hand.y + absf(sin(time * 9.0)) * 0.02 * stick.length(), 0.13)
		puppet.look = Vector2(stick.x * 0.5, stick.y * 0.35)
		puppet.wave = clampf(-stick.y, 0.0, 1.0) + (0.35 + 0.35 * sin(time * 8.0) if speaks else 0.0)
	elif speaks:
		puppet.look = Vector2(sin(_talking[kind] * 3.0) * 0.25, -0.04)
		puppet.wave = 0.4 + 0.35 * sin(_talking[kind] * 7.0)
		goal.y += 0.03
	else:
		puppet.wave = 0.0
		puppet.look = Vector2(0.0, 0.32) # Head down, off duty.
		var somebody := _speaker()
		if somebody != &"":
			puppet.look = Vector2(clampf((_puppets[somebody].position.x - puppet.position.x) * 1.2, -0.9, 0.9), 0.02)
	# The smallest one is never quite asleep. It only moves while unwatched.
	if kind == &"moon" and not held and not speaks and _speaker() == &"" and _station.player == null:
		if AtticKit.is_seen(self, puppet.global_position):
			return
		var way := puppet.to_local(_player.camera.global_position)
		puppet.look = Vector2(clampf(atan2(way.x, way.z), -0.9, 0.9), -0.05)
	puppet.position = puppet.position.lerp(goal, 1.0 - exp(-11.0 * delta))
	puppet.settle(1.0 - exp(-12.0 * delta))


func _speaker() -> StringName:
	for kind: StringName in _talking:
		if _talking[kind] > 0.0:
			return kind
	return &""


func _build_cloth() -> void:
	for entry: Dictionary in _scenes:
		_paintings.append(AtticPainting.texture(self, entry.backdrop, Vector2i(768, 368)))
	_paint = AtticKit.canvas(_paintings[0], 0.16)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _paint
	_cloth = part(quad, Vector3.ZERO)
	_bar = pivot(Vector3.ZERO)
	cylinder(0.014, DROP.x + 0.02, Vector3.ZERO, "wood", _bar).rotation.z = PI / 2.0


## Lets down `part` of the backdrop from its roller. The bottom shows first.
func _unroll(amount: float) -> void:
	amount = maxf(amount, 0.02)
	_cloth.scale = Vector3(DROP.x, DROP.y * amount, 1.0)
	_cloth.position = Vector3(0, SHELF + DROP.y * (1.0 - amount / 2.0), -0.24)
	_paint.uv1_scale = Vector3(1, amount, 1)
	_paint.uv1_offset = Vector3(0, 1.0 - amount, 0)
	_bar.position = Vector3(0, SHELF + DROP.y * (1.0 - amount), -0.24)


func _swap_painting() -> void:
	_paint.albedo_texture = _paintings[scene]
	_paint.emission_texture = _paintings[scene]


func _show_scene(instant: bool) -> void:
	if _roll != null:
		_roll.kill()
	for i: int in _pieces.size():
		var goal := 0.0 if i == scene else -0.6
		if instant:
			_pieces[i].position.y = goal
			_pieces[i].visible = i == scene
	if instant:
		_swap_painting()
		_unroll(1.0)
		return
	sound("tv_attic_backdrop_roll", Vector3(0, 2, 0), -6.0)
	_roll = create_tween().set_trans(Tween.TRANS_SINE)
	_roll.tween_method(_unroll, 1.0, 0.0, 0.6)
	for i: int in _pieces.size():
		_roll.parallel().tween_property(_pieces[i], "position:y", -0.6, 0.45)
	_roll.tween_callback(func() -> void:
		_swap_painting()
		for i: int in _pieces.size():
			_pieces[i].visible = i == scene)
	_roll.tween_method(_unroll, 0.0, 1.0, 0.9)
	_roll.parallel().tween_property(_pieces[scene], "position:y", 0.0, 0.7)


func _build_curtain() -> void:
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * 1.0, SHELF - 0.02, 0.27))
		for i: int in 9:
			AtticKit.lathe(half, [Vector2(0.06, 0), Vector2(0.066, 0.05), Vector2(0.052, 0.5), Vector2(0.046, 1.0)], Vector3(-side * (0.05 + i * 0.112), 0, 0.012 * (i % 2)), "#8c3a1c r0.95", Vector3.ZERO, 10, Vector2(1.05, 0.55))
			AtticKit.lathe(half, [Vector2(0.067, 0.0), Vector2(0.068, 0.03)], Vector3(-side * (0.05 + i * 0.112), 0.02, 0.012 * (i % 2)), "#c79a3a r0.8", Vector3.ZERO, 10, Vector2(1.05, 0.55))
		AtticKit.fuse(half)
		_curtains.append(half)
	# The cord hangs at the audience's right, with a knob a child could reach.
	tube([Vector3(1.26, 2.05, 0.36), Vector3(1.262, 1.5, 0.37), Vector3(1.26, 1.02, 0.36)] as Array[Vector3], 0.006, "#d9cfb8 r0.9")
	ball(0.03, Vector3(1.26, 1.0, 0.36), AtticKit.MUSTARD)
	handle("Pull the curtain cord", Vector3(0.14, 1.1, 0.12), Vector3(1.26, 1.45, 0.38), func(_by: Player) -> void:
		curtain_open = not curtain_open
		_draw_curtain(false))
	_draw_curtain(true)


func _draw_curtain(instant: bool) -> void:
	var wide := 0.2 if curtain_open else 1.0
	for half: Node3D in _curtains:
		if instant:
			half.scale.x = wide
		else:
			create_tween().tween_property(half, "scale:x", wide, 1.1).set_trans(Tween.TRANS_SINE)
	for kind: StringName in _puppets:
		(get_node("Hello_" + kind) as Interactable).enabled = curtain_open
	if not instant:
		sound("tv_attic_curtain", Vector3(0, 1.6, 0.3), -6.0)


## Little cutout scenery for each scene, standing just behind the puppets.
func _build_pieces() -> void:
	for entry: Dictionary in _scenes:
		var root := pivot(Vector3(0, 0, 0))
		var stand := pivot(Vector3(0, SHELF, -0.15), root)
		match String(entry.id):
			"attic":
				AtticKit.rounded(stand, Vector3(0.24, 0.13, 0.12), 0.01, Vector3(-0.44, 0.065, 0), "#7a4a2a r0.8")
				AtticKit.lathe(stand, [Vector2(0.06, -0.12), Vector2(0.06, 0.12)], Vector3(-0.44, 0.13, 0), "#8a5634 r0.8", Vector3(0, 0, PI / 2.0), 16)
				for x: float in [-0.52, -0.36]:
					AtticKit.box(stand, Vector3(0.018, 0.15, 0.126), Vector3(x, 0.075, 0), "#b08a45 r0.4 m1")
				for x: float in [0.4, 0.5]:
					AtticKit.box(stand, Vector3(0.016, 0.5, 0.016), Vector3(x, 0.25, 0), "#c79a3a r0.8", Vector3(-0.1, 0, 0))
				for i: int in 5:
					AtticKit.box(stand, Vector3(0.1, 0.014, 0.016), Vector3(0.45, 0.07 + i * 0.09, 0.02 - i * 0.009), "#c79a3a r0.8")
			"rooftops":
				_brick(stand, Vector3(0.45, 0.1, 0), Vector3(0.14, 0.2, 0.1))
				for x: float in [0.415, 0.485]:
					AtticKit.lathe(stand, [Vector2(0.018, 0), Vector2(0.022, 0.05), Vector2(0.026, 0.055), Vector2(0.018, 0.06)], Vector3(x, 0.2, 0), "#c9652a r0.9", Vector3.ZERO, 12)
				for x: float in [-0.52, -0.38]:
					AtticKit.box(stand, Vector3(0.012, 0.18, 0.012), Vector3(x, 0.09, 0), "#2a2033 r0.8")
				AtticKit.lathe(stand, [Vector2(0.09, 0.0), Vector2(0.09, 0.15), Vector2(0.105, 0.15), Vector2(0, 0.24)], Vector3(-0.45, 0.18, 0), "#6a3c2c r0.9", Vector3.ZERO, 16)
			"library":
				var tints := ["#a8482c r0.8", "#2f6f73 r0.8", "#c79a3a r0.8", "#28365e r0.8", "#d9cfb8 r0.8"]
				for i: int in 5:
					AtticKit.rounded(stand, Vector3(0.2 - i * 0.012, 0.035, 0.12), 0.006, Vector3(-0.44, 0.018 + i * 0.036, 0), tints[i], Vector3(0, (i % 3 - 1) * 0.25, 0))
				AtticKit.lathe(stand, [Vector2(0.05, 0), Vector2(0.052, 0.01), Vector2(0.008, 0.02), Vector2(0.008, 0.2)], Vector3(0.45, 0, 0), AtticKit.BRASS)
				AtticKit.lathe(stand, [Vector2(0.09, 0.17), Vector2(0.05, 0.24), Vector2(0, 0.245)], Vector3(0.45, 0, 0), "#2f8f7a g0.7")
			"lobby":
				AtticKit.rounded(stand, Vector3(0.3, 0.14, 0.1), 0.012, Vector3(0.45, 0.07, 0), "#8a5634 r0.5")
				AtticKit.lathe(stand, [Vector2(0.036, 0), Vector2(0.036, 0.006), Vector2(0.026, 0.024), Vector2(0, 0.032)], Vector3(0.45, 0.14, 0), "#e0b85a r0.2 m1")
				AtticKit.lathe(stand, [Vector2(0.04, 0), Vector2(0.055, 0.08), Vector2(0.05, 0.08), Vector2(0, 0.07)], Vector3(-0.45, 0, 0), AtticKit.ORANGE)
				for i: int in 7:
					var angle := (i - 3) * 0.42
					AtticKit.tube(stand, [Vector3(-0.45, 0.07, 0), Vector3(-0.45 + sin(angle) * 0.07, 0.07 + cos(angle) * 0.17, 0), Vector3(-0.45 + sin(angle) * 0.17, 0.05 + cos(angle) * 0.2, 0.01)], 0.008, "#3f7a4a r0.8", 5)
			"moon":
				for spot: Array in [[-0.54, 0.13], [-0.4, 0.09], [0.6, 0.1]]:
					AtticKit.ball(stand, Vector3(spot[1] * 2.0, spot[1] * 1.3, 0.12), Vector3(spot[0], 0.0, 0), "#b9b2a0 r1")
				# A door with nothing on either side of it.
				AtticKit.box(stand, Vector3(0.2, 0.36, 0.02), Vector3(0.42, 0.18, 0), "#e2d8c2 r0.6")
				AtticKit.box(stand, Vector3(0.16, 0.33, 0.026), Vector3(0.42, 0.165, 0), AtticKit.ORANGE)
				AtticKit.ball(stand, Vector3.ONE * 0.018, Vector3(0.48, 0.16, 0.018), AtticKit.BRASS, Vector3.ZERO, 10)
		AtticKit.fuse(stand)
		_pieces.append(root)


func _brick(parent: Node3D, at: Vector3, size: Vector3) -> void:
	AtticKit.box(parent, size, at, "#8a4030 r0.95")
	for i: int in 4:
		AtticKit.box(parent, Vector3(size.x + 0.002, 0.004, size.z + 0.002), at + Vector3(0, size.y * (i / 4.0 - 0.4), 0), "#c8b8a0 r1")
	AtticKit.box(parent, Vector3(size.x + 0.03, 0.02, size.z + 0.03), at + Vector3(0, size.y / 2.0, 0), "#6a3026 r0.95")
