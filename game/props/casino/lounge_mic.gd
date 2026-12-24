extends Prop
## The microphone at the front of the stage. Speak into it, and the drums answer.

const HEAD := Vector3(0, 1.5, 0.02)
const LINES: Array[String] = [
	"\"Good evening, ladies and gentlemen. Welcome to the Tail Light.\"",
	"\"I came to Las Vegas with a small fortune. I started with a large one.\"",
	"\"My doctor told me to stop gambling. I bet him fifty dollars I could.\"",
	"\"Please welcome the Tail Light Trio.\"",
	"\"Thank you. Good night.\"",
]

var said := 0


func _ready() -> void:
	remember()
	handle("Say something", Vector3(0.18, 0.26, 0.18), HEAD, func(_player: Player) -> void: speak())


func capture() -> Variant:
	return {"said": said}


func restore(state: Variant) -> void:
	said = int(state.get("said", 0))


## A line, and a rimshot from the kit behind.
func speak() -> void:
	sound("radio_mic_tap", HEAD, -6.0)
	Captions.say(self, LINES[said % LINES.size()], 4.0)
	said += 1
	if said % LINES.size() == 1:
		return
	var drums := get_parent().get_node_or_null(^"LoungeDrums") as LiveInstrument
	if drums == null:
		return
	var hits: Array[Array] = [[1.9, "snare"], [2.06, "tom"], [2.34, "crash"], [2.34, "kick"]]
	for hit: Array in hits:
		get_tree().create_timer(float(hit[0]), false).timeout.connect(drums.play.bind([String(hit[1]), 0.8], -1))
