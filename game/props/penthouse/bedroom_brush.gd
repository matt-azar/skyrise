extends PenthouseRoom
## A silver-backed hairbrush and a hand mirror lying face down.

const LINES: Array[String] = ["Thirty-eight, thirty-nine, forty.", "There is one long hair in it. It isn't yours.", "Your hair has never looked better. Nobody can confirm this."]

var _strokes := 0
var _busy := false
var _turned := false


func _ready() -> void:
	var brush := pivot(Vector3(-0.07, 0, 0))
	brush.rotation.y = 0.35
	part(Shapes.sphere(Vector3(0.062, 0.022, 0.11), Blocks.material("pent_brass")), Vector3(0, 0.03, -0.05), brush)
	rounded(Vector3(0.05, 0.022, 0.092), 0.005, Vector3(0, 0.013, -0.05), "#d9c9a4 r1", brush)
	tube([Vector3(0, 0.029, 0.0), Vector3(0, 0.026, 0.05), Vector3(0, 0.024, 0.12)], 0.007, "pent_brass", brush)
	merge_parts(brush)
	handle("Brush your hair", Vector3(0.1, 0.07, 0.22), Vector3(-0.07, 0.03, 0.02), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound(S + "hairbrush", Vector3.ZERO, -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(brush, "position", Vector3(-0.05, 0.22, 0.16), 0.25)
		for i: int in 3:
			tween.tween_property(brush, "position", Vector3(-0.05, 0.12, 0.18), 0.3)
			tween.tween_property(brush, "position", Vector3(-0.05, 0.24, 0.16), 0.24)
		tween.tween_property(brush, "position", Vector3(-0.07, 0, 0), 0.3)
		tween.tween_callback(func() -> void:
			_busy = false
			Captions.say(self, LINES[_strokes % LINES.size()])
			_strokes += 1))
	var glass := pivot(Vector3(0.09, 0.012, 0))
	glass.rotation = Vector3(0, -0.25, PI)
	cylinder(0.055, 0.012, Vector3(0, 0, -0.05), "pent_brass", glass)
	cylinder(0.048, 0.0135, Vector3(0, 0.0004, -0.05), "#a9aca8 r0.16 m1", glass)
	tube([Vector3(0, 0, 0.0), Vector3(0, 0, 0.12)], 0.007, "pent_brass", glass)
	merge_parts(glass)
	handle("Turn over the hand mirror", Vector3(0.12, 0.05, 0.24), Vector3(0.09, 0.02, 0.01), func(_player: Player) -> void:
		_turned = not _turned
		sound(S + "piece_up", Vector3(0.09, 0, 0), -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(glass, "position:y", 0.08, 0.18)
		tween.parallel().tween_property(glass, "rotation:z", 0.0 if _turned else PI, 0.36)
		tween.tween_property(glass, "position:y", 0.012, 0.16)
		if _turned:
			Captions.say(self, "Only the ceiling, from this angle."))
