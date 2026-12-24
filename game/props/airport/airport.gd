class_name Airport
extends Prop
## What Concourse D's props share: the flight the player is booked on, the calm
## voice overhead, and the sound of the place. One of these is on the floor.
##
## Props find it with `Airport.of(node)`. They tell each other things through `news`:
## "ticket" {}, "arrived" {}, "page" {"line"}, "board" {"text"} and "delay" {}.

signal news(what: StringName, about: Dictionary)

const GROUP := &"airport"
const TIMETABLE := "res://data/airport/flights.json"
const FIRST_CALL := 38.0
const CALLS := Vector2(75.0, 150.0) # Seconds between announcements.
const OVERHEAD := Vector3(0, 2.6, 0)

## Kept in the save.
var memory: Dictionary = {}
## From 0 to 1. The quiet room and ear plugs lower it.
var hush := 0.0
var plugged := false

var _pa: Voice
var _wait := FIRST_CALL
var _order: Array[String] = []
var _beds: Dictionary[String, AudioStreamPlayer] = {}
var _waiting: Array[String] = []

static var _flights: Dictionary = {}


static func of(from: Node) -> Airport:
	return from.get_tree().get_first_node_in_group(GROUP) as Airport if from.is_inside_tree() else null


static func flights() -> Dictionary:
	if _flights.is_empty():
		_flights = Building.read_json(TIMETABLE)
	return _flights


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	Sounds.set_up()
	_pa = Voice.add_to(self, Vector3.ZERO, -4.0)
	_pa.name = "Overhead"
	_pa.said.connect(func(_line: String) -> void:
		if not _waiting.is_empty():
			_speak(_waiting.pop_front()))
	for id: String in ["loop_airport_claim", "loop_airport_concourse", "loop_airport_music"]:
		var bed := AudioStreamPlayer.new()
		bed.stream = Sounds.stream(id)
		bed.bus = Sounds.ROOM_BUS
		bed.volume_linear = 0.0
		add_child(bed)
		_beds[id] = bed


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var here := at.y > -0.5 and at.y < 7.8
	var level := (0.3 if absf(at.x) < 1.2 and absf(at.z) < 1.2 else 1.0) * (1.0 - 0.94 * hush) * (0.25 if plugged else 1.0)
	var up := clampf((at.y - 1.0) / 2.5, 0.0, 1.0)
	_bed("loop_airport_claim", (1.0 - up) * 0.5 * level if here else 0.0, delta)
	_bed("loop_airport_concourse", up * 0.42 * level if here else 0.0, delta)
	_bed("loop_airport_music", lerpf(0.05, 0.10, up) * level if here else 0.0, delta)
	if not here or not automatic():
		return
	_wait -= delta
	if _wait <= 0.0 and not _pa.is_speaking() and player.station == null and hush < 0.5:
		_wait = randf_range(CALLS.x, CALLS.y)
		announce(_next_call())


func _bed(id: String, wanted: float, delta: float) -> void:
	var bed := _beds[id]
	bed.volume_linear = lerpf(bed.volume_linear, wanted, 1.0 - exp(-2.0 * delta))
	if bed.volume_linear > 0.002 and not bed.playing:
		bed.play(randf() * bed.stream.get_length())
	elif bed.volume_linear < 0.001 and bed.playing:
		bed.stop()


## Whether the announcements come by themselves. The tape machine decides.
func automatic() -> bool:
	return memory.get("automatic", true)


## A chime and then the calm voice, from the ceiling wherever the player is.
## Lines are in data/voices/airport.json. More than one play in a row.
func announce(line: String, then: Array[String] = []) -> void:
	_waiting = then.duplicate()
	_over_player()
	sound("airport_chime", _pa.position, -7.0)
	get_tree().create_timer(1.9, false).timeout.connect(func() -> void:
		if is_inside_tree():
			_speak(line))


func is_announcing() -> bool:
	return _pa.is_speaking()


func _speak(line: String) -> void:
	_over_player()
	_pa.speak("airport/" + line)


func _over_player() -> void:
	var player := AirportKit.player(self)
	if player != null:
		_pa.global_position = player.global_position + OVERHEAD


## Every announcement is heard once before any comes again.
func _next_call() -> String:
	if _order.is_empty():
		_order.assign(flights().calls)
		_order.shuffle()
	return _order.pop_back()


## The place on the player's boarding pass, or an empty dictionary.
func booking() -> Dictionary:
	return (flights().tickets as Array)[int(memory.ticket)] if memory.has("ticket") else {}


func book(ticket: int) -> void:
	memory["ticket"] = ticket
	news.emit(&"ticket", {})


func times_flown() -> int:
	return int(memory.get("flown", 0))


## The player has come out of the jet bridge.
func arrive(ticket: Dictionary) -> void:
	memory["flown"] = times_flown() + 1
	news.emit(&"arrived", {"to": ticket.get("to", "CONCOURSE D")})
	announce(ticket.get("welcome", "welcome_here"), ["bags_waiting"])
	fact("airport_flight")


func capture() -> Variant:
	return memory.duplicate(true)


func restore(state: Variant) -> void:
	if state is Dictionary:
		memory = (state as Dictionary).duplicate(true)
