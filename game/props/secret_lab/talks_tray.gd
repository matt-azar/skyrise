class_name LabTalksTray
extends Held
## A canteen tray with room for four things.

const PLACES: Array[Vector3] = [Vector3(-0.11, 0.012, 0.04), Vector3(0.08, 0.012, 0.045), Vector3(-0.12, 0.012, -0.08), Vector3(0.1, 0.012, -0.085)]


static func shape() -> ArrayMesh:
	var parts: Array = [[LabTalksKit.soft(Vector3(0.42, 0.008, 0.31), 0.004, "#8a6f4c r0.4"), Vector3(0, 0.005, 0)]]
	for side: float in [-1.0, 1.0]:
		parts.append([LabTalksKit.soft(Vector3(0.42, 0.018, 0.01), 0.004, "#7a6040 r0.4"), Vector3(0, 0.011, side * 0.15)])
		parts.append([LabTalksKit.soft(Vector3(0.01, 0.018, 0.31), 0.004, "#7a6040 r0.4"), Vector3(side * 0.205, 0.011, 0)])
	return LabTalksKit.join(parts)


func _init() -> void:
	super(&"lab_talks_tray", "Tray", Vector3(0.42, 0.03, 0.31))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.02, -0.34, -0.55))
	mass = 0.8
	var node := MeshInstance3D.new()
	node.mesh = shape()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	on_use = func(player: Player) -> void:
		for food: LabTalksFood in foods():
			if not food.is_empty():
				food.bite(player)
				break
		count()
		Hands.of(player).describe()


func foods() -> Array[LabTalksFood]:
	var found: Array[LabTalksFood] = []
	for child: Node in get_children():
		if child is LabTalksFood:
			found.append(child as LabTalksFood)
	return found


## Puts something on the tray. False if it is full, or not food.
func add(thing: Held) -> bool:
	var food := thing as LabTalksFood
	if food == null or foods().size() >= PLACES.size():
		return false
	food.transform = Transform3D(Basis.IDENTITY, PLACES[foods().size()])
	add_child(food)
	Blocks.light_from_probes(food)
	count()
	return true


func count() -> void:
	var left := foods().filter(func(food: LabTalksFood) -> bool: return not food.is_empty())
	verb = "" if left.is_empty() else (left[0] as LabTalksFood).verb + " the " + (left[0] as LabTalksFood).title.to_lower()
	title = "Tray" if foods().is_empty() else ("Tray of %d" % foods().size() if not left.is_empty() else "Tray of dishes")
