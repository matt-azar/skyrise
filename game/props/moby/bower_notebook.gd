extends Document
## The notebook beside the arm. The figures are entered as they are taken.


func _ready() -> void:
	text = "moby_bower/notebook"
	super()
	var measures := MobyBowerMeasures.of(self)
	if measures != null:
		measures.taken.connect(func(_id: String) -> void: _enter_figures.call_deferred())
	FloorManager.when_complete(_enter_figures)


func _enter_figures() -> void:
	data = data.duplicate(true)
	var figures: Array = [{"title": "ADMEASUREMENTS", "center": true, "points": 44}, {"small": "taken with a green stick, odd inches left out", "center": true}, {"line": true}]
	var measures := MobyBowerMeasures.of(self)
	var found: Array[String] = measures.found if measures != null else [] as Array[String]
	for id: String in found:
		figures.append({"hand": MobyBowerMeasures.PLACES[id][2], "points": 46})
	if found.is_empty():
		figures.append({"hand": "No figures taken.", "points": 46})
	(data.pages as Array)[1] = figures
	_draw_page()
