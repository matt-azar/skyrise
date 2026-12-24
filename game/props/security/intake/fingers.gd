extends Prop
## An ink slab and a card with ten boxes. Each finger is rolled in turn.

const PIXELS := Vector2i(800, 500)
const CARD := Vector2(0.32, 0.2)
const AT := Vector3(0.1, 0.912, 0.06)
const NAMES: Array[String] = ["thumb", "index", "middle", "ring", "little"]

var rolled: Array = []

var _at := 0
var _art: BackRoomArt
var _station: PropStation
var _roller: Node3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 10:
		rolled.append(false)
	var page := pivot(AT)
	page.rotation.x = -PI / 2.0
	_art = BackRoomArt.add(page, PIXELS, CARD, Vector3.ZERO, _paint, 0.12)
	_roller = pivot(Vector3(-0.27, 0.925, 0.06))
	cylinder(0.014, 0.1, Vector3(0, 0.012, 0), "#101012 r0.2", _roller).rotation.z = PI / 2.0
	tube([Vector3(0.056, 0.012, 0), Vector3(0.056, 0.03, 0.03), Vector3(0, 0.035, 0.04), Vector3(0, 0.035, 0.12)], 0.004, "chrome", _roller)
	_station = station("Give your fingerprints", "[A] [D]  Finger     [Space]  Roll it     [F]  Take the card", Vector3(0.7, 0.1, 0.36), Vector3(0, 0.94, 0.06), Vector3(0.06, 1.24, 0.25), Vector3(0.06, 0.91, 0.05))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_art.repaint)
	_station.finished.connect(_art.repaint)


func capture() -> Variant:
	return rolled


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), 10):
		rolled[i] = bool(state[i])
	_art.repaint()


func roll(finger: int) -> void:
	if _busy:
		return
	_busy = true
	sound("security_intake_ink", _roller.position, -6.0, randf_range(0.95, 1.1))
	var ink := create_tween()
	ink.tween_property(_roller, "position:z", 0.0, 0.18)
	ink.tween_property(_roller, "position:z", 0.06, 0.18)
	await ink.finished
	var is_new: bool = not rolled[finger]
	rolled[finger] = true
	sound("page", AT, -14.0, 1.4)
	_busy = false
	if false not in rolled:
		SecurityIntake.of(self).finish(&"fingers")
		if is_new:
			Captions.say(self, "All ten match a card already on file. That card is from 1931.")
	else:
		while rolled[_at]:
			_at = (_at + 1) % 10
	_art.repaint()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_at = posmod(_at + (1 if event.is_action_pressed(&"right") else -1), 10)
		_art.repaint()
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_at = (_at + 5) % 10
		_art.repaint()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		roll(_at)
	elif event.is_action_pressed(Hands.USE) and event is not InputEventMouseButton:
		_take_card()


func _take_card() -> void:
	if true not in rolled or _busy:
		Captions.say(self, "The card is blank. So is everybody, at first.")
		return
	var player := _station.player
	_station.leave()
	var copy := rolled.duplicate()
	var held := Held.new(&"fingerprint_card", "Fingerprint card", Vector3(0.24, 0.004, 0.15))
	var page := Node3D.new()
	page.rotation.x = -PI / 2.0
	held.add_child(page)
	BackRoomArt.add(page, PIXELS, Vector2(0.24, 0.15), Vector3(0, 0, 0.002), func(canvas: Control) -> void: _draw_card(canvas, copy, -1), 0.12)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.12, -0.12, -0.32))
	held.data = {"metal": false}
	held.verb = "Look closer"
	held.on_use = func(looker: Player) -> void: Captions.say(looker, "The ridges look like a floor plan. Level 47, roughly.")
	Hands.of(player).take(held)
	rolled.fill(false)
	_at = 0
	sound("page", AT, -6.0)
	_art.repaint()


func _paint(canvas: Control) -> void:
	_draw_card(canvas, rolled, _at if _station != null and _station.in_use() else -1)


func _draw_card(canvas: Control, shown: Array, cursor: int) -> void:
	var ink := Color("22302c")
	canvas.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("efe8d2"))
	BackRoomArt.write(canvas, "FINGERS", Vector2(30, 32), 34, ink, "sign", false)
	BackRoomArt.write(canvas, "Ten, or as many as apply", Vector2(400, 34), 24, ink, "typed", false)
	for i: int in 10:
		var area := Rect2(20 + (i % 5) * 153, 62 + i / 5 * 216, 146, 206)
		if i == cursor:
			canvas.draw_rect(area, Color(0.88, 0.63, 0.25, 0.4))
		canvas.draw_rect(area, ink, false, 2.0)
		BackRoomArt.write(canvas, ("R. " if i < 5 else "L. ") + NAMES[i % 5], area.position + Vector2(73, 188), 22, ink, "typed")
		if shown[i]:
			_whorl(canvas, area.position + Vector2(73, 90), i)


static func _whorl(canvas: Control, middle: Vector2, which: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1931 + which
	var lean := dice.randf_range(-0.3, 0.3)
	var ink := Color(0.08, 0.08, 0.1, 0.85)
	for ridge: int in range(1, 12):
		var points := PackedVector2Array()
		var from := dice.randf_range(0, TAU)
		var gap := dice.randf_range(0.0, 0.5)
		for i: int in 33:
			var angle := from + (TAU - gap) * i / 32.0
			var far := ridge * 5.6 + sin(angle * 2.0 + which) * ridge * 0.35
			points.append(middle + (Vector2(cos(angle) * far * 0.82, sin(angle) * far * 1.18)).rotated(lean))
		canvas.draw_polyline(points, ink, 2.6, true)
