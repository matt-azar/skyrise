class_name HospitalNightLockers
extends HospitalNightDoors
## Eight staff lockers. What is inside comes from tools/floors/hospital_night.py, and
## one thing in each can be used.

const GLASSES: PackedStringArray = [
	"Everything is further away, and kinder.", "These are for reading. The far wall has become a rumor.", "These make it 1938.",
	"Somebody else's. They have seen a great deal of tennis.", "No glass in these at all. He has been happy with them for years.", "You can see perfectly. He would never think to look here.",
]
const JARS: PackedStringArray = ["Gerald. He has grown since you opened the door.", "Mother Superior. She keeps to herself.", "The Pink One. It would like the door shut."]

var _turns: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]


func _ready() -> void:
	super()
	var uses: Array[Array] = [
		["Fluff up the pillow", "mall_beds_pillow", ["Still warm.", "It sighs."]],
		["Take a peppermint", "crunch", ["Peg keeps them for callers. You can hear a peppermint, she says, and it helps.", "Another. She counts them, but not strictly."]],
		["Use the camera", "camera_flash", ["Click. Somewhere there is now a picture of the inside of a locker, looking surprised."]],
		["Read the labels", "", ["COAT. HOOK. SCARF. AIR.", "THIS SIDE UP. THIS SIDE ALSO.", "LABELS (SPARE). LABELS (IN USE)."]],
		["Wind the mouse", "hospital_night_squeak", ["It has somewhere to be, but not today."]],
		["Look in the jars", "clink", Array(JARS)],
		["Straighten the photograph", "", ["It was straight. Now it is straight again."]],
		["Try on his glasses", "clink", Array(GLASSES)],
	]
	for i: int in uses.size():
		var about: Array = uses[i]
		var at := Vector3(float(doors[i][1]), float(doors[i][2]) - 0.32, 0.0)
		handle(about[0], Vector3(0.36, 0.2, 0.3), at, func(_player: Player) -> void:
			var lines: Array = about[2]
			if not String(about[1]).is_empty():
				sound(about[1], at, -8.0)
			Captions.say(self, lines[_turns[i] % lines.size()], 3.2)
			_turns[i] += 1)


func _door_sound(now: bool, at: Vector3) -> void:
	sound("bowling_locker_open" if now else "bowling_locker_close", at, -12.0)


func _dress(which: int, hinge: Node3D, middle: Vector3, size: Vector3, side: float) -> void:
	var plate := HospitalNight.PLATES
	plate.position += Vector2(which % 2 * 256, which / 2 * 66)
	HospitalNight.picture(self, "panels", plate, Vector2(0.21, 0.0525), middle + Vector3(0, 0.29, 0.0108), hinge)
	for i: int in 4:
		for y: float in [0.375, -0.375]:
			rounded(Vector3(0.2, 0.008, 0.006), 0.002, middle + Vector3(0, y + (i - 1.5) * 0.018, 0.0105), "#b8b29e r0.4", hinge)
	var at := middle + Vector3(-side * (size.x / 2.0 - 0.05), 0.02, 0.01)
	rounded(Vector3(0.03, 0.1, 0.008), 0.003, at, "#b9bcbc r0.28 m0.85", hinge)
	rounded(Vector3(0.014, 0.045, 0.018), 0.004, at + Vector3(0, 0, 0.008), "#17307f r0.3", hinge)
