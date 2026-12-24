extends Prop
## A marble head on a pedestal. No one is sure whose.

@export var says := ""
@export var remark := ""


func _ready() -> void:
	var label := words(says, 0.036, Vector3(0, 0.77, 0.2062), Color("1f2a44"), "serif_bold")
	label.visibility_range_end = 6.0
	handle("Look at the bust", Vector3(0.5, 0.75, 0.46), Vector3(0, 1.42, 0), func(_player: Player) -> void: Captions.say(self, remark, 3.5))
