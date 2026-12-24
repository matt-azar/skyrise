extends Prop
## A red ON AIR box. It is lit while an open microphone reaches the listeners.

## Also throws red light into the room. Few of these should.
@export var glows := false

const FACE := Vector3(0.4, 0.13, 0.012)
const LIT := "#ff2a14 r0.4 g1.6"
const UNLIT := "#3c0f0c r0.35"

var lit := false

var _face: MeshInstance3D
var _words: Label3D
var _lamp: OmniLight3D
var _air: RadioAir


func _ready() -> void:
	_face = rounded(FACE, 0.004, Vector3(0, 0.1, 0.062), UNLIT)
	_words = words("ON AIR", 0.1, Vector3(0, 0.1, 0.0695), Color("#8a5048"), "sign")
	if glows:
		_lamp = lamp(Vector3(0, 0.05, 0.4), Color("#ff3a20"), 0.9, 4.5)
		_lamp.hide()
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)
	if _air == null:
		return
	_air.desk_changed.connect(_show)
	_air.carrier_changed.connect(func(_on: bool) -> void: _show())
	_show()


func _show() -> void:
	var now := _air.is_open(RadioAir.Channel.MIC)
	if now == lit:
		return
	lit = now
	_face.set_surface_override_material(0, Blocks.material(LIT if lit else UNLIT))
	_words.modulate = Color("#fff4e4") if lit else Color("#8a5048")
	if _lamp != null:
		_lamp.visible = lit
