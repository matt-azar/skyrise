class_name CasinoSlotsBooth
extends Prop
## The change booth: a bell, coin cups to carry, and Lena on the wire. The booth itself is
## boxes in tools/floors/casino_slots.py.

const COUNTER := 1.07
const LINES := ["booth_welcome", "booth_counters", "booth_comet", "booth_cup", "booth_clock", "booth_ivy"]

var rung := 0

var _voice: Voice


func _ready() -> void:
	for i: int in 3: # Three stacks of cups, one inside the other.
		for j: int in 5 - i:
			var cup := CasinoSlotsCup.body()
			cup.position = Vector3(0.62 + i * 0.13, COUNTER + j * 0.03, 0.62)
			cup.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			cup.visibility_range_end = SMALL_REACH
			add_child(cup)
	lathe([Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0.038, 0.012), Vector2(0.036, 0.024), Vector2(0.022, 0.042), Vector2(0.0001, 0.048)], Vector3(-0.55, COUNTER, 0.64), "chrome")
	cylinder(0.006, 0.02, Vector3(-0.55, COUNTER + 0.054, 0.64), "#17130f r0.4")
	handle("Take a coin cup", Vector3(0.42, 0.3, 0.2), Vector3(0.75, COUNTER + 0.12, 0.62), _take_cup)
	handle("Ring for change", Vector3(0.16, 0.14, 0.16), Vector3(-0.55, COUNTER + 0.05, 0.64), _ring)
	remember()


func _take_cup(player: Player) -> void:
	if Hands.has(self, "coin_cup"):
		Captions.say(self, "One is enough. They're optimistic cups.")
		return
	Hands.of(player).take(CasinoSlotsCup.new())
	Captions.say(self, "A paper cup. What the machines pay will fall into it.")


func _ring(_player: Player) -> void:
	sound("desk_bell", Vector3(-0.55, COUNTER, 0.64), -6.0)
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, 1.75, 0.5), -2.0)
	if _voice.is_speaking():
		return
	var line: String = LINES[rung % LINES.size()]
	rung += 1
	get_tree().create_timer(0.7, false).timeout.connect(_voice.speak.bind("casino_slots/" + line))
	Casino.stake(self)


func capture() -> Dictionary:
	return {"rung": rung}


func restore(state: Dictionary) -> void:
	rung = int(state.get("rung", 0))
