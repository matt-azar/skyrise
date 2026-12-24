extends Prop
## Pigeonholes with the staff's mail. Most of it can be read.

const COLUMNS := 4
const CELL := Vector2(0.225, 0.26)
const NAMES: Array[String] = ["TULL", "VAIL", "HALASZ", "OKAFOR", "ROURKE", "CRANE", "DELL", "NO NAME"]
const LETTERS: Dictionary[int, String] = {0: "mail_tull", 1: "mail_vail", 3: "mail_okafor", 6: "mail_dell", 7: "mail_visitor"}


func _ready() -> void:
	part(LabFrontKit.picture("mail"), Vector3(0, 0.325, 0.246))
	for i: int in NAMES.size():
		var at := Vector3((i % COLUMNS - 1.5) * CELL.x, 0.14 - (i / COLUMNS) * CELL.y, 0.0)
		words(NAMES[i], 0.022, at + Vector3(0, -CELL.y / 2.0 + 0.006, 0.247), LabFrontKit.INK, "sign").visibility_range_end = 6.0
		if LETTERS.has(i):
			var paper := Document.new()
			paper.name = "Letter%d" % i
			paper.text = "lab_front/" + LETTERS[i]
			paper.lying = false
			paper.position = at + Vector3(0, -0.012, 0.13)
			paper.rotation = Vector3(-0.28, 0, 0.04 * (1 if i % 2 == 0 else -1))
			add_child(paper)
		else:
			box(Vector3(0.12, 0.17, 0.004), at + Vector3(0.01, -0.02, 0.12), "#d9cfb2 r0.9").rotation.x = -0.25
