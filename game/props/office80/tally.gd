class_name Office80Tally
extends RefCounted
## The sums inside the printing calculator. `press` returns what it prints.

const MOST := 1e12
const SIGNS: Dictionary[String, String] = {"plus": "+", "minus": "-", "times": "×", "over": "÷"}
const RULE := "-----------"

var entry := ""
var value := 0.0
var grand := 0.0
var waiting := "" # The sign that waits for its second number.
var stuck := false
var _again := 0.0 # The last number entered.
var _done := true # The last key gave an answer, so a new number starts over.


func press(id: String) -> PackedStringArray:
	if stuck and id != "clear":
		return []
	if id.begins_with("n"):
		_digit(id.substr(1))
		return []
	match id:
		"point":
			if "." not in entry:
				entry = (entry if not entry.is_empty() else "0") + "."
		"back":
			entry = entry.left(-1)
		"clear":
			if not entry.is_empty() and not stuck:
				entry = ""
				return []
			var was_clear := value == 0.0 and waiting.is_empty() and _done and not stuck
			value = 0.0
			waiting = ""
			stuck = false
			entry = ""
			_done = true
			if was_clear: # Twice clears the grand total too.
				grand = 0.0
			return [line(0.0, "C")]
		"plus", "minus", "times", "over":
			return _sign(id)
		"percent":
			return _percent()
		"equals":
			return _equals()
		"total":
			var out := PackedStringArray([RULE, line(grand, "T")])
			value = grand
			entry = ""
			waiting = ""
			_done = true
			grand = 0.0
			return out
	return []


## What the window shows.
func shown() -> String:
	if stuck:
		return "E"
	return entry if not entry.is_empty() else plain(value)


func _digit(digits: String) -> void:
	if entry.replace(".", "").length() + digits.length() > 10:
		return
	entry += digits
	while entry.length() > 1 and entry[0] == "0" and entry[1] != ".":
		entry = entry.substr(1)


func _sign(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not entry.is_empty():
		out = _take_entry()
	elif not waiting.is_empty() and value != 0.0 and id == "plus" and waiting == "plus":
		# Pressing plus again adds the same number again, as adding machines do.
		out = [line(_again, "+")]
		value += _again
		_check()
	elif _done and waiting.is_empty():
		out = [line(value, " ")]
	waiting = id
	_done = false
	return out if not stuck else _error()


func _take_entry() -> PackedStringArray:
	var number := entry.to_float()
	entry = ""
	_again = number
	if waiting.is_empty():
		value = number
		return [line(number, " ")]
	var printed := line(number, SIGNS[waiting])
	match waiting:
		"plus": value += number
		"minus": value -= number
		"times": value *= number
		"over":
			if number == 0.0:
				stuck = true
			else:
				value /= number
	waiting = ""
	_check()
	return [printed]


func _percent() -> PackedStringArray:
	if entry.is_empty():
		return []
	var number := entry.to_float() / 100.0
	if waiting in ["plus", "minus"]:
		number *= value
	var out := PackedStringArray([line(entry.to_float(), "%")])
	entry = plain(number)
	out.append_array(_equals())
	return out


func _equals() -> PackedStringArray:
	var out := PackedStringArray()
	if not entry.is_empty():
		out = _take_entry()
	elif _done:
		return []
	if stuck:
		out.append_array(_error())
		return out
	waiting = ""
	_done = true
	grand += value
	out.append(RULE)
	out.append(line(value, "*"))
	return out


func _check() -> void:
	value = snappedf(value, 0.00001)
	if absf(value) >= MOST:
		stuck = true


func _error() -> PackedStringArray:
	value = 0.0
	waiting = ""
	return ["E R R O R"]


static func plain(number: float) -> String:
	if is_equal_approx(number, roundf(number)):
		return "%d" % int(roundf(number))
	var text := "%.4f" % number
	return text.rstrip("0")


static func line(number: float, mark: String) -> String:
	var digits := plain(absf(number))
	var whole := digits.get_slice(".", 0)
	for at: int in range(whole.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return ("-" if number < 0.0 else "") + digits + " " + mark


## A few answers this company would notice.
func remark() -> String:
	match plain(value):
		"260417": return "PAID IN FULL"
		"101786": return "5:06 PM"
	return ""


func capture() -> Dictionary:
	return {"entry": entry, "value": value, "grand": grand, "waiting": waiting, "stuck": stuck, "done": _done, "again": _again}


func restore(state: Dictionary) -> void:
	entry = state.entry
	value = state.value
	grand = state.grand
	waiting = state.waiting
	stuck = state.stuck
	_done = state.done
	_again = state.again
