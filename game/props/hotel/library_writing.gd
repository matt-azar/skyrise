class_name HotelWriting
extends Prop
## Something to write with: takes letters from the keyboard and puts them on a
## sheet that can be pulled out, carried, posted or left. The typewriter builds
## on this. In use, Tab takes the sheet.

var kind := "typed"
var lines := PackedStringArray()
var has_paper := false

var _station: PropStation
var _view: SubViewport


func capture() -> Variant:
	return {"lines": Array(lines), "paper": has_paper, "kind": kind}


func restore(state: Variant) -> void:
	kind = state.kind
	lines = PackedStringArray(state.lines as Array)
	has_paper = state.paper
	_change_sheet()


## Puts a letter on the paper. "\n" starts a line and "\b" goes back.
func type(letter: String) -> bool:
	if not has_paper:
		return false
	var fitted := HotelSheet.type(lines, letter, kind)
	if fitted:
		HotelSheet.redraw(_view, lines)
	_struck(letter, fitted)
	return fitted


func has_words() -> bool:
	return not "".join(lines).strip_edges().is_empty()


## Takes the sheet into the player's hands.
func take_sheet(player: Player) -> void:
	if not has_paper:
		return
	if _station.in_use():
		_station.leave()
	Hands.of(player).take(_held())
	sound("page", Vector3(0, 0.3, 0), -8.0, 1.2)
	has_paper = false
	lines = PackedStringArray()
	_change_sheet()


func _held() -> Held:
	return HotelSheet.make(kind, lines)


## Override to show the letter landing.
func _struck(_letter: String, _fitted: bool) -> void:
	pass


## Override to show the paper after it was put in, taken out or restored.
func _change_sheet() -> void:
	pass


func _make_view() -> void:
	if _view != null:
		_view.queue_free()
	_view = HotelSheet.picture(kind, lines)
	add_child(_view)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.physical_keycode:
		KEY_TAB:
			take_sheet(_station.player)
		KEY_ENTER, KEY_KP_ENTER:
			type("\n")
		KEY_BACKSPACE:
			type("\b")
		_:
			if key.unicode >= 32 and key.unicode < 127 and not key.is_echo():
				type(char(key.unicode))
