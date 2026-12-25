class_name CasinoShowWig
extends Prop
## A wig on a wooden head. The origin is on the shelf, and the face is +Z.

@export var color := "#c9722f"
@export var cut := 0 ## 0 is a beehive, 1 a flip and 2 a bubble.


func _ready() -> void:
	var style: String = ["beehive", "flip", "bubble"][cut]
	var wig := TintedModel.add(self, "costume_wig_" + style, color + " r0.5", Transform3D(Basis.IDENTITY, Vector3(0, 0.235, 0.01)))
	handle("Straighten the wig", Vector3(0.28, 0.5, 0.28), Vector3(0, 0.26, 0), func(_player: Player) -> void:
		sound("casino_show_powder", Vector3(0, 0.3, 0), -14.0, 0.8)
		var tween := create_tween().set_trans(Tween.TRANS_BACK)
		tween.tween_property(wig, "rotation:y", wig.rotation.y + 0.5, 0.2)
		tween.tween_property(wig, "rotation:y", wig.rotation.y, 0.35))
