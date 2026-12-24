extends MuseumDiorama
## The Pine Barrens at night. With the lamp off, something is looking back.

const PAIRS := 7

var _noise := bumps(0.5, 41)
var _eyes: Array[Node3D] = []
var _until: Array[float] = []
var _open: Array[bool] = []
var _random := RandomNumberGenerator.new()


func _init() -> void:
	title = "THE PINE BARRENS"
	painting = "pines"
	horizon = 0.64
	loop_id = "loop_museum_night"
	act_label = "TWIG"
	act_prompt = "Snap the twig"
	hours = [["Moonlight", 1.0, 0.0, 1.0, Color.WHITE], ["Off", 0.05, 0.6, 0.0, Color.WHITE]]


func _scene() -> void:
	_random.randomize()
	terrain(_ground, Blocks.material("museum_forest"))
	await FloorManager.breathe(self)
	var bark := Blocks.material("museum_bark")
	for tree: Array in [[-1.5, -0.65, 0.13], [-0.6, -1.0, 0.085], [0.95, -0.85, 0.12], [1.6, -0.5, 0.085], [0.2, -1.1, 0.055]]:
		var lean: float = sin(float(tree[0]) * 5.0) * 0.12
		trunk([Vector3(tree[0], _ground(tree[0], tree[1]) - 0.05, tree[1]), Vector3(tree[0] + lean, 1.6, tree[1]), Vector3(tree[0] + lean * 1.4, 3.2, tree[1])], tree[2], float(tree[2]) * 0.75, bark)
		trunk([Vector3(tree[0] + lean, 1.7, tree[1]), Vector3(tree[0] + lean + 0.25, 1.85, tree[1] + 0.12), Vector3(tree[0] + lean + 0.42, 1.8, tree[1] + 0.2)], 0.018, 0.006, bark, 6)
		await FloorManager.breathe(self)
	for spot: Array in [[-1.0, -0.45, "a"], [-0.8, -0.6, "b"], [0.45, -0.5, "c"], [0.6, -0.7, "a"], [1.3, -0.9, "b"], [-0.1, -1.1, "d"], [-1.3, -1.15, "a"], [0.1, -0.8, "b"]]:
		piece("shrub_03", "shrub_03_" + spot[2], Vector3(spot[0], _ground(spot[0], spot[1]), spot[1]), spot[0] * 140.0, 1.15)
	piece("museum_branches", "dry_branches_medium_01_a", Vector3(-0.2, _ground(-0.2, -0.35) + 0.06, -0.33), 80, 0.75)
	piece("museum_branches", "dry_branches_medium_01_b", Vector3(1.1, _ground(1.1, -0.35) + 0.03, -0.35), 20, 0.7)
	await FloorManager.breathe(self)
	grass(150, 0.2, "#66683e", func(x: float, z: float) -> float:
		return _ground(x, z) if _noise.get_noise_2d(x * 4.0, z * 4.0) > 0.05 else NAN)
	hidden_lamp(Vector3(0.8, 3.1, -0.35), "#a8c4f0", 0.95)
	hidden_lamp(Vector3(-0.9, 3.1, -0.35), "#90b0e8", 0.7)
	await FloorManager.breathe(self)
	for i: int in PAIRS:
		var pair := pivot(Vector3.ZERO)
		var gap: float = [0.03, 0.045, 0.026, 0.036, 0.06, 0.03, 0.05][i]
		var color: String = ["#e8d060 g2.4", "#a8e890 g2", "#f0b050 g2.2"][i % 3]
		for side: float in [-1.0, 1.0]:
			part(Shapes.sphere(Vector3(gap * 0.55, gap * 0.55, 0.006), Blocks.material(color), 12), Vector3(side * gap, 0, 0), pair)
		pair.hide()
		_eyes.append(pair)
		_until.append(0.0)
		_open.append(false)


func _live(_delta: float) -> void:
	for i: int in PAIRS:
		if hour == 0:
			_eyes[i].hide()
			_until[i] = maxf(_until[i], time + 1.0 + i * 0.7)
			_open[i] = false
			continue
		if time > _until[i]:
			_open[i] = not _open[i]
			if _open[i]:
				_move(i)
			_until[i] = time + (_random.randf_range(4.0, 11.0) if _open[i] else _random.randf_range(1.0, 5.0))
		_eyes[i].visible = _open[i]
		var blink := fmod(time + i * 1.7, 3.1 + i * 0.4)
		_eyes[i].scale.y = 0.08 if blink < 0.13 else 1.0


func _act() -> void:
	sound("museum_twig", Vector3(0, 0.8, -0.3), -2.0)
	# Every eye shuts. Then they are nearer.
	for i: int in PAIRS:
		_open[i] = false
		_until[i] = time + 1.6 + i * 0.35


func eyes_open() -> int:
	return _open.count(true)


func _move(i: int) -> void:
	var x := _random.randf_range(-0.42, 0.42) * wide
	var z := _random.randf_range(-1.35, -0.5)
	_eyes[i].position = Vector3(x, GROUND + _ground(x, z) + _random.randf_range(0.2, 1.7 if i == 4 else 0.85), z)
	_eyes[i].rotation = Vector3(0, _random.randf_range(-0.25, 0.25), _random.randf_range(-0.12, 0.12))


func _ground(x: float, z: float) -> float:
	return 0.12 + _noise.get_noise_2d(x * 1.7, z * 1.7) * 0.2
