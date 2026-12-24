extends Prop
## Something small to touch: it makes a noise and may have something to say.

@export var prompt := "Touch it"
@export var size := Vector3.ONE * 0.15
@export var spot := Vector3.ZERO
@export var noise := "click"
@export var pitch := 1.0
@export var loud := -8.0
## Said in turn. Empty ones say nothing.
@export var lines: Array = []
@export var parrot := false

var times := 0


func _ready() -> void:
	handle(prompt, size, spot, func(_player: Player) -> void:
		sound(noise, spot, loud, pitch)
		if parrot:
			get_tree().call_group(&"mall_parrot", &"heard", noise)
		if not lines.is_empty() and not String(lines[times % lines.size()]).is_empty():
			Captions.say(self, lines[times % lines.size()])
		times += 1)
