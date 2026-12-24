class_name HauntedVeiled
extends HauntedNursery
## Writing or small handprints that only the spirit lantern shows. The origin is
## on the wall and it faces +Z.

@export var text := ""
@export var height := 0.09
@export var font := "hand"
## Handprints in a row, going up and to the right.
@export var hands := 0


func _ready() -> void:
	var root := pivot(Vector3.ZERO)
	var glow := "#8ff2c8 g0.9"
	if not text.is_empty():
		words(text, height, Vector3.ZERO, Color("8ff2c8"), font, root).rotation.z = 0.03
	for i: int in hands:
		var palm := pivot(Vector3(i * 0.19, i * 0.06 + (0.05 if i % 2 else 0.0), 0), root)
		palm.rotation.z = -0.35 + sin(i * 2.7) * 0.3
		palm.scale.x = -1.0 if i % 2 else 1.0
		part(HauntedShapes.sphere(Vector3(0.05, 0.05, 0.002), Blocks.material(glow), 14), Vector3.ZERO, palm)
		for finger: int in 5:
			var angle := lerpf(0.75, -0.95, finger / 4.0)
			var long := [0.03, 0.038, 0.042, 0.037, 0.026][finger] as float
			part(HauntedShapes.sphere(Vector3(0.012, long, 0.002), Blocks.material(glow), 10), Vector3(sin(angle), cos(angle), 0) * (0.028 + long * 0.55), palm).rotation.z = -angle
	HauntedVeil.over(root)
