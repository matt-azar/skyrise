class_name HauntedHeights
extends HauntedNursery
## Pencil marks on a board by the door: how tall Philippa was, each birthday.
## The last three have no name beside them. The origin is on the wall at the floor.

const TOP := 2.75
## Year, height in meters, whose hand.
const MARKS: Array[Array] = [["1891", 0.84], ["1892", 0.92], ["1893", 0.99], ["1894", 1.05], ["1895", 1.11], ["1896", 1.17], ["1897", 1.22],
	["1898", 1.28], ["1899", 1.33], ["1900", 1.38]]
const YOU := 1.74

var measured := 0

var _mine: Label3D


func _ready() -> void:
	remember()
	var root := pivot(Vector3.ZERO)
	rounded(Vector3(0.17, TOP, 0.022), 0.004, Vector3(0, TOP / 2.0 + 0.02, 0.011), "#7c6440 r0.75", root)
	for i: int in 54:
		var wide := 0.045 if i % 10 == 0 else (0.03 if i % 5 == 0 else 0.016)
		box(Vector3(wide, 0.0016, 0.001), Vector3(-0.085 + wide / 2.0, 0.05 + i * 0.05, 0.0225), "#3a2c20 r0.9", root)
	for i: int in MARKS.size():
		box(Vector3(0.1, 0.002, 0.001), Vector3(0.03, float(MARKS[i][1]), 0.0225), "#26262c r0.9", root).rotation.z = sin(i * 3.0) * 0.02
	fuse(root)
	for i: int in MARKS.size():
		words(("Pip " if i < 7 else "") + String(MARKS[i][0]), 0.03, Vector3(0.03, float(MARKS[i][1]) + 0.018, 0.0235), Color("2a2a34"), "hand")
	_mine = words("5 ft 8", 0.03, Vector3(0.03, YOU + 0.02, 0.0235), Color("8a2620"), "hand")
	handle("Stand against the board", Vector3(0.2, 1.4, 0.06), Vector3(0, 1.3, 0.03), func(_by: Player) -> void:
		measured += 1
		sound("office80_chalk", Vector3(0, YOU, 0), -14.0, 1.5)
		_show()
		say("Five feet eight inches."))
	_show()


func more() -> Variant:
	return measured


func restore_more(saved: Variant) -> void:
	measured = int(saved)
	_show()


func _show() -> void:
	_mine.visible = measured > 0
