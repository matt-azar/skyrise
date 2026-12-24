class_name LullBoothScrap
extends Prop
## The barrel for discs that didn't come out. It asks once.

var _asked := -1
var _handle: Interactable
var _look := 0.0


func _ready() -> void:
	words("SCRAP", 0.05, Vector3(0, 0.318, 0.1535), Color("7a2f26"), "bold").rotation.x = -0.05
	_handle = handle("", Vector3(0.34, 0.3, 0.34), Vector3(0, 0.42, 0), _use)
	_show()


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_show()


func _show() -> void:
	var held := LullBooth.of_held(Hands.carried(self)) if get_tree().get_first_node_in_group(&"player") != null else {}
	if held.is_empty():
		_asked = -1
		_handle.prompt = "Look in the barrel"
	else:
		_handle.prompt = "Yes, break it" if _asked == int(held.id) else "Scrap the record"


func _use(player: Player) -> void:
	var held := LullBooth.of_held(Hands.of(player).item)
	if held.is_empty():
		Captions.say(self, "Broken lacquer. Eleven of them say “Take 1.”")
	elif int(held.id) == 0 or int(held.id) > 100:
		Captions.say(self, "It bounces back out. It isn’t yours to throw away.")
	elif _asked != int(held.id):
		_asked = int(held.id)
		Captions.say(self, "“%s,” for good? There is only the one." % held.title)
	else:
		Hands.of(player).discard()
		LullBooth.scrap(self, int(held.id))
		sound("jazz_booth_break", Vector3(0, 0.4, 0), -4.0)
		_asked = -1
	_show()
