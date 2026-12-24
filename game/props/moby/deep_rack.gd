class_name MobyDeepRack
extends Prop
## Two diving dresses on an iron rail, with their helmets on the shelf above and
## their boots below. The wall is at z = 0.

const GROUP := &"moby_deep_rack"
const APART := 0.62
const CLOTH := "moby_canvas_loose"
const RUBBER := "#2b2620 r0.8"
const COPPER := "#8f5a34 r0.38 m0.8"
const BRASS := "#9a7a3e r0.4 m0.85"

var _dresses: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in 2:
		_dresses.append(part(HotelParts.shared("moby_diving_dress", _dress), Vector3((i - 0.5) * APART, 0, 0.27)))
	_dresses[1].rotation.y = 0.12
	_handle = handle("", Vector3(1.3, 1.9, 0.5), Vector3(0, 1.0, 0.28), func(_player: Player) -> void:
		var sea := MobyDeepSea.of(self)
		if sea != null:
			sea.dress.chosen = not sea.dress.on
			sea.dress.wear(not sea.dress.on))
	show_dresses(false)


func show_dresses(worn: bool) -> void:
	_dresses[1].visible = not worn
	_handle.prompt = "Take off the diving dress" if worn else "Put on a diving dress"


static func _dress() -> Array:
	var parts: Array = []
	# The suit, hung by its collar
	parts.append(HotelParts.lathe([Vector2(0, 0.72), Vector2(0.17, 0.74), Vector2(0.185, 0.9), Vector2(0.165, 1.05), Vector2(0.19, 1.25), Vector2(0.2, 1.38), Vector2(0.15, 1.46), Vector2(0.125, 1.48), Vector2(0, 1.48)] as Array[Vector2], 0, 0, 0, CLOTH, Vector2(1.0, 0.62)))
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.tube([Vector3(side * 0.075, 0.8, 0), Vector3(side * 0.088, 0.5, 0.012), Vector3(side * 0.09, 0.2, 0.0)] as Array[Vector3], 0.078, CLOTH))
		parts.append(HotelParts.tube([Vector3(side * 0.15, 1.38, 0), Vector3(side * 0.225, 1.2, 0.01), Vector3(side * 0.245, 0.98, 0.03), Vector3(side * 0.24, 0.8, 0.045)] as Array[Vector3], 0.056, CLOTH))
		parts.append(HotelParts.cylinder(0.126, 0.035, side * 0.24, 0.775, 0.045, RUBBER)) # Cuffs
		parts.append(HotelParts.cylinder(0.17, 0.04, side * 0.09, 0.18, 0.0, RUBBER))
		for y: float in [0.5, 0.56]: # Patches on the knees
			parts.append(HotelParts.box(0.12, 0.05, 0.02, side * 0.09, y, 0.082, "#8a764f r0.95", 0.008))
		# Boots: canvas, leather and a lead sole
		parts.append(HotelParts.box(0.115, 0.03, 0.3, side * 0.1, 0, 0.05, "#5c6064 r0.55 m0.5", 0.006))
		parts.append(HotelParts.box(0.11, 0.075, 0.28, side * 0.1, 0.03, 0.05, "#4b3322 r0.75", 0.03))
		parts.append(HotelParts.cylinder(0.11, 0.1, side * 0.1, 0.08, -0.03, "#4b3322 r0.75"))
		parts.append(HotelParts.box(0.118, 0.016, 0.03, side * 0.1, 0.09, 0.06, "#1d1712 r0.7", 0.004))
	parts.append(HotelParts.lathe([Vector2(0.11, 1.45), Vector2(0.15, 1.46), Vector2(0.15, 1.485), Vector2(0.11, 1.5)] as Array[Vector2], 0, 0, 0, RUBBER))
	parts.append(HotelParts.box(0.36, 0.04, 0.24, 0, 0.98, 0.0, "#4b3322 r0.75", 0.012)) # Belt
	parts.append(HotelParts.box(0.09, 0.12, 0.045, -0.1, 0.94, 0.115, "#5c6064 r0.55 m0.5", 0.01))
	parts.append(HotelParts.box(0.09, 0.12, 0.045, 0.1, 0.94, 0.115, "#5c6064 r0.55 m0.5", 0.01))
	parts.append(HotelParts.tube([Vector3(0, 1.49, 0), Vector3(0, 1.56, 0), Vector3(0, 1.585, -0.03)] as Array[Vector3], 0.006, "#26282a r0.6 m0.6"))
	# The helmet on the shelf: a copper ball on a breastplate, four ports, a cock and an air pipe
	const Y := 1.79
	parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.205, 0.012), Vector2(0.17, 0.06), Vector2(0.125, 0.085), Vector2(0.125, 0.1), Vector2(0.15, 0.13), Vector2(0.165, 0.18), Vector2(0.163, 0.24), Vector2(0.14, 0.295), Vector2(0.09, 0.335), Vector2(0, 0.35)] as Array[Vector2], 0, Y, 0, COPPER, Vector2(1.0, 0.92)))
	parts.append(HotelParts.lathe([Vector2(0.12, 0.08), Vector2(0.14, 0.083), Vector2(0.14, 0.102), Vector2(0.12, 0.105)] as Array[Vector2], 0, Y, 0, BRASS))
	for port: Array in [[0.0, 0.068, 0.215], [90.0, 0.052, 0.215], [-90.0, 0.052, 0.215]]:
		var turned := Basis(Vector3.UP, deg_to_rad(port[0]))
		var wide: float = port[1]
		var ring := HotelParts.lathe([Vector2(0, 0), Vector2(wide, 0), Vector2(wide, 0.022), Vector2(wide * 0.8, 0.028), Vector2(wide * 0.78, 0.014), Vector2(0, 0.014)] as Array[Vector2], 0, 0, 0, BRASS)
		ring[1] = Transform3D(turned * Basis(Vector3.RIGHT, PI / 2.0), turned * Vector3(0, 0, 0.145) + Vector3(0, Y + (port[2] as float), 0))
		parts.append(ring)
		var glass := HotelParts.cylinder(wide * 1.55, 0.003, 0, 0, 0, "#10201f r0.06")
		glass[1] = Transform3D(turned * Basis(Vector3.RIGHT, PI / 2.0), turned * Vector3(0, 0, 0.161) + Vector3(0, Y + (port[2] as float), 0))
		parts.append(glass)
		for i: int in 3: # Its guard
			var across := (i - 1) * wide * 0.5
			parts.append(HotelParts.tube([turned * Vector3(across, wide * 0.8, 0.168) + Vector3(0, Y + 0.215, 0), turned * Vector3(across, 0, 0.18) + Vector3(0, Y + 0.215, 0), turned * Vector3(across, -wide * 0.8, 0.168) + Vector3(0, Y + 0.215, 0)] as Array[Vector3], 0.0035, BRASS))
	parts.append(HotelParts.tube([Vector3(0.09, Y + 0.24, -0.11), Vector3(0.12, Y + 0.25, -0.17), Vector3(0.15, Y + 0.17, -0.2)] as Array[Vector3], 0.016, BRASS))
	return parts
