extends Prop
## The numbers on the painted line, in the order a visitor needs them.

const STOPS: Array[Vector2] = [Vector2(-18.6, 0), Vector2(-18.3, 8.4), Vector2(-18.2, -5.0), Vector2(-17.3, -2.9), Vector2(-17.6, -11.0), Vector2(-18.6, -8.6), Vector2(-14.0, -9.6)]


func _ready() -> void:
	for i: int in STOPS.size():
		var number := words(str(i + 1), 0.3, Vector3(STOPS[i].x, 0.0105, STOPS[i].y), Color("1f3a34"), "sign")
		number.rotation = Vector3(-PI / 2.0, [PI / 2.0, PI / 2.0, PI / 2.0, 0.0, 0.0, PI / 2.0, -PI / 2.0][i], 0)
