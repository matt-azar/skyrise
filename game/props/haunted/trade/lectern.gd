class_name HauntedLectern
extends Prop
## Reading the eulogy: four parts, and a choice of three lines for each. No
## choice is wrong. The reader stands at -Z and looks over the pews.

var part_read := 0
var _station: PropStation
var _busy := false


func _ready() -> void:
	for i: int in 2: # Lines of writing on the open pages.
		for line: int in 7:
			var mark := box(Vector3(0.14, 0.001, 0.003), Vector3(-0.1 + i * 0.2, 1.157 + 0.0095 * (3 - line) * -1.0, -0.02 - 0.03 * (3 - line)), "#3a3032 r0.9")
			mark.rotation.x = deg_to_rad(-18.0)
	_station = station("Read the eulogy", "[1] [2] [3]  Choose a line", Vector3(0.56, 0.3, 0.5), Vector3(0, 1.16, 0), Vector3(0, 1.7, -0.5), Vector3(0, 1.3, 1.1))
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: Captions.hush(self), CONNECT_DEFERRED)
	_station.pressed.connect(func(event: InputEvent) -> void: choose(Captions.picked(event)))


func _begin() -> void:
	part_read = 0
	_busy = false
	_offer()


func _offer() -> void:
	var piece: Dictionary = HauntedService.data().eulogy[part_read]
	_station.say_hint("%s:      [1] [2] [3]" % piece.ask)
	Captions.offer(self, (piece.lines as Array).map(func(line: Array) -> String: return line[0]))


func choose(index: int) -> void:
	var pieces: Array = HauntedService.data().eulogy
	if index < 0 or index > 2 or _busy or part_read >= pieces.size():
		return
	_busy = true
	var text: String = pieces[part_read].lines[index][1]
	Captions.offer(self, [])
	var seconds := 1.8 + text.length() * 0.045
	Captions.say(self, text, seconds)
	sound("page", Vector3(0, 1.1, 0), -14.0)
	part_read += 1
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"eulogy", {"part": part_read})
	if not is_inside_tree():
		return
	await get_tree().create_timer(seconds).timeout
	_busy = false
	if part_read < pieces.size():
		if _station.in_use():
			_offer()
		return
	HauntedService.finish(self, "eulogy")
	if _station.in_use():
		_station.leave()
