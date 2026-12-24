class_name HotelRadio
extends Prop
## A table radio with four stations. The same program plays in every room, so
## two radios are always at the same word. Lines are in data/voices/hotel_rooms.json.

const STATIONS: Array[String] = ["music", "serial", "weather", "numbers"]
const TITLES: Array[String] = ["Dance music", "A story", "The weather", "Numbers"]
const LINES: Array[int] = [0, 12, 10, 8] # Spoken lines on each channel.
const EVERY := 8.0 # Seconds from one line to the next.
const FAR := 15.0

@export var channel := -1 ## -1 is off.

var _music: AudioStreamPlayer3D
var _voice: Voice
var _clock: Timer
var _dial: MeshInstance3D
var _needle: Node3D
var _power: Interactable
var _tune: Interactable
var _last := 0
var _said := -1


func _ready() -> void:
	remember()
	add_to_group(HotelBed.GROUP)
	_dial = part(HotelParts.shared("radio_dial", func() -> Array:
		return [HotelParts.box(0.16, 0.05, 0.004, 0, 0.16, 0.098, "#ffd9a0 g1.4", 0.0)]), Vector3.ZERO)
	_needle = pivot(Vector3(0, 0.185, 0.102))
	box(Vector3(0.003, 0.044, 0.002), Vector3.ZERO, "#8a1c18", _needle)
	for side: float in [-1.0, 1.0]:
		var knob := pivot(Vector3(side * 0.1, 0.07, 0.108))
		part(HotelParts.shared("radio_knob", func() -> Array:
			return [HotelParts.turned(HotelParts.cylinder(0.04, 0.026, 0, -0.013, 0, "hotel_gold"), Vector3(90, 0, 0)),
					HotelParts.box(0.004, 0.014, 0.002, 0, 0.003, 0.013, "#2a1810")]), Vector3.ZERO, knob)
	_power = handle("", Vector3(0.17, 0.1, 0.07), Vector3(-0.1, 0.07, 0.11), func(_player: Player) -> void:
		sound("click", Vector3(-0.1, 0.07, 0.1), -10.0)
		_turn_to(_last if channel < 0 else -1))
	_tune = handle("", Vector3(0.17, 0.1, 0.07), Vector3(0.1, 0.07, 0.11), func(_player: Player) -> void:
		sound("click", Vector3(0.1, 0.07, 0.1), -10.0, 1.3)
		_turn_to((_last + 1) % STATIONS.size()))
	_turn_to(channel)


func in_the_night() -> void:
	_turn_to(3)


func capture() -> Variant:
	return [channel, _last]


func restore(saved: Variant) -> void:
	_last = int((saved as Array)[1])
	_turn_to(int((saved as Array)[0]))


func _turn_to(now: int) -> void:
	channel = now
	var on := channel >= 0
	if on:
		_last = channel
	_dial.visible = on
	_needle.position.x = -0.06 + _last * 0.04
	_power.prompt = "Turn off the radio" if on else "Turn on the radio"
	_tune.prompt = "Change the station: " + TITLES[_last].to_lower() if on else "Turn on the radio"
	if not on:
		if _clock != null:
			_clock.stop()
			_music.stop()
			_voice.quiet()
			_voice.set_process(false)
		return
	if _clock == null: # Most radios are never turned on.
		_music = loop("loop_hotel_radio_music", Vector3(0, 0.15, 0.05), -10.0, FAR)
		_voice = Voice.add_to(self, Vector3(0, 0.15, 0.05), -4.0)
		_voice.earshot = 6.0
		_clock = Timer.new()
		_clock.wait_time = 0.5
		_clock.timeout.connect(_listen)
		add_child(_clock)
	_voice.quiet()
	_said = -1
	_music.stop()
	_music.stream = Sounds.stream("loop_hotel_radio_" + STATIONS[channel])
	FloorManager.when_complete(_start_music)
	FloorManager.when_complete(_clock.start)


func _start_music() -> void:
	if channel >= 0 and is_inside_tree():
		_music.play(fmod(Time.get_ticks_msec() / 1000.0, _music.stream.get_length()))


## Twice a second while on: rests when nobody is near, and says the next line.
func _listen() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and player.global_position.distance_to(global_position) < FAR
	_music.stream_paused = not near
	_voice.set_process(near)
	if not near or LINES[channel] == 0:
		return
	var now := int(Time.get_ticks_msec() / 1000.0 / EVERY) % LINES[channel]
	if now != _said:
		_said = now
		_voice.speak("hotel_rooms/%s_%d" % [STATIONS[channel], now + 1])
