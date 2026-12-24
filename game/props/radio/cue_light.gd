class_name RadioCueLight
extends Prop
## The cue light in front of the performer: red to stand by, green to go.

enum Shows {DARK, STAND_BY, GO}

const GROUP := &"radio_cue_light"

var shows := Shows.DARK

var _red: MeshInstance3D
var _green: MeshInstance3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_red = _lens(1.555)
	_green = _lens(1.465)
	words("STAND BY", 0.014, Vector3(0, 1.505, 0.047), Color("e8dcc0"), "sign", self)
	words("GO", 0.016, Vector3(0, 1.416, 0.047), Color("e8dcc0"), "sign", self)
	show_state(Shows.DARK)


func show_state(now: Shows) -> void:
	shows = now
	_red.mesh.surface_set_material(0, Blocks.material("#ff3a1c r0.3 g3.2" if now == Shows.STAND_BY else "#4a120c r0.25"))
	_green.mesh.surface_set_material(0, Blocks.material("#46ff7a r0.3 g2.8" if now == Shows.GO else "#0f3a1c r0.25"))


func _lens(height: float) -> MeshInstance3D:
	return part(Shapes.sphere(Vector3(0.062, 0.062, 0.034), Blocks.material("#401010")), Vector3(0, height, 0.044))
