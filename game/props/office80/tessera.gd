class_name Office80Tessera
extends RefCounted
## TESSERA/VS, the program on the office's terminals: logging on, memos,
## personnel, policies, tapes and the adventure. It takes a line and returns
## what to print, and knows nothing about screens.

const DATA := "res://data/office80/tessera.json"
const REELS := "res://data/office80/tapes.json"
const WIDTH := 56
const LAST_DAY := "1986-10-17T00:00:00"

static var _words: Dictionary = {}
static var _reels: Dictionary = {}

var story := Office80Expedition.new()
## Where the person is: login, password, menu, memos, memo, people, policies,
## tapes, tape or story.
var page := "login"
var user := ""
## True when the screen should be emptied before the last answer is shown.
var wipes := false
## True while typing should not show.
var hides := false
## Reels on the tape drives: called with nothing, returns [[drive name, reel id]].
var mounted := Callable()
## Prints a sheet somewhere: called with a sheet, returns false if there is no printer.
var printer := Callable()

var _memo := 0
var _tape := ""
var _asked: Dictionary = {} # Names looked up that were not on file.
var _ivy := 0
var _played := false
var _read: Array = []


static func words() -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json(DATA)
	return _words


static func reels() -> Dictionary:
	if _reels.is_empty():
		_reels = Building.read_json(REELS)
	return _reels


## Words before the cursor.
func prompt() -> String:
	return {
		"login": "OPERATOR NAME: ", "password": "PASSWORD: ", "menu": "CHOICE: ", "memos": "MEMO NUMBER, OR ENTER TO GO BACK: ",
		"memo": "ENTER FOR LIST, N FOR NEXT, P TO PRINT: ", "people": "NAME, OR ENTER TO GO BACK: ", "policies": "POLICY NUMBER, OR ENTER TO GO BACK: ",
		"tapes": "TAPE NUMBER, OR ENTER TO GO BACK: ", "tape": "FILE NUMBER, OR ENTER TO GO BACK: ", "story": "> ",
	}[page]


## What the screen shows when somebody sits down.
func screen() -> String:
	wipes = true
	hides = page == "password"
	match page:
		"login", "password":
			page = "login"
			hides = false
			return "\n".join(words().banner) + "\n\n" + _rule()
		"memos", "memo":
			page = "memos"
			return _memo_list()
		"people":
			return _heading("PERSONNEL") + "\nTYPE A NAME, OR PART OF ONE. STAFF HAVE ALL GONE HOME."
		"policies":
			return _heading("POLICIES") + "\nNUMBERS LOOK LIKE 12-3456."
		"tapes", "tape":
			page = "tapes"
			return _tape_list()
		"story":
			return story.resume() if _played else _begin_story()
	return _menu()


func enter(line: String) -> String:
	wipes = false
	hides = false
	var text := line.strip_edges()
	match page:
		"login":
			return _log_in(text)
		"password":
			page = "menu"
			wipes = true
			return _menu(_greeting())
		"menu":
			return _choose(text.to_upper())
		"memos", "memo":
			return _on_memos(text.to_upper())
		"people":
			return _back() if text.is_empty() else _person(text.to_upper().left(30))
		"policies":
			return _back() if text.is_empty() else _policy(text.to_upper())
		"tapes", "tape":
			return _on_tapes(text.to_upper())
	return _on_story(text)


func capture() -> Dictionary:
	return {"page": page, "user": user, "asked": _asked.duplicate(), "ivy": _ivy, "read": _read.duplicate(),
			"story": story.capture() if _played else {}}


func restore(state: Dictionary) -> void:
	var pages := ["login", "password", "menu", "memos", "memo", "people", "policies", "tapes", "tape", "story"]
	page = state.get("page", page) if state.get("page", page) in pages else "login"
	user = String(state.get("user", user))
	_asked = state.get("asked", {}) as Dictionary
	_ivy = int(state.get("ivy", 0))
	_read = (state.get("read", []) as Array).map(func(number: Variant) -> int: return int(number))
	var saved: Dictionary = state.get("story", {})
	_played = not saved.is_empty()
	if _played:
		story.restore(saved)


func _rule() -> String:
	return "-".repeat(WIDTH - 2)


func _heading(title: String) -> String:
	return title + " ".repeat(maxi(WIDTH - 2 - title.length() - 19, 1)) + "FRI OCT 17 86 17:06\n" + _rule()


func _back() -> String:
	page = "menu"
	wipes = true
	return _menu()


# Logging on

func _log_in(text: String) -> String:
	if text.is_empty():
		return "A NAME IS REQUIRED. ANY NAME."
	user = text.to_upper().left(20)
	page = "password"
	hides = true
	return "LAST LOGON: FRI OCT 17 1986 17:06. NO LOGOFF RECORDED."


func _greeting() -> String:
	for word: String in user.split(" ", false):
		if words().greetings.has(word):
			return words().greetings[word]
	return "GOOD EVENING %s. YOU ARE EXPECTED." % user


func _menu(greeting := "") -> String:
	var lines := PackedStringArray([_heading("TESSERA/VS MAIN MENU")])
	lines.append(greeting if not greeting.is_empty() else "OPERATOR: " + user)
	lines.append("")
	lines.append_array([
		"  1  MEMOS             %d UNREAD" % (words().memos.size() - _read.size()),
		"  2  PERSONNEL         LOOK UP STAFF BY NAME",
		"  3  POLICIES          LOOK UP BY NUMBER",
		"  4  TAPE LIBRARY      WHAT IS ON THE DRIVES",
		"  5  WHO               WHO ELSE IS LOGGED ON",
		"  6  EXPEDITION        (REMOVE BEFORE AUDIT  - H.B.)",
		"",
		"  9  LOG OFF",
		"",
	])
	return "\n".join(lines)


func _choose(text: String) -> String:
	var choices := {"1": "memos", "MEMO": "memos", "MEMOS": "memos", "2": "people", "PERSONNEL": "people", "STAFF": "people", "3": "policies",
			"POLICY": "policies", "POLICIES": "policies", "4": "tapes", "TAPE": "tapes", "TAPES": "tapes", "TAPE LIBRARY": "tapes",
			"6": "story", "EXPEDITION": "story", "GAME": "story", "PLAY": "story"}
	if choices.has(text):
		page = choices[text]
		if page == "memos":
			_memo = 0
		return screen()
	match text:
		"5", "WHO":
			wipes = true
			return _who()
		"9", "LOG OFF", "LOGOFF", "OFF", "BYE", "EXIT", "QUIT":
			page = "login"
			return "GOODBYE %s.\nLOGOFF NOT RECORDED.\n\n%s" % [user, screen()]
		"":
			wipes = true
			return _menu()
		"HELP", "?":
			return "TYPE THE NUMBER BESIDE WHAT YOU WANT. THEN PRESS ENTER."
		"7", "8":
			return "THERE IS NO %s. THERE WAS." % text
	if text.contains("IVY"):
		return "SHE IS NOT ON THE MENU."
	return "'%s' IS NOT ON THE MENU." % text.left(24)


func _who() -> String:
	return "\n".join(PackedStringArray([
		_heading("WHO IS LOGGED ON"),
		"PORT    OPERATOR              SINCE    IDLE", "",
		"TTY01   IVY                   07:58    0 MIN",
		"TTY04   OKAFOR                17:06    14,000 DAYS".replace("14,000", _days()),
		"TTY09   PRUITT                17:06    WALKING",
		"TTY26   %s NOW      TYPING" % user.rpad(21), "",
		"4 PRESENT.", "",
	]))


static func _days() -> String:
	var past := Time.get_unix_time_from_system() - Time.get_unix_time_from_datetime_string(LAST_DAY)
	var days := str(int(past / 86400.0))
	return days.left(-3) + "," + days.right(3)


# Memos

func _memo_list() -> String:
	var lines := PackedStringArray([_heading("MEMOS")])
	var memos: Array = words().memos
	for i: int in memos.size():
		lines.append("%s%2d  %s  %s %s" % [" " if i + 1 in _read else "*", i + 1, memos[i].date, String(memos[i].from).left(15).rpad(16), memos[i].subject])
	return "\n".join(lines)


func _on_memos(text: String) -> String:
	if page == "memo" and text == "P":
		return _print_memo()
	if text.is_empty() or text in ["B", "BACK", "Q", "QUIT"]:
		if page == "memo":
			return screen()
		return _back()
	if text in ["N", "NEXT"]:
		_memo += 1
	elif text.is_valid_int():
		_memo = int(text)
	else:
		return "TYPE THE NUMBER OF A MEMO."
	var memos: Array = words().memos
	if _memo < 1 or _memo > memos.size():
		_memo = clampi(_memo, 0, memos.size())
		return "MEMO %s HAS NOT BEEN WRITTEN YET." % (text if text.is_valid_int() else str(memos.size() + 1))
	if _memo not in _read:
		_read.append(_memo)
	page = "memo"
	wipes = true
	return _heading("MEMO %d" % _memo) + "\n" + _memo_text(_memo) + "\n"


func _memo_text(number: int) -> String:
	var memo: Dictionary = words().memos[number - 1]
	return "DATE:     %s 1986\nFROM:     %s\nTO:       ALL STAFF\nSUBJECT:  %s\n\n%s" % [memo.date, memo.from, memo.subject, memo.text]


func _print_memo() -> String:
	var sheet := {
		"name": "printed memo", "style": "terminal", "paper": "eef2e2", "ink": "26302a", "accent": "a9cfae", "size": [0.37, 0.28],
		"pages": [[{"small": "TESSERA/VS   MEMO %d   PRINTED FOR %s" % [_memo, user]}, {"line": true}, {"text": _memo_text(_memo), "points": 24}]],
	}
	if printer.is_valid() and printer.call(sheet):
		return "SENT TO THE LINE PRINTER."
	return "THE LINE PRINTER IS BUSY OR MISSING."


# Personnel

func _person(text: String) -> String:
	if text.contains("IVY"):
		return _ivy_record()
	for word: String in user.split(" ", false):
		if text == user or (text == word and _find_staff(text).is_empty()):
			return "YOU ARE ALREADY HERE."
	var found := _find_staff(text)
	if text in ["ALL", "*", "LIST", "EVERYONE", "STAFF"]:
		var names := PackedStringArray()
		for one: Dictionary in words().staff:
			names.append(String(one.name).rpad(26) + ("\n" if names.size() % 2 == 1 else ""))
		return "".join(names).strip_edges() + "\n18 STAFF. 19 COUNTED."
	if found.size() > 1:
		var names := PackedStringArray()
		for one: Dictionary in found:
			names.append("  " + one.name)
		return "MORE THAN ONE:\n" + "\n".join(names)
	if found.size() == 1:
		var one: Dictionary = found[0]
		return "\nNAME:     %s\nPOST:     %s\nPHONE:    EXT %s\nHIRED:    %s\nSTATUS:   OUT 10/17/86 17:06\nREMARKS:  %s" % [one.name, one.job, one.ext, one.hired, one.note]
	if text.length() < 2 or not text.replace(" ", "").replace(".", "").replace("-", "").replace("'", "").is_valid_identifier():
		return "THAT IS NOT A NAME WE COULD PRINT ON A CHECK."
	if _asked.has(text):
		return "\nNAME:     %s\nPOST:     TO BE DECIDED\nPHONE:    BEING CONNECTED\nHIRED:    10/20/86\nSTATUS:   EXPECTED\nREMARKS:  ADDED TODAY BY %s. DESK %d IS READY." % [text, user, int(_asked[text])]
	_asked[text] = 14 + absi(text.hash()) % 12
	return "NO RECORD OF %s.\nRECORD CREATED. START DATE MONDAY OCT 20 1986.\nTHANK YOU FOR THE REFERRAL." % text


func _find_staff(text: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Dictionary in words().staff:
		if String(one.name).contains(text) or one.ext == text:
			found.append(one)
	return found


## Each time somebody asks, she is a little nearer.
func _ivy_record() -> String:
	var places: Array = words().ivy_places
	var place: String = places[mini(_ivy, places.size() - 1)]
	_ivy += 1
	Facts.put("office80.asked_for_ivy", _ivy)
	return "\nNAME:     IVY\nPOST:     TEMP\nAGENCY:   (NONE)\nPHONE:    EXT (NONE)\nHIRED:    (BLANK) (BLANK) (BLANK)\nSTATUS:   IN 07:58. OUT (NONE).\nLOCATION: %s\nREMARKS:  EVERYONE LIKES HER.\n          THIS RECORD HAS BEEN READ %d TIME%s." % [place, _ivy, "" if _ivy == 1 else "S"]


# Policies

func _policy(text: String) -> String:
	var digits := ""
	for letter: String in text:
		if letter.is_valid_int():
			digits += letter
	if digits.length() != 6:
		return "POLICY NUMBERS HAVE SIX DIGITS, LIKE 12-3456."
	var number := digits.left(2) + "-" + digits.right(4)
	var policy: Dictionary = words().policies.get(number, {})
	if policy.is_empty():
		policy = _made_up(number)
	if number == Office80Expedition.POLICY:
		Facts.put("office80.read_policy")
	return "\nPOLICY:     %s\nHOLDER:     %s\nKIND:       %s\nSINCE:      %s\nPREMIUM:    %s\nLAST ENTRY: %s\nREMARKS:    %s" % [
			number, policy.holder, policy.kind, policy.since, policy.premium, policy.last, String(policy.note).replace("\n", "\n            ")]


## Any other number gives a policy too, always the same one.
func _made_up(number: String) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = number.hash()
	var pick := func(from: Array) -> String: return from[dice.randi() % from.size()]
	var last := "%02d/%02d/%d" % [dice.randi_range(1, 12), dice.randi_range(1, 28), dice.randi_range(70, 85)]
	if dice.randi() % 4 == 0: # Later than it should be.
		last = "%02d/%02d/%d" % [dice.randi_range(1, 12), dice.randi_range(1, 28), dice.randi_range(87, 99)]
	return {
		"holder": "%s, %s." % [pick.call(words().surnames), "ABCDEFGHJKLMNPRSTW"[dice.randi() % 18]],
		"kind": pick.call(words().kinds), "since": str(dice.randi_range(1921, 1985)),
		"premium": pick.call(["CURRENT", "CURRENT", "CURRENT", "PAID UP", "OVERDUE", "PAID TWICE"]),
		"last": last, "note": pick.call(words().notes),
	}


# Tapes

func _mounted() -> Array:
	return mounted.call() if mounted.is_valid() else []


func _tape_list() -> String:
	var lines := PackedStringArray([_heading("TAPE LIBRARY")])
	var drives := _mounted()
	for i: int in drives.size():
		var reel := String(drives[i][1])
		lines.append("%2d  %s  %s" % [i + 1, String(drives[i][0]).rpad(9), "NOT READY" if reel.is_empty() else String(reels()[reel].label).replace("  ", " ")])
	if drives.is_empty():
		lines.append("NO DRIVES ANSWER.")
	else:
		lines.append("\nMOUNT A REEL FROM THE RACK TO READ IT HERE.")
	return "\n".join(lines)


func _on_tapes(text: String) -> String:
	if text.is_empty() or text in ["B", "BACK"]:
		if page == "tape":
			return screen()
		return _back()
	if not text.is_valid_int():
		return "TYPE A NUMBER FROM THE LIST."
	if page == "tapes":
		var drives := _mounted()
		if int(text) < 1 or int(text) > drives.size():
			return "THERE IS NO DRIVE %s." % text
		_tape = String(drives[int(text) - 1][1])
		if _tape.is_empty():
			return "DRIVE %s IS NOT READY. LOAD A REEL." % text
		page = "tape"
		wipes = true
		return _file_list()
	if not _mounted().any(func(drive: Array) -> bool: return drive[1] == _tape):
		page = "tapes"
		return "THE TAPE IS GONE. SOMEBODY UNLOADED IT."
	var files: Array = reels()[_tape].files
	if int(text) < 1 or int(text) > files.size():
		return "THERE ARE %d FILES ON THIS TAPE." % files.size()
	var file: Dictionary = files[int(text) - 1]
	wipes = true
	return _heading(file.name) + "\n" + String(file.text).replace("{days}", _days()) + "\n"


func _file_list() -> String:
	var lines := PackedStringArray([_heading("TAPE: " + String(reels()[_tape].label).replace("  ", " "))])
	var files: Array = reels()[_tape].files
	for i: int in files.size():
		lines.append("%2d  %s %5d BYTES" % [i + 1, String(files[i].name).rpad(16), String(files[i].text).length()])
	return "\n".join(lines) + "\n"


# The adventure

func _begin_story() -> String:
	_played = true
	return story.start()


func _on_story(text: String) -> String:
	story.context["name"] = user if not user.is_empty() else "YOU"
	var had_won := story.won
	var answer := story.command(text)
	if story.won and not had_won:
		Facts.put("office80.expedition_won")
	if story.wants_out:
		page = "menu"
		return answer + "\n\n" + _menu()
	return answer
