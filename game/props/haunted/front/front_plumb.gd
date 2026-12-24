class_name HauntedFrontPlumb
extends HauntedProp
## A plumb line that hangs a little toward the house instead of down. Pushed,
## it swings and settles there again.

@export var hang := 1.25
@export var pull := 0.13

var angle := 0.0
var speed := 0.0

var _line: Node3D


func _ready() -> void:
	angle = pull
	_line = pivot(Vector3(0, hang + 0.18, 0))
	cylinder(0.0022, hang, Vector3(0, -hang / 2.0, 0), "#c8b890 r1", _line)
	lathe([Vector2(0, 0), Vector2(0.004, 0.012), Vector2(0.021, 0.06), Vector2(0.021, 0.085), Vector2(0.008, 0.095), Vector2(0.008, 0.11), Vector2(0, 0.112)], Vector3(0, -hang - 0.1, 0), "brass", _line)
	handle("Push the plumb bob", Vector3(0.18, 0.4, 0.3), Vector3(0, 0.3, 0.12), func(_by: Player) -> void:
		speed -= 1.7
		set_process(true)
		Captions.say(self, "Down is that way, apparently."))
	_line.rotation.x = -angle


func _process(delta: float) -> void:
	speed -= sin(angle - pull) * 9.8 / hang * delta
	speed *= 1.0 - 0.7 * delta
	angle += speed * delta
	_line.rotation.x = -angle
	if absf(speed) < 0.002 and absf(angle - pull) < 0.002:
		set_process(false)
