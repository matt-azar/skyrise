extends Prop
## The board where the choir's heights were marked. They are kept from 1931 to 1960.

const LOW := 0.42
## [height, year and letters]
const MARKS: Array[Array] = [[1.14, "1931  H.F."], [1.17, "1957  R."], [1.24, "1932  H.F."], [1.285, "1932  T.M."], [1.33, "1933  H.F."], [1.38, "1958  R."], [1.47, "1960  R."], [1.52, "1935  H.F."]]

var _read := 0


func _ready() -> void:
	var cuts: Array[Array] = []
	for i: int in 28:
		cuts.append([Blocks.box_mesh(Vector3(0.05 if i % 5 == 0 else 0.028, 0.002, 0.002), "#3a2a1c r0.9"), Vector3(-0.019 if i % 5 == 0 else -0.03, LOW + 0.05 + i * 0.05, 0.0305)])
	for i: int in MARKS.size():
		cuts.append([Blocks.box_mesh(Vector3(0.1, 0.002, 0.002), "#25356b r0.9"), Vector3(0.07, MARKS[i][0], 0.031)])
		var label := words(MARKS[i][1], 0.04, Vector3(0.14, float(MARKS[i][0]) + 0.004, 0.034), Color("25356b"), "hand")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	part(Ironwork.join(cuts), Vector3.ZERO)
	handle("Read the marks", Vector3(0.6, 1.2, 0.08), Vector3(0.15, 1.2, 0.04), func(_player: Player) -> void:
		var said: Array = CathedralSchoolKit.words().marks
		Captions.say(self, said[_read % said.size()], 5.0)
		_read += 1)
