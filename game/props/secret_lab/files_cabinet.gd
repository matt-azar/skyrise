extends Prop
## Filing cabinets. Most of what is known about the Visitor is what it was not.

const HIGH := 0.325
const DRAWERS := {
	"left": [["A", "ABSENCES", "Forty folders of nobody arriving. Each day has its own.", ""], ["B-D", "BUSES, ROADS", "", "file_steps"], ["E-F", "EXCUSES, OFFICIAL", "Balloon. Venus. Swamp. A flock of geese, signed by a goose.", ""], ["G", "GOOD MANNERS", "Evidence of. The folder is full.", ""]],
	"right": [["H-P", "HATS TO PIE", "", "file_pie"], ["Q-S", "QUESTIONS", "Only one sheet. It says: Are you all right?", ""], ["T-V", "TAKING A SEAT", "", "file_chairs"], ["W-Z", "WAITING", "It is full, and it hums a little.", ""]],
}

@export var which := "left"

var _open := -1
var _slides: Array[Node3D] = []
var _papers: Dictionary[int, Document] = {}
var _uses: Array[Interactable] = []


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	for i: int in 4:
		var y := 0.045 + (3 - i) * HIGH
		var slide := pivot(Vector3(0, y, 0))
		_slides.append(slide)
		var art := LabFilesArt.new()
		var paint := "#a89b74 r0.45 m0.2"
		art.rounded(Vector3(0.425, HIGH - 0.012, 0.022), 0.005, Vector3(0, HIGH / 2, 0.272), paint)
		art.box(Vector3(0.39, 0.012, 0.5), Vector3(0, 0.02, 0.015), "#7d745a r0.6")
		for side: float in [-1.0, 1.0]:
			art.box(Vector3(0.01, 0.2, 0.5), Vector3(side * 0.193, 0.11, 0.015), "#7d745a r0.6")
		art.tube([Vector3(-0.05, 0.12, 0.283), Vector3(-0.05, 0.12, 0.305), Vector3(0.05, 0.12, 0.305), Vector3(0.05, 0.12, 0.283)], 0.0055, "#a9adae r0.3 m0.85", 6)
		art.box(Vector3(0.12, 0.05, 0.003), Vector3(0, 0.215, 0.2845), "#ece6d4 r0.8")
		art.text(DRAWERS[which][i][0], 0.022, Vector3(0, 0.224, 0.2868), "#26241f r0.8", "typed")
		art.text(DRAWERS[which][i][1], 0.0085, Vector3(0, 0.203, 0.2868), "#26241f r0.8", "typed")
		for k: int in 13:
			art.box(Vector3(0.36, 0.215 + 0.008 * (k % 3), 0.006), Vector3(0, 0.135, 0.235 - k * 0.034), ["#c9ae74 r0.9", "#bfa267 r0.9", "#d3bb86 r0.9"][k % 3], Vector3(-7 - k % 4, 0, 0))
			art.box(Vector3(0.05, 0.016, 0.004), Vector3(-0.13 + (k * 5 % 8) * 0.036, 0.252 + 0.004 * (k % 3), 0.222 - k * 0.034), "#ece6d4 r0.9", Vector3(-7, 0, 0))
		part(art.build(), Vector3.ZERO, slide)
		var text: String = DRAWERS[which][i][3]
		if not text.is_empty():
			var paper := LabFilesKit.document(text, Vector3(0.0, 0.272, 0.08), slide)
			paper.rotation = Vector3(deg_to_rad(14.0), 0.06, 0)
			paper.scale = Vector3.ONE * 0.95
			_papers[i] = paper
		var pull := handle("", Vector3(0.42, HIGH - 0.02, 0.05), Vector3(0, HIGH / 2, 0.285), _slide.bind(i), slide)
		pull.name = "Drawer%d" % (i + 1)
		_uses.append(pull)
	_show(true)
	Blocks.light_from_probes(self)


func _slide(_player: Player, i: int) -> void:
	_open = -1 if _open == i else i # Only one at a time, or it falls over
	sound("drawer_open" if _open == i else "drawer_close", Vector3(0, _slides[i].position.y + 0.15, 0.3), -6.0, 0.9)
	_show(false)
	var says: String = DRAWERS[which][i][2]
	if _open == i and not says.is_empty():
		Captions.say(self, says)


func _show(instant: bool) -> void:
	for i: int in 4:
		var to := 0.36 if i == _open else 0.0
		if instant:
			_slides[i].position.z = to
		else:
			create_tween().tween_property(_slides[i], "position:z", to, 0.5).set_trans(Tween.TRANS_SINE)
		_uses[i].prompt = "Close the drawer" if i == _open else "Open drawer " + String(DRAWERS[which][i][0])
		if _papers.has(i):
			LabFilesKit.allow(_papers[i], i == _open)
			_papers[i].visible = i == _open


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	_open = int(state)
	_show(true)
