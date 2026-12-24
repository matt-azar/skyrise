extends Prop
## The telegraph ticker under its glass dome. It types what the tracks send, letter by letter,
## and its tape can be read back.

const SPEED := 22.0 # Letters a second.
const HEAD := Vector3(0, 1.16, 0.05)

var _line := ""
var _typed := 0.0
var _waiting: Array[String] = []
var _strip: Label3D
var _rattle: AudioStreamPlayer3D
var _wheel: Node3D


func _ready() -> void:
	_wheel = pivot(HEAD + Vector3(0, 0.03, -0.03))
	cylinder(0.045, 0.02, Vector3.ZERO, "pent_brass", _wheel).rotation.x = PI / 2.0
	for i: int in 6:
		box(Vector3(0.012, 0.09, 0.022), Vector3.ZERO, "pent_brass", _wheel).rotation.z = PI * i / 6.0
	part(Shapes.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.17), Vector2(0.125, 0.25), Vector2(0.07, 0.3), Vector2(0.0001, 0.315)]), Blocks.material("#e4f2ee r0.03 a0.07")), Vector3(0, 1.06, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(Vector3(0.62, 0.001, 0.034), Vector3(0, 1.075, 0.19), "#efe6cc r0.8")
	_strip = words("", 0.026, Vector3(0.3, 1.077, 0.19), Color("2a2320"), "typed")
	_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_strip.rotation.x = -PI / 2.0
	_rattle = loop("loop_casino_keno_ticker", HEAD, -6.0, 14.0)
	handle("Read the ticker tape", Vector3(0.6, 0.36, 0.4), Vector3(0, 1.2, 0.08), _read)
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var wire := CasinoKenoWire.find(self)
		if wire != null:
			wire.typed.connect(type))


func type(line: String) -> void:
	_waiting.append(line)
	set_process(true)


func _process(delta: float) -> void:
	if _line.is_empty():
		if _waiting.is_empty():
			_rattle.stop()
			set_process(false)
			return
		_line = _waiting.pop_front() + "   *   "
		_typed = 0.0
		if not _rattle.playing:
			_rattle.play()
	_typed += delta * SPEED
	_wheel.rotation.z -= delta * 14.0
	_strip.text = _line.left(int(_typed)).right(34)
	if int(_typed) >= _line.length():
		_line = ""


func _read(_player: Player) -> void:
	sound("page", HEAD, -12.0, 1.3)
	var wire := CasinoKenoWire.find(self)
	if wire == null or wire.tape.is_empty():
		Captions.say(self, "The tape is blank as far down as the basket.", 3.5)
		return
	Captions.say(self, "\n".join(wire.tape.slice(-3)), 8.0)
