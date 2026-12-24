class_name DinerJukeRequests
extends Prop
## Tonight's requests, in chalk. Add a line and the Stardial plays it. What has been played is crossed out.

const LINES := 6
const ASKED: Array[Array] = [["one_more_song", "for Ivy"], ["comet_hop", "from the 4-H table"], ["cha_cha_lot", "June"], ["two_forks", "last space, back row"], ["satellite", "Ruthie, age 9"],
	["blue_plate", "Skip. LOUD"], ["knee_slap", "Dot says sit down"], ["undertow", "the turquoise car"], ["main_street", "everybody"], ["slow_orbit", "Walter, 10:26"], ["turkey", "not funny, Mel"]]
const CHALK: Array[Color] = [Color("f2f0e6"), Color("f3d98a"), Color("f2b2c2"), Color("bfe3dc")]

var written := 3 # How many of ASKED there are, on from the first
var played: Array = ["comet_hop"]
var _rows: Array[Label3D] = []
var _strikes: Array[MeshInstance3D] = []
var _box: DinerJukeBox


func _ready() -> void:
	remember()
	var title := words("Requests", 0.17, Vector3(0, 0.835, 0.013), Color("f2f0e6"), "script")
	title.visibility_range_end = 14.0
	for i: int in LINES:
		var row := words("", 0.095, Vector3(-0.68, 0.67 - i * 0.112, 0.013), CHALK[i % 4], "hand")
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.rotation.z = [0.01, -0.012, 0.006, 0.014, -0.008, 0.004][i]
		row.visibility_range_end = 10.0
		_rows.append(row)
		var strike := box(Vector3(1.0, 0.006, 0.001), Vector3(0, 0.665 - i * 0.112, 0.014), "#e8e6dc r1.0")
		strike.rotation.z = row.rotation.z
		_strikes.append(strike)
	handle("Make a request", Vector3(1.5, 0.95, 0.1), Vector3(0, 0.47, 0.04), _ask)
	FloorManager.when_complete(_join)
	_show()


func capture() -> Variant:
	return {"written": written, "played": played}


func restore(state: Variant) -> void:
	written = int((state as Dictionary).written)
	played = ((state as Dictionary).played as Array).duplicate()
	_show()


func _join() -> void:
	_box = DinerJukeBox.of(self)
	if _box != null:
		_box.began.connect(func(side: int) -> void:
			var id := String(DinerJukeRecords.side(side).id)
			if _on_board().any(func(line: Array) -> bool: return line[0] == id) and id not in played:
				played.append(id)
				_show())


## The lines there is room for, the newest last.
func _on_board() -> Array:
	var found: Array = []
	for i: int in range(maxi(0, written - LINES), written):
		found.append(ASKED[i % ASKED.size()])
	return found


func _ask(_player: Player) -> void:
	var line: Array = ASKED[written % ASKED.size()]
	var side := DinerJukeRecords.find(line[0])
	if _box != null and (_box.queue.size() >= DinerJukeBox.MOST_QUEUED or side in _box.queue):
		Captions.say(self, "They're still working on the last ones.", 2.5)
		return
	written += 1
	played.erase(line[0])
	sound(DinerJukeRecords.SOUND + "step", Vector3(0, 0.4, 0.02), -14.0, 1.8)
	if _box != null:
		_box.select(side)
	_show()


func _show() -> void:
	var lines := _on_board()
	for i: int in LINES:
		var there := i < lines.size()
		_rows[i].text = "%s, %s" % [DinerJukeRecords.title(DinerJukeRecords.find(lines[i][0])), lines[i][1]] if there else ""
		var wide := _rows[i].font.get_string_size(_rows[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		_rows[i].pixel_size = minf(0.095 / 64.0, 1.36 / maxf(wide, 1.0))
		_strikes[i].visible = there and lines[i][0] in played
		_strikes[i].scale.x = wide * _rows[i].pixel_size
		_strikes[i].position.x = -0.68 + wide * _rows[i].pixel_size / 2.0
