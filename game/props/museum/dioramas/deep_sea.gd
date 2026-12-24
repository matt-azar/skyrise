extends MuseumDiorama
## Four thousand meters down. The only light is alive.

const HOME := Vector3(0.75, 1.7, -1.25)

var _noise := bumps(0.45, 31)
var _fish: Node3D
var _jaw: Node3D
var _tail: Node3D
var _lure: OmniLight3D
var _bulb: StandardMaterial3D
var _jellies: Array[Node3D] = []
var _coming := -1.0


func _init() -> void:
	title = "THE DEEP SEA"
	painting = "sea"
	loop_id = "loop_museum_deep"
	loop_db = -4.0
	act_label = "LURE"
	act_prompt = "Tap the glass"
	hours = [
		["Dark", 1.0, 0.0, 1.0, Color.WHITE], ["Searchlight", 1.5, 0.0, 9.0, Color("d8f0ff")], ["Off", 0.02, 0.0, 0.0, Color.WHITE],
	]


func _scene() -> void:
	terrain(_ground, Blocks.material("#4a4a48 r1"))
	hidden_lamp(Vector3(0, 3.1, -0.35), "#4f9ac0", 0.16, 4.5)
	hidden_lamp(Vector3(-1.4, 2.6, -0.9), "#4f8ac0", 0.1, 3.5)
	_make_whale()
	specks(160, 0.009, Color(0.55, 0.7, 0.75, 0.35), Vector3(0.01, -0.03, 0), 30.0, 26.0)
	specks(46, 0.02, Color(0.25, 0.85, 1.0, 0.9), Vector3(0.05, 0.015, 0), 180.0, 5.0)
	for spot: Vector3 in [Vector3(-1.5, 2.0, -0.7), Vector3(-0.55, 2.55, -1.3), Vector3(1.75, 2.35, -0.9), Vector3(-1.9, 1.35, -1.2)]:
		_jellies.append(_make_jelly(spot, 0.5 + 0.5 * absf(spot.z)))
	_make_fish()


func _live(_delta: float) -> void:
	for i: int in _jellies.size():
		var beat := sin(time * 1.3 + i * 1.9)
		var bell := _jellies[i]
		bell.position.y = (bell.get_meta(&"home") as Vector3).y + 0.1 * sin(time * 0.35 + i * 2.1)
		bell.scale = Vector3(1.0 + 0.1 * beat, 1.0 - 0.1 * beat, 1.0 + 0.1 * beat) * float(bell.get_meta(&"size"))
	var near := 0.0
	var pulse := 0.55 + 0.45 * sin(time * 1.7)
	if _coming >= 0.0:
		var part_done := (time - _coming) / 12.0
		if part_done >= 1.0:
			_coming = -1.0
		near = smoothstep(0.05, 0.4, part_done) * (1.0 - smoothstep(0.65, 1.0, part_done))
		pulse = 0.6 + 0.4 * sin(time * (3.0 + near * 7.0))
	var glow := (0.35 + near) * pulse if hour < 2 else near * pulse
	_lure.light_energy = glow * 2.2
	_bulb.emission_energy_multiplier = 0.4 + glow * 5.0
	_fish.position = HOME.lerp(Vector3(0.1, 1.6, -0.48), near) + Vector3(sin(time * 0.4) * 0.05, sin(time * 0.6) * 0.04, 0)
	_fish.rotation.y = lerpf(0.75, 0.4, near) + sin(time * 0.5) * 0.06
	_jaw.rotation.x = 0.28 + 0.3 * near + 0.05 * sin(time * 0.9)
	_tail.rotation.y = sin(time * 1.6) * 0.35


func _act() -> void:
	if _coming < 0.0:
		_coming = time
		sound("museum_glass_tap", Vector3(0.3, 1.2, 0), -4.0)


func _ground(x: float, z: float) -> float:
	return 0.12 + _noise.get_noise_2d(x * 1.5, z * 1.5) * 0.2


## What is left of a whale: spine, ribs, and a jawbone.
func _make_whale() -> void:
	var bone := Blocks.material("#a8a698 r0.85")
	var whale := pivot(Vector3(-0.35, 0, -0.95))
	whale.rotation.y = -0.75
	for i: int in 13:
		var spot := Vector3((i - 6) * 0.17, 0.2 - absf(i - 6) * 0.008, 0)
		part(Shapes.sphere(Vector3(0.15, 0.13, 0.13), bone, 12), spot + Vector3.UP * GROUND, whale).rotation.z = i * 0.7
		box(Vector3(0.05, 0.16, 0.025), spot + Vector3.UP * (GROUND + 0.11), "#a8a698 r0.85", whale).rotation.z = 0.35
		if i > 1 and i < 11:
			for side: float in [-1.0, 1.0]:
				if (i * 7 + int(side)) % 11 == 3: # A few have fallen.
					continue
				var tall := 0.95 - absf(i - 5) * 0.08
				var path: Array[Vector3] = []
				for step: int in 9:
					var angle := PI * 0.86 * step / 8.0
					path.append(spot + Vector3(step * 0.012 * (1 if i % 2 == 0 else -1), GROUND + (1.0 - cos(angle)) * tall * 0.45, side * (0.05 + sin(angle) * 0.4)))
				part(Shapes.tube(PackedVector3Array(path), 0.02, bone, 7), Vector3.ZERO, whale)
	for side: float in [-1.0, 1.0]:
		trunk([Vector3(0.75, 0.16, -0.7 + side * 0.17), Vector3(1.3, 0.22, -0.65 + side * 0.24), Vector3(1.8, 0.3, -0.6 + side * 0.09)], 0.045, 0.028, bone, 8)


func _make_jelly(at: Vector3, big: float) -> Node3D:
	var jelly := pivot(at)
	jelly.set_meta(&"home", at)
	jelly.set_meta(&"size", big)
	var skin := "#3a9ac8 r0.2 g0.5 a0.24"
	part(Shapes.lathe(PackedVector2Array([Vector2(0.105, -0.01), Vector2(0.13, 0.02), Vector2(0.12, 0.07), Vector2(0.075, 0.12), Vector2(0, 0.14)]), Blocks.material(skin)), Vector3.ZERO, jelly)
	part(Shapes.sphere(Vector3(0.1, 0.06, 0.1), Blocks.material("#7fd8f0 g0.9 a0.4"), 14), Vector3(0, 0.06, 0), jelly)
	for i: int in 9:
		var angle := TAU * i / 9.0
		var path: Array[Vector3] = []
		for step: int in 7:
			path.append(Vector3(cos(angle), 0, sin(angle)) * (0.115 - step * 0.006) + Vector3(sin(step * 1.1 + i) * 0.02, -step * (0.05 + (i % 3) * 0.018), cos(step * 0.9 + i) * 0.02))
		tube(path, 0.0022, "#6fc8e8 g0.7 a0.5", jelly)
	return jelly


## An anglerfish about 45 cm long, facing +Z.
func _make_fish() -> void:
	_fish = pivot(HOME)
	_fish.scale = Vector3.ONE * 1.5
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("5a4438")
	skin.roughness = 0.55
	skin.normal_enabled = true
	var pores := NoiseTexture2D.new()
	pores.width = 128
	pores.height = 128
	pores.as_normal_map = true
	pores.bump_strength = 6.0
	pores.noise = bumps(0.09, 4)
	skin.normal_texture = pores
	skin.uv1_triplanar = true
	skin.uv1_scale = Vector3.ONE * 6.0
	# Rings from the tail to the gape: distance, height, half width, half height.
	_loft(skin, [Vector4(-0.22, 0.0, 0.012, 0.02), Vector4(-0.16, 0.0, 0.03, 0.045), Vector4(-0.08, 0.005, 0.075, 0.1), Vector4(0.0, 0.01, 0.11, 0.135), Vector4(0.07, 0.025, 0.115, 0.13), Vector4(0.13, 0.05, 0.095, 0.095), Vector4(0.175, 0.07, 0.06, 0.05), Vector4(0.19, 0.075, 0.02, 0.018)], _fish)
	_jaw = pivot(Vector3(0, -0.03, 0.05), _fish)
	_loft(skin, [Vector4(-0.04, -0.03, 0.03, 0.03), Vector4(0.0, -0.035, 0.085, 0.05), Vector4(0.07, -0.02, 0.09, 0.034), Vector4(0.13, 0.0, 0.065, 0.024), Vector4(0.16, 0.01, 0.015, 0.01)], _jaw)
	part(Shapes.sphere(Vector3(0.15, 0.09, 0.14), Blocks.material("#120807 r0.4")), Vector3(0, 0.0, 0.085), _fish)
	var needle := Shapes.lathe(PackedVector2Array([Vector2(0.0042, 0), Vector2(0.003, 0.02), Vector2(0, 0.048)]), Blocks.material("#d8dcc8 r0.15 a0.85"), 6)
	for i: int in 13:
		var angle := lerpf(-1.25, 1.25, i / 12.0)
		var long := 0.75 + 0.5 * absf(sin(i * 2.4))
		var low := part(needle, Vector3(sin(angle) * 0.078, 0.008, 0.065 + cos(angle) * 0.075), _jaw)
		low.rotation.x = -0.15
		low.scale = Vector3.ONE * long
		var high := part(needle, Vector3(sin(angle) * 0.075, 0.045, 0.075 + cos(angle) * 0.09), _fish)
		high.rotation.x = PI - 0.2
		high.scale = Vector3.ONE * long * 0.8
	for side: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3.ONE * 0.026, Blocks.material("#9ab0a8 r0.1 g0.12"), 12), Vector3(side * 0.075, 0.105, 0.115), _fish)
		part(Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#050505 r0.05"), 8), Vector3(side * 0.083, 0.107, 0.125), _fish)
		var fin := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0.045), Vector2(0.1, 0), Vector2(0.075, -0.045), Vector2(0.01, -0.02)]), 0.004, Blocks.material("#3a2a24 r0.6")), Vector3(side * 0.09, -0.03, -0.05), _fish)
		fin.rotation.y = PI / 2.0 + side * -0.6
	_tail = pivot(Vector3(0, 0, -0.21), _fish)
	for i: int in 7:
		var lean := lerpf(-0.75, 0.75, i / 6.0)
		tube([Vector3.ZERO, Vector3(0, sin(lean) * 0.07, -cos(lean) * 0.07), Vector3(0, sin(lean) * 0.13, -cos(lean) * 0.12)], 0.004, "#3a2a24 r0.6", _tail)
	part(Shapes.prism(PackedVector2Array([Vector2(0, -0.01), Vector2(0.1, -0.09), Vector2(0.12, 0), Vector2(0.1, 0.09), Vector2(0, 0.01)]), 0.002, Blocks.material("#2c201c r0.6 a0.8")), Vector3.ZERO, _tail).rotation.y = PI / 2.0
	tube([Vector3(0, 0.13, 0.1), Vector3(0, 0.24, 0.13), Vector3(0, 0.29, 0.21), Vector3(0, 0.27, 0.29), Vector3(0, 0.225, 0.315)], 0.0035, "#30241e r0.5", _fish)
	_bulb = Blocks.paint("#8ff0e0 g2").duplicate() as StandardMaterial3D
	part(Shapes.sphere(Vector3(0.026, 0.034, 0.026), _bulb, 14), Vector3(0, 0.205, 0.318), _fish)
	_lure = lamp(Vector3(0, 0.2, 0.33), Color("6fe8d8"), 0.5, 1.7, _fish)
	_lure.light_cull_mask = LAYER


## A body through rings of (distance along Z, height, half width, half height).
func _loft(skin: Material, rings: Array[Vector4], parent: Node3D) -> void:
	const SIDES := 18
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Vector4 in rings:
		for side: int in SIDES:
			var angle := TAU * side / SIDES
			tool.add_vertex(Vector3(cos(angle) * ring.z, ring.y + sin(angle) * ring.w, ring.x))
	for ring: int in rings.size() - 1:
		for side: int in SIDES:
			var a := ring * SIDES + side
			var b := ring * SIDES + (side + 1) % SIDES
			for index: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				tool.add_index(index)
	tool.generate_normals()
	tool.set_material(skin)
	part(tool.commit(), Vector3.ZERO, parent)
