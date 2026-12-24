extends Prop
## The director's running sheet. After a show it has the marks on it.

const REMARKS: Array[String] = ["", "Stayed where we were. Nobody wrote in.", "A breath late.", "On the beat."]

var marks: Array[int] = []

var _paper: Document


func _ready() -> void:
	remember()
	add_to_group(TvShow.SHEET)
	rounded(Vector3(0.24, 0.006, 0.33), 0.002, Vector3(0, 0.003, 0), "#5b3a22 r0.5")
	box(Vector3(0.09, 0.008, 0.022), Vector3(0, 0.011, -0.15), "chrome")
	_paper = Document.new()
	_paper.name = "Document"
	_paper.text = "tv_control/sheet"
	_paper.position = Vector3(0, 0.008, 0.008)
	add_child(_paper)


func capture() -> Variant:
	return marks


func restore(state: Variant) -> void:
	var saved: Array[int] = []
	for mark: float in state:
		saved.append(int(mark))
	if not saved.is_empty():
		fill_in(saved)


func fill_in(new_marks: Array[int]) -> void:
	marks = new_marks.duplicate()
	var total := 0
	var rows: Array[Array] = [["", "Shot", "Remarks"]]
	for i: int in marks.size():
		total += marks[i]
		rows.append([str(i + 1), String(TvShow.CUES[i].sheet), REMARKS[clampi(marks[i], 0, 3)]])
	var verdict := "No show tonight."
	if marks.size() < TvShow.CUES.size():
		verdict = "Went home early. The show went on, as far as we know."
	elif total >= TvShow.CUES.size() * 3 - 3:
		verdict = "Lovely switching. Whoever you are, same time tomorrow."
	elif total >= TvShow.CUES.size() * 2:
		verdict = "A good clean show. Go and have something warm."
	else:
		verdict = "A thoughtful, unhurried show. Six people called to say so."
	var page: Array[Dictionary] = [
		{"title": "Running Sheet", "points": 44}, {"line": true}, {"columns": rows, "points": 21},
		{"gap": 6}, {"text": "%d of %d" % [total, TvShow.CUES.size() * 3], "points": 28},
		{"hand": verdict, "points": 44},
	]
	_paper.data = _paper.data.duplicate()
	_paper.data["pages"] = [page]
	_paper.page = 0
	_paper._draw_page()
