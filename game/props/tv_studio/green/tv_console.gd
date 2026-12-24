extends Prop
## The green room's television. The big dial goes round every picture the station
## has, and the small one turns it on and off.

const NAMES: Dictionary[StringName, String] = {&"program": "Channel 45", &"card": "Test card"}

var source: StringName = &"program"
var on := true

var _screen: TvScreen
var _dial: Node3D
var _knob: Node3D
var _light: OmniLight3D
var _number := 0
var _power: Interactable


func _ready() -> void:
	remember()
	_screen = TvScreen.make(source, Vector2(0.72, 0.46))
	_screen.position = Vector3(-0.18, 0.72, 0.243)
	add_child(_screen)
	_dial = _make_knob(Vector3(0.42, 0.83, 0.235), 0.055)
	_knob = _make_knob(Vector3(0.42, 0.66, 0.235), 0.032)
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0) * 0.072
		ball(0.004, Vector3(0.42 + way.x, 0.83 + way.y, 0.232), "#e2d8c2 r0.5 g0.3")
	_light = lamp(Vector3(-0.18, 0.75, 0.7), Color("a8c4e8"), 0.35, 2.2)
	handle("Turn the channel dial", Vector3(0.17, 0.17, 0.08), Vector3(0.42, 0.83, 0.25), func(_by: Player) -> void: turn()).name = "Dial"
	_power = handle("", Vector3(0.12, 0.1, 0.08), Vector3(0.42, 0.66, 0.25), func(_by: Player) -> void:
		on = not on
		sound("switch", Vector3(0.42, 0.66, 0.25), -6.0, 0.8)
		_show())
	_power.name = "Power"
	_show()


func capture() -> Variant:
	return {"source": String(source), "on": on}


func restore(state: Variant) -> void:
	source = StringName(state.source)
	on = bool(state.on)
	_show()


## The pictures the dial can find, always starting with what is on air.
func channels() -> Array[StringName]:
	var found: Array[StringName] = [&"program"]
	found.append_array(TvNet.of(self).sources())
	return found


func turn() -> void:
	var all := channels()
	source = all[(all.find(source) + 1) % all.size()]
	_number += 1
	on = true
	sound("tv_attic_dial", _dial.position, -5.0)
	create_tween().tween_property(_dial, "rotation:z", -_number * TAU / 12.0, 0.15)
	var title: String = NAMES.get(source, "")
	Captions.say(self, title if not title.is_empty() else TvNet.of(self).title(source), 2.0)
	_show()


func _make_knob(at: Vector3, wide: float) -> Node3D:
	var knob := pivot(at)
	AtticKit.lathe(knob, [Vector2(wide, 0), Vector2(wide, 0.012), Vector2(wide * 0.8, 0.02), Vector2(wide * 0.75, 0.034), Vector2(0, 0.036)], Vector3.ZERO, AtticKit.BRASS, Vector3(PI / 2.0, 0, 0), 24)
	AtticKit.box(knob, Vector3(0.006, wide * 0.8, 0.004), Vector3(0, wide * 0.4, 0.037), "#14213d r0.4")
	AtticKit.fuse(knob)
	return knob


func _show() -> void:
	_screen.source = source
	_screen.on = on
	_light.visible = on
	_knob.rotation.z = -0.9 if on else 0.6
	_power.prompt = "Turn off the television" if on else "Turn on the television"
