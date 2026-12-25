extends Prop
## Large beads of water that ring when touched. Some hang over the brink within reach of the ledge,
## and others where the player rests and rises, and ring as they go by.

const BEAD := preload("res://game/props/finale/paradiso/d87_bead.gdshader")
const NOTES: Array[int] = [0, 7, 12, 14, 19, 24, 26, 31] ## Half steps above the first.
const PLACES: Array[Vector4] = [ # The last is how large.
	Vector4(2.15, 1.5, 10.1, 0.13), Vector4(2.75, 1.25, 9.5, 0.1), Vector4(1.75, 1.95, 10.9, 0.085), Vector4(3.3, 1.65, 9.35, 0.115), Vector4(-1.6, 1.4, 10.5, 0.11), Vector4(-2.2, 1.75, 9.7, 0.075),
	Vector4(1.4, -13.2, 18.9, 0.17), Vector4(-1.5, -13.8, 18.6, 0.13), Vector4(0.3, -12.1, 19.6, 0.1), Vector4(-0.9, -12.6, 16.4, 0.14), Vector4(1.2, -14.4, 16.6, 0.12),
	Vector4(0.8, -6.5, 17.9, 0.12), Vector4(-0.3, 0.2, 16.9, 0.15), Vector4(0.9, 5.5, 17.2, 0.11), Vector4(-0.5, 9.5, 18.2, 0.13)]
const NEAR := 0.95

var _beads: Array[ShaderMaterial] = []
var _still: Array[float] = []


func _ready() -> void:
	var ball_ := SphereMesh.new()
	ball_.radius = 1.0
	ball_.height = 2.0
	ball_.radial_segments = 32
	ball_.rings = 18
	for i: int in PLACES.size():
		var here := PLACES[i]
		var paint := ShaderMaterial.new()
		paint.shader = BEAD
		paint.set_shader_parameter(&"float_", 0.03)
		var node := part(ball_, Vector3(here.x, here.y, here.z))
		node.scale = Vector3.ONE * here.w
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beads.append(paint)
		_still.append(0.0)
		if i < 6:
			handle("Touch the water", Vector3.ONE * maxf(here.w * 2.6, 0.24), node.position, func(_player: Player) -> void: strike(i))


func strike(i: int) -> void:
	_still[i] = 1.0
	sound("d87_bead", Vector3(PLACES[i].x, PLACES[i].y, PLACES[i].z), -5.0, pow(2.0, NOTES[(i * 3) % NOTES.size()] / 12.0) * 0.5)
	set_process(true)


## How much one is still ringing.
func ringing(i: int) -> float:
	return _still[i]


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var act := FinaleAct.here(self) as D87Moon
	for i: int in _beads.size():
		if _still[i] > 0.0:
			_still[i] = maxf(_still[i] * exp(-1.1 * delta) - 0.02 * delta, 0.0)
			_beads[i].set_shader_parameter(&"ring", _still[i])
		if i >= 6 and _still[i] < 0.12 and eye != null and act != null and act.state != D87Moon.WALKING \
				and to_local(eye.global_position).distance_to(Vector3(PLACES[i].x, PLACES[i].y, PLACES[i].z)) < NEAR:
			strike(i)
