extends Prop
## A filing cabinet. Every drawer has been filled in, by somebody.

const PULLS := 4

var _next := 0


func _ready() -> void:
	for i: int in PULLS:
		handle("Look in the drawer", Vector3(0.44, 0.3, 0.06), Vector3(0, 0.2 + i * 0.315, 0.31), func(_player: Player) -> void:
			var files: Array = SecurityTapes.data().files
			sound("drawer_open", Vector3(0, 0.2 + i * 0.315, 0.3), -10.0)
			Captions.say(self, String(files[(_next + i + absi(name.hash())) % files.size()]))
			_next += 1).name = "Drawer%d" % i
