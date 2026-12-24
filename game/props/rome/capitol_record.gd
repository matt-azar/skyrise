class_name RomeCapitolRecord
extends Document
## The clerk's record of the day, written up as the player answers petitions from
## Caesar's chair. Nobody is seen to hold the pen.

const NOT_YET := "—"


func _ready() -> void:
	super()
	data = data.duplicate(true)
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(_on_news)
		rome.restored.connect(_write)
	_write()


func _on_news(what: StringName, about: Dictionary) -> void:
	if what != &"capitol_record":
		return
	_write()
	if not (about.answers as Array).is_empty() and not bool(about.done):
		Sounds.play(self, "rome_capitol_pen", Vector3.ZERO, 2.0, randf_range(0.94, 1.06))


func _write() -> void:
	var rome := Rome.of(self)
	var today: Dictionary = rome.memory.get(RomeCapitol.TODAY, {}) if rome != null else {}
	var answers: Array = today.get("answers", [])
	var blocks: Array = [{"title": "Acts of the Day", "center": true, "points": 54}, {"small": "The Ides of March, as heard by the clerk", "center": true, "points": 28}, {"line": true}, {"gap": 4}]
	var petitions: Array = Building.read_json(RomeCapitolChair.FILE).petitions
	for i: int in petitions.size():
		var note := NOT_YET
		if i < answers.size():
			for answer: Array in petitions[i].answers:
				if answer[0] == answers[i]:
					note = answer[3]
		blocks.append_array([{"small": "%d.  %s" % [i + 1, petitions[i].row], "points": 30}, {"hand": note, "points": 44, "color": "3a2a22"}])
	blocks.append({"line": true})
	blocks.append({"text": "The session rose early. No one moved to close it." if bool(today.get("done", false)) else ("Caesar is not in the chair." if answers.is_empty() else "The session is open."), "center": true, "points": 32})
	data.pages = [blocks]
	page = 0
	_draw_page()
