extends Prop
## Lines made fast on the whale's teeth along the rail. Lay a hand on one and something aloft answers.

## Each: what it is, and what comes of touching it. A place on the rail starts at its own.
const LINES: Array[Array] = [
	["Fore topsail halyard. It is as tight as a fiddle.", "moby_ship_line", 1.0],
	["The main brace. The yard shifts a hand’s breadth and thinks better of it.", "moby_ship_yard", 0.9],
	["Clew line. It gives, then takes back what it gave.", "moby_ship_line", 1.2],
	["This tooth is loose in its hole. They mostly are, at that age.", "moby_ship_tooth", 1.0],
	["Buntline. A little snow comes down from somewhere.", "moby_ship_line", 1.1],
	["The tooth is as long as your hand. There were about fifty in the jaw.", "moby_ship_tooth", 0.85],
	["Topgallant sheet. Not in use since the last captain, or the one before.", "moby_ship_yard", 1.15],
	["Somebody has scratched a tally into the root, and stopped at 19.", "moby_ship_tooth", 1.1],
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
