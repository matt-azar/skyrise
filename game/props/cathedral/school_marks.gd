extends Prop
## The board where the choir's heights were marked. One name is on it five times.

const LOW := 0.42
## [height, year and letters]
const MARKS: Array[Array] = [[1.14, "1931  H.F."], [1.17, "1957  R."], [1.24, "1932  H.F."], [1.27, "1911  Ivy"], [1.285, "1932  Ivy"], [1.27, "1957  Ivy"], [1.275, "1986  Ivy"], [1.33, "1933  H.F."], [1.38, "1958  R."], [1.47, "1960  R."], [1.52, "1935  H.F.  voice broke"], [1.27, "Ivy"]]

var _read := 0


func _ready() -> void:
	var cuts: Array[Array] = []
	for i: int in 28:
		cuts.append([Blocks.box_mesh(Vector3(0.05 if i % 5 == 0 else 0.028, 0.002, 0.002), "#3a2a1c r0.9"), Vector3(-0.055 if i % 5 == 0 else -0.066, LOW + 0.05 + i * 0.05, 0.03)])
	for i: int in MARKS.size() - 1:
		cuts.append([Blocks.box_mesh(Vector3(0.1, 0.002, 0.002), "#25356b r0.9"), Vector3(0.02, MARKS[i][0], 0.0305)])
		var beside := i >= 3 and i <= 6 # These four crowd one line, so they run out onto the wall.
		var label := words(MARKS[i][1], 0.03, Vector3(0.12 + (i - 3) * 0.13 if beside else 0.11, float(MARKS[i][0]) + 0.004, 0.012 if beside else 0.034), Color("25356b"), "hand")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	part(Ironwork.join(cuts), Vector3.ZERO)
	handle("Read the marks", Vector3(0.6, 1.2, 0.08), Vector3(0.15, 1.2, 0.04), func(_player: Player) -> void:
		var said: Array = CathedralSchoolKit.words().marks
		Captions.say(self, said[_read % said.size()], 5.0)
		_read += 1)
