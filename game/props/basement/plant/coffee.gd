extends Prop
## An enamel pot on a hot plate, and mugs. It goes cold with the power.

var _basement: Basement
var _glow: MeshInstance3D
var _steam: CPUParticles3D
var _shown: MeshInstance3D


func _ready() -> void:
	_basement = Basement.of(self)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.28, 0.06, 0.26), 0.01, Vector3(0, 0.03, 0), PlantKit.BLACK)
	made.lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.1, 0.03), Vector2(0.07, 0.17), Vector2(0.075, 0.18), Vector2(0.02, 0.22), Vector2(0.02, 0.24), Vector2(0, 0.245)], Vector3(0, 0.07, 0), "#24465c r0.2")
	made.tube([Vector3(0.085, 0.12, 0), Vector3(0.14, 0.19, 0), Vector3(0.16, 0.25, 0)], 0.014, "#24465c r0.2")
	made.tube([Vector3(-0.075, 0.23, 0), Vector3(-0.15, 0.21, 0), Vector3(-0.14, 0.12, 0), Vector3(-0.09, 0.1, 0)], 0.009, PlantKit.BLACK)
	for i: int in 2:
		_mug_shape(made, Vector3(0.32 + i * 0.12, 0, -0.06 + i * 0.09))
	part(made.build(), Vector3.ZERO)
	var one := BowlingAssembly.new()
	_mug_shape(one, Vector3(0.28, 0, 0.1))
	_shown = part(one.build(), Vector3.ZERO)
	_glow = cylinder(0.105, 0.012, Vector3(0, 0.064, 0), "#ff5a24 r0.5 g1.6")
	_steam = PlantKit.steam(self, Vector3(0.16, 0.36, 0), Vector3.UP, 7, 0.35)
	_steam.scale_amount_min = 0.12
	_steam.scale_amount_max = 0.3
	_steam.color = Color(1, 1, 1, 0.4)
	_basement.power_changed.connect(_show)
	_show(_basement.power())
	handle("Pour some coffee", Vector3(0.66, 0.4, 0.36), Vector3(0.14, 0.18, 0), _on_used)


static func _mug_shape(made: BowlingAssembly, at: Vector3) -> void:
	made.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.04, 0.085), Vector2(0.036, 0.085), Vector2(0.034, 0.07), Vector2(0, 0.07)], at, "#e6e2d4 r0.25")
	made.tube([at + Vector3(0.038, 0.07, 0), at + Vector3(0.068, 0.055, 0), at + Vector3(0.038, 0.02, 0)], 0.005, "#e6e2d4 r0.25", 6)


func _show(on: bool) -> void:
	_glow.material_override = null if on else Blocks.material(PlantKit.BLACK)
	_steam.emitting = on


func _on_used(player: Player) -> void:
	if Hands.has(self, "plant_mug"):
		var old := Hands.carried(self)
		old.data["sips"] = 0
	var item := Held.new(&"plant_mug", "Mug of coffee" if _basement.power() else "Mug of cold coffee", Vector3(0.09, 0.09, 0.09))
	var made := BowlingAssembly.new()
	_mug_shape(made, Vector3.ZERO)
	made.cylinder(0.035, 0.002, Vector3(0, 0.072, 0), "#1d0f08 r0.15")
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	item.add_child(node)
	item.verb = "Drink"
	item.data = {"sips": 4, "hot": _basement.power()}
	item.on_use = func(by: Player) -> void:
		if int(item.data.sips) <= 0:
			Captions.say(by, "Empty.")
			return
		item.data.sips -= 1
		Sounds.play(by, "bowling_bar_sip", Vector3.UP * 1.5, -12.0)
		if int(item.data.sips) == 3:
			Captions.say(by, "Strong enough to hold a wrench." if item.data.hot else "Cold, and still strong.")
		elif int(item.data.sips) == 0:
			item.title = "Empty mug"
			Hands.of(by).describe()
	sound("hotel_pour", Vector3(0.2, 0.1, 0), -10.0, 0.9)
	if Hands.has(self, "plant_mug"):
		Hands.of(player).discard()
	Hands.of(player).take(item)
