class_name RomeCampDice
extends Prop
## Three dice against Varro's three, for beans, on the head of a drum. Varro is asleep in
## the general's tent. His dice throw themselves.

const TOP := 0.538
const STAKES := 5
const HINT := "[Space]  Hold to shake, let go to throw      [Esc]  Leave the game"
const SIZE := 0.034

var mine := 0
var his := 0
var wins := 0
var throws := 0
var last: Array[int] = []

var _station: PropStation
var _dice: Array[Node3D] = [] # The player's three, then his.
var _beans: Array[MeshInstance3D] = []
var _cup: Node3D
var _shaking: AudioStreamPlayer3D
var _busy := false
var _shook := 0.0
var _run := 0


func _ready() -> void:
	_beans.assign(range(STAKES * 2).map(func(i: int) -> MeshInstance3D:
		var bean := ball(0.01, Vector3((i % STAKES - 2) * 0.03, TOP + 0.006, 0.255 if i < STAKES else -0.255), "#c9b07a r0.6")
		bean.scale = Vector3(1.5, 0.8, 1)
		return bean))
	for i: int in 6:
		_dice.append(_die("#ddd0b0 r0.4" if i < 3 else "#5a1416 r0.4", "#1a120c r0.8" if i < 3 else "#e0d2ac r0.6"))
		_dice[i].transform = Transform3D(_face_up(1 + i % 6, 0.4 * i), _spot(i, 0.0))
	_cup = pivot(Vector3(0.27, TOP, 0.1))
	lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.044, 0.1), Vector2(0.041, 0.1), Vector2(0.034, 0.008), Vector2(0, 0.008)], Vector3.ZERO, "#4a2f1e r0.6", _cup)
	_shaking = loop("loop_rome_camp_dice", Vector3(0, TOP, 0.2), -4.0)
	_station = station("Play dice for beans", HINT, Vector3(0.66, 0.24, 0.66), Vector3(0, 0.63, 0), Vector3(0, 1.2, 0.46), Vector3(0, TOP, -0.02))
	_station.began.connect(func() -> void: _run += 1)
	_station.finished.connect(func() -> void:
		_run += 1
		_busy = false
		_shook = 0.0
		_shaking.stop()
		_cup.transform = Transform3D(Basis.IDENTITY, Vector3(0.27, TOP, 0.1)))
	remember()
	_count()


func _die(ivory: String, ink: String) -> Node3D:
	var half := SIZE / 2.0
	var parts: Array = [[Blocks.rounded_mesh(Vector3.ONE * SIZE, 0.004, ivory), Transform3D.IDENTITY]]
	var pip := Shapes.lathe(PackedVector2Array([Vector2(0.0036, 0), Vector2(0, 0.0006)]), Blocks.material(ink), 8)
	var corner := [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, 0), Vector2(1, 0)]
	for value: int in range(1, 7):
		var turned := _face_up(value, 0.0).inverse() # Where that face looks when 1 is up.
		var dots: Array[Vector2] = []
		if value % 2 == 1:
			dots.append(Vector2.ZERO)
		for i: int in value / 2 * 2:
			dots.append(corner[i] * 0.0095)
		for dot: Vector2 in dots:
			parts.append([pip, Transform3D(turned, turned * Vector3(dot.x, half + 0.0001, dot.y))])
	var made := pivot(Vector3.ZERO)
	part(RomeCampKit.merge(parts), Vector3.ZERO, made)
	return made


## How a die lies when it shows this number.
func _face_up(value: int, yaw: float) -> Basis:
	var turns: Array[Vector3] = [Vector3.ZERO, Vector3(-PI / 2.0, 0, 0), Vector3(0, 0, PI / 2.0), Vector3(0, 0, -PI / 2.0), Vector3(PI / 2.0, 0, 0), Vector3(PI, 0, 0)]
	return Basis(Vector3.UP, yaw) * Basis.from_euler(turns[value - 1])


func _spot(i: int, wild: float) -> Vector3:
	return Vector3((i % 3 - 1) * 0.075 + randf_range(-1, 1) * 0.018 * wild, TOP + SIZE / 2.0, (0.085 if i < 3 else -0.105) + randf_range(-1, 1) * 0.03 * wild)


func _process(delta: float) -> void:
	if not _station.in_use() or _busy:
		return
	if _station.is_held():
		_shook += delta
		if not _shaking.playing:
			_shaking.play()
			for i: int in 3:
				_dice[i].visible = false
		_cup.position = Vector3(0.05 + sin(_shook * 31.0) * 0.02, TOP + 0.16 + sin(_shook * 43.0) * 0.015, 0.2)
		_cup.rotation = Vector3(0.3 * sin(_shook * 37.0), 0, 0.3 * sin(_shook * 29.0))
	elif _shook > 0.0:
		_shook = 0.0
		_shaking.stop()
		_throw()


func _throw() -> void:
	var run := _run
	_busy = true
	throws += 1
	last.clear()
	var tip := create_tween()
	tip.tween_property(_cup, ^"transform", Transform3D(Basis(Vector3.RIGHT, -1.9), Vector3(0.02, TOP + 0.12, 0.2)), 0.14)
	tip.tween_interval(0.2)
	tip.tween_property(_cup, ^"transform", Transform3D(Basis.IDENTITY, Vector3(0.27, TOP, 0.1)), 0.4)
	_roll(0)
	await get_tree().create_timer(1.5, false).timeout
	if run != _run:
		return
	# Nobody touches the others.
	_roll(3)
	await get_tree().create_timer(1.3, false).timeout
	if run != _run:
		return
	_judge()
	_busy = false


func _roll(first: int) -> void:
	sound("rome_camp_dice", Vector3(0, TOP, 0), -2.0, randf_range(0.95, 1.08))
	for i: int in range(first, first + 3):
		var value := randi_range(1, 6)
		last.append(value)
		var die := _dice[i]
		die.visible = true
		var from := Vector3(0.03 * (i % 3 - 1), TOP + 0.14, 0.18) if first == 0 else die.position
		var to := _spot(i, 1.0)
		var lands := _face_up(value, randf_range(-0.7, 0.7))
		var spin := Vector3(randf_range(-9, 9), randf_range(-3, 3), randf_range(-9, 9))
		create_tween().tween_method(func(t: float) -> void:
			var hop := absf(cos(t * PI * 2.5)) * (1.0 - t) * (0.1 if first == 0 else 0.13)
			die.position = from.lerp(to, ease(t, 0.5)) * Vector3(1, 0, 1) + Vector3(0, TOP + SIZE / 2.0 + hop, 0)
			die.basis = lands * Basis.from_euler(spin * (1.0 - t) * (1.0 - t)), 0.0, 1.0, 0.95 + 0.07 * (i % 3))


func _judge() -> void:
	var ours := last.slice(0, 3)
	var theirs := last.slice(3, 6)
	var us: int = ours.reduce(func(sum: int, value: int) -> int: return sum + value, 0)
	var them: int = theirs.reduce(func(sum: int, value: int) -> int: return sum + value, 0)
	var line := "%d to Varro's %d." % [us, them]
	if ours.min() == 6: # The best throw there is.
		us = 100
		line = "Three sixes: a Venus. Caesar threw fewer."
	elif ours.max() == 1:
		us = 0
		line = "Three ones: the Dog. It comes to everybody."
	if us > them:
		mine += 1
		line += " A bean to you."
	elif them > us:
		his += 1
		line += " A bean to nobody you can see."
	else:
		line += " Nobody's bean."
	sound("rome_camp_coin", Vector3(0, TOP, 0), -16.0, 0.7)
	if mine >= STAKES or his >= STAKES:
		if mine >= STAKES:
			wins += 1
			line = "Five beans. You have cleaned out a sleeping man."
		else:
			line = "Five beans to Varro. He will be pleased, if he wakes."
		mine = 0
		his = 0
	Captions.say(self, line)
	_count()
	_station.say_hint(HINT)


func _count() -> void:
	for i: int in _beans.size():
		_beans[i].visible = i % STAKES < (mine if i < STAKES else his)


func capture() -> Dictionary:
	return {"mine": mine, "his": his, "wins": wins}


func restore(state: Dictionary) -> void:
	mine = int(state.get("mine", 0))
	his = int(state.get("his", 0))
	wins = int(state.get("wins", 0))
	_count()
