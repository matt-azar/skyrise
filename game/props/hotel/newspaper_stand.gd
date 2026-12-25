class_name HotelNewspaperStand
extends Prop
## A turning stand with The Evening Lantern on every side. Two of its sides hold
## a later edition.

const EDITIONS: Array[Array] = [["newspaper", "Lights Seen in\nEmpty Tower"], ["newspaper_late", "Bridge Toll to\nRise in March"]]

var side := 0

var _tree: Node3D
var _turning := false


func _ready() -> void:
	_tree = pivot(Vector3(0, 0, 0))
	for i: int in 4:
		var face := pivot(Vector3.ZERO, _tree)
		face.rotation.y = i * PI / 2.0
		for row: int in 2:
			var sheet := pivot(Vector3(0, 0.88 + row * 0.42, 0.17), face)
			sheet.rotation.x = -0.12
			box(Vector3(0.27, 0.36, 0.014), Vector3.ZERO, "#ddd5c0 r0.9", sheet)
			words("The Evening Lantern", 0.027, Vector3(0, 0.145, 0.0085), Color("1f1d1a"), "serif_bold", sheet)
			box(Vector3(0.24, 0.002, 0.001), Vector3(0, 0.12, 0.0072), "#1f1d1a r0.9", sheet)
			words(EDITIONS[i % 2][1], 0.034, Vector3(0, 0.07, 0.0085), Color("1f1d1a"), "serif_bold", sheet)
			for column: int in 3:
				box(Vector3(0.068, 0.17, 0.001), Vector3((column - 1) * 0.08, -0.075, 0.0072), "#bdb5a2 r0.9", sheet)
			tube([Vector3(-0.14, -0.16, 0.03), Vector3(-0.14, -0.185, 0.012), Vector3(0.14, -0.185, 0.012), Vector3(0.14, -0.16, 0.03)], 0.004, "hotel_gold", sheet)
			HotelPaper.merge(sheet, 9.0)
	handle("Turn the stand", Vector3(0.42, 0.16, 0.42), Vector3(0, 1.62, 0), _turn)
	handle("Read The Evening Lantern", Vector3(0.48, 0.84, 0.48), Vector3(0, 1.1, 0), _read)


func edition() -> String:
	return EDITIONS[side % 2][0]


func _turn(_player: Player) -> void:
	if _turning:
		return
	_turning = true
	sound("hotel_stand", Vector3(0, 1.4, 0), -8.0, randf_range(0.95, 1.05))
	side += 1
	var tween := create_tween()
	tween.tween_property(_tree, "rotation:y", _tree.rotation.y - PI / 2.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _turning = false)


func _read(player: Player) -> void:
	HotelPaper.show(player, self, "hotel_hall/" + edition(), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.3, 0.2)))
