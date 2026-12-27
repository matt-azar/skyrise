extends Prop
## A car that went off the end of the works and lies in the black water, with its
## roof just under the surface.

const TILT := Vector3(0.05, 0.42, 0.16)

var _mud: Dictionary[Material, Material] = {}


func _ready() -> void:
	var car := (load("res://game/props/generated/subway_car_shell.tscn") as PackedScene).instantiate() as Node3D
	car.rotation = TILT
	# Nothing on it can be used, stood on or sat in.
	for node: Node in car.find_children("*", "CollisionObject3D", true, false):
		node.free()
	for node: Node in car.find_children("*", "Light3D", true, false):
		node.free()
	for node: Node in car.find_children("*", "GeometryInstance3D", true, false):
		var shape := node as GeometryInstance3D
		shape.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		var mesh_there := (shape as MeshInstance3D).mesh if shape is MeshInstance3D else null
		if mesh_there == null:
			continue
		for i: int in mesh_there.get_surface_count():
			(shape as MeshInstance3D).set_surface_override_material(i, _muddy((shape as MeshInstance3D).get_active_material(i)))
	add_child(car)
	Blocks.light_from_probes(self)


## The same material under eight years of silt.
func _muddy(clean: Material) -> Material:
	if not _mud.has(clean):
		var mud: BaseMaterial3D = StandardMaterial3D.new()
		var base := clean as BaseMaterial3D
		if base != null:
			mud = base.duplicate() as BaseMaterial3D
			mud.albedo_color = base.albedo_color.lerp(Color(0.2, 0.2, 0.13), 0.75)
			mud.emission_enabled = false
		else:
			mud.albedo_color = Color(0.16, 0.16, 0.11)
		mud.roughness = 1.0
		mud.roughness_texture = null
		mud.metallic = 0.0
		mud.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_mud[clean] = mud
	return _mud[clean]
