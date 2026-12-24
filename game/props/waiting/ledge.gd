extends Prop
## Somewhere to fill things out standing up. The pen is on a chain, and there is
## a pad to see if it works. Everybody draws the same thing.

const PAD := Vector2(0.15, 0.2)
const MOST := 14

var tries := 0

var _panel: WaitingPanel
var _paper: Scribbles
var _pen: Node3D
var _busy := false


class Scribbles extends Control:
	var tries := 0
	var drawn := 1.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("efe8d4"))
		draw_string(Lettering.font("sign"), Vector2(20, 34), "TRY PEN HERE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8a7456"))
		for i: int in tries:
			var dice := RandomNumberGenerator.new()
			dice.seed = 11 + i * 5
			var at := Vector2(70 + (i % 3) * 120 + dice.randf_range(-12, 12), 92 + (i / 3) * 84 + dice.randf_range(-10, 10))
			var line := PackedVector2Array()
			var loops := dice.randf_range(2.5, 4.5)
			for k: int in 60:
				var t := k / 59.0
				if i == tries - 1 and t > drawn:
					break
				if i % 7 == 6: # Once in a while, a house.
					var house: Array[Vector2] = [Vector2(-28, 26), Vector2(-28, -6), Vector2(0, -32), Vector2(28, -6), Vector2(28, 26), Vector2(-28, 26)]
					var f := t * 4.999
					line.append(at + house[int(f)].lerp(house[int(f) + 1], fmod(f, 1.0)))
				else:
					line.append(at + Vector2(-36 + 72 * t, 0) + Vector2(cos(t * TAU * loops), sin(t * TAU * loops)) * 20.0)
			if line.size() > 1:
				draw_polyline(line, WaitingKit.PEN if i % 4 != 2 else Color(WaitingKit.PEN, 0.35), 3.0, true)


func _ready() -> void:
	remember()
	_paper = Scribbles.new()
	_panel = WaitingPanel.make(_paper, Vector2i(380, 507), PAD, 0.08)
	_panel.position = Vector3(0.42, 1.0725, 0.16)
	_panel.rotation = Vector3(-PI / 2.0, 0, 0.06)
	add_child(_panel)
	_pen = pivot(Vector3(0.24, 1.078, 0.14))
	_pen.rotation = Vector3(0, 0.5, 0)
	part(WaitingKit.join([[Blocks.cylinder_mesh(Vector3(0.009, 0.13, 0.009), "#2a2520 r0.4"), WaitingKit.at(0, 0, 0, Vector3(PI / 2, 0, 0))]]), Vector3.ZERO, _pen)
	tube([Vector3(0.24, 1.08, 0.08), Vector3(0.16, 1.074, 0.0), Vector3(0.1, 1.074, 0.03), Vector3(0.02, 1.074, -0.08), Vector3(0.0, 1.1, -0.2)], 0.0022, "#a39d90 r0.3 m0.8")
	handle("Try the pen", Vector3(0.5, 0.12, 0.34), Vector3(0.36, 1.1, 0.13), _on_used)


func capture() -> Variant:
	return tries


func restore(state: Variant) -> void:
	tries = int(state)
	_paper.tries = tries
	_panel.redraw()


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	if tries >= MOST: # A clean page.
		tries = 0
		sound("page", _panel.position, -10.0)
	tries += 1
	_paper.tries = tries
	sound("pen_scratch", _panel.position, -10.0, randf_range(0.9, 1.1))
	var home := _pen.transform
	var there := Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), _panel.position + Vector3(0.02, 0.05, 0.03))
	var move := create_tween()
	move.tween_property(_pen, "transform", there, 0.2)
	move.tween_method(func(t: float) -> void:
		_paper.drawn = t
		_pen.position = there.origin + Vector3(sin(t * 24.0) * 0.012, 0, cos(t * 24.0) * 0.008)
		_panel.redraw(), 0.0, 1.0, 0.8)
	move.tween_property(_pen, "transform", home, 0.25)
	move.tween_callback(func() -> void:
		_busy = false
		if tries == 1:
			Captions.say(self, "(It works.)")
		elif tries == 7:
			Captions.say(self, "(You drew a house. You weren't thinking of one.)"))
