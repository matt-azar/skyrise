class_name HospitalFrontLedger
extends Prop
## The admissions book. Every night at four, Ivy. Somebody writes her line while
## nobody is looking, and nothing is ever written under "out".

const EVERY := 70.0 ## Seconds between nights, while the player is near.
const NEAR := 14.0
const LINES := 11

var _left: HospitalFrontSheet
var _until := 25.0
var _waiting := false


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
	var ribbon := words("Tomorrow", 0.017, Vector3(0.075, 0.0385, -0.107), HospitalFront.INK, "hand")
	ribbon.rotation.x = -PI / 2.0
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_wait)
	add_child(timer)
	timer.start()
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital == null:
			return
		hospital.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"discharged" and int(about.get("tests", 0)) >= 10:
				hospital.memory["front_rested"] = nights()
			if what in [&"admitted", &"discharged"]:
				_left.rewrite(_write()))
		hospital.restored.connect(func() -> void: _left.rewrite(_write()))
		_left.rewrite(_write()))


## How many nights are in the book.
func nights() -> int:
	return int(HospitalFront.memory(self).get("front_nights", 7))


func _wait() -> void:
	if _waiting or HospitalFront.distance(self) > NEAR:
		return
	_until -= 1.0
	var hospital := Hospital.of(self)
	if _until > 0.0 or hospital == null:
		return
	_waiting = true
	hospital.when_unseen(self, Vector3(0, 0.05, 0), another_night)


func another_night() -> void:
	_waiting = false
	_until = EVERY
	if _left.player != null:
		return
	HospitalFront.memory(self)["front_nights"] = nights() + 1
	_left.rewrite(_write())
	sound("pen_scratch", Vector3(0, 0.05, 0), -20.0, 1.1)


func _write() -> Dictionary:
	var book: Dictionary = HospitalFront.data().ledger
	var kept := HospitalFront.memory(self)
	var rested := int(kept.get("front_rested", -1))
	var rows: Array = [["IN", "NAME", "BED", "WHY", "OUT"]]
	var all: Array = []
	for night: int in nights():
		if night % 2 == 0 and night / 2 < (book.others as Array).size():
			var other: Array = book.others[night / 2]
			all.append([other[0], other[1], other[2], other[3], ""])
		var why: String = book.rest if night == rested else book.nights[mini(night, (book.nights as Array).size() - 1)]
		all.append(["4:00", "Ivy", "9", why, ""])
	var name := HospitalFront.answer(kept, "name")
	if not name.is_empty():
		all.insert(all.size() - 1, ["3:59", name.substr(0, 16), "7", HospitalFront.answer(kept, "reason").substr(0, 21), "" if kept.get("front_admitted", false) else "home"])
	rows.append_array(all.slice(-LINES))
	var hand: Array = [{"small": "HALE MEMORIAL HOSPITAL, NIGHT", "center": true}, {"line": true}]
	hand.append({"columns": rows, "points": 32})
	return {"name": "admissions book", "style": "note", "paper": "ece4cc", "ink": "25356b", "size": [0.245, 0.345], "pages": [hand]}
