class_name HomeSystems
## The home consoles, controllers and cartridges of three makers that never were.
## Each stands on the kit's `place`, facing +Z.

const CREAM := "#d8cdb2"
const BROWN := "#4a2f1e"
const TEAL := "#4f8f8c"
const ORANGE := "#e0662a"
const COAL := "#1d1f26"
const RED := "#c22b2f"
const GRAY := "#8b8f94"

## Where a cartridge stands when it is all the way into the Halfmoon.
const HALFMOON_SLOT := Vector3(0, 0.074, -0.035)
const CART := Vector3(0.112, 0.118, 0.02)


## 1981. A low wedge of cream plastic and wood grain, with a half moon rising out of it.
static func halfmoon(kit: ModelKit) -> void:
	var wedge: Array[Vector2] = [Vector2(0.15, 0.012), Vector2(0.15, 0.03), Vector2(0.075, 0.052), Vector2(0.06, 0.074),
			Vector2(-0.12, 0.08), Vector2(-0.15, 0.066), Vector2(-0.15, 0.012)]
	kit.cut(wedge, 0.4, Vector3.ZERO, CREAM, Vector3(0, -90, 0))
	for side: float in [-1.0, 1.0]: # Wooden cheeks.
		var cheek: Array[Vector2] = [Vector2(0.156, 0.006), Vector2(0.156, 0.034), Vector2(0.078, 0.058), Vector2(0.063, 0.08),
				Vector2(-0.122, 0.087), Vector2(-0.157, 0.07), Vector2(-0.157, 0.006)]
		kit.cut(cheek, 0.016, Vector3(side * 0.207, 0, 0), BROWN, Vector3(0, -90, 0), ModelKit.Look.GLOSS)
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.12, 0.12]:
			kit.rod(0.012, 0.012, Vector3(x, 0.006, z), "#17140f")
	# The half moon around the slot.
	var moon: Array[Vector2] = []
	for i: int in 19:
		var turn := PI * i / 18.0
		moon.append(Vector2(cos(turn), sin(turn)) * 0.098)
	kit.cut(moon, 0.018, Vector3(0, 0.082, -0.012), "#ece4cf", Vector3(-90, 0, 0), ModelKit.Look.GLOSS)
	kit.box(Vector3(0.132, 0.006, 0.034), Vector3(0, 0.0905, HALFMOON_SLOT.z), "#0d0c0b", 0.002)
	kit.box(Vector3(0.36, 0.0025, 0.012), Vector3(0, 0.0475, 0.092), ORANGE, 0.0, Vector3(16.4, 0, 0))
	kit.box(Vector3(0.36, 0.0025, 0.004), Vector3(0, 0.0452, 0.102), "#e8b04a", 0.0, Vector3(16.4, 0, 0))
	for i: int in 2: # Power and reset levers, each in its own well.
		var x := -0.16 + i * 0.32
		kit.box(Vector3(0.026, 0.004, 0.05), Vector3(x, 0.0785, -0.02), "#2a2018", 0.0015)
		kit.box(Vector3(0.013, 0.022, 0.011), Vector3(x, 0.09, -0.03 + i * 0.016), "#c9ccd0", 0.003, Vector3(-18 + i * 36, 0, 0), ModelKit.Look.METAL)
	for i: int in 9: # Vents.
		kit.box(Vector3(0.09, 0.003, 0.004), Vector3(-0.055, 0.0795, -0.075 - i * 0.0068), "#2a2018")
		kit.box(Vector3(0.09, 0.003, 0.004), Vector3(0.055, 0.0795, -0.075 - i * 0.0068), "#2a2018")
	kit.ball(Vector3.ONE * 0.007, Vector3(0.16, 0.035, 0.139), "#ff5a30", Vector3.ZERO, ModelKit.Look.GLOW, 8)
	for x: float in [-0.13, -0.07]: # Sockets for the sticks.
		kit.box(Vector3(0.034, 0.014, 0.004), Vector3(x, 0.021, 0.151), "#1a1510", 0.0015)


## Halfmoon's stick: a round puck, half cream and half brown, with one great button.
static func halfmoon_stick(kit: ModelKit) -> void:
	kit.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.006), Vector2(0.056, 0.022), Vector2(0.048, 0.032), Vector2(0, 0.034)],
			Vector3.ZERO, CREAM, Vector3.ZERO, ModelKit.Look.MATTE, 24)
	kit.ring(0.0555, 0.0028, Vector3(0, 0.014, 0), BROWN)
	kit.lathe([Vector2(0.021, 0), Vector2(0.018, 0.006), Vector2(0.012, 0.01), Vector2(0.008, 0.013)], Vector3(0, 0.032, -0.008), "#15120f")
	kit.rod(0.006, 0.06, Vector3(0, 0.07, -0.008), "#15120f")
	kit.lathe([Vector2(0.006, 0), Vector2(0.011, 0.004), Vector2(0.013, 0.016), Vector2(0.009, 0.026), Vector2(0, 0.029)],
			Vector3(0, 0.094, -0.008), "#241c15", Vector3.ZERO, ModelKit.Look.GLOSS, 14)
	kit.rod(0.011, 0.008, Vector3(0.026, 0.035, 0.026), ORANGE, Vector3.ZERO, ModelKit.Look.GLOSS, 0.0095)


## 1982. A riveted tin box that looks back: two round lamps, and a mouth for the cartridge.
static func tin_robot(kit: ModelKit) -> void:
	kit.box(Vector3(0.36, 0.1, 0.27), Vector3(0, 0.066, 0), TEAL, 0.016, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.372, 0.014, 0.282), Vector3(0, 0.022, 0), "#26403f", 0.005)
	kit.box(Vector3(0.3, 0.012, 0.2), Vector3(0, 0.118, -0.012), "#3d7371", 0.005, Vector3.ZERO, ModelKit.Look.GLOSS)
	for i: int in 7:
		kit.box(Vector3(0.2, 0.005, 0.008), Vector3(0, 0.1235, -0.09 + i * 0.018), "#1c3130", 0.002)
	for x: float in [-0.165, 0.165]:
		for z: float in [-0.12, 0.12]:
			kit.ball(Vector3(0.012, 0.006, 0.012), Vector3(x, 0.115, z), "#cfd6d4", Vector3.ZERO, ModelKit.Look.METAL, 8)
			kit.rod(0.014, 0.016, Vector3(x * 0.92, 0.008, z), "#15191a")
	kit.box(Vector3(0.18, 0.034, 0.006), Vector3(0, 0.052, 0.134), "#121718", 0.0028) # The mouth.
	kit.box(Vector3(0.168, 0.026, 0.004), Vector3(0, 0.0545, 0.139), "#2c4f4e", 0.0018, Vector3(-12, 0, 0), ModelKit.Look.GLOSS)
	for i: int in 9:
		kit.box(Vector3(0.0022, 0.02, 0.003), Vector3(-0.064 + i * 0.016, 0.054, 0.142), "#182c2b", 0.0, Vector3(-12, 0, 0))
	for x: float in [-0.125, 0.125]: # Power and reset are its eyes.
		kit.rod(0.026, 0.01, Vector3(x, 0.078, 0.136), "#c3cbca", Vector3(90, 0, 0), ModelKit.Look.METAL, -1.0, 24)
		kit.rod(0.019, 0.012, Vector3(x, 0.078, 0.137), "#1a1f20", Vector3(90, 0, 0), ModelKit.Look.GLOSS, -1.0, 20)
	kit.ball(Vector3(0.024, 0.024, 0.014), Vector3(-0.125, 0.078, 0.143), "#ffb347", Vector3.ZERO, ModelKit.Look.GLOW, 12)
	kit.ball(Vector3(0.024, 0.024, 0.014), Vector3(0.125, 0.078, 0.143), "#6b1d18", Vector3.ZERO, ModelKit.Look.GLOSS, 12)
	kit.rod(0.004, 0.05, Vector3(0.14, 0.145, -0.09), "#cfd6d4", Vector3.ZERO, ModelKit.Look.METAL, -1.0, 8)
	kit.ball(Vector3.ONE * 0.015, Vector3(0.14, 0.173, -0.09), ORANGE, Vector3.ZERO, ModelKit.Look.GLOSS, 10)


## Tin Robot's pad: a round-shouldered lunch box lid with a wheel to steer by.
static func tin_robot_pad(kit: ModelKit) -> void:
	kit.box(Vector3(0.13, 0.018, 0.062), Vector3(0, 0.01, 0), TEAL, 0.008, Vector3.ZERO, ModelKit.Look.GLOSS)
	for x: float in [-0.05, 0.05]:
		kit.rod(0.031, 0.018, Vector3(x, 0.01, 0.006), TEAL, Vector3.ZERO, ModelKit.Look.GLOSS, 0.028, 20)
	kit.rod(0.02, 0.006, Vector3(-0.05, 0.02, 0.006), "#1c2425", Vector3.ZERO, ModelKit.Look.MATTE, 0.018, 20)
	kit.ring(0.014, 0.003, Vector3(-0.05, 0.023, 0.006), "#39474a")
	for i: int in 2:
		kit.rod(0.0085, 0.007, Vector3(0.04 + i * 0.021, 0.021, 0.014 - i * 0.014), ORANGE, Vector3.ZERO, ModelKit.Look.GLOSS, 0.0075)
	kit.box(Vector3(0.018, 0.004, 0.006), Vector3(0, 0.02, 0.012), "#1c2425", 0.0018)


## 1984. Black and swept back like a bird stooping.
static func kestrel(kit: ModelKit) -> void:
	var wing: Array[Vector2] = [Vector2(0, -0.15), Vector2(0.07, -0.125), Vector2(0.215, 0.02), Vector2(0.2, 0.06), Vector2(0.1, 0.05),
			Vector2(0.075, 0.13), Vector2(-0.075, 0.13), Vector2(-0.1, 0.05), Vector2(-0.2, 0.06), Vector2(-0.215, 0.02), Vector2(-0.07, -0.125)]
	kit.cut(wing, 0.034, Vector3(0, 0.029, 0), COAL, Vector3(-90, 0, 0), ModelKit.Look.GLOSS)
	var upper: Array[Vector2] = []
	for point: Vector2 in wing:
		upper.append(point * 0.8)
	kit.cut(upper, 0.02, Vector3(0, 0.055, -0.002), "#292c35", Vector3(-90, 0, 0), ModelKit.Look.GLOSS)
	var stripe: Array[Vector2] = [Vector2(0, -0.156), Vector2(0.074, -0.13), Vector2(0.222, 0.02), Vector2(0.216, 0.026), Vector2(0, 0.0),
			Vector2(-0.216, 0.026), Vector2(-0.222, 0.02), Vector2(-0.074, -0.13)]
	kit.cut(stripe, 0.005, Vector3(0, 0.03, 0), RED, Vector3(-90, 0, 0), ModelKit.Look.GLOSS)
	kit.box(Vector3(0.105, 0.022, 0.075), Vector3(0, 0.07, -0.05), "#14151a", 0.008, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.09, 0.003, 0.018), Vector3(0, 0.0812, -0.05), "#030304", 0.001)
	for side: float in [-1.0, 1.0]:
		for i: int in 7: # Gills.
			kit.box(Vector3(0.05 - i * 0.004, 0.004, 0.0035), Vector3(side * (0.088 + i * 0.004), 0.0655, 0.045 - i * 0.011), "#08080a", 0.0,
					Vector3(0, side * -42, 0))
	kit.ball(Vector3(0.012, 0.008, 0.024), Vector3(0, 0.05, 0.117), "#ff3b30", Vector3.ZERO, ModelKit.Look.GLOW, 10)
	kit.box(Vector3(0.03, 0.007, 0.012), Vector3(-0.035, 0.067, 0.045), "#b9bcc4", 0.003, Vector3(0, 40, 0), ModelKit.Look.METAL)
	kit.box(Vector3(0.03, 0.007, 0.012), Vector3(0.035, 0.067, 0.045), "#b9bcc4", 0.003, Vector3(0, -40, 0), ModelKit.Look.METAL)
	for x: float in [-0.12, 0.12]:
		kit.rod(0.012, 0.014, Vector3(x, 0.007, -0.01), "#050506")
	kit.rod(0.012, 0.014, Vector3(0, 0.007, 0.09), "#050506")


static func kestrel_pad(kit: ModelKit) -> void:
	var outline: Array[Vector2] = [Vector2(0, -0.012), Vector2(0.035, -0.026), Vector2(0.066, -0.052), Vector2(0.084, -0.04), Vector2(0.078, 0.004),
			Vector2(0.056, 0.032), Vector2(0, 0.022), Vector2(-0.056, 0.032), Vector2(-0.078, 0.004), Vector2(-0.084, -0.04),
			Vector2(-0.066, -0.052), Vector2(-0.035, -0.026)]
	kit.cut(outline, 0.018, Vector3(0, 0.012, 0), COAL, Vector3(-90, 0, 0), ModelKit.Look.GLOSS)
	kit.rod(0.019, 0.005, Vector3(-0.045, 0.022, -0.002), "#0b0c0f", Vector3.ZERO, ModelKit.Look.MATTE, 0.017, 20)
	kit.box(Vector3(0.026, 0.006, 0.008), Vector3(-0.045, 0.026, -0.002), "#494d58", 0.002)
	kit.box(Vector3(0.008, 0.006, 0.026), Vector3(-0.045, 0.026, -0.002), "#494d58", 0.002)
	for i: int in 4:
		var turn := TAU * i / 4.0
		kit.rod(0.0066, 0.007, Vector3(0.046 + cos(turn) * 0.0135, 0.023, -0.002 + sin(turn) * 0.0135), RED if i % 2 == 0 else "#b9bcc4",
				Vector3.ZERO, ModelKit.Look.GLOSS, 0.0055, 12)
	kit.box(Vector3(0.016, 0.004, 0.006), Vector3(0, 0.0215, -0.004), "#b9bcc4", 0.0018, Vector3(0, 0, 0), ModelKit.Look.METAL)


## A light gun, lying on nothing: aim it along -X from the middle of its grip.
static func light_gun(kit: ModelKit, shell: String, accent: String) -> void:
	kit.box(Vector3(0.17, 0.042, 0.032), Vector3(-0.05, 0.05, 0), shell, 0.01, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.07, 0.014, 0.024), Vector3(-0.02, 0.076, 0), accent, 0.005, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.rod(0.017, 0.07, Vector3(-0.165, 0.052, 0), shell, Vector3(0, 0, 90), ModelKit.Look.GLOSS, 0.014, 18)
	kit.rod(0.021, 0.016, Vector3(-0.2, 0.052, 0), accent, Vector3(0, 0, 90), ModelKit.Look.GLOSS, -1.0, 18)
	kit.rod(0.015, 0.003, Vector3(-0.2085, 0.052, 0), "#101a2a", Vector3(0, 0, 90), ModelKit.Look.GLOSS, -1.0, 18)
	for i: int in 3:
		kit.ring(0.02 - i * 0.001, 0.0022, Vector3(-0.145 - i * 0.013, 0.052, 0), accent, Vector3(0, 0, 90), ModelKit.Look.GLOSS)
	kit.box(Vector3(0.036, 0.09, 0.028), Vector3(0.02, 0.0, 0), shell, 0.011, Vector3(0, 0, 16), ModelKit.Look.GLOSS)
	for i: int in 5:
		kit.box(Vector3(0.028, 0.003, 0.03), Vector3(0.0085 + i * 0.0042, 0.017 - i * 0.0125, 0), accent, 0.001, Vector3(0, 0, 16))
	var guard: Array[Vector3] = [Vector3(-0.004, 0.028, 0), Vector3(-0.02, 0.008, 0), Vector3(-0.045, 0.006, 0), Vector3(-0.056, 0.03, 0)]
	kit.tube(guard, 0.0038, shell, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.007, 0.024, 0.01), Vector3(-0.026, 0.022, 0), accent, 0.003, Vector3(0, 0, -14))
	kit.box(Vector3(0.006, 0.01, 0.004), Vector3(-0.13, 0.076, 0), accent)


## A dial to turn and a button to press.
static func paddle(kit: ModelKit) -> void:
	kit.box(Vector3(0.07, 0.03, 0.1), Vector3(0, 0.016, 0), GRAY, 0.01)
	kit.lathe([Vector2(0.027, 0), Vector2(0.027, 0.014), Vector2(0.023, 0.018), Vector2(0, 0.018)], Vector3(0, 0.031, -0.014), "#16171a",
			Vector3.ZERO, ModelKit.Look.GLOSS, 24)
	for i: int in 16:
		var turn := TAU * i / 16.0
		kit.box(Vector3(0.003, 0.012, 0.003), Vector3(cos(turn) * 0.027, 0.038, -0.014 + sin(turn) * 0.027), "#2d2f35")
	kit.box(Vector3(0.003, 0.002, 0.02), Vector3(0, 0.0495, -0.026), "#f0efe8")
	kit.box(Vector3(0.02, 0.008, 0.012), Vector3(0, 0.032, 0.034), RED, 0.003, Vector3.ZERO, ModelKit.Look.GLOSS)


## A ball to roll, for games with nowhere to stand still.
static func track_ball(kit: ModelKit) -> void:
	kit.cut([Vector2(0.08, 0), Vector2(0.08, 0.026), Vector2(-0.08, 0.048), Vector2(-0.08, 0)], 0.16, Vector3.ZERO, "#2f3a52", Vector3(0, -90, 0),
			ModelKit.Look.GLOSS)
	kit.ring(0.038, 0.005, Vector3(0, 0.04, -0.012), "#c3cbca", Vector3(8, 0, 0), ModelKit.Look.METAL)
	kit.ball(Vector3.ONE * 0.07, Vector3(0, 0.04, -0.012), "#e8b04a", Vector3.ZERO, ModelKit.Look.GLOSS, 22)
	for x: float in [-0.058, 0.058]:
		kit.box(Vector3(0.026, 0.008, 0.05), Vector3(x, 0.036, 0.036), RED, 0.003, Vector3(8, 0, 0), ModelKit.Look.GLOSS)


## A home cartridge standing on its contacts, label to the front. `id` is a game.
static func cartridge(kit: ModelKit, id: String) -> void:
	var shell := shell_of(id)
	kit.box(Vector3(CART.x, CART.y - 0.014, CART.z), Vector3(0, CART.y / 2.0 + 0.007, 0), shell, 0.004)
	kit.box(Vector3(CART.x - 0.02, 0.018, CART.z - 0.006), Vector3(0, 0.009, 0), "#17181a", 0.0015)
	for i: int in 7:
		kit.box(Vector3(0.006, 0.012, 0.0006), Vector3(-0.033 + i * 0.011, 0.007, CART.z / 2.0 - 0.0028), "#d8a93c", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for side: float in [-1.0, 1.0]: # Finger grips.
		for i: int in 5:
			kit.box(Vector3(0.0045, 0.0025, CART.z + 0.001), Vector3(side * (CART.x / 2.0 - 0.004), 0.034 + i * 0.006, 0), "#101112")
	kit.art("label/" + id, 0.072, Vector3(0, 0.071, CART.z / 2.0 + 0.0006))


## The makers cast their cartridges in different plastic.
static func shell_of(id: String) -> String:
	match String(ArcadeMemories.game(id).get("maker", "")):
		"Halfmoon":
			return "#5b4632"
		"Tin Robot":
			return "#54676a"
		"Kestrel":
			return "#23252c"
	return "#3a3350"


## A box from the shop, its front to +Z.
static func game_box(kit: ModelKit, id: String) -> void:
	kit.box(Vector3(0.193, 0.258, 0.044), Vector3(0, 0.13, 0), shell_of(id), 0.002)
	kit.art("box/" + id, 0.254, Vector3(0, 0.13, 0.0226))
	kit.box(Vector3(0.0008, 0.2, 0.026), Vector3(-0.0968, 0.13, 0), "#d9d2c0")
	kit.box(Vector3(0.0008, 0.2, 0.026), Vector3(0.0968, 0.13, 0), "#d9d2c0")
