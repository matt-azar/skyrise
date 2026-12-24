extends Prop
## The microphone at the front of the stage. Speak into it, and the drums answer.

const HEAD := Vector3(0, 1.5, 0.02)
const LINES: Array[String] = [
	"\"Good evening. Is this on?\" It has been on since 1962.",
	"\"I came here with a small fortune. I started with a large one.\"",
	"\"My doctor told me to stop gambling. I bet I could, and lost.\"",
	"\"This place never closes. I asked the door. It didn't know how.\"",
	"\"You've been wonderful. Whoever you are.\"",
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
