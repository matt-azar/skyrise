extends Prop
## The lost and found: a box of coats with a few things under them.

const THINGS: Array[Array] = [
	["mitten_left", "Left mitten", "A left mitten."],
	["whistle", "Whistle", "A gym whistle."],
	["glasses", "Small glasses", "A child's glasses."],
	["tooth", "Tooth in an envelope", "The envelope says \"Rudy, second grade.\""],
	["sock", "Sock", "One white sock."],
]

var taken := 0


func _ready() -> void:
	remember()
	part(SchoolKit.picture("sign_lost", Vector2(0.3, 0.3)), Vector3(0, 0.2, 0.212))
	part(SchoolKit.shape("things/things", "Coats"), Vector3.ZERO)
	handle("Rummage", Vector3(0.62, 0.3, 0.44), Vector3(0, 0.38, 0), func(player: Player) -> void:
		sound("school_rummage", Vector3(0, 0.35, 0), -7.0)
		var right := Hands.has(self, "school_mitten")
		var pick: Array = THINGS[taken % THINGS.size()]
		taken += 1
		if right and pick[0] == "mitten_left":
			Hands.of(player).discard()
			Captions.say(self, "The left mitten is in the box. You leave the right one with it.")
			fact("school_mittens")
			return
		Hands.of(player).take(SchoolThings.held(pick[0], pick[1], pick[2])))


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = int(state)
