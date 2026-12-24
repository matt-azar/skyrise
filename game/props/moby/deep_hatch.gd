class_name MobyDeepHatch
extends Door
## An iron door with a glass port and a wheel, one of a MobyDeepLock's two.

signal asked


func _init() -> void:
	width = 1.0
	height = 2.05
	material = "#39423f r0.55 m0.5"
	opens_with = "moby_deep_hatch"
	closes_with = "moby_deep_hatch"
	has_handles = false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	remove_from_group(FloorManager.PERSIST) # The lock is always shut when somebody arrives.
	var works := HotelParts.shared("moby_deep_hatch", func() -> Array:
		const IRON := "#2a302f r0.5 m0.6"
		const BRASS := "#9a7a3e r0.4 m0.85"
		var parts: Array = []
		for side: float in [-1.0, 1.0]:
			var face := side * 0.026
			for bar: Array in [[0.94, 0.07, 0.0, 0.05], [0.94, 0.07, 0.0, 1.95], [0.07, 1.96, -0.43, 1.0], [0.07, 1.96, 0.43, 1.0], [0.8, 0.05, 0.0, 0.78]]:
				parts.append(HotelParts.box(bar[0], bar[1], 0.016, bar[2], bar[3] - (bar[1] as float) / 2.0, face, IRON))
			parts.append(HotelParts.turned(HotelParts.lathe([Vector2(0, 0), Vector2(0.19, 0), Vector2(0.19, 0.02), Vector2(0.15, 0.03), Vector2(0.145, 0.012), Vector2(0, 0.012)] as Array[Vector2], 0, 0, 0, BRASS), Vector3(90.0 * side, 0, 0)))
			parts.back()[1] = Transform3D((parts.back()[1] as Transform3D).basis, Vector3(0, 1.45, face - side * 0.004))
			var glass := HotelParts.turned(HotelParts.cylinder(0.29, 0.004, 0, 0, 0, "#0c2a30 r0.08"), Vector3(90, 0, 0))
			glass[1] = Transform3D((glass[1] as Transform3D).basis, Vector3(0, 1.45, face + side * 0.012))
			parts.append(glass)
			var wheel: Array[Vector3] = []
			for i: int in 21:
				wheel.append(Vector3(cos(TAU * i / 20.0) * 0.13, 1.02 + sin(TAU * i / 20.0) * 0.13, face + side * 0.075))
			parts.append(HotelParts.tube(wheel, 0.011, BRASS))
			parts.append(HotelParts.tube([Vector3(0, 1.02, face), Vector3(0, 1.02, face + side * 0.085)] as Array[Vector3], 0.016, BRASS))
			for i: int in 4:
				var way := Vector3(cos(TAU * i / 4.0 + 0.4), sin(TAU * i / 4.0 + 0.4), 0)
				parts.append(HotelParts.tube([Vector3(0, 1.02, face + side * 0.075), Vector3(0, 1.02, face + side * 0.075) + way * 0.125] as Array[Vector3], 0.007, BRASS))
		return parts)
	var node := MeshInstance3D.new()
	node.mesh = works
	node.position.x = width / 2.0
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hinge.add_child(node)


func _on_used(_player: Player) -> void:
	asked.emit()


func _show() -> void:
	if _handle != null:
		_handle.prompt = "Close the hatch" if is_open else "Open the hatch"
