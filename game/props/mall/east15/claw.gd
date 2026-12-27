extends Prop
## A claw machine. The nearer the claw comes down to the middle of a toy the
## better it holds, and it holds a little better after every miss.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Plush := preload("res://game/props/mall/east15/plush.gd")

const FLOOR := 0.86 # Of the pit.
const ROOM := Vector2(0.36, 0.3) # How far the claw goes from the middle.
const CHUTE := Vector2(-0.3, 0.24)
const HIGH := 1.62 # The claw at rest.
const SIZE := 0.56 # Of a prize, beside the ones on the shelf.
const SPEED := 0.32

enum { STEERING, DOWN, CLOSING, UP, HOME, OPENING }

var tries := 0
var misses := 0
var won := 0
var waiting := "" # The prize in the hatch.

var _state := STEERING
var _clock := 0.0
var _at := Vector2.ZERO
var _height := HIGH
var _low := 1.0
var _open := 1.0
var _prizes: Array[Array] = [] # Kind, where, how it lies.
var _heaps: Dictionary[String, MultiMesh] = {}
var _caught := -1
var _slips := INF # The seconds into the trip when it lets go.
var _trip := 0.0
var _station: PropStation
var _carriage: Node3D
var _beam: Node3D
var _cable: MeshInstance3D
var _claw: Node3D
var _beam_down: MeshInstance3D # A thread of light that shows what is under the claw.
var _fingers: Array[Node3D] = []
var _stick: Node3D
var _hatch: Node3D
var _in_hatch: MeshInstance3D
var _door: Interactable
var _motor: AudioStreamPlayer3D
var _voice: Voice
var _count: Label3D
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	Kit.gather(self)
	remember()
	_dice.randomize()
	_beam = pivot(Vector3(0, 1.8, 0))
	box(Vector3(0.9, 0.025, 0.04), Vector3.ZERO, "chrome", _beam)
	_carriage = pivot(Vector3(0, 1.77, 0))
	rounded(Vector3(0.12, 0.05, 0.12), 0.012, Vector3.ZERO, "#d86c9c r0.3", _carriage)
	_cable = cylinder(0.005, 1.0, Vector3.ZERO, "#1d1f24 r0.4")
	_cable.visibility_range_end = 0.0
	_claw = pivot(Vector3(0, HIGH, 0))
	cylinder(0.04, 0.05, Vector3(0, 0.02, 0), "chrome", _claw)
	for i: int in 3:
		var hub := pivot(Vector3.ZERO, _claw)
		hub.rotation.y = TAU * i / 3.0
		var finger := pivot(Vector3(0, 0, 0.03), hub)
		tube([Vector3.ZERO, Vector3(0, -0.03, 0.055), Vector3(0, -0.09, 0.075), Vector3(0, -0.145, 0.035)], 0.007, "chrome", finger)
		_fingers.append(finger)
	_beam_down = cylinder(0.004, 1.0, Vector3.ZERO, "#ff2a33 g2")
	_beam_down.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_down.hide()
	_stick = Kit.lever(self, Vector3(-0.16, 0.92, 0.52), 0.1)
	_hatch = pivot(Vector3(CHUTE.x, 0.5, 0.405))
	box(Vector3(0.24, 0.24, 0.012), Vector3(0, -0.12, 0), "#58e0d8 r0.2 a0.5", _hatch)
	_in_hatch = part(null, Vector3(CHUTE.x, 0.265, 0.3))
	_in_hatch.scale = Vector3.ONE * SIZE
	_count = words("FREE PLAY", 0.055, Vector3(0.12, 0.905, 0.462), Color("ff8fc0"), "terminal")
	_motor = loop("loop_mall_toys_claw", Vector3(0, 1.7, 0), -16.0)
	_voice = Voice.add_to(self, Vector3(0, 1.9, 0.3), -5.0)
	_fill()
	_door = handle("Take your prize", Vector3(0.28, 0.28, 0.06), Vector3(CHUTE.x, 0.38, 0.42), _collect)
	_door.enabled = false
	_station = station("Try the claw", "[W] [A] [S] [D]  Steer      [Space]  Drop", Vector3(0.9, 0.95, 0.1), Vector3(0, 1.3, 0.47), Vector3(0.08, 1.56, 1.02), Vector3(-0.02, 1.13, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _state == STEERING and _station.is_held():
			drop())
	_pose()


func capture() -> Variant:
	return {"won": won, "waiting": waiting}


func restore(state: Variant) -> void:
	won = int(state.won)
	waiting = String(state.waiting)
	_show_hatch()


func _fill() -> void:
	if _heaps.is_empty():
		for kind: String in Plush.KINDS:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = Plush.mesh(kind)
			many.instance_count = 4
			var shown := MultiMeshInstance3D.new()
			shown.multimesh = many
			shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			shown.custom_aabb = AABB(Vector3(-0.45, 0.8, -0.4), Vector3(0.9, 1.0, 0.8))
			add_child(shown)
			_heaps[kind] = many
	_prizes.clear()
	for i: int in 13:
		var spot := Vector2(_dice.randf_range(-0.34, 0.36), _dice.randf_range(-0.28, 0.26))
		for attempt: int in 40:
			var clear := spot.distance_to(CHUTE) > 0.24
			for other: Array in _prizes:
				var there: Vector3 = other[1]
				clear = clear and Vector2(there.x, there.z).distance_to(spot) > 0.135
			if clear:
				break
			spot = Vector2(_dice.randf_range(-0.36, 0.36), _dice.randf_range(-0.28, 0.26))
		var kind: String = Plush.KINDS[i % Plush.KINDS.size()]
		var lie := Basis.from_euler(Vector3(_dice.randf_range(-0.5, 0.2), _dice.randf_range(-1.2, 1.2), _dice.randf_range(-0.3, 0.3)))
		_prizes.append([kind, Vector3(spot.x, FLOOR, spot.y), lie.scaled(Vector3.ONE * SIZE)])
	_lay_out()


func _lay_out() -> void:
	var used: Dictionary[String, int] = {}
	for prize: Array in _prizes:
		_heaps[prize[0]].set_instance_transform(used.get(prize[0], 0), Transform3D(prize[2], prize[1]))
		used[prize[0]] = int(used.get(prize[0], 0)) + 1
	for kind: String in _heaps:
		_heaps[kind].visible_instance_count = used.get(kind, 0)


## Sends the claw down where it is.
func drop() -> void:
	tries += 1
	_state = DOWN
	_clock = 0.0
	_caught = -1
	_slips = INF
	var nearest := 0.095
	for i: int in _prizes.size():
		var there: Vector3 = _prizes[i][1]
		var away := Vector2(there.x, there.z).distance_to(_at)
		if away < nearest:
			nearest = away
			_caught = i
	_low = FLOOR + (0.2 if _caught >= 0 else 0.16)
	if _caught >= 0:
		var hold := lerpf(0.88, 0.3, nearest / 0.095) + misses * 0.09
		if _dice.randf() > hold:
			_slips = _dice.randf_range(0.25, 1.5)
	sound("button", Vector3(0.1, 0.9, 0.5), -8.0)
	_motor.play()


func _process(delta: float) -> void:
	if _state == STEERING:
		if not _station.in_use():
			if _motor.playing:
				_motor.stop()
			_beam_down.hide()
			return
		var push := _station.stick()
		_at = (_at + push * SPEED * delta).clamp(-ROOM, ROOM)
		_stick.rotation = Vector3(push.y * 0.4, 0, -push.x * 0.4)
		if _motor.playing != (push.length() > 0.1):
			_motor.playing = push.length() > 0.1
		_pose()
		return
	_clock += delta
	match _state:
		DOWN:
			_height = move_toward(_height, _low, delta * 0.55)
			if _height <= _low:
				_next(CLOSING)
				sound("mall_toys_grab", Vector3(_at.x, _low, _at.y), -6.0)
		CLOSING:
			_open = clampf(1.0 - _clock / 0.45, 0.25 if _caught >= 0 else 0.0, 1.0)
			if _clock > 0.7:
				_next(UP)
				_trip = 0.0
		UP:
			_height = move_toward(_height, HIGH, delta * 0.42)
			_carry(delta)
			if _height >= HIGH:
				_next(HOME)
		HOME:
			_at = _at.move_toward(CHUTE, delta * SPEED)
			_carry(delta)
			if _at.distance_to(CHUTE) < 0.001:
				_next(OPENING)
				if _caught >= 0:
					_win()
				else:
					_miss()
		OPENING:
			_open = move_toward(_open, 1.0, delta * 3.0)
			if _clock > 1.0:
				_next(STEERING)
				_motor.stop()
	_pose()


func _next(state: int) -> void:
	_state = state
	_clock = 0.0


func _carry(delta: float) -> void:
	if _caught < 0:
		return
	_trip += delta
	var toy := _prizes[_caught]
	toy[1] = Vector3(_at.x + sin(_trip * 7.0) * 0.004, _height - 0.225, _at.y)
	_lay_out()
	if _trip > _slips:
		var to := _at + Vector2(_dice.randf_range(-0.05, 0.05), _dice.randf_range(-0.05, 0.05))
		if to.distance_to(CHUTE) < 0.2: # Never quite in.
			to = CHUTE + (to - CHUTE).normalized() * 0.21
		to = to.clamp(-ROOM, ROOM)
		create_tween().tween_method(func(there: Vector3) -> void:
			toy[1] = there
			_lay_out(), toy[1], Vector3(to.x, FLOOR, to.y), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		sound("mall_toys_squeak", toy[1], -12.0, 1.4)
		_caught = -1


func _win() -> void:
	won += 1
	misses = 0
	var prize: Array = _prizes.pop_at(_caught)
	waiting = prize[0]
	_lay_out()
	var toy := part(Plush.mesh(prize[0]), prize[1])
	toy.basis = prize[2]
	var tween := create_tween()
	tween.tween_property(toy, "position:y", 0.3, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(toy.queue_free)
	tween.tween_callback(_show_hatch)
	sound("mall_toys_prize", Vector3(0, 1.8, 0.3), -4.0)
	_voice.speak("mall_east15/claw_win_%d" % ((won - 1) % 3))
	_caught = -1
	Facts.put("mall_toys.claw_won", won)
	if _prizes.size() <= 5:
		_fill()


func _miss() -> void:
	misses += 1
	if _dice.randf() < 0.75:
		_voice.speak("mall_east15/claw_miss_%d" % ((misses - 1) % 5))


func _show_hatch() -> void:
	_in_hatch.mesh = Plush.mesh(waiting) if not waiting.is_empty() else null
	_door.enabled = not waiting.is_empty()
	_count.text = "PRIZES: %d" % won if won > 0 else "FREE PLAY"


func _collect(player: Player) -> void:
	if waiting.is_empty():
		return
	Hands.of(player).take(Plush.held(waiting))
	waiting = ""
	_show_hatch()
	var tween := create_tween()
	tween.tween_property(_hatch, "rotation:x", -1.1, 0.12)
	tween.tween_property(_hatch, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	sound("tile", Vector3(CHUTE.x, 0.4, 0.4), -8.0)


func _pose() -> void:
	_beam.position.z = _at.y
	_carriage.position = Vector3(_at.x, 1.77, _at.y)
	_claw.position = Vector3(_at.x, _height, _at.y)
	var long := 1.75 - _height - 0.04
	_cable.position = Vector3(_at.x, _height + 0.04 + long / 2.0, _at.y)
	_cable.scale.y = long
	_beam_down.visible = _state == STEERING and _station != null and _station.in_use()
	var reach := _height - FLOOR
	_beam_down.position = Vector3(_at.x, FLOOR + reach / 2.0, _at.y)
	_beam_down.scale.y = reach
	for finger: Node3D in _fingers:
		finger.rotation.x = lerpf(0.3, -0.45, _open)
