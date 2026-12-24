class_name MuseumPhonograph
extends Prop
## A wax cylinder player with a rack of field recordings.

const CYLINDERS: Array[Array] = [
	["museum_off_rec_surf", "Surf at night", "Montauk, 1909"],
	["museum_off_rec_ice", "Wind on lake ice", "Lake George, 1912"],
	["museum_off_rec_bird", "Lyrebird", "Victoria, 1926"],
	["museum_off_rec_crowd", "Opening night", "This museum, 1931"],
]
const AFTER: Array[String] = [
	"Surf at night. Montauk, 1909.", "Wind on lake ice. The high notes are the ice cracking.",
	"A lyrebird. It copies what it hears: an axe, a shutter, an elevator bell.",
	"Opening night, June 19, 1931. The guests before the speeches.",
]

var playing := -1

var _speaker: AudioStreamPlayer3D
const HORN: Array[Vector2] = [Vector2(0.018, 0), Vector2(0.03, 0.1), Vector2(0.055, 0.2), Vector2(0.1, 0.3), Vector2(0.175, 0.38), Vector2(0.24, 0.42),
		Vector2(0.236, 0.425), Vector2(0.17, 0.39), Vector2(0.095, 0.31), Vector2(0.05, 0.21), Vector2(0.02, 0.1)]

var _mandrel: Node3D
var _arm: Node3D
var _tubes: Array[Node3D] = []
var _stop: Interactable


func _ready() -> void:
	var top := 0.79
	_mandrel = pivot(Vector3(0.14, top + 0.2, 0.04))
	cylinder(0.024, 0.22, Vector3.ZERO, "museum_brass", _mandrel).rotation.z = PI / 2.0
	_arm = pivot(Vector3(0.05, top + 0.2, 0.0))
	rounded(Vector3(0.05, 0.05, 0.05), 0.01, Vector3(0, 0.06, 0), "museum_brass", _arm)
	# The horn rides along with the needle, on a bent neck.
	var horn := part(Shapes.lathe(PackedVector2Array(HORN), Blocks.material("#1f2b26 r0.3 m0.3"), 40), Vector3(-0.06, 0.2, 0.0), _arm)
	horn.rotation_degrees = Vector3(40, 0, 42)
	var foot := Vector3(0, 0.07, 0)
	var neck: Array[Vector3] = []
	for i: int in 9:
		neck.append(foot.bezier_interpolate(foot + Vector3(0, 0.09, 0), horn.position - horn.basis.y * 0.07, horn.position + horn.basis.y * 0.01, i / 8.0))
	tube(neck, 0.015, "museum_brass", _arm)
	for i: int in CYLINDERS.size():
		var case := pivot(Vector3(-0.5 + i * 0.105, top, 0.14))
		cylinder(0.04, 0.115, Vector3(0, 0.0575, 0), "#5d4530 r0.8", case)
		cylinder(0.041, 0.02, Vector3(0, 0.106, 0), "#2a2622 r0.6", case)
		box(Vector3(0.05, 0.05, 0.002), Vector3(0, 0.05, 0.04), "#e9e0c8 r0.8", case)
		words(String(CYLINDERS[i][1]).replace(" ", "\n"), 0.0085, Vector3(0, 0.05, 0.0418), Color("2a2622"), "typed", case)
		handle("Play \"%s\"" % CYLINDERS[i][1], Vector3(0.09, 0.13, 0.1), Vector3(0, 0.06, 0),
				func(_player: Player) -> void: play_cylinder(i), case)
		_tubes.append(case)
	_stop = handle("Lift the needle", Vector3(0.36, 0.22, 0.26), Vector3(0.12, top + 0.18, 0.02),
			func(_player: Player) -> void: quiet())
	_stop.enabled = false
	Sounds.set_up()
	_speaker = AudioStreamPlayer3D.new()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 3.5
	_speaker.max_distance = 22.0
	_speaker.volume_db = -3.0
	_speaker.position = Vector3(-0.1, top + 0.62, 0.1)
	_speaker.finished.connect(_ended)
	add_child(_speaker)
	set_process(false)


func _process(delta: float) -> void:
	_mandrel.rotation.x -= delta * TAU * 2.6
	var part_way := _speaker.get_playback_position() / maxf(_speaker.stream.get_length(), 0.1)
	_arm.position.x = 0.05 + 0.17 * part_way


func play_cylinder(index: int) -> void:
	quiet()
	playing = index
	var wax := cylinder(0.028, 0.1, Vector3.ZERO, "#2f2119 r0.35", _mandrel)
	wax.name = "Wax"
	wax.rotation.z = PI / 2.0
	_tubes[index].hide()
	_speaker.stream = Sounds.stream(CYLINDERS[index][0])
	_speaker.play()
	_stop.enabled = true
	set_process(true)
	sound("click", _mandrel.position, -8.0)
	Captions.say(self, "%s. %s." % [CYLINDERS[index][1], CYLINDERS[index][2]], 4.0)
	fact("museum/cylinder_%d" % (index + 1))


func quiet() -> void:
	_speaker.stop()
	_ended(false)


func _ended(spoken := true) -> void:
	if playing < 0:
		return
	if spoken:
		Captions.say(self, AFTER[playing])
	_tubes[playing].show()
	playing = -1
	_stop.enabled = false
	set_process(false)
	_arm.position.x = 0.05
	var wax := _mandrel.get_node_or_null(^"Wax")
	if wax != null:
		wax.name = "Old"
		wax.queue_free()
