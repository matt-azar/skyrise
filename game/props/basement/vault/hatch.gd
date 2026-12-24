extends Prop
## The escape door, painted shut from this side. Knock twice.

var _knocks := 0
var _quiet := 0.0


func _ready() -> void:
	handle("Knock", Vector3(1.1, 1.3, 0.2), Vector3(0, 1.4, 0.1), func(_player: Player) -> void:
		sound("vault_dog", Vector3(0, 1.4, 0), -14.0, 1.6)
		_knocks += 1
		_quiet = 1.6)
	handle("Try the levers", Vector3(1.1, 0.7, 0.2), Vector3(0, 0.4, 0.1), func(_player: Player) -> void:
		sound("doors_rattle", Vector3(0, 0.6, 0), -14.0, 0.7)
		Captions.say(self, "Painted shut, from this side. The brush is still on the floor."))


func _physics_process(delta: float) -> void:
	if _knocks == 0:
		return
	_quiet -= delta
	if _quiet > 0.0:
		return
	if _knocks == 2:
		sound("vault_knock", Vector3(0, 1.4, -0.5), 0.0)
		Captions.say(self, "Two knocks, from the other side.")
	elif _knocks == 1:
		Captions.say(self, "Pipes, they would say.")
	else:
		Captions.say(self, "Nothing. You lost count, or they did.")
	_knocks = 0
