extends Prop
## Words that glow, for signs. In floor data, `set` them.

@export var text := "OPEN"
@export var font := "neon"
@export var color := "#ff8fc0"
@export var height := 0.3
@export var glow := 1.8
## Shows the words on the back too.
@export var two_sided := false


func _ready() -> void:
	for turn: float in ([0.0, PI] if two_sided else [0.0]):
		var side := pivot(Vector3.ZERO)
		side.rotation.y = turn
		var tint := Color(color)
		var label := words(text, height, Vector3(0, 0, 0.03), Color(tint.r * glow, tint.g * glow, tint.b * glow), font, side)
		label.double_sided = false
