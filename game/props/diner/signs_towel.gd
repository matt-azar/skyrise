extends Prop
## A roller towel in a steel box. Pull it, and there is a dry piece.

const LONG := 0.46

var pulls := 0

var _cloth: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	for side: int in 2:
		var cloth := box(Vector3(0.24, LONG, 0.004), Vector3(0, -LONG / 2.0 - 0.02, 0.05 + side * 0.07), "#f4f1e8 r0.95")
		_cloth.append(cloth)
		for i: int in 2: # Blue stripes near the edges
			box(Vector3(0.012, LONG, 0.0045), Vector3(-0.09 + i * 0.18, 0, 0), "#5f94c4 r0.95", cloth)
	var fold := cylinder(0.037, 0.24, Vector3(0, -LONG - 0.02, 0.085), "#f4f1e8 r0.95")
	fold.rotation.z = PI / 2.0
	handle("Dry your hands", Vector3(0.3, 0.8, 0.2), Vector3(0, -0.2, 0.08), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		pulls += 1
		sound("diner_signs_towel", Vector3(0, -0.2, 0.1), -8.0)
		var tween := create_tween()
		tween.tween_property(fold, "position:y", -LONG - 0.1, 0.35).set_trans(Tween.TRANS_SINE)
		tween.tween_property(fold, "position:y", -LONG - 0.02, 0.3)
		tween.tween_callback(func() -> void:
			_busy = false
			Captions.say(self, "Clean and dry." if pulls % 4 != 0 else "Still a clean piece. There is always a clean piece.")))
