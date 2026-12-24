class_name LullOfficeJars
extends Prop
## Jars of things that Gus has counted, each with its number, and an old radio's worth of dust between.

## Label, how many, what they are, where on the shelves.
const JARS: Array[Array] = [
	["BUTTONS 212", "button", "Two hundred and twelve buttons. One left over from every coat but his.", Vector2(-0.36, 0.98)],
	["CORKS 640", "cork", "Six hundred and forty corks. \"Good nights,\" says the lid.", Vector2(-0.13, 0.98)],
	["PICKS 97", "pick", "Ninety-seven guitar picks. The club has never had a guitarist who lost one.", Vector2(0.1, 0.98)],
	["PEANUTS 1,204", "peanut", "One thousand, two hundred and four peanuts. Do not eat. He will know.", Vector2(0.34, 0.98)],
	["MATCHES 500", "match", "Five hundred matches. Never lit. He likes how they stand.", Vector2(-0.3, 1.43)],
	["TEETH 1", "tooth", "One gold tooth. Teddy Marsh, high C, New Year's Eve.", Vector2(-0.05, 1.43)],
	["SPARE 1", "", "Empty, sealed and labeled \"1.\"", Vector2(0.2, 1.43)],
]


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 212
	var glass := Blocks.material("#c8d8d4 r0.05 a0.22")
	for jar: Array in JARS:
		var foot := Vector3(jar[3].x, jar[3].y, 0.15)
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.066, 0.002), Vector2(0.07, 0.008), Vector2(0.07, 0.15), Vector2(0.06, 0.168), Vector2(0.056, 0.182)]), glass, 22), foot)
		part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.178), Vector2(0.06, 0.178), Vector2(0.06, 0.2), Vector2(0.056, 0.204), Vector2(0, 0.204)]), Blocks.material("#8a8a86 r0.35 m0.9"), 22), foot)
		box(Vector3(0.088, 0.032, 0.001), foot + Vector3(0, 0.07, 0.0708), "#efe6cc r0.8")
		words(jar[0], 0.0125, foot + Vector3(0, 0.07, 0.0718), Color("26304a"), "typed").visibility_range_end = 4.0
		if not String(jar[1]).is_empty():
			_fill(jar[1], foot, dice)
		handle("Look at \"%s\"" % String(jar[0]).split(" ")[0].capitalize(), Vector3(0.16, 0.22, 0.16), foot + Vector3(0, 0.1, 0.0), func(_by: Player) -> void: Captions.say(self, jar[2], 4.5))
	handle("Look at the account books", Vector3(0.9, 0.34, 0.12), Vector3(0, 0.69, 0.24), func(_by: Player) -> void:
		Captions.say(self, "Nineteen years of accounts. Every one balances but for a single ticket, and every one is signed for.", 5.0))
	var trophy := pivot(Vector3(0.36, 1.88, 0.14)) # A cup on the top
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.03), Vector2(0.012, 0.04), Vector2(0.01, 0.08), Vector2(0.05, 0.12), Vector2(0.06, 0.18), Vector2(0.056, 0.18), Vector2(0.045, 0.125), Vector2(0, 0.1)], Vector3.ZERO, "#c9a04a r0.25 m0.95", trophy)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.05, 0.165, 0), Vector3(side * 0.085, 0.16, 0), Vector3(side * 0.08, 0.125, 0), Vector3(side * 0.045, 0.115, 0)], 0.004, "#c9a04a r0.25 m0.95", trophy)
	words("COUNTING", 0.011, Vector3(0.36, 1.895, 0.1865), Color("2a1c10"), "sign").visibility_range_end = 3.0
	handle("Read the cup", Vector3(0.18, 0.2, 0.14), Vector3(0.36, 1.98, 0.14), func(_by: Player) -> void: Captions.say(self, "\"Counting. First place. One entrant.\" Somebody scratched in: \"Two.\"", 4.5))


func _fill(kind: String, foot: Vector3, dice: RandomNumberGenerator) -> void:
	var parts: Array = []
	var many: int = {"button": 90, "cork": 34, "pick": 60, "peanut": 70, "match": 70, "tooth": 1}[kind]
	for i: int in many:
		var layer := float(i) / many
		var angle := dice.randf() * TAU
		var out := 0.058 * sqrt(dice.randf())
		var high := 0.012 + 0.125 * layer
		var turned := Basis.from_euler(Vector3(dice.randf_range(-1.2, 1.2), dice.randf() * TAU, dice.randf_range(-1.2, 1.2)))
		var mesh: Mesh
		match kind:
			"button":
				mesh = Blocks.cylinder_mesh(Vector3(0.017, 0.0035, 0.017), ["#ece2c6 r0.3", "#8a2a24 r0.3", "#22324a r0.3", "#1a1614 r0.3", "#b8924e r0.35 m0.8"][i % 5])
			"cork":
				mesh = Blocks.cylinder_mesh(Vector3(0.022, 0.036, 0.022), ["#b98a5a r0.95", "#a87a4c r0.95"][i % 2])
			"pick":
				mesh = Shapes.prism(PackedVector2Array([Vector2(0, -0.013), Vector2(0.011, 0.004), Vector2(0.007, 0.011), Vector2(-0.007, 0.011), Vector2(-0.011, 0.004)]), 0.0012, Blocks.material(["#7a3a1a r0.2", "#ece2c6 r0.2", "#18203f r0.2"][i % 3]))
			"peanut":
				mesh = Shapes.sphere(Vector3(0.013, 0.013, 0.026), Blocks.material("#c49a62 r0.9"), 7)
			"match":
				mesh = Blocks.box_mesh(Vector3(0.0025, 0.055, 0.0025), "#d8c49a r0.9")
				turned = Basis.from_euler(Vector3(dice.randf_range(-0.12, 0.12), 0, dice.randf_range(-0.12, 0.12)))
				high = 0.034
				var tip := Transform3D(turned, foot + Vector3(cos(angle) * out, high, sin(angle) * out)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.028, 0))
				parts.append([Shapes.sphere(Vector3(0.0045, 0.007, 0.0045), Blocks.material("#a02a20 r0.7"), 6), tip])
			"tooth":
				mesh = Shapes.sphere(Vector3(0.009, 0.013, 0.008), Blocks.material("#d8a83a r0.15 m1"), 10)
				out = 0.01
				high = 0.01
		parts.append([mesh, Transform3D(turned, foot + Vector3(cos(angle) * out, high, sin(angle) * out))])
	part(LullAlley.joined(parts), Vector3.ZERO)
