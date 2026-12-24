class_name HauntedAudience
extends HauntedProp
## The people in the music room's chairs, seen only by spirit light. The origin
## is the first chair, and they face -Z.

@export var across := 4
@export var rows := 3
@export var step_x := 0.72
@export var step_z := 0.95

const PALE := "#c4f2e2 r1 g0.55 a0.3"


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1902
	for row: int in rows:
		for column: int in across:
			if dice.randf() < 0.2: # Somebody couldn't come.
				continue
			var sitter := pivot(Vector3(column * step_x, 0, row * step_z))
			sitter.rotation.y = PI + dice.randf_range(-0.12, 0.12)
			sitter.scale = Vector3.ONE * dice.randf_range(0.93, 1.05)
			_build(sitter, dice.randi() % 4)
			HauntedVeil.over(sitter, 4.0)


func _build(at: Node3D, kind: int) -> void:
	var lady := kind < 2
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.14, 0.46), Vector2(0.15 if lady else 0.17, 0.6), Vector2(0.11 if lady else 0.16, 0.76), Vector2(0.17 if lady else 0.2, 0.96), Vector2(0.14, 1.05), Vector2(0.05, 1.1), Vector2(0.045, 1.15)]), Blocks.material(PALE), 18, Vector2(1.0, 0.75)), Vector3.ZERO, at)
	part(HauntedShapes.sphere(Vector3(0.16, 0.22, 0.19), Blocks.material(PALE), 16), Vector3(0, 1.25, 0.015), at)
	# The lap, and a skirt or two legs down to the floor.
	if lady:
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.21, 0.25), Vector2(0.17, 0.46), Vector2(0.1, 0.55), Vector2(0, 0.57)]), Blocks.material(PALE), 18, Vector2(1.0, 0.85)), Vector3(0, 0, 0.24), at)
	else:
		for side: float in [-1.0, 1.0]:
			tube([Vector3(side * 0.09, 0.52, 0.02), Vector3(side * 0.1, 0.54, 0.36), Vector3(side * 0.1, 0.48, 0.43), Vector3(side * 0.1, 0.03, 0.42), Vector3(side * 0.1, 0.03, 0.54)], 0.062, PALE, at)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.17, 0.98, 0), Vector3(side * 0.22, 0.74, 0.03), Vector3(side * 0.05, 0.62, 0.22)], 0.04, PALE, at)
	match kind:
		0: # A wide hat.
			part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(0.08, 0.09), Vector2(0.1, 0.01), Vector2(0.24, 0.02), Vector2(0.24, 0), Vector2(0, 0)]), Blocks.material(PALE), 20), Vector3(0, 1.32, 0), at)
		1:
			part(HauntedShapes.sphere(Vector3(0.11, 0.1, 0.11), Blocks.material(PALE), 12), Vector3(0, 1.38, -0.05), at)
		2: # A top hat, which nobody behind forgives.
			part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.19), Vector2(0.095, 0.19), Vector2(0.085, 0.01), Vector2(0.14, 0.012), Vector2(0.14, 0), Vector2(0, 0)]), Blocks.material(PALE), 20), Vector3(0, 1.33, 0), at)
