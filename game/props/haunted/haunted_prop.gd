class_name HauntedProp
extends Prop
## A Prop whose turned, bent and rounded parts come from HauntedShapes, which
## is quicker. Its meshes are shared, so don't change them.


func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.sphere(Vector3.ONE * radius * 2, Blocks.material(material)), at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.tube(PackedVector3Array(path), radius, Blocks.material(material)), Vector3.ZERO, parent)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.rounded(size, radius, material), at, parent)
