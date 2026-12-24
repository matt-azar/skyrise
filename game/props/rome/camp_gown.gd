class_name RomeCampGown
extends Prop
## Brutus's gown, on a hook on the tent pole. The book he cannot find is in its pocket.

var emptied := false

var _voice: Voice
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.12, 0.13, 0.012), Vector3(-0.1, 1.0, 0.345), "#8d8470 r1").rotation = Vector3(-0.08, -0.2, 0.05)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.4))
	_handle = handle("Feel in the pocket", Vector3(0.6, 1.3, 0.4), Vector3(0, 1.25, 0.2), _feel)
	remember()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"camp_book":
				emptied = true)


func _feel(_player: Player) -> void:
	sound("rome_camp_leather", Vector3(0, 1, 0.3), -8.0, 1.2)
	if emptied:
		Captions.say(self, "The other pocket has a letter in it, in a woman's hand. It has been folded and unfolded a great deal.")
		return
	emptied = true
	_voice.speak("rome_camp/gown")
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"camp_book", {"from": "gown"})


func capture() -> Dictionary:
	return {"emptied": emptied}


func restore(state: Dictionary) -> void:
	emptied = bool(state.get("emptied", false))
