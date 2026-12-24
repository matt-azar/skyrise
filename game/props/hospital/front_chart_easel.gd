class_name HospitalFrontEasel
extends Prop
## The desk's copy of the visitor's chart, which writes itself up as tests are done,
## and the clipboard to take along.

const LEAN := -14.0

var _sheet: HospitalFrontSheet


func _ready() -> void:
	var board := pivot(Vector3(0, 0.026, -0.018))
	board.rotation_degrees.x = LEAN
	_sheet = HospitalFrontSheet.new()
	_sheet.name = "Chart"
	_sheet.lying = false
	_sheet.fresh = func() -> Dictionary: return HospitalFront.chart_doc(self)
	_sheet.position = Vector3(0, 0.19, 0.004)
	_sheet.scale = Vector3.ONE
	board.add_child(_sheet)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.1, 0.03, 0.01), 0.004, Vector3(0, 0.36, 0.006), HospitalFront.STEEL)
	HospitalFront.still(board, made)
	handle("Take your chart along", Vector3(0.28, 0.05, 0.12), Vector3(0, 0.035, 0.08), _take)
	var clip := pivot(Vector3(0, 0.02, 0.075))
	made = BowlingAssembly.new()
	made.rounded(Vector3(0.22, 0.008, 0.05), 0.003, Vector3.ZERO, HospitalFront.COBALT)
	made.text("YOUR CHART", 0.026, Vector3(0, 0.0045, 0.008), HospitalFront.ENAMEL, "sign", Vector3(-90, 0, 0))
	HospitalFront.still(clip, made)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.charted.connect(func(_test: String) -> void: _update())
			hospital.restored.connect(_update)
			hospital.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"admitted":
					_update())
		_update())


func _update() -> void:
	if not _sheet.player:
		_sheet.rewrite(HospitalFront.chart_doc(self))


func _take(player: Player) -> void:
	if Hands.has(self, HospitalFrontChart.NAME):
		Hands.of(player).discard()
		sound("clink", Vector3(0, 0.05, 0), -16.0, 0.7)
		Captions.say(self, "Back with the others.")
		return
	sound("clink", Vector3(0, 0.05, 0), -14.0, 0.7)
	Hands.of(player).take(HospitalFrontChart.clipboard())
	if not HospitalFront.memory(self).get("front_admitted", false):
		Captions.say(self, "Nobody minds. The form is there if you want one.")
