extends "res://game/props/greenhouse/cabinet.gd"
## The seed vault: thirty-six small cold doors. Some are kept for plants that
## nobody has found yet.

const HINGE := 0.121
## Name and what is written on the vial. No second word means an empty one.
const SEEDS: Array[Array] = [
	["Moonwort", "Sow at dusk."], ["Blue hour bean", "Sow in pairs."], ["Office fern", "Grows in shade."],
	["Not yet found", ""], ["Bridge lily", "Two halves. Plant both."], ["Subway grass", "Collected on 58th Street."],
	["Rooftop pear", "One seed."], ["Doorman's holly", "From the front garden."], ["Patience", "Slow to sprout."],
	["Second patience", "From the same plant."], ["Not yet found", ""], ["Steam poppy", "Needs warm soil."],
	["Penthouse squash", "Collected on 80."], ["Not yet found", ""], ["Sleepwalker vine", "Needs a trellis."],
	["Umbrella palm", "Three seeds."], ["Lost glove", "A foxglove. White."], ["Cold bell", "Needs frost before sowing."],
	["Late tomato", "Fruits in October."], ["Radiator rose", "Keep above 60 degrees."], ["Not yet found", ""],
	["Overnight oak", "Soak for one night."], ["Paper lily", "Store dry."], ["Borrowed sage", "On loan until spring."],
	["Elevator bloom", "Climbs to 10 feet."], ["Hush", "A dwarf grass."], ["Third-floor mint", "Keep it in a pot."],
	["Not yet found", ""], ["Window clover", "Needs full light."], ["Verdigris", "A moss, for roofs."],
	["English ivy", "The vial is empty."], ["Last apple", "From the old tree, 1931."], ["First apple", "From the new tree, 1933."],
	["Not yet named", "Sent from Lima, 1926."], ["Sweet pea", "Twelve seeds."], ["Not yet found", ""],
]

var _mist: GPUParticles3D
var _labels: Array[Label3D] = []


func _ready() -> void:
	columns = 6
	rows = 6
	first = Vector3(-0.8 + 0.8 / 6.0, 0.145 + 0.94 / 6.0, 0.2)
	step = Vector2(1.6 / 6.0, 1.88 / 6.0)
	front_size = Vector2(0.25, 0.3)
	_set_up(_front())
	for i: int in SEEDS.size():
		var found := not String(SEEDS[i][0]).begins_with("Not yet")
		var label := words(SEEDS[i][0], 0.017, middle_of(i) + Vector3(0, -0.105, 0.014), Color("1f3d30") if found else Color("8a8878"), "typed")
		label.shaded = true
		label.visibility_range_end = 7.0
		_labels.append(label)
	words("SEED VAULT", 0.062, Vector3(0, 2.185, 0.133), Ironwork.GREEN, "serif_bold").shaded = true
	_mist = Ironwork.puffs(self, Vector3.ZERO, 40, 1.9, 0.16, Color(0.85, 0.95, 1.0, 0.16))
	_mist.one_shot = true
	_mist.explosiveness = 0.55
	var how := _mist.process_material as ParticleProcessMaterial
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(0.1, 0.11, 0.05)
	how.direction = Vector3(0, -0.2, 1)
	how.spread = 25.0
	how.initial_velocity_min = 0.12
	how.initial_velocity_max = 0.4
	how.damping_min = 0.15
	how.damping_max = 0.3
	how.gravity = Vector3(0, -0.28, 0)


static func _front() -> ArrayMesh:
	const KEY := "vault door"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var pieces: Array[Array] = [[Ironwork.box(Vector3(0.226, 0.21, 0.01), 0.0, "#b9d3d6 r0.55 g0.22"), Vector3(0, 0.035, 0)],
			[Ironwork.box(Vector3(0.236, 0.05, 0.014), 0.0, Ironwork.ENAMEL), Vector3(0, -0.105, 0.003)],
			[Ironwork.box(Vector3(0.014, 0.04, 0.02), 0.004, Ironwork.BRASS), Vector3(0.112, 0.035, 0.018)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(0.018, 0.3, 0.02), 0.003, Ironwork.IRON), Vector3(side * 0.117, 0, 0)])
		pieces.append([Ironwork.box(Vector3(0.25, 0.018, 0.02), 0.003, Ironwork.IRON), Vector3(0, side * 0.141, 0)])
	pieces.append([Ironwork.box(Vector3(0.23, 0.01, 0.018), 0.0, Ironwork.IRON), Vector3(0, -0.075, 0)])
	return Ironwork.join(pieces, KEY)


func _title(i: int) -> String:
	return "the door: " + String(SEEDS[i][0])


func _pose(i: int, amount: float) -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(-115.0) * amount)
	return Transform3D(turn, middle_of(i) + Vector3(-HINGE, 0, 0) + turn * Vector3(HINGE, 0, 0))


func _slide(_node: Node3D, i: int, amount: float) -> void:
	var pose := _pose(i, amount)
	_labels[i].transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, -0.105, 0.014))


func _opened(i: int, now_open: bool) -> void:
	sound("greenhouse_vault_open" if now_open else "greenhouse_vault_close", middle_of(i), -8.0, randf_range(0.97, 1.03))
	if not now_open:
		return
	_mist.position = middle_of(i) + Vector3(0, 0, -0.02)
	_mist.restart()
	var note: String = SEEDS[i][1]
	Captions.say(self, "%s. %s" % [SEEDS[i][0], note if not note.is_empty() else "The vial is empty."])
	fact("greenhouse_seed_door:%d" % i)


func _fill(i: int, inside: Node3D) -> void:
	var name_of: String = SEEDS[i][0]
	var empty := name_of.begins_with("Not yet found") or name_of == "English ivy"
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(0.24, 0.29, 0.004), 0.0, "#dcecee r0.7 g0.35"), Vector3(0, 0, -0.33)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.012), Vector2(0.036, 0.018), Vector2(0, 0.018)], Ironwork.BRASS), Vector3(0, -0.146, -0.12)],
		[Ironwork.spun([Vector2(0.018, 0.158), Vector2(0.02, 0.162), Vector2(0.02, 0.182), Vector2(0, 0.185)], "#9a7048 r0.9"), Vector3(0, -0.146, -0.12)],
		[Ironwork.spun([Vector2(0.0, 0.019), Vector2(0.03, 0.019), Vector2(0.034, 0.03), Vector2(0.034, 0.12), Vector2(0.019, 0.145), Vector2(0.019, 0.165)], "#cfe8ea r0.05 a0.28"), Vector3(0, -0.146, -0.12)],
	]
	part(Ironwork.join(pieces, "vault inside"), Vector3.ZERO, inside)
	if empty:
		return
	var seeds := Flora.new(i + 1)
	var tint := Color.from_hsv(fposmod(i * 0.137 + 0.03, 1.0), 0.45, 0.5)
	var large := 0.0045 + 0.004 * float(i % 4) / 3.0
	var count := 1 if name_of.contains("apple") or name_of.contains("pear") else roundi(0.16 / large)
	for n: int in count:
		var way := Vector2.from_angle(n * 2.4) * 0.026 * sqrt(float(n % 12) / 12.0)
		seeds.blob(Vector3(way.x, 0.024 + large * 0.9 * floorf(n / 12.0) + large * 0.4, way.y), Vector3(large, large * 0.7, large * 1.3), seeds.shade(tint, 0.25), 4, 6)
	part(seeds.mesh(Flora.material(0.5, 0.25 if name_of == "Moonwort" else 0.0, 0.0)), Vector3(0, -0.146, -0.12), inside)
