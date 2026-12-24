class_name MobyHoldConcertina
extends Prop
## An English concertina of about 1840, six-sided. Eight buttons play a scale on the
## number keys, and it knows "Spanish Ladies" by itself. The origin is on the table.

const SIDES := 6
const FOLDS := 7

var opened := 0.25

var _left: Node3D
var _bellows: MeshInstance3D
var _station: PropStation
var _tune: AudioStreamPlayer3D
var _want := 0.25
var _way := 1.0


func _ready() -> void:
	var fixed := MobyHoldKit.new()
	_end(fixed, 1.0)
	add_child(fixed.node(12.0))
	_left = pivot(Vector3.ZERO)
	var moving := MobyHoldKit.new()
	_end(moving, -1.0)
	_left.add_child(moving.node(12.0))
	_bellows = part(_make_bellows(), Vector3.ZERO)
	_bellows.visibility_range_end = 12.0
	_station = station("Play the concertina", "[1] to [8]  Buttons    [Space]  “Spanish Ladies”", Vector3(0.46, 0.24, 0.24), Vector3(0, 0.1, 0), Vector3(0, 0.36, 0.5), Vector3(0, 0.08, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_press)
	_station.finished.connect(func() -> void:
		_tune.stop()
		_want = 0.25)
	_tune = AudioStreamPlayer3D.new()
	_tune.position = Vector3(0, 0.1, 0)
	_tune.unit_size = 4.0
	_tune.max_distance = 24.0
	add_child(_tune)
	_spread(opened)
	set_process(false)


static func _end(kit: MobyHoldKit, side: float) -> void:
	# A six-sided frame of rosewood with a cut brass plate, buttons and a thumb strap.
	var rim: Array[Vector2] = []
	var plate: Array[Vector2] = []
	for i: int in SIDES:
		var way := Vector2.from_angle(TAU * i / SIDES + PI / 6.0)
		rim.append(way * 0.085)
		plate.append(way * 0.076)
	kit.plate(rim, 0.034, Vector3(side * 0.02, 0.074, 0), "dark_oak", Vector3(0, 90, 0))
	kit.plate(plate, 0.036, Vector3(side * 0.0205, 0.074, 0), "brass", Vector3(0, 90, 0))
	for row: int in 4:
		for i: int in 4:
			kit.turned([Vector2(0.0032, 0), Vector2(0.0032, 0.005), Vector2(0, 0.006)], Vector3(side * 0.0385, 0.052 + row * 0.014, (i - 1.5) * 0.013), "bone", Vector3(side, 0, 0), 7)
	kit.rod([Vector3(side * 0.038, 0.115, 0.03), Vector3(side * 0.058, 0.118, 0.012), Vector3(side * 0.038, 0.12, -0.006)], 0.005, "leather", 6)
	kit.box(Vector3(0.012, 0.004, 0.05), Vector3(side * 0.05, 0.036, 0), "brass")


static func _make_bellows() -> ArrayMesh:
	var kit := MobyHoldKit.new() # One meter wide, to be squeezed.
	var outline: Array[Vector2] = []
	for i: int in FOLDS * 2 + 1:
		outline.append(Vector2(0.082 if i % 2 == 1 else 0.066, float(i) / (FOLDS * 2)))
	kit.add(Shapes.lathe(PackedVector2Array(outline), null, SIDES), "#33201a", Transform3D(Basis(Vector3.RIGHT, PI / 6.0) * Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.074, 0)))
	return kit.mesh()


func _spread(now: float) -> void:
	opened = now
	var half := 0.03 + now * 0.11
	_left.position.x = -half
	(get_child(0) as Node3D).position.x = half
	_bellows.position.x = half + 0.004
	_bellows.scale.x = half * 2.0 + 0.008


func _press(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode <= KEY_8:
		note(key.keycode - KEY_1)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		tune()


func note(which: int) -> void:
	_tune.stop()
	sound("moby_hold_reed_%d" % which, Vector3(0, 0.1, 0), -4.0)
	_push()


func tune() -> void:
	if _tune.playing:
		_tune.stop()
		return
	_tune.stream = load("res://art/sounds/moby_hold_spanish_ladies.ogg")
	_tune.bus = Sounds.ROOM_BUS
	_tune.play()
	Captions.say(self, "“Farewell and adieu to you, Spanish ladies!”", 4.0)
	set_process(true)


func _push() -> void:
	if opened > 0.8:
		_way = -1.0
	elif opened < 0.3:
		_way = 1.0
	_want = clampf(opened + _way * 0.22, 0.1, 1.0)
	set_process(true)


func _process(delta: float) -> void:
	if _tune.playing:
		_want = 0.55 + 0.42 * sin(_tune.get_playback_position() * 1.35)
	_spread(lerpf(opened, _want, 1.0 - exp(-4.0 * delta)))
	if not _tune.playing and absf(opened - _want) < 0.002:
		set_process(false)
