class_name FeatureSound
## The voice of a sound film. Godot plays a video's sound flat, so this moves it:
## it comes from the screen, fades with distance, and is dull through the wall of
## the booth. The room adds its echo.

const BUS := &"Film"
const NEAR := 9.0 # Meters from the screen at full volume.
const CLEAR := 20000.0

static var _dull: AudioEffectLowPassFilter
static var _side: AudioEffectPanner


static func set_up() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	Sounds.set_up() # Sound can only be sent on to a bus made earlier.
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_send(bus, Sounds.ROOM_BUS)
	_dull = AudioEffectLowPassFilter.new()
	_dull.cutoff_hz = CLEAR
	_dull.resonance = 0.3
	_side = AudioEffectPanner.new()
	AudioServer.add_bus_effect(bus, _dull)
	AudioServer.add_bus_effect(bus, _side)


## Call each frame while a sound film runs. `amount` is how quickly to follow.
static func follow(theater: Theater, amount: float) -> void:
	var ear := theater.get_viewport().get_camera_3d()
	if ear == null:
		return
	var screen := theater.to_global(Vector3(0, Theater.MIDDLE, 0))
	var to_screen := ear.to_local(screen)
	var away := maxf(to_screen.length(), 0.1)
	var here := theater.to_local(ear.global_position)
	var volume := linear_to_db(NEAR / maxf(away, NEAR))
	var cutoff := CLEAR
	if absf(here.x) > 6.1 or here.z > 29.4: # Other rooms.
		volume -= 20.0
		cutoff = 500.0
	elif here.z > 22.7: # The booth, through the glass.
		volume -= 8.0
		cutoff = 2200.0
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(bus, lerpf(AudioServer.get_bus_volume_db(bus), volume, amount))
	_dull.cutoff_hz = lerpf(_dull.cutoff_hz, cutoff, amount)
	_side.pan = lerpf(_side.pan, clampf(to_screen.x / away, -1.0, 1.0) * 0.55, amount)
