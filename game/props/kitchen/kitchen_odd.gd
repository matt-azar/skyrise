class_name KitchenOdd
extends Held
## Odds and ends from the drawers. Using one says something about it.

var _spec: Dictionary
var _next := 0


func _init(odd: String = "spoon") -> void:
	_spec = Kitchen.data().odds[odd]
	var wide: Array = _spec.size
	super(StringName("odd:" + odd), _spec.name, Vector3(wide[0], wide[1], wide[2]))
	verb = _spec.verb
	pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.13, -0.2, -0.42))
	add_child(Kitchen.model("odd:" + odd, _build.bind(odd)))
	on_use = func(player: Player) -> void:
		var lines: Array = _spec.says
		Captions.say(self, lines[mini(_next, lines.size() - 1)])
		_next += 1
		Sounds.play(player.camera, String(_spec.get("sound", "click")), Vector3(0, -0.1, -0.3), -12.0, float(_spec.get("pitch", 1.0)))


static func _build(root: Node3D, odd: String) -> void:
	match odd:
		"spoon":
			Kitchen.pipe(root, [Vector3(0, 0.006, 0.09), Vector3(0, 0.008, 0.02), Vector3(0, 0.005, -0.045)], 0.003, "chrome")
			Kitchen.ball(root, Vector3(0.036, 0.007, 0.052), Vector3(0, 0.005, -0.065), "chrome")
		"key":
			Kitchen.turned(root, [Vector2(0.006, 0), Vector2(0.013, 0), Vector2(0.013, 0.003), Vector2(0.006, 0.003), Vector2(0.006, 0)], "#b8903c r0.3 m0.8", Vector3(0, 0, 0.02), 18)
			Kitchen.box(root, Vector3(0.006, 0.003, 0.04), Vector3(0, 0.0015, -0.012), "#b8903c r0.3 m0.8")
			for i: int in 3:
				Kitchen.box(root, Vector3(0.006, 0.003, 0.003), Vector3(0.005, 0.0015, -0.03 + i * 0.006), "#b8903c r0.3 m0.8")
			Kitchen.box(root, Vector3(0.026, 0.002, 0.05), Vector3(0.012, 0.001, 0.058), "#d88a28 r0.7", Vector3(0, 0.25, 0))
		"tape":
			Kitchen.turned(root, [Vector2(0.022, 0), Vector2(0.026, 0), Vector2(0.026, 0.02), Vector2(0.022, 0.02), Vector2(0.022, 0)], "#e8e2d0 r0.8")
			Kitchen.turned(root, [Vector2(0.026, 0.0005), Vector2(0.04, 0.0005), Vector2(0.04, 0.0195), Vector2(0.026, 0.0195)], "#d88a28 r0.35")
		"candles":
			Kitchen.box(root, Vector3(0.07, 0.014, 0.1), Vector3(0, 0.007, 0), "#eeeae0 r0.7")
			for i: int in 7:
				Kitchen.disc(root, 0.0028, 0.075, Vector3(-0.024 + i * 0.008, 0.016, 0), "#d88a28 r0.5" if i % 2 == 0 else "#f6f3ea r0.5", Vector3(PI / 2.0, 0, 0))
		"sponge":
			Kitchen.soft_box(root, Vector3(0.11, 0.024, 0.07), 0.005, Vector3(0, 0.012, 0), "#dca040 r0.95")
			Kitchen.box(root, Vector3(0.108, 0.007, 0.068), Vector3(0, 0.0275, 0), "#34383a r1")
		"soap":
			Kitchen.turned(root, [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.034, 0.006), Vector2(0.03, 0.14), Vector2(0.012, 0.165), Vector2(0.012, 0.178), Vector2(0, 0.178)], "#e09a34 r0.1 a0.85")
			Kitchen.turned(root, [Vector2(0.013, 0.175), Vector2(0.013, 0.192), Vector2(0.004, 0.2), Vector2(0, 0.21)], "#f2f0ea r0.4")
			Kitchen.print_on(root, "GLOSS", 0.018, Vector3(0, 0.08, 0.0335), "#f2f0ea", "bold", 0.042)
