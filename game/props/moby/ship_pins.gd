extends Prop
## Lines made fast on the whale's teeth along the rail. Lay a hand on one and something aloft answers.

## Each: what it is, and what comes of touching it. A place on the rail starts at its own.
const LINES: Array[Array] = [
	["Fore topsail halyard. It is hauled tight.", "moby_ship_line", 1.0],
	["Main brace. It turns the main yard.", "moby_ship_yard", 0.9],
	["Clew line. It hauls up the corner of a sail.", "moby_ship_line", 1.2],
	["This pin is a sperm whale’s tooth. It is loose in its hole.", "moby_ship_tooth", 1.0],
	["Buntline. It gathers the foot of a sail.", "moby_ship_line", 1.1],
	["A sperm whale’s tooth, as long as your hand.", "moby_ship_tooth", 0.85],
	["Topgallant sheet. It holds the sail down to the yard.", "moby_ship_yard", 1.15],
	["There is a tally of nineteen scratched into the tooth.", "moby_ship_tooth", 1.1],
]

@export var first := 0

var next := 0


func _ready() -> void:
	next = first
	handle("Try the line", Vector3(1.0, 0.42, 0.34), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		var one: Array = LINES[next % LINES.size()]
		next += 1
		sound(one[1], Vector3(0, 0.1, 0), -4.0, one[2])
		if one[1] != "moby_ship_tooth": # The block overhead answers.
			get_tree().create_timer(0.35).timeout.connect(func() -> void: sound("moby_ship_block", Vector3(0, 5.0, 0), -8.0, one[2]))
		Captions.say(self, one[0], 4.0))
