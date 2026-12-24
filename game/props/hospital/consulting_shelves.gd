extends HospitalConsultingProp
## Low shelves of medical books that open where they were last read.

const BOOKS: Array[String] = [
	"“The Human Ear, and What It Would Rather Not Hear.”", "“On Hiccups,” volume nine of eleven.", "“Where Did I Put It? A Handbook for Physicians.”",
	"“Sleep: An Introduction.” The last page has not been cut.", "“Diseases of the Lighthouse Keeper.”", "“Practical Kindness,” with a prescription for soup as a bookmark.",
	"“Knees of the World,” illustrated.", "A detective story in a medical cover. The doctor did it.",
]

var _next := 0
var _book: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.04, 0.26, 0.19), 0.005, Vector3.ZERO, "#17307f r0.6")
	made.box(Vector3(0.034, 0.25, 0.004), Vector3(0, 0, -0.0935), PAPER)
	for y: float in [0.08, 0.06, -0.09]:
		made.box(Vector3(0.0406, 0.003, 0.191), Vector3(0, y, 0), BRASS)
	_book = part(made.build(), Vector3.ZERO)
	_book.hide()
	for i: int in 4:
		var x := -1.23 + i * 0.82
		handle("Take down a book", Vector3(0.74, 0.7, 0.12), Vector3(x, 0.48, 0.16), func(_player: Player) -> void: _take_down(x))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_books", "Somebody reading under their breath, and losing the place.")


func _take_down(x: float) -> void:
	sound("page", Vector3(x, 0.6, 0.2), -6.0, 0.9)
	_book.show()
	if _tween != null:
		_tween.kill()
	_book.position = Vector3(x, 0.64, 0.04)
	_book.rotation = Vector3.ZERO
	_tween = create_tween()
	_tween.tween_property(_book, ^"position", Vector3(x, 0.72, 0.32), 0.3).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_book, ^"rotation", Vector3(-0.5, 0.5, 0), 0.3)
	_tween.tween_interval(2.4)
	_tween.tween_property(_book, ^"position", Vector3(x, 0.64, 0.04), 0.35).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_book, ^"rotation", Vector3.ZERO, 0.35)
	_tween.tween_callback(_book.hide)
	Captions.say(self, BOOKS[_next % BOOKS.size()], 3.6)
	_next += 1
