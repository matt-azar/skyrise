extends Prop
## A glass case with a few fine specimens on its dark shelf, chosen by `show`.

const SHELF := 0.93
const LARGER := 1.32
const GLOWS: Dictionary[String, String] = {"quartz": "fff2e0", "fluorite": "eef4ff", "malachite": "fff2e0", "metals": "ffe2b8", "tourmaline": "ffffff"}

@export var show := "quartz"


func _ready() -> void:
	match show:
		"quartz":
			await _quartz()
		"fluorite":
			await _fluorite()
		"malachite":
			await _malachite()
		"metals":
			await _metals()
		"tourmaline":
			await _tourmaline()
	lamp(Vector3(0, 1.62, 0.12), Color(GLOWS.get(show, "ffffff")), 1.0, 1.5)


func _grow(grower: MuseumCrystals, look: Material, at: Vector3) -> void:
	part(grower.mesh(look), Vector3(at.x, at.y * LARGER + SHELF, at.z)).scale = Vector3.ONE * LARGER


func _card(at_x: float, name_of_it: String, place: String) -> void:
	var card := box(Vector3(0.2, 0.004, 0.075), Vector3(at_x, SHELF + 0.022, 0.235), "#efe6cf r0.8")
	card.rotation.x = deg_to_rad(32)
	for line: Array in [[name_of_it, 0.021, 0.012, "serif_bold"], [place, 0.0135, -0.016, "serif"]]:
		var label := words(line[0], line[1], Vector3(0, 0.0035, -float(line[2])), Color("2a2620"), line[3], card)
		label.rotation.x = -PI / 2.0
		label.shaded = true


func _matrix(at: Vector3, size: Vector3, tone := "#5a554d", fleck := "#7d776c") -> void:
	var stone := MuseumCrystals.new(int(at.x * 100) + 77)
	stone.rock(Transform3D.IDENTITY, size, 0.4, 0.0, 10)
	_grow(stone, MuseumCrystals.material("rock", {"tone": tone, "fleck": fleck}), at)


func _quartz() -> void:
	var clear := MuseumCrystals.new(21)
	clear.cluster(Vector3.ZERO, 34, 0.13, 0.36, 0.034)
	_grow(clear, MuseumCrystals.material("crystal", {"deep": "#46505a", "pale": "#f2f7fb", "glow": 0.2, "cloudy": 0.75, "grain": 22.0}), Vector3(-0.42, 0.03, -0.03))
	await FloorManager.breathe(self)
	_matrix(Vector3(-0.42, 0.01, -0.03), Vector3(0.36, 0.09, 0.3))
	_card(-0.42, "Rock crystal", "Quartz. Arkansas")
	await FloorManager.breathe(self)
	var smoky := MuseumCrystals.new(8)
	smoky.spire(MuseumCrystals.aim(Vector3.ZERO, Vector3(-0.12, 1, 0.05), 0.4), 0.062, 0.4, 6, 1.3)
	smoky.spire(MuseumCrystals.aim(Vector3(0.07, 0, 0.02), Vector3(0.4, 1, 0.1), 1.0), 0.04, 0.24, 6, 1.4)
	smoky.spire(MuseumCrystals.aim(Vector3(-0.07, 0, 0.03), Vector3(-0.6, 1, 0.3), 2.0), 0.03, 0.16, 6, 1.4)
	_grow(smoky, MuseumCrystals.material("crystal", {"deep": "#120b07", "pale": "#a8835c", "glow": 0.12, "cloudy": 0.2, "grain": 14.0}), Vector3(0.02, 0.0, -0.03))
	await FloorManager.breathe(self)
	_card(0.02, "Smoky quartz", "Darkened by natural radiation")
	await FloorManager.breathe(self)
	var rose := MuseumCrystals.new(31)
	rose.rock(Transform3D.IDENTITY, Vector3(0.24, 0.2, 0.2), 0.5, 0.0, 9)
	_grow(rose, MuseumCrystals.material("crystal", {"deep": "#9a5560", "pale": "#f6cdd0", "glow": 0.16, "cloudy": 0.2, "grain": 30.0}), Vector3(0.44, 0.09, -0.03))
	await FloorManager.breathe(self)
	_card(0.44, "Rose quartz", "South Dakota")
	await FloorManager.breathe(self)


func _fluorite() -> void:
	for lot: Array in [[41, -0.4, "#1d1250", "#9a86ea", "Fluorite", "Illinois. Perfect cubes"], [42, 0.03, "#0a3d34", "#8fe6c4", "Fluorite", "New Hampshire. Same mineral"]]:
		var grower := MuseumCrystals.new(lot[0])
		for i: int in 22:
			var out := sqrt(grower.dice.randf()) * 0.12
			var angle := grower.dice.randf() * TAU
			var size := grower.dice.randf_range(0.045, 0.1) * (1.0 - out * 2.4)
			var turned := Basis.from_euler(Vector3(grower.dice.randf_range(-0.5, 0.5), grower.dice.randf() * TAU, grower.dice.randf_range(-0.5, 0.5)))
			grower.cube(Transform3D(turned, Vector3(cos(angle) * out, 0.09 - out * 0.45 + size * 0.3, sin(angle) * out)), Vector3.ONE * size)
		_grow(grower, MuseumCrystals.material("crystal", {"deep": lot[2], "pale": lot[3], "glow": 0.2, "cloudy": 0.1, "grain": 26.0}), Vector3(lot[1], 0.0, -0.03))
		await FloorManager.breathe(self)
		_matrix(Vector3(lot[1], 0.03, -0.03), Vector3(0.33, 0.11, 0.28))
		_card(lot[1], lot[4], lot[5])
		await FloorManager.breathe(self)
	var gold := MuseumCrystals.new(12)
	for i: int in 9:
		var size := [0.12, 0.085, 0.07, 0.06, 0.05, 0.05, 0.04, 0.035, 0.03][i] as float
		var spot := Vector3.ZERO if i == 0 else Vector3(gold.dice.randf_range(-0.1, 0.1), gold.dice.randf_range(-0.01, 0.05), gold.dice.randf_range(-0.08, 0.08))
		gold.cube(Transform3D(Basis.from_euler(Vector3(0.12 * i, 0.5 + i * 0.9, 0.09 * i)), spot), Vector3.ONE * size)
	_grow(gold, Blocks.material("#dcc27c r0.25 m0.8"), Vector3(0.44, 0.1, -0.03))
	await FloorManager.breathe(self)
	_matrix(Vector3(0.44, 0.02, -0.03), Vector3(0.3, 0.08, 0.26), "#8b867b", "#a7a296")
	_card(0.44, "Pyrite", "Spain. Grew as cubes, uncut")
	await FloorManager.breathe(self)


func _malachite() -> void:
	var look := MuseumCrystals.material("banded", {"dark": "#033c25", "middle": "#0d7a4e", "light": "#74d3a0", "bands": 95.0, "eyes": 13.0, "gloss": 0.13})
	var bubbles := MuseumCrystals.new(6)
	for i: int in 17:
		var out := sqrt(bubbles.dice.randf()) * 0.13
		var angle := bubbles.dice.randf() * TAU
		var size := bubbles.dice.randf_range(0.07, 0.14)
		bubbles.rock(Transform3D(Basis.IDENTITY, Vector3(cos(angle) * out, 0.05 + (0.13 - out) * 0.6, sin(angle) * out * 0.8)), Vector3.ONE * size, 0.05, 0.0, 8, true)
	bubbles.smooth()
	_grow(bubbles, look, Vector3(-0.4, 0.0, -0.03))
	await FloorManager.breathe(self)
	_card(-0.4, "Malachite", "Copper ore. Congo Basin")
	await FloorManager.breathe(self)
	var slab := lathe([Vector2(0, 0), Vector2(0.155, 0), Vector2(0.16, 0.006), Vector2(0.155, 0.018), Vector2(0, 0.018)], Vector3(0.05, SHELF + 0.17, -0.14), "#105030")
	slab.material_override = look
	slab.rotation.x = deg_to_rad(74)
	box(Vector3(0.16, 0.02, 0.1), Vector3(0.05, SHELF + 0.01, -0.1), "museum_walnut")
	_card(0.05, "Malachite, polished", "It grew layer by layer")
	await FloorManager.breathe(self)
	var blue := MuseumCrystals.new(17)
	blue.cluster(Vector3.ZERO, 42, 0.11, 0.11, 0.016, 4, 1.1)
	_grow(blue, MuseumCrystals.material("crystal", {"deep": "#04104e", "pale": "#3f6cf0", "glow": 0.2, "cloudy": 0.0, "grain": 40.0}), Vector3(0.45, 0.07, -0.03))
	await FloorManager.breathe(self)
	_matrix(Vector3(0.45, 0.035, -0.03), Vector3(0.32, 0.12, 0.26), "#6e5a3e", "#8f7a55")
	_card(0.45, "Azurite", "Turns to malachite in time")
	await FloorManager.breathe(self)


func _metals() -> void:
	var copper := MuseumCrystals.new(3)
	for i: int in 5:
		copper.branches(Vector3(-0.08 + 0.04 * i, 0, 0), Vector3(-0.5 + 0.25 * i, 1, 0.1), 0.3 - 0.04 * absf(i - 2), 0.018, 2)
	_grow(copper, Blocks.material("#b5653a r0.36 m1"), Vector3(-0.4, 0.0, -0.03))
	await FloorManager.breathe(self)
	_card(-0.4, "Native copper", "Michigan. Found, not smelted")
	await FloorManager.breathe(self)
	var quartz := MuseumCrystals.new(19)
	quartz.rock(Transform3D.IDENTITY, Vector3(0.3, 0.2, 0.22), 0.5, 0.0, 9)
	_grow(quartz, MuseumCrystals.material("crystal", {"deep": "#7d7a74", "pale": "#f4f1ea", "glow": 0.06, "cloudy": 0.3, "grain": 40.0}), Vector3(0.04, 0.08, -0.04))
	await FloorManager.breathe(self)
	var gold := MuseumCrystals.new(23)
	for i: int in 6:
		gold.branches(Vector3(-0.1 + 0.035 * i, 0.055 + 0.03 * sin(i * 2.0), 0.06), Vector3(0.6, 0.5, 0.5).rotated(Vector3.BACK, i * 0.9), 0.1, 0.012, 2)
	_grow(gold, Blocks.material("#f0b732 r0.25 m1"), Vector3(0.04, 0.09, -0.02))
	await FloorManager.breathe(self)
	_card(0.04, "Gold on quartz", "California, 1852")
	await FloorManager.breathe(self)
	var silver := MuseumCrystals.new(29)
	for i: int in 7:
		silver.branches(Vector3.ZERO, Vector3(cos(i * 0.9), 1.3, sin(i * 0.9)), 0.2, 0.009, 2)
	_grow(silver, Blocks.material("#c9c6bf r0.3 m1"), Vector3(0.45, 0.0, -0.03))
	await FloorManager.breathe(self)
	_card(0.45, "Native silver", "Norway. Grows like wire")
	await FloorManager.breathe(self)


func _tourmaline() -> void:
	var red := MuseumCrystals.new(14)
	for i: int in 5:
		red.spire(MuseumCrystals.aim(Vector3(0.045 * (i - 2), 0, 0.02 * (i % 2)), Vector3(0.16 * (i - 2), 1, 0.05), i), 0.021 + 0.006 * (i % 3), 0.22 + 0.05 * ((i * 2) % 4), 9, 0.7, 1.0)
	_grow(red, MuseumCrystals.material("crystal", {"deep": "#06402a", "pale": "#ff6f9a", "glow": 0.2, "cloudy": 0.0, "grain": 9.0}), Vector3(-0.4, 0.03, -0.03))
	await FloorManager.breathe(self)
	_matrix(Vector3(-0.4, 0.02, -0.03), Vector3(0.28, 0.08, 0.22), "#b8b2a6", "#d8d3c8")
	_card(-0.4, "Tourmaline", "Two colors, one crystal")
	await FloorManager.breathe(self)
	var opal := MuseumCrystals.new(25)
	opal.rock(Transform3D.IDENTITY, Vector3(0.2, 0.13, 0.16), 0.2, 0.0, 12, false)
	_grow(opal, MuseumCrystals.material("opal"), Vector3(0.03, 0.1, -0.02))
	await FloorManager.breathe(self)
	_matrix(Vector3(0.03, 0.02, -0.03), Vector3(0.3, 0.08, 0.24), "#5c4532", "#77583e")
	_card(0.03, "Black opal", "Move your head")
	await FloorManager.breathe(self)
	var garnet := MuseumCrystals.new(33)
	for i: int in 26:
		var out := sqrt(garnet.dice.randf()) * 0.13
		var angle := garnet.dice.randf() * TAU
		garnet.rock(Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)), Vector3(cos(angle) * out, 0.05 - out * 0.12, sin(angle) * out * 0.8)), Vector3.ONE * garnet.dice.randf_range(0.03, 0.055), 0.0, 0.0, 3)
	_grow(garnet, MuseumCrystals.material("crystal", {"deep": "#2a0208", "pale": "#d8283c", "glow": 0.25, "cloudy": 0.0, "grain": 40.0}), Vector3(0.45, 0.03, -0.03))
	await FloorManager.breathe(self)
	_matrix(Vector3(0.45, 0.025, -0.03), Vector3(0.34, 0.1, 0.26), "#77756f", "#a09d94")
	_card(0.45, "Garnet", "New York City, under 35th Street")
	await FloorManager.breathe(self)
