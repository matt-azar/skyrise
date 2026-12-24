extends Prop
## Mrs. Abernathy's desk: a bell, a drawer of string and the blue box of mittens.

var _rings := 0


func _ready() -> void:
	var bell := pivot(Vector3(0.02, 0.76, -0.17))
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.046, 0), Vector2(0.046, 0.007), Vector2(0.0, 0.009)], Vector3.ZERO, "#3b2a1c r0.6")
	art.lathe([Vector2(0.04, 0.012), Vector2(0.036, 0.028), Vector2(0.018, 0.042), Vector2(0.0, 0.045)], Vector3.ZERO, "#b08a3c r0.35 m0.85")
	part(art.build(), Vector3.ZERO, bell)
	var knob := cylinder(0.006, 0.014, Vector3(0, 0.05, 0), "#8d8d86 r0.3 m0.9", bell)
	handle("Ring for Mrs. Abernathy", Vector3(0.11, 0.09, 0.11), Vector3(0, 0.03, 0), func(player: Player) -> void:
		_rings += 1
		sound("desk_bell", bell.position, -6.0, 0.94)
		var press := create_tween()
		press.tween_property(knob, "position:y", 0.044, 0.04)
		press.tween_property(knob, "position:y", 0.05, 0.1)
		if _rings == 3:
			Captions.say(player, "Nobody comes. The cocoa tin is warm."), bell)
	handle("Open the blue box", Vector3(0.26, 0.14, 0.19), Vector3(-0.42, 0.82, -0.14), func(player: Player) -> void:
		sound("pier_story_lid", Vector3(-0.42, 0.85, -0.14), -10.0)
		Captions.say(player, "Mittens. All of them for the right hand."))
	PierStoryModels.fade(self, 13.0)
