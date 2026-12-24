extends MuseumDiorama
## The ice age. A trail of prints goes off after the herd in the painting.

var _noise := bumps(0.4, 8)
var _snow: GPUParticles3D
var _prints: Array[Vector2] = []


func _init() -> void:
	title = "THE MAMMOTH STEPPE"
	painting = "steppe"
	horizon = 0.53
	loop_id = "loop_museum_wind"
	act_label = "SNOW"
	act_prompt = "Start or stop the snow"
	hours[0] = ["Morning", 1.0, 0.0, 1.0, Color.WHITE]


func _scene() -> void:
	for i: int in 7:
		var side := 0.17 if i % 2 == 0 else -0.17
		_prints.append(Vector2(0.95 - i * 0.33 + side * 0.4, -0.3 - i * 0.23 + side))
	terrain(_ground, Blocks.material("museum_snow"), 0.045)
	await FloorManager.breathe(self)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture = soft_dot()
	shade.albedo_color = Color(0.2, 0.27, 0.4, 0.55)
	var hollow := PlaneMesh.new()
	hollow.size = Vector2.ONE * 0.31
	hollow.material = shade
	for at: Vector2 in _prints:
		part(hollow, Vector3(at.x, GROUND + _ground(at.x, at.y) + 0.02, at.y))
		await FloorManager.breathe(self)
	piece("museum_rocks", "rock_moss_set_02_rock09", Vector3(1.75, _ground(1.75, -1.1) - 0.1, -1.15), 15, 0.55)
	piece("museum_rocks", "rock_moss_set_02_rock08", Vector3(-1.9, _ground(-1.9, -0.7) - 0.08, -0.7), 100, 0.4)
	piece("museum_branches", "dry_branches_medium_01_a", Vector3(-1.1, _ground(-1.1, -0.45) + 0.02, -0.45), 30, 0.6)
	await FloorManager.breathe(self)
	grass(150, 0.34, "#b39a62", func(x: float, z: float) -> float:
		return _ground(x, z) if _noise.get_noise_2d(x * 4.0 + 9.0, z * 4.0) > 0.16 and not _near_print(x, z) else NAN)
	await FloorManager.breathe(self)
	grass(60, 0.22, "#8a7448", func(x: float, z: float) -> float:
		return _ground(x, z) if absf(x) > 1.3 and not _near_print(x, z) else NAN, 9)
	hidden_lamp(Vector3(-1.0, 3.1, -0.3), "#eef2f8", 3.2)
	hidden_lamp(Vector3(1.2, 3.1, -0.3), "#eef0f4", 2.8)
	await FloorManager.breathe(self)
	_snow = specks(420, 0.017, Color(1, 1, 1, 0.85), Vector3(-0.12, -0.34, 0.02), 12.0, 7.0)


func _act() -> void:
	_snow.emitting = not _snow.emitting


func _hour_changed() -> void:
	_snow.visible = hour < 2
	((_snow.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.85) if hour == 0 else Color(0.35, 0.45, 0.7, 0.6)


func _near_print(x: float, z: float) -> bool:
	return _prints.any(func(at: Vector2) -> bool: return at.distance_to(Vector2(x, z)) < 0.25)


func _ground(x: float, z: float) -> float:
	var rise := 0.14 + _noise.get_noise_2d(x * 1.5, z * 2.5) * 0.18 + 0.12 * smoothstep(1.2, 2.3, absf(x)) - 0.16 * smoothstep(-1.3, -2.05, z)
	for at: Vector2 in _prints:
		var away := at.distance_to(Vector2(x, z))
		rise += -0.085 * (1.0 - smoothstep(0.1, 0.16, away)) + 0.025 * exp(-pow((away - 0.19) / 0.04, 2.0))
	return rise
