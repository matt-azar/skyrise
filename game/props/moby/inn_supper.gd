class_name MobyInnSupper
extends Prop
## "Supper'll be ready directly." Meat, potatoes, dumplings and scalding tea, by two
## candles in winding sheets. Too many dumplings give bad dreams upstairs.

const TOP := 0.777
const BOWL := Vector3(0.17, TOP, 0.0)
const FULL := 9
const TOO_MANY := 7

var eaten := 0
var left := FULL
var cups := 0

var _dumplings: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.15, 0.055), Vector2(0.165, 0.08), Vector2(0.15, 0.076), Vector2(0.085, 0.012), Vector2(0, 0.012)], BOWL, "#8b8d8c r0.4 m0.6")
	for i: int in FULL:
		var ring := 0 if i == 8 else 1
		var a := i * TAU / 5.0 if i < 5 else i * TAU / 3.0
		var out := (0.085 if i < 5 else 0.045) * ring
		var one := MobyInnParts.add(self, "dumpling", BOWL + Vector3(cos(a) * out, 0.03 if i < 5 else (0.06 if i < 8 else 0.095), sin(a) * out))
		one.rotation.y = i * 1.9
		one.scale = Vector3.ONE * 1.35
		_dumplings.append(one)
	MobyMess.lay(self, [Vector4(-1.05, TOP, 0.26, 0), Vector4(-0.25, TOP, 0.27, 0), Vector4(0.6, TOP, 0.26, 0), Vector4(-1.05, TOP, -0.27, 180), Vector4(-0.3, TOP, -0.27, 180), Vector4(0.62, TOP, -0.26, 180)], 0.15)
	var potatoes: Array[Transform3D] = []
	for i: int in 9:
		var out := 0.0 if i == 8 else 0.082 if i < 6 else 0.036
		var a := i * TAU / (6.0 if i < 6 else 2.0) + 0.3
		potatoes.append(Transform3D(Basis.from_euler(Vector3(0.3 * sin(i * 4.0), i * 2.3, 0.3 * cos(i * 3.0))), Vector3(-0.68 + cos(a) * out, TOP + (0.018 if i < 6 else 0.045 if i < 8 else 0.078), 0.02 + sin(a) * out)))
	add_child(MobyMess.several("potato", potatoes))
	_steam(BOWL + Vector3(0, 0.16, 0), Vector2(0.3, 0.4))
	handle("Take a dumpling", Vector3(0.34, 0.2, 0.34), BOWL + Vector3(0, 0.09, 0), _on_dumpling)
	# Tea, at every place
	for at: Array in [[-1.05, 0.26], [-0.25, 0.27], [0.60, 0.26], [-1.05, -0.27], [-0.30, -0.27], [0.62, -0.26]]:
		var side := signf(float(at[1]))
		var cup := Vector3(float(at[0]) + 0.17 * side, TOP, float(at[1]) - 0.12 * side)
		part(HotelParts.shared("moby_inn_cup", func() -> Array:
			return [HotelParts.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.026, 0.006), Vector2(0.040, 0.05), Vector2(0.043, 0.065), Vector2(0.039, 0.064), Vector2(0.034, 0.05), Vector2(0, 0.05)] as Array[Vector2], 0, 0, 0, "#b9b5a4 r0.35"), HotelParts.cylinder(0.070, 0.002, 0, 0.052, 0, "#3a1f0e r0.1"), HotelParts.tube([Vector3(0.036, 0.055, 0), Vector3(0.06, 0.05, 0), Vector3(0.056, 0.022, 0), Vector3(0.032, 0.018, 0)] as Array[Vector3], 0.004, "#b9b5a4 r0.35")]), cup)
		if at[0] != 0.62:
			_steam(cup + Vector3(0, 0.12, 0), Vector2(0.09, 0.16))
		handle("Drink the tea", Vector3(0.12, 0.12, 0.12), cup + Vector3(0, 0.05, 0), _on_tea)
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.095, 0.03), Vector2(0.10, 0.08), Vector2(0.06, 0.125), Vector2(0.045, 0.13), Vector2(0.02, 0.15), Vector2(0.014, 0.17), Vector2(0, 0.172)], Vector3(1.35, TOP, 0.05), MobyInnParts.PEWTER)
	tube([Vector3(1.26, TOP + 0.05, 0.05), Vector3(1.20, TOP + 0.08, 0.05), Vector3(1.17, TOP + 0.13, 0.05)], 0.010, MobyInnParts.PEWTER)
	tube([Vector3(1.44, TOP + 0.10, 0.05), Vector3(1.50, TOP + 0.11, 0.05), Vector3(1.50, TOP + 0.05, 0.05), Vector3(1.44, TOP + 0.03, 0.05)], 0.007, "#2a1c12 r0.6")
	# "Two dismal tallow candles, each in a winding sheet"
	for x: float in [-0.32, 0.68]:
		var candle := HotelCandle.new()
		candle.tall = true
		candle.lit = true
		candle.position = Vector3(x, TOP - 0.02, 0.0)
		add_child(candle)
		candle.remove_from_group(FloorManager.PERSIST)
		lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.018, 0.016), Vector2(0.016, 0.06), Vector2(0, 0.06)], Vector3(x, TOP, 0), MobyInnParts.PEWTER)
		for i: int in 5: # Tallow run down the side, which means a death to anyone who is asked
			var a := i * 1.31 + x
			tube([Vector3(x + cos(a) * 0.011, TOP + 0.215, sin(a) * 0.011), Vector3(x + cos(a) * 0.017, TOP + 0.13 - i * 0.012, sin(a) * 0.017), Vector3(x + cos(a) * 0.020, TOP + 0.07 + (i % 2) * 0.02, sin(a) * 0.020)], 0.0045, "#efe6cc r0.6")
	# The head of the table
	part(HotelParts.shared("moby_inn_board", func() -> Array: return [HotelParts.box(0.30, 0.02, 0.22, 0, 0, 0, "#5a3a20 r0.7", 0.006)]), Vector3(-1.52, TOP, 0))
	MobyInnParts.add(self, "steak", Vector3(-1.55, TOP + 0.02, -0.03))
	MobyInnParts.add(self, "steak", Vector3(-1.48, TOP + 0.03, 0.04)).rotation.y = 0.9
	for i: int in 3:
		var groove := box(Vector3(0.75 - i * 0.12, 0.0015, 0.004), Vector3(-1.0 + i * 0.05, TOP + 0.0008, -0.10 + i * 0.035), "#d1a873 r1")
		groove.rotation.y = 0.10 + i * 0.05
	handle("Look at the steaks", Vector3(0.34, 0.1, 0.28), Vector3(-1.52, TOP + 0.05, 0), func(_player: Player) -> void:
		Captions.say(self, "“He eats nothing but steaks, and he likes ’em rare.” The grooves in the table come this way. Somebody helps himself with a harpoon."))
	handle("Take a potato", Vector3(0.3, 0.16, 0.3), Vector3(-0.68, TOP + 0.08, 0.02), func(_player: Player) -> void:
		sound("moby_inn_chew", BOWL, -9.0, 0.9)
		Captions.say(self, "Hot all the way through. You hold it a while first."))


func capture() -> Variant:
	return {"eaten": eaten, "left": left, "cups": cups}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	eaten = int(saved.get("eaten", 0))
	left = int(saved.get("left", FULL))
	cups = int(saved.get("cups", 0))
	_show()


func _steam(at: Vector3, size: Vector2) -> void:
	var card := QuadMesh.new()
	card.size = size
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/hotel/hotel_steam.gdshader") as Shader
	card.material = look
	var node := part(card, at + Vector3(0, size.y * 0.2, 0))
	node.visibility_range_end = 9.0


func _on_dumpling(_player: Player) -> void:
	if left <= 0:
		left = FULL
		sound("moby_inn_plate", BOWL, -8.0)
		Captions.say(self, "You turn round, and the bowl is full. Nobody came in.")
		_show()
		return
	left -= 1
	eaten += 1
	MobyInnParts.tally(self, "dumplings", 1)
	sound("moby_inn_chew", BOWL, -7.0, randf_range(0.95, 1.05))
	_show()
	if eaten == 1:
		Captions.say(self, "“Good heavens! dumplings for supper!”")
	elif eaten == 4:
		Captions.say(self, "You are addressing yourself to them “in a most direful manner.”")
	elif eaten == TOO_MANY:
		Captions.say(self, "“You’ll have the nightmare to a dead sartainty.”")


func _on_tea(_player: Player) -> void:
	cups += 1
	sound("slurp", Vector3(0, TOP, 0), -9.0)
	Captions.say(self, "“Cups of scalding tea with our half frozen fingers.”" if cups % 2 == 1 else "It is more use held than drunk.")


func _show() -> void:
	for i: int in FULL:
		_dumplings[i].visible = i < left
