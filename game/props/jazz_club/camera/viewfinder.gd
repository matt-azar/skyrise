class_name LullCameraFinder
extends CanvasLayer
## What is seen through the wire finder: the frame, its cross, and the camera's own
## shoulders around the edge of sight.

var plates := 6
var hint := ""
var frame := 0.62 ## The frame's height, as a share of the screen.

var _canvas: Control
var _sway := Vector2.ZERO


func _init() -> void:
	layer = 1
	name = "Finder"


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_finder)
	add_child(_canvas)


func show_plates(left: int) -> void:
	plates = left
	if _canvas != null:
		_canvas.queue_redraw()


## Lags a little when the player turns, as a wire held near the eye does.
func sway(by: Vector2) -> void:
	if by.distance_to(_sway) > 0.2:
		_sway = by
		_canvas.queue_redraw()


func opening() -> Rect2:
	var whole := _canvas.size
	var tall := whole.y * frame
	var size := Vector2(tall * LullCameraExposure.SHAPE, tall)
	return Rect2((whole - size) / 2.0, size)


func _draw_finder() -> void:
	var whole := _canvas.size
	var open := opening()
	var shade := Color(0.015, 0.013, 0.02, 0.62)
	_canvas.draw_rect(Rect2(0, 0, whole.x, open.position.y), shade)
	_canvas.draw_rect(Rect2(0, open.end.y, whole.x, whole.y - open.end.y), shade)
	_canvas.draw_rect(Rect2(0, open.position.y, open.position.x, open.size.y), shade)
	_canvas.draw_rect(Rect2(open.end.x, open.position.y, whole.x - open.end.x, open.size.y), shade)
	# The top of the camera, dark and out of focus, with the flash on the left.
	for i: int in 7:
		var soft := i * whole.y * 0.004
		var dark := Color(0.01, 0.01, 0.012, 0.24)
		_canvas.draw_rect(Rect2(open.position.x - whole.y * 0.05 - soft, whole.y * 0.9 - soft, open.size.x + whole.y * 0.1 + soft * 2.0, whole.y), dark)
		_canvas.draw_circle(Vector2(open.position.x - whole.y * 0.2, whole.y * 0.52), whole.y * 0.15 + soft, dark)
		_canvas.draw_rect(Rect2(open.position.x - whole.y * 0.235 - soft, whole.y * 0.6, whole.y * 0.07 + soft * 2.0, whole.y), dark)
	var thick := maxf(whole.y / 270.0, 2.0)
	var wire := Color(0.78, 0.76, 0.72)
	var lit := Color(1.0, 0.98, 0.93, 0.55)
	var held := Rect2(open.position + _sway, open.size)
	var bend := open.size.y * 0.035
	var ring := PackedVector2Array()
	for corner: Array in [[held.position + Vector2(bend, bend), PI], [Vector2(held.end.x - bend, held.position.y + bend), PI * 1.5], [held.end - Vector2(bend, bend), 0.0], [Vector2(held.position.x + bend, held.end.y - bend), PI / 2.0]]:
		for i: int in 7:
			ring.append((corner[0] as Vector2) + Vector2.from_angle(float(corner[1]) + PI / 2.0 * i / 6.0) * bend)
	ring.append(ring[0])
	_canvas.draw_polyline(ring, Color(0, 0, 0, 0.5), thick * 2.2, true)
	_canvas.draw_polyline(ring, wire, thick, true)
	_canvas.draw_polyline(ring, lit, thick * 0.35, true)
	var middle := held.get_center()
	for line: Array in [[Vector2(held.position.x, middle.y), Vector2(held.end.x, middle.y)], [Vector2(middle.x, held.position.y), Vector2(middle.x, held.end.y)]]:
		_canvas.draw_line(line[0], line[1], Color(0.1, 0.1, 0.1, 0.35), thick * 0.6, true)
		_canvas.draw_line(line[0], line[1], Color(0.8, 0.78, 0.74, 0.5), thick * 0.3, true)
	# The peep sight, in the middle of the screen, belongs inside the cross.
	_canvas.draw_arc(open.get_center(), whole.y * 0.012, 0.0, TAU, 32, Color(0.95, 0.72, 0.5, 0.8), thick * 0.5, true)
	var face := Lettering.font("typed")
	var big := roundi(whole.y * 0.026)
	var line := "%d %s left" % [plates, "plate" if plates == 1 else "plates"] if plates > 0 else "No plates left"
	_canvas.draw_string(face, Vector2(open.position.x, whole.y * 0.955), line, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color("e6dabd"))
	_canvas.draw_string(face, Vector2(open.position.x, whole.y * 0.955), hint, HORIZONTAL_ALIGNMENT_RIGHT, open.size.x, big, Color("e6dabd", 0.75))
