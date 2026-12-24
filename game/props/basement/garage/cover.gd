extends Prop
## Something to lift a corner of, such as a cloth over a car, or to try. `size` is
## what there is to point at, and `says` what is under it, a line at a time.

@export var prompt := "Look under the cloth"
@export var says: Array = []
@export var size := Vector3(1.9, 1.3, 4.4)
@export var hears := "garage_glove"

var _times := 0


func _ready() -> void:
	handle(prompt, size + Vector3(0.06, 0.02, 0.06), Vector3(0, size.y / 2.0, 0), func(_player: Player) -> void:
		sound(hears, Vector3(0, 0.8, 0), -12.0, 0.7)
		if not says.is_empty():
			Captions.say(self, says[_times % says.size()])
			_times += 1)
