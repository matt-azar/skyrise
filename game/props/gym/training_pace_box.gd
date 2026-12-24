extends Prop
## Chooses how fast the pace light runs round the track.

const NAMES: Array[String] = ["OFF", "50", "40", "32", "27.5", "25"]
const DIAL := Vector3(0, 1.0, 0.065)

var _knob: Node3D
var _offer: GymOffer


func _ready() -> void:
	var face := BowlingAssembly.new()
	var tilt := Vector3(0, 0, 0)
	for i: int in NAMES.size():
		var way := _way(i)
		face.text(NAMES[i], 0.026, DIAL + Vector3(-sin(way), cos(way), 0) * 0.098, "#1c2b4a r0.6", "bold", tilt)
		face.box(Vector3(0.004, 0.014, 0.002), DIAL + Vector3(-sin(way), cos(way), 0) * 0.07, "#1c2b4a r0.6", Vector3(0, 0, rad_to_deg(way)))
	face.text("PACE LIGHT", 0.034, DIAL + Vector3(0, 0.155, 0), "#1c2b4a r0.6", "round")
	face.text("seconds a lap", 0.024, DIAL + Vector3(0, -0.13, 0), "#1c2b4a r0.6", "sign")
	part(face.build(), Vector3.ZERO)
	_knob = pivot(DIAL)
	var knob := BowlingAssembly.new()
	knob.cylinder(0.045, 0.03, Vector3(0, 0, 0.015), "#1c2b4a r0.35", Vector3(90, 0, 0))
	knob.box(Vector3(0.008, 0.04, 0.004), Vector3(0, 0.022, 0.031), "#f2b632 r0.5")
	part(knob.build(), Vector3.ZERO, _knob)
	_offer = GymOffer.add(self, Vector3(0.34, 0.44, 0.16), Vector3(0, 1.0, 0.0), _ask, _turn)
	FloorManager.when_complete(_show)


func _ask() -> String:
	var track := GymTrack.of(self)
	if track == null:
		return ""
	return "Turn on the pace light" if track.pace == 0 else "Pace light: %s seconds a lap" % NAMES[track.pace]


func _turn(_player: Player) -> void:
	var track := GymTrack.of(self)
	track.set_pace(track.pace + 1)
	sound("gym_training_lever", DIAL, -6.0, 1.1)
	if track.pace == 1:
		Captions.say(self, "It waits on the line. Cross it, and follow the light.")
	_show()


func _show() -> void:
	var track := GymTrack.of(self)
	if track != null:
		_knob.rotation.z = _way(track.pace)


func _way(i: int) -> float:
	return deg_to_rad(100.0 - i * 40.0)
