class_name RomeTiringTheatre
extends Prop
## The toy theater: a model stage with paper scenery and wooden puppets that plays each
## of the eighteen scenes by itself in about a minute, or lets the player work the puppets.
##
## The plays are in data/julius_caesar/tiring_toy.json, made by tools/rome/tiring_toy.py.
## The still parts of the stage are made in tools/floors/rome_tiring.py. The stage's
## opening is from x -1 to 1 and from y 0.94 to 2.06, at z = 0.

enum { CHOOSING, PLAYING, BY_HAND }

const DATA := "res://data/julius_caesar/tiring_toy.json"
const ART := "res://art/textures/rome_tiring/"
const S := "rome_tiring_"
const BOARDS := 0.94 ## The height of the stage.
const BACK := Vector2(2.5, 1.35)
const WING := Vector2(0.58, 1.24)
const WINGS: Array[Vector2] = [Vector2(-0.88, -0.33), Vector2(-0.78, -0.78), Vector2(0.88, -0.33), Vector2(0.78, -0.78)] # x and z
const SLID := 0.62
const EYE := Vector3(0, 1.5, 2.45)
const EYE_CLOSE := Vector3(0, 1.52, 1.78)
const CHOOSE_HINT := "[A] [D] [W] [S]  Choose a drawer      [Space]  Play the scene      [Q]  Work the puppets yourself      [Esc]  Leave"
const PLAY_HINT := "[Space]  Next line      [Q]  Take the puppets yourself      [T]  Thunder      [Esc]  Leave it playing"
const HAND_HINT := "[1]-[%d]  Puppet      [W] [A] [S] [D]  Walk      [Space]  Speak      [Z] Bow  [X] Raise an arm  [C] Fall down  [V] Stab  [T] Thunder      [Q]  Put them away"
## Paper: color of the light, and how strong. Puppets: the candles, the lamp above and its color.
const MOODS: Dictionary[String, Array] = {
	"rest": [Color(1.0, 0.8, 0.58), 0.4, 0.25, Color("ffcf9a"), 0.0],
	"day": [Color(1.0, 0.95, 0.86), 1.0, 0.8, Color("fff0d8"), 0.9],
	"dusk": [Color(1.0, 0.72, 0.55), 0.85, 0.8, Color("ff9a6a"), 0.7],
	"night": [Color(0.62, 0.74, 1.0), 0.95, 0.5, Color("8fb0ff"), 1.0],
	"storm": [Color(0.66, 0.72, 0.92), 0.85, 0.5, Color("8fa3cf"), 0.8],
	"candle": [Color(1.0, 0.74, 0.46), 0.85, 1.0, Color("ffb060"), 0.5],
	"fire": [Color(1.0, 0.55, 0.34), 1.0, 1.1, Color("ff6a2a"), 1.0],
	"ghost": [Color(0.42, 0.62, 0.7), 0.75, 0.2, Color("8fe0d8"), 1.6],
}

var mode := CHOOSING
var ids: Array[String] = []
var picked := 0
var seen: Dictionary = {}
var place := ""
var puppets: Dictionary[String, RomeTiringPuppet] = {}
var hand := 0 ## Which puppet the player has.

var _data: Dictionary
var _station: PropStation
var _voice: Voice
var _stage: Node3D
var _beats: Array = []
var _beat := 0
var _wait := 0.0
var _speaking := ""
var _curtains: Array[ShaderMaterial] = []
var _open := 0.0
var _open_goal := 0.0
var _papers: Array[ShaderMaterial] = [] # The cloth, the border, and the four wings.
var _wings: Array[MeshInstance3D] = []
var _border: MeshInstance3D
var _slide := 0.0
var _change: Tween
var _wanted := ""
var _drawers: Array[Node3D] = []
var _laurels: Array[MeshInstance3D] = []
var _title: Label3D
var _flames: Array[MeshInstance3D] = []
var _foot: OmniLight3D
var _top: OmniLight3D
var _paper_light := Color(0.3, 0.24, 0.18)
var _mood := "rest"
var _flash := 0.0
var _tin: Node3D
var _tin_shake := 0.0
var _wheel: Node3D
var _things: Dictionary[String, MeshInstance3D] = {}
var _spoken: Dictionary[String, int] = {}
var _look := 0.0 # 0 sees all the drawers, 1 is close to the stage.
var _rested := 0.0
var _alone := 0.0
var _ending := false


func _ready() -> void:
	_data = Building.read_json(DATA)
	for id: String in Rome.SCENES:
		ids.append(id)
	_stage = pivot(Vector3(0, BOARDS, 0))
	_voice = Voice.add_to(self, Vector3(0, 1.3, -0.4))
	_make_curtains()
	_make_scenery()
	_make_drawers()
	_make_works()
	_foot = lamp(Vector3(0, 1.08, 0.2), Color("ffb469"), 0.25, 3.2)
	_top = lamp(Vector3(0, 2.12, -0.5), Color("ffcf9a"), 0.0, 2.0)
	_station = station("Play with the toy theater", CHOOSE_HINT, Vector3(2.1, 1.3, 0.1), Vector3(0, 1.55, 0.1), EYE, Vector3(0, 1.36, 0))
	_station.field_of_view = 58.0
	_station.began.connect(_sit_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(_press)
	remember()
	_set_place(String(_data.scenes[ids[picked]].place))
	pick(picked, true)
	var rome := Rome.of(self)
	if rome != null:
		rome.played.connect(func(_scene: String) -> void: _show_laurels())
		rome.restored.connect(_show_laurels)
	_show_laurels()
	set_process(false)


func capture() -> Dictionary:
	return {"picked": picked, "seen": seen}


func restore(state: Dictionary) -> void:
	seen = (state.get("seen", {}) as Dictionary).duplicate()
	pick(int(state.get("picked", 0)), true)
	_set_place(String(_data.scenes[ids[picked]].place))


# --- Making it

func _make_curtains() -> void:
	var shader := load("res://game/props/rome/tiring_curtain.gdshader") as Shader
	for side: float in [-1.0, 1.0]:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter(&"side", side)
		var cloth := PlaneMesh.new()
		cloth.orientation = PlaneMesh.FACE_Z
		cloth.size = Vector2(1.05, 1.22)
		cloth.subdivide_width = 110
		cloth.subdivide_depth = 9
		cloth.material = paint
		var half := part(cloth, Vector3(0, 1.545, -0.1))
		half.custom_aabb = AABB(Vector3(-1.1, -0.7, -0.1), Vector3(2.2, 1.4, 0.2))
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_curtains.append(paint)


func _paper(size: Vector2, at: Vector3, piece: Rect2, far: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/rome/tiring_flat.gdshader") as Shader
	paint.set_shader_parameter(&"part", Vector4(piece.position.x / 1024.0, piece.position.y / 1216.0, piece.size.x / 1024.0, piece.size.y / 1216.0))
	paint.set_shader_parameter(&"far", far)
	quad.material = paint
	_papers.append(paint)
	var made := part(quad, at)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


func _make_scenery() -> void:
	_paper(BACK, Vector3(0, BOARDS + BACK.y / 2.0, -1.3), Rect2(1, 1, 1022, 549), 1.0)
	_border = _paper(Vector2(2.5, 0.31), Vector3(0, 2.13, -0.3), Rect2(1, 561, 1022, 126), 0.0)
	for i: int in 4:
		_wings.append(_paper(WING, Vector3(WINGS[i].x, BOARDS + WING.y / 2.0, WINGS[i].y), Rect2(i * 256 + 7, 700, 242, 511), 0.5 * (i % 2)))


func _make_drawers() -> void:
	for i: int in ids.size():
		@warning_ignore("integer_division")
		var row := i / 9
		var drawer := pivot(Vector3((i % 9 - 4) * 0.322, 0.765 - row * 0.185, 0.095))
		var red := "#8c2320" if (ids[i][0].to_int() % 2) else "#2b4652"
		part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.29, 0.15, 0.018), Vector3(0, 0, 0.009), "#6e4426"], [RomeTiringShapes.block(0.262, 0.122, 0.012), Vector3(0, 0, 0.015), red],
			[RomeTiringShapes.block(0.27, 0.12, 0.16), Vector3(0, 0, -0.08), "#7a5230"], [RomeTiringShapes.block(0.25, 0.01, 0.14), Vector3(0, 0.057, -0.08), "#efe4c4"],
			[RomeTiringShapes.block(0.245, 0.018, 0.004), RomeTiringShapes.at(0, 0.068, -0.04), "#d9a550"], [RomeTiringShapes.block(0.2, 0.026, 0.004), RomeTiringShapes.at(0, 0.07, -0.07), "#6fa8cc"],
			[RomeTiringShapes.ball(0.026, 0.026, 0.026, 10), Vector3(0.0, -0.036, 0.036), "#dba93a"], [RomeTiringShapes.rod(0.006, 0.02), RomeTiringShapes.at(0, -0.036, 0.024, Vector3(90, 0, 0)), "#a87d28"]]), Vector3.ZERO, drawer)
		var numeral := words(["I", "II", "III", "IV", "V"][ids[i][0].to_int() - 1] + "." + ids[i][2], 0.06, Vector3(0, 0.016, 0.0225), Color("f3dc9c"), "serif_bold", drawer)
		numeral.visibility_range_end = 9.0
		var laurel := part(RomeTiringShapes.joined(RomeTiringShapes.wreath(0.017, 0.014, "#dba93a", 10)), Vector3(0.105, 0.016, 0.024), drawer)
		laurel.rotation.x = PI / 2.0
		_laurels.append(laurel)
		_drawers.append(drawer)
		handle("Play Act %s, scene %s: %s" % [ids[i][0], ids[i][2], Rome.SCENES[ids[i]]], Vector3(0.3, 0.165, 0.06), drawer.position + Vector3(0, 0, 0.02), func(player: Player) -> void:
			_station.use(player)
			pick(i)
			begin())


func _make_works() -> void:
	_title = words("", 0.105, Vector3(0, 2.262, 0.077), Color("f0cf7c"), "serif_bold")
	for i: int in 9: # The footlights' shells are in the floor's data.
		_flames.append(RomeFlame.add(self, Vector3((i - 4) * 0.23, BOARDS + 0.012, 0.13), 0.05))
	_tin = pivot(Vector3(-1.74, 2.0, 0.02))
	part(RomeTiringShapes.joined([[RomeTiringShapes.sheet(10, 14, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.36, -0.05 - v * 0.86, 0.018 * sin(v * 7.0 + u * 2.0))), Vector3.ZERO, "#8f9596"],
		[RomeTiringShapes.bar([Vector3(-0.17, -0.05, 0), Vector3(-0.17, 0.06, 0)], 0.004), Vector3.ZERO, "#6b5a40"], [RomeTiringShapes.bar([Vector3(0.17, -0.05, 0), Vector3(0.17, 0.06, 0)], 0.004), Vector3.ZERO, "#6b5a40"],
		[RomeTiringShapes.block(0.1, 0.07, 0.03), Vector3(0, -0.93, 0), "#6e4426"]]), Vector3.ZERO, _tin)
	handle("Shake the thunder sheet", Vector3(0.4, 1.0, 0.12), Vector3(-1.74, 1.5, 0.04), func(_player: Player) -> void:
		thunder()
		wake())
	_wheel = pivot(Vector3(1.6, 1.32, 0.06))
	var spokes: Array = [[RomeTiringShapes.turned([Vector2(0.15, -0.014), Vector2(0.172, -0.014), Vector2(0.172, 0.014), Vector2(0.15, 0.014), Vector2(0.15, -0.014)], 28), RomeTiringShapes.at(0, 0, 0, Vector3(90, 0, 0)), "#8a4a26"],
		[RomeTiringShapes.rod(0.03, 0.06), RomeTiringShapes.at(0, 0, 0, Vector3(90, 0, 0)), "#dba93a"], [RomeTiringShapes.rod(0.011, 0.07), RomeTiringShapes.at(0.0, 0.16, 0.045, Vector3(90, 0, 0)), "#3b271a"]]
	for i: int in 6:
		spokes.append([RomeTiringShapes.block(0.018, 0.3, 0.014), RomeTiringShapes.at(0, 0, 0, Vector3(0, 0, i * 30.0)), "#a3141c" if i % 2 else "#8a4a26"])
	part(RomeTiringShapes.joined(spokes), Vector3.ZERO, _wheel)
	handle("Wind on the scenery", Vector3(0.38, 0.38, 0.12), _wheel.position, func(_player: Player) -> void:
		if mode == CHOOSING:
			pick(picked + 1)
			show_place(String(_data.scenes[ids[picked]].place))
			Captions.say(self, "%s.%s  %s" % [ids[picked][0], ids[picked][2], Rome.SCENES[ids[picked]]], 3.0)
			_open_goal = _resting()
			wake())


# --- Choosing

func pick(to: int, quiet := false) -> void:
	var was := picked
	picked = posmod(to, ids.size())
	_title.text = "%s.%s  %s" % [["I", "II", "III", "IV", "V"][ids[picked][0].to_int() - 1], ids[picked][2], Rome.SCENES[ids[picked]].to_upper()]
	_title.pixel_size = minf(0.105, 2.1 / maxf(_title.text.length() * 0.62, 1.0)) / 64.0
	_pull(was, 0.0)
	_pull(picked, 0.0 if quiet else 0.05)
	_rested = 0.0
	if not quiet:
		sound(S + "drawer", _drawers[picked].position, -14.0, 1.25)
		_open_goal = _resting()


func _pull(which: int, out: float) -> void:
	var tween := _drawers[which].create_tween()
	tween.tween_property(_drawers[which], "position:z", 0.095 + out, 0.25).set_trans(Tween.TRANS_SINE)


## How far the curtain is drawn between plays: half, until the scene has been played on the floor.
func _resting() -> float:
	var rome := Rome.of(self)
	return 0.9 if rome != null and rome.has_played(ids[picked]) else 0.52


func _show_laurels() -> void:
	var rome := Rome.of(self)
	for i: int in ids.size():
		_laurels[i].visible = rome != null and rome.has_played(ids[i])


func _sit_down() -> void:
	_alone = 0.0
	if mode == CHOOSING:
		_open_goal = _resting()
		_station.say_hint(CHOOSE_HINT)
	elif mode == PLAYING:
		_station.say_hint(PLAY_HINT)
	wake()


func _get_up() -> void:
	if mode == BY_HAND:
		_put_away()
	elif mode == CHOOSING:
		_pull(picked, 0.0)


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		match mode:
			BY_HAND:
				_put_away()
			_:
				_take_over()
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_T:
			thunder()
			return
		if mode == BY_HAND and _hand_key(code, Captions.picked(event)):
			return
	if event.is_echo():
		return
	match mode:
		CHOOSING:
			if _ending and event.is_pressed():
				_finish_ending()
			if event.is_action_pressed(&"left"):
				pick(picked - 1)
			elif event.is_action_pressed(&"right"):
				pick(picked + 1)
			elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
				pick((picked + 9) % 18)
			elif event.is_action_pressed(&"fire"):
				begin()
		PLAYING:
			if event.is_action_pressed(&"fire"):
				_voice.quiet()
				_wait = 0.0
		BY_HAND:
			if event.is_action_pressed(&"fire"):
				_speak_by_hand()


# --- Playing a scene by itself

func begin() -> void:
	if _ending:
		_finish_ending()
	_clear()
	mode = PLAYING
	var scene: Dictionary = _data.scenes[ids[picked]]
	_beats = scene.beats
	_beat = 0
	_speaking = ""
	_wait = 2.7 if String(scene.place) != place else 1.5
	_pull(picked, 0.13)
	sound(S + "drawer", _drawers[picked].position, -8.0)
	show_place(String(scene.place))
	light(String(scene.light))
	_draw_curtain(1.0)
	_station.say_hint(PLAY_HINT)
	wake()


func _draw_curtain(to: float) -> void:
	if absf(_open_goal - to) > 0.1:
		sound("curtain", Vector3(0, 1.6, 0), -14.0, 1.35)
	_open_goal = to


func _run(delta: float) -> void:
	_wait -= delta
	var guard := 0
	while _wait <= 0.0 and mode == PLAYING and guard < 60:
		guard += 1
		if _beat >= _beats.size():
			_end()
			return
		_do(_beats[_beat])
		_beat += 1


func _do(beat: Array) -> void:
	match String(beat[0]):
		"in":
			var side := -1.0 if (float(beat[2]) < 0.0 if beat.size() < 5 else beat[4] == "l") else 1.0
			_bring(beat[1], side, float(beat[2]), float(beat[3]))
		"go":
			if puppets.has(beat[1]):
				puppets[beat[1]].walk_to(_spot(float(beat[2]), float(beat[3])))
		"out":
			_send(beat[1], beat[2] if beat.size() > 2 else "")
		"do":
			if puppets.has(beat[1]):
				var puppet := puppets[beat[1]]
				puppet.act(beat[2])
				if beat[2] in ["fall", "stamp"]:
					sound(S + "wood_%d" % randi_range(0, 2), puppet.position + _stage.position, -6.0, 0.7)
		"say":
			_say(beat[1], beat[2], beat[3])
		"wait":
			_wait = float(beat[1])
		"hold":
			if puppets.has(beat[1]):
				puppets[beat[1]].hold(beat[2])
		"put":
			put(beat[1], float(beat[2]), float(beat[3]))
		"off":
			_take_off(beat[1])
		"light":
			light(beat[1])
		"noise":
			_noise(beat[1])


func _say(who: String, line: String, how: String) -> void:
	var speech := Voice.text_of(line)
	_voice.speak(line)
	_speaking = who
	_wait = (_voice.stream.get_length() if ResourceLoader.exists(Voice.RECORDINGS + line + ".ogg") else speech.length() * 0.06) + 0.45
	if puppets.has(who):
		puppets[who].act(how)
	_caption(who, speech, _wait + 0.4)


func _caption(who: String, speech: String, seconds: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 9.0:
		Captions.say(self, "%s: %s" % [title_of(who), speech], seconds)


func title_of(who: String) -> String:
	return String((_data.names as Dictionary).get(who, "Soldier" if who.begins_with("soldier") else who.capitalize()))


func _spot(x: float, depth: float) -> Vector3:
	return Vector3(x * 0.95, 0, -0.13 - depth * 0.95)


func _bring(who: String, side: float, x: float, depth: float) -> void:
	var goal := _spot(x, depth)
	if not puppets.has(who):
		var made := RomeTiringPuppet.make(who)
		made.position = Vector3(side * 1.22, 0, goal.z)
		_stage.add_child(made)
		puppets[who] = made
		Blocks.light_from_probes(made)
	puppets[who].walk_to(goal)
	puppets[who].set_meta(&"leaving", false)


func _send(who: String, side: String) -> void:
	if not puppets.has(who):
		return
	var puppet := puppets[who]
	if puppet.is_down:
		return
	var way := signf(puppet.position.x) if side.is_empty() else (-1.0 if side == "l" else 1.0)
	puppet.held_pose = "ride" if puppet.is_riding else "rest"
	puppet.act("rest" if not puppet.is_riding else "mount")
	puppet.walk_to(Vector3((way if way != 0.0 else 1.0) * 1.24, 0, puppet.position.z))
	puppet.set_meta(&"leaving", true)


func _end() -> void:
	var id := ids[picked]
	var first := not seen.has(id)
	seen[id] = int(seen.get(id, 0)) + 1
	mode = CHOOSING
	_ending = true
	_draw_curtain(0.0)
	light("rest")
	_pull(picked, 0.05)
	_station.say_hint(CHOOSE_HINT)
	fact("toy_theater")
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree() or not _ending:
		return
	if first: # Somebody liked it. The benches are behind the player, and empty.
		sound(S + "clap", Vector3(0.7, 1.0, 3.2), -12.0)
	_finish_ending()


func _finish_ending() -> void:
	_ending = false
	_clear()
	_open_goal = _resting()


func _clear() -> void:
	_voice.quiet()
	for who: String in puppets:
		puppets[who].queue_free()
	puppets.clear()
	for what: String in _things:
		_things[what].queue_free()
	_things.clear()
	_spoken.clear()


func light(mood: String) -> void:
	_mood = mood


func thunder() -> void:
	_tin_shake = 1.6
	_flash = 1.0
	sound(S + "tin", _tin.position, -4.0, randf_range(0.92, 1.05))


func _noise(what: String) -> void:
	match what:
		"thunder":
			thunder()
		"comet":
			_comet()
		"paper":
			_flutter()
			sound("paper_crumple", Vector3(0, 1.2, -0.3), -10.0)
		_:
			sound(S + what, Vector3(-0.9 if what == "shout" else 0.0, 1.2, -0.8), {"shout": -9.0, "hooves": -6.0, "drum": -8.0}.get(what, -5.0) as float)


## A gilt star is pulled across the sky on a string.
func _comet() -> void:
	var star := part(RomeTiringShapes.joined([[RomeTiringShapes.ball(0.05, 0.05, 0.02, 8), Vector3.ZERO, "#fff0b0"], [RomeTiringShapes.cut([Vector2(-0.3, 0.05), Vector2(0, -0.02), Vector2(0, 0.02), Vector2(-0.22, 0.085)], 0.004), Vector3.ZERO, "#f0b040"]]), Vector3(-1.1, 1.98, -0.6))
	star.rotation.z = -0.12
	var tween := star.create_tween()
	tween.tween_property(star, "position", Vector3(1.1, 1.78, -0.6), 2.6)
	tween.tween_callback(star.queue_free)


## Bad verses, falling.
func _flutter() -> void:
	for i: int in 9:
		var sheet := part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.04, 0.052, 0.001), Vector3.ZERO, "#efe4c4"]]), Vector3(0.1 + randf_range(-0.05, 0.05), BOARDS + 0.3, -0.35))
		var land := Vector3(0.1 + randf_range(-0.45, 0.45), BOARDS + 0.004, -0.35 + randf_range(-0.2, 0.22))
		var tween := sheet.create_tween().set_parallel()
		tween.tween_property(sheet, "position", land, randf_range(1.6, 3.0)).set_ease(Tween.EASE_IN)
		tween.tween_property(sheet, "rotation", Vector3(-PI / 2.0, randf() * TAU, 0), 1.6)
		tween.chain().tween_interval(6.0)
		tween.chain().tween_callback(sheet.queue_free)


# --- Scenery

func show_place(to: String) -> void:
	_wanted = to
	if _change != null and _change.is_running():
		return
	if to == place:
		return
	wake()
	sound(S + "wind", Vector3(1.6, 1.3, 0), -8.0)
	_change = create_tween()
	_change.tween_method(_slide_wings, _slide, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	_change.tween_callback(func() -> void:
		var art := load(ART + to + ".webp") as Texture2D
		_papers[0].set_shader_parameter(&"next_paint", art)
		for i: int in range(1, 6):
			_papers[i].set_shader_parameter(&"paint", art))
	_change.tween_method(func(amount: float) -> void: _papers[0].set_shader_parameter(&"roll", amount), 0.0, 0.999, 0.95).set_trans(Tween.TRANS_SINE)
	_change.parallel().tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU, 0.95).set_trans(Tween.TRANS_SINE)
	_change.tween_callback(func() -> void: _set_place(to))
	_change.tween_method(_slide_wings, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_change.tween_callback(func() -> void:
		sound(S + "wood_1", Vector3(0, 1.0, -0.4), -14.0)
		if _wanted != place:
			(func() -> void: show_place(_wanted)).call_deferred())


func _set_place(to: String) -> void:
	place = to
	_wanted = to
	var art := load(ART + to + ".webp") as Texture2D
	for paint: ShaderMaterial in _papers:
		paint.set_shader_parameter(&"paint", art)
	_papers[0].set_shader_parameter(&"roll", 0.0)
	_show_light(0.0)


func _slide_wings(amount: float) -> void:
	_slide = amount
	for i: int in 4:
		_wings[i].position.x = WINGS[i].x + signf(WINGS[i].x) * amount * SLID
	_border.position.y = 2.13 + amount * 0.24


## Sets a piece of furniture on the little stage.
func put(what: String, x: float, depth: float) -> void:
	_take_off(what)
	var made := part(thing(what), _stage.position + _spot(x, depth))
	_things[what] = made
	if what == "image":
		var garland := part(RomeTiringShapes.joined(RomeTiringShapes.wreath(0.032, 0.022, "#c8352c", 14)), made.position + Vector3(0, 0.36, 0))
		_things["garland"] = garland
	made.scale = Vector3(1, 0.01, 1)
	made.create_tween().tween_property(made, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if what in ["rostra", "bier", "table", "hill"]:
		sound(S + "wood_0", made.position, -10.0, 0.8)


func _take_off(what: String) -> void:
	if _things.has(what):
		var old := _things[what]
		_things.erase(what)
		var tween := old.create_tween()
		if what == "bier": # The crowd takes up the body.
			tween.tween_property(old, "position", old.position + Vector3(-1.4, 0.1, 0), 3.0)
		else:
			tween.tween_property(old, "position:y", old.position.y - 0.36, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_callback(old.queue_free)


## How high the ground is at a place on the stage, for whoever climbs the rostra or the hill.
func _ground(at: Vector3) -> float:
	for what: String in ["rostra", "hill"]:
		if _things.has(what):
			var way := _things[what].position - _stage.position - at
			var wide := 0.13 if what == "rostra" else 0.17
			var near := maxf(absf(way.x), absf(way.z) * 1.1)
			if near < wide + 0.09:
				return (0.135 if what == "rostra" else 0.2) * smoothstep(wide + 0.09, wide, near)
	return 0.0


static func thing(what: String) -> ArrayMesh:
	var stone := "#d8cdb6"
	var parts: Array = []
	match what:
		"image", "pompey": # Statues with cloths over their heads.
			parts = [[RomeTiringShapes.block(0.13, 0.1, 0.13), Vector3(0, 0.05, 0), stone], [RomeTiringShapes.block(0.15, 0.016, 0.15), Vector3(0, 0.104, 0), stone],
				[RomeTiringShapes.cloth([Vector2(0.06, 0.11), Vector2(0.055, 0.22), Vector2(0.058, 0.3), Vector2(0.034, 0.36), Vector2(0.03, 0.4), Vector2(0.0, 0.43)], Vector2(1, 0.8), 8, 0.14), Vector3.ZERO, stone]]
		"rostra":
			parts = [[RomeTiringShapes.block(0.3, 0.12, 0.26), Vector3(0, 0.06, 0), stone], [RomeTiringShapes.block(0.33, 0.016, 0.29), Vector3(0, 0.127, 0), Color(stone).lightened(0.2)], [RomeTiringShapes.block(0.33, 0.02, 0.29), Vector3(0, 0.01, 0), stone]]
			for i: int in 3: # The beaks of ships
				parts.append([RomeTiringShapes.rod(0.02, 0.07, 0.004, 8), RomeTiringShapes.at(-0.1 + i * 0.1, 0.075, 0.155, Vector3(75, 0, 0)), "#a8873c"])
		"bier":
			parts = [[RomeTiringShapes.block(0.34, 0.012, 0.12), Vector3(0, 0.07, 0), "#6e4426"], [RomeTiringShapes.ball(0.3, 0.075, 0.1, 14), Vector3(0, 0.095, 0), "#a3141c"], [RomeTiringShapes.cloth([Vector2(0.17, 0.02), Vector2(0.165, 0.06), Vector2(0.155, 0.085)], Vector2(1, 0.38), 18, 0.05), Vector3.ZERO, "#8c1018"]]
			for x: float in [-0.15, 0.15]:
				for z: float in [-0.045, 0.045]:
					parts.append([RomeTiringShapes.rod(0.006, 0.07), Vector3(x, 0.035, z), "#4a2f1c"])
		"table":
			parts = [[RomeTiringShapes.block(0.24, 0.012, 0.12), Vector3(0, 0.13, 0), "#7a4a26"], [RomeTiringShapes.block(0.07, 0.002, 0.05), Vector3(-0.03, 0.137, 0.01), "#efe4c4"], [RomeTiringShapes.rod(0.006, 0.05), Vector3(0.07, 0.16, 0), "#f2ead0"], [RomeTiringShapes.ball(0.012, 0.024, 0.012, 8), Vector3(0.07, 0.196, 0), "#ffd070"]]
			for x: float in [-0.1, 0.1]:
				parts.append([RomeTiringShapes.block(0.014, 0.126, 0.09), Vector3(x, 0.063, 0), "#5a3418"])
		"chair":
			parts = [[RomeTiringShapes.block(0.13, 0.012, 0.11), Vector3(0, 0.12, 0), "#a8873c"], [RomeTiringShapes.block(0.13, 0.17, 0.012), Vector3(0, 0.21, -0.05), "#a3141c"], [RomeTiringShapes.block(0.15, 0.016, 0.018), Vector3(0, 0.3, -0.05), "#dba93a"]]
			for x: float in [-0.055, 0.055]:
				parts.append([RomeTiringShapes.block(0.012, 0.12, 0.1), Vector3(x, 0.06, 0), "#8a6a28"])
		"rock":
			for i: int in 5:
				parts.append([RomeTiringShapes.ball(0.2 - i * 0.02, 0.14 - i * 0.014, 0.14, 7), RomeTiringShapes.at(-0.1 + i * 0.055, 0.04 + 0.03 * (i % 2), 0.03 * (i % 3), Vector3(i * 20, i * 50, 10)), Color("#77748a").darkened(0.08 * (i % 3))])
		"hill":
			parts = [[RomeTiringShapes.turned([Vector2(0.27, 0), Vector2(0.24, 0.06), Vector2(0.2, 0.14), Vector2(0.15, 0.195), Vector2(0, 0.2)], 11), Vector3.ZERO, "#8a7f4c"]]
			for i: int in 14:
				parts.append([RomeTiringShapes.rod(0.004, 0.03, 0.0, 5), Vector3(cos(i * 2.4) * 0.2, 0.15 - 0.012 * (i % 4), sin(i * 2.4) * 0.2), "#5f6a34"])
	return RomeTiringShapes.joined(parts)


# --- By hand

func _take_over() -> void:
	if _ending:
		_finish_ending()
	_voice.quiet()
	if puppets.is_empty():
		var cast: Array[String] = []
		var scene: Dictionary = _data.scenes[ids[picked]]
		for beat: Array in scene.beats:
			if beat[0] == "in" and beat[1] not in cast and cast.size() < 9:
				cast.append(beat[1])
		show_place(String(scene.place))
		light(String(scene.light))
		for i: int in cast.size():
			var x := lerpf(-0.7, 0.7, float(i) / maxi(cast.size() - 1, 1))
			_bring(cast[i], -1.0 if x < 0.0 else 1.0, x, 0.25 + 0.25 * (i % 2))
	mode = BY_HAND
	_draw_curtain(1.0)
	_station.say_hint(HAND_HINT % mini(puppets.size(), 9))
	choose_puppet(0)
	wake()


func choose_puppet(to: int) -> void:
	if to >= puppets.size():
		return
	hand = to
	var mine := mine_now()
	if mine.is_down:
		mine.act("rise")
	else:
		mine.act("bow")
	Captions.say(self, title_of(mine.who), 1.8)


func mine_now() -> RomeTiringPuppet:
	return puppets.values()[hand] as RomeTiringPuppet


func _hand_key(code: Key, number: int) -> bool:
	if number >= 0:
		choose_puppet(number)
		return true
	var what: String = {KEY_Z: "bow", KEY_X: "raise", KEY_C: "fall", KEY_V: "stab"}.get(code, "")
	if what.is_empty():
		return false
	var mine := mine_now()
	if what == "fall" and mine.is_down:
		what = "rise"
	elif what == "stab" and mine.in_hand.is_empty():
		mine.hold("dagger")
	mine.act(what)
	if what == "fall":
		sound(S + "wood_0", mine.position + _stage.position, -4.0, 0.7)
	elif what == "stab":
		sound(S + "stab", mine.position + _stage.position, -8.0)
		for other: RomeTiringPuppet in puppets.values(): # Whoever is in the way obliges.
			if other != mine and not other.is_down and other.position.distance_to(mine.position) < 0.2:
				other.act("fall")
				sound(S + "wood_2", other.position + _stage.position, -4.0, 0.7)
				break
	return true


## The next thing this character says in the scene, from the book.
func _speak_by_hand() -> void:
	var who := mine_now().who
	var speaker: String = (_data.speakers as Dictionary).get(who, who.to_upper())
	var lines: Array[String] = []
	for speech: Array in Rome.speeches(ids[picked]):
		if speech[0] == speaker:
			lines.append(speech[1])
	if lines.is_empty():
		mine_now().act("think")
		Captions.say(self, "%s has nothing to say here, and stands very well." % title_of(who), 3.0)
		return
	var next := int(_spoken.get(who, 0)) % lines.size()
	_spoken[who] = next + 1
	var verses := lines[next].split("\n")
	var short := "\n".join(verses.slice(0, 2))
	mine_now().act(["talk", "raise", "point", "talk"][next % 4])
	sound(S + "mutter_%d" % (absi(who.hash()) % 3), mine_now().position + _stage.position, -8.0, 0.9 + 0.05 * (absi(who.hash()) % 6))
	_caption(who, short + (" ..." if verses.size() > 2 else ""), 2.0 + short.length() * 0.055)


func _put_away() -> void:
	mode = CHOOSING
	_clear()
	light("rest")
	_open_goal = _resting()
	_station.say_hint(CHOOSE_HINT)


# --- Every frame while something moves

func wake() -> void:
	set_process(true)
	_alone = 0.0


func _process(delta: float) -> void:
	if mode == PLAYING:
		_run(delta)
	elif mode == BY_HAND and not puppets.is_empty():
		var stick := _station.stick()
		var mine := mine_now()
		if stick.length() > 0.1 and not mine.is_down:
			var to := mine.position + Vector3(stick.x, 0, stick.y) * 0.07
			mine.walk_to(Vector3(clampf(to.x, -0.95, 0.95), 0, clampf(to.z, -1.05, -0.1)))
		elif mine.position.x > -1.0 and mine.position.x < 1.0 and absf(mine.target.x - mine.position.x) < 0.08:
			mine.walk_to(Vector3(mine.position.x, 0, mine.position.z))
	for who: String in puppets.keys():
		var puppet := puppets[who]
		var step := puppet.is_walking()
		puppet.ground = _ground(puppet.position)
		puppet.advance(delta)
		if not step and puppet.has_meta(&"walked"):
			puppet.remove_meta(&"walked")
			if puppet.get_meta(&"leaving", false):
				puppets.erase(who)
				puppet.queue_free()
				continue
			puppet.face(-signf(puppet.position.x) if absf(puppet.position.x) > 0.06 else 0.4)
		elif step:
			puppet.set_meta(&"walked", true)
	_open = move_toward(_open, _open_goal, delta * 0.85)
	for paint: ShaderMaterial in _curtains:
		paint.set_shader_parameter(&"open", smoothstep(0.0, 1.0, _open))
	_flash = maxf(_flash - delta * 1.6, 0.0)
	_tin_shake = maxf(_tin_shake - delta, 0.0)
	_tin.rotation.x = sin(_tin_shake * 38.0) * 0.12 * minf(_tin_shake, 1.0)
	_show_light(delta)
	if _station.in_use():
		if mode == CHOOSING and not _ending:
			_rested += delta
			if _rested > 0.45 and _rested - delta <= 0.45:
				show_place(String(_data.scenes[ids[picked]].place))
		_look = move_toward(_look, 0.0 if mode == CHOOSING else 1.0, delta * 0.7)
		var at := to_global(EYE.lerp(EYE_CLOSE, smoothstep(0.0, 1.0, _look)))
		var focus := to_global(Vector3(0, 1.36, 0).lerp(Vector3(0, 1.46, -0.3), smoothstep(0.0, 1.0, _look)))
		_station.aim(Transform3D(Basis.looking_at(focus - at), at))
		return
	_look = 0.0
	if mode == PLAYING: # It goes on without the player, but not for nobody at all.
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		_alone = _alone + delta if player == null or player.global_position.distance_to(global_position) > 11.0 else 0.0
		if _alone > 5.0:
			mode = CHOOSING
			_clear()
			light("rest")
			_open_goal = 0.0
	elif not _ending and is_equal_approx(_open, _open_goal) and _flash <= 0.0 and _tin_shake <= 0.0 and (_change == null or not _change.is_running()):
		_rested += delta
		if _rested > 2.0:
			set_process(false)


func _show_light(delta: float) -> void:
	var mood := MOODS[_mood]
	var ease_ := 1.0 if delta <= 0.0 else 1.0 - exp(-3.0 * delta)
	_paper_light = _paper_light.lerp((mood[0] as Color) * float(mood[1]), ease_)
	_foot.light_energy = lerpf(_foot.light_energy, float(mood[2]), ease_)
	_top.light_energy = lerpf(_top.light_energy, float(mood[4]) + _flash * 2.0, ease_)
	_top.light_color = _top.light_color.lerp(mood[3], ease_)
	_top.visible = _top.light_energy > 0.02
	for paint: ShaderMaterial in _papers:
		paint.set_shader_parameter(&"light", Vector3(_paper_light.r, _paper_light.g, _paper_light.b))
		paint.set_shader_parameter(&"flash", _flash * 0.5)
	for paint: ShaderMaterial in _curtains:
		paint.set_shader_parameter(&"glow", 0.1 + _foot.light_energy * 0.25)
