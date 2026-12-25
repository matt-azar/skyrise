extends Prop
## The rules of the hall, framed on the wall.

const LINES: Array[String] = [
	"Pay at the shoe counter.",
	"No drinks on the rails.",
	"Chalk belongs on the cue.",
	"One foot on the floor.",
	"Put the cues back when you finish.",
	"Two games, then let others play.",
]


func _ready() -> void:
	words("House Rules", 0.105, Vector3(0, 1.93, 0.034), Color("d4622a"), "script")
	for i: int in LINES.size():
		var line := words("%d.  %s" % [i + 1, LINES[i]], 0.044, Vector3(-0.265, 1.79 - i * 0.068, 0.034), Color("26211c"), "sign_light")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words("Mr. Pell, Prop.  1962", 0.03, Vector3(0.12, 1.355, 0.034), Color("5a4a38"), "hand")
	handle("Read the rules", Vector3(0.68, 0.86, 0.06), Vector3(0, 1.69, 0.03), func(_player: Player) -> void:
		Captions.say(self, " ".join(PackedStringArray(LINES)), 7.0))
