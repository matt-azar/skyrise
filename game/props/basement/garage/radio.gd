class_name GarageRadio
extends Node3D
## The radio in a dashboard. The stations are invented, and so is some of the music.

signal changed

## What it plays, and what is said when it is found.
const STATIONS: Array[Array] = [
	["loop_garage_groove", "WQVR 770. The Late Lane."],
	["loop_garage_ballad", "WHLO 1010. Songs for the drive home."],
	["loop_muzak", "WSKY 1130. Easy, from the 40th floor."],
	["loop_garage_talk", "1240. Somebody reading out license plates."],
	["loop_hotel_radio_numbers", "1590. No name given."],
]

var on := false
var station := 0
## The dial. A car of another time has its own.
var stations: Array[Array] = STATIONS

var _speaker: AudioStreamPlayer3D
var _needle: MeshInstance3D


func _ready() -> void:
	Sounds.set_up()
	_speaker = AudioStreamPlayer3D.new()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 2.2
	_speaker.max_distance = 26.0
	_speaker.volume_db = -3.0
	add_child(_speaker)
	_needle = MeshInstance3D.new()
	_needle.mesh = Blocks.box_mesh(Vector3(0.0018, 0.022, 0.001), "#ff5a2c r0.4 g2")
	_needle.visibility_range_end = 5.0
	add_child(_needle)
	_show()


func toggle() -> void:
	switch(not on)


func switch(now: bool) -> void:
	on = now
	_show()
	changed.emit()


func tune() -> void:
	station = (station + 1) % stations.size()
	if not on:
		on = true
	Sounds.play(self, "garage_click", Vector3.ZERO, -16.0, 1.4)
	_show()
	changed.emit()


func _show() -> void:
	if _speaker == null:
		return
	_needle.position = Vector3(0.062 - 0.031 * station, 0.004, -0.006)
	if not on:
		_speaker.stop()
		return
	_speaker.stream = Sounds.stream(stations[station][0])
	_speaker.play(fmod(Time.get_ticks_msec() / 1000.0, _speaker.stream.get_length())) # It was on all along.
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) < 3.0:
		Captions.say(self, stations[station][1])
