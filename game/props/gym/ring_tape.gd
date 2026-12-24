extends GymRingProp
## The tale of the tape: the player's column fills in as they weigh, punch and
## spar. Gerald's never changes. The origin is the middle of the board.

const ROWS: Array[Array] = [["WEIGHT", "102"], ["REACH", "25"], ["PUNCH", "-"], ["SPEED BAG", "-"], ["LAST ROUND", "0"], ["NERVES", "NONE"]]
const STEP := 0.135

var _yours: Array[Label3D] = []


func _ready() -> void:
	add_to_group(GymClub.LISTENERS)
	for i: int in ROWS.size():
		var y := 0.2 - i * STEP
		words(ROWS[i][0], 0.055, Vector3(0, y, 0.016), Color("e4572e"), "bold")
		words(ROWS[i][1], 0.088, Vector3(0.33, y, 0.016), Color("1c2b4a"), "round")
		_yours.append(words("", 0.088, Vector3(-0.33, y, 0.016), Color("1c2b4a"), "round"))
	words("TALE OF THE TAPE", 0.1, Vector3(0, 0.5, 0.016), Color("f1ece0"), "round")
	words("YOU", 0.085, Vector3(-0.31, 0.345, 0.016), Color("1c2b4a"), "round")
	words("GERALD", 0.085, Vector3(0.31, 0.345, 0.016), Color("1c2b4a"), "round")
	FloorManager.when_complete(fill)


func heard(_what: StringName, _details: Dictionary) -> void:
	FloorManager.when_complete(fill) # After whoever spoke has written it down.


func fill() -> void:
	var weight := float(Facts.value("gym.weight", NAN))
	var spar: Array = Facts.value("gym.gerald", [])
	var column: Array[String] = ["?" if is_nan(weight) else str(roundi(weight)), "28", GymClub.written("bag_punch", GymClub.best("bag_punch")).trim_suffix(" lb"),
			GymClub.written("speed_bag", GymClub.best("speed_bag")), "-" if spar.is_empty() else str(roundi(spar[0])), "FINE"]
	for i: int in column.size():
		_yours[i].text = column[i]
	if not spar.is_empty():
		(_yours[4]).text = str(roundi(spar[0]))
