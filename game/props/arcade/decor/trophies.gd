extends Prop
## Tournament cups on glass shelves. Every one is for the same player.

const GOLD := "#d9a93f"
const SILVER := "#c3c9cf"
const BRONZE := "#b0713c"
const STONE := "#17161c"


func _ready() -> void:
	var kit := ModelKit.new()
	_cup(kit, Vector3(0, 1.363, -0.01), 1.25, GOLD)
	_star(kit, Vector3(-0.36, 1.363, 0), 1.0, SILVER)
	_joystick(kit, Vector3(0.36, 1.363, 0), 1.0, GOLD)
	_joystick(kit, Vector3(-0.36, 0.883, 0), 1.15, SILVER)
	_cup(kit, Vector3(-0.02, 0.883, -0.02), 0.95, SILVER)
	_cup(kit, Vector3(0.34, 0.883, 0), 0.8, BRONZE)
	_star(kit, Vector3(-0.28, 0.403, 0), 1.2, GOLD)
	_cup(kit, Vector3(0.24, 0.403, -0.01), 1.05, GOLD)
	kit.finish(self)
	var plate := Document.new()
	plate.name = "Plate"
	plate.text = "arcade_decor/trophies"
	plate.lying = false
	plate.position = Vector3(0, 0.2, 0.166)
	add_child(plate)
	lamp(Vector3(-0.3, 1.2, 0.6), Color("ffdca8"), 0.8, 1.7)
	lamp(Vector3(0.35, 1.72, 0.5), Color("ffdca8"), 0.7, 1.5)
	handle("Ring the cup", Vector3(0.22, 0.4, 0.18), Vector3(0, 1.56, 0), func(_player: Player) -> void:
		sound("museum_off_glass", Vector3(0, 1.6, 0), -4.0, 0.8)
		Captions.say(self, "It hums for longer than it should."))


func _foot(kit: ModelKit, high: float) -> void:
	kit.box(Vector3(0.11, high, 0.11), Vector3(0, high / 2.0, 0), STONE, 0.004, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.075, high * 0.5, 0.002), Vector3(0, high * 0.5, 0.0555), GOLD, 0.0, Vector3.ZERO, ModelKit.Look.METAL)
	for i: int in 3:
		kit.box(Vector3(0.018 - absf(i - 1) * 0.004, 0.0035, 0.001), Vector3((i - 1) * 0.02, high * 0.55, 0.057), "#3a2c10")


func _cup(kit: ModelKit, at: Vector3, size: float, metal: String) -> void:
	kit.place = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	_foot(kit, 0.055)
	kit.lathe([Vector2(0.036, 0), Vector2(0.034, 0.008), Vector2(0.016, 0.02), Vector2(0.0095, 0.045), Vector2(0.017, 0.056), Vector2(0.0095, 0.067), Vector2(0.02, 0.08),
			Vector2(0.044, 0.102), Vector2(0.056, 0.14), Vector2(0.06, 0.185), Vector2(0.065, 0.19), Vector2(0.061, 0.193), Vector2(0.056, 0.185), Vector2(0.045, 0.12), Vector2(0, 0.105)],
			Vector3(0, 0.055, 0), metal, Vector3.ZERO, ModelKit.Look.METAL, 24)
	for side: float in [-1.0, 1.0]:
		kit.cable([Vector3(side * 0.057, 0.232, 0), Vector3(side * 0.094, 0.238, 0), Vector3(side * 0.09, 0.19, 0), Vector3(side * 0.05, 0.165, 0)], 0.005, metal, ModelKit.Look.METAL)
	kit.place = Transform3D.IDENTITY


func _star(kit: ModelKit, at: Vector3, size: float, metal: String) -> void:
	kit.place = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	_foot(kit, 0.07)
	kit.rod(0.012, 0.09, Vector3(0, 0.115, 0), metal, Vector3.ZERO, ModelKit.Look.METAL, 0.006)
	var points: Array[Vector2] = []
	for i: int in 10:
		points.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.062 if i % 2 == 0 else 0.027))
	kit.cut(points, 0.014, Vector3(0, 0.212, 0), metal, Vector3.ZERO, ModelKit.Look.METAL)
	kit.ring(0.066, 0.004, Vector3(0, 0.212, 0), metal, Vector3(90, 0, 0), ModelKit.Look.METAL)
	kit.place = Transform3D.IDENTITY


func _joystick(kit: ModelKit, at: Vector3, size: float, metal: String) -> void:
	kit.place = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	_foot(kit, 0.065)
	kit.lathe([Vector2(0.04, 0), Vector2(0.038, 0.012), Vector2(0.022, 0.022), Vector2(0.008, 0.028)], Vector3(0, 0.065, 0), metal, Vector3.ZERO, ModelKit.Look.METAL, 20)
	kit.rod(0.0075, 0.1, Vector3(0.008, 0.135, 0), metal, Vector3(0, 0, -9), ModelKit.Look.METAL)
	kit.ball(Vector3.ONE * 0.048, Vector3(0.018, 0.198, 0), metal, Vector3.ZERO, ModelKit.Look.METAL, 20)
	kit.place = Transform3D.IDENTITY
