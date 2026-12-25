class_name CasinoLoungeGlass
extends Node3D
## A glass from the Tail Light, which shows what is in it.

## Outside, then inside, from the foot up: radius, height.
const OUTSIDE: Dictionary[String, Array] = {
	"martini": [[0, 0], [0.036, 0], [0.036, 0.002], [0.0035, 0.008], [0.0035, 0.085], [0.058, 0.152]],
	"coupe": [[0, 0], [0.034, 0], [0.034, 0.002], [0.004, 0.008], [0.004, 0.078], [0.026, 0.088], [0.045, 0.108], [0.049, 0.13]],
	"rocks": [[0, 0], [0.037, 0], [0.041, 0.088]],
	"tall": [[0, 0], [0.028, 0], [0.032, 0.155]],
}
const INSIDE: Dictionary[String, Array] = {
	"martini": [[0.001, 0.088], [0.0555, 0.1505]],
	"coupe": [[0.001, 0.081], [0.024, 0.09], [0.043, 0.109], [0.047, 0.13]],
	"rocks": [[0.0345, 0.013], [0.039, 0.088]],
	"tall": [[0.0262, 0.011], [0.0302, 0.155]],
}

var kind := "rocks"
var level := 0.0
var drink := CasinoLoungeDrink.new()

var _liquid := MeshInstance3D.new()
var _tint := StandardMaterial3D.new()
var _ice: Array[MeshInstance3D] = []
var _garnish: Node3D


func _init(of_kind := "rocks") -> void:
	kind = of_kind
	drink.glass = kind
	HotelFood.mesh(self, Shapes.lathe(_points(OUTSIDE[kind]), HotelGlass.clear_glass(), 20))
	_tint.roughness = 0.08
	_tint.emission_enabled = true
	add_child(_liquid)


static func holding(what: CasinoLoungeDrink) -> CasinoLoungeGlass:
	var made := new(what.glass)
	made.drink = what
	made.refresh()
	return made


func height() -> float:
	return (OUTSIDE[kind][-1] as Array)[1]


func full() -> float:
	return float(CasinoLoungeDrink.data().glasses[kind].ounces)


## Draws what `drink` says. `left` is the part not yet drunk.
func refresh(left := 1.0) -> void:
	level = clampf(drink.volume() / full(), 0.0, 1.0) * left
	_tint.albedo_color = drink.color()
	_tint.emission = drink.color()
	_tint.emission_energy_multiplier = 0.9 if drink.is_a_perihelion() else 0.2
	var inside: Array = INSIDE[kind]
	var low: float = inside[0][1]
	var high: float = (inside[-1] as Array)[1] - 0.006
	var top := lerpf(low, high, pow(level, 0.5 if kind in ["martini", "coupe"] else 1.0))
	_liquid.visible = level > 0.004
	if _liquid.visible:
		var shape := PackedVector2Array([Vector2(0, low)])
		shape.append(Vector2(inside[0][0], low))
		for i: int in range(1, inside.size()):
			var under: Array = inside[i - 1]
			var over: Array = inside[i]
			if float(over[1]) < top:
				shape.append(Vector2(over[0], over[1]))
			else:
				shape.append(Vector2(lerpf(under[0], over[0], (top - float(under[1])) / (float(over[1]) - float(under[1]))), top))
				break
		shape.append(Vector2(0, top))
		_liquid.mesh = Shapes.lathe(shape, _tint, 20)
	if drink.ice and _ice.is_empty():
		for i: int in 4:
			var cube := HotelFood.soft(self, Vector3.ONE * (0.026 if kind != "tall" else 0.022), 0.004, Vector3.ZERO, "#e4f2f6 r0.06 a0.55")
			cube.rotation = Vector3(i * 0.9, i * 1.7, i * 0.5)
			_ice.append(cube)
	for i: int in _ice.size():
		_ice[i].position = Vector3(0.012 * (1 if i % 2 else -1), maxf(low + 0.015 + 0.022 * (i / 2), top - 0.012 - 0.02 * (1 - i / 2)), 0.01 * (1 if i < 2 else -1))
	if _garnish != null:
		_garnish.free()
		_garnish = null
	if not drink.garnish.is_empty():
		_garnish = HotelGlass.garnish("twist" if drink.garnish == "peel" else drink.garnish)
		_garnish.position = Vector3(float((inside[-1] as Array)[0]) * 0.8, height(), 0)
		add_child(_garnish)
	Blocks.light_from_probes(self)


## Puts the glass in the player's hand, to sip four times.
static func hand_over(player: Player, what: CasinoLoungeDrink, title: String, line: String) -> Held:
	var glass := holding(what)
	var held := Held.new(&"casino_drink", title, Vector3(0.09, glass.height(), 0.09))
	held.add_child(glass)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.4, 0)), Vector3(0.19, -0.27, -0.46))
	held.data = {"left": 4}
	held.verb = "Sip" if glass.level > 0.0 else ""
	held.on_use = func(by: Player) -> void:
		if int(held.data.left) <= 0:
			return
		held.data.left = int(held.data.left) - 1
		glass.refresh(float(held.data.left) / 4.0)
		Sounds.play(by.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -12.0)
		if int(held.data.left) == 3:
			Captions.say(by, line)
		elif int(held.data.left) == 0:
			held.title = "Empty glass"
			held.verb = ""
		Hands.of(by).describe()
	Hands.of(player).take(held)
	return held


static func _points(from: Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point: Array in from:
		made.append(Vector2(point[0], point[1]))
	return made
