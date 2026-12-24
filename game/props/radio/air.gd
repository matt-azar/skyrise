class_name RadioAir
extends Prop
## What Halflight 108.3 is broadcasting. Decks, carts, microphones and phone
## lines play through a channel here, and every monitor speaker on the floor
## carries whatever the mixing desk lets through.
##
## Each channel has one speaker, which moves to the monitor nearest the player.
## A channel that is not on the air is heard only softly, where it is played.

enum Channel {MIC, PHONE, DECK_A, DECK_B, CART}

## Something new reached the listeners. `kind` is record, cart, voice, call,
## bulletin, tape or drama.
signal aired(kind: StringName, id: String)
signal carrier_changed(on: bool)
signal desk_changed

const GROUP := &"radio_air"
const MONITORS := &"radio_monitor"
const NAMES: Array[String] = ["MIC", "PHONE", "DECK A", "DECK B", "CART"]
const AIR_BUS := &"Air"
const CUE_DB := -17.0
const SILENT_DB := -70.0
const AUDIBLE := 0.05
## Seconds of nothing before the station fills the silence by itself.
const PATIENCE := 50.0
const FILLERS := 5

var faders: Array[float] = [0.75, 0.75, 0.75, 0.75, 0.75]
var switches: Array[bool] = [false, false, true, false, true]
var master := 0.8
var carrier := true
var dead_air := 0.0

var _speakers: Array[AudioStreamPlayer3D] = []
var _voices: Array[Voice] = []
var _items: Array[Dictionary] = []
var _origins: Array[Vector3] = []
var _filled := 0


## The station on this floor, or null.
static func on(from: Node) -> RadioAir:
	return from.get_tree().get_first_node_in_group(GROUP) as RadioAir


## The station's data file data/radio/<id>.json.
static func data(id: String) -> Dictionary:
	return Building.read_json("res://data/radio/%s.json" % id)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_set_up_buses()
	for channel: int in Channel.size():
		var speaker := AudioStreamPlayer3D.new()
		speaker.name = "Channel%d" % channel
		speaker.bus = bus_of(channel)
		_place_speaker(speaker)
		add_child(speaker)
		_speakers.append(speaker)
		var voice := Voice.add_to(self)
		voice.name = "Voice%d" % channel
		_place_speaker(voice)
		_voices.append(voice)
		_items.append({})
		_origins.append(global_position + Vector3.UP * 1.2)


static func bus_of(channel: int) -> StringName:
	return StringName("Air%d" % channel)


## Plays a recording on a channel, instead of whatever was there.
func play(channel: Channel, stream: AudioStream, kind: StringName, id: String, from: Vector3,
		pitch := 1.0, start := 0.0) -> AudioStreamPlayer3D:
	var speaker := _speakers[channel]
	speaker.stream = stream
	speaker.pitch_scale = maxf(pitch, 0.01)
	speaker.play(start)
	_note(channel, kind, id, from)
	return speaker


## Speaks a line from data/voices on a channel, with its subtitle.
func say(channel: Channel, line: String, kind: StringName, from: Vector3) -> Voice:
	var voice := _voices[channel]
	_origins[channel] = from
	_items[channel] = {"kind": kind, "id": line, "told": false}
	voice.global_position = _heard_from(channel)
	voice.speak(line)
	voice.bus = bus_of(channel) # Speaking always picks the room's own bus.
	return voice


func stop(channel: Channel) -> void:
	_speakers[channel].stop()
	if _voices[channel].is_speaking():
		_voices[channel].quiet()


func speaker(channel: Channel) -> AudioStreamPlayer3D:
	return _speakers[channel]


func voice(channel: Channel) -> Voice:
	return _voices[channel]


func is_busy(channel: Channel) -> bool:
	return _speakers[channel].playing or _voices[channel].is_speaking()


## True if the desk lets this channel out to the listeners.
func is_open(channel: Channel) -> bool:
	return carrier and switches[channel] and faders[channel] * master > AUDIBLE


func set_fader(channel: Channel, amount: float) -> void:
	faders[channel] = clampf(amount, 0.0, 1.0)
	desk_changed.emit()


func set_switch(channel: Channel, now: bool) -> void:
	switches[channel] = now
	desk_changed.emit()


func set_master(amount: float) -> void:
	master = clampf(amount, 0.0, 1.0)
	desk_changed.emit()


func set_carrier(now: bool) -> void:
	if carrier == now:
		return
	carrier = now
	carrier_changed.emit(now)
	desk_changed.emit()


## How loud a channel is right now, from 0 to 1, for meters.
func level(channel: Channel) -> float:
	return _peak(bus_of(channel)) if is_open(channel) else 0.0


func program_level() -> float:
	return _peak(AIR_BUS) if carrier else 0.0


func capture() -> Variant:
	return {"faders": faders, "switches": switches, "master": master, "carrier": carrier, "filled": _filled}


func restore(state: Variant) -> void:
	for channel: int in Channel.size():
		faders[channel] = float(state.faders[channel])
		switches[channel] = bool(state.switches[channel])
	master = float(state.master)
	carrier = bool(state.carrier)
	_filled = int(state.get("filled", 0))
	carrier_changed.emit(carrier)
	desk_changed.emit()


func _process(delta: float) -> void:
	var heard := false
	for channel: int in Channel.size():
		var open := is_open(channel)
		var busy := is_busy(channel)
		var goal := linear_to_db(maxf(faders[channel] * master, 0.0001)) * 1.4 + 4.0 if open else CUE_DB
		for speaker: AudioStreamPlayer3D in [_speakers[channel], _voices[channel]]:
			speaker.volume_db = maxf(lerpf(speaker.volume_db, goal, 1.0 - exp(-12.0 * delta)), SILENT_DB)
			speaker.global_position = speaker.global_position.lerp(_heard_from(channel), 1.0 - exp(-8.0 * delta))
		if not busy:
			_items[channel] = {}
		elif open:
			heard = true
			if not _items[channel].is_empty() and not _items[channel].told:
				_items[channel].told = true
				aired.emit(_items[channel].kind, _items[channel].id)
	# Instruments in the live room use the open microphone without a channel.
	heard = heard or (is_open(Channel.MIC) and level(Channel.MIC) > 0.02)
	dead_air = 0.0 if heard or not carrier else dead_air + delta
	if dead_air > PATIENCE:
		_fill()


## Nobody is there to fill the silence, and somebody does.
func _fill() -> void:
	dead_air = 0.0
	if is_busy(Channel.MIC):
		return
	_filled += 1
	set_switch(Channel.MIC, true)
	faders[Channel.MIC] = maxf(faders[Channel.MIC], 0.6)
	var voice := say(Channel.MIC, "radio_host/filler_%d" % ((_filled - 1) % FILLERS + 1), &"voice", global_position)
	await voice.said
	if is_inside_tree():
		set_switch(Channel.MIC, false)


func _note(channel: Channel, kind: StringName, id: String, from: Vector3) -> void:
	_items[channel] = {"kind": kind, "id": id, "told": false}
	_origins[channel] = from
	_speakers[channel].global_position = _heard_from(channel)


## The nearest monitor for what is on the air, or the place it is played.
func _heard_from(channel: Channel) -> Vector3:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or not is_open(channel):
		return _origins[channel]
	var best := _origins[channel]
	var nearest := INF
	for monitor: Node in get_tree().get_nodes_in_group(MONITORS):
		var at := (monitor as Node3D).global_position
		var away := at.distance_to(player.global_position)
		if away < nearest:
			nearest = away
			best = at
	return best


func _place_speaker(speaker: AudioStreamPlayer3D) -> void:
	speaker.unit_size = 5.0
	speaker.max_distance = 26.0
	speaker.volume_db = CUE_DB
	if speaker is Voice:
		(speaker as Voice).earshot = 14.0


func _peak(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(index, 0)) * 2.0, 0.0, 1.0)


## One bus for the whole program and one for each channel, so meters can read them.
func _set_up_buses() -> void:
	Sounds.set_up()
	_add_bus(AIR_BUS, Sounds.ROOM_BUS)
	for channel: int in Channel.size():
		_add_bus(bus_of(channel), AIR_BUS)


func _add_bus(id: StringName, into: StringName) -> void:
	if AudioServer.get_bus_index(id) >= 0:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, id)
	AudioServer.set_bus_send(bus, into)
