class_name LullDeskBlackboard
extends Prop
## Tonight's set in chalk: the tune, its key and how it goes. Tap one and the band plays it.
## The riff on the stand is written in at the bottom.

const CHALK := Color("e9e6da")
const TOP := 0.9
const LINE := 0.115

var _set: Array = []
var _ticks: Array[Label3D] = []
var _riff: Label3D
var _title: Label3D
var _lines: Array[Label3D] = []


func _ready() -> void:
	_set = Building.read_json(LullDeskTable.WORDS).set
	_title = words("TONIGHT", 0.085, Vector3(0, 1.05, 0.02), CHALK, "deco")
	for i: int in _set.size():
		var y := TOP - i * LINE
		var row: Dictionary = _set[i]
		_lines.append(_write("%d.  %s" % [i + 1, row.title], 0.066, Vector3(-0.74, y, 0.02), CHALK))
		_lines.append(_write(String(row.key), 0.06, Vector3(0.12, y, 0.02), Color("e8a58f")))
		_lines.append(_write(String(row.form), 0.046, Vector3(0.28, y, 0.02), Color("bcd0dc")))
		var tick := _write("✓", 0.07, Vector3(-0.82, y, 0.02), Color("e8a58f"))
		tick.font = Lettering.font("serif")
		tick.visible = false
		_ticks.append(tick)
		handle("Ask the band for this", Vector3(1.6, LINE - 0.01, 0.04), Vector3(0, y, 0.02), _call_for.bind(String(row.tune)))
	_riff = _write("", 0.066, Vector3(-0.74, 0.12, 0.02), Color("f0dc8c"))
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_on_raided)
	FloorManager.when_complete(_listen)


func _write(text: String, tall: float, at: Vector3, ink: Color) -> Label3D:
	var label := words(text, tall, at, ink, "hand")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _listen() -> void:
	var riffs := LullDeskRiffs.of(self)
	if riffs != null:
		riffs.changed.connect(_show)
	var band := LullBand.of(self)
	if band != null:
		band.started.connect(func(_tune: String) -> void: _show())
		band.ended.connect(func(_tune: String) -> void: _show())
	_show()


func _call_for(_by: Player, tune: String) -> void:
	var band := LullBand.of(self)
	sound("jazz_desk_chalk", Vector3(0, 0.6, 0.02), -8.0)
	if band != null:
		if band.playing and band.tune == tune:
			band.stop()
		else:
			band.play(tune)
	_show()


func _show() -> void:
	var band := LullBand.of(self)
	for i: int in _set.size():
		_ticks[i].visible = band != null and band.playing and band.tune == String(_set[i].tune)
	var riffs := LullDeskRiffs.of(self)
	var riff := riffs.current() if riffs != null else {}
	_riff.text = "Riff for no. 5:  " + ("“%s”" % riff.title if not riff.is_empty() else "none yet")


## While the club hides, the board has a penmanship lesson.
func _on_raided(hiding: bool) -> void:
	_title.text = "PENMANSHIP" if hiding else "TONIGHT"
	for i: int in _lines.size():
		_lines[i].visible = not hiding or i % 3 == 0
		if i % 3 == 0:
			_lines[i].text = String(["Aa Bb Cc Dd Ee Ff Gg", "The cat sat on the mat.", "The dog ran to the gate.", "The boat is on the lake.", "Keep your lines straight.", "1 2 3 4 5 6 7 8 9 0"][i / 3]) if hiding else "%d.  %s" % [i / 3 + 1, _set[i / 3].title]
	_riff.visible = not hiding
