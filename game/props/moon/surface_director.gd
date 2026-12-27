extends Prop
## A folding chair of the film crew, on the Earth set, where only lamps light it.


func _ready() -> void:
	MoonSurfaceKit.show_painted(self, MoonSurfaceKit.meshes("things")["Director"], MoonSurfaceKit.paint(true))
	add_to_group(MoonBase.OUT_HERE)
