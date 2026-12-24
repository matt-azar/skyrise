class_name HauntedHideSeek
extends HauntedNursery
## The counting post, and hide and seek with Pip. Put your hands over your eyes,
## count to ten, and look for her. She giggles, whispers warmer and colder, and
## leaves a ribbon showing if you are slow. Found three times, she is content.
##
## Her hiding places are the HauntedHideaways on this storey.

enum State { WAITING, COUNTING, SEEKING }

const GOES := 3
const BEAT := 0.85 # Seconds to a number.
const NUMBERS: Array[String] = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
const FINAL := "tea"
const RIBBON_AFTER := 24.0
const RATTLE_AFTER := 42.0
## How far away she is when she says these.
const HEAT: Array[Array] = [[2.4, "hot"], [4.2, "warm"], [7.5, "cool"], [INF, "cold"]]
const HOME := Vector3(0, 1.4, 0)

var state := State.WAITING
var found := 0
var hidden: HauntedHideaway

var _station: PropStation
var _count := 0.0
var _peeks := 0
var _dark: ColorRect
var _number: Label
var _voice: Voice
var _ghost: HauntedGhost
var _ball: Node3D
var _tallies: Array[Node3D] = []
var _since := 0.0
var _said_at := 0.0
var _giggle_at := 0.0
var _rattle_at := 0.0
var _heat := ""
var _wrong := 0
var _last := ""
var _tween: Tween
var _roll: Tween


func _ready() -> void:
	remember()
	for i: int in GOES:
		var tally := pivot(Vector3(-0.022 + i * 0.022, 1.05, 0.079))
		part(loft([Vector3(0.004, 0.05, 0), Vector3(-0.003, 0, 0.001), Vector3(0, -0.05, 0)], [Vector2(0.003, 0.001), Vector2(0.004, 0.001), Vector2(0.002, 0.001)], Blocks.material("#e8e4d8 r1"), 6), Vector3.ZERO, tally)
		_tallies.append(tally)
	_station = station("Count to ten", "E: peek between your fingers     Esc: stop counting", Vector3(0.3, 0.9, 0.3), HOME - Vector3(0, 0.15, 0), Vector3(0, 1.56, 0.3), Vector3(0, 1.5, 0))
	_station.began.connect(_on_began)
	_station.finished.connect(_on_left)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			peek())
	_voice = Voice.add_to(self, HOME, 2.0)
	_voice.earshot = 40.0
	_voice.pitch_scale = 1.18
	_ghost = HauntedGhost.add_to(self, "pip", Vector3(0.8, 0, 0.5))
	_make_ball()
	_make_dark()
	_show()
	set_process(false)
	FloorManager.when_complete(_listen)


func more() -> Variant:
	return found


func restore_more(saved: Variant) -> void:
	found = int(saved)
	_show()


## The places in use for this go: the nursery first, then the bathroom as well,
## and the third time she has run right across the house to the dolls.
func places() -> Array[HauntedHideaway]:
	var all: Array[HauntedHideaway] = []
	for node: Node in get_tree().get_nodes_in_group(HauntedHideaway.GROUP):
		all.append(node as HauntedHideaway)
	if found >= GOES:
		return all.filter(func(one: HauntedHideaway) -> bool: return one.spot != _last)
	if found == GOES - 1:
		return all.filter(func(one: HauntedHideaway) -> bool: return one.spot == FINAL)
	return all.filter(func(one: HauntedHideaway) -> bool:
		return one.spot != _last and one.room == ("nursery" if found == 0 else "bathroom"))


func _listen() -> void:
	for node: Node in get_tree().get_nodes_in_group(HauntedHideaway.GROUP):
		var one := node as HauntedHideaway
		one.looked_in.connect(_on_looked.bind(one))


func _on_began() -> void:
	if state == State.SEEKING:
		_stop_seeking()
	state = State.COUNTING
	_count = 0.0
	_peeks = 0
	_dark.get_parent().show()
	_cover(1.0, 0.5)
	set_process(true)


func _on_left() -> void:
	_dark.get_parent().hide()
	if state == State.COUNTING:
		state = State.WAITING
		set_process(false)


## Looking early makes her start again. She minds less than she says.
func peek() -> void:
	if state != State.COUNTING or _count < 1.0:
		return
	_peeks += 1
	_count = -1.6
	_number.text = ""
	_cover(0.2, 0.15)
	_voice.speak(N.trim_suffix("_") + ("/peek_1" if _peeks % 2 == 1 else "/peek_2"))
	sound(N + "patter", Vector3(1.5, 0, 1.5), -8.0)
	if await pause(0.9) and state == State.COUNTING:
		_cover(1.0, 0.25)


func _process(delta: float) -> void:
	if state == State.COUNTING:
		_tick_count(delta)
	elif state == State.SEEKING:
		_tick_search(delta)


func _tick_count(delta: float) -> void:
	var before := floori(_count)
	_count += delta / BEAT
	var now := floori(_count)
	if now == before or now < 1:
		return
	if now > NUMBERS.size():
		start_search()
		return
	_number.text = NUMBERS[now - 1]
	_number.modulate.a = 1.0
	create_tween().tween_property(_number, ^"modulate:a", 0.15, BEAT * 0.9)
	sound("hotel_tock", HOME, -16.0, 0.8)
	if now == 3 or now == 5: # Small feet, going away.
		sound(N + "patter", Vector3(randf_range(-1.5, 1.5), 0, 1.0 + now * 0.6), -8.0)
	elif now == 8:
		sound(N + "giggle_1", Vector3(2.0, 0.8, 4.0), -14.0)


func start_search(where := "") -> void:
	var choices := places()
	if not where.is_empty():
		choices = choices.filter(func(one: HauntedHideaway) -> bool: return one.spot == where)
	if choices.is_empty():
		push_warning("Pip has nowhere to hide.")
		state = State.WAITING
		_station.leave()
		return
	hidden = choices.pick_random()
	hidden.hide_her(true)
	state = State.SEEKING
	_station.leave()
	set_process(true)
	_since = 0.0
	_said_at = 0.0
	_giggle_at = 5.0
	_rattle_at = RATTLE_AFTER
	_heat = ""
	_wrong = 0
	say("Ready or not, here I come.", 2.4)
	_bounce_toward(hidden.global_position)
	var found_house := house()
	if found_house != null:
		found_house.tell(&"pip_hides", {"spot": hidden.spot, "room": hidden.room})


func _tick_search(delta: float) -> void:
	_since += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not is_instance_valid(hidden):
		return
	if _since > _giggle_at:
		_giggle_at = _since + randf_range(9.0, 14.0)
		hidden.sound(N + "giggle_%d" % randi_range(1, 3), hidden.at, -6.0)
	if _since > RIBBON_AFTER:
		hidden.show_ribbon()
	if _since > _rattle_at:
		_rattle_at = _since + 9.0
		hidden.rattle()
		if hidden.room != "nursery" and roundi(_since / 9.0) % 4 == 0:
			_whisper("far_" + hidden.room)
	var far := player.global_position.distance_to(hidden.global_position)
	for step: Array in HEAT:
		if far < step[0]:
			_warmth(step[1])
			break


## Whispers when it changes, and only now and then.
func _warmth(now: String) -> void:
	if now == _heat or _since < _said_at + 3.2 or _voice.is_speaking():
		return
	var was := _heat
	_heat = now
	if was.is_empty() and now != "hot":
		return
	_whisper(now)


func _whisper(id: String) -> void:
	_said_at = _since
	_voice.global_position = hidden.to_global(hidden.at)
	_voice.speak("haunted_nursery/" + id)


func _on_looked(where: HauntedHideaway) -> void:
	if state != State.SEEKING:
		where.empty_line()
		return
	if where != hidden:
		_wrong += 1
		if _since > _said_at + 2.0:
			_whisper("not_%d" % (1 + _wrong % 3))
		return
	_find()


func _find() -> void:
	state = State.WAITING
	set_process(false)
	found += 1
	_last = hidden.spot
	hidden.hide_her(false)
	_show()
	var spot := hidden
	_place_ghost(spot.to_global(spot.ghost_at), spot.global_rotation.y + spot.ghost_yaw)
	_ghost.appear(0.35, 0.95)
	var there := house()
	if there != null:
		there.gutter(_ghost.global_position, 5.0)
		there.tell(&"pip_found", {"spot": spot.spot, "times": found})
	spot.sound(N + "giggle_2", spot.at, 0.0)
	_voice.global_position = _ghost.global_position + Vector3.UP * 0.9
	_voice.speak("haunted_nursery/found_%d" % mini(found, 4))
	if not await pause(3.2):
		return
	_ghost.fade(1.0)
	if found >= GOES and (there == null or not there.is_rested("pip")):
		_finish()


## All she wanted. She stands in the room where you found her, and is glad.
func _finish() -> void:
	if not await pause(2.2):
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var spot := to_global(Vector3(0.8, 0, 0.5))
	if player != null and player.global_position.distance_to(global_position) > 7.0:
		# Wherever they are, in front of them and on the same floor.
		var ahead := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
		var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, player.global_position + Vector3.UP + ahead * 2.2, 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
		var reach := 1.7 if hit.is_empty() else maxf((hit.position as Vector3).distance_to(query.from) - 0.4, 0.7)
		spot = player.global_position + ahead * reach
	_place_ghost(spot, 0.0)
	if player != null:
		var way := player.global_position - spot
		_ghost.global_rotation.y = atan2(way.x, way.z)
	_ghost.watches = true
	_ghost.appear(1.6, 1.0)
	Sounds.play(_ghost, N + "giggle_3", Vector3(0, 0.9, 0), 0.0)
	if not await pause(1.8):
		return
	_voice.global_position = spot + Vector3.UP
	_voice.speak("haunted_nursery/goodbye")
	if not await pause(2.6):
		return
	var there := house()
	if there != null:
		there.rest("pip")
	if not await pause(3.4):
		return
	_ghost.fade(3.0)


func _stop_seeking() -> void:
	if is_instance_valid(hidden):
		hidden.hide_her(false)
	hidden = null
	state = State.WAITING


func _place_ghost(at: Vector3, yaw: float) -> void:
	_ghost.global_position = at
	_ghost.global_rotation.y = yaw


func _show() -> void:
	for i: int in GOES:
		_tallies[i].visible = i < found
	_station.prompt = "Count to ten" if found < GOES else "Play again"


# --- The dark behind your hands


func _make_dark() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_dark = ColorRect.new()
	_dark.color = Color(0.02, 0.012, 0.012)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dark)
	var fingers := ShaderMaterial.new()
	fingers.shader = load("res://game/props/haunted/nursery/fingers.gdshader") as Shader
	_dark.material = fingers
	_number = Label.new()
	_number.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Lettering.apply(_number, "hand", 120, Color("e8dcc4"))
	layer.add_child(_number)
	layer.hide()


func _cover(shut: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void: (_dark.material as ShaderMaterial).set_shader_parameter(&"shut", now),
			1.0 - shut if seconds > 0.3 else 0.5, shut, seconds).set_trans(Tween.TRANS_SINE)


# --- The red ball


func _make_ball() -> void:
	_ball = pivot(Vector3(-0.55, 0.09, 0.35))
	ball(0.09, Vector3.ZERO, "#8e2320 r0.35", _ball)
	for turn: float in [0.0, PI / 2.0]:
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.089, -0.008), Vector2(0.0912, -0.008), Vector2(0.0912, 0.008), Vector2(0.089, 0.008)]), Blocks.material("#e0cfa0 r0.5"), 28), Vector3.ZERO, _ball).rotation.x = turn
	fuse(_ball)
	handle("Roll the ball", Vector3.ONE * 0.2, Vector3.ZERO, func(player: Player) -> void:
		_bounce_toward(_ball.global_position + Vector3(-sin(player.yaw), 0, -cos(player.yaw)) * 3.0)
		if await pause(4.0):
			_ball_home(), _ball)


## It is back beside the post as soon as nobody is looking.
func _ball_home() -> void:
	while await pause(3.0):
		if not is_watched(_ball.position) and state != State.SEEKING:
			_ball.position = Vector3(-0.55, 0.09, 0.35)
			return


func _bounce_toward(point: Vector3) -> void:
	var from := _ball.position
	var way := to_local(point) - from
	way.y = 0.0
	var query := PhysicsRayQueryParameters3D.create(_ball.global_position + Vector3.UP * 0.05, to_global(from + way.normalized() * 3.2) , 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var reach := 3.0 if hit.is_empty() else maxf(_ball.global_position.distance_to(hit.position) - 0.15, 0.0)
	var to := from + way.normalized() * minf(way.length(), reach)
	to.y = 0.09
	if _roll != null:
		_roll.kill()
	_roll = create_tween().set_parallel()
	_roll.tween_method(func(t: float) -> void:
		_ball.position = from.lerp(to, t)
		_ball.position.y = 0.09 + 0.55 * absf(sin(pow(t, 0.8) * PI * 4.0)) * pow(1.0 - t, 1.3)
		_ball.rotation.z = -t * 9.0, 0.0, 1.0, 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	for i: int in 4:
		_roll.tween_callback(sound.bind(N + "ball", to, -8.0 - i * 4.0, 1.0 + i * 0.05)).set_delay([0.25, 0.75, 1.3, 1.85][i])
