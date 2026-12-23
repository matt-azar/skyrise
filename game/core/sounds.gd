class_name Sounds
## Plays the recordings in art/sounds.

const FOLDER := "res://art/sounds/"
## Things in the building play here, so each room can add its own echo.
const ROOM_BUS := &"Room"

static var _echo: AudioEffectReverb


## Recordings whose names start with "loop_" repeat without a seam.
static func stream(id: String) -> AudioStream:
	var recording := load(FOLDER + id + ".ogg") as AudioStreamOggVorbis
	recording.loop = id.begins_with("loop_")
	return recording


## Plays a sound once, at a place in [param parent].
static func play(parent: Node3D, id: String, at := Vector3.ZERO, volume_db := 0.0, pitch := 1.0) -> void:
	set_up()
	var player := AudioStreamPlayer3D.new()
	player.stream = stream(id)
	player.bus = ROOM_BUS
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.unit_size = 4.0
	player.max_distance = 40.0
	player.position = at
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()


## Makes the room bus if this is the first sound.
static func set_up() -> void:
	if AudioServer.get_bus_index(ROOM_BUS) >= 0:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, ROOM_BUS)
	_echo = AudioEffectReverb.new()
	_echo.hipass = 0.2
	AudioServer.add_bus_effect(bus, _echo)
	set_echo(0.3, 0.05)


## [param size] and [param amount] both run from 0 to 1.
static func set_echo(size: float, amount: float) -> void:
	_echo.room_size = size
	_echo.damping = lerpf(0.8, 0.35, size)
	_echo.wet = amount
