extends Prop
## The mending bench: a Halfmoon with its lid off, tools on a board, and a lamp
## that swings over the work.

const TOP := 0.86

var is_on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var kit := ModelKit.new()
	_wall_board(kit)
	await FloorManager.breathe(self)
	_open_console(kit)
	await FloorManager.breathe(self)
	_soldering(kit)
	await FloorManager.breathe(self)
	_meter(kit)
	await FloorManager.breathe(self)
	_bins(kit)
	await FloorManager.breathe(self)
	_arm(kit)
	await FloorManager.breathe(self)
	kit.place = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-14)), Vector3(0.66, TOP + 0.115, -0.13)) # A sign waiting for a new tube.
	kit.box(Vector3(0.9, 0.24, 0.02), Vector3(0, 0, -0.011), "#2a2c31", 0.004)
	kit.art("marquee/laundromat", 0.215, Vector3(0, 0, 0.0008))
	kit.finish(self)
	kit = ModelKit.new()
	kit.rod(0.034, 0.004, Vector3.ZERO, "#fff0cc", Vector3.ZERO, ModelKit.Look.GLOW, -1.0, 20)
	_bulb = kit.finish(self)
	_bulb.position = Vector3(-0.22, TOP + 0.45, 0.06)
	_light = lamp(_bulb.position + Vector3(0, -0.06, 0.03), Color("ffe2b0"), 1.6, 1.9)
	_switch = handle("", Vector3(0.16, 0.14, 0.16), _bulb.position + Vector3(0, 0.05, 0), _flip)
	var slip := Document.new()
	slip.name = "Slip"
	slip.text = "arcade_decor/repair_slip"
	slip.position = Vector3(0.13, TOP + 0.003, 0.13)
	slip.rotation.y = deg_to_rad(9)
	add_child(slip)
	_show()


func capture() -> bool:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _flip(_player: Player) -> void:
	is_on = not is_on
	sound("switch", _bulb.position, -8.0, 1.2)
	_show()


func _show() -> void:
	_light.visible = is_on
	_bulb.visible = is_on
	_switch.prompt = "Turn off the bench lamp" if is_on else "Turn on the bench lamp"


## What hangs on the pegs.
func _wall_board(kit: ModelKit) -> void:
	var holes := "#54432c"
	for x: int in 23:
		for y: int in 9:
			kit.box(Vector3(0.007, 0.007, 0.001), Vector3(-1.1 + x * 0.1, 1.27 + y * 0.1, -0.2195), holes)
	var pegs: Array[Vector2] = [Vector2(-0.95, 1.92), Vector2(-0.68, 1.92), Vector2(-0.42, 1.92), Vector2(0.1, 1.95), Vector2(0.36, 1.95), Vector2(0.62, 1.95), Vector2(0.92, 1.95)]
	for peg: Vector2 in pegs:
		kit.rod(0.0035, 0.06, Vector3(peg.x, peg.y, -0.195), "#c9cdd2", Vector3(90, 0, 0), ModelKit.Look.METAL, -1.0, 8)
	for i: int in 3: # Coils of cable.
		var color: String = ["#17181a", "#b23a2c", "#c9a23c"][i]
		for loop: int in 4:
			kit.ring(0.085 + (loop % 2) * 0.007, 0.0045, Vector3(pegs[i].x, pegs[i].y - 0.085 - (loop % 2) * 0.006, -0.212 + loop * 0.0075), color, Vector3(90, 0, 0))
		kit.box(Vector3(0.018, 0.03, 0.04), Vector3(pegs[i].x + 0.088, pegs[i].y - 0.1, -0.2), "#e6dfcb", 0.003)
	# Two bare boards.
	for i: int in 2:
		var at := Vector3(0.1 + i * 0.26, 1.83, -0.2)
		kit.place = Transform3D(Basis(Vector3.BACK, deg_to_rad(3 - i * 7)), at)
		kit.box(Vector3(0.2, 0.24, 0.003), Vector3.ZERO, ["#1d6b3f", "#22508a"][i])
		_chips(kit, 31 + i, Vector2(0.18, 0.21))
	kit.place = Transform3D.IDENTITY
	# Sticks out of cabinets, hung by their necks.
	for i: int in 2:
		var x := pegs[5 + i].x
		kit.box(Vector3(0.1, 0.004, 0.07), Vector3(x, 1.86, -0.17), "#9aa0a6", 0.0015, Vector3(70, 0, 0), ModelKit.Look.METAL)
		kit.rod(0.0055, 0.13, Vector3(x, 1.875, -0.135), "#c9cdd2", Vector3(70, 0, 0), ModelKit.Look.METAL, -1.0, 10)
		kit.ball(Vector3.ONE * 0.036, Vector3(x, 1.897, -0.072), ["#c22b2f", "#2f6fc0"][i], Vector3.ZERO, ModelKit.Look.GLOSS)
	# Screwdrivers and pliers in a row, thin to wide.
	for i: int in 6:
		var x := -1.0 + i * 0.085
		var color: String = ["#c22b2f", "#e8b04a", "#2f6fc0", "#c22b2f", "#3f8a4a", "#e8b04a"][i]
		kit.rod(0.011, 0.085, Vector3(x, 1.59, -0.205), color, Vector3.ZERO, ModelKit.Look.GLOSS, 0.0125, 10)
		kit.rod(0.0032, 0.1 - i * 0.006, Vector3(x, 1.5, -0.205), "#c9cdd2", Vector3.ZERO, ModelKit.Look.METAL, -1.0, 8)
		kit.box(Vector3(0.03, 0.006, 0.025), Vector3(x, 1.555, -0.21), "#9aa0a6", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for i: int in 2:
		var x := -0.4 + i * 0.13
		for side: float in [-1.0, 1.0]:
			kit.tube([Vector3(x + side * 0.004, 1.58, -0.205), Vector3(x + side * 0.026, 1.54, -0.205), Vector3(x + side * 0.022, 1.46, -0.205)], 0.0065, ["#c22b2f", "#2f6fc0"][i], ModelKit.Look.GLOSS)
			kit.box(Vector3(0.009, 0.055, 0.01), Vector3(x + side * 0.006, 1.605, -0.205), "#9aa0a6", 0.003, Vector3(0, 0, side * 7), ModelKit.Look.METAL)


func _chips(kit: ModelKit, order: int, area: Vector2) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = order
	for i: int in 9:
		var at := Vector3((i % 3 - 1) * area.x * 0.3, (i / 3 - 1) * area.y * 0.32, 0.005)
		if random.randf() < 0.7:
			var long := random.randf_range(0.03, 0.05)
			kit.box(Vector3(long, 0.016, 0.006), at, "#141416", 0.001)
			kit.box(Vector3(long - 0.004, 0.022, 0.002), at - Vector3(0, 0, 0.002), "#c9cdd2", 0.0, Vector3.ZERO, ModelKit.Look.METAL)
		else:
			kit.rod(0.008, 0.02, at + Vector3(0, 0, 0.007), "#2f5fb0", Vector3(90, 0, 0), ModelKit.Look.GLOSS, -1.0, 12)
	for i: int in 12:
		kit.box(Vector3(random.randf_range(0.02, 0.06), 0.0016, 0.0006), Vector3(random.randf_range(-0.3, 0.3) * area.x, random.randf_range(-0.45, 0.45) * area.y, 0.0018), "#7fc08a")
	for i: int in 10:
		kit.box(Vector3(0.006, 0.012, 0.001), Vector3(-0.045 + i * 0.01, -area.y * 0.52, 0.0018), "#d8a93c", 0.0, Vector3.ZERO, ModelKit.Look.METAL)


## The patient. Its lid leans on the board behind it.
func _open_console(kit: ModelKit) -> void:
	kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(4)), Vector3(-0.3, TOP + 0.003, 0.05))
	kit.box(Vector3(0.4, 0.012, 0.29), Vector3(0, 0.008, 0), HomeSystems.CREAM, 0.004)
	for wall: Array in [[Vector3(0.4, 0.035, 0.008), Vector3(0, 0.024, 0.141)], [Vector3(0.4, 0.05, 0.008), Vector3(0, 0.031, -0.141)]]:
		kit.box(wall[0], wall[1], HomeSystems.CREAM, 0.003)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.014, 0.05, 0.29), Vector3(side * 0.204, 0.029, 0), HomeSystems.BROWN, 0.004, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.34, 0.003, 0.22), Vector3(0, 0.018, 0), "#1d6b3f")
	var flat := kit.place
	kit.place = flat * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.06, 0.018, 0.0))
	_chips(kit, 5, Vector2(0.2, 0.2))
	kit.place = flat
	kit.box(Vector3(0.09, 0.03, 0.07), Vector3(0.105, 0.034, -0.03), "#aeb3b8", 0.002, Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(0.13, 0.026, 0.022), Vector3(-0.06, 0.032, -0.085), "#17181a", 0.002)
	kit.cable([Vector3(0.14, 0.03, 0.05), Vector3(0.2, 0.1, 0.09), Vector3(0.29, 0.03, 0.1), Vector3(0.38, 0.012, 0.02)], 0.0022, "#c22b2f")
	kit.cable([Vector3(0.12, 0.03, 0.06), Vector3(0.19, 0.08, 0.12), Vector3(0.28, 0.02, 0.12), Vector3(0.38, 0.012, 0.04)], 0.0022, "#17181a")
	kit.place = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(68)), Vector3(-0.42, TOP + 0.155, -0.165))
	HomeSystems.halfmoon(kit)


func _soldering(kit: ModelKit) -> void:
	kit.place = Transform3D(Basis.IDENTITY, Vector3(-0.68, TOP, 0.06))
	kit.box(Vector3(0.09, 0.012, 0.13), Vector3(0, 0.006, 0), "#2a2c31", 0.004)
	var coil: Array[Vector3] = [] # The spring that holds the iron.
	for i: int in 61:
		var turn := TAU * i / 10.0
		coil.append(Vector3(cos(turn) * 0.019, 0.05 + i * 0.0009 + sin(turn) * 0.019, 0.03 - i * 0.0014))
	kit.tube(coil, 0.0016, "#c9cdd2", ModelKit.Look.METAL, 5)
	kit.rod(0.0105, 0.12, Vector3(0, 0.108, -0.09), "#d8862c", Vector3(-57, 0, 0), ModelKit.Look.GLOSS, 0.013, 12)
	kit.rod(0.005, 0.09, Vector3(0, 0.052, 0.0), "#c9cdd2", Vector3(-57, 0, 0), ModelKit.Look.METAL, -1.0, 10)
	kit.box(Vector3(0.05, 0.012, 0.035), Vector3(0, 0.017, 0.045), "#d9c24a", 0.004) # Damp sponge.
	kit.lathe([Vector2(0.03, 0), Vector2(0.03, 0.004), Vector2(0.02, 0.006), Vector2(0.02, 0.03), Vector2(0.03, 0.032), Vector2(0.03, 0.036), Vector2(0, 0.036)], Vector3(-0.11, 0, 0.03),
			"#d8dadd", Vector3.ZERO, ModelKit.Look.METAL)


func _meter(kit: ModelKit) -> void:
	kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(-8)), Vector3(0.36, TOP, 0.1))
	kit.box(Vector3(0.095, 0.036, 0.16), Vector3(0, 0.02, 0), "#d8b23c", 0.009)
	kit.box(Vector3(0.075, 0.004, 0.046), Vector3(0, 0.0385, -0.045), "#9db59a", 0.0015, Vector3.ZERO, ModelKit.Look.GLOSS)
	for i: int in 3:
		kit.box(Vector3(0.01, 0.001, 0.022), Vector3(-0.018 + i * 0.018, 0.041, -0.045), "#1c241c")
	kit.rod(0.021, 0.008, Vector3(0, 0.041, 0.02), "#17181a", Vector3.ZERO, ModelKit.Look.GLOSS, 0.018, 20)
	kit.box(Vector3(0.004, 0.003, 0.03), Vector3(0, 0.046, 0.02), "#e6dfcb", 0.0, Vector3(0, 35, 0))
	for x: float in [-0.02, 0.02]:
		kit.rod(0.006, 0.006, Vector3(x, 0.04, 0.062), "#c22b2f" if x < 0 else "#17181a", Vector3.ZERO, ModelKit.Look.GLOSS, -1.0, 12)


## Open bins of small parts, sorted by someone patient.
func _bins(kit: ModelKit) -> void:
	kit.place = Transform3D(Basis.IDENTITY, Vector3(0.86, TOP, 0.09))
	var random := RandomNumberGenerator.new()
	random.seed = 8
	for i: int in 6:
		var at := Vector3(-0.22 + (i % 3) * 0.13, 0, -0.045 + (i / 3) * 0.11)
		var color: String = ["#2f6fc0", "#c22b2f", "#e8b04a"][(i * 2) % 3]
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.004, 0.045, 0.1), at + Vector3(side * 0.058, 0.0225, 0), color)
			kit.box(Vector3(0.12, 0.045 if side < 0 else 0.028, 0.004), at + Vector3(0, 0.0225 if side < 0 else 0.014, side * 0.048), color)
		kit.box(Vector3(0.112, 0.004, 0.092), at + Vector3(0, 0.003, 0), color)
		for piece: int in 14:
			var spot := at + Vector3(random.randf_range(-0.045, 0.045), 0.009 + random.randf() * 0.012, random.randf_range(-0.036, 0.036))
			var turn := Vector3(random.randf() * 60, random.randf() * 360, 0)
			match i % 3:
				0:
					kit.rod(0.0095, 0.009, spot, ["#c22b2f", "#e8b04a", "#e6dfcb", "#3f8a4a"][piece % 4], turn, ModelKit.Look.GLOSS, 0.008, 10)
				1:
					kit.box(Vector3(0.024, 0.007, 0.01), spot, "#141416", 0.0, turn)
				2:
					kit.rod(0.003, 0.018, spot, ["#c9cdd2", "#c98a3a"][piece % 2], turn + Vector3(90, 0, 0), ModelKit.Look.METAL, -1.0, 6)


func _arm(kit: ModelKit) -> void:
	kit.place = Transform3D.IDENTITY
	var color := "#b23a2c"
	kit.lathe([Vector2(0.05, 0), Vector2(0.05, 0.012), Vector2(0.018, 0.022), Vector2(0.012, 0.05), Vector2(0, 0.05)], Vector3(-0.02, TOP, -0.13), color, Vector3.ZERO, ModelKit.Look.GLOSS)
	var bend := Vector3(0.1, TOP + 0.33, -0.12)
	var head := Vector3(-0.2, TOP + 0.535, 0.045)
	for gap: float in [-0.012, 0.012]:
		kit.tube([Vector3(-0.02 + gap, TOP + 0.045, -0.13), bend + Vector3(gap, 0, 0)], 0.0045, "#c9cdd2", ModelKit.Look.METAL)
		kit.tube([bend + Vector3(0, gap, 0), head + Vector3(0, gap, 0)], 0.0045, "#c9cdd2", ModelKit.Look.METAL)
	kit.rod(0.014, 0.036, bend, color, Vector3(90, 0, 0), ModelKit.Look.GLOSS)
	kit.lathe([Vector2(0.056, 0), Vector2(0.052, 0.03), Vector2(0.026, 0.062), Vector2(0.018, 0.09), Vector2(0, 0.094)], Vector3(-0.22, TOP + 0.45, 0.06), color, Vector3.ZERO,
			ModelKit.Look.GLOSS, 22)
