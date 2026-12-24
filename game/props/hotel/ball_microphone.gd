class_name HotelBallMicrophone
extends Prop
## A microphone on the stage. The room gives everything back, a little changed.

const LINES: Array[Array] = [
	["Hello?", "Hello?", "...ello?"],
	["Good evening, everybody.", "Evening, everybody.", "...everybody."],
	["Is anybody there?", "Anybody there?", "...there."],
	["One more dance.", "One more.", "...one more. Please."],
	["Good night.", "Good night.", "...not yet."],
]

var spoken := 0

var _busy := false


func _ready() -> void:
	remember()
	handle("Speak into the microphone", Vector3(0.2, 0.34, 0.2), Vector3(0, 1.5, 0.02), func(_player: Player) -> void: speak())


func capture() -> Variant:
	return spoken


func restore(state: Variant) -> void:
	spoken = int(state)


func speak() -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_mic_tap", Vector3(0, 1.5, 0), -4.0)
	if spoken % 5 == 0:
		sound("hotel_mic_squeal", Vector3(0, 1.5, 0), -18.0)
	var line := LINES[spoken % LINES.size()]
	spoken += 1
	for i: int in line.size():
		Captions.say(self, line[i], 1.5)
		if i > 0:
			sound("hotel_mic_tap", Vector3(-6.0 * i, 1.5, 0), -8.0 - i * 5.0, 1.0 - i * 0.06)
		await get_tree().create_timer(1.35 + i * 0.25, false).timeout
	_busy = false
	fact("hotel_microphone")
