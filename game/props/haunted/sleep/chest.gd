class_name HauntedSleepChest
extends HauntedSleep
## Drawers that open, with something in each. The carcass is data: this puts the
## drawers in it, from the bottom left, and says a line the first time each opens.

@export var size := Vector3(0.9, 0.2, 0.4)
## The middle of the first drawer's front.
@export var first := Vector3(0, 0.2, 0.44)
@export var columns := 1
@export var step := Vector3(0, 0.22, 0)
@export var lines: PackedStringArray = []
## What lies in each: linen, gloves, candles, spectacles, keys, bones, dust, watch or drawer.
@export var things: PackedStringArray = []


func _ready() -> void:
	remember()
	for i: int in things.size():
		var at := first + Vector3(step.x * (i % columns), step.y * (i / columns), 0)
		_fill(drawer(at, size, "the drawer", lines[i] if i < lines.size() else "", "haunted_wood"), things[i])


func _fill(tray: Node3D, what: String) -> void:
	var wide := size.x * 0.36
	match what:
		"linen":
			for i: int in 3:
				rounded(Vector3(wide * 1.5, 0.028, size.z * 0.6), 0.012, Vector3(0.01 * (i % 2), 0.016 + 0.028 * i, 0), LINEN if i != 1 else "#2a2428 r0.95", tray)
		"gloves":
			for side: float in [-1.0, 1.0]:
				var hand := pivot(Vector3(side * 0.06, 0.012, 0.02), tray)
				hand.rotation.y = side * -0.25
				part(HauntedShapes.sphere(Vector3(0.07, 0.022, 0.09), Blocks.material("#141012 r0.8"), 12), Vector3.ZERO, hand)
				for f: int in 4:
					tube([Vector3((f - 1.5) * 0.017, 0, -0.03), Vector3((f - 1.5) * 0.02, 0.012, -0.075), Vector3((f - 1.5) * 0.02, 0.004, -0.1)] as Array[Vector3], 0.0075, "#141012 r0.8", hand)
				tube([Vector3(side * -0.03, 0, 0), Vector3(side * -0.055, 0.006, -0.035)] as Array[Vector3], 0.008, "#141012 r0.8", hand)
		"candles":
			for i: int in 7:
				var stick := cylinder(0.011, 0.19, Vector3((i - 3) * 0.028, 0.014, 0.01 * sin(i * 2.0)), "haunted_wax", tray)
				stick.rotation = Vector3(PI / 2.0, 0, sin(i * 3.0) * 0.08)
		"spectacles":
			for side: float in [-1.0, 1.0]:
				tube(_ring(0.02, Vector3(side * 0.026, 0.02, 0)), 0.0015, "haunted_brass", tray)
				tube([Vector3(side * 0.046, 0.02, 0), Vector3(side * 0.05, 0.004, -0.09)] as Array[Vector3], 0.0013, "haunted_brass", tray)
			rounded(Vector3(0.09, 0.02, 0.14), 0.004, Vector3(-0.1, 0.012, 0), "#3a1c20 r0.7", tray)
		"keys":
			for i: int in 6:
				var at := Vector3(sin(i * 2.1) * 0.05, 0.006 + 0.003 * i, cos(i * 2.1) * 0.05)
				var key := pivot(at, tray)
				key.rotation.y = i * 1.1
				tube(_ring(0.012, Vector3.ZERO, true), 0.0025, "haunted_iron", key)
				tube([Vector3(0.012, 0, 0), Vector3(0.065, 0, 0)] as Array[Vector3], 0.0028, "haunted_iron", key)
				box(Vector3(0.012, 0.003, 0.014), Vector3(0.056, 0, 0.008), "haunted_iron", key)
		"bones": # Dominoes.
			for i: int in 9:
				var tile := rounded(Vector3(0.024, 0.008, 0.048), 0.002, Vector3((i % 3 - 1) * 0.045, 0.006, (i / 3 - 1) * 0.06), "haunted_bone", tray)
				tile.rotation.y = sin(i * 4.0)
		"watch":
			lathe([Vector2(0, 0), Vector2(0.024, 0.002), Vector2(0.025, 0.008), Vector2(0, 0.011)] as Array[Vector2], Vector3(0, 0.002, 0), "haunted_silver", tray)
			tube([Vector3(0.024, 0.004, 0), Vector3(0.06, 0.004, 0.03), Vector3(0.04, 0.004, 0.06), Vector3(-0.03, 0.004, 0.05)] as Array[Vector3], 0.002, "haunted_silver", tray)
		"drawer": # A smaller chest of drawers.
			rounded(Vector3(0.16, 0.06, 0.08), 0.004, Vector3(0, 0.031, 0), "haunted_wood", tray)
			for i: int in 3:
				box(Vector3(0.144, 0.014, 0.003), Vector3(0, 0.012 + 0.018 * i, 0.0405), "#4a2c1a r0.5", tray)
				ball(0.003, Vector3(0, 0.012 + 0.018 * i, 0.044), "haunted_brass", tray)
		"dust":
			part(HauntedShapes.sphere(Vector3(wide * 1.6, 0.012, size.z * 0.5), Blocks.material("#5a554c r1"), 12), Vector3(0, 0.004, 0), tray)


static func _ring(radius: float, at: Vector3, flat := false) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 13:
		var angle := TAU * i / 12.0
		path.append(at + (Vector3(cos(angle), 0, sin(angle)) if flat else Vector3(cos(angle), sin(angle), 0)) * radius)
	return path
