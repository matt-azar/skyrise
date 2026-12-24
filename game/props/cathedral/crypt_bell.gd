extends Prop
## Sund's harbor bell in its frame. The rope moves the clapper, as it did on the quay.

const MODEL := "res://art/models/cathedral_crypt/harbor_bell.glb"
const HANG := Vector3(0, 1.66, 0)

var _bell: Node3D
var _clapper: Node3D
var _tween: Tween


func _ready() -> void:
	_bell = pivot(HANG)
	_bell.add_child((load(MODEL) as PackedScene).instantiate())
	_clapper = pivot(Vector3(0, -0.11, 0), _bell)
	cylinder(0.011, 0.44, Vector3(0, -0.22, 0), "cathedral_iron", _clapper)
	ball(0.042, Vector3(0, -0.45, 0), "cathedral_iron", _clapper)
	tube([Vector3(0, -0.48, 0), Vector3(0.01, -0.62, 0.02), Vector3(0, -0.85, 0.01), Vector3(0.012, -1.05, 0.03)], 0.011, "#8b7a5c r1", _clapper)
	cylinder(0.019, 0.24, Vector3(0.005, -0.74, 0.018), "cathedral_cobalt_loose", _clapper)
	Blocks.light_from_probes(_bell)
	handle("Ring Sund's bell", Vector3(0.3, 0.7, 0.3), HANG + Vector3(0, -0.8, 0.05), func(_player: Player) -> void: _ring())
	handle("Look at the bell", Vector3(0.66, 0.5, 0.66), HANG - Vector3(0, 0.18, 0), func(_player: Player) -> void:
		Captions.say(self, "The clapper has worn through one side of the lip. It must have been rung for a very long time."))


func _ring() -> void:
	sound("cathedral_crypt_bell", HANG - Vector3(0, 0.4, 0), 2.0, randf_range(0.995, 1.005))
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	var far := 0.5
	_tween.tween_property(_clapper, ^"rotation:x", -far, 0.07)
	for i: int in 9:
		far *= -0.72
		_tween.tween_property(_clapper, ^"rotation:x", -far, 0.42)
		_tween.parallel().tween_property(_bell, ^"rotation:x", far * 0.05, 0.42)
	_tween.tween_property(_clapper, ^"rotation:x", 0.0, 0.42)
