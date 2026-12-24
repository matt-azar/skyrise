class_name HauntedBlackboard
extends Prop
## Sums that are wrong until you look away. Somebody corrects them.

## Each is what was written, what it becomes, and a remark in the margin.
const SUMS: Array[Array] = [
	["7 x 8  =  54", "7 x 8  =  56", "Really."],
	["dust + time  =  furniture", "dust + time  =  us", ""],
	["heart  =  pump", "heart  =  pump + reasons", "See me."],
	["1 soul  =  20 grams", "1 soul  =  21 grams", "Weigh again."],
	["thunder  =  noise", "thunder  =  permission", "WAIT for it"],
	["death  =  ∞", "death  =  ∞ - 1", "One is enough"],
]
const LEFT := -1.02
const CHALK := Color("e4e6dc")

var fixed: Array = []

var _lines: Array[Label3D] = []
var _notes: Array[Label3D] = []
var _last: Label3D
var _wiped := false


func _ready() -> void:
	remember()
	for i: int in SUMS.size():
		var y := 1.05 - i * 0.165
		var line := words("", 0.105, Vector3(LEFT, y, 0.03), CHALK, "hand")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.shaded = true
		_lines.append(line)
		var note := words("", 0.075, Vector3(0.5, y - 0.02, 0.03), Color("e0a898"), "hand")
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.shaded = true
		_notes.append(note)
	_last = words("IT BEATS.", 0.34, Vector3(0, 0.62, 0.031), CHALK, "hand")
	_last.shaded = true
	handle("Wipe the board", Vector3(2.3, 1.15, 0.12), Vector3(0, 0.66, 0.04), _wipe)
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 0.7, 0.1), correct_one)
	_show()


## Fixes the next sum. Only called while nobody can see it.
func correct_one() -> void:
	if not HauntedLab.is_near(self, 14.0):
		return
	if _wiped:
		_wiped = false
		fixed.clear()
	else:
		for i: int in SUMS.size():
			if not i in fixed:
				fixed.append(i)
				break
	sound("haunted_lab_chalk", Vector3(0, 0.7, 0), -14.0, randf_range(0.9, 1.1))
	_show()


func _wipe(_by: Player) -> void:
	sound("bowling_chalkboard" if _wiped else "hotel_wipe", Vector3(0, 0.7, 0), -10.0)
	Captions.say(self, "The board is clean. It won't last." if not _wiped else "Clean enough. Look away for a bit.")
	_wiped = true
	_show()


func _show() -> void:
	var machine := HauntedLab.machine(self)
	var works := machine != null and machine.done
	_last.visible = works and not _wiped
	for i: int in SUMS.size():
		_lines[i].visible = not _wiped and not works
		_notes[i].visible = not _wiped and not works
		_lines[i].text = String(SUMS[i][1 if i in fixed else 0])
		_notes[i].text = String(SUMS[i][2]) if i in fixed else ""


func capture() -> Variant:
	return {"fixed": fixed.duplicate(), "wiped": _wiped}


func restore(state: Variant) -> void:
	fixed.assign((state as Dictionary).get("fixed", []))
	for i: int in fixed.size():
		fixed[i] = int(fixed[i])
	_wiped = (state as Dictionary).get("wiped", false)
	_show()
