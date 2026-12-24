class_name LibStacksTube
extends Prop
## A speaking tube to the desk. Whoever is at the other end never says a word.
## They only stamp: once for yes, twice for no.

const ASKS: Array[String] = ["Is anybody there?", "Is there a slip for me?", "What should I read?", "Who is upstairs?"]

var _station: PropStation
var _talking := 0 ## Changes with each question, so an old answer stops.
var _suggested := 0


func _ready() -> void:
	_station = station("Speak into the tube", "[1] - [4]  Ask      [Esc]  Step away", Vector3(0.2, 0.36, 0.2), Vector3(0, 1.52, 0.08), Vector3(0.16, 1.58, 0.62), Vector3(0, 1.52, 0.05))
	_station.began.connect(func() -> void:
		sound("lib_stacks_tube", Vector3(0, 1.55, 0.1), -10.0)
		Captions.offer(self, ASKS))
	_station.finished.connect(func() -> void:
		_talking += 1
		Captions.hush(self))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < ASKS.size():
			ask(which))


func ask(which: int) -> void:
	_talking += 1
	var mine := _talking
	Captions.say(self, ASKS[which], 1.6)
	await _wait(1.7)
	match which:
		0:
			await _stamp(1, mine)
			_say("Yes.", mine)
		1:
			var lifts := get_tree().get_nodes_in_group(FloorManager.PERSIST).filter(func(node: Node) -> bool: return node is LibStacksLift)
			var waits := not lifts.is_empty() and not (lifts[0] as LibStacksLift).slips.is_empty()
			await _stamp(1 if waits else 2, mine)
			_say("Yes. It is on the lift." if waits else "No.", mine)
		2:
			await _suggest(mine)
		3:
			await _wait(1.8)
			if mine == _talking:
				sound("lib_stacks_breath", Vector3(0, 1.55, 0.1), -8.0)
				_say("A long breath. No stamp.", mine)


## A mark, stamped out: its letter, then each figure.
func _suggest(mine: int) -> void:
	var books := LibBooks.all().values().filter(func(book: Dictionary) -> bool: return String(book.case).begins_with("stacks_"))
	if books.is_empty():
		await _stamp(2, mine)
		return
	var book := books[(_suggested * 7 + 3) % books.size()] as Dictionary
	_suggested += 1
	var mark := String(book.mark)
	var letter := mark.unicode_at(0) - 64
	var told := PackedStringArray([_figure(letter)])
	await _stamp(letter, mine)
	for figure: String in mark.get_slice(" ", 1):
		await _wait(0.75)
		if figure == "0":
			if mine == _talking:
				sound("lib_stacks_breath", Vector3(0, 1.55, 0.1), -14.0, 1.4)
			told.append("a cough")
		else:
			await _stamp(figure.to_int(), mine)
			told.append(_figure(figure.to_int()))
	var line := ", ".join(told)
	_say("%s. That is %s." % [line[0].to_upper() + line.substr(1), mark], mine, 6.0)


static func _figure(number: int) -> String:
	return (["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"] as Array[String])[clampi(number, 0, 9)]


func _stamp(times: int, mine: int) -> void:
	for i: int in times:
		if mine != _talking:
			return
		sound("lib_stacks_stamp", Vector3(0, 1.55, 0.1), -10.0, randf_range(0.97, 1.03))
		await _wait(0.42)


func _say(text: String, mine: int, seconds := 3.0) -> void:
	if mine == _talking:
		Captions.say(self, text, seconds)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
