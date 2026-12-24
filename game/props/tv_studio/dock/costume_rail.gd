extends AtticRoller
## The rolling costume rail: the puppets' clothes again, in grown-up sizes. They
## swing when the rail is pushed and flap when the wind machine is on.

const HIGH := 1.62

var _clothes: Array[Node3D] = []
var _swing := 0.0
var _wind := 0.0
var _time := 0.0


func _ready() -> void:
	super()
	add_to_group(&"tv_wind")
	var looks: Array[Array] = [
		["coat", "#d8a52c r0.35", "#c79222 r0.35"], ["coat", "#1c2c52 r0.8", "#c9652a r0.7"], ["shirt", "#2f6f73 r0.95", "#c79a3a r0.4"],
		["gown", "#1f3064 r0.85", "#f0cf7a r0.5"], ["shirt", "#a8482c r0.9", "#e2d8c2 r0.7"], ["coat", "#8a7a5c r0.9", "#4a3a28 r0.6"], ["gown", "#d9cfb8 r0.95", "#c9652a r0.6"],
	]
	for i: int in looks.size():
		var node := pivot(Vector3(-0.6 + i * 0.2, HIGH, 0))
		_garment(node, looks[i][0], looks[i][1], looks[i][2])
		_clothes.append(node)
	handle("Brush along the costumes", Vector3(1.3, 0.7, 0.4), Vector3(0, 1.15, 0), func(_by: Player) -> void:
		_swing = 1.0
		sound("tv_attic_curtain", Vector3.UP, -12.0, 1.4)).name = "Brush"


func wind(amount: float) -> void:
	_wind = amount


func _moved() -> void:
	_swing = 1.0


func _process(delta: float) -> void:
	_swing = maxf(_swing - delta * 0.4, 0.0)
	if _swing <= 0.0 and _wind <= 0.0:
		return
	_time += delta
	for i: int in _clothes.size():
		_clothes[i].rotation.x = sin(_time * 4.2 + i * 0.7) * 0.16 * _swing + _wind * (0.22 + 0.1 * sin(_time * 7.0 + i * 1.9))
		_clothes[i].rotation.y = sin(_time * 3.1 + i) * 0.12 * maxf(_swing, _wind)


## Clothes hang edge-on to the rail, so their width runs along Z.
func _garment(node: Node3D, cut: String, paint: String, trim: String) -> void:
	AtticKit.tube(node, [Vector3(0, 0.0, 0.02), Vector3(0, 0.02, 0), Vector3(0, 0.0, -0.02), Vector3(0, -0.05, 0)], 0.003, "steel", 5)
	AtticKit.tube(node, [Vector3(0, -0.1, -0.2), Vector3(0, -0.05, 0), Vector3(0, -0.1, 0.2)], 0.008, "wood", 6)
	var long: float = {"coat": 0.95, "shirt": 0.62, "gown": 1.15}[cut]
	var hem: float = {"coat": 0.24, "shirt": 0.2, "gown": 0.3}[cut]
	AtticKit.lathe(node, [Vector2(hem, -long), Vector2(hem * 0.98, -long + 0.02), Vector2(0.19, -0.5), Vector2(0.215, -0.2), Vector2(0.2, -0.12), Vector2(0.09, -0.065), Vector2(0.06, -0.04)], Vector3.ZERO, paint, Vector3.ZERO, 18, Vector2(0.3, 1.0))
	for side: float in [-1.0, 1.0]:
		var wide := 0.5 if cut != "gown" else 0.34
		AtticKit.lathe(node, [Vector2(0.052, -wide), Vector2(0.056, -wide + 0.02), Vector2(0.06, -0.06), Vector2(0.03, 0.0)], Vector3(0, -0.12, side * 0.2), paint, Vector3(side * -0.14, 0, 0), 12, Vector2(0.7, 1.0))
		AtticKit.lathe(node, [Vector2(0.056, 0), Vector2(0.06, 0.005), Vector2(0.06, 0.05), Vector2(0.056, 0.055)], Vector3(0, -0.12 - wide * 0.96, side * (0.2 + wide * 0.13)), trim, Vector3(side * -0.14, 0, 0), 12, Vector2(0.72, 1.0))
	if cut == "gown":
		for i: int in 12:
			var y := -0.3 - i * 0.068
			AtticKit.cut(node, AtticKit.star(0.022), 0.004, Vector3(0.066 + i * 0.0014, y, sin(i * 2.4) * 0.12), trim, Vector3(0, PI / 2.0, 0))
	else:
		for i: int in 4:
			AtticKit.ball(node, Vector3.ONE * 0.018, Vector3(0.066, -0.24 - i * 0.1, 0.0), trim, Vector3.ZERO, 8)
	AtticKit.fuse(node)
