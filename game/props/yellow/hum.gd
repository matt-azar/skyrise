class_name YellowHum
extends Node
## What the floor sounds like: ballasts, their echo in the ceiling, and air. The hum follows
## the lights around the player, and stops altogether in one room.

const HUM_DB := -15.0
const BUZZ_DB := -24.0
const AIR_DB := -21.0

## 0 where it is silent, 1 where it is not.
var presence := 1.0
var level := 0.0

var _hum: AudioStreamPlayer
var _low: AudioStreamPlayer
var _air: AudioStreamPlayer
var _pitch := 1.0
var _others: Dictionary[AudioStreamPlayer, float] = {} # The building's own loops, and how much of each is let in.


func _ready() -> void:
	process_priority = 100 # After Ambience, which sets its volumes every frame.
	_hum = _loop("loop_yellow_hum")
	_low = _loop("loop_yellow_low")
	_air = _loop("loop_yellow_air")
	var floors := FloorManager.containing(self)
	var ambience := floors.get_parent().get_node_or_null(^"Ambience") if floors != null else null
	if ambience != null:
		for node: Node in ambience.get_children():
			var speaker := node as AudioStreamPlayer
			if speaker != null:
				var path := speaker.stream.resource_path
				_others[speaker] = 0.0 if path.contains("city") else 0.5 # There are no windows here.


func _loop(id: String) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	speaker.volume_linear = 0.0
	add_child(speaker)
	speaker.play()
	return speaker


## How much of the floor is heard at a point of the plan.
func presence_at(at: Vector2) -> float:
	var yellow := get_parent() as Yellow
	if Yellow.QUIET.has_point(at):
		return 0.0
	var let_in := 1.0 - 0.17 * yellow.corridor.turns
	if at.y < -9.0 and at.x > 12.0: # The last few steps before the door.
		let_in *= clampf((14.7 - at.x) / 2.7, 0.0, 1.0)
	return clampf(let_in, 0.0, 1.0)


func _process(delta: float) -> void:
	var yellow := get_parent() as Yellow
	var at := yellow.walker_at()
	if at == Vector2.INF:
		return
	var ease_in := 1.0 - exp(-1.6 * delta)
	presence = lerpf(presence, presence_at(at), ease_in)
	if presence < 0.004:
		presence = 0.0
	level = lerpf(level, clampf(yellow.light.around(at) / 2.2, 0.0, 1.2), ease_in)
	var heat := float(yellow.memory.get("heat", 72.0))
	var place := sin(at.x * 0.21) * 0.012 + sin(at.y * 0.17 + 1.0) * 0.012
	_pitch = lerpf(_pitch, 1.0 + place + (heat - 72.0) * 0.004, ease_in)
	_hum.pitch_scale = _pitch
	_low.pitch_scale = 2.0 - _pitch
	_hum.volume_linear = db_to_linear(BUZZ_DB) * presence * level * (0.65 + 0.35 * sin(at.x * 0.5 + at.y * 0.35))
	_low.volume_linear = db_to_linear(HUM_DB) * presence * level
	_air.volume_linear = db_to_linear(AIR_DB) * presence * clampf(0.7 + absf(heat - 72.0) * 0.08, 0.0, 1.8)
	for speaker: AudioStreamPlayer in _others:
		if is_instance_valid(speaker):
			speaker.volume_linear *= _others[speaker] * presence
