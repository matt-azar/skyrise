class_name SecurityBlackboard
extends Prop
## A blackboard: the rules on the left, which nobody may wipe, and room on the
## right to draw with the mouse or the stick.

const PIXELS := Vector2i(1560, 720)
const SIZE := Vector2(2.6, 1.2)
const MIDDLE := Vector3(0, 1.62, 0.036)
const OWN := Rect2(720, 30, 810, 660) # The part to draw on.
const CHALKS: Array[Color] = [Color("e9ebe2"), Color("f0c860"), Color("ea9a86")]
const MOST := 6000 # Points, so that a save stays small.
const RULES: Array[String] = ["1.  Read the log first.", "2.  Check the doors.", "3.  Then the lights.", "4.  Write down the time.",
		"5.  Rest your eyes.", "6.  Tea is at four."]

## Lines of chalk. Each is a color's number and then x, y, x, y in pixels.
var lines: Array[Array] = []
var chalk := 0

var _station: PropStation
var _board: BackRoomArt
var _at := OWN.get_center()
var _drawing := false
var _mouse_down := false
var _stick: Node3D
var _heard := 0.0


func _ready() -> void:
	remember()
	_board = BackRoomArt.add(self, PIXELS, SIZE, MIDDLE, _paint, 0.1)
	_stick = pivot(_spot(_at))
	var piece := cylinder(0.007, 0.07, Vector3(0.012, 0.02, 0.03), "#e9ebe2 r1", _stick)
	piece.rotation = Vector3(0.9, 0.0, -0.4)
	_stick.hide()
	_station = station("Write on the blackboard", "", Vector3(SIZE.x, SIZE.y, 0.06), MIDDLE, Vector3(0.62, 1.62, 1.42), Vector3(0.62, 1.62, 0.0))
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_stick.show()
		_say_keys()
		set_process(true))
	_station.finished.connect(func() -> void:
		_stick.hide()
		_lift()
		_mouse_down = false
		set_process(false))
	set_process(false)


func _say_keys() -> void:
	_station.say_hint("Drag, or [W] [A] [S] [D] and hold [Space]  Draw      [1] [2] [3]  Chalk      [Q]  Wipe your side")


func _spot(at: Vector2) -> Vector3:
	return MIDDLE + Vector3((at.x / PIXELS.x - 0.5) * SIZE.x, (0.5 - at.y / PIXELS.y) * SIZE.y, 0.004)


## Goes on with the line, or begins one.
func draw_to(at: Vector2) -> void:
	at = at.clamp(OWN.position, OWN.end)
	_at = at
	if not _drawing:
		_drawing = true
		lines.append([chalk, roundi(at.x), roundi(at.y)])
		sound("security_training_chalk", _spot(at), -10.0, randf_range(0.95, 1.1))
	else:
		var line: Array = lines[-1]
		if Vector2(line[-2], line[-1]).distance_to(at) < 5.0:
			return
		line.append_array([roundi(at.x), roundi(at.y)])
		if Time.get_ticks_msec() / 1000.0 > _heard + 0.32:
			_heard = Time.get_ticks_msec() / 1000.0
			sound("security_training_chalk", _spot(at), -15.0, randf_range(0.8, 1.2))
	while _count() > MOST:
		lines.pop_front()
	_board.repaint()


func _lift() -> void:
	_drawing = false


func _count() -> int:
	var total := 0
	for line: Array in lines:
		total += line.size() / 2
	return total


func wipe() -> void:
	lines.clear()
	_lift()
	sound("security_training_wipe", _spot(OWN.get_center()), -8.0)
	_board.repaint()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = event.is_pressed()
		_lift()
		if _mouse_down:
			_follow_mouse((event as InputEventMouse).position)
	elif event is InputEventMouseMotion:
		_follow_mouse((event as InputEventMouse).position)
	elif event.is_action_pressed(&"extra"):
		wipe()
	else:
		var which := Captions.picked(event)
		if which >= 0 and which < CHALKS.size():
			chalk = which
			_lift()


func _follow_mouse(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(global_basis.z.normalized(), to_global(MIDDLE)).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return
	var local := to_local(hit as Vector3) - MIDDLE
	var spot := Vector2(local.x / SIZE.x + 0.5, 0.5 - local.y / SIZE.y) * Vector2(PIXELS)
	if _mouse_down:
		draw_to(spot)
	else:
		_at = spot.clamp(OWN.position, OWN.end)


func _process(delta: float) -> void:
	var way := _station.stick()
	if way != Vector2.ZERO:
		_at = (_at + way * delta * 420.0).clamp(OWN.position, OWN.end)
	if _station.is_held():
		draw_to(_at)
	elif not _mouse_down:
		_lift()
	_stick.position = _spot(_at)


func _paint(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("1f3029"))
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in 46: # Old chalk that never quite comes off.
		var from := Vector2(dice.randf_range(0, PIXELS.x), dice.randf_range(0, PIXELS.y))
		on.draw_line(from, from + Vector2(dice.randf_range(80, 300), dice.randf_range(-40, 40)), Color(0.8, 0.88, 0.82, 0.022), dice.randf_range(20, 60))
	var white := Color(0.93, 0.94, 0.89, 0.92)
	BackRoomArt.write(on, "THE RULES", Vector2(50, 76), 82, Color("f0c860"), "hand", false)
	on.draw_line(Vector2(50, 122), Vector2(340, 116), Color("f0c860"), 5.0)
	for i: int in RULES.size():
		BackRoomArt.write(on, RULES[i], Vector2(50, 186 + i * 82), 68, white, "hand", false)
	BackRoomArt.write(on, "DO NOT WIPE", Vector2(52, 684), 32, Color(0.93, 0.94, 0.89, 0.5), "sign", false)
	on.draw_dashed_line(Vector2(695, 30), Vector2(695, 690), Color(0.93, 0.94, 0.89, 0.35), 4.0, 18.0)
	for line: Array in lines:
		var color := CHALKS[int(line[0]) % CHALKS.size()]
		var points := PackedVector2Array()
		for i: int in range(1, line.size() - 1, 2):
			points.append(Vector2(line[i], line[i + 1]))
		if points.size() > 1:
			on.draw_polyline(points, Color(color, 0.9), 8.0, true)
		on.draw_circle(points[0], 4.5, color)


func capture() -> Dictionary:
	return {"lines": lines.duplicate(true), "chalk": chalk}


func restore(state: Dictionary) -> void:
	lines.clear()
	for line: Array in state.get("lines", []):
		if line.size() >= 3:
			lines.append(line.duplicate())
	chalk = clampi(int(state.get("chalk", 0)), 0, CHALKS.size() - 1)
	_lift()
	_board.repaint()
