class_name D90Sundial
extends Prop
## A sundial. Its shadow goes by the taper's flame while the player carries it, and otherwise by the sun of the great dial.

const PLATE := preload("res://game/props/finale/paradiso/d90_plate.gdshader")

var _plate: ShaderMaterial


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("sundial", paint, Vector3.ZERO, self)
	var blade := hall.put("gnomon", paint, Vector3.ZERO, self)
	blade.rotation.y = -PI / 2.0
	_plate = hall.painted(PLATE)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.555
	disc.bottom_radius = 0.555
	disc.height = 0.004
	disc.radial_segments = 48
	var plate := part(disc, Vector3(0, 0.994, 0))
	plate.material_override = _plate


func _process(_delta: float) -> void:
	var from := light_at()
	_plate.set_shader_parameter(&"flame", from)


## Where its light is, seen from the plate.
func light_at() -> Vector3:
	var act := FinaleAct.here(self) as D90Sharing
	var from := act.flame_at() if act != null and act.carried else D90Hall.of(self).to_global(D90Hall.DIAL)
	var at := to_local(from) - Vector3.UP * 0.996
	at.y = maxf(at.y, 0.05)
	return at
