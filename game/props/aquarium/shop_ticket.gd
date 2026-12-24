class_name ShopTicket
extends Held
## An admission ticket. The clock on the desk stamps it with the visit's number.

const SHEET := Vector2(0.12, 0.062)

var number := 0

var _paper: StandardMaterial3D


func _init(new_number: int, wet := false) -> void:
	super(&"aq_ticket", "Damp ticket" if wet else "Ticket", Vector3(SHEET.x, 0.003, SHEET.y))
	number = new_number
	data = {"stamp": "", "wet": wet}
	mass = 0.02
	pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.07, -0.1, -0.24))
	_paper = ShopPrint.paper(0.2)
	_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var face := ShopKit.sheet(SHEET, _paper)
	face.rotation.x = -PI / 2.0
	face.position.y = 0.0015
	add_child(face)


func _enter_tree() -> void:
	FloorManager.when_complete(show_page)


func show_page() -> void:
	if is_inside_tree():
		ShopPrint.onto(_paper, ShopPrint.page(Vector2(720, 372), Color("d9b483") if data.wet else Color("f0c678"), draw_page), self)


func draw_page(on: Control) -> void:
	var ink := Color("6b2418")
	on.draw_rect(Rect2(16, 16, 688, 340), ink, false, 5.0)
	for i: int in 12: # Punched ends.
		for x: float in [0.0, 720.0]:
			on.draw_circle(Vector2(x, 14 + i * 31.0), 9.0, Color("5a4630"))
	ShopPrint.write(on, "FULL FATHOM", Vector2(360, 30), 66, ink, "deco", true)
	ShopPrint.write(on, "ADMIT ONE", Vector2(360, 118), 92, ink, "bold", true)
	ShopPrint.write(on, "No. %06d" % number, Vector2(360, 238), 56, ink, "typed", true)
	ShopPrint.write(on, "Good for today", Vector2(360, 306), 30, ink, "sign", true)
	if data.wet: # Water got to it.
		for i: int in 5:
			on.draw_circle(Vector2(110 + i * 128, 200 + 90 * sin(i * 2.0)), 70 - i * 6, Color(0.45, 0.3, 0.2, 0.18))
	if not String(data.stamp).is_empty():
		on.draw_set_transform(Vector2(500, 210), -0.16)
		on.draw_rect(Rect2(-150, -62, 300, 124), Color("26497e"), false, 6.0)
		ShopPrint.write(on, String(data.stamp), Vector2(0, -56), 44, Color("26497e"), "typed", true, 290)
		on.draw_set_transform(Vector2.ZERO)
