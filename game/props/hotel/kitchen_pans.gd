extends Prop
## Copper pans on hooks. Each rings its own note, so a tune is possible.
## The origin is the middle of the rail they hang from.

@export var length := 3.0
@export var count := 8

## A major scale, as steps from the largest pan.
const STEPS: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]

var _pans: Array[Node3D] = []


func _ready() -> void:
	for i: int in count:
		var share := i / maxf(count - 1, 1)
		var radius := lerpf(0.17, 0.075, share)
		var hang := pivot(Vector3(lerpf(-0.5, 0.5, share) * (length - 0.35), -0.015, 0))
		hang.rotation.y = 0.12 * sin(i * 2.1)
		_pans.append(hang)
		tube([Vector3(0, 0.03, 0.012), Vector3(0, 0.03, -0.012), Vector3(0, -0.05, -0.012), Vector3(0, -0.055, 0.01), Vector3(0, -0.035, 0.014)], 0.003, "#2a2624 r0.5 m0.8", hang)
		var long := 0.1 + radius * 1.1
		box(Vector3(0.022, long, 0.006), Vector3(0, -0.045 - long / 2.0, 0), "hotel_brass", hang)
		var bowl := lathe([Vector2(0, 0), Vector2(radius * 0.86, 0), Vector2(radius, radius * 0.45), Vector2(radius * 0.96, radius * 0.45), Vector2(radius * 0.82, 0.006), Vector2(0, 0.006)], Vector3(0, -0.05 - long - radius, -radius * 0.2), "#c4703f r0.27 m0.6", hang)
		bowl.rotation.x = PI / 2.0
		handle("Tap the pan", Vector3(radius * 1.9, radius * 2.0 + long * 0.7, 0.14), Vector3(0, -0.05 - long * 0.65 - radius, 0), func(_player: Player) -> void: ring(i), hang)
	Blocks.light_from_probes(self)


func ring(i: int) -> void:
	sound("hotel_pan", _pans[i].position, -6.0, pow(2.0, STEPS[i % STEPS.size()] / 12.0))
	var swing := create_tween()
	for amount: float in [0.22, -0.16, 0.1, -0.05, 0.0]:
		swing.tween_property(_pans[i], "rotation:x", amount, 0.28).set_trans(Tween.TRANS_SINE)
