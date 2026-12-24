extends Prop
## Five poker dice and a leather cup, for deciding who pays. The house rolls too.

const FACES: PackedStringArray = ["nine", "ten", "jack", "queen", "king", "ace"]
const SIZE := 0.015

var _cup: Node3D
var _dice: Array[Node3D] = []
var _busy := false
var _won := 0


func _ready() -> void:
	_cup = pivot(Vector3(-0.09, 0, -0.03))
	lathe([Vector2(0.036, 0), Vector2(0.039, 0.003), Vector2(0.043, 0.095), Vector2(0.044, 0.1), Vector2(0.041, 0.1), Vector2(0.036, 0.008), Vector2(0, 0.006)], Vector3.ZERO, "#8a4330 r0.5", _cup)
	lathe([Vector2(0, 0), Vector2(0.036, 0)], Vector3.ZERO, "#5a2a1e r0.6", _cup)
	for y: float in [0.012, 0.086]:
		lathe([Vector2(0.0385, y - 0.003), Vector2(0.0435, y), Vector2(0.0385, y + 0.003)], Vector3.ZERO, "#5a2a1e r0.6", _cup)
	BarMesh.merge(_cup)
	for i: int in 5:
		var die := pivot(_rest(i))
		BarMesh.once("lull die", die, func() -> void: _carve(die))
		die.basis = _facing(i, 0.3 * i)
		_dice.append(die)
	handle("Roll for the tab", Vector3(0.32, 0.13, 0.22), Vector3(0, 0.06, 0), func(_player: Player) -> void: roll())


func _rest(i: int) -> Vector3:
	return [Vector3(0.0, 0, 0.03), Vector3(0.045, 0, -0.012), Vector3(0.082, 0, 0.034), Vector3(0.035, 0, 0.065), Vector3(0.108, 0, -0.02)][i] + Vector3(0, SIZE / 2.0, 0)


## Pips from one to six, counting nine to ace, with opposite faces adding to seven.
func _carve(die: Node3D) -> void:
	rounded(Vector3.ONE * SIZE, 0.002, Vector3.ZERO, "#e8dcbc r0.35", die)
	var spots := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [-1, 1], [1, -1]], 5: [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], 6: [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]]}
	for face: int in spots:
		var turn := _up(face).inverse()
		for spot: Array in spots[face]:
			var pip := cylinder(0.0014, 0.0006, turn * Vector3(float(spot[0]) * 0.004, SIZE / 2.0, float(spot[1]) * 0.004), "#23202a r0.5", die)
			pip.basis = turn


## Turns a die so that `face` is on top.
func _up(face: int) -> Basis:
	match face:
		2:
			return Basis(Vector3.RIGHT, PI / 2.0)
		5:
			return Basis(Vector3.RIGHT, -PI / 2.0)
		3:
			return Basis(Vector3.BACK, PI / 2.0)
		4:
			return Basis(Vector3.BACK, -PI / 2.0)
		6:
			return Basis(Vector3.RIGHT, PI)
	return Basis.IDENTITY


func _facing(face: int, spin: float) -> Basis:
	return Basis(Vector3.UP, spin) * _up(face + 1)


func roll() -> void:
	if _busy:
		return
	_busy = true
	sound("jazz_bar_dice", Vector3(0, 0.05, 0), -4.0)
	for die: Node3D in _dice:
		die.hide()
	var home := Transform3D(Basis.IDENTITY, Vector3(-0.09, 0, -0.03))
	var tween := create_tween()
	tween.tween_method(func(time: float) -> void: _cup.position = home.origin + Vector3(sin(time * 34.0) * 0.018, 0.09 * minf(time * 6.0, 1.0), cos(time * 29.0) * 0.012), 0.0, 0.75, 0.75)
	tween.tween_property(_cup, "rotation:z", -2.1, 0.16)
	var faces: Array[int] = []
	for i: int in 5:
		faces.append(randi_range(0, 5))
	tween.tween_callback(func() -> void:
		for i: int in 5:
			_tumble(_dice[i], _rest(i), _facing(faces[i], randf_range(0.0, TAU))))
	tween.tween_interval(0.55)
	tween.tween_callback(func() -> void: Captions.say(self, _verdict(faces)))
	tween.tween_property(_cup, "transform", home, 0.35)
	tween.tween_callback(func() -> void: _busy = false)


func _tumble(die: Node3D, to: Vector3, turn: Basis) -> void:
	die.show()
	var from := Vector3(-0.03, 0.09, -0.01)
	die.create_tween().tween_method(func(part_done: float) -> void:
		die.position = from.lerp(to, part_done) + Vector3(0, absf(sin(part_done * PI * 2.5)) * 0.035 * (1.0 - part_done), 0)
		die.basis = turn * Basis(Vector3(0.6, 0.2, 0.77).normalized(), (1.0 - part_done) * 9.0), 0.0, 1.0, 0.5)


func _verdict(faces: Array[int]) -> String:
	var mine := _hand(faces)
	var theirs: Array[int] = []
	for i: int in 5:
		theirs.append(randi_range(0, 5))
	var house := _hand(theirs)
	if int(mine[0]) > int(house[0]):
		_won += 1
		return "%s. The house has %s. The house pays." % [String(mine[1]).capitalize() if String(mine[1]).length() < 5 else String(mine[1])[0].to_upper() + String(mine[1]).substr(1), house[1]]
	return "%s. The house has %s. You pay, in theory." % [String(mine[1])[0].to_upper() + String(mine[1]).substr(1), house[1]]


## A hand's worth and its name.
func _hand(faces: Array[int]) -> Array:
	var counts := [0, 0, 0, 0, 0, 0]
	for face: int in faces:
		counts[face] += 1
	var best := 0
	for face: int in 6:
		if counts[face] >= counts[best]:
			best = face
	var sorted := faces.duplicate()
	sorted.sort()
	var name_of := FACES[best]
	match int(counts[best]):
		5:
			return [800 + best, "five %ss" % name_of]
		4:
			return [700 + best, "four %ss" % name_of]
		3:
			return [600 + best, "a full house"] if 2 in counts else [400 + best, "three %ss" % name_of]
		2:
			return [300 + best, "two pair, %ss up" % name_of] if counts.count(2) == 2 else [200 + best, "a pair of %ss" % name_of]
	if sorted == [0, 1, 2, 3, 4] or sorted == [1, 2, 3, 4, 5]:
		return [500 + best, "a straight"]
	return [best, "%s high, and nothing else" % name_of]
