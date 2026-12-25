extends Prop
## A letter box on the wall for sealed letters. It keeps count of what was posted.

var posted := 0


func _ready() -> void:
	remember()
	var iron := "#4a6b60 r0.6 m0.4"
	part(Ironwork.join([[Ironwork.box(Vector3(0.3, 0.42, 0.14), 0.02, "#22355c r0.45"), Vector3(0, 0, 0.07)], [Ironwork.box(Vector3(0.33, 0.03, 0.17), 0.01, iron), Vector3(0, 0.215, 0.08)], [Ironwork.box(Vector3(0.33, 0.03, 0.17), 0.01, iron), Vector3(0, -0.215, 0.08)],
		[Ironwork.box(Vector3(0.22, 0.045, 0.012), 0.004, "lib_brass_loose"), Vector3(0, 0.12, 0.143)], [Ironwork.box(Vector3(0.19, 0.014, 0.004), 0.0, "#0b0a0a r0.9"), Vector3(0, 0.12, 0.15)]]), Vector3.ZERO)
	words("LETTERS", 0.028, Vector3(0, 0.045, 0.1415), Color("c9a55a"), "serif_bold").visibility_range_end = 7.0
	words("Collected at 10, 2 and 6", 0.014, Vector3(0, -0.01, 0.1415), Color("c9a55a"), "serif").visibility_range_end = 5.0
	handle("Post a letter", Vector3(0.32, 0.4, 0.18), Vector3(0, 0, 0.09), _post)


func capture() -> Dictionary:
	return {"posted": posted}


func restore(state: Dictionary) -> void:
	posted = int(state.get("posted", 0))


func _post(player: Player) -> void:
	var item := Hands.of(player).item
	if item == null or item.id != &"rare_letter":
		Captions.say(self, "You need a sealed letter from the desk.", 3.0)
		return
	posted += 1
	Hands.of(player).discard()
	sound("lib_rare_post", Vector3(0, 0.1, 0.1), -4.0)
	Captions.say(self, "You post the letter.", 2.5)
