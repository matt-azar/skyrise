extends Prop
## Something to look at closely, with a remark or two about it.

@export var prompt := "Look closer"
## Separated by "|". Each look gives the next one, and the last one stays.
@export var lines := ""
@export var reach := Vector3(0.3, 0.3, 0.3)
@export var spot := Vector3(0, 0.15, 0)
@export var noise := ""

var _looks := 0


func _ready() -> void:
	handle(prompt, reach, spot, func(_player: Player) -> void:
		var all := lines.split("|")
		Captions.say(self, all[mini(_looks, all.size() - 1)])
		_looks += 1
		if not noise.is_empty():
			sound(noise, spot, -8.0))
