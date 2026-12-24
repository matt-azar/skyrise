extends MoonSuitsProp
## Everybody's best at the bean bags, in chalk.

const CHALK := Color("e9e7da")
const BEST: Array[Array] = [["Ivy", "250"], ["Theo", "185"], ["Peg", "135"], ["Iris", "110"], ["Ed (built it)", "95"], ["Sam", "60"], ["Lionel", "35, twice"]]

var _yours: Label3D


func _ready() -> void:
	sign_words("Bags. Best of five.", 0.06, Vector3(-0.1, 1.93, 0.036), CHALK, "hand")
	for i: int in BEST.size():
		var y := 1.865 - 0.062 * i
		_line(BEST[i][0], -0.44, y)
		_line(BEST[i][1], 0.18, y)
	_line("You", -0.44, 1.865 - 0.062 * 7.1)
	_yours = _line("", 0.18, 1.865 - 0.062 * 7.1)
	FloorManager.when_complete(_listen)


func _line(text: String, x: float, y: float) -> Label3D:
	var label := sign_words(text, 0.056, Vector3(x, y, 0.036), CHALK, "hand")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _listen() -> void:
	var toss := get_parent().get_node_or_null(^"SuitsToss") as MoonSuitsToss if is_inside_tree() else null
	if toss == null:
		return
	toss.finished.connect(func(_score: int) -> void: _write(toss.best))
	_write(toss.best, true)


func _write(best: int, quietly := false) -> void:
	var text := str(best) if best > 0 else "--"
	if text != _yours.text and not quietly:
		sound("moon_suits_chalk", Vector3(0, 1.5, 0.1), -10.0)
	_yours.text = text
