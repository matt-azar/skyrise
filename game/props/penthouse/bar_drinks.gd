class_name PenthouseDrinks
## What the bar in the game room pours, the house recipes, and the glasses.

## Name, label, color of the drink, color of the bottle, shape of the bottle.
const BOTTLES: Array[Array] = [
	["Pell Gin", "PELL\nDRY GIN", "e4ebe2", "#a9bdb4 r0.06 a0.55", "tall"],
	["Old Ferry Rye", "OLD\nFERRY\nRYE", "a8561a", "#6e3410 r0.08", "square"],
	["Santa Lumbre Rum", "SANTA\nLUMBRE", "7a3a12", "#3d1c0c r0.08", "round"],
	["Corvo Vermouth", "CORVO", "7c2418", "#2b1512 r0.1", "tall"],
	["Verdier No. 3", "VERDIER\nN\u00ba 3", "7f9a2c", "#4d661c r0.08", "bell"],
	["Amaro Nocturne", "NOCTURNE", "2a120c", "#14100e r0.1", "square"],
	["Orange Ninety", "ORANGE\nNINETY", "d98222", "#9c5312 r0.08", "round"],
	["Violette Ashby", "VIOLETTE\nASHBY", "6a4a9a", "#3f2c62 r0.08", "bell"],
	["Lemon", "LEMON", "e6dc8a", "#d9cf86 r0.12", "jar"],
	["Honey syrup", "HONEY", "c98f2e", "#a8701c r0.1", "jar"],
	["Dunmore Bitters", "DUNMORE\nBITTERS", "4a160c", "#24120c r0.1", "small"],
	["Soda", "SODA", "eef4f4", "#8fa6a4 r0.06 a0.5", "siphon"],
]
const GIN := 0
const RYE := 1
const RUM := 2
const VERMOUTH := 3
const VERDIER := 4
const AMARO := 5
const ORANGE := 6
const VIOLETTE := 7
const LEMON := 8
const HONEY := 9
const BITTERS := 10
const SODA := 11
## No alcohol in these.
const SOFT: Array[int] = [LEMON, HONEY, SODA]

## Name, measures of each bottle, the right glass, what it is like.
const RECIPES: Array[Array] = [
	["The Nine-Forty", {GIN: 2.0, VIOLETTE: 1.0, LEMON: 1.0}, "coupe", "Cold, purple and exactly on time."],
	["Last Good Party", {RYE: 2.0, VERMOUTH: 1.0, BITTERS: 0.5}, "coupe", "It tastes like a room where everyone knows a song."],
	["The Long Elevator", {RUM: 2.0, LEMON: 1.0, HONEY: 1.0, SODA: 2.0}, "highball", "It goes up for quite a while."],
	["Counted Windows", {GIN: 1.0, VERDIER: 1.0, ORANGE: 1.0, LEMON: 1.0}, "coupe", "Four equal parts. You check them twice."],
	["Fog Over the Park", {RUM: 2.0, AMARO: 1.0, ORANGE: 1.0}, "tumbler", "You cannot see the bottom of it."],
	["On the Way Up", {GIN: 2.0, VERDIER: 1.0, SODA: 3.0}, "highball", "Somebody's usual. You can tell."],
	["The Quiet Partner", {RYE: 2.0, AMARO: 1.0, HONEY: 1.0}, "tumbler", "It says very little, and then you sit down."],
	["Thursday", {VERMOUTH: 2.0, ORANGE: 1.0, SODA: 1.0}, "tumbler", "Light, sweet, and expecting someone."],
]
const GLASSES: Array[String] = ["coupe", "tumbler", "highball"]

const WILD: Array[String] = [
	"It is not a cocktail. It is an incident.",
	"Nobody has ordered this before. Nobody will ask for the recipe.",
	"You taste all of it, one part at a time.",
	"It would clean brass.",
	"Not bad. Not anything else, either.",
	"It improves if you look at the view.",
	"The second sip apologizes for the first.",
	"Somewhere, a bartender puts down a glass.",
]


## The house recipe with these proportions, or -1.
static func find(mix: Dictionary) -> int:
	var total := total_of(mix)
	if total <= 0.0:
		return -1
	for i: int in RECIPES.size():
		var recipe: Dictionary = RECIPES[i][1]
		var whole := total_of(recipe)
		var off := 0.0
		for bottle: int in BOTTLES.size():
			off = maxf(off, absf(float(mix.get(bottle, 0.0)) / total - float(recipe.get(bottle, 0.0)) / whole))
		if off < 0.05:
			return i
	return -1


static func total_of(mix: Dictionary) -> float:
	var total := 0.0
	for bottle: int in mix:
		total += float(mix[bottle])
	return total


static func name_of(mix: Dictionary) -> String:
	var recipe := find(mix)
	if recipe >= 0:
		return RECIPES[recipe][0]
	if mix.size() == 1:
		return "%s, neat" % BOTTLES[mix.keys()[0]][0]
	return "Unnamed cocktail" if not mix.is_empty() else "Glass of nothing"


## A short, dry remark.
static func remark(mix: Dictionary, shaken: bool, cold: bool, glass: String) -> String:
	var recipe := find(mix)
	if recipe >= 0:
		var line := "%s. %s" % [RECIPES[recipe][0], RECIPES[recipe][3]]
		if not shaken:
			line += " It was not shaken. That will be noticed."
		elif not cold:
			line += " Warm, though."
		elif glass != RECIPES[recipe][2]:
			line += " Wrong glass."
		return line
	if mix.is_empty():
		return "Ice water, without the water."
	var strong := 0.0
	for bottle: int in mix:
		strong += 0.0 if bottle in SOFT else float(mix[bottle])
	if mix.size() == 1:
		return "That is medicine." if mix.has(BITTERS) else "%s, and nothing to hide behind." % BOTTLES[mix.keys()[0]][0]
	if strong == 0.0:
		return "Perfectly sober. The bar is polite about it."
	if mix.size() >= 7:
		return "Everything at once. It tastes like a whole party leaving."
	if float(mix.get(SODA, 0.0)) > total_of(mix) * 0.6:
		return "Water, with ambitions."
	if float(mix.get(BITTERS, 0.0)) >= 2.0:
		return "Bitter. So was somebody."
	return WILD[absi(hash(str(mix))) % WILD.size()]


static func color_of(mix: Dictionary) -> Color:
	var total := total_of(mix)
	var result := Color(0, 0, 0)
	for bottle: int in mix:
		# Dark things color a drink more than their share.
		result += Color(String(BOTTLES[bottle][2])).srgb_to_linear() * (float(mix[bottle]) / total)
	return result.linear_to_srgb() if total > 0.0 else Color("dfeaea")


static func bottle_mesh(shape: String, paint: String) -> ArrayMesh:
	var points: Array[Vector2] = []
	match shape:
		"tall":
			points = [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.004), Vector2(0.037, 0.18), Vector2(0.032, 0.2), Vector2(0.015, 0.225), Vector2(0.0135, 0.285), Vector2(0.016, 0.29), Vector2(0.016, 0.3)]
		"square":
			points = [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.046, 0.006), Vector2(0.046, 0.15), Vector2(0.042, 0.165), Vector2(0.018, 0.18), Vector2(0.015, 0.23), Vector2(0.018, 0.236), Vector2(0.018, 0.246)]
		"round":
			points = [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.044, 0.03), Vector2(0.05, 0.08), Vector2(0.044, 0.13), Vector2(0.026, 0.165), Vector2(0.0145, 0.19), Vector2(0.0135, 0.25), Vector2(0.017, 0.256), Vector2(0.017, 0.266)]
		"bell":
			points = [Vector2(0, 0), Vector2(0.045, 0), Vector2(0.046, 0.02), Vector2(0.037, 0.1), Vector2(0.028, 0.17), Vector2(0.014, 0.21), Vector2(0.013, 0.28), Vector2(0.017, 0.284), Vector2(0.017, 0.294)]
		"jar":
			points = [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.12), Vector2(0.024, 0.145), Vector2(0.021, 0.18), Vector2(0.025, 0.185)]
		"small":
			points = [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.023, 0.004), Vector2(0.023, 0.095), Vector2(0.01, 0.115), Vector2(0.009, 0.15)]
		_:
			points = [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.044, 0.01), Vector2(0.044, 0.19), Vector2(0.03, 0.225), Vector2(0.018, 0.235), Vector2(0.018, 0.25)]
	var sides := 4 if shape == "square" else 18
	if shape == "square": # The corners of a square, turned to face the front.
		for i: int in points.size():
			points[i].x *= 1.12 if i < 5 else 1.0
	return Shapes.lathe(PackedVector2Array(points), Blocks.material(paint), sides)


## An empty glass with its foot at the origin.
static func glass_mesh(glass: String) -> ArrayMesh:
	var points: Array[Vector2] = []
	match glass:
		"coupe":
			points = [Vector2(0, 0.003), Vector2(0.032, 0.001), Vector2(0.032, 0.003), Vector2(0.005, 0.009), Vector2(0.0036, 0.02), Vector2(0.0036, 0.078), Vector2(0.012, 0.086), Vector2(0.036, 0.1), Vector2(0.047, 0.122), Vector2(0.048, 0.136), Vector2(0.0465, 0.136), Vector2(0.045, 0.122), Vector2(0.034, 0.102), Vector2(0.0, 0.09)]
		"tumbler":
			points = [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.004), Vector2(0.041, 0.088), Vector2(0.0395, 0.088), Vector2(0.036, 0.012), Vector2(0, 0.012)]
		_:
			points = [Vector2(0, 0), Vector2(0.029, 0), Vector2(0.031, 0.004), Vector2(0.033, 0.148), Vector2(0.0315, 0.148), Vector2(0.029, 0.01), Vector2(0, 0.01)]
	return Shapes.lathe(PackedVector2Array(points), _clear())


static func _clear() -> StandardMaterial3D:
	return Blocks.paint("#d6e4e0 r0.04 a0.22")


## The bottom and top of the drink in a glass, and its radius at both.
static func _inside(glass: String) -> Array[Vector2]:
	match glass:
		"coupe":
			return [Vector2(0.004, 0.0905), Vector2(0.034, 0.1025), Vector2(0.0445, 0.1225), Vector2(0.0452, 0.128)]
		"tumbler":
			return [Vector2(0.0355, 0.0125), Vector2(0.0385, 0.068)]
		_:
			return [Vector2(0.0285, 0.0105), Vector2(0.031, 0.13)]


## The drink itself, filled to `level` from 0 to 1.
static func drink_mesh(glass: String, level: float, tint: Color) -> ArrayMesh:
	var inside := _inside(glass)
	var top := lerpf(inside[0].y, inside[-1].y, level)
	var points := PackedVector2Array([Vector2(0, inside[0].y)])
	for i: int in inside.size():
		if inside[i].y >= top:
			if i > 0:
				points.append(inside[i - 1].lerp(inside[i], inverse_lerp(inside[i - 1].y, inside[i].y, top)))
			break
		points.append(inside[i])
	points.append(Vector2(0, points[-1].y))
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(tint, 0.86)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.05
	paint.emission_enabled = true
	paint.emission = tint
	paint.emission_energy_multiplier = 0.1
	paint.render_priority = -1 # Behind the glass around it.
	return Shapes.lathe(points, paint)


## A drink to carry.
static func serve(mix: Dictionary, glass: String, ice: int, shaken: bool) -> Held:
	var tall := 0.136 if glass == "coupe" else (0.088 if glass == "tumbler" else 0.148)
	var held := Held.new(&"drink", name_of(mix), Vector3(0.08, tall, 0.08))
	var tint := color_of(mix)
	var bowl := MeshInstance3D.new()
	bowl.mesh = glass_mesh(glass)
	held.add_child(bowl)
	var drink := MeshInstance3D.new()
	held.add_child(drink)
	var full := clampf(total_of(mix) / (4.0 if glass != "highball" else 6.0), 0.15, 1.0) if not mix.is_empty() else 0.0
	drink.mesh = drink_mesh(glass, full, tint)
	drink.visible = full > 0.0
	if ice > 0 and glass != "coupe":
		for i: int in mini(ice, 3):
			var cube := MeshInstance3D.new()
			cube.mesh = Blocks.rounded_mesh(Vector3.ONE * 0.024, 0.004, "#e4f0f2 r0.05 a0.45")
			cube.position = Vector3(0.013 * (i - 1), 0.028 + 0.02 * i, 0.01 * (1 - i))
			cube.rotation = Vector3(i, i * 0.7, 0.4)
			held.add_child(cube)
	if mix.has(LEMON):
		var twist := MeshInstance3D.new()
		twist.mesh = Shapes.tube(PackedVector3Array([Vector3(0.03, tall - 0.012, 0.022), Vector3(0.036, tall + 0.006, 0.026),
				Vector3(0.044, tall - 0.004, 0.03), Vector3(0.046, tall - 0.022, 0.028), Vector3(0.04, tall - 0.034, 0.032)]), 0.003, Blocks.paint("#d8bb2c r0.5"), 6)
		held.add_child(twist)
	held.data = {"level": full, "words": remark(mix, shaken, ice > 0, glass)}
	held.verb = "Drink" if full > 0.0 else ""
	held.on_use = func(player: Player) -> void:
		var left: float = held.data.level
		if left <= 0.0:
			return
		if left == full:
			Captions.say(held, held.data.words)
		left = maxf(left - full / 4.0, 0.0)
		held.data.level = 0.0 if left < 0.02 else left
		drink.mesh = drink_mesh(glass, held.data.level, tint)
		drink.visible = held.data.level > 0.0
		Sounds.play(player.camera, "penthouse_sip", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.94, 1.06))
		if held.data.level <= 0.0:
			held.title = "Empty glass"
			held.verb = ""
		Hands.of(player).describe()
	return held
