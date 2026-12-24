extends Prop
## The star on a dressing room door. It rides on the nearest door's leaf.


func _ready() -> void:
	FloorManager.when_complete(_hang)


func _hang() -> void:
	var leaf := pivot(Vector3.ZERO)
	var outline := PackedVector2Array()
	for i: int in 10:
		var far := 0.15 if i % 2 == 0 else 0.06
		outline.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * far)
	part(Shapes.prism(outline, 0.012, Blocks.material("#b08a45 r0.3 m1")), Vector3(0, 1.62, 0.006), leaf)
	for i: int in 5: # Facets, so it catches the light.
		var angle := TAU * i / 5.0
		var ridge := box(Vector3(0.006, 0.14, 0.006), Vector3(sin(angle) * 0.07, 1.62 + cos(angle) * 0.07, 0.013), "#d2ab62 r0.2 m1", leaf)
		ridge.rotation.z = -angle
	rounded(Vector3(0.24, 0.075, 0.01), 0.004, Vector3(0, 1.36, 0.004), "#b08a45 r0.3 m1", leaf)
	box(Vector3(0.21, 0.05, 0.004), Vector3(0, 1.36, 0.009), "#e8dfc8 r0.9", leaf) # Nobody has written on the card.
	var best: Door = null
	var floors := FloorManager.containing(self)
	var home: Node = floors.floor_root if floors != null and floors.floor_root != null else owner
	if home != null:
		for node: Node in home.find_children("*", "Door", true, false):
			var door := node as Door
			if door.global_position.distance_to(global_position) < 0.8 and (best == null \
					or door.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
				best = door
	if best == null:
		return
	var hinge := best.get_child(0) as Node3D
	var place := best.global_transform.affine_inverse() * leaf.global_transform
	leaf.reparent(hinge, false)
	leaf.transform = place.translated(Vector3(best.width / 2.0, 0, 0))
	Blocks.light_from_probes(leaf)
