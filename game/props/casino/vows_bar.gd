extends CasinoVowsProp
## The suite's bar. Three decanters, one glass, and names for whatever comes of it.

const TOP := 1.07
const POURS: Array[Array] = [["Rye", "#9a4a16 r0.1", Color("a8541c")], ["Orange", "#d8761e r0.1", Color("e88a28")], ["Blue", "#1c62a0 r0.1", Color("2a7ec0")]]
## What three measures make, by how many of each: rye, orange, blue.
const DRINKS: Dictionary[String, String] = {
	"300": "Three Ryes|That's not a drink. That's a decision.", "030": "An Orange, Mostly|Breakfast, in Nevada.", "003": "Deep Space|It tastes the way the pool looks.",
	"210": "The Apogee|The house drink of the highest room. Farthest point from the ground.", "201": "The Cold Front|It arrives from the north and stays all evening.", "120": "Sunrise at Nine Miles|Sweet, then not.",
	"021": "Green Light|Two wrongs, one color.", "102": "Midnight Show|Best had sitting down.", "012": "The Lagoon|There ought to be an umbrella.", "111": "The Even Break|One of each. The only fair thing in the house.",
}

var _glass: Array[int] = [0, 0, 0]
var _drink: MeshInstance3D
var _tumbler: Node3D
var _take: Interactable
var _ice := false
var _cubes: Node3D


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	var paints: Array[String] = ["#1f5a3a r0.1", "#7a3a14 r0.1", "#12595c r0.1", "#8e2630 r0.1", "#d9a441 r0.1", "#e8e4d8 r0.1", "#3a1730 r0.1"]
	for shelf: int in 2:
		for i: int in 11:
			if (i + shelf * 2) % 5 == 4:
				continue
			var tall := 0.2 + 0.05 * ((i * 3 + shelf) % 4) / 3.0
			var at := Vector3(-1.08 + i * 0.216, 1.576 + shelf * 0.4, -0.12)
			var wide := 0.034 + 0.01 * ((i * 7 + shelf) % 3) / 2.0
			part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(wide, 0), Vector2(wide, tall * 0.6), Vector2(0.013, tall * 0.78), Vector2(0.013, tall), Vector2(0, tall)]), Blocks.material(paints[(i * 3 + shelf) % 7]), 12), at, still)
			cylinder(0.0145, 0.02, at + Vector3(0, tall, 0), GOLD, still)
			cylinder(wide + 0.0008, tall * 0.26, at + Vector3(0, tall * 0.32, 0), "#f3ead2 r0.8", still)
	for i: int in 5: # Glasses, upside down on a tray.
		lathe([Vector2(0.034, 0), Vector2(0.036, 0.002), Vector2(0.031, 0.08), Vector2(0, 0.082)], Vector3(0.78 + (i % 3) * 0.085, TOP + 0.012, -0.05 + (i / 3) * 0.09), "#d9f3ee r0.05 a0.35", still)
	rounded(Vector3(0.3, 0.012, 0.24), 0.005, Vector3(0.865, TOP + 0.006, 0.0), BRASS, still)
	for i: int in 3:
		var at := Vector3(-0.75 + i * 0.26, TOP, 0.04)
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.066, 0.03), Vector2(0.05, 0.11), Vector2(0.018, 0.15), Vector2(0.018, 0.19), Vector2(0.026, 0.2), Vector2(0, 0.2)]), Blocks.material(POURS[i][1]), 18), at, still)
		ball(0.026, at + Vector3(0, 0.222, 0), "#d9f3ee r0.05", still)
		box(Vector3(0.06, 0.024, 0.002), at + Vector3(0, 0.07, 0.0625), GOLD, still)
		words(String(POURS[i][0]).to_upper(), 0.016, at + Vector3(0, 0.07, 0.064), Color("17130f"), "sign").visibility_range_end = 5.0
		handle("Pour %s" % String(POURS[i][0]).to_lower(), Vector3(0.16, 0.3, 0.2), at + Vector3(0, 0.13, 0), func(_player: Player) -> void: pour(i))
	lathe([Vector2(0.07, 0), Vector2(0.09, 0.02), Vector2(0.1, 0.14), Vector2(0.094, 0.14), Vector2(0.08, 0.1), Vector2(0, 0.1)], Vector3(0.45, TOP, 0.02), "chrome", still)
	for i: int in 9:
		var cube := rounded(Vector3.ONE * 0.034, 0.006, Vector3(0.45 + cos(i * 2.4) * 0.05, TOP + 0.115 + (i % 3) * 0.008, 0.02 + sin(i * 2.4) * 0.05), "#e6f6f8 r0.05", still)
		cube.rotation = Vector3(i, i * 2.0, i * 3.0)
	merge_parts(still)
	handle("Drop in some ice", Vector3(0.24, 0.24, 0.24), Vector3(0.45, TOP + 0.1, 0.02), func(_player: Player) -> void: add_ice())
	_tumbler = pivot(Vector3(0.12, TOP, 0.1))
	_drink = _fill_glass(_tumbler)
	_cubes = _tumbler.get_node(^"Ice") as Node3D
	_take = handle("Take the glass", Vector3(0.14, 0.18, 0.14), Vector3(0.12, TOP + 0.07, 0.1), take)
	_show()


## A tumbler with its drink. The drink's own mesh is returned, to color and to lower.
func _fill_glass(at: Node3D) -> MeshInstance3D:
	lathe([Vector2(0, 0.0), Vector2(0.034, 0), Vector2(0.04, 0.095), Vector2(0.037, 0.095), Vector2(0.031, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#d9f3ee r0.05 a0.3", at)
	var drink := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.03, 0), Vector2(0.034, 0.066), Vector2(0, 0.066)]), null, 16), Vector3(0, 0.013, 0), at)
	var ice := pivot(Vector3(0, 0.06, 0), at)
	ice.name = "Ice"
	for i: int in 2:
		var cube := rounded(Vector3.ONE * 0.026, 0.005, Vector3(-0.012 + i * 0.022, i * 0.008, 0.006 - i * 0.012), "#e6f6f8 r0.05 a0.6", ice)
		cube.rotation = Vector3(i + 0.4, i * 2.0, 0.5)
	return drink


func capture() -> Variant:
	return [_glass, _ice]


func restore(state: Variant) -> void:
	for i: int in 3:
		_glass[i] = int(state[0][i])
	_ice = bool(state[1])
	_show()


func measures() -> int:
	return _glass[0] + _glass[1] + _glass[2]


func pour(which: int) -> void:
	if measures() >= 3:
		Captions.say(self, "It's full. Somebody ought to drink it.", 2.5)
		return
	_glass[which] += 1
	sound("hotel_pour", _tumbler.position, -8.0, 1.0 + measures() * 0.08)
	_show()
	if measures() == 3:
		Captions.say(self, "%s. %s" % [_name(), DRINKS[_code()].get_slice("|", 1)], 4.5)


func add_ice() -> void:
	_ice = true
	sound("ice", _tumbler.position, -8.0)
	_show()


func _code() -> String:
	return "%d%d%d" % [_glass[0], _glass[1], _glass[2]]


func _name() -> String:
	return DRINKS[_code()].get_slice("|", 0) if measures() == 3 else "Short drink"


func _tint() -> Material:
	var mixed := Color(0, 0, 0)
	for i: int in 3:
		mixed += (POURS[i][2] as Color) * (float(_glass[i]) / maxi(measures(), 1))
	return Blocks.material("#%s r0.08 g0.15" % Color(mixed, 1.0).to_html(false))


func _show() -> void:
	_drink.visible = measures() > 0
	_drink.scale.y = measures() / 3.0
	_drink.material_override = _tint()
	_cubes.visible = _ice
	_cubes.position.y = maxf(0.02 + measures() * 0.02, 0.026)
	_take.enabled = measures() > 0
	_take.collision_layer = Interactable.LAYER if measures() > 0 else 0


func take(player: Player) -> void:
	if measures() == 0:
		return
	var held := Held.new(&"casino_vows_drink", _name(), Vector3(0.08, 0.1, 0.08))
	var drink := _fill_glass(held)
	drink.material_override = _tint()
	drink.scale.y = measures() / 3.0
	(held.get_node(^"Ice") as Node3D).visible = _ice
	(held.get_node(^"Ice") as Node3D).position.y = _cubes.position.y
	held.data["left"] = measures()
	held.verb = "Sip"
	held.on_use = func(by: Player) -> void:
		held.data.left = int(held.data.left) - 1
		drink.scale.y = maxf(float(held.data.left) / 3.0, 0.001)
		drink.visible = int(held.data.left) > 0
		Sounds.play(held, "bowling_bar_sip", Vector3.ZERO, -10.0)
		if int(held.data.left) <= 0:
			held.title = "Empty glass"
			held.verb = ""
			held.on_use = Callable()
			Captions.say(by, "Gone. The bar has already put out a clean glass.", 3.0)
		Hands.of(by).describe()
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0)), Vector3(0.18, -0.24, -0.42))
	_glass = [0, 0, 0]
	_ice = false
	_show()
	sound("hotel_glass", _tumbler.position, -10.0)
	Hands.of(player).take(held)
