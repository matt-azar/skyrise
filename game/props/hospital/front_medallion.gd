extends Prop
## The words round the brass circle in the lobby's floor.

const WORDS := "HALE MEMORIAL HOSPITAL  ·  FOUNDED 1889  ·  "
const RADIUS := 1.285


func _ready() -> void:
	var made := BowlingAssembly.new()
	for half: int in 2:
		for i: int in WORDS.length():
			var angle := PI * half + PI * (i + 0.5) / WORDS.length()
			if WORDS[i] != " ":
				made.text(WORDS[i], 0.15, Vector3(sin(angle) * RADIUS, 0.0035, cos(angle) * RADIUS) + Vector3(-sin(angle), 0, -cos(angle)) * 0.04, "#b58a3e r0.32 m0.85", "sign", Vector3(-90, rad_to_deg(angle), 0))
	made.text("H", 0.52, Vector3(0, 0.0075, 0.17), "#ece9de r0.4", "serif_bold", Vector3(-90, 0, 0))
	part(made.build(), Vector3.ZERO)
