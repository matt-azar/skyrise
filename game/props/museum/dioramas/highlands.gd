extends MuseumDiorama
## The Hudson at dusk, before the city.

const GEESE := 9

var _noise := bumps(0.5, 3)
var _geese: Node3D
var _wings: Array[Node3D] = []
var _flying := -1.0


func _init() -> void:
	title = "HUDSON HIGHLANDS"
	painting = "hudson"
	horizon = 0.545
	loop_id = "loop_museum_evening"
	act_label = "GEESE"
	act_prompt = "Send the geese over"


func _scene() -> void:
	terrain(_ground, Blocks.material("museum_forest"))
	await FloorManager.breathe(self)
	piece("museum_rocks", "rock_moss_set_02_rock11", Vector3(-1.55, _ground(-1.55, -1.2) - 0.08, -1.25), 20, 0.62)
	piece("museum_rocks", "rock_moss_set_02_rock08", Vector3(1.0, _ground(1.0, -0.7), -0.75), 130, 0.55)
	piece("museum_rocks", "rock_moss_set_02_rock12", Vector3(0.35, _ground(0.35, -1.5) - 0.05, -1.55), 210, 0.4)
	piece("museum_rocks", "rock_moss_set_02_rock10", Vector3(2.1, _ground(2.1, -1.3) - 0.05, -1.35), 60, 0.5)
	piece("museum_stump", "tree_stump_01", Vector3(-0.75, _ground(-0.75, -0.75) + 0.03, -0.75), 40, 0.42)
	await FloorManager.breathe(self)
	piece("museum_branches", "dry_branches_medium_01_a", Vector3(0.35, _ground(0.35, -0.45) + 0.07, -0.42), 75, 0.8)
	for spot: Array in [[-1.95, -0.6, "b", 0.95], [-1.15, -1.35, "c", 0.8], [1.55, -0.5, "b", 0.85], [1.85, -0.95, "a", 1.1], [-0.2, -1.15, "d", 0.9], [-1.4, -0.4, "a", 1.0], [0.75, -1.3, "c", 0.7]]:
		piece("fern_02", "fern_02_" + spot[2], Vector3(spot[0], _ground(spot[0], spot[1]) + 0.01, spot[1]), spot[0] * 170.0, spot[3])
	var bark := Blocks.material("museum_bark")
	trunk([Vector3(-2.2, 0.05, -0.7), Vector3(-2.12, 1.5, -0.72), Vector3(-2.2, 3.2, -0.68)], 0.17, 0.13, bark)
	trunk([Vector3(-2.14, 1.75, -0.7), Vector3(-1.75, 2.05, -0.6), Vector3(-1.35, 2.75, -0.5), Vector3(-1.2, 3.2, -0.4)], 0.05, 0.02, bark, 8)
	trunk([Vector3(2.35, 0.05, -0.75), Vector3(2.2, 1.6, -0.8), Vector3(2.28, 3.2, -0.8)], 0.1, 0.07, bark)
	await FloorManager.breathe(self)
	grass(260, 0.24, "#8a8248", func(x: float, z: float) -> float:
		return _ground(x, z) if _noise.get_noise_2d(x * 3.0, z * 3.0) > -0.05 else NAN)
	hidden_lamp(Vector3(0.9, 3.1, -0.3), "#ffc488", 2.2)
	hidden_lamp(Vector3(-1.3, 3.1, -0.3), "#ffb070", 1.8)
	hidden_lamp(Vector3(0.2, 1.5, -1.8), "#ffb060", 0.7, 2.2)
	await FloorManager.breathe(self)
	_make_geese()


func _live(_delta: float) -> void:
	if _flying < 0.0:
		return
	var part := (time - _flying) / 15.0
	_geese.visible = part < 1.0
	if part >= 1.0:
		_flying = -1.0
		return
	var spot := _curve(lerpf(0.12, 0.88, part))
	_geese.position = Vector3(spot.x * 0.9, 2.25 + part * 0.35, spot.y * 0.88)
	for i: int in _wings.size():
		_wings[i].rotation.z = sin(time * 9.0 + i * 1.3) * 0.6


func _act() -> void:
	if _flying >= 0.0:
		return
	_flying = time
	_geese.show()
	sound("museum_geese", Vector3(0, 1.8, 0.1), -4.0)


func _ground(x: float, z: float) -> float:
	return 0.12 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 0.16 + 0.1 * smoothstep(-0.5, -2.2, -absf(x) * 1.1) - 0.1 * smoothstep(-1.1, -2.0, z)


func _make_geese() -> void:
	_geese = pivot(Vector3.ZERO)
	_geese.hide()
	var feathers := "#2b2a2c r1"
	for i: int in GEESE:
		var arm := ceili(i / 2.0)
		var goose := pivot(Vector3(-arm * 0.085, (arm if i % 2 == 0 else -arm) * 0.036, arm * 0.02), _geese)
		part(Shapes.sphere(Vector3(0.05, 0.011, 0.011), Blocks.material(feathers), 8), Vector3.ZERO, goose)
		part(Shapes.sphere(Vector3(0.035, 0.005, 0.005), Blocks.material(feathers), 6), Vector3(0.035, 0.002, 0), goose)
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3.ZERO, goose)
			wing.rotation.x = side * 0.9
			var sheet := part(Shapes.prism(PackedVector2Array([Vector2(-0.012, 0), Vector2(0.012, 0), Vector2(-0.012, 0.045)]), 0.002, Blocks.material(feathers)), Vector3.ZERO, wing)
			sheet.scale.y = side
			_wings.append(wing)
