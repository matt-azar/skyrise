extends Prop
## A tall cloth banner with a cut-out emblem.

@export var title := "Ages"
@export var emblem := "ammonite"
@export var cloth := "#6b2420 r0.95"
@export var wide := 1.15
@export var tall := 2.9

const PALE := "#d9c79a r0.95"


func _ready() -> void:
	var half := wide / 2.0
	var outline := PackedVector2Array([Vector2(-half, 0.22), Vector2(0, 0), Vector2(half, 0.22), Vector2(half, tall), Vector2(-half, tall)])
	part(Shapes.prism(outline, 0.012, Blocks.material(cloth)), Vector3.ZERO)
	tube([Vector3(-half - 0.08, tall, 0), Vector3(half + 0.08, tall, 0)], 0.018, "museum_brass")
	for side: float in [-1.0, 1.0]:
		ball(0.032, Vector3(side * (half + 0.09), tall, 0), "museum_brass")
	box(Vector3(wide - 0.16, 0.012, 0.004), Vector3(0, tall - 0.16, 0.008), PALE)
	box(Vector3(wide - 0.16, 0.012, 0.004), Vector3(0, 0.78, 0.008), PALE)
	words(title, 0.17 if title.length() < 9 else 0.115, Vector3(0, 0.55, 0.012), Color("e2d2a6"), "deco")
	var middle := Vector3(0, tall * 0.62, 0.01)
	for shape: PackedVector2Array in _emblem():
		part(Shapes.prism(shape, 0.006, Blocks.material(PALE)), middle)


## Outlines about 0.8 m across, around the origin.
func _emblem() -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	match emblem:
		"ammonite":
			# A tightening coil, cut into chambers.
			for i: int in 34:
				var from := i * 0.42
				var to := from + 0.34
				made.append(PackedVector2Array([_coil(from, 0.0), _coil(from, 1.0), _coil(to, 1.0), _coil(to, 0.0)]))
		"trilobite":
			for i: int in 9:
				var y := 0.18 - i * 0.062
				var reach := 0.27 * sqrt(1.0 - pow(i / 10.5, 2.0))
				for side: float in [-1.0, 1.0]:
					made.append(PackedVector2Array([Vector2(side * 0.075, y), Vector2(side * reach, y - 0.03), Vector2(side * reach, y - 0.062), Vector2(side * 0.075, y - 0.045)]))
				made.append(PackedVector2Array([Vector2(-0.06, y), Vector2(0.06, y), Vector2(0.055, y - 0.045), Vector2(-0.055, y - 0.045)]))
			var head := PackedVector2Array()
			for i: int in 17:
				var angle := PI * i / 16.0
				head.append(Vector2(cos(angle) * 0.3, 0.21 + sin(angle) * 0.24))
			made.append(head)
		"fern":
			made.append(PackedVector2Array([Vector2(-0.012, -0.42), Vector2(0.012, -0.42), Vector2(0.004, 0.45), Vector2(-0.004, 0.45)]))
			for i: int in 13:
				var y := -0.3 + i * 0.056
				var reach := 0.34 * (1.0 - pow(i / 13.5, 1.5)) * minf(1.0, 0.6 + i * 0.15)
				for side: float in [-1.0, 1.0]:
					made.append(PackedVector2Array([Vector2(side * 0.012, y), Vector2(side * reach * 0.6, y + 0.03), Vector2(side * reach, y + 0.09), Vector2(side * reach * 0.55, y + 0.066), Vector2(side * 0.012, y + 0.036)]))
		"crystal":
			for shift: Vector3 in [Vector3(0, 0.42, 0.13), Vector3(-0.2, 0.2, 0.09), Vector3(0.21, 0.27, 0.1), Vector3(-0.33, 0.0, 0.06), Vector3(0.35, 0.06, 0.06)]:
				var wide_half := shift.z
				for side: float in [-1.0, 1.0]:
					made.append(PackedVector2Array([Vector2(shift.x + side * 0.008, -0.34), Vector2(shift.x + side * wide_half, -0.34), Vector2(shift.x + side * wide_half, shift.y - wide_half), Vector2(shift.x + side * 0.008, shift.y)]))
		"moth":
			for side: float in [-1.0, 1.0]:
				made.append(PackedVector2Array([Vector2(side * 0.03, 0.12), Vector2(side * 0.2, 0.27), Vector2(side * 0.42, 0.3), Vector2(side * 0.36, 0.08), Vector2(side * 0.2, 0.0), Vector2(side * 0.03, 0.02)]))
				made.append(PackedVector2Array([Vector2(side * 0.03, 0.0), Vector2(side * 0.19, -0.02), Vector2(side * 0.27, -0.12), Vector2(side * 0.18, -0.27), Vector2(side * 0.08, -0.2), Vector2(side * 0.03, -0.06)]))
				made.append(PackedVector2Array([Vector2(side * 0.01, 0.2), Vector2(side * 0.1, 0.37), Vector2(side * 0.115, 0.36), Vector2(side * 0.02, 0.19)]))
			made.append(PackedVector2Array([Vector2(-0.02, 0.2), Vector2(0.02, 0.2), Vector2(0.024, -0.1), Vector2(0, -0.22), Vector2(-0.024, -0.1)]))
		_: # A globe.
			for i: int in 7:
				var y := -0.3 + i * 0.1
				var reach := sqrt(maxf(0.0, 0.1156 - y * y))
				made.append(PackedVector2Array([Vector2(-reach, y - 0.007), Vector2(reach, y - 0.007), Vector2(reach, y + 0.007), Vector2(-reach, y + 0.007)]))
			for squash: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for i: int in 18:
					var a := PI * i / 18.0 - PI / 2.0
					var b := PI * (i + 1) / 18.0 - PI / 2.0
					var low := Vector2(cos(a) * squash, sin(a)) * 0.34
					var high := Vector2(cos(b) * squash, sin(b)) * 0.34
					made.append(PackedVector2Array([low + Vector2(-0.007, 0), low + Vector2(0.007, 0), high + Vector2(0.007, 0), high + Vector2(-0.007, 0)]))
	return made


func _coil(turn: float, outer: float) -> Vector2:
	var radius := 0.4 * exp(-0.105 * turn)
	return Vector2(cos(turn), sin(turn)) * radius * lerpf(0.56, 1.0, outer)
