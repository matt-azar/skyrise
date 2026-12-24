extends Prop
## The floor monitor, which shows the contestants what camera 5 sees. They are
## never in it.

@export var source := "cam5"

var _screen: TvScreen


func _ready() -> void:
	_screen = TvScreen.make(StringName(source), Vector2(1.04, 0.585))
	_screen.position = Vector3(0, 1.27, 0.262)
	add_child(_screen)
	handle("Switch the monitor", Vector3(0.24, 0.12, 0.08), Vector3(0, 0.88, 0.28), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.88, 0.3), -8.0)
		_screen.source = &"program" if _screen.source == &"cam5" else &"cam5"
		Captions.say(self, "Program." if _screen.source == &"program" else "Camera 5.", 1.2))
