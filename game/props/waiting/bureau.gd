class_name WaitingBureau
extends Node
## Runs the counter: which number is served, where the player's matter stands and
## what each window does about it. It lives in floors/waiting/floor.tscn.
##
## A matter goes through these steps, in order. `memory.step` is saved.
##   none       take a number              waiting    the number has not come up
##   form       window 3, Form 1           photo      Room A, then window 6
##   stamps     three stamps, a witness    again      take another number
##   waiting2   it is the one before       questions  window 2, Form 2
##   phone      window 5 calls             fee        window 1, nothing
##   custody    window 4                   held, kept the end

signal changed
## The board was put on another number.
signal called(number: int, window: int)

const GROUP := &"waiting_bureau"
const GAP := 21.0 # Seconds between numbers.
const SEATED := 2.4 # How much sooner they come to somebody who sits.
const ERRANDS := 1.9 # How much later while the player has things to do.
const HIGHEST := 99
const STEPS: Array[String] = ["none", "waiting", "form", "photo", "stamps", "again", "waiting2", "questions", "phone", "fee", "custody", "held", "kept"]
const AT: Dictionary[String, int] = {"form": 3, "photo": 6, "stamps": 6, "questions": 2, "fee": 1, "custody": 4, "held": 4, "kept": 4}

var memory: Dictionary = {}
var serving := 41
var serving_at := 7
var windows: Dictionary[int, Prop] = {}
var display: Node3D
## The hall is at rest: nobody else is called for the rest of this visit.
var is_quiet := false
## Everybody has been dealt with, and the windows are opening one by one.
var is_ending := false

var _until := 8.0
var _voice: Voice
var _line: Array = []


static func of(node: Node) -> WaitingBureau:
	return node.get_tree().get_first_node_in_group(GROUP) as WaitingBureau if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(_rest_small_print)
	var home := Node3D.new()
	home.position = Vector3(0, 2.3, 8.8)
	add_child(home)
	_voice = Voice.add_to(home, Vector3.ZERO, -4.0)
	_voice.earshot = 40.0
	_voice.max_distance = 45.0
	_voice.unit_size = 9.0
	_voice.said.connect(_next_line)
	if memory.is_empty():
		memory = {"visits": 1}


## Nobody reads a telephone's keys from across the hall, so they aren't drawn.
func _rest_small_print() -> void:
	for node: Node in get_parent().find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.font_size * label.pixel_size < 0.06 and label.visibility_range_end <= 0.0:
			label.visibility_range_end = 9.0


func capture() -> Variant:
	memory["serving"] = serving
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	serving = int(memory.get("serving", serving))
	memory["visits"] = int(memory.get("visits", 0)) + 1
	memory["leaves"] = int(memory.get("leaves", 0)) + int(memory.get("leaves_due", 0)) # Watered last time.
	memory.erase("leaves_due")
	changed.emit()


func step() -> String:
	return memory.get("step", "none")


func go(to: String) -> void:
	memory["step"] = to
	changed.emit()


func put(key: String, value: Variant) -> void:
	memory[key] = value
	changed.emit()


## The window that is waiting for the player, or 0.
func active() -> int:
	return AT.get(step(), 0)


func has_reached(wanted: String) -> bool:
	return STEPS.find(step()) >= STEPS.find(wanted)


## What the lower line of the board says: always what to do next.
func advice() -> String:
	var number := "NO. %02d  " % int(memory.get("number", 0))
	match step():
		"none":
			return "PLEASE TAKE A NUMBER"
		"waiting", "waiting2":
			return number + "PLEASE WAIT"
		"form":
			if not memory.get("folder", false):
				return number + "WINDOW 3, PLEASE"
			return number + ("FILL OUT FORM 1" if not is_filled("1") else "WINDOW 3 AGAIN")
		"photo":
			return number + ("PHOTOGRAPH, ROOM A" if not memory.get("photo", false) else "WINDOW 6")
		"stamps":
			if not has_stamps():
				return number + "STAMPS, THREE"
			return number + ("WITNESS, LIVING" if not memory.get("witness", false) else "WINDOW 6 AGAIN")
		"again":
			return number + "TAKE ANOTHER NUMBER"
		"questions":
			if not memory.get("form2", false):
				return number + "WINDOW 2"
			return number + ("FILL OUT FORM 2" if not is_filled("2") else "WINDOW 2 AGAIN")
		"phone":
			return number + "TELEPHONE FOR YOU"
		"fee":
			return number + "WINDOW 1"
		"custody":
			return number + "WINDOW 4"
		"held":
			return "MATTER HELD. GOODNIGHT"
	return "NO MATTERS PENDING"


# --- Numbers


## Takes the next ticket and says what is printed on it.
func take_number() -> int:
	match step():
		"none":
			memory["number"] = _wrap(serving + 3)
			_until = minf(_until, 9.0)
			go("waiting")
			return memory.number
		"again":
			memory["number"] = _wrap(serving - 1)
			_until = 14.0
			go("waiting2")
			return memory.number
	memory["spare"] = int(memory.get("spare", 0)) + 1
	return _wrap(serving + 3 + int(memory.spare))


static func _wrap(number: int) -> int:
	return wrapi(number, 1, HIGHEST + 1)


func _process(delta: float) -> void:
	if is_quiet or is_ending:
		return
	var player := WaitingKit.player(self)
	if player == null or player.station != null or _voice.is_speaking() or _is_talking():
		return
	var speed := 1.0
	if player.seat != null:
		speed = SEATED
	elif active() > 0 or step() in ["again", "phone"]:
		speed = 1.0 / ERRANDS
	_until -= delta * speed
	if _until <= 0.0:
		_until = GAP
		call_next()


func call_next() -> void:
	if step() == "waiting2":
		_line = ["waiting/back_one"]
		call_number(int(memory.number), 2)
		return
	var next := _wrap(serving + 1)
	call_number(next, [7, 1, 8, 5, 2, 7, 6, 8, 1][next % 9])


## Puts a number on the board and says it. If it is the player's, their window opens.
func call_number(number: int, window: int) -> void:
	serving = _wrap(number)
	serving_at = window
	if number == int(memory.get("number", 0)) and step() in ["waiting", "waiting2"]:
		serving_at = 3 if step() == "waiting" else 2
		go("form" if step() == "waiting" else "questions")
	elif active() != window and windows.has(window) and not is_ending:
		windows[window].call(&"expect_nobody")
	_line.append_array(["waiting/call_%d" % serving, "waiting/at_%d" % serving_at])
	Sounds.play(_voice, "waiting_chime", Vector3.ZERO, -3.0)
	get_tree().create_timer(1.1, false).timeout.connect(_next_line.bind(""))
	called.emit(serving, serving_at)
	changed.emit()


func _next_line(_said: String) -> void:
	if not _line.is_empty() and not _voice.is_speaking() and is_inside_tree():
		_voice.speak(_line.pop_front())


func _is_talking() -> bool:
	for number: int in windows:
		if windows[number].call(&"is_talking"):
			return true
	return false


# --- Paper


func is_filled(form: String) -> bool:
	var answers: Dictionary = (memory.get("answers", {}) as Dictionary).get(form, {})
	return answers.size() >= (WaitingKit.data().forms[form].questions as Array).size()


func answer(form: String, question: int, text: String) -> void:
	var all: Dictionary = memory.get_or_add("answers", {})
	(all.get_or_add(form, {}) as Dictionary)[str(question)] = text
	if form == "1" and question == 0:
		memory["matter"] = text
	if form == "1" and question == 3 and text != "-":
		memory["name"] = text
	changed.emit()


## All three ways it could go, on one sheet.
func has_stamps() -> bool:
	return used_stamp(0) and used_stamp(1) and used_stamp(2)


func used_stamp(which: int) -> bool:
	return (memory.get("stamps", []) as Array).any(func(mark: Array) -> bool: return int(mark[0]) == which)


# --- The windows


func prompt_at(window: int) -> String:
	if window != active():
		return "Ask at window %d" % window
	var has_folder := Hands.has(self, "waiting_folder")
	match step():
		"form":
			if not memory.get("folder", false):
				return "Step up to window 3"
			return "Hand in the folder" if has_folder else "Say you've lost the folder"
		"photo", "stamps":
			return "Hand in the folder" if has_folder else "Say you've lost the folder"
		"questions":
			if not memory.get("form2", false):
				return "Step up to window 2"
			return "Hand in the folder" if has_folder else "Say you've lost the folder"
		"fee":
			return "Step up to window 1" if not memory.get("billed", false) else "Put nothing in the tray"
		"custody":
			return "Step up to window 4"
		"held":
			return "Ask for it back"
		"kept":
			return "Leave it here after all"
	return "Ask"


func use_window(window: int, player: Player) -> void:
	var at := windows[window]
	if window != active():
		at.call(&"idle")
		return
	var folder := Hands.of(player).item
	if folder != null and folder.id != &"waiting_folder":
		folder = null
	var was := step()
	if folder == null and (was in ["photo", "stamps"] or (was == "form" and memory.get("folder", false)) or (was == "questions" and memory.get("form2", false))):
		at.call(&"talk", ["w3_lost"] if window == 3 else [])
		at.call(&"offer_folder")
		return
	match was:
		"form":
			_window_3(at, folder)
		"photo":
			if not memory.get("photo", false):
				at.call(&"talk", ["w6_nophoto"])
			else:
				go("stamps")
				at.call(&"process", folder, 1, ["w6_photo", "w6_stamps", "w6_witness"])
		"stamps":
			_window_6(at, folder)
		"questions":
			_window_2(at, folder)
		"fee":
			if not memory.get("billed", false):
				put("billed", true)
				at.call(&"talk", ["w1_fee"])
			else:
				go("custody")
				at.call(&"swallow_nothing")
				at.call(&"talk", ["w1_paid", "w1_next"])
		"custody":
			at.call(&"talk", ["w4_read", "w4_cant", "w4_hold", "w4_ask"], at.call.bind(&"offer", ["Leave it here", "Keep it", "And if I need it?"], _decide))
		"held":
			go("kept")
			at.call(&"talk", ["w4_back"])
			at.call(&"offer_receipt")
		"kept":
			go("held")
			at.call(&"talk", ["w4_again"])
			at.call(&"offer_receipt")


func _window_3(at: Prop, folder: Held) -> void:
	if not memory.get("folder", false):
		put("folder", true)
		at.call(&"talk", ["w3_hello", "w3_hello2"] + (["w3_walked"] if memory.get("walked", false) else []) + ["w3_folder"])
		at.call(&"offer_folder")
	elif not is_filled("1"):
		at.call(&"talk", ["w3_blank"])
	else:
		go("photo")
		at.call(&"process", folder, 1, ["w3_thanks", "w3_thanks2", "w3_next"])


func _window_6(at: Prop, folder: Held) -> void:
	if not has_stamps():
		at.call(&"talk", ["w6_short"])
	elif not memory.get("witness", false):
		at.call(&"talk", ["w6_nowitness"])
	else:
		go("again")
		var lines: Array = ["w6_done"]
		if used_stamp(4):
			lines += ["w6_bird", "w6_bird2"]
		if used_stamp(3):
			lines.append("w6_sorry")
		at.call(&"process", folder, 2, lines + ["w6_next"])


func _window_2(at: Prop, folder: Held) -> void:
	if not memory.get("form2", false):
		put("form2", true)
		at.call(&"talk", ["w2_hello", "w2_form"])
		if folder == null:
			at.call(&"offer_folder")
	elif not is_filled("2"):
		at.call(&"talk", ["w2_blank"])
	else:
		go("phone")
		var last: String = memory.answers["2"]["5"]
		var heard: String = {"Yes": "w2_yes", "I think so": "w2_think", "Not tonight": "w2_no"}.get(last, "w2_skip")
		at.call(&"process", folder, 1, [heard, "w2_next"])


func _decide(choice: int) -> void:
	var at := windows[4]
	if choice == 2:
		at.call(&"talk", ["w4_need"], at.call.bind(&"offer", ["Leave it here", "Keep it"], _decide))
		return
	go("held" if choice == 0 else "kept")
	at.call(&"talk", ["w4_leave" if choice == 0 else "w4_keep"], _end)


## Eight stamps fall, eight windows open, and then nobody is called any more.
func _end() -> void:
	if is_ending or is_quiet or not is_inside_tree():
		return
	is_ending = true
	Facts.put("waiting.matter", step(), ["waiting"])
	changed.emit()
	for number: int in range(8, 0, -1):
		if not is_inside_tree():
			return
		if windows.has(number):
			windows[number].call(&"open_for_good")
		await get_tree().create_timer(0.75, false).timeout
		if not is_inside_tree():
			return
	Sounds.play(_voice, "waiting_rest", Vector3(0, 0, -2), -4.0)
	is_quiet = true
	is_ending = false
	changed.emit()
	await get_tree().create_timer(2.4, false).timeout
	if is_inside_tree():
		_voice.speak("waiting/rest")
		await get_tree().create_timer(4.6, false).timeout
	if is_inside_tree() and windows.has(4):
		windows[4].call(&"offer_receipt")
		windows[4].call(&"talk", ["w4_end"])


## The clerks' own way to finish: straight to the last window.
func skip_ahead() -> void:
	if not memory.has("number"):
		memory["number"] = _wrap(serving + 1)
	go("custody")
	serving = memory.number
	serving_at = 4
	call_number(serving, 4)
