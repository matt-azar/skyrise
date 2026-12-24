class_name HauntedHerChair
extends HauntedSleep
## Adelaide's own chair, with her shawl over its arm. HauntedVigil brings her.

const GROUP := &"haunted_sleep_her_chair"

var ghost: HauntedGhost

var _voice: Voice
var _asked := 0


func _ready() -> void:
	add_to_group(GROUP)
	ghost = HauntedGhost.add_to(self, "adelaide", Vector3(0, 0, 0.06))
	ghost.pose = &"sitting"
	ghost.watches = true
	_voice = Voice.add_to(self, Vector3(0, 1.15, 0.1))
	(find_children("*", "Seat", true, false)[0] as Seat).used.connect(_on_sat)


func voice() -> Voice:
	return _voice


func come(seconds: float) -> void:
	ghost.appear(seconds, 0.85)


func go(seconds: float) -> void:
	ghost.fade(seconds)


func _on_sat(_player: Player) -> void:
	var home := house()
	if home == null or home.is_rested("adelaide"):
		Captions.say(self, "It fits you better than you expected.")
	elif _asked == 0:
		_voice.speak(VOICES + "my_chair")
	else:
		Captions.say(self, "Cold, in the exact shape of somebody small.")
	_asked += 1
