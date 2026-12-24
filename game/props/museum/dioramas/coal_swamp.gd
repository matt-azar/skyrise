extends MuseumDiorama
## A forest that became coal, and a dragonfly the size of a gull.

const PERCH := Vector3(0.5, 1.5, -0.6)

var _noise := bumps(0.45, 21)
var _insect: Node3D
var _wings: Array[Node3D] = []
var _flying := -1.0
var _water: StandardMaterial3D


func _init() -> void:
	title = "THE COAL FOREST"
	painting = "swamp"
	horizon = 0.63
	loop_id = "loop_museum_swamp"
	act_label = "FLIGHT"
	act_prompt = "Wake the dragonfly"
	hours[0] = ["Noon", 1.0, 0.0, 1.0, Color.WHITE]


func _scene() -> void:
	terrain(_ground, Blocks.material("museum_mud"))
	_water = StandardMaterial3D.new()
	_water.albedo_color = Color(0.05, 0.07, 0.035, 0.86)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.roughness = 0.06
	_water.metallic_specular = 0.7
	_water.emission_enabled = true
	_water.emission = Color(0.09, 0.1, 0.045)
	var ripples := NoiseTexture2D.new()
	ripples.width = 256
	ripples.height = 256
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 3.0
	ripples.noise = bumps(0.012, 2)
	_water.normal_enabled = true
	_water.normal_texture = ripples
	_water.normal_scale = 0.5
	_water.uv1_scale = Vector3(3, 1.6, 1)
	var pool := PlaneMesh.new()
	pool.size = Vector2(wide - 0.05, deep - 0.08)
	pool.material = _water
	part(pool, Vector3(0, GROUND + 0.1, -deep / 2.0))
	var scales := ShaderMaterial.new()
	scales.shader = load("res://game/props/museum/dioramas/scale_bark.gdshader")
	for tree: Array in [[-1.5, -0.95, 0.24], [1.7, -1.05, 0.19], [-0.05, -1.3, 0.13], [-0.8, -1.4, 0.1], [2.2, -0.6, 0.12]]:
		var column := part(Shapes.lathe(PackedVector2Array([Vector2(tree[2] * 1.9, 0), Vector2(tree[2] * 1.35, 0.12), Vector2(tree[2] * 1.08, 0.4), Vector2(tree[2], 0.9), Vector2(tree[2] * 0.88, 3.25)]), scales, 20), Vector3(tree[0], GROUND + 0.02, tree[1]))
		for i: int in 3 if tree[1] < -0.8 else 0: # The crown, which also hides where the tree stops.
			piece("fern_02", "fern_02_b", Vector3(float(tree[0]) + 0.1 * sin(i * 2.1), 2.62 + i * 0.08, float(tree[1]) + 0.12 * cos(i * 2.1) + 0.05), i * 125.0, 1.3, Vector2(170, 12 * i))
		column.rotation_degrees = Vector3(0, tree[0] * 80.0, tree[0] * -1.2)
	# A fallen trunk, for the dragonfly to sit over.
	trunk([Vector3(-0.7, 0.1, -0.35), Vector3(0.5, 0.42, -0.6), Vector3(1.5, 0.85, -0.95)], 0.13, 0.08, Blocks.material("museum_bark"))
	trunk([Vector3(0.62, 0.45, -0.62), Vector3(0.6, 0.85, -0.6), Vector3(0.55, 1.14, -0.62)], 0.025, 0.012, Blocks.material("museum_bark"), 7)
	for spot: Array in [[-1.9, -0.95, "b", 1.5], [-1.0, -0.85, "c", 1.4], [1.35, -0.75, "b", 1.25], [2.1, -1.0, "c", 1.7], [-0.4, -1.35, "a", 1.8], [0.95, -1.5, "b", 1.4], [-1.55, -0.5, "d", 1.2]]:
		piece("fern_02", "fern_02_" + spot[2], Vector3(spot[0], maxf(_ground(spot[0], spot[1]), 0.06), spot[1]), spot[0] * 200.0, spot[3])
	hidden_lamp(Vector3(-0.8, 3.1, -0.3), "#e8f0a8", 1.7)
	hidden_lamp(Vector3(1.3, 3.1, -0.4), "#d8e8a0", 1.5)
	hidden_lamp(Vector3(0.3, 1.9, -1.7), "#e8e0a0", 0.8, 2.4)
	_make_insect()


func _live(_delta: float) -> void:
	_water.uv1_offset = Vector3(time * 0.004, sin(time * 0.1) * 0.02, 0)
	var beat := 0.05 * sin(time * 1.1)
	if _flying >= 0.0:
		var part_done := (time - _flying) / 9.0
		if part_done >= 1.0:
			_flying = -1.0
			_insect.position = PERCH
			_insect.rotation = Vector3(0.6, 0.5, 0.12)
		else:
			beat = sin(time * 46.0) * 0.6
			# Out over the water, along the glass and home, darting between stops.
			var stops: Array[Vector3] = [PERCH, PERCH + Vector3(-0.3, 0.45, 0.15), Vector3(-1.2, 1.9, -0.45), Vector3(-0.2, 1.62, -0.25), Vector3(1.5, 2.1, -0.6), PERCH + Vector3(0, 0.25, 0), PERCH]
			var spot := part_done * (stops.size() - 1)
			var leg := int(spot)
			var glide := smoothstep(0.25, 0.75, spot - leg)
			var way := stops[leg + 1] - stops[leg]
			_insect.position = stops[leg].lerp(stops[leg + 1], glide) + Vector3(sin(time * 5.0), cos(time * 6.3), sin(time * 4.1)) * 0.012
			_insect.rotation = Vector3(0.35, lerp_angle(_insect.rotation.y, atan2(way.x, way.z) if Vector2(way.x, way.z).length() > 0.1 else 0.5, 0.06), 0)
	for i: int in _wings.size():
		_wings[i].rotation.z = (beat if i < 2 else -beat * 0.8) * (1.0 if i % 2 == 0 else -1.0)


func _act() -> void:
	if _flying < 0.0:
		_flying = time
		sound("museum_wings", PERCH, -8.0)


func _ground(x: float, z: float) -> float:
	return 0.05 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 0.3 + 0.12 * smoothstep(1.1, 2.3, absf(x))


## Meganeura, about 65 cm across, facing +Z.
func _make_insect() -> void:
	_insect = pivot(PERCH)
	_insect.rotation = Vector3(0.6, 0.5, 0.12)
	_insect.scale = Vector3.ONE * 1.15
	var shell := "#5a4a20 r0.35"
	var dark := "#2a2412 r0.3"
	part(Shapes.sphere(Vector3(0.05, 0.055, 0.085), Blocks.material(shell)), Vector3.ZERO, _insect)
	part(Shapes.sphere(Vector3(0.036, 0.034, 0.03), Blocks.material(shell)), Vector3(0, -0.002, 0.052), _insect)
	for side: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3(0.03, 0.032, 0.03), Blocks.material("#3c5a48 r0.12")), Vector3(side * 0.016, 0.006, 0.06), _insect)
	for i: int in 9:
		var ring := part(Shapes.sphere(Vector3(0.026 - i * 0.0012, 0.026 - i * 0.0012, 0.045), Blocks.material(shell if i % 2 == 0 else dark), 12), Vector3(0, -0.002 - i * i * 0.0006, -0.055 - i * 0.034), _insect)
		ring.rotation.x = i * 0.03
	for i: int in 6:
		var side := 1.0 if i % 2 == 0 else -1.0
		var root := Vector3(side * 0.014, -0.02, 0.03 - (i / 2) * 0.018)
		tube([root, root + Vector3(side * 0.035, -0.01, 0.02), root + Vector3(side * 0.03, -0.06, 0.03)], 0.0022, dark, _insect)
	var sheet := StandardMaterial3D.new()
	sheet.albedo_texture = load(FOLDER + "wing.png")
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.roughness = 0.2
	for i: int in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var root := pivot(Vector3(side * 0.012, 0.024, 0.018 if i < 2 else -0.018), _insect)
		root.rotation.y = side * (0.12 if i < 2 else -0.14)
		_wings.append(root)
		var wing := QuadMesh.new()
		wing.size = Vector2(0.32, 0.085 if i < 2 else 0.1)
		wing.material = sheet
		var made := part(wing, Vector3(side * 0.16, 0, -0.012), root)
		made.rotation.x = -PI / 2.0
		made.scale.x = side
