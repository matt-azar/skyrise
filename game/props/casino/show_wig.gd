class_name CasinoShowWig
extends Prop
## A wig on a wooden head. The origin is on the shelf, and the face is +Z.

@export var color := "#c9722f"
@export var cut := 0 ## 0 is a beehive, 1 a flip and 2 a bubble.


func _ready() -> void:
	var hair := SurfaceTool.new()
	var lumps: Array[Array] = [[0.115, 0.27, 0.0, 0.2], [0.1, 0.34, -0.01, 0.15], [0.078, 0.4, -0.015, 0.13], [0.05, 0.45, -0.02, 0.1]]
	if cut == 1:
		lumps = [[0.118, 0.27, -0.01, 0.2], [0.13, 0.17, -0.035, 0.12], [0.145, 0.115, -0.045, 0.06]]
	elif cut == 2:
		lumps = [[0.14, 0.25, -0.015, 0.25]]
	for lump: Array in lumps:
		hair.append_from(Shapes.loose(Shapes.sphere(Vector3(float(lump[0]) * 2.0, lump[3], float(lump[0]) * 2.0), null, 16)), 0, Transform3D(Basis.IDENTITY, Vector3(0, lump[1], lump[2])))
	hair.set_material(Blocks.material(color + " r0.45"))
	var wig := part(hair.commit(), Vector3.ZERO)
	handle("Straighten the wig", Vector3(0.28, 0.5, 0.28), Vector3(0, 0.26, 0), func(_player: Player) -> void:
		sound("casino_show_powder", Vector3(0, 0.3, 0), -14.0, 0.8)
		var tween := create_tween().set_trans(Tween.TRANS_BACK)
		tween.tween_property(wig, "rotation:y", wig.rotation.y + 0.5, 0.2)
		tween.tween_property(wig, "rotation:y", wig.rotation.y, 0.35)
		Captions.say(self, ["Better.", "It had an opinion about that.", "Not a hair out of place. There never is."].pick_random(), 2.0))
