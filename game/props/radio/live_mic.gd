extends Prop
## A microphone somebody left at the right height.

const WORDS: Array[String] = ["It was already on.", "One, two.", "The room gets a little quieter."]

@export var head := Vector3(0, 1.35, 0.0)

var _taps := 0


func _ready() -> void:
	handle("Tap the microphone", Vector3(0.14, 0.2, 0.14), head, _tap)


func _tap(_player: Player) -> void:
	sound("radio_mic_tap", head, -4.0, randf_range(0.95, 1.05))
	var air := RadioAir.on(self)
	if air != null and air.is_open(RadioAir.Channel.MIC) and not air.is_busy(RadioAir.Channel.MIC):
		air.play(RadioAir.Channel.MIC, Sounds.stream("radio_mic_tap"), &"voice", "live_tap", to_global(head))
	_taps += 1
	if _taps % 3 == 0:
		Captions.say(self, WORDS[(_taps / 3 - 1) % WORDS.size()])
