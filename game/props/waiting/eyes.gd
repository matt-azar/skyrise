extends Prop
## An eye test. One, or two? It is never the letters that are in doubt.

const EYE := Vector3(0, 1.21, 0.42)
## [what the chart says, how blurred each lens is, are they the same]
const CHARTS: Array[Array] = [
	["E\nF P\nT O Z", 6.0, 0.0], ["L\nO O\nK S", 0.0, 5.0], ["O K\nT O\nM E", 2.5, 2.5], ["Y O U\nC A N\nR E S T", 3.5, 0.0], ["Y O U R\nE Y E S\nN O W", 0.0, 0.0],
]

var _station: PropStation
var _panel: WaitingPanel
var _chart: Chart
var _voice: Voice
var _round := -1
var _lens := 0


class Chart extends Control:
	var text := ""
	var blur := 0.0
	var lens := 0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		var middle := size / 2.0
		draw_circle(middle, 330.0, Color("f3ecd6"))
		if text.is_empty():
			return
		var face := Lettering.font("serif_bold")
		var y := 210.0
		var points := 150
		for line: String in text.split("\n"):
			var spread := blur * 4.0
			var copies := 1 if blur <= 0.0 else 12
			for i: int in copies:
				var way := Vector2.from_angle(TAU * i / copies) * spread
				draw_string(face, Vector2(0, y + points * 0.35) + way, line, HORIZONTAL_ALIGNMENT_CENTER, size.x, points, Color(0.08, 0.07, 0.06, 1.0 if copies == 1 else 0.16))
			y += points * 1.05
			points = int(points * 0.8)
		draw_string(Lettering.font("sign"), Vector2(0, 606), "ONE" if lens == 0 else "TWO", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color("8a4a2a"))


func _ready() -> void:
	_station = station("Look into the machine", "[1]  Lens one      [2]  Lens two      [Enter]  That one's clearer      [Esc]  Blink", Vector3(0.5, 0.5, 0.45), Vector3(0, 1.15, 0.12), Vector3(0, 1.215, 0.3), Vector3(0, 1.215, 0))
	_station.field_of_view = 60.0
	_station.began.connect(_start)
	_station.finished.connect(func() -> void:
		_panel.hide()
		_round = -1)
	_station.pressed.connect(_on_pressed)
	_chart = Chart.new()
	_panel = WaitingPanel.make(_chart, Vector2i(1280, 720), Vector2(0.1422, 0.08), 1.0)
	_panel.position = Vector3(0, 1.215, 0.235)
	_panel.hide()
	add_child(_panel)
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0), -4.0)


func _start() -> void:
	_panel.show()
	_round = 0
	_choose_lens(0)


func _choose_lens(lens: int) -> void:
	_lens = lens
	_chart.text = CHARTS[_round][0]
	_chart.blur = CHARTS[_round][1 + lens]
	_chart.lens = lens
	_panel.redraw()
	sound("waiting_lens", Vector3(0, 1.2, 0.2), -10.0)
	_voice.speak("waiting/eyes_%d" % (lens + 1))


func _on_pressed(event: InputEvent) -> void:
	if _round < 0 or _round >= CHARTS.size():
		return
	var picked := Captions.picked(event)
	if picked in [0, 1]:
		_choose_lens(picked)
	elif event.is_action_pressed(&"left"):
		_choose_lens(0)
	elif event.is_action_pressed(&"right"):
		_choose_lens(1)
	elif event.is_action_pressed(&"fire") and _station.is_held() or WaitingKit.is_enter(event):
		decide()


func decide() -> void:
	var same: bool = CHARTS[_round][1] == CHARTS[_round][2]
	_round += 1
	if _round >= CHARTS.size():
		fact("waiting_eyes")
		_voice.speak("waiting/eyes_done")
		_round = CHARTS.size()
		_chart.text = ""
		_panel.redraw()
		_station.say_hint("[Esc]  Look up")
		return
	_choose_lens(0)
	if same:
		_voice.speak("waiting/eyes_same")
