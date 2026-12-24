class_name CathedralNaveHymnBoard
extends Prop
## A board with the numbers of three hymns. A row can be changed for another number, and the
## hymnals in the pews then open there.

@export var rows: Array = [222, 27, 277]

var _numbers: Array = []
var _tiles: Array[Node3D] = []
var _labels: Array = []


func _ready() -> void:
	remember()
	rows = rows.duplicate()
	for hymn: Dictionary in Building.read_json(CathedralNavePewThings.HYMNS).hymns:
		_numbers.append(int(hymn.number))
	var card := Blocks.box_mesh(Vector3(0.094, 0.165, 0.004), "#dccfae r0.9")
	for i: int in 3:
		var tiles := pivot(Vector3(0, 0.575 - 0.21 * i, 0.036))
		var row: Array[Label3D] = []
		for n: int in 3:
			part(card, Vector3((n - 1) * 0.108, 0, 0), tiles)
			var digit := words("", 0.155, Vector3((n - 1) * 0.108, 0.002, 0.004), Color("241c16"), "serif_bold", tiles)
			digit.visibility_range_end = 16.0
			row.append(digit)
		_tiles.append(tiles)
		_labels.append(row)
		handle("Change the hymn", Vector3(0.36, 0.19, 0.06), tiles.position, change.bind(i))
	_show()


func change(_player: Player, i: int) -> void:
	rows[i] = _numbers[(_numbers.find(int(rows[i])) + 1) % _numbers.size()]
	sound("cathedral_nave_tile", _tiles[i].position, -5.0, randf_range(0.94, 1.08))
	var tween := create_tween()
	tween.tween_property(_tiles[i], ^"scale:y", 0.05, 0.08)
	tween.tween_callback(_show)
	tween.tween_property(_tiles[i], ^"scale:y", 1.0, 0.10)
	var here := Cathedral.of(self)
	if here != null:
		here.memory["hymn"] = int(rows[i])
	if int(rows[i]) == 222:
		Captions.say(self, "222. The one for those at sea.", 2.5)


func _show() -> void:
	for i: int in 3:
		var digits := str(int(rows[i])).lpad(3)
		for n: int in 3:
			((_labels[i] as Array)[n] as Label3D).text = digits[n].strip_edges()


func capture() -> Variant:
	return {"rows": rows}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("rows", [])
	for i: int in mini(saved.size(), 3):
		if int(saved[i]) in _numbers:
			rows[i] = int(saved[i])
	_show()
