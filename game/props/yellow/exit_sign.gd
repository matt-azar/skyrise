extends YellowProp
## A lit sign over the way out. Out of sight, its arrow now and then changes sides.

const RED := Color(1.0, 0.16, 0.08)

@export var points_left := false

var _arrows: Array[Label3D] = []


func _ready() -> void:
	box(Vector3(0.02, 0.1, 0.02), Vector3(0, 0.15, 0), "yellow_trim")
	rounded(Vector3(0.42, 0.2, 0.05), 0.008, Vector3.ZERO, "#d8cfae r0.5")
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3(0, 0, side * 0.026))
		face.rotation.y = 0.0 if side > 0.0 else PI
		_glow(label("EXIT", 0.115, Vector3(0.0, 0, 0.001), RED, "sign", face))
		for way: float in [-1.0, 1.0]:
			var arrow := _glow(label("‹" if way < 0.0 else "›", 0.13, Vector3(way * 0.175, 0.008, 0.001), RED, "sign", face))
			arrow.set_meta(&"left", way < 0.0)
			_arrows.append(arrow)
	_show()
	every(60.0, func() -> void:
		if player_distance() > 3.0 and is_unseen(Vector3(-0.2, 0, 0)) and is_unseen(Vector3(0.2, 0, 0)) and randf() < 0.25:
			turn())


func _glow(made: Label3D) -> Label3D:
	made.modulate = RED * 1.4
	made.modulate.a = 1.0
	return made


func turn() -> void:
	points_left = not points_left
	_show()


func _show() -> void:
	for arrow: Label3D in _arrows:
		arrow.visible = bool(arrow.get_meta(&"left")) == points_left
