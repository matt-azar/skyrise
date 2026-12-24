extends Prop
## A penny scale. Stand on it for a weight, and a printed fortune. Everyone who
## steps on is a pound lighter than last time.

const FULL := 300.0 # Pounds, once round the dial.
const FACE := Vector3(0, 1.5, 0.02)
const LEAST := 104

var weighed := 0
var fortunes := 0

var _station: PropStation
var _needle: Node3D
var _tread: Node3D
var _tween: Tween
var _printing := false


func _ready() -> void:
	remember()
	_build()
	_station = station("Step on the scale", "[Space]  Fortune      [Esc]  Step off",
			Vector3(0.56, 1.8, 0.7), Vector3(0, 0.92, 0.05), Vector3(0, 1.6, 0.72), FACE + Vector3(0, -0.04, 0))
	_station.began.connect(_step_on)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			_swing(0.0)
			_tread.position.y = 0.0)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held() and not _printing:
			print_fortune())


func capture() -> Variant:
	return [weighed, fortunes]


func restore(state: Variant) -> void:
	weighed = int(state[0])
	fortunes = int(state[1])


## What the scale says now, with whatever the player carries.
func pounds() -> int:
	var held := Hands.carried(self)
	return maxi(int(Lobby.data().first_weight) - maxi(weighed - 1, 0), LEAST) + (roundi(held.mass * 2.2046) if held != null else 0)


func _step_on() -> void:
	weighed += 1
	sound("scale_drop", Vector3(0, 0.1, 0.2), -4.0, 0.8)
	create_tween().tween_property(_tread, "position:y", -0.008, 0.1)
	_swing(float(pounds()))


func print_fortune() -> void:
	_printing = true
	var slip := _slip()
	var paper := Node3D.new() # Comes out of the slot, then into the hand.
	add_child(paper)
	paper.position = Vector3(0, 1.075, 0.135)
	box(Vector3(0.062, 0.1, 0.001), Vector3(0, -0.05, 0), Lobby.PAPER, paper)
	paper.scale.y = 0.05
	sound("breaker", Vector3(0, 1.1, 0.15), -10.0)
	sound("printer", Vector3(0, 1.1, 0.15), -10.0, 1.2)
	create_tween().tween_property(paper, "scale:y", 1.0, 1.3)
	await get_tree().create_timer(1.45, false).timeout
	paper.queue_free()
	_printing = false
	if not _station.in_use():
		slip.free()
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(slip)


func _slip() -> Held:
	var said: Array = Lobby.data().fortunes
	var slip := Held.new(&"fortune", "Fortune", Vector3(0.085, 0.004, 0.13))
	box(Vector3(0.085, 0.0008, 0.13), Vector3(0, 0.0004, 0), "#efe6cc r0.9", slip)
	box(Vector3(0.079, 0.0002, 0.0012), Vector3(0, 0.0009, -0.03), Lobby.GREEN, slip)
	for line: Array in [["YOUR WEIGHT", 0.0065, -0.056, "sign"], ["%d lb" % pounds(), 0.018, -0.042, "bold"], [said[fortunes % said.size()], 0.0098, 0.014, "serif"], [Lobby.today(), 0.0055, 0.058, "typed"]]:
		var label := words(line[0], line[1], Vector3(0, 0.0012, line[2]), Color("1b3a2c"), line[3], slip)
		label.rotation.x = -PI / 2.0
		label.width = 0.074 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slip.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.06, -0.065, -0.22))
	slip.mass = 0.002
	fortunes += 1
	return slip


func _swing(to: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:z", -TAU * clampf(to / FULL, 0.0, 0.98), 1.6) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _build() -> void:
	var enamel := "#15442f r0.22"
	rounded(Vector3(0.5, 0.07, 0.68), 0.02, Vector3(0, 0.035, 0.02), enamel)
	rounded(Vector3(0.3, 0.12, 0.24), 0.03, Vector3(0, 0.12, -0.16), enamel)
	lathe([Vector2(0.1, 0.16), Vector2(0.105, 0.18), Vector2(0.075, 0.24), Vector2(0.066, 0.5), Vector2(0.066, 0.88), Vector2(0.08, 0.95), Vector2(0.08, 1.0)], Vector3(0, 0, -0.14), enamel)
	for y: float in [0.235, 0.9]:
		lathe([Vector2(0.07, -0.012), Vector2(0.083, -0.006), Vector2(0.083, 0.006), Vector2(0.07, 0.012)], Vector3(0, y, -0.14), Lobby.BRASS)
	rounded(Vector3(0.24, 0.2, 0.22), 0.03, Vector3(0, 1.09, -0.02), enamel) # Ticket box.
	rounded(Vector3(0.12, 0.026, 0.012), 0.004, Vector3(0, 1.075, 0.092), Lobby.BRASS)
	box(Vector3(0.07, 0.006, 0.004), Vector3(0, 1.075, 0.098), Lobby.BLACK)
	var head := part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.13), Vector2(0.2, -0.12), Vector2(0.265, -0.07), Vector2(0.275, 0), Vector2(0.275, 0.05), Vector2(0.255, 0.07), Vector2(0.24, 0.06)]), Blocks.material(enamel), 56), FACE + Vector3(0, 0, -0.03))
	head.rotation.x = PI / 2.0
	var rim := part(Shapes.lathe(PackedVector2Array([Vector2(0.232, 0), Vector2(0.258, 0.0), Vector2(0.258, 0.012), Vector2(0.246, 0.022), Vector2(0.232, 0.014), Vector2(0.232, 0)]), Blocks.material(Lobby.BRASS), 56), FACE + Vector3(0, 0, 0.032))
	rim.rotation.x = PI / 2.0
	cylinder(0.236, 0.006, FACE + Vector3(0, 0, 0.028), "#f0e8d2 r0.45").rotation.x = PI / 2.0
	for i: int in 60:
		var long := 0.022 if i % 5 == 0 else 0.012
		var tick := box(Vector3(0.0032 if i % 5 == 0 else 0.0016, long, 0.001), Vector3.ZERO, Lobby.BLACK)
		tick.transform = Transform3D(Basis(Vector3.BACK, -TAU * i / 60.0), FACE + Vector3(0, 0, 0.0318)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.222 - long / 2.0, 0))
	Lobby.merge(self)
	for i: int in 12:
		var way := Vector2(sin(TAU * i / 12.0), cos(TAU * i / 12.0)) * 0.178
		words(str(i * 25), 0.027, FACE + Vector3(way.x, way.y, 0.0325), Color("1c1c1c"), "sign")
	words("Honest\nWeight", 0.036, FACE + Vector3(0, 0.082, 0.0325), Color("15442f"), "script").line_spacing = -14.0
	words("POUNDS", 0.017, FACE + Vector3(0, -0.09, 0.0325), Color("1c1c1c"), "sign")
	words("YOUR WEIGHT\nAND FORTUNE", 0.0195, Vector3(0, 1.135, 0.0915), Color("d8b56a"), "deco").line_spacing = -10.0
	_needle = pivot(FACE + Vector3(0, 0, 0.038))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.007, -0.05), Vector2(0.007, -0.05), Vector2(0.0015, 0.205), Vector2(-0.0015, 0.205)]), 0.002, Blocks.material("#a8261c r0.4")), Vector3.ZERO, _needle)
	cylinder(0.014, 0.008, Vector3.ZERO, Lobby.BRASS, _needle).rotation.x = PI / 2.0
	_tread = pivot(Vector3.ZERO)
	rounded(Vector3(0.42, 0.018, 0.38), 0.006, Vector3(0, 0.077, 0.14), Lobby.BRASS_DARK, _tread)
	for i: int in 9:
		box(Vector3(0.38, 0.004, 0.014), Vector3(0, 0.087, -0.01 + i * 0.0375), Lobby.BLACK, _tread)
	Lobby.merge(_tread)
