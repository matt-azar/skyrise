class_name HospitalFrontLedger
extends Prop
## The admissions book for tonight. The player's own line is added once the form is filled in.

var _left: HospitalFrontSheet


func _ready() -> void:
	_left = HospitalFrontSheet.new()
	_left.name = "Book"
	_left.fresh = _write
	_left.position = Vector3(-0.125, 0.0385, 0)
	add_child(_left)
	var plain := BowlingAssembly.new()
	plain.text("ADMISSIONS", 0.016, Vector3(0.125, 0.0385, -0.13), HospitalFront.COBALT, "serif_bold", Vector3(-90, 0, 0))
	for i: int in 12:
		plain.box(Vector3(0.21, 0.0002, 0.0006), Vector3(0.125, 0.0382, -0.095 + i * 0.021), "#9aa6c8 r0.9")
	HospitalFront.still(self, plain)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital == null:
			return
		hospital.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what in [&"admitted", &"discharged"]:
				_left.rewrite(_write()))
		hospital.restored.connect(func() -> void: _left.rewrite(_write()))
		_left.rewrite(_write()))


func _write() -> Dictionary:
	var book: Dictionary = HospitalFront.data().ledger
	var kept := HospitalFront.memory(self)
	var rows: Array = [["IN", "NAME", "BED", "REASON", "OUT"]]
	var all: Array = []
	for line: Array in book.others:
		all.append([line[0], line[1], line[2], line[3], ""])
	var name := HospitalFront.answer(kept, "name")
	if not name.is_empty():
		all.append(["3:59", name.substr(0, 16), "7", HospitalFront.answer(kept, "reason").substr(0, 21), "" if kept.get("front_admitted", false) else "4:02"])
	rows.append_array(all)
	var hand: Array = [{"small": "HALE MEMORIAL HOSPITAL, NIGHT", "center": true}, {"line": true}]
	hand.append({"columns": rows, "points": 32})
	return {"name": "admissions book", "style": "note", "paper": "ece4cc", "ink": "25356b", "size": [0.245, 0.345], "pages": [hand]}
