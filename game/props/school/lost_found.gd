extends Prop
## The lost and found. There is always one more thing in it.

const THINGS: Array[Array] = [
	["mitten_left", "Left mitten", "A left mitten. It's warm."],
	["whistle", "Whistle", "A whistle. You decide not to."],
	["glasses", "Small glasses", "Your prescription, as it happens."],
	["tooth", "Tooth in an envelope", "\"Rudy, second grade.\" It has been through the mail."],
	["sock", "Sock", "The other sock. It's damp."],
]

var taken := 0


func _ready() -> void:
	remember()
	part(SchoolKit.picture("sign_lost", Vector2(0.3, 0.3)), Vector3(0, 0.24, 0.212))
	var heap := pivot(Vector3(0, 0.31, 0))
	for i: int in 9: # Coats, mostly.
		rounded(Vector3(0.26, 0.09, 0.2), 0.04, Vector3(sin(i * 2.1) * 0.14, sin(i * 5.0) * 0.03, cos(i * 1.7) * 0.07), ["#b23a2c r1", "#2f5f86 r1", "#c8923a r1", "#3f6555 r1", "#8a5a7a r1"][i % 5], heap).rotation = Vector3(sin(i) * 0.3, i * 1.3, cos(i * 3.0) * 0.3)
	handle("Rummage", Vector3(0.62, 0.3, 0.44), Vector3(0, 0.38, 0), func(player: Player) -> void:
		sound("school_rummage", Vector3(0, 0.35, 0), -7.0)
		var right := Hands.has(self, "school_mitten")
		var pick: Array = THINGS[taken % THINGS.size()]
		taken += 1
		if right and pick[0] == "mitten_left":
			Hands.of(player).discard()
			Captions.say(self, "The left one was on top. You leave the pair together.")
			fact("school_mittens")
			return
		Hands.of(player).take(SchoolThings.held(pick[0], pick[1], pick[2])))


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = int(state)
