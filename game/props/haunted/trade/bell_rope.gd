class_name HauntedBellRope
extends HauntedProp
## The rope to the bell in the belfry. Seven pulls are one step of the service.
## Tells the house &"toll" {"count"} each time the bell sounds.

const CEILING := 3.7
const LOW := 0.75
const PULL := 0.16 # How far it stretches, as a share of its length.
const GRIP := 1.45
const WAIT := 1.7
const COUNTS: Array[String] = ["One.", "Two.", "Three.", "Four.", "Five.", "Six.", "Seven. That will do."]

var tolled := 0

var _rope: Node3D
var _ready_at := 0.0


func _ready() -> void:
	_rope = pivot(Vector3(0, CEILING, 0))
	var long := CEILING - LOW
	for i: int in 2: # Two strands, twisted.
		var path: Array[Vector3] = []
		for k: int in 61:
			var turn := k * 0.95 + i * PI
			path.append(Vector3(cos(turn) * 0.007, -long * k / 60.0, sin(turn) * 0.007))
		tube(path, 0.009, "#a08a62 r0.95", _rope)
	for i: int in 12: # The woolen grip, striped.
		lathe([Vector2(0, 0), Vector2(0.022, 0.004), Vector2(0.027, 0.022), Vector2(0.022, 0.04), Vector2(0, 0.044)], Vector3(0, GRIP - CEILING + i * 0.04, 0), "#5a1a2a r0.95" if i % 2 else "#cfc4a8 r0.95", _rope)
	lathe([Vector2(0, 0), Vector2(0.02, 0.01), Vector2(0.026, 0.04), Vector2(0.016, 0.07), Vector2(0, 0.075)], Vector3(0, -long - 0.05, 0), "#5a1a2a r0.95", _rope)
	handle("Toll the bell", Vector3(0.24, 1.3, 0.24), Vector3(0, 1.4, 0), func(_by: Player) -> void: pull())


func pull() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _ready_at:
		return
	_ready_at = now + WAIT
	sound("haunted_trade_rope", Vector3(0, 1.6, 0), -10.0, randf_range(0.92, 1.05))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_rope, ^"scale:y", 1.0 + PULL, 0.55)
	tween.tween_callback(_toll)
	tween.tween_property(_rope, ^"scale:y", 0.97, 0.7)
	tween.tween_property(_rope, ^"scale:y", 1.0, 0.4)


func _toll() -> void:
	sound("haunted_trade_toll", Vector3(0, 5.0, 0), 2.0)
	var house := HauntedHouse.of(self)
	tolled = 1 + (int(house.memory.get("service_bell", 0)) if house != null else tolled)
	if house != null:
		house.memory["service_bell"] = tolled
	if tolled <= COUNTS.size():
		Captions.say(self, COUNTS[tolled - 1], 1.4)
	if house == null:
		return
	house.tell(&"toll", {"count": tolled})
	if tolled == 7:
		house.gutter(global_position + Vector3.UP, 12.0, 2.5)
		HauntedService.finish(self, "bell")
