extends Prop
## A framed poster for one of the station's shows.

@export var painting := "poster_attic"


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.58, 0.88)
	quad.material = AtticKit.canvas(AtticPainting.texture(self, painting, Vector2i(400, 607)), 0.08)
	part(quad, Vector3(0, 0.49, 0.0155))
