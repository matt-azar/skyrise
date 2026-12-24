extends Prop
## Letters on a sign, from "signs" in data/gym/reception.json.

@export var sign := ""


func _ready() -> void:
	var facts: Dictionary = GymReception.data().signs.get(sign, {})
	if facts.is_empty():
		push_error("No sign called " + sign)
		return
	var made := BowlingAssembly.new()
	for line: Array in facts.lines:
		var x := float(line[2])
		if line[5] == "hand": # Its letters cross themselves, so they cannot be meshes.
			words(line[0], line[1], Vector3(x, line[3], facts.front), Color(String(line[4])), "hand")
			continue
		if int(line[6]) != 0:
			var face := Lettering.font(String(line[5]))
			x -= int(line[6]) * face.get_string_size(String(line[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * float(line[1]) / 64.0 / 2.0
		made.text(line[0], line[1], Vector3(x, line[3], facts.front), String(line[4]) + " r0.6", line[5])
	part(made.build(), Vector3.ZERO)
