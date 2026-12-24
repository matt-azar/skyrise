extends Prop
## The speaking tube to the chef, who is always somewhere else.

const LINES := 5

var heard := 0

var _voice: Voice
var _plug: Node3D
var _busy := false


func _ready() -> void:
	remember()
	part(RestKitchen.join([[RestKitchen.block(Vector3(0.2, 0.3, 0.02), RestKitchen.DARK, 0.008), Vector3(0, 0, 0.01)], [RestKitchen.turned([0.03, 0, 0.032, 0.05, 0.05, 0.09, 0.085, 0.12, 0.09, 0.121, 0.08, 0.116, 0.045, 0.088, 0.026, 0.05, 0, 0.05], RestKitchen.BRASS, 24), RestKitchen.turn(Vector3(90, 0, 0), Vector3(0, 0, 0.015))],
		[RestKitchen.bar([Vector3(0, 0.02, 0.03), Vector3(0, 0.2, 0.035), Vector3(0, 1.75, 0.035)], 0.02, RestKitchen.BRASS, 10), Vector3.ZERO], [RestKitchen.turned([0.021, 0, 0.032, 0, 0.032, 0.02, 0.021, 0.02], RestKitchen.BRASS, 14), Vector3(0, 0.6, 0.035)], [RestKitchen.turned([0.021, 0, 0.032, 0, 0.032, 0.02, 0.021, 0.02], RestKitchen.BRASS, 14), Vector3(0, 1.2, 0.035)]]), Vector3.ZERO)
	words("CHEF", 0.03, Vector3(0, -0.122, 0.022), Color("c2994a"), "deco")
	_voice = Voice.add_to(self, Vector3(0, 0, 0.15), -1.0)
	_plug = pivot(Vector3(0, 0, 0.11))
	part(RestKitchen.turned([0, 0, 0.03, 0, 0.04, 0.02, 0.014, 0.032, 0.014, 0.05, 0.02, 0.06, 0, 0.066], RestKitchen.OAK, 16), Vector3.ZERO, _plug).rotation.x = PI / 2.0
	tube([Vector3(0.07, -0.08, 0.03), Vector3(0.06, -0.15, 0.07), Vector3(0.03, -0.12, 0.12)], 0.002, RestKitchen.BRASS)
	handle("Speak to the chef", Vector3(0.26, 0.3, 0.24), Vector3(0, 0, 0.1), func(_player: Player) -> void: _listen())
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = int(state)


func _listen() -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_cork", Vector3(0, 0, 0.12), -16.0)
	create_tween().tween_property(_plug, "position", Vector3(0.03, -0.17, 0.09), 0.25)
	_voice.speak("restaurant_kitchen/tube_%d" % (heard % LINES + 1))
	heard += 1
	await _voice.said
	create_tween().tween_property(_plug, "position", Vector3(0, 0, 0.11), 0.25)
	_busy = false
