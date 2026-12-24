class_name LullFrontRadio
extends Prop
## Dolly's radio, behind the hat check. It has dance music on one station and the time on the
## other, and the time is always the same. The origin is under its middle, and it faces +Z.

const DIAL := Vector3(0.0, 0.13, 0.062)

var station_on := 0 # Off, the music, or the time.

var _music: AudioStreamPlayer3D
var _glow: MeshInstance3D
var _needle: Node3D
var _voice: Voice
var _handle: Interactable
var _line := 0


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.15, 0.13), Vector2(0.13, 0.18), Vector2(0.09, 0.205), Vector2(-0.09, 0.205), Vector2(-0.13, 0.18), Vector2(-0.15, 0.13)]), 0.11, Blocks.material(LullFront.DARK_WOOD)), Vector3(0, 0.008, 0), still)
	box(Vector3(0.31, 0.012, 0.125), Vector3(0, 0.006, 0), LullFront.BLACK, still)
	for i: int in 7:
		box(Vector3(0.006, 0.065, 0.004), Vector3(-0.06 + i * 0.02, 0.055, 0.0565), LullFront.COPPER, still)
	box(Vector3(0.14, 0.075, 0.002), Vector3(0, 0.055, 0.0555), "#241d18 r1", still)
	for side: float in [-1.0, 1.0]:
		cylinder(0.014, 0.016, Vector3(side * 0.105, 0.05, 0.062), LullFront.IVORY, still).rotation.x = PI / 2.0
	cylinder(0.036, 0.006, DIAL - Vector3(0, 0, 0.005), LullFront.COPPER, still).rotation.x = PI / 2.0
	LullFront.merge(still)
	_glow = cylinder(0.031, 0.007, DIAL - Vector3(0, 0, 0.0045), "#ffce86 g0.9")
	_glow.rotation.x = PI / 2.0
	_needle = pivot(DIAL)
	box(Vector3(0.002, 0.026, 0.002), Vector3(0, 0.012, 0), LullFront.BLACK, _needle)
	_music = loop("bowling_music_rhapsody", Vector3(0, 0.08, 0), -15.0, 11.0)
	_voice = Voice.add_to(self, Vector3(0, 0.08, 0.05), -8.0)
	_voice.earshot = 5.0
	_voice.said.connect(func(_id: String) -> void:
		if station_on == 2:
			await get_tree().create_timer(6.0, false).timeout
			_tell())
	_handle = handle("", Vector3(0.32, 0.24, 0.16), Vector3(0, 0.11, 0), func(_player: Player) -> void:
		sound("click", DIAL, -10.0, 1.1)
		_show((station_on + 1) % 3))
	_show(0)


func _show(now: int) -> void:
	station_on = now
	_glow.visible = now > 0
	_needle.rotation.z = [0.9, 0.35, -0.7][now]
	_handle.prompt = ["Turn on the radio", "Change the station", "Turn off the radio"][now]
	_music.playing = now == 1
	if now == 2:
		_tell()
	elif _voice.is_speaking():
		_voice.quiet()


func _tell() -> void:
	if is_inside_tree() and station_on == 2 and not _voice.is_speaking():
		_line += 1
		_voice.speak("jazz_front/radio_%d" % (_line % 3 + 1))


func capture() -> int:
	return station_on


func restore(state: Variant) -> void:
	_show(clampi(int(state), 0, 2))
