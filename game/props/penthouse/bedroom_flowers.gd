extends PenthouseRoom
## Calla lilies, for a vase that comes from the prop's own parts.

@export var stems := 7
@export var neck := 0.4
@export var smell := "Lilies, cut today. There is no water stain, and no florist."


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var bunch := pivot(Vector3.ZERO)
	var white := cloth("#efe8d4 r0.55")
	var trumpet := folded([Vector2(0.006, 0.0), Vector2(0.012, 0.03), Vector2(0.02, 0.06), Vector2(0.036, 0.085), Vector2(0.046, 0.094)], Vector2.ONE, 1, 0.0, white)
	for i: int in stems:
		var angle := TAU * i / stems + random.randf_range(-0.3, 0.3)
		var lean := random.randf_range(0.08, 0.2)
		var tall := neck + random.randf_range(0.14, 0.34)
		var tip := Vector3(sin(angle) * lean, tall, cos(angle) * lean)
		tube([Vector3(0, neck - 0.1, 0), Vector3(tip.x * 0.25, lerpf(neck, tall, 0.4), tip.z * 0.25), tip], 0.0045, "#4d6b3c r0.6", bunch)
		var bloom := part(trumpet, tip, bunch)
		bloom.basis = Basis(Quaternion(Vector3.UP, (Vector3(sin(angle), 1.1, cos(angle))).normalized()))
		var spike := cylinder(0.0045, 0.06, bloom.transform * Vector3(0, 0.055, 0), "#d8a83a r0.8", bunch)
		spike.basis = bloom.basis
		if i % 2 == 0: # A long leaf.
			var leaf := part(Shapes.sphere(Vector3(0.05, 0.3, 0.006), cloth("#3e5c38 r0.6")), Vector3(-tip.x * 0.7, neck + 0.12, -tip.z * 0.7), bunch)
			leaf.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -0.5)
	merge_parts(bunch)
	handle("Smell the flowers", Vector3(0.36, 0.45, 0.36), Vector3(0, neck + 0.15, 0), func(_player: Player) -> void: Captions.say(self, smell))
