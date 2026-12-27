extends Prop
## Copper measures from a gill to a peck. Each rings when tapped, the big ones low.

const NAMES: Array[String] = ["One gill", "Half a pint", "One pint", "One quart", "Half a gallon", "One gallon", "One peck"]
const NOTES: Array[int] = [12, 9, 7, 5, 4, 2, 0]

@export var shelf := 1.02

var _cups: Array[Node3D] = []


func _ready() -> void:
	var x := -0.6
	for i: int in NAMES.size():
		var r := 0.03 * pow(2.0, i / 3.0)
		x += r
		var cup := pivot(Vector3(x, shelf, 0))
		var tall := r * 1.9
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, tall * 0.04), Vector2(r * 0.95, tall * 0.07), Vector2(r * 0.95, tall * 0.88), Vector2(r, tall * 0.92), Vector2(r * 1.02, tall),
			Vector2(r * 0.95, tall), Vector2(r * 0.9, tall * 0.9), Vector2(r * 0.88, tall * 0.1), Vector2(0, tall * 0.08)]), Blocks.material("#b0693c r0.35 m0.55"), 18), Vector3.ZERO, cup)
		var grip: Array[Vector3] = [Vector3(0, tall * 0.8, r * 0.9), Vector3(0, tall * 0.85, r * 1.4), Vector3(0, tall * 0.6, r * 1.55), Vector3(0, tall * 0.3, r * 1.3), Vector3(0, tall * 0.2, r * 0.9)]
		part(Shapes.tube(Shapes.bent(PackedVector3Array(grip)), 0.0035 + r * 0.03, Blocks.material("#b0693c r0.35 m0.55")), Vector3.ZERO, cup).rotation.y = 0.7
		handle("Tap: " + NAMES[i].to_lower(), Vector3(r * 2.0, tall + 0.03, r * 2.0), Vector3(0, tall / 2.0, 0), func(_player: Player) -> void: _tap(i), cup)
		_cups.append(cup)
		x += r + 0.022


func _tap(i: int) -> void:
	sound("lab_front_measure", _cups[i].position, -6.0, pow(2.0, (NOTES[i] - 5) / 12.0))
	var rock := create_tween()
	rock.tween_property(_cups[i], "rotation:z", 0.05, 0.05)
	rock.tween_property(_cups[i], "rotation:z", -0.03, 0.09)
	rock.tween_property(_cups[i], "rotation:z", 0.0, 0.12)
	Captions.say(self, NAMES[i] + ".", 1.4)
