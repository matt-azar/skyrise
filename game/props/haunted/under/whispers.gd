class_name HauntedWhispers
extends Prop
## Whispering in the catacombs that lasts as long as you walk, and stops just
## after you do.

const PLACE := "catacombs"

var loudness := 0.0

var _voices: AudioStreamPlayer
var _still := 0.0


func _ready() -> void:
	_voices = AudioStreamPlayer.new()
	_voices.stream = Sounds.stream("loop_haunted_under_whispers")
	Sounds.set_up()
	_voices.bus = Sounds.ROOM_BUS
	_voices.volume_db = -60.0
	add_child(_voices)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 24.0:
		_voices.stop()
		return
	var wanted := 0.0
	if house.player_place() == PLACE and not house.is_at_peace():
		var speed := Vector2(house.player().velocity.x, house.player().velocity.z).length()
		_still = 0.0 if speed > 0.4 else _still + delta
		wanted = 1.0 if _still < 0.35 else 0.0
	loudness = move_toward(loudness, wanted, delta * (0.35 if wanted > 0.0 else 3.5))
	_voices.volume_db = linear_to_db(maxf(loudness * 0.32, 0.001))
	if loudness > 0.0 and not _voices.playing:
		_voices.play(randf() * 15.0)
	elif loudness <= 0.0 and _voices.playing:
		_voices.stop()
