class_name PianoRoll
## One punched roll from data/music, made by tools/music/rolls.py.

const FOLDER := "res://data/music/"
const ROWS := 24 # Rows of paper a second.

var id := ""
var title := ""
var composer := ""
var year := 0
## What was left out or added, such as "abridged".
var note := ""
var seconds := 0.0
## Each is [start, length, midi note, force], in order of start.
var notes: Array = []
## Each is [down, up], in seconds.
var pedal: Array = []
var bars: Array = []

static var _read: Dictionary[String, PianoRoll] = {}


static func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == "json":
			result.append(file.get_basename())
	return result


## Returns null if there is no such roll.
static func of(id_wanted: String) -> PianoRoll:
	if not _read.has(id_wanted):
		var data := Building.read_json(FOLDER + id_wanted + ".json") if FileAccess.file_exists(FOLDER + id_wanted + ".json") else {}
		if data.is_empty():
			return null
		var roll := PianoRoll.new()
		roll.id = id_wanted
		roll.title = data.title
		roll.composer = data.composer
		roll.year = int(data.year)
		roll.note = data.note
		roll.seconds = data.seconds
		roll.notes = data.notes
		roll.pedal = data.pedal
		roll.bars = data.bars
		_read[id_wanted] = roll
	return _read[id_wanted]


## The holes, as a picture with a column for each key and time running down.
func paper() -> Image:
	var image := Image.create_empty(88, int((seconds + 1.0) * ROWS), false, Image.FORMAT_R8)
	for hole: Array in notes:
		var top := int(hole[0] * ROWS)
		var tall := maxi(int(hole[1] * ROWS) - 1, 1)
		image.fill_rect(Rect2i(int(hole[2]) - PianoVoice.LOW, top, 1, tall), Color.WHITE)
	return image
