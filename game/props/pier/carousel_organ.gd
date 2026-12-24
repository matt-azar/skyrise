class_name PierCarouselOrgan
extends Prop
## The band organ. The carousel blows it while it turns, and it sags with the
## carousel. It can also play by itself. It looks toward +Z.

const GROUP := &"pier_carousel_organ"
## Recording, name on the caption, and seconds in one bar of three beats.
const TUNES: Array[Array] = [
	["waves", "Over the Waves   Juventino Rosas, 1888", 1.02],
	["ball", "After the Ball   Charles K. Harris, 1892", 1.1],
	["trapeze", "The Man on the Flying Trapeze   1867", 0.96],
	["daisy", "Daisy Bell   Harry Dacre, 1892", 1.02],
]

var tune := 0
var by_itself := false
var wind := 0.0 # What there is now, from 0 to 1.

var _fed := 0.0 # What the carousel gives.
var _speaker: AudioStreamPlayer3D
var _wheel: Node3D
var _valve: Interactable
var _figures: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _sticks: Array[Node3D] = []
var _book: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var parts := PierCarouselTurner.model("organ")
	PierCarouselTurner.dress(part(parts["case"], Vector3.ZERO))
	PierCarouselTurner.dress(part(parts["case_pictures"], Vector3.ZERO), true)
	for i: int in 2:
		var who: String = ["master", "lady"][i]
		var figure := pivot(Vector3([-0.24, 0.2][i], 1.25, 0.2))
		PierCarouselTurner.dress(part(parts[who], Vector3.ZERO, figure))
		var arm := pivot(Vector3([-0.062, 0.062][i], 0.37, 0.0), figure)
		PierCarouselTurner.dress(part(parts[who + "_arm"], Vector3.ZERO, arm))
		_figures.append(figure)
		_arms.append(arm)
	for at: Vector3 in [Vector3(-0.66, 1.36, 0.42), Vector3(0.45, 1.2, 0.36), Vector3(0.56, 1.2, 0.36)]:
		var stick := pivot(at)
		PierCarouselTurner.dress(part(parts["stick"], Vector3.ZERO, stick))
		_sticks.append(stick)
	# The wheel on the right works the bellows, and the punched book on the left holds the tune.
	_wheel = pivot(Vector3(0.93, 0.56, 0.42))
	var rim: Array[Vector3] = []
	for i: int in 21:
		rim.append(Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0) * 0.19)
	tube(rim, 0.016, "#7a2f28 r0.6", _wheel)
	for i: int in 5:
		tube([Vector3.ZERO, Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0) * 0.19], 0.009, "#a8874a r0.5 m0.6", _wheel)
	ball(0.035, Vector3.ZERO, "#a8874a r0.4 m0.7", _wheel)
	var grip := tube([Vector3(0.15, 0, 0), Vector3(0.15, 0, 0.09)], 0.016, "#5d4632 r0.8", _wheel)
	grip.visibility_range_end = 20.0
	_book = pivot(Vector3(-0.92, 0.42, 0.4))
	for i: int in 9: # A folded book of card
		var leaf := box(Vector3(0.3, 0.012, 0.13), Vector3(0, 0.012 + i * 0.013, 0.02), "#b59a66 r0.9" if i % 2 == 0 else "#d9c79c r0.9", _book)
		leaf.rotation.y = 0.02 * sin(i * 2.6)
	rounded(Vector3(0.36, 0.02, 0.18), 0.006, Vector3(0, -0.006, 0.015), "#a8874a r0.5 m0.55", _book)
	words("MUSIC", 0.035, Vector3(0, -0.05, 0.02), Color("7a2f28"), "sign", _book)
	handle("Change the tune", Vector3(0.42, 0.5, 0.3), Vector3(-0.92, 0.55, 0.42), _change)
	_valve = handle("Play the organ", Vector3(0.46, 0.5, 0.3), Vector3(0.93, 0.56, 0.46), _turn)
	_speaker = loop("loop_pier_carousel_waves", Vector3(0, 2.0, 0.2), -4.0, 38.0)
	_speaker.unit_size = 5.0
	set_process(false)


func capture() -> Variant:
	return tune


func restore(state: Variant) -> void:
	tune = clampi(int(state), 0, TUNES.size() - 1)


## Air from the carousel's shaft.
func blow(share: float) -> void:
	_fed = share
	if share > 0.0 and not is_processing():
		set_process(true)


func is_playing() -> bool:
	return _speaker.playing


func _change(_player: Player) -> void:
	tune = (tune + 1) % TUNES.size()
	sound("pier_carousel_book", _book.position, -2.0)
	var pull := create_tween()
	pull.tween_property(_book, ^"position:z", 0.48, 0.2)
	pull.tween_property(_book, ^"position:z", 0.4, 0.5)
	Captions.say(self, TUNES[tune][1], 3.5)
	if _speaker.playing:
		_speaker.stop() # The next one begins by itself while there is wind.


func _turn(_player: Player) -> void:
	by_itself = not by_itself
	_valve.prompt = "Stop the organ" if by_itself else "Play the organ"
	sound("pier_carousel_lever", _wheel.position, -8.0, 1.2)
	if by_itself:
		Captions.say(self, TUNES[tune][1], 3.5)
	set_process(true)


func _process(delta: float) -> void:
	wind = move_toward(wind, maxf(_fed, 1.0 if by_itself else 0.0), delta * 0.45)
	if wind < 0.04 and _fed <= 0.0 and not by_itself:
		wind = 0.0
		_speaker.stop()
		set_process(false)
		return
	if not _speaker.playing and wind > 0.12:
		_speaker.stream = Sounds.stream("loop_pier_carousel_" + str(TUNES[tune][0]))
		_speaker.play()
	# With little wind the pipes go flat, the reeds first.
	var strong := smoothstep(0.0, 0.85, wind)
	var shake := 0.012 * (1.0 - strong) * sin(Time.get_ticks_msec() * 0.011)
	_speaker.pitch_scale = lerpf(0.62, 1.0, strong) + shake
	_speaker.volume_db = lerpf(-34.0, -3.0, sqrt(clampf(wind, 0.0, 1.0)))
	_wheel.rotation.z -= delta * wind * 2.6
	_beat_time()


func _beat_time() -> void:
	var bar := float(TUNES[tune][2])
	var beats := _speaker.get_playback_position() / bar * 3.0 if _speaker.playing else 0.0
	var one := fposmod(beats, 3.0)
	var hit := func(at: float) -> float: # 1 on the beat, falling away after it, with a lift before.
		var since := fposmod(one - at, 3.0)
		return exp(-since * 5.0) + smoothstep(2.55, 3.0, since)
	var down: float = hit.call(0.0)
	var tap := maxf(hit.call(1.0), hit.call(2.0))
	_arms[0].rotation.x = -1.35 + 1.0 * maxf(down, tap * 0.55) * wind
	_arms[0].rotation.y = 0.35 * sin(beats * TAU / 3.0) * wind
	_figures[0].rotation.y = 0.3 * sin(beats * TAU / 12.0) * wind
	_arms[1].rotation.x = -1.0 + 0.62 * down * wind
	_figures[1].rotation.y = 0.35 + 0.18 * sin(beats * TAU / 6.0) * wind
	_figures[1].rotation.z = 0.03 * sin(beats * TAU / 3.0) * wind
	_sticks[0].rotation = Vector3(-0.35 - 0.0 * down, 0, -0.9 + 0.5 * down * wind)
	_sticks[0].position.z = 0.42 - 0.14 * down * wind
	_sticks[1].rotation.x = -0.1 - 0.75 * float(hit.call(1.0)) * wind
	_sticks[2].rotation.x = -0.1 - 0.75 * float(hit.call(2.0)) * wind
