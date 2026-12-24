class_name PierFoodLemonade
extends Prop
## Lemons to squeeze, sugar, ice and cold water. Every glass is made to taste.

const TOOLS: Array[String] = ["Lemon", "Sugar", "Water", "Ice"]
const VERBS: Array[String] = ["Hold to press half a lemon", "Add a spoonful", "Hold to pour", "Drop in a cube"]
const CUP := Vector3(0, 0.976, -0.24)
const PRESSED := 1.0 # Seconds for half a lemon.
const PALE := Color("e9efe6")
const JUICE := Color("ecd873")

var lemons := 0
var sugars := 0
var water := 0.0
var tool := 0
var cup: PierFoodCup

var _station: PropStation
var _tools: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _lever: Node3D
var _half: Node3D
var _stream: MeshInstance3D
var _press := 0.0
var _busy := false
var _running: AudioStreamPlayer3D


func _ready() -> void:
	_lever = pivot(Vector3(0, 1.36, -0.38))
	var lever := BowlingAssembly.new()
	lever.tube([Vector3(0, 0, 0.0), Vector3(0, 0.06, 0.2), Vector3(0, 0.1, 0.34)], 0.011, "#3a3a3a r0.8 m0.4")
	lever.ball(Vector3.ONE * 0.036, Vector3(0, 0.1, 0.35), PierFood.CORAL)
	lever.cylinder(0.012, 0.09, Vector3(0, -0.02, 0.14), "#3a3a3a r0.8 m0.4")
	lever.lathe([Vector2(0, 0), Vector2(0.02, 0.004), Vector2(0.034, 0.024), Vector2(0.036, 0.032), Vector2(0, 0.036)], Vector3(0, -0.09, 0.14), "#9b9c96 r0.4 m0.65")
	part(lever.build(), Vector3.ZERO, _lever)
	_half = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.027, 0), Vector2(0.027, 0.006), Vector2(0.018, 0.026), Vector2(0, 0.032)]), Blocks.material("#c9a52e r0.6")), Vector3(0, 1.172, -0.24))
	_half.hide()
	# What can be picked: a lemon, a spoon, a jug and tongs
	var lemon := BowlingAssembly.new()
	lemon.ball(Vector3(0.062, 0.05, 0.062), Vector3(0, 0.0, 0), "#c9a52e r0.6")
	lemon.cylinder(0.0265, 0.002, Vector3(0, 0.0245, 0), "#e8dda0 r0.6")
	for i: int in 8:
		lemon.box(Vector3(0.0016, 0.001, 0.022), Vector3(sin(TAU * i / 8.0) * 0.012, 0.0262, cos(TAU * i / 8.0) * 0.012), "#f3eccc r0.6", Vector3(0, 45.0 * i, 0))
	var spoon := BowlingAssembly.new()
	spoon.ball(Vector3(0.036, 0.012, 0.05), Vector3(0, -0.06, 0), PierFood.STEEL)
	spoon.ball(Vector3(0.026, 0.014, 0.036), Vector3(0, -0.054, 0), "#ece6da r0.9")
	spoon.tube([Vector3(0, -0.055, -0.02), Vector3(0.01, 0.0, -0.045), Vector3(0.03, 0.07, -0.06)], 0.004, PierFood.STEEL)
	var jug := BowlingAssembly.new()
	jug.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0), Vector2(0.066, 0.03), Vector2(0.062, 0.1), Vector2(0.044, 0.15), Vector2(0.05, 0.18), Vector2(0.046, 0.18), Vector2(0.04, 0.15), Vector2(0, 0.14)], Vector3.ZERO, "#4b7f79 r0.6")
	jug.tube([Vector3(0.05, 0.16, 0), Vector3(0.1, 0.14, 0), Vector3(0.1, 0.07, 0), Vector3(0.062, 0.05, 0)], 0.008, "#4b7f79 r0.6")
	jug.box(Vector3(0.03, 0.004, 0.026), Vector3(-0.056, 0.178, 0), "#4b7f79 r0.6", Vector3(0, 0, 24))
	var tongs := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		tongs.tube([Vector3(side * 0.012, -0.05, 0), Vector3(side * 0.022, 0.0, 0.03), Vector3(0, 0.05, 0.09)], 0.003, PierFood.STEEL)
	tongs.box(Vector3.ONE * 0.02, Vector3(0, -0.05, 0), "#dfeaea r0.1 a0.6")
	for piece: Array in [[lemon, Vector3(-0.22, 0.996, -0.13)], [spoon, Vector3(0.24, 1.1, -0.16)], [jug, Vector3(0.24, 0.95, -0.46)], [tongs, Vector3(0.46, 1.15, -0.42)]]:
		var holder := pivot(piece[1] as Vector3)
		part((piece[0] as BowlingAssembly).build(), Vector3.ZERO, holder)
		_tools.append(holder)
		_homes.append(holder.position)
	var bucket := BowlingAssembly.new() # Ice
	for i: int in 9:
		var out := 0.06 * (0.3 + i % 3 * 0.4)
		bucket.rounded(Vector3.ONE * 0.034, 0.005, Vector3(0.48 + out * sin(i * 2.4), 1.07 + 0.008 * (i % 3), -0.42 + out * cos(i * 2.4)), "#dfeaea r0.1 a0.6", Vector3(i * 57.0, i * 114.0, i * 57.0))
	part(bucket.build(), Vector3.ZERO)
	_stream = cylinder(0.004, 1.0, Vector3.ZERO, "#e6d27a r0.15")
	_stream.hide()
	_running = loop("loop_pour", CUP, -12.0, 8.0)
	_station = station("Make lemonade", "", Vector3(1.1, 0.5, 0.5), Vector3(0, 1.2, -0.2), Vector3(0, 1.7, 0.36), Vector3(0, 1.08, -0.26))
	_station.field_of_view = 60.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	PierFood.small(self, 6.5)


func _start() -> void:
	lemons = 0
	sugars = 0
	water = 0.0
	cup = PierFoodCup.make()
	cup.position = CUP
	add_child(cup)
	_choose(0)
	set_process(true)


func _choose(new_tool: int) -> void:
	tool = posmod(new_tool, TOOLS.size())
	_station.say_hint("[A] [D]  %s      [Space]  %s   [Esc]  Take it" % [TOOLS[tool], VERBS[tool]])
	for i: int in _tools.size():
		create_tween().tween_property(_tools[i], "position", _homes[i] + Vector3.UP * (0.035 if i == tool else 0.0), 0.15)


func _on_pressed(event: InputEvent) -> void:
	if _busy or _press > 0.0:
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		_choose(tool + step)
		sound("click", _homes[tool], -20.0, 1.2)
	elif event.is_action_pressed(&"fire") and _station._armed and (tool == 1 or tool == 3):
		_drop()


func is_full() -> bool:
	return cup != null and cup.level >= 0.97


func _drop() -> void:
	if is_full() or (tool == 3 and cup.ice >= 4):
		_station.say_hint("That's as much as it holds.   [Esc]  Take it")
		return
	_busy = true
	var which := tool
	var made := cup
	var tween := create_tween()
	tween.tween_property(_tools[which], "position", CUP + Vector3(0, 0.24 if which == 1 else 0.21, 0.02), 0.25).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tools[which], "rotation:x", 0.9, 0.12)
	tween.tween_callback(func() -> void:
		if made == cup and cup != null:
			if which == 1:
				sugars += 1
				cup.pour(0.03, PALE)
				sound("pier_food_sugar", CUP, -14.0, 1.4)
			else:
				cup.add_ice()
				cup.show_level(cup.level + 0.035)
				sound("ice_drop", CUP, -10.0))
	tween.tween_property(_tools[which], "rotation:x", 0.0, 0.12)
	tween.tween_property(_tools[which], "position", _homes[which] + Vector3.UP * 0.035, 0.25).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _busy = false)


func _process(delta: float) -> void:
	var held := _station.is_held() and not _busy and not is_full()
	var pressing := held and tool == 0 or _press > 0.0
	if pressing:
		_squeeze(delta)
	var pouring := held and tool == 2
	var jug_goal := CUP + Vector3(0.13, 0.17, 0.0) if pouring else _homes[2] + Vector3.UP * (0.035 if tool == 2 and _station.in_use() else 0.0)
	_tools[2].position = _tools[2].position.lerp(jug_goal, 1.0 - exp(-delta * 9.0))
	_tools[2].rotation.z = lerp_angle(_tools[2].rotation.z, 1.05 if pouring else 0.0, 1.0 - exp(-delta * 8.0))
	var flowing := pouring and _tools[2].rotation.z > 0.75
	if flowing:
		water += delta * 0.3
		cup.pour(delta * 0.3, PALE)
		_show_stream(CUP + Vector3(0.0, 0.2, 0.0), PALE, 0.004)
	elif not (pressing and _press > 0.35):
		_stream.hide()
	if _stream.visible and not _running.playing:
		_running.play()
	elif not _stream.visible and _running.playing:
		_running.stop()
	if not _station.in_use() and _press <= 0.0 and _tools[2].position.distance_to(jug_goal) < 0.002:
		_running.stop()
		set_process(false)


func _squeeze(delta: float) -> void:
	if _press == 0.0:
		_half.show()
		_half.scale = Vector3.ONE
		sound("pier_food_squeeze", _half.position, -6.0, randf_range(0.9, 1.1))
	_press += delta / PRESSED
	var down := sin(minf(_press / 0.75, 1.0) * PI / 2.0) if _press < 0.75 else 1.0 - smoothstep(0.75, 1.0, _press)
	_lever.rotation.x = 0.62 * down
	_half.scale.y = 1.0 - 0.65 * minf(_press / 0.75, 1.0)
	if _press > 0.35 and _press < 0.85 and cup != null:
		cup.pour(delta * 0.17, JUICE)
		_show_stream(Vector3(CUP.x, 1.12, CUP.z), JUICE, 0.0028)
	else:
		_stream.hide()
	if _press >= 1.0:
		_press = 0.0
		_half.hide()
		_lever.rotation.x = 0.0
		lemons += 1


func _show_stream(from: Vector3, color: Color, wide: float) -> void:
	var low := CUP.y + 0.006 + 0.11 * cup.level
	_stream.show()
	_stream.scale = Vector3(wide / 0.004, from.y - low, wide / 0.004)
	_stream.position = Vector3(from.x, (from.y + low) / 2.0, from.z)
	_stream.material_override = Blocks.material("#%s r0.15" % color.to_html(false))


func _stop() -> void:
	_stream.hide()
	_running.stop()
	for i: int in [0, 1, 3]:
		_tools[i].position = _homes[i]
	var made := cup
	cup = null
	remove_child(made)
	if made.level < 0.08 or not is_inside_tree():
		made.queue_free()
		return
	fact("pier_lemonade")
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(made.serve("Lemonade" if lemons > 0 else "Water", 5, taste()))


## What it was like, said after the last sip.
func taste() -> String:
	if lemons == 0:
		return "Mostly sugar." if sugars > 2 else "Cold water. You've had worse."
	if water < 0.15:
		return "Strong enough to take the paint off."
	if sugars == 0:
		return "Sour enough to whistle."
	if sugars > lemons + 1:
		return "Sweet enough to make your teeth hum."
	if lemons > sugars + 2:
		return "Sour. Good, though."
	return "Exactly how it should be." if cup == null and lemons >= 2 else "Thin, but it's cold."
