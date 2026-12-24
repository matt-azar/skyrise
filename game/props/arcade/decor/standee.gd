extends Prop
## A cardboard pigeon keeper, life size, from a shop that is gone.

const BOARD := 0.012

var _card: Node3D
var _tween: Tween


func _ready() -> void:
	_card = pivot(Vector3(0, 0, -0.02))
	var kit := ModelKit.new()
	_draw_card(kit)
	kit.finish(_card)
	kit = ModelKit.new() # The folded leg behind it.
	kit.cut([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.03, 0.9), Vector2(-0.03, 0.9)], 0.006, Vector3(0, 0.0, -0.215), "#a9855a", Vector3(12, 0, 0))
	kit.box(Vector3(0.012, 0.02, 0.17), Vector3(0, 0.12, -0.1), "#97744c")
	kit.finish(_card)
	words("ROOFTOP KINGS", 0.105, Vector3(0, 0.19, 0.0345), Color("ffe08a"), "bold", _card)
	words("NOW LANDING ON YOUR TR-8", 0.036, Vector3(0, 0.1, 0.0345), Color("fff4d8"), "sign", _card)
	handle("Nudge the cardboard keeper", Vector3(0.7, 1.7, 0.12), Vector3(0, 0.88, 0.02), _nudge)


func _nudge(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	sound("museum_cloth", Vector3(0, 0.8, 0), -6.0, 0.8)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	for lean: float in [-0.07, 0.05, -0.03, 0.012, 0.0]:
		_tween.tween_property(_card, "rotation:x", lean, 0.24)
	Captions.say(self, "Property of Tin Robot. Return after Christmas 1986.")


## Flat colors in layers, the way it was printed.
func _draw_card(kit: ModelKit) -> void:
	var back: Array[Vector2] = [Vector2(-0.44, 0), Vector2(0.44, 0), Vector2(0.44, 0.3), Vector2(0.3, 0.42), Vector2(0.31, 0.9), Vector2(0.4, 1.12), Vector2(0.4, 1.78), Vector2(0.31, 1.78),
			Vector2(0.3, 1.36), Vector2(0.21, 1.4), Vector2(0.2, 1.74), Vector2(0.06, 1.84), Vector2(-0.12, 1.82), Vector2(-0.2, 1.7), Vector2(-0.2, 1.42), Vector2(-0.36, 1.32),
			Vector2(-0.54, 1.4), Vector2(-0.62, 1.58), Vector2(-0.68, 1.36), Vector2(-0.6, 1.16), Vector2(-0.34, 1.04), Vector2(-0.31, 0.5), Vector2(-0.44, 0.3)]
	kit.cut(back, BOARD, Vector3.ZERO, "#f2ead6")
	kit.cut(_grown(back, 1.012), BOARD * 0.6, Vector3(0, -0.005, -0.004), "#b08d60") # The raw edge.
	_print(kit, [[-0.43, 0.01], [0.43, 0.01], [0.43, 0.29], [-0.43, 0.29]], 1, "#7a2436")
	_print(kit, [[-0.43, 0.27], [0.43, 0.27], [0.43, 0.29], [-0.43, 0.29]], 2, "#ffb347")
	# Boots, trousers and the long coat.
	_print(kit, [[-0.2, 0.3], [-0.01, 0.3], [-0.01, 0.35], [-0.05, 0.42], [-0.16, 0.42]], 1, "#4a2c1a")
	_print(kit, [[0.03, 0.3], [0.24, 0.3], [0.2, 0.42], [0.08, 0.42], [0.03, 0.36]], 1, "#4a2c1a")
	_print(kit, [[-0.17, 0.41], [0.2, 0.41], [0.18, 0.62], [-0.16, 0.62]], 1, "#2d2a35")
	_print(kit, [[-0.28, 0.52], [0.28, 0.5], [0.24, 0.86], [0.26, 1.24], [0.16, 1.4], [-0.14, 1.4], [-0.24, 1.26], [-0.22, 0.88]], 2, "#33547c")
	_print(kit, [[0.03, 0.51], [0.28, 0.5], [0.24, 0.86], [0.26, 1.24], [0.16, 1.4], [0.06, 1.4], [0.02, 1.0]], 3, "#274266")
	_print(kit, [[-0.22, 0.86], [0.24, 0.84], [0.24, 0.9], [-0.22, 0.92]], 4, "#5b3a22")
	_print(kit, [[-0.03, 0.835], [0.05, 0.835], [0.05, 0.925], [-0.03, 0.925]], 5, "#e8b04a")
	for y: float in [0.66, 1.0, 1.12, 1.24]:
		_disc(kit, Vector2(-0.03, y), 0.018, 4, "#e8b04a")
	_print(kit, [[-0.19, 0.64], [-0.08, 0.63], [-0.08, 0.76], [-0.19, 0.77]], 3, "#2a4768")
	_print(kit, [[0.1, 0.63], [0.21, 0.63], [0.21, 0.76], [0.1, 0.76]], 4, "#1f3654")
	# The arm held out, and the one with the pole.
	_print(kit, [[-0.2, 1.33], [-0.22, 1.17], [-0.44, 1.13], [-0.55, 1.2], [-0.53, 1.28], [-0.42, 1.25]], 4, "#3d6190")
	_disc(kit, Vector2(-0.57, 1.245), 0.042, 5, "#d79a72")
	_print(kit, [[0.2, 1.33], [0.29, 1.18], [0.3, 0.98], [0.37, 0.95], [0.38, 1.2], [0.27, 1.38]], 4, "#3d6190")
	_print(kit, [[0.342, 0.32], [0.366, 0.32], [0.366, 1.76], [0.342, 1.76]], 5, "#c39a5e")
	_print(kit, [[0.342, 1.5], [0.342, 1.74], [0.14, 1.7], [0.22, 1.62], [0.15, 1.54]], 4, "#c8402c")
	_disc(kit, Vector2(0.352, 1.0), 0.045, 6, "#d79a72")
	# Scarf, head, mustache and cap.
	_print(kit, [[-0.12, 1.36], [0.13, 1.36], [0.15, 1.44], [-0.14, 1.44]], 5, "#c8402c")
	_print(kit, [[-0.1, 1.38], [-0.02, 1.38], [-0.05, 1.12], [-0.13, 1.14]], 5, "#a83222")
	var face: Array[Vector2] = []
	for i: int in 20:
		face.append(Vector2(0.005 + cos(TAU * i / 20.0) * 0.125, 1.565 + sin(TAU * i / 20.0) * 0.145))
	kit.cut(face, 0.003, Vector3(0, 0, _layer(6)), "#d79a72")
	_disc(kit, Vector2(0.122, 1.56), 0.03, 5, "#c4855e")
	_disc(kit, Vector2(-0.115, 1.56), 0.03, 5, "#c4855e")
	for side: float in [-1.0, 1.0]:
		_disc(kit, Vector2(-0.008 + side * 0.047, 1.595), 0.019, 7, "#fffaf0")
		_disc(kit, Vector2(-0.016 + side * 0.047, 1.597), 0.011, 8, "#20160f")
		_print(kit, [[-0.008 + side * 0.022, 1.626], [-0.008 + side * 0.078, 1.632], [-0.008 + side * 0.07, 1.645], [-0.008 + side * 0.024, 1.642]], 8, "#e6e0d2")
		_print(kit, [[-0.005, 1.515], [-0.005 + side * 0.05, 1.522], [-0.005 + side * 0.092, 1.49], [-0.005 + side * 0.048, 1.483]], 8, "#e6e0d2")
	_disc(kit, Vector2(-0.008, 1.55), 0.024, 9, "#c4855e")
	_print(kit, [[-0.03, 1.468], [0.025, 1.468], [0.012, 1.455], [-0.016, 1.455]], 7, "#8a3d2a")
	_print(kit, [[-0.145, 1.645], [0.15, 1.645], [0.17, 1.71], [0.09, 1.79], [-0.08, 1.8], [-0.17, 1.72]], 7, "#7a6340")
	_print(kit, [[-0.19, 1.63], [0.08, 1.635], [0.1, 1.665], [-0.15, 1.67]], 9, "#5f4c30")
	_disc(kit, Vector2(0.0, 1.795), 0.014, 8, "#5f4c30")
	# Two birds: one home, one on the way.
	_bird(kit, Vector2(-0.565, 1.29), 1.0)
	_bird(kit, Vector2(0.33, 0.33), -0.85)


func _bird(kit: ModelKit, at: Vector2, size: float) -> void:
	var flip := func(points: Array) -> Array: return points.map(func(point: Array) -> Array: return [at.x + point[0] * size, at.y + point[1] * absf(size)])
	_print(kit, flip.call([[-0.04, 0.02], [0.05, 0.0], [0.13, -0.02], [0.14, 0.01], [0.06, 0.08], [0.01, 0.13], [-0.02, 0.2], [-0.07, 0.2], [-0.085, 0.16], [-0.075, 0.1]]), 7, "#a9b3c6")
	_print(kit, flip.call([[-0.02, 0.045], [0.06, 0.02], [0.12, 0.0], [0.07, 0.07], [0.0, 0.1]]), 8, "#6d7890")
	_print(kit, flip.call([[-0.083, 0.13], [-0.01, 0.13], [-0.018, 0.158], [-0.087, 0.158]]), 8, "#4d9186")
	_print(kit, flip.call([[-0.082, 0.175], [-0.115, 0.165], [-0.084, 0.162]]), 8, "#3a3440")
	_disc(kit, at + Vector2(-0.055 * size, 0.178 * absf(size)), 0.008, 8, "#e0662a")


func _layer(number: int) -> float:
	return BOARD / 2.0 + 0.0016 * number


func _print(kit: ModelKit, points: Array, layer: int, color: String) -> void:
	var outline: Array[Vector2] = []
	for point: Array in points:
		outline.append(Vector2(point[0], point[1]))
	kit.cut(outline, 0.0015, Vector3(0, 0, _layer(layer)), color)


func _disc(kit: ModelKit, at: Vector2, radius: float, layer: int, color: String) -> void:
	kit.rod(radius, 0.0015, Vector3(at.x, at.y, _layer(layer)), color, Vector3(90, 0, 0), ModelKit.Look.MATTE, -1.0, 18)


func _grown(outline: Array[Vector2], by: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point: Vector2 in outline:
		result.append(Vector2(point.x * by, point.y * by))
	return result
