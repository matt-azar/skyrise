class_name WhiteRoomCapsuleSong
extends Node3D
## The capsule's one tune, "Daisy Bell" by Harry Dacre (1892), played by a small
## band in four parts. The parts go home one by one as the battery runs down, and
## the singer goes last.

signal finished

const PARTS: Array[String] = ["voice", "tick", "second", "band"]
const NEEDS: Array[float] = [0.0, 0.18, 0.34, 0.5] # Battery each part wants.
const LEVELS: Array[float] = [-4.0, -10.0, -10.0, -9.0]

var playing := false

var _players: Array[AudioStreamPlayer3D] = []
var _loud: Array[float] = [1.0, 1.0, 1.0, 1.0]


func start(battery: float) -> void:
	if _players.is_empty():
		Sounds.set_up()
		for part: String in PARTS:
			var player := AudioStreamPlayer3D.new()
			player.stream = Sounds.stream("white_room_capsule_song_" + part)
			player.bus = Sounds.ROOM_BUS
			player.unit_size = 2.5
			player.max_distance = 16.0
			add_child(player)
			_players.append(player)
		_players[0].finished.connect(stop)
	playing = true
	for i: int in PARTS.size():
		_loud[i] = 1.0 if battery >= NEEDS[i] else 0.0
		_players[i].play()
	follow(battery, 0.0)


func stop() -> void:
	if not playing:
		return
	playing = false
	for player: AudioStreamPlayer3D in _players:
		player.stop()
	finished.emit()


## Which parts are still here, for tests.
func band() -> int:
	return _loud.filter(func(loud: float) -> bool: return loud > 0.5).size() if playing else 0


func follow(battery: float, delta: float) -> void:
	for i: int in _players.size():
		_loud[i] = move_toward(_loud[i], 1.0 if battery >= NEEDS[i] else 0.0, delta * 0.7)
		_players[i].volume_db = LEVELS[i] + linear_to_db(maxf(_loud[i], 0.0001))
