extends CasinoVowsProp
## The round bed. It turns, once in ninety seconds, with whoever lies on it.
##
## It is always turned down for two. There is a chocolate on one pillow, and on the other
## only the wrapper. While nobody is looking, somebody puts it right again.

const TURN := TAU / 90.0
const TOP := 0.58

var is_turning := false
var eaten := false

var _bed: Node3D
var _chocolate: Node3D
var _mine: Node3D
var _eat: Interactable
var _seats: Array[Seat] = []
var _hum: AudioStreamPlayer3D
var _button: Interactable
var _noticed := false


func _ready() -> void:
	remember()
	join_remote(&"bed")
	solid(Vector3(3.16, 0.14, 1.3), Vector3(0, 0.07, 0))
	solid(Vector3(3.16, 0.14, 1.3), Vector3(0, 0.07, 0), PI / 2.0)
	for i: int in 4:
		solid(Vector3(2.44, TOP - 0.02, 0.98), Vector3(0, TOP / 2.0, 0), i * PI / 4.0)
		solid(Vector3(3.16, 0.14, 1.3), Vector3(0, 0.07, 0), i * PI / 4.0 + PI / 8.0)
	_bed = pivot(Vector3.ZERO)
	var still := pivot(Vector3.ZERO, _bed)
	lathe([Vector2(1.15, 0.17), Vector2(1.2, 0.2), Vector2(1.2, 0.33), Vector2(1.17, 0.36)], Vector3.ZERO, "walnut", still)
	part(folded([Vector2(1.225, 0.2), Vector2(1.215, 0.38), Vector2(1.2, TOP - 0.03)], Vector2.ONE, 40, 0.018, cloth("#d8523c r0.4")), Vector3.ZERO, still)
	lathe([Vector2(1.2, 0.3), Vector2(1.2, TOP - 0.05), Vector2(1.16, TOP), Vector2(0, TOP + 0.01)], Vector3.ZERO, "#f7f1e4 r0.9", still)
	# The cover, folded back across the bed and turned down at both corners.
	var cover := PackedVector2Array()
	for i: int in 41:
		var turn := deg_to_rad(4.0 + 172.0 * i / 40.0)
		cover.append(Vector2(cos(turn), sin(turn)) * 1.215)
	cover.append_array(PackedVector2Array([Vector2(-0.72, 0.52), Vector2(-0.42, -0.02), Vector2(0.42, -0.02), Vector2(0.72, 0.52)]))
	plate(cover, TOP - 0.03, 0.055, "#d8523c r0.4", still)
	for side: float in [-1.0, 1.0]:
		plate(PackedVector2Array([Vector2(side * 1.16, 0.12), Vector2(side * 0.72, 0.56), Vector2(side * 0.4, -0.03)]), TOP + 0.022, 0.016, "#eeb7a4 r0.5", still)
	plate(PackedVector2Array([Vector2(-0.44, -0.05), Vector2(0.44, -0.05), Vector2(0.44, 0.13), Vector2(-0.44, 0.13)]), TOP + 0.022, 0.016, "#eeb7a4 r0.5", still)
	for side: float in [-1.0, 1.0]:
		var pillow := rounded(Vector3(0.68, 0.16, 0.42), 0.075, Vector3(side * 0.4, TOP + 0.1, -0.62), "#fbf6ea r0.9", still)
		pillow.rotation = Vector3(0.24, side * -0.28, 0)
		var behind := rounded(Vector3(0.6, 0.14, 0.4), 0.065, Vector3(side * 0.36, TOP + 0.19, -0.86), "#d8523c r0.4", still)
		behind.rotation = Vector3(0.75, side * -0.24, 0)
	# A curved headboard, tufted, with a brass edge.
	for i: int in 9:
		var turn := deg_to_rad(-90.0 + (i - 4) * 15.0)
		var panel := rounded(Vector3(0.33, 0.95, 0.09), 0.04, Vector3(cos(turn) * 1.28, 0.72, sin(turn) * 1.28), "#8e2630 r0.45", still)
		panel.rotation.y = -turn - PI / 2.0
	var edge: Array[Vector3] = []
	for i: int in 25:
		var turn := deg_to_rad(-157.0 + 134.0 * i / 24.0)
		edge.append(Vector3(cos(turn) * 1.28, 1.2, sin(turn) * 1.28))
	tube(edge, 0.016, BRASS, still)
	merge_parts(still)
	for side: float in [-1.0, 1.0]: # Low enough to be lying down.
		var seat := Seat.new()
		seat.name = "Side%d" % (1 if side < 0.0 else 2)
		seat.position = Vector3(side * 0.4, 0.2, -0.52)
		seat.size = Vector3(0.74, 0.95, 0.9)
		_bed.add_child(seat)
		seat.prompt = "Lie down"
		_seats.append(seat)
	_chocolate = pivot(Vector3(-0.4, TOP + 0.19, -0.6), _bed)
	rounded(Vector3(0.045, 0.02, 0.045), 0.007, Vector3.ZERO, "#e8b84a r0.2 m0.8", _chocolate)
	_mine = _wrapper(Vector3(-0.38, TOP + 0.185, -0.58))
	_wrapper(Vector3(0.42, TOP + 0.185, -0.6))
	_eat = handle("Eat the chocolate", Vector3(0.18, 0.14, 0.18), Vector3(-0.4, TOP + 0.25, -0.58), func(_player: Player) -> void: eat(), _bed)
	var card := box(Vector3(0.1, 0.07, 0.002), Vector3(0.0, TOP + 0.13, -0.5), "#f3ead2 r0.9", _bed)
	card.rotation.x = -0.35
	words("Turned down for two.", 0.011, Vector3(0, 0, 0.002), Color("22305c"), "hand", card)
	# The bed's own switch, on the platform's edge.
	cylinder(0.05, 0.05, Vector3(1.42, 0.165, 0.2), BRASS)
	cylinder(0.035, 0.03, Vector3(1.42, 0.2, 0.2), "#ff5f7e g0.8")
	_button = handle("", Vector3(0.24, 0.2, 0.24), Vector3(1.42, 0.22, 0.2), func(_player: Player) -> void: work())
	_hum = loop("loop_tv_attic_motor", Vector3(0, 0.1, 0), -20.0, 8.0)
	var watch := Timer.new()
	watch.wait_time = 6.0
	watch.autostart = true
	watch.timeout.connect(_put_right)
	add_child(watch)
	_show()


func _wrapper(at: Vector3) -> Node3D:
	var foil := pivot(at, _bed)
	for i: int in 3:
		var leaf := box(Vector3(0.04, 0.0015, 0.026), Vector3((i - 1) * 0.014, 0.004 + i * 0.002, (i % 2) * 0.012), "#e8b84a r0.2 m0.8", foil)
		leaf.rotation = Vector3(0.4 - i * 0.35, i * 1.1, 0.3 * (i - 1))
	return foil


func capture() -> Variant:
	return [is_turning, eaten, _bed.rotation.y]


func restore(state: Variant) -> void:
	is_turning = bool(state[0])
	eaten = bool(state[1])
	_bed.rotation.y = float(state[2])
	_show()


func work() -> void:
	is_turning = not is_turning
	sound("switch", Vector3(1.42, 0.2, 0.2), -8.0)
	_show()


func is_working() -> bool:
	return is_turning


func eat() -> void:
	if eaten:
		return
	eaten = true
	sound("bite", _bed.basis * _chocolate.position, -8.0)
	_show()
	Captions.say(self, "Dark, with orange. On the other pillow there's only a wrapper." if not _noticed else "Dark, with orange. The other one is gone again. You didn't see who.", 5.0)
	_noticed = true


func _show() -> void:
	_chocolate.visible = not eaten
	_mine.visible = eaten
	_eat.enabled = not eaten
	_eat.collision_layer = Interactable.LAYER if not eaten else 0
	_button.prompt = "Stop the bed" if is_turning else "Turn the bed"
	set_process(is_turning)
	if is_turning:
		FloorManager.when_complete(_hum.play)
	else:
		_hum.stop()
	tell_panel()


func _process(delta: float) -> void:
	_bed.rotation.y += TURN * delta
	for seat: Seat in _seats:
		if seat.sitter != null:
			seat.sitter.yaw = wrapf(seat.sitter.yaw + TURN * delta, -PI, PI)


## Housekeeping, only behind the player's back.
func _put_right() -> void:
	var casino := Casino.of(self)
	if eaten and casino != null and not near(4.5) and not casino.is_watched(global_position + Vector3.UP * 0.8):
		eaten = false
		_show()
