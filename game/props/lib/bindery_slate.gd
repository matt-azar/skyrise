extends Prop
## The slate: the book in hand, what is done and where to go next.

const NAMES: Array[String] = ["Write it", "Set the title", "Print", "Fold", "Sew", "Glue and press", "Cut the boards", "Cover it", "Gild it, and choose a shelf"]

var _title: Label3D
var _lines: Array[Label3D] = []
var _hand: Label3D


func _ready() -> void:
	_title = _chalk("", 0.062, Vector3(0, 0.86, 0.02))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i: int in NAMES.size():
		var line := _chalk("", 0.052, Vector3(-0.3, 0.755 - i * 0.079, 0.02))
		_lines.append(line)
	_hand = _chalk("→", 0.05, Vector3(-0.375, 0.7, 0.02))
	_hand.font = Lettering.font("serif")
	handle("Read the slate", Vector3(0.86, 0.94, 0.05), Vector3(0, 0.5, 0.02), func(_player: Player) -> void:
		Captions.say(self, LibBinderyJob.NEXT[LibBinderyJob.STAGES[LibBinderyJob.stage(self)]], 4.0))
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bindery":
				_show())
	_show()


func _chalk(text: String, height: float, at: Vector3) -> Label3D:
	var label := words(text, height, at, Color("dcdcd2"), "hand")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.visibility_range_end = 9.0
	return label


func _show() -> void:
	var job := LibBinderyJob.book(self)
	var stage := LibBinderyJob.stage(self)
	_title.text = LibBinderyJob.title_of(job).left(30) if LibBinderyJob.has_words(job) else "Your book"
	for i: int in _lines.size():
		_lines[i].text = NAMES[i]
		_lines[i].modulate = Color("dcdcd2", 0.38 if i < stage else (1.0 if i == stage else 0.72))
	_hand.position.y = 0.755 - stage * 0.079
