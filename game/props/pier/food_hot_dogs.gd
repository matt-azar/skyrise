class_name PierFoodHotDogs
extends Prop
## Hot dogs on a roller grill. The player squeezes the mustard and ketchup on themselves.

const GRILL := Vector3(-0.78, 1.133, -0.4)
const TRAY := Vector3(0, 0.99, -0.2)
const ONIONS := Vector3(0.95, 1.085, -0.42)
const LENGTH := 0.16
const TOPS: Array[Array] = [["Mustard", "#d9a520"], ["Ketchup", "#a8241a"], ["Onions", "#6b4322"]]
const MOST := 220 # Points in all lines together.

## What is on it: {"kind": 0 or 1, "path": [Vector2(along, across)]}.
var lines: Array[Dictionary] = []
var onions: Array[float] = []
var tool := 0

var _station: PropStation
var _dogs: MultiMeshInstance3D
var _plate: MeshInstance3D
var _tongs: Node3D
var _bottles: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _along := -0.06
var _slide := 0.0
var _squirting := false
var _points := 0
var _redraw := 0.0
var _busy := false
var _roll := 0.0
var _squirt: AudioStreamPlayer3D


func _ready() -> void:
	_dogs = PierFood.many(_dog_mesh(), 5, self)
	_plate = part(null, TRAY)
	_tongs = pivot(GRILL)
	var tongs := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		tongs.tube([Vector3(0, 0, side * 0.016), Vector3(0, 0.08, side * 0.03), Vector3(0, 0.2, 0)], 0.004, PierFood.STEEL)
	part(tongs.build(), Vector3.ZERO, _tongs)
	_tongs.hide()
	for i: int in 2:
		var at := Vector3(0.3 + 0.09 * i, 0.95, -0.16)
		var bottle := pivot(at)
		var made := BowlingAssembly.new()
		made.lathe([Vector2(0, 0), Vector2(0.026, 0.002), Vector2(0.028, 0.012), Vector2(0.027, 0.105), Vector2(0.03, 0.108), Vector2(0.03, 0.122), Vector2(0.012, 0.132), Vector2(0.004, 0.18), Vector2(0, 0.18)], Vector3.ZERO, String(TOPS[i][1]) + " r0.45", Vector3.ZERO, 18)
		made.text("MUSTARD" if i == 0 else "KETCHUP", 0.017, Vector3(0, 0.06, 0.0282), "#efe4c8 r0.45", "sign_light")
		part(made.build(), Vector3.ZERO, bottle)
		_bottles.append(bottle)
		_homes.append(at)
	var fork := pivot(ONIONS + Vector3(0.05, 0.0, 0.08))
	var made_fork := BowlingAssembly.new()
	made_fork.tube([Vector3(0, 0.008, 0), Vector3(0.05, 0.06, 0.04), Vector3(0.14, 0.13, 0.1)], 0.004, PierFood.STEEL)
	made_fork.box(Vector3(0.03, 0.002, 0.04), Vector3(-0.014, 0.004, 0), PierFood.STEEL)
	part(made_fork.build(), Vector3.ZERO, fork)
	_bottles.append(fork)
	_homes.append(fork.position)
	var pan := BowlingAssembly.new()
	for i: int in 46:
		var out := 0.115 * sqrt(fposmod(i * 0.7548777, 1.0))
		_strip(pan, Vector3(cos(i * 2.4) * out, 0.004 + 0.005 * (i % 3), sin(i * 2.4) * out), i)
	part(pan.build(), ONIONS)
	PierFood.steam(self, ONIONS, 0.3, 0.55)
	_squirt = loop("loop_pier_food_squirt", TRAY, -14.0, 6.0)
	var sizzle := loop("loop_sizzle", ONIONS, -21.0, 7.0)
	sizzle.autoplay = true
	sizzle.play.call_deferred()
	handle("Stir the onions", Vector3(0.44, 0.26, 0.44), Vector3(0.95, 1.16, -0.4), _stir)
	_station = station("Make a hot dog", "", Vector3(1.3, 0.42, 0.42), Vector3(-0.35, 1.18, -0.28), Vector3(0.02, 1.44, 0.16), Vector3(0.02, 0.99, -0.22))
	_station.field_of_view = 50.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_place_dogs()
	PierFood.only_near(self, 7.0)
	PierFood.small(self, 7.0)


static func _strip(into: BowlingAssembly, at: Vector3, i: int) -> void:
	var color: String = ["#6b4322 r0.5", "#553019 r0.5", "#7d5430 r0.5", "#38210f r0.5"][i % 4]
	var turn := Basis.from_euler(Vector3(0.5 * sin(i * 3.0), i * 1.7, 0.4 * cos(i * 2.0)))
	into.tube([at + turn * Vector3(-0.013, 0, 0.004), at + turn * Vector3(-0.005, 0.001, -0.002), at + turn * Vector3(0.005, 0.001, -0.002), at + turn * Vector3(0.013, 0, 0.004)], 0.0023, color, 4)


static func _circle(radius: float, at := Vector2.ZERO, sides := 14) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in sides:
		made.append(at + Vector2(cos(TAU * i / sides), sin(TAU * i / sides)) * radius)
	return made


static func _dog_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	PierFood.loaf(_circle(0.0135), LENGTH + 0.01, -LENGTH / 2.0 - 0.005, LENGTH / 2.0 + 0.005, 0.014, "#9c4a2c r0.35", "#c98a6a r0.35", made)
	for i: int in 5: # Marks from the rollers
		made.tube([Vector3(-0.05 + 0.025 * i, 0.0122, -0.006), Vector3(-0.05 + 0.025 * i, 0.0138, 0.0), Vector3(-0.05 + 0.025 * i, 0.0122, 0.006)], 0.0011, "#4a1d10 r0.35", 4)
	return made.build()


func _place_dogs() -> void:
	for i: int in 5:
		var turn := Basis.from_euler(Vector3(_roll + i * 1.3, 0, 0))
		_dogs.multimesh.set_instance_transform(i, Transform3D(turn, GRILL + Vector3(0.02 * sin(i * 2.0), 0.0, -0.171 + 0.057 * i)))
		_dogs.multimesh.set_instance_color(i, Color.WHITE.darkened(0.1 * (i % 3)))


func _process(delta: float) -> void:
	_roll += delta * 0.7
	_place_dogs()
	if _station.in_use():
		_squeeze(delta)


func _start() -> void:
	lines.clear()
	onions.clear()
	_points = 0
	_along = -0.06
	tool = 0
	_busy = true
	_plate.mesh = null
	_station.say_hint("Coming up.")
	var bun := BowlingAssembly.new()
	_build(LENGTH / 2.0, [], [], bun, false)
	var tween := create_tween()
	tween.tween_callback(func() -> void:
		_tongs.show()
		_tongs.position = GRILL + Vector3(0, 0.12, 0.057)
		_plate.mesh = bun.build()
		sound("pier_food_paper", TRAY, -12.0, 1.2))
	tween.tween_property(_tongs, "position", GRILL + Vector3(0, 0.0, 0.057), 0.2)
	tween.tween_callback(sound.bind("click", GRILL, -10.0, 1.4))
	tween.tween_property(_tongs, "position", TRAY + Vector3(0, 0.16, 0), 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tongs, "position", TRAY + Vector3(0, 0.03, 0), 0.18)
	tween.tween_callback(func() -> void:
		_busy = false
		_show_food()
		_choose(0))
	tween.tween_property(_tongs, "position", TRAY + Vector3(0, 0.3, 0.1), 0.25)
	tween.tween_callback(_tongs.hide)


func _choose(new_tool: int) -> void:
	tool = posmod(new_tool, TOPS.size())
	if _station.in_use():
		_station.say_hint("[W] [S]  %s   [A] [D] or mouse  Along the bun   [Space]  %s   [Esc]  Take it" % [TOPS[tool][0], "Drop some on" if tool == 2 else "Hold to squeeze"])


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_slide += motion.screen_relative.x * 0.0006 * Settings.mouse_sensitivity
		return
	if _busy:
		return
	var step := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
	if step != 0:
		_choose(tool + step)
		sound("click", TRAY, -20.0, 1.1)
	elif tool == 2 and event.is_action_pressed(&"fire") and _station._armed and onions.size() < 6:
		onions.append(_along)
		sound("pier_food_floss", TRAY, -10.0, 0.7)
		_show_food()


func _squeeze(delta: float) -> void:
	_along = clampf(_along + _station.stick().x * 0.1 * delta + _slide, -0.072, 0.072)
	_slide = 0.0
	var squeezing := _station.is_held() and tool < 2 and not _busy and _points < MOST
	for i: int in _bottles.size():
		var goal := Transform3D(Basis.IDENTITY, _homes[i])
		if i == tool and not _busy:
			var over := TRAY + Vector3(_along, 0.056, 0)
			# Upside down, with the nozzle at the hot dog
			goal = Transform3D(Basis.from_euler(Vector3(0, 0, PI - 0.5)), over + Vector3(0.18 * sin(0.5), 0.18 * cos(0.5), 0)) if i < 2 else Transform3D(Basis.IDENTITY, over + Vector3(0.0, 0.02, 0))
		_bottles[i].transform = _bottles[i].transform.interpolate_with(goal, 1.0 - exp(-delta * 14.0))
	if squeezing:
		if not _squirting:
			lines.append({"kind": tool, "path": []})
			_squirt.play()
		var path: Array = lines[-1].path
		var across := 0.0045 * sin(_points * 0.55) # A shaky hand
		if path.is_empty() or absf((path[-1] as Vector2).x - _along) > 0.0022:
			path.append(Vector2(_along, across))
			_points += 1
			_redraw = maxf(_redraw, 0.001)
	elif _squirting:
		_squirt.stop()
	_squirting = squeezing
	if _redraw > 0.0:
		_redraw -= delta
		if _redraw <= -0.0:
			_show_food()
			_redraw = 0.0


func _show_food() -> void:
	var made := BowlingAssembly.new()
	_build(LENGTH / 2.0, lines, onions, made)
	_plate.mesh = made.build()


## A hot dog as far as `to`, where it has been bitten off.
static func _build(to: float, squirts: Array, dropped: Array, into: BowlingAssembly, with_dog := true) -> void:
	# The bun in cross-section: split at the top and open
	var outline := PackedVector2Array([Vector2(-0.030, 0.004), Vector2(-0.022, -0.012), Vector2(-0.008, -0.018), Vector2(0.008, -0.018), Vector2(0.022, -0.012), Vector2(0.030, 0.004),
			Vector2(0.031, 0.018), Vector2(0.026, 0.029), Vector2(0.019, 0.031), Vector2(0.0145, 0.024), Vector2(0.0135, 0.010), Vector2(0.007, 0.002), Vector2(-0.007, 0.002), Vector2(-0.0135, 0.010), Vector2(-0.0145, 0.024), Vector2(-0.019, 0.031), Vector2(-0.026, 0.029), Vector2(-0.031, 0.018)])
	for i: int in outline.size():
		outline[i].y += 0.018
	PierFood.loaf(outline, LENGTH, -LENGTH / 2.0, to, 0.02, "#c48a48 r0.85", "#ecd9ae r0.85", into)
	if with_dog:
		var end := to if to < LENGTH / 2.0 - 0.001 else LENGTH / 2.0 + 0.005
		PierFood.loaf(_circle(0.0135, Vector2(0, 0.035)), LENGTH + 0.01, -LENGTH / 2.0 - 0.005, end, 0.014, "#9c4a2c r0.35", "#c98a6a r0.35", into)
	for i: int in squirts.size():
		var line: Dictionary = squirts[i]
		var path: Array[Vector3] = []
		for point: Vector2 in line.path:
			if point.x < to - 0.002:
				path.append(Vector3(point.x, 0.0495 + 0.0014 * mini(i, 6), point.y))
		if path.size() == 1: # A dot
			into.ball(Vector3.ONE * 0.011, path[0], String(TOPS[line.kind][1]) + " r0.35", Vector3.ZERO, 8)
		elif path.size() > 1:
			into.tube(path, 0.0042, String(TOPS[line.kind][1]) + " r0.35", 7)
			into.ball(Vector3.ONE * 0.0086, path[0], String(TOPS[line.kind][1]) + " r0.35", Vector3.ZERO, 8)
			into.ball(Vector3.ONE * 0.0086, path[-1], String(TOPS[line.kind][1]) + " r0.35", Vector3.ZERO, 8)
	for i: int in dropped.size():
		for j: int in 7:
			var at := Vector3(float(dropped[i]) + 0.012 * sin(j * 2.3 + i), 0.052 + 0.0028 * (j % 3), 0.009 * cos(j * 1.9 + i))
			if at.x < to - 0.004:
				_strip(into, at, i * 7 + j)


func _stop() -> void:
	_squirt.stop()
	_squirting = false
	_tongs.hide()
	for i: int in _bottles.size():
		_bottles[i].transform = Transform3D(Basis.IDENTITY, _homes[i])
	var ready := not _busy
	_busy = false
	_plate.mesh = null
	if ready and is_inside_tree():
		fact("pier_hot_dog")
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(serve(lines.duplicate(true), onions.duplicate()))


static func serve(squirts: Array, dropped: Array) -> Held:
	var held := Held.new(&"hot_dog", "Hot dog", Vector3(0.17, 0.06, 0.07))
	var food := MeshInstance3D.new()
	food.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	held.add_child(food)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.55, 0.45, 0.1)), Vector3(0.13, -0.2, -0.36))
	var bites := 6
	var draw := func(left: int) -> void:
		var made := BowlingAssembly.new()
		_build(LENGTH * (float(left) / bites - 0.5), squirts, dropped, made)
		food.mesh = made.build()
	draw.call(bites)
	var last := "The onions were a mistake." if not dropped.is_empty() else "Plain. A person of principle." if squirts.is_empty() else ""
	held.data["gone"] = true
	PierFood.edible(held, "Eat", bites, "pier_food_munch", draw, func(player: Player) -> void:
		if not last.is_empty():
			Captions.say(player, last, 2.5))
	return held


func _stir(_player: Player) -> void:
	sound("pier_food_floss", ONIONS, -6.0, 0.6)
	var tween := create_tween()
	for i: int in 9:
		var angle := TAU * i / 8.0
		tween.tween_property(_bottles[2], "position", ONIONS + Vector3(cos(angle) * 0.06, 0.004, sin(angle) * 0.06), 0.09)
	tween.tween_property(_bottles[2], "position", _homes[2], 0.2)
	Captions.say(self, ["They have been frying for a while.", "Still not burned. Barely.", "They smell the same as they did in 1961."][randi() % 3], 2.5)
