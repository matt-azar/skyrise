extends Prop
## A framed sleeve on the wall, or the gold record.

@export var slug := "moth_lagoon"
@export var gold := false


func _ready() -> void:
	if gold:
		var disc := part(Shapes.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.15, 0), Vector2(0.15, 0.003), Vector2(0.052, 0.003),
				Vector2(0.05, 0.004), Vector2(0.004, 0.004)]), Blocks.material("#d9a441 r0.25 m1"), 64), Vector3(0, 0.36, 0.024))
		disc.rotation.x = PI / 2.0
		words("PRESENTED TO IVY", 0.022, Vector3(0, 0.145, 0.026), Color("d9b46a"), "sign")
		words("to mark the sale of one copy", 0.016, Vector3(0, 0.115, 0.026), Color("d9b46a"), "serif")
		words("title to follow", 0.012, Vector3(0, 0.09, 0.026), Color("a08850"), "serif")
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	quad.material = SleeveArt.front(slug)
	part(quad, Vector3(0, 0.36, 0.0235))
