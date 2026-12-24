extends Prop
## Orders come in for somebody. Stack what each ticket says before it curls.

const PARTS: Array[String] = ["bun", "patty", "cheese", "lettuce", "tomato", "onion", "pickle", "top"]
const HEIGHTS: Dictionary[String, float] = {"bun": 0.02, "patty": 0.016, "cheese": 0.004, "lettuce": 0.008, "tomato": 0.008, "onion": 0.006, "pickle": 0.005, "top": 0.035}
const FIRST_SECONDS := 16.0

var _station: PropStation
var _ticket: Label3D
var _bar: MeshInstance3D
var _stack: Node3D
var _order: Array[String] = []
var _done: Array[String] = []
var _left := 0.0
var _served := 0
var _spoiled := 0
var _sizzle: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_stack = pivot(Vector3(0, 0.925, 0.12))
	var paper := pivot(Vector3(0, 1.34, -0.2))
	box(Vector3(0.24, 0.36, 0.002), Vector3.ZERO, "#f6f2e4 r0.9", paper)
	_ticket = words("", 0.03, Vector3(0, 0, 0.004), Color("26241f"), "typed", paper)
	_bar = box(Vector3(0.22, 0.008, 0.004), Vector3(0, 0.186, 0.002), "#c02828 r0.5", paper)
	for i: int in PARTS.size():
		var at := Vector3((i - 3.5) * 0.17, 0.94, -0.1)
		for j: int in 3:
			var layer := FoodCourt.layer_of_burger(PARTS[i])
			layer.position = at + Vector3(0.003 * j, j * HEIGHTS[PARTS[i]], 0)
			layer.rotation.y = j
			add_child(layer)
			for mesh: Node in layer.find_children("*", "GeometryInstance3D", true, false):
				(mesh as GeometryInstance3D).visibility_range_end = SMALL_REACH
		words(str(i + 1), 0.03, Vector3(at.x, 0.93, -0.02), Color("2a2a2e"), "bold").rotation.x = -PI / 2.0
	Blocks.light_from_probes(self)
	_sizzle = loop("loop_sizzle", Vector3(1.2, 0.95, 0), -22.0, 8.0)
	_station = station("Work the line", "[1]-[8]  Add a layer   [Q]  Start again   [Esc]  Clock out", Vector3(1.5, 0.6, 0.5), Vector3(0, 1.15, 0.1), Vector3(0, 1.6, 0.72), Vector3(0, 1.05, -0.05))
	_station.began.connect(func() -> void:
		_served = 0
		_spoiled = 0
		_sizzle.play()
		_next())
	_station.finished.connect(_clock_out)
	_station.pressed.connect(_on_pressed)
	_show_idle()


func capture() -> Variant:
	return int(Facts.value("food_court.best_shift", 0))


func restore(_state: Variant) -> void:
	_show_idle()


func _show_idle() -> void:
	_ticket.text = "PATTY'S\n\nSHIFT OPEN\n\nBEST SHIFT\n%d served\n\nIVY  41 served" % int(Facts.value("food_court.best_shift", 0))


func _next() -> void:
	_clear()
	_order = ["bun"]
	var middle := PARTS.slice(1, 7)
	for i: int in mini(2 + _served / 3, 6):
		var kind: String = middle.pick_random()
		if kind == _order.back() and kind != "patty":
			kind = "patty"
		_order.append(kind)
	_order.append("top")
	_left = _seconds()
	var table := 57 if _served % 7 == 6 else randi_range(1, 56)
	var lines := PackedStringArray(["TABLE %d" % table, ""])
	for i: int in range(_order.size() - 1, -1, -1):
		lines.append("bun, " + ("top" if i > 0 else "bottom") if _order[i] in ["bun", "top"] else _order[i])
	if table == 57:
		lines.append("\nSAME AS EVER")
	_ticket.text = "\n".join(lines)
	sound("printer", Vector3(0, 1.3, -0.2), -16.0)


func _seconds() -> float:
	return maxf(FIRST_SECONDS - _served * 0.6, 6.0)


func _clear() -> void:
	_done.clear()
	for layer: Node in _stack.get_children():
		layer.queue_free()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_clear()
		sound("splat", _stack.position, -10.0)
		return
	var which := Captions.picked(event)
	if which < 0 or which >= PARTS.size() or _left <= 0.0:
		return
	var kind := PARTS[which]
	var layer := FoodCourt.layer_of_burger(kind)
	var height := 0.0
	for below: String in _done:
		height += HEIGHTS[below]
	_stack.add_child(layer)
	Blocks.light_from_probes(layer)
	layer.position.y = height + 0.1
	layer.rotation.y = randf() * TAU
	create_tween().tween_property(layer, "position:y", height, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	sound("splat", _stack.position, -14.0, randf_range(1.1, 1.4))
	_done.append(kind)
	if _done[-1] != _order[_done.size() - 1]:
		_spoil()
	elif _done.size() == _order.size():
		_served += 1
		sound("order_bell", _stack.position, -6.0)
		_left = 0.0
		Captions.say(self, ["Order up.", "Somebody will love that.", "Up.", "Gone when you look again."].pick_random(), 1.2)
		_after(0.7)


func _spoil() -> void:
	_spoiled += 1
	_left = 0.0
	sound("wrong", _stack.position, -10.0)
	Captions.say(self, "Three spoiled. Shift over." if _spoiled >= 3 else "Not what the ticket says. %d of 3." % _spoiled, 1.6)
	_after(1.2)


func _after(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if not _station.in_use():
		return
	if _spoiled >= 3:
		_station.leave()
	else:
		_next()


func _process(delta: float) -> void:
	if not _station.in_use() or _left <= 0.0:
		return
	_left -= delta
	_bar.scale.x = maxf(_left / _seconds(), 0.001)
	if _left <= 0.0:
		_spoil()


func _clock_out() -> void:
	_sizzle.stop()
	_clear()
	_bar.scale.x = 1.0
	if _served > int(Facts.value("food_court.best_shift", 0)):
		Facts.put("food_court.best_shift", _served)
	if _served > 0 and is_inside_tree():
		Captions.say(self, "%d served. Nobody came to collect them, but they are gone." % _served)
	_show_idle()
