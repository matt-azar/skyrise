class_name HospitalNightLockers
extends HospitalNightDoors
## Eight staff lockers. What is inside comes from tools/floors/hospital_night.py, and
## one thing in each can be used.


func _ready() -> void:
	super()
	var uses: Array[Array] = [
		["Fluff up the pillow", "mall_beds_pillow", ""],
		["Take a peppermint", "crunch", ""],
		["Use the camera", "camera_flash", ""],
		["Read the labels", "", "Coat. Scarf. Umbrella. Spare labels."],
		["Wind the mouse", "hospital_night_squeak", ""],
		["Look in the jars", "clink", "Three cultures, labeled Gerald, Mother Superior and The Pink One."],
		["Read the back of the photograph", "", "Ruth and Mama, 1938."],
		["Try on the glasses", "clink", "Reading glasses."],
	]
	for i: int in uses.size():
		var about: Array = uses[i]
		var at := Vector3(float(doors[i][1]), float(doors[i][2]) - 0.32, 0.0)
		handle(about[0], Vector3(0.36, 0.2, 0.3), at, func(_player: Player) -> void:
			if not String(about[1]).is_empty():
				sound(about[1], at, -8.0)
			if not String(about[2]).is_empty():
				Captions.say(self, about[2], 3.0))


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
