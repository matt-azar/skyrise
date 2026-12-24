class_name HotelBandInstrument
extends Prop
## An instrument put down in the middle of a song. Each one plays the next few
## notes of it, so trying them in turn carries the tune along.

const TUNE: Array[Vector2] = [ # MIDI note and beats: "The Long Way Down".
	Vector2(74, 2), Vector2(71, 1), Vector2(67, 3), Vector2(72, 2), Vector2(76, 1), Vector2(74, 3),
	Vector2(74, 2), Vector2(79, 1), Vector2(78, 1), Vector2(76, 1), Vector2(71, 1), Vector2(72, 2), Vector2(69, 1), Vector2(66, 3),
	Vector2(74, 2), Vector2(71, 1), Vector2(75, 2), Vector2(78, 1), Vector2(79, 2), Vector2(76, 1), Vector2(75, 3),
	Vector2(74, 2), Vector2(71, 1), Vector2(69, 1), Vector2(74, 1), Vector2(66, 1), Vector2(67, 3),
]
const BEAT := 0.5

static var _next := 0

@export_enum("trumpet", "clarinet", "violin", "bass", "drum", "cymbal") var sort := "trumpet"

var grip_at := Vector3(0, 0.6, 0)

var _busy := false


func _ready() -> void:
	var grip := Vector3(0.4, 0.8, 0.4)
	match sort:
		"bass":
			grip = Vector3(0.7, 1.5, 0.5)
			grip_at.y = 0.9
		"drum":
			grip = Vector3(0.42, 0.25, 0.42)
			grip_at.y = 0.62
		"cymbal":
			grip = Vector3(0.46, 0.2, 0.46)
			grip_at = Vector3(0.52, 1.08, -0.05)
	handle("Hit the cymbal" if sort == "cymbal" else "Play the " + sort, grip, grip_at, func(_player: Player) -> void: play())


func play() -> void:
	if _busy:
		return
	fact("hotel_band")
	if sort in ["drum", "cymbal"]:
		sound("hotel_" + sort, grip_at, -4.0, randf_range(0.97, 1.03))
		return
	_busy = true
	var low := sort == "bass"
	var beats := 0.0
	while beats < 6.0:
		var note := TUNE[_next]
		_next = (_next + 1) % TUNE.size()
		beats += note.y
		sound("hotel_note_" + sort, grip_at, -5.0, 2.0 ** ((note.x - 69.0 - (12.0 if low else 0.0)) / 12.0))
		await get_tree().create_timer(note.y * BEAT, false).timeout
		if _next == 0:
			break
	_busy = false
