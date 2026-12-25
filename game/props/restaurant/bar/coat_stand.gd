extends Prop
## A bentwood stand with a bowler and an umbrella on it. The hat can be tried on.
## Hats and umbrellas go back on any hook, and are back there the next time anybody comes.

const THINGS: Dictionary[String, String] = {"hat": "Bowler hat", "umbrella": "Umbrella"}

var here := {"hat": true, "umbrella": true}

var _shown: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	var hook := Vector3(0.2 * cos(PI / 2.0 + 0.4 + PI), 1.66, 0.2 * sin(PI / 2.0 + 0.4 + PI))
	var other := Vector3(0.2 * cos(0.4), 1.6, 0.2 * sin(0.4))
	_shown["hat"] = pivot(hook + Vector3(0, 0.02, 0))
	_shown["hat"].rotation = Vector3(0.35, 0, 0.2)
	_shown["umbrella"] = pivot(other + Vector3(0.0, -1.0, 0.0))
	for id: String in THINGS:
		_draw(id, _shown[id])
	_handles["hat"] = handle("Take the hat", Vector3(0.32, 0.22, 0.32), hook + Vector3(0, 0.08, 0), func(player: Player) -> void: _touch(player, "hat"))
	_handles["umbrella"] = handle("Take the umbrella", Vector3(0.14, 1.0, 0.14), other + Vector3(0, -0.5, 0), func(player: Player) -> void: _touch(player, "umbrella"))
	_show()
	Blocks.light_from_probes(self)


func _draw(id: String, to: Node3D) -> void:
	if id == "hat":
		lathe([Vector2(0, 0.0), Vector2(0.125, 0.006), Vector2(0.142, 0.016), Vector2(0.14, 0.022), Vector2(0.1, 0.012), Vector2(0.096, 0.07), Vector2(0.082, 0.115), Vector2(0.045, 0.138), Vector2(0, 0.142)], Vector3.ZERO, "#17161a r0.85", to)
		lathe([Vector2(0.101, 0.014), Vector2(0.099, 0.044)], Vector3.ZERO, "#0b0b0d r0.4", to)
	else:
		lathe([Vector2(0, 0), Vector2(0.006, 0.03), Vector2(0.03, 0.14), Vector2(0.036, 0.4), Vector2(0.016, 0.68), Vector2(0, 0.7)], Vector3.ZERO, "#122b30 r0.8", to)
		tube([Vector3(0, 0.66, 0), Vector3(0, 0.93, 0), Vector3(0.012, 0.98, 0), Vector3(0.045, 0.99, 0), Vector3(0.062, 0.96, 0), Vector3(0.06, 0.92, 0)], 0.01, "#5a3018 r0.35", to)


func _touch(player: Player, id: String) -> void:
	var hands := Hands.of(player)
	if hands.item != null and THINGS.has(String(hands.item.id)) and not bool(here[String(hands.item.id)]):
		here[String(hands.item.id)] = true
		hands.discard()
		sound("hotel_coat_rail", Vector3(0, 1.6, 0), -16.0)
	elif bool(here[id]):
		here[id] = false
		sound("hotel_coat_rail", Vector3(0, 1.6, 0), -18.0, 1.1)
		_give(player, id)
	else:
		Captions.say(self, "The hook is free for a hat or an umbrella.")
	_show()


func _give(player: Player, id: String) -> void:
	var held := Held.new(StringName(id), THINGS[id], Vector3(0.28, 0.14, 0.28) if id == "hat" else Vector3(0.1, 1.0, 0.1))
	_draw(id, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0, -0.1)), Vector3(0.2, -0.36, -0.55)) if id == "hat" else Transform3D(Basis.from_euler(Vector3(-0.9, 0.0, 0.25)), Vector3(0.3, -0.75, -0.2))
	if id == "hat":
		held.verb = "Try it on"
		held.on_use = func(by: Player) -> void:
			Captions.say(by, "The hat fits. The initials inside are M. P.")
			Sounds.play(by.camera, "hotel_coat", Vector3(0, 0.1, 0), -20.0)
	Hands.of(player).take(held)


func _show() -> void:
	for id: String in THINGS:
		_shown[id].visible = here[id]
		_handles[id].prompt = ("Take the " + id) if here[id] else "Use the hook"

