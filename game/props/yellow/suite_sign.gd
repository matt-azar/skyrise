extends YellowProp
## A suite number beside a doorway. The numbers are not in order, and out of sight one
## changes now and then.

@export var number := 1301

var _text: Label3D


func _ready() -> void:
	remember()
	piece("walls/suite")
	_text = label(str(number), 0.052, Vector3(0, 0.005, 0.0085), Color("e6d9a8"))
	label("AVAILABLE", 0.0125, Vector3(0, -0.034, 0.0085), Color("b9aa78"))
	every(60.0, func() -> void:
		if player_distance() > 4.0 and is_unseen(Vector3(0, 0, 0.02)) and randf() < 0.3:
			change())


func change() -> void:
	number = 1300 + posmod(number - 1300 + randi_range(1, 12), 14)
	_text.text = str(number)


func capture() -> Variant:
	return number


func restore(state: Variant) -> void:
	number = int(state)
	_text.text = str(number)
