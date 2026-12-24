extends Prop
## Feet and inches on a strip of paper. The origin is on the wall, at the floor.

const SIZE := 0.936

var _tries := 0


func _ready() -> void:
	part(SchoolKit.picture("sign_height", Vector2(SIZE, SIZE)), Vector3(0, 1.324, 0.004))
	handle("Stand against it", Vector3(SIZE, SIZE, 0.05), Vector3(0, 1.324, 0.02), func(_player: Player) -> void:
		sound("school_chalk_tap", Vector3(0, 1.6, 0), -14.0, 0.8)
		_tries += 1
		Captions.say(self, "Five feet, two inches. You're already on it." if _tries % 2 == 1 else "Five feet, two inches. The mark is a little darker."))
