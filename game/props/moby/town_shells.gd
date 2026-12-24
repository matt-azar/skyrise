class_name MobyTownShells
extends Prop
## "The area before the house was paved with clam-shells."

const COUNT := 210


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 15
	var shell := BowlingAssembly.new()
	shell.lathe([Vector2(0.033, 0), Vector2(0.03, 0.006), Vector2(0.018, 0.013), Vector2(0, 0.016)], Vector3.ZERO, "#ffffff r0.6", Vector3.ZERO, 9)
	var many := PierFood.many(shell.build(), COUNT, self)
	many.visibility_range_end = 16.0
	for i: int in COUNT:
		var at := Vector3(dice.randfn(0.0, 0.36), 0.0, dice.randfn(0.0, 0.8))
		at.x = clampf(at.x, -0.9, 0.78)
		var turn := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.2))
		if dice.randf() < 0.3: # Some lie open.
			turn = turn * Basis(Vector3.RIGHT, PI)
			at.y += 0.017
		many.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3(1.0, 1.0, 0.78) * dice.randf_range(0.75, 1.35)), at + Vector3.UP * 0.006))
		many.multimesh.set_instance_color(i, Color("8d8778").lerp(Color("5f6468"), dice.randf()))
	Blocks.light_from_probes(self)
