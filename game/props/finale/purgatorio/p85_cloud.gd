class_name P85Cloud
extends Resource
## Where many small things are, such as the leaves of one tree. Sixteen numbers for each, as MultiMesh
## keeps them: twelve for the place and four more. Packed by tools/finale/p85_pack.gd.

@export var buffer: PackedFloat32Array


func count() -> int:
	return buffer.size() / 16
