extends Prop
## The notices, pinned up: the best review each play has had.

const PLAYS := 3

var _slips: Array[Node3D] = []


func _enter_tree() -> void:
	add_to_group(&"radio_drama_notices")


func _ready() -> void:
	var stage := DramaStage.on(self)
	show_best(stage.best if stage != null else {})


func show_best(best: Dictionary) -> void:
	for slip: Node3D in _slips:
		slip.queue_free()
	_slips.clear()
	var plays: Array = RadioAir.data("drama").episodes
	for i: int in PLAYS:
		var slip := pivot(Vector3((i - 1) * 0.47, 0.03 - 0.02 * (i % 2), 0.031))
		slip.rotation.z = [0.03, -0.02, 0.015][i]
		_slips.append(slip)
		box(Vector3(0.41, 0.56, 0.002), Vector3.ZERO, "#ddd3bb r0.9", slip)
		ball(0.011, Vector3(0, 0.255, 0.006), ["#b8532a r0.3", "#1f5558 r0.3", "#d99a3a r0.3"][i], slip)
		var play: Dictionary = plays[i]
		var notice: Dictionary = best.get(play.id, {})
		_line("THE EVENING HALYARD", 0.019, 0.215, "masthead", slip)
		_line(play.title, 0.02, 0.172, "serif", slip, Color("a8481f"))
		if notice.is_empty():
			_line("No notice yet.\nThe paper is holding\na space.", 0.026, 0.0, "hand", slip, Color("8a7c62"))
		else:
			_line(notice.headline, 0.033, 0.095, "serif_bold", slip)
			_line(notice.words, 0.02, -0.035, "serif", slip)
			_line("%d of 100%s" % [int(notice.score), ", live" if notice.get("aired", false) else ""], 0.036, -0.19, "hand", slip, Color("2f4a86"))
			_line("W. Pell", 0.02, -0.24, "script", slip)


func _line(text: String, height: float, y: float, font: String, slip: Node3D, color := Color("2a241d")) -> void:
	var label := words(text, height, Vector3(0, y, 0.0025), color, font, slip)
	label.width = 0.36 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
