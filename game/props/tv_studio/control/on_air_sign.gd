extends Prop
## A lamp box that lights while the station is on air. The origin is the middle
## of its lower edge, with its back to the wall. Any room can have one.

const LIT := "#d01808 r0.5 g0.8"
const DARK := "#3a1210 r0.35"
const FACE := Vector3(0.56, 0.17, 0.012)

@export var text := "ON AIR"
## Whether it throws light on what is near it.
@export var glows := true

var is_lit := false

var _face: MeshInstance3D
var _words: Label3D
var _lamp: OmniLight3D


func _ready() -> void:
	_face = rounded(FACE, 0.005, Vector3(0, 0.12, 0.103), DARK)
	_words = words(text, 0.13, Vector3(0, 0.118, 0.111), Color("#7a5a50"), "bold")
	if glows:
		_lamp = lamp(Vector3(0, 0.08, 0.35), Color("#ff4a30"), 0.55, 2.8)
	var net := TvNet.of(self)
	net.on_air_changed.connect(_show)
	_show(net.on_air)


func _show(live: bool) -> void:
	is_lit = live
	_face.material_override = Blocks.material(LIT if live else DARK)
	_words.modulate = Color("#fff4dc") if live else Color("#7a5a50")
	if _lamp != null:
		_lamp.visible = live
