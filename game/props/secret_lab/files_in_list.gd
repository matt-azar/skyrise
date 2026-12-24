extends LabFilesInside
## The list of what is in the crates, in a crate, on the list. And the rubber stamp for it.

const WORDS: Array[String] = ["FOUND", "FOUND AGAIN", "SAME ONE", "NOT IN", "LUNCH"]

var _stamp: Node3D
var _marks: Array[Label3D] = []
var _count := 0


func fill() -> void:
	straw(24, 0.03)
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.25, 0.012, 0.34), 0.004, Vector3(-0.17, 0.05, 0.05), "#6d5031 r0.7", Vector3(12, 0, 0))
	art.box(Vector3(0.09, 0.016, 0.03), Vector3(-0.17, 0.092, -0.1), "#a9adae r0.35 m0.85", Vector3(12, 0, 0))
	art.rounded(Vector3(0.28, 0.03, 0.34), 0.005, Vector3(0.2, 0.05, 0.05), "#ece6d4 r0.9") # A block of forms
	for i: int in 6:
		art.box(Vector3(0.22, 0.001, 0.002), Vector3(0.2, 0.0655, -0.05 + i * 0.035), "#a9a18a r0.9")
	art.rounded(Vector3(0.1, 0.018, 0.07), 0.005, Vector3(0.27, 0.074, 0.17), "#5a2230 r0.5")
	crate.part(art.build(), Vector3.ZERO, self)
	var list := paper("inventory", Vector3(-0.17, 0.06, 0.06))
	list.rotation.x = deg_to_rad(12.0)
	_stamp = crate.pivot(Vector3(0.27, 0.084, 0.17), self)
	var body := BowlingAssembly.new()
	body.box(Vector3(0.08, 0.014, 0.035), Vector3(0, 0.007, 0), "#5f4429 r0.6")
	body.lathe([Vector2(0.008, 0.014), Vector2(0.006, 0.03), Vector2(0.015, 0.05), Vector2(0.0, 0.064)], Vector3.ZERO, "#17130f r0.4", Vector3.ZERO, 14)
	crate.part(body.build(), Vector3.ZERO, _stamp)
	for i: int in 5:
		var mark := crate.words("", 0.026, Vector3(0.18 + 0.03 * (i % 3 - 1), 0.0664 + i * 0.0002, -0.06 + i * 0.04), Color(0.55, 0.12, 0.2, 0.85), "bold", self)
		mark.rotation = Vector3(-PI / 2, 0.1 * (i % 3 - 1), 0)
		_marks.append(mark)
	use("Stamp a form", Vector3(0.28, 0.16, 0.34), Vector3(0.2, 0.1, 0.06), func(_player: Player) -> void:
		var at := _marks[_count % 5].position
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_stamp, "position", at + Vector3(0, 0.1, 0), 0.18)
		tween.tween_property(_stamp, "position", at, 0.07)
		tween.tween_callback(func() -> void:
			hear("lab_files_stamp", -8.0)
			_marks[_count % 5].text = WORDS[_count % 5]
			_count += 1)
		tween.tween_property(_stamp, "position", Vector3(0.27, 0.084, 0.17), 0.3)).name = "Stamp"


func capture() -> Variant:
	return _count


func restore(state: Variant) -> void:
	_count = int(state)
	for i: int in mini(_count, 5):
		_marks[i].text = WORDS[i]
