extends Prop
## The machine that cancels stamps. Letters fly from the feeder past the die and
## into the stacker. The counter goes on from wherever it was.

const LETTERS := 9
const FAST := 2.6
const FROM := -1.15
const TO := 1.0

var running := false
var canceled := 88_214_006

var _shown: MultiMeshInstance3D
var _drum: Node3D
var _wheel: Node3D
var _count: Label3D
var _motor: AudioStreamPlayer3D
var _speed := 0.0
var _way := 0.0


func _ready() -> void:
	remember()
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(Vector3(0.24, 0.12, 0.002), Vector3.ZERO, "#e9e1c8").box(Vector3(0.024, 0.028, 0.003), Vector3(0.095, 0.084, 0), "#8f3a30")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = m.mesh()
	many.instance_count = LETTERS
	_shown = MultiMeshInstance3D.new()
	_shown.multimesh = many
	add_child(_shown)
	_drum = pivot(Vector3(0.1, 1.14, 0.0))
	var die := FreightMesh.new()
	die.look(0.9, 0.3).cyl(0.11, 0.1, Vector3.ZERO, "#b08a3c", Vector3.ZERO, 20).look(0.0, 0.6)
	for i: int in 6:
		die.box(Vector3(0.012, 0.09, 0.012), Vector3(cos(i * TAU / 6.0) * 0.11, 0.005, sin(i * TAU / 6.0) * 0.11), "#1e1c1b")
	part(die.mesh(), Vector3.ZERO, _drum)
	_wheel = pivot(Vector3(-0.45, 0.62, 0.34))
	var spokes := FreightMesh.new()
	spokes.look(0.4, 0.5).ring(0.24, 0.02, Vector3.ZERO, "#8f2f22", Vector3(90, 0, 0)).box(Vector3(0.46, 0.03, 0.02), Vector3(0, -0.015, 0), "#8f2f22").box(Vector3(0.03, 0.46, 0.02), Vector3(0, -0.23, 0), "#8f2f22")
	part(spokes.mesh(), Vector3.ZERO, _wheel)
	_count = words("", 0.04, Vector3(0.62, 0.78, 0.312), Color("e9d9a0"), "typed")
	_motor = loop("loop_freight_tape", Vector3(0, 1.0, 0), -7.0)
	handle("Throw the switch", Vector3(0.2, 0.26, 0.16), Vector3(0.12, 0.72, 0.34), func(_player: Player) -> void: _throw())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _check())
	_place()
	_check()


func capture() -> Variant:
	return [running, canceled]


func restore(state: Variant) -> void:
	running = bool(state[0])
	canceled = int(state[1])
	_check()


func _throw() -> void:
	sound("freight_lever", Vector3(0.12, 0.72, 0.34), -6.0)
	running = not running
	if running and not Basement.of(self).power():
		Captions.say(self, "Nothing. The power is off.")
	_check()


func _check() -> void:
	_count.text = "%08d" % canceled
	var goes := running and Basement.of(self).power()
	if goes:
		if not _motor.playing:
			_motor.play()
	set_process(goes or _speed > 0.0)


func _process(delta: float) -> void:
	var goes := running and Basement.of(self).power()
	_speed = move_toward(_speed, 1.0 if goes else 0.0, delta * 0.6)
	_motor.pitch_scale = 0.4 + _speed * 0.5
	if _speed == 0.0:
		_motor.stop()
		set_process(false)
	_drum.rotation.y += _speed * 18.0 * delta
	_wheel.rotation.z -= _speed * 11.0 * delta
	var before := int(_way * LETTERS / (TO - FROM))
	_way += _speed * FAST * delta
	var gone := int(_way * LETTERS / (TO - FROM)) - before
	if gone > 0:
		canceled += gone
		_count.text = "%08d" % canceled
	_place()


func _place() -> void:
	for i: int in LETTERS:
		var x := FROM + fposmod(_way + i * (TO - FROM) / LETTERS, TO - FROM)
		_shown.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 1.06, 0.115)))
