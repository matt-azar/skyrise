extends Prop
## The board that says which number is served. Its lower line tells the player
## what their own matter is waiting for.

const FACE := Vector2(3.2, 0.42)
const PIXELS := Vector2i(1600, 210)

var _panel: WaitingPanel
var _drawing: Lamps
var _shown := ""


class Lamps extends Control:
	var number := 41
	var window := 7
	var advice := ""
	var is_quiet := false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("120d08"))
		var plain := Lettering.font("sign")
		var lit := Lettering.font("terminal")
		var amber := Color("ffb23e")
		if is_quiet:
			draw_string(lit, Vector2(0, 92), "THANK YOU FOR WAITING", HORIZONTAL_ALIGNMENT_CENTER, size.x, 96, amber)
		else:
			draw_string(plain, Vector2(60, 76), "NOW SERVING", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color("d8cba8"))
			draw_string(lit, Vector2(470, 108), "%02d" % number, HORIZONTAL_ALIGNMENT_LEFT, -1, 150, amber)
			draw_string(plain, Vector2(890, 76), "AT WINDOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color("d8cba8"))
			draw_string(lit, Vector2(1240, 108), str(window), HORIZONTAL_ALIGNMENT_LEFT, -1, 150, amber)
		draw_rect(Rect2(40, 124, size.x - 80, 3), Color("4a3a24"))
		draw_string(lit, Vector2(0, 186), advice, HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, Color("ff8a4a"))
		for x: int in range(0, int(size.x), 5): # The lamps' own grid.
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.07, 0.05, 0.03, 0.5), 1.0)
		for y: int in range(0, int(size.y), 5):
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.07, 0.05, 0.03, 0.5), 1.0)


func _ready() -> void:
	_drawing = Lamps.new()
	_panel = WaitingPanel.make(_drawing, PIXELS, FACE, 1.25)
	_panel.position = Vector3(0, 0.25, 0.083)
	add_child(_panel)
	FloorManager.when_complete(_join)


func _join() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau != null:
		bureau.changed.connect(_show)
		_show()


func _show() -> void:
	var bureau := WaitingBureau.of(self)
	var now := "%d %d %s %s" % [bureau.serving, bureau.serving_at, bureau.advice(), bureau.is_quiet]
	if now == _shown:
		return
	_shown = now
	_drawing.number = bureau.serving
	_drawing.window = bureau.serving_at
	_drawing.advice = bureau.advice()
	_drawing.is_quiet = bureau.is_quiet
	_panel.redraw()


func shown() -> String:
	return _shown
