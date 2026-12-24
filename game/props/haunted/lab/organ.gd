class_name HauntedBottleOrgan
extends HauntedProp
## Eight bottles filled to different heights. Blow across them, one note each.
## Play the tune on the card, and somebody joins in.

const COUNT := 8
const TOP := 0.92
const NOTES: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12] # Half steps above middle C.
const TUNE: Array[int] = [2, 1, 0, 1, 2, 2, 2]
const ANSWER: Array[int] = [1, 1, 1, 2, 4, 4]

var _bottles: Array[Node3D] = []
var _played: Array[int] = []
var _station: PropStation
var _answering := false


func _ready() -> void:
	for i: int in COUNT:
		var bottle := pivot(Vector3((i - 3.5) * 0.115, TOP, 0.02))
		var glass: String = ["#4a7a5a r0.05 a0.35", "#7a6a3a r0.05 a0.35", "#5a7a8a r0.05 a0.35"][i % 3]
		lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.038, 0.17), Vector2(0.032, 0.2), Vector2(0.015, 0.225), Vector2(0.0135, 0.285), Vector2(0.017, 0.29)], Vector3.ZERO, glass, bottle)
		var deep := 0.03 + 0.019 * i
		lathe([Vector2(0, 0.004), Vector2(0.034, 0.004), Vector2(0.0355, 0.01), Vector2(0.0355, deep), Vector2(0, deep)], Vector3.ZERO, "#7a1c2c r0.06 a0.85", bottle)
		words(str(i + 1), 0.04, Vector3(0, 0.1, 0.0395), Color("f0e4c4"), "serif_bold", bottle)
		_bottles.append(bottle)
	_station = station("Play the bottles", "[1] to [8]  Blow a bottle", Vector3(1.0, 0.45, 0.3), Vector3(0, TOP + 0.15, 0), Vector3(0, TOP + 0.5, 0.75), Vector3(0, TOP + 0.13, 0))
	_station.name = "Organ"
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < COUNT:
			blow(which))


func blow(which: int, by_you := true) -> void:
	sound("haunted_lab_blow", _bottles[which].position + Vector3(0, 0.3, 0.0 if by_you else -0.3), -5.0 if by_you else -11.0, pow(2.0, NOTES[which] / 12.0) * (1.0 if by_you else 0.5))
	var hop := create_tween()
	hop.tween_property(_bottles[which], ^"position:y", TOP + 0.012, 0.06)
	hop.tween_property(_bottles[which], ^"position:y", TOP, 0.25)
	if not by_you:
		return
	_played.append(which)
	_played = _played.slice(-TUNE.size())
	if _played == TUNE and not _answering:
		_played.clear()
		_join_in()


func _join_in() -> void:
	_answering = true
	await get_tree().create_timer(1.1).timeout
	for note: int in ANSWER:
		blow(note, false)
		await get_tree().create_timer(0.42).timeout
	Captions.say(self, "Somebody across the cellar knows the second line.")
	fact("haunted_lab_organ")
	_answering = false
