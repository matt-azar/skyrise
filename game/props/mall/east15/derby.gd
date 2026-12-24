extends Prop
## The Wind-Up Derby. Wind a runner, then pull the lever. More turns make it
## faster, until its spring goes. The lever winds whoever nobody wound.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const RUNNERS: Array[String] = ["Robot", "Mouse", "Teeth", "Duck", "Crab", "Snail"]
const TOP := 0.84
const LANE := 0.155
const START := -0.92
const FINISH := 0.8
const FIRST := 4 # Turns from the first wind.

var races := 0
var results: Array[int] = [] # In the order they came in.
var turns: Array[int] = [0, 0, 0, 0, 0, 0]
var mine := -1 # The one the player wound last.
var best := 0

var _toys: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _limbs: Array[Node3D] = []
var _speed: Array[float] = []
var _left: Array[float] = [] # Meters of spring.
var _racing := false
var _over := false
var _clock := 0.0
var _lever: Node3D
var _gate: Node3D
var _board: Label3D
var _tick: AudioStreamPlayer3D
var _pull: Interactable


func _ready() -> void:
	Kit.gather(self)
	remember()
	for i: int in RUNNERS.size():
		var toy := pivot(_home(i))
		_toys.append(toy)
		_build(i, toy)
		var key := pivot(Vector3(-0.055, 0.05, 0), toy)
		var kit := Kit.new()
		kit.rod(0.004, 0.03, Kit.turned(-0.012, 0, 0, Vector3(0, 0, 90)), "#e8c060")
		kit.ball(Vector3(0.006, 0.024, 0.02), Kit.at(-0.03, 0.012, 0), "#e8c060", 8)
		kit.ball(Vector3(0.006, 0.024, 0.02), Kit.at(-0.03, -0.012, 0), "#e8c060", 8)
		part(kit.mesh(0.25, 0.7), Vector3.ZERO, key).visibility_range_end = 7.0
		_keys.append(key)
		var grip := handle("Wind the " + RUNNERS[i].to_lower(), Vector3(0.14, 0.15, 0.14), _home(i) + Vector3(0, 0.07, 0), _wind.bind(i))
		grip.set_meta("runner", i)
	_gate = pivot(Vector3(START + 0.1, TOP + 0.02, 0))
	box(Vector3(0.012, 0.05, LANE * 6), Vector3(0, 0.02, 0), "#d8443c r0.4", _gate)
	_lever = Kit.lever(self, Vector3(-0.72, TOP - 0.02, 0.56), 0.2, 0.011, 0.032)
	_pull = handle("Start the race", Vector3(0.16, 0.32, 0.16), Vector3(-0.72, TOP + 0.08, 0.56), _on_lever)
	_board = words("", 0.075, Vector3(0, 1.42, -0.515), Color("ffd9a0"), "terminal")
	_board.line_spacing = 4
	_tick = loop("loop_mall_toys_clockwork", Vector3(0, 0.9, 0), -10.0)
	_show()


func capture() -> Variant:
	return {"races": races, "best": best}


func restore(state: Variant) -> void:
	races = int(state.races)
	best = int(state.best)
	_show()


func _home(i: int) -> Vector3:
	return Vector3(START, TOP, (i - 2.5) * LANE)


func _wind(player: Player, i: int) -> void:
	if _racing:
		Captions.say(self, "No winding on the course.")
		return
	if _over:
		_reset()
	if turns[i] < 0:
		Captions.say(self, "Its spring has gone. It is resting.")
		return
	mine = i
	turns[i] = FIRST if turns[i] == 0 else turns[i] + 1
	sound("mall_toys_wind", _toys[i].position, -6.0, 0.85 + turns[i] * 0.06)
	create_tween().tween_property(_keys[i], "rotation:x", _keys[i].rotation.x + PI, 0.45)
	var risk: float = [0.0, 0.12, 0.3, 0.55, 0.8][clampi(turns[i] - FIRST - 1, 0, 4)]
	if randf() < risk:
		turns[i] = -1
		sound("mall_toys_spring", _toys[i].position, -4.0)
		create_tween().tween_property(_toys[i], "rotation:x", PI / 2.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Captions.say(self, "Sproing. The %s is out of the race." % RUNNERS[i].to_lower())
	else:
		Captions.say(self, "%d turns.%s" % [turns[i], ["", " Snug.", " Tight.", " It is trembling."][clampi(turns[i] - FIRST, 0, 3)]], 2.0)
	_show()
	player.pitch += 0.0


func _on_lever(_player: Player) -> void:
	if _racing:
		return
	if _over:
		_reset()
		sound("switch", _lever.position, -8.0, 0.8)
		return
	races += 1
	results.clear()
	_speed.clear()
	_left.clear()
	for i: int in RUNNERS.size():
		if turns[i] == 0:
			turns[i] = FIRST + randi() % 2
		_speed.append(maxf(turns[i], 0) * randf_range(0.036, 0.05))
		_left.append(maxf(turns[i], 0) * randf_range(0.42, 0.6) if turns[i] > 0 else 0.0)
	_racing = true
	_clock = 0.0
	_pull.enabled = false
	_tick.play()
	sound("mall_toys_bell", _lever.position, -6.0, 1.3)
	create_tween().tween_property(_lever, "rotation:z", -0.8, 0.2)
	create_tween().tween_property(_gate, "position:y", TOP - 0.07, 0.15)
	_show()


func _process(delta: float) -> void:
	if not _racing:
		return
	_clock += delta
	var going := 0
	for i: int in _toys.size():
		if turns[i] <= 0 or i in results or _left[i] <= 0.0:
			continue
		going += 1
		var toy := _toys[i]
		# Each has its own idea of steady progress.
		var pace := _speed[i] * (1.0 + 0.45 * sin(_clock * (1.1 + i * 0.37) + i * 2.0)) * clampf(_left[i] * 5.0, 0.15, 1.0)
		toy.position.x += pace * delta
		_left[i] -= pace * delta
		var beat := _clock * (9.0 + i)
		toy.position.y = TOP + absf(sin(beat)) * (0.012 if i in [2, 3] else 0.004)
		toy.rotation.y = sin(beat * 0.5) * 0.09
		toy.rotation.z = sin(beat) * 0.05
		_keys[i].rotation.x -= delta * 5.0
		if _limbs[i] != null:
			_limbs[i].rotation.z = absf(sin(beat)) * 0.5
		if toy.position.x >= FINISH:
			results.append(i)
			sound("mall_toys_bell" if results.size() == 1 else "mall_toys_tap", toy.position, -6.0)
			if results.size() == 1:
				_first_home(i)
			_show()
	if going == 0 or _clock > 40.0:
		_racing = false
		_over = true
		_tick.stop()
		_pull.enabled = true
		_pull.prompt = "Bring them back"
		if results.is_empty():
			Captions.say(self, "Nobody finished. It happens to the best tables.")
		_show()


func _first_home(i: int) -> void:
	if i == mine:
		best += 1
		sound("mall_toys_prize", Vector3(0, 1.2, 0), -6.0)
		Captions.say(self, "The %s wins, and you wound it. %s" % [RUNNERS[i].to_lower(), "The crowd is a poster, but it goes wild." if best == 1 else "That's %d for the stable." % best], 5.0)
		Facts.put("mall_toys.derby_wins", best)
	else:
		Captions.say(self, "The %s, by a nose it doesn't have." % RUNNERS[i].to_lower())


func _reset() -> void:
	_over = false
	mine = -1
	results.clear()
	for i: int in _toys.size():
		turns[i] = 0
		_toys[i].rotation = Vector3.ZERO
		create_tween().tween_property(_toys[i], "position", _home(i), 0.7).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_lever, "rotation:z", 0.0, 0.3)
	create_tween().tween_property(_gate, "position:y", TOP + 0.02, 0.3)
	_pull.prompt = "Start the race"
	_show()


func _show() -> void:
	var lines := PackedStringArray()
	if results.is_empty():
		lines.append("RACE %d" % (races + (0 if _racing else 1)))
		lines.append("THEY'RE OFF" if _racing else "WIND A RUNNER. PULL THE LEVER.")
		lines.append("YOURS: %s, %d TURNS" % [RUNNERS[mine].to_upper(), turns[mine]] if mine >= 0 and turns[mine] > 0 else "YOUR WINS: %d" % best)
	else:
		for place: int in mini(results.size(), 3):
			lines.append("%d  %s%s" % [place + 1, RUNNERS[results[place]].to_upper(), "  <" if results[place] == mine else ""])
	_board.text = "\n".join(lines)


func _build(i: int, toy: Node3D) -> void:
	var kit := Kit.new()
	var limb: Node3D = null
	match i:
		0:
			kit.box(Vector3(0.05, 0.05, 0.055), Kit.at(0, 0.05, 0), "#a8b0c0")
			kit.box(Vector3(0.04, 0.034, 0.042), Kit.at(0, 0.096, 0), "#c8d0dc")
			kit.box(Vector3(0.004, 0.012, 0.03), Kit.at(0.021, 0.1, 0), "#d8443c")
			kit.rod(0.002, 0.024, Kit.at(0, 0.124, 0), "#f0b040")
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.034, 0.026, 0.018), Kit.at(0.005, 0.013, side * 0.016), "#4a5468")
				kit.box(Vector3(0.05, 0.014, 0.012), Kit.at(0.02, 0.06, side * 0.035), "#d8443c")
		1:
			kit.ball(Vector3(0.1, 0.055, 0.055), Kit.at(0, 0.03, 0), "#9a94a8")
			kit.ball(Vector3(0.014, 0.012, 0.012), Kit.at(0.051, 0.03, 0), "#e88cac", 8)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(0.01, 0.03, 0.028), Kit.at(0.018, 0.058, side * 0.018), "#e88cac", 10)
				kit.ball(Vector3.ONE * 0.008, Kit.at(0.04, 0.04, side * 0.012), "#141218", 6)
			kit.tube([Vector3(-0.045, 0.02, 0), Vector3(-0.07, 0.014, 0.012), Vector3(-0.09, 0.02, -0.01)], 0.003, Transform3D.IDENTITY, "#e88cac")
		2:
			kit.soft(Vector3(0.08, 0.02, 0.07), 0.008, Kit.at(0, 0.02, 0), "#d8443c")
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.036, 0.012, 0.026), Kit.at(0.01, 0.006, side * 0.02), "#58e0d8")
			limb = pivot(Vector3(-0.035, 0.03, 0), toy)
			var upper := Kit.new()
			upper.soft(Vector3(0.08, 0.02, 0.07), 0.008, Kit.at(0.036, 0.024, 0), "#d8443c")
			for n: int in 6:
				kit.box(Vector3(0.012, 0.016, 0.009), Kit.at(0.034, 0.036, (n - 2.5) * 0.0105), "#fffaf0")
				upper.box(Vector3(0.012, 0.016, 0.009), Kit.at(0.07, 0.01, (n - 2.5) * 0.0105), "#fffaf0")
			part(upper.mesh(0.3), Vector3.ZERO, limb)
		3:
			kit.ball(Vector3(0.09, 0.06, 0.06), Kit.at(0, 0.042, 0), "#f0b040")
			kit.ball(Vector3(0.046, 0.044, 0.042), Kit.at(0.028, 0.088, 0), "#f0b040")
			kit.prism([Vector2(0, -0.006), Vector2(0.026, 0), Vector2(0, 0.006)], 0.022, Kit.at(0.046, 0.084, 0), "#e07830")
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3.ONE * 0.007, Kit.at(0.044, 0.096, side * 0.012), "#141218", 6)
				kit.box(Vector3(0.036, 0.008, 0.02), Kit.at(0.01, 0.006, side * 0.016), "#e07830")
		4:
			kit.ball(Vector3(0.07, 0.036, 0.09), Kit.at(0, 0.03, 0), "#e0603c")
			for side: float in [-1.0, 1.0]:
				kit.rod(0.002, 0.02, Kit.at(0.024, 0.052, side * 0.012), "#e0603c")
				kit.ball(Vector3.ONE * 0.01, Kit.at(0.024, 0.064, side * 0.012), "#fffaf0", 8)
				kit.ball(Vector3(0.036, 0.02, 0.022), Kit.at(0.05, 0.03, side * 0.044), "#f08050", 10)
				for n: int in 3:
					kit.rod(0.003, 0.04, Kit.turned(-0.022 + n * 0.02, 0.016, side * 0.046, Vector3(side * -50, 0, 0)), "#c84c30", -1.0, 6)
		_:
			kit.ball(Vector3(0.12, 0.022, 0.04), Kit.at(0.006, 0.011, 0), "#a8c060")
			kit.rod(0.034, 0.03, Kit.turned(-0.01, 0.046, 0, Vector3(90, 0, 0)), "#d86c9c")
			kit.rod(0.022, 0.034, Kit.turned(-0.01, 0.048, 0, Vector3(90, 0, 0)), "#f4b4cc")
			kit.rod(0.01, 0.038, Kit.turned(-0.01, 0.05, 0, Vector3(90, 0, 0)), "#d86c9c")
			kit.ball(Vector3(0.026, 0.036, 0.026), Kit.at(0.056, 0.026, 0), "#a8c060", 10)
			for side: float in [-1.0, 1.0]:
				kit.rod(0.002, 0.024, Kit.turned(0.06, 0.052, side * 0.008, Vector3(side * 12, 0, -10)), "#a8c060")
				kit.ball(Vector3.ONE * 0.007, Kit.at(0.062, 0.065, side * 0.011), "#141218", 6)
	part(kit.mesh(0.35), Vector3.ZERO, toy).visibility_range_end = 0.0
	_limbs.append(limb)
