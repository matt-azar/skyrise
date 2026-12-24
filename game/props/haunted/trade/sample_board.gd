class_name HauntedSampleBoard
extends HauntedProp
## Woods, handles and linings to try on the display coffin, The Particular.

const ROWS: Array[Array] = [["Wood", "woods", "wood", 1.52], ["Handles", "handles", "metal", 1.24], ["Lining", "linings", "lining", 0.96]]
const PRICES: Array[Array] = [[22, 6, 30, 44, 19, 15], [9, 16, 4, 1, 28], [14, 8, 14, 13, 17, 3]]

var chosen: Array[int] = [0, 0, 0]

var _marks: Array[MeshInstance3D] = []
var _total: Label3D


func _ready() -> void:
	remember()
	var tilt := deg_to_rad(-7.0)
	for row: int in ROWS.size():
		var line: Array = HauntedService.data()[ROWS[row][1]]
		var y: float = ROWS[row][3]
		words(ROWS[row][0], 0.04, _on_board(-0.5, y + 0.115), Color("c9a45c"), "deco").rotation.x = tilt
		for i: int in line.size():
			var at := _on_board(-0.5 + i * 0.2, y)
			var swatch := pivot(at)
			swatch.rotation.x = tilt
			if row == 1:
				_handle_sample(swatch, line[i][1])
			elif row == 0:
				rounded(Vector3(0.15, 0.15, 0.022), 0.006, Vector3(0, 0, 0.012), line[i][1], swatch)
			else:
				rounded(Vector3(0.15, 0.15, 0.03), 0.014, Vector3(0, 0, 0.012), line[i][1], swatch)
				for button: Vector2 in [Vector2(-0.035, 0.035), Vector2(0.035, 0.035), Vector2(-0.035, -0.035), Vector2(0.035, -0.035), Vector2.ZERO]:
					ball(0.005, Vector3(button.x, button.y, 0.027), "haunted_brass", swatch)
			HauntedJoin.merge(swatch, 16.0)
			handle("Choose %s" % String(line[i][0]).to_lower(), Vector3(0.18, 0.19, 0.08), at + Vector3(0, 0, 0.03), func(_by: Player) -> void: choose(row, i))
		var mark := lathe([Vector2(0.0, 0), Vector2(0.012, 0.0), Vector2(0.012, 0.004), Vector2(0.004, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "haunted_brass")
		mark.rotation.x = PI / 2.0 + tilt
		_marks.append(mark)
	_total = words("", 0.034, _on_board(0, 0.8), Color("e8dfc8"), "hand")
	_total.rotation.x = tilt
	_mark()


## A point on the front of the sloping board.
func _on_board(x: float, y: float) -> Vector3:
	return Vector3(x, y, 0.042 - (y - 1.23) * 0.1228)


func _handle_sample(parent: Node3D, metal: String) -> void:
	rounded(Vector3(0.15, 0.09, 0.012), 0.004, Vector3(0, 0.02, 0.006), "haunted_wood", parent)
	rounded(Vector3(0.11, 0.045, 0.012), 0.005, Vector3(0, 0.03, 0.014), metal, parent)
	tube([Vector3(-0.042, 0.03, 0.022), Vector3(-0.044, -0.03, 0.034), Vector3(0, -0.042, 0.038), Vector3(0.044, -0.03, 0.034), Vector3(0.042, 0.03, 0.022)], 0.007, metal, parent)


func choose(row: int, index: int, heard := true) -> void:
	chosen[row] = index
	_mark()
	for node: Node in get_tree().get_nodes_in_group(HauntedCasket.PARTICULAR):
		var line: Array = HauntedService.data()[ROWS[row][1]]
		var casket := node as HauntedCasket
		casket.coffin.dress({ROWS[row][2]: line[index][1]} if row != 1 else {"metal": line[index][1], "handles": "rope" if line[index][0] == "Rope" else "bail"})
		if heard:
			casket.sound("haunted_trade_slot", Vector3(0, 0.8, 0), -8.0, 0.8)


func cost() -> int:
	return PRICES[0][chosen[0]] + PRICES[1][chosen[1]] + PRICES[2][chosen[2]]


func _mark() -> void:
	for row: int in ROWS.size():
		_marks[row].position = _on_board(-0.5 + chosen[row] * 0.2, float(ROWS[row][3]) - 0.098)
	_total.text = "As shown, $%d. Worn once." % cost()


func capture() -> Variant:
	return chosen


func restore(state: Variant) -> void:
	for row: int in 3:
		choose.call_deferred(row, int(state[row]), false)
