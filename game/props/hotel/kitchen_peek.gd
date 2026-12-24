class_name HotelPeek
extends Prop
## Something to look at more closely. Each look gives the next of its lines.

@export var title := "Look"
## Split by "|".
@export var lines := ""
@export var noise := ""
@export var wide := 0.4
@export var high := 0.4
@export var deep := 0.4
@export var up := 0.0

var _looks := 0


func _ready() -> void:
	handle(title, Vector3(wide, high, deep), Vector3(0, up + high / 2.0, 0), func(_player: Player) -> void:
		var all := lines.split("|", false)
		if not noise.is_empty():
			sound(noise, Vector3(0, up + high / 2.0, 0), -10.0)
		if not all.is_empty():
			Captions.say(self, all[_looks % all.size()])
		_looks += 1)
